// Das Unterkommando `archive-welle` archiviert die Zeitdokumente einer
// geschlossenen Welle — und sagt mit `--vorschau` vorher, was es taete. Der
// Traeger ist das Produkt-Binaer, die Operation sein Unterkommando (ADR-0033
// Festlegung 1); die Logik liegt in internal/archive, hier steht der Dispatch
// und die eine Stelle, an der `git` laeuft.
//
// ZWEI ZWEIGE, ein Einstiegspunkt. Beide fahren dieselbe Vorschau: sie ist die
// Vorpruefung des schreibenden Laufs, und eine Sperre beendet ihn mit Exit 3,
// bevor er etwas anfasst (TestArchiveWelleSchreibendBrichtAnEinerSperreAb). Mit
// `--vorschau` endet der Aufruf danach; ohne sie laeuft die Operation — Move und
// Commit 1, Zip, Stubs, Verweis-Nachzug, Staging, Commit 2.
//
// Die Vorschau-Haelfte ist an einem SPERRENFREIEN Baum gedeckt, denn nur dort
// sagt sie etwas: TestArchiveWelleVorschauSchreibtNichtsObwohlDerLaufLiefe misst
// Exit-Code, git-Aufrufe und den Baum-Abdruck,
// TestArchiveWelleSchreibendLaeuftAmSelbenBaum die Gegenprobe ohne den Schalter.
// Beide nehmen `vorschau` als PARAMETER. Die Strecke davor — vom Argument-Feld
// ueber den Parser bis zu diesem Parameter — misst
// TestArchiveWelleReichtDenSchalterVomArgumentBisZumZweig ueber demselben Baum,
// mit `--vorschau` als Argument; TestParseArchiveWelleGewinntDenSchalterAusDemArgument
// haelt die Parser-Haelfte allein, in beiden Argument-Reihenfolgen und ohne den
// Schalter.
//
// DER BETRIEBS-EINGANG LAEUFT ALS PROZESS GEGEN EIN ECHTES REPO, in
// archive_welle_echt_test.go: der Traeger startet in einem Scratch-Repo, und die
// aus der Aussenwelt entstehenden Kanten fallen dort je einzeln —
// TestArchiveWelleEchtSperrtAmUnsauberenArbeitsbaum haengt an
// `git status --porcelain`; TestArchiveWelleEchtArchiviertMitReportVerweisAusFremdemRang
// haengt an `git ls-files` und misst dazu den Report-Stub am unveraenderten Pfad
// (ADR-0061 Festlegung 1). TestArchiveWelleEchtArchiviertUndSetztZweiCommits ist
// die Gegenprobe und der einzige Fall, der die drei schreibenden git-Aufrufe
// unten wirklich ausfuehrt: zwei Commits, sauberer Arbeitsbaum danach.
//
// GRENZE, benannt statt verschwiegen: von den drei schreibenden Aufrufen ist der
// erste EINZELN gemessen (test/mutations/252 macht `Mv` zum No-Op, und Commit 1
// laeuft danach ueber einen leeren Index). Fuer `Add` und `Commit` traegt
// der Fall nur ihr Zusammenspiel; welcher von ihnen ausfaellt, ist aus seinem
// Rot nicht ablesbar. Reihenfolge, Aufteilung auf zwei Commits und die gestagte
// Pfad-Liste liegen daneben in der Git-Schnittstelle von internal/archive und
// sind dort ueber einem synthetischen Baum gedeckt (TestAnwendenTrenntMoveVonInhalt).

package main

import (
	"context"
	"errors"
	"fmt"
	"io"
	"os"
	"os/exec"
	"strings"
	"time"

	"github.com/pt9912/ai-harness-init/internal/archive"
	"github.com/pt9912/ai-harness-init/internal/span"
)

const archiveWelleUsage = `ai-harness-init archive-welle [--vorschau] [--kennung <K>] <wave-id>

Archiviert die Zeitdokumente einer GESCHLOSSENEN Welle: Slice-Dateien,
Welle-Plan und Review-Reports wandern nach
docs/plan/planning/done/<wave-id>/archive.zip, an der Stelle von Slice und Plan
bleibt je ein gekuerzter Stub aus der vendored Vorlage. Die Ergebnisnotiz bleibt
vollstaendig und flach. Verlangt einen sauberen Arbeitsbaum und setzt zwei
getrennte Commits: zuerst den reinen Move, danach Archiv, Stubs und
Verweis-Nachzug.

<wave-id> kann der Schluessel altbestand sein: das einzelne Sammel-Archiv fuer
den wellenlosen Bestand (done/altbestand/archive.zip, ohne Welle-Plan); er traegt
genau einen Lauf.

Liegt eine Ergebnisnotiz in done/, zieht die Commit-Abstammung die Grenze:
altbestand nimmt nur wellenlose Slices, deren Add-Commit Vorfahr des Add-Commits
einer Ergebnisnotiz ist (oder gleich); ein Welle-Lauf nur die, deren frueheste
Closure in der Abstammung diese Welle ist. Spaeter geschlossene bleiben flach
liegen. Ein flacher Klon sperrt ([flacher-klon]), ebenso ein Pfad ohne
Add-Commit ([add-commit]) und eine fehlende Stub-Vorlage der Operation
([vorlage]); die Vorlage bricht den schreibenden Lauf sonst erst nach dem
ersten Commit am Schreibzugriff.

  --vorschau   Nur sagen, was der Lauf taete, und nichts schreiben: die
                Einsammel-Klassen (Mitglieder · wellenlos · bleibt liegen
                (nach der Grenze) · fremd), die
                Review-Reports, die Dateien mit einem Verweis auf etwas Bewegtes
                und die fail-closed-Ausgaenge, an denen der Lauf abbraeche.
  --kennung <K>
               Eine Kennung des eigenen Repos, die beide Commits am Ende ihrer
                Nachricht tragen und die sein commit-msg-Traeger annimmt; das
                Werkzeug prueft sie nicht. Pflicht fuer altbestand — ohne sie
                bricht der Lauf ab, bevor er etwas bewegt (Exit 2); fuer eine
                <wave-id> optional.

Exit-Codes:
  0   Lauf (bzw. Vorschau) gefahren, keine Sperre.
  2   Aufruf-Fehler.
  3   mindestens eine Sperre steht — geschrieben wurde nichts.
  1   Laufzeit-Fehler (keine Repo-Wurzel, git nicht lauffaehig, Lese-/Schreibfehler).
`

// archiveWelle ist der testbare Kern des Unterkommandos: Argumente rein, Text
// raus, Exit-Code zurueck. Er verdrahtet den Betriebs-Eingang und delegiert.
func archiveWelle(args []string, out, errOut io.Writer) int {
	return archiveWelleMit(args, echterEingang(), out, errOut)
}

// laufEingang buendelt, was zwischen dem Parsen und dem Zweig aus der Aussenwelt
// kommt: die Repo-Wurzel, die zwei lesenden git-Aufrufe und die Verdrahtung der
// drei schreibenden. Es steht als Werte-Buendel, damit die STRECKE vom
// Kommandozeilen-Argument bis zum Vorschau-Guard ohne ein Repo pruefbar ist —
// dieselbe Aufteilung, aus der archiveWelleLauf schon die zwei Lesungen als
// Werte und die Schreib-Operationen als Schnittstelle nimmt.
type laufEingang struct {
	wurzel     func() (string, error)
	porcelain  func(root string) (string, error)
	dateien    func(root string) ([]string, error)
	abstammung func(root string) (archive.Abstammung, error)
	schreibend func(root string) archive.Git
}

// echterEingang ist die Verdrahtung des Betriebs: die Repo-Wurzel ueber dem
// Arbeitsverzeichnis, die zwei lesenden git-Aufrufe und die drei schreibenden.
//
// ZUSAGE: die vier Felder tragen die echten Betriebs-Implementierungen — nicht
// nur irgendeine Fassung mit passender Signatur. Gemessen in
// archive_welle_echt_test.go gegen ein echtes Repo, Feld fuer Feld:
// test/mutations/249 laesst `wurzel` das Arbeitsverzeichnis statt der Wurzel
// darueber liefern, 250 verwirft die Antwort von `porcelain`, 251 die von
// `dateien`; `schreibend` faellt an
// TestArchiveWelleEchtArchiviertUndSetztZweiCommits, sobald es den vier
// Operationen eine andere Wurzel gibt.
//
// ABGRENZUNG: er traegt keine Verzweigung, und die vier Signaturen sind
// paarweise verschieden — eine Vertauschung untereinander uebersetzt nicht. Das
// ist die Compiler-Haelfte der Zusage; die andere, ob in jedem Feld die echte
// Fassung steht, traegt allein der Test oben.
func echterEingang() laufEingang {
	return laufEingang{
		wurzel:     repoWurzel,
		porcelain:  gitStatusPorcelain,
		dateien:    gitLsFiles,
		abstammung: gitAbstammung,
		schreibend: func(root string) archive.Git { return gitSchreibend{root} },
	}
}

// archiveWelleMit ist die Strecke vom Argument-Feld bis zum Zweig: parsen, die
// Aussenwelt lesen, den geparsten Schalter weiterreichen.
//
// ZUSAGE: der Wert, den parseArchiveWelle aus `--vorschau` gewinnt, ist der Wert,
// den archiveWelleLauf als `vorschau` bekommt — ein Aufrufer, der den Schalter
// setzt, erreicht den Guard. Gedeckt von
// TestArchiveWelleReichtDenSchalterVomArgumentBisZumZweig samt seiner Gegenprobe
// TestArchiveWelleOhneSchalterSchreibtAmSelbenArgumentFeld;
// test/mutations/246-archive-welle-go-vorschau-flag-verloren.sh nimmt den Wert im
// Parser weg, test/mutations/247-archive-welle-go-schalter-erreicht-zweig-nicht.sh
// auf dieser Strecke.
func archiveWelleMit(args []string, e laufEingang, out, errOut io.Writer) int {
	welle, kennung, vorschau, code := parseArchiveWelle(args, out, errOut)
	if code >= 0 {
		return code
	}
	root, err := e.wurzel()
	if err != nil {
		fmt.Fprintf(errOut, "archive-welle: %v\n", err)
		return 1
	}
	porcelain, err := e.porcelain(root)
	if err != nil {
		fmt.Fprintf(errOut, "archive-welle: %v\n", err)
		return 1
	}
	dateien, err := e.dateien(root)
	if err != nil {
		fmt.Fprintf(errOut, "archive-welle: %v\n", err)
		return 1
	}
	abst, err := e.abstammung(root)
	if err != nil {
		fmt.Fprintf(errOut, "archive-welle: %v\n", err)
		return 1
	}
	return archiveWelleLauf(root, abst, welle, kennung, vorschau, porcelain, dateien, e.schreibend(root), out, errOut)
}

// archiveWelleLauf ist der Kern beider Zweige: er startet keinen Prozess, sondern
// nimmt die zwei git-Lesungen als Werte und die schreibenden git-Operationen als
// Schnittstelle. Dadurch ist die Reihenfolge-Zusage pruefbar — die Vorschau ist
// die Vorpruefung, und eine Sperre beendet den Lauf, BEVOR er etwas anfasst.
// Gedeckt von TestArchiveWelleSchreibendBrichtAnEinerSperreAb.
func archiveWelleLauf(root string, abst archive.Abstammung, welle, kennung string, vorschau bool, porcelain string, dateien []string, g archive.Git, out, errOut io.Writer) int {
	bericht, err := archive.Vorschau(root, welle, porcelain, dateien, abst)
	if err != nil {
		fmt.Fprintf(errOut, "archive-welle: %v\n", err)
		return 1
	}
	fmt.Fprint(out, archive.Schreibe(bericht))
	if len(bericht.Sperren) > 0 {
		return 3
	}
	// ZUSAGE: hier endet der Vorschau-Zweig — mit Exit 0 und ohne einen einzigen
	// Schreibzugriff, auch dann, wenn keine Sperre steht. Das ist die einzige
	// Eigenschaft, die einen Blick auf eine Welle von ihrer Archivierung trennt.
	// Gedeckt von TestArchiveWelleVorschauSchreibtNichtsObwohlDerLaufLiefe;
	// test/mutations/242-archive-welle-go-vorschau-schaltet-nicht-ab.sh nimmt sie weg.
	if vorschau {
		return 0
	}
	b := bericht.Bestand
	b.Kennung = kennung
	if err := archive.Anwenden(root, b, dateien, g, out); err != nil {
		fmt.Fprintf(errOut, "archive-welle: %v\n", err)
		// Die fehlende Kennung ist ein Aufruf-Fehler: Anwenden bricht ab, bevor es
		// etwas anfasst, und erst nach den Sperren (ADR-0090 Festlegung 3).
		if errors.Is(err, archive.ErrKennungFehlt) {
			return 2
		}
		return 1
	}
	return 0
}

// gitSchreibend verdrahtet die drei git-Operationen des schreibenden Laufs. Sie
// stehen hier und nicht in internal/archive, damit die Urteils-Logik dort ohne
// git pruefbar bleibt — dieselbe Aufteilung wie bei den zwei lesenden Aufrufen.
type gitSchreibend struct{ root string }

func (g gitSchreibend) Mv(alt, neu string) error { return g.lauf("mv", "--", alt, neu) }

func (g gitSchreibend) Add(pfade []string) error {
	return g.lauf(append([]string{"add", "--"}, pfade...)...)
}

func (g gitSchreibend) Commit(nachricht string) error {
	return g.lauf("commit", "-q", "-m", nachricht)
}

func (g gitSchreibend) lauf(args ...string) error {
	ctx, cancel := context.WithTimeout(context.Background(), 120*time.Second)
	defer cancel()
	cmd := exec.CommandContext(ctx, "git", append([]string{"-C", g.root}, args...)...)
	if aus, err := cmd.CombinedOutput(); err != nil {
		return fmt.Errorf("git %s: %w: %s", strings.Join(args, " "), err, strings.TrimSpace(string(aus)))
	}
	return nil
}

// parseArchiveWelle trennt die Welle-Kennung vom Vorschau-Schalter. Der dritte
// Rueckgabewert ist -1, solange der Aufruf weiterlaeuft, sonst der Exit-Code
// eines bereits gedruckten Ausgangs.
//
// ZUSAGE: `--vorschau` steht an keiner festen Position — der Schalter wird vor
// wie nach der Kennung gewonnen, und ohne ihn ist der Wert falsch. Gedeckt von
// TestParseArchiveWelleGewinntDenSchalterAusDemArgument;
// test/mutations/246-archive-welle-go-vorschau-flag-verloren.sh nimmt die eine
// Zuweisung weg, aus der dieser Wert entsteht.
func parseArchiveWelle(args []string, out, errOut io.Writer) (welle, kennung string, vorschau bool, code int) {
	for i := 0; i < len(args); i++ {
		a := args[i]
		switch {
		case a == "-h" || a == "--help":
			fmt.Fprint(out, archiveWelleUsage)
			return "", "", false, 0
		case a == "--vorschau":
			vorschau = true
		case a == "--kennung" || strings.HasPrefix(a, "--kennung="):
			wert, ok := strings.CutPrefix(a, "--kennung=")
			if !ok {
				if i+1 >= len(args) {
					fmt.Fprintln(errOut, "Fehler: --kennung braucht einen Wert")
					fmt.Fprint(errOut, archiveWelleUsage)
					return "", "", false, 2
				}
				i++
				wert = args[i]
			}
			kennung = wert
		case strings.HasPrefix(a, "-"):
			fmt.Fprintln(errOut, "Fehler: unbekanntes Flag:", a)
			fmt.Fprint(errOut, archiveWelleUsage)
			return "", "", false, 2
		case welle == "":
			welle = a
		default:
			fmt.Fprintln(errOut, "Fehler: archive-welle nimmt genau eine <wave-id>")
			fmt.Fprint(errOut, archiveWelleUsage)
			return "", "", false, 2
		}
	}
	if welle == "" {
		fmt.Fprintln(errOut, "Fehler: archive-welle braucht eine <wave-id>")
		fmt.Fprint(errOut, archiveWelleUsage)
		return "", "", false, 2
	}
	return welle, kennung, vorschau, -1
}

// repoWurzel loest die Repo-Wurzel ueber dem Arbeitsverzeichnis auf — dieselbe
// Aufloesung, die der Ablageort der Erfassung nutzt; eine zweite Fassung waere
// eine zweite Quelle.
func repoWurzel() (string, error) {
	wd, err := os.Getwd()
	if err != nil {
		return "", err
	}
	root, ok := span.FindRoot(wd)
	if !ok {
		return "", fmt.Errorf("keine Repo-Wurzel ueber %s", wd)
	}
	return root, nil
}

// gitStatusPorcelain, gitLsFiles und gitAbstammung sind die lesenden Stellen,
// an denen dieser Zweig ein fremdes Programm startet — alle in dieser
// Datei. Ihre Ergebnisse gehen als Werte an archive.Vorschau, damit die
// Urteils-Logik ohne git pruefbar bleibt.
func gitStatusPorcelain(root string) (string, error) {
	b, err := gitLesend(root, "status", "--porcelain")
	if err != nil {
		return "", err
	}
	return string(b), nil
}

// gitLsFiles liefert den rohen Suchraum-Eingang fuer alle drei Leser: jeden
// Pfad, den der Index fuehrt, ohne Dateityp-Einschraenkung. Alle drei bekommen
// dieselbe Liste — die Vorschau sieht damit denselben Verweis, den der Lauf
// umhaengt. Ausgenommen wird nichts an dieser Stelle: `Haenger` filtert sie
// ueber archive.AusgenommenePfade, `VerweisFund`/`Nachziehen` zusaetzlich
// ueber archive.AusgenommenePfadeNachzug (docs/plan/adr, ADR-0042
// Festlegung 2). -z, weil ein Dateiname ein Zeilenende tragen darf.
func gitLsFiles(root string) ([]string, error) {
	b, err := gitLesend(root, "ls-files", "-z")
	if err != nil {
		return nil, err
	}
	return strings.FieldsFunc(string(b), func(r rune) bool { return r == 0 }), nil
}

// gitAbstammung liest die Werte der Grenze aus der Commit-Abstammung (ADR-0081
// Festlegungen 1, 4 und 5): den Shallow-Status, je Pfad, den
// archive.AbstammungsPfade nennt, den Add-Commit, und je Grenz-Commit die Menge
// seiner Vorfahren. Ohne Ergebnisnotiz in done/ nennt die Operation keinen Pfad,
// und kein git-Aufruf laeuft. Ein Pfad ohne Add-Commit bekommt keinen Eintrag;
// die Operation sperrt dann. Die Klasse eines Slice entscheidet internal/archive.
// Gedeckt von TestArchiveWelleEchtGrenzeLaesstDenSpaetenSliceLiegen und
// TestArchiveWelleEchtSperrtImFlachenKlon.
func gitAbstammung(root string) (archive.Abstammung, error) {
	a := archive.Abstammung{Add: map[string]string{}, Vorfahren: map[string]map[string]bool{}}
	ergebnisse, slices, err := archive.AbstammungsPfade(root)
	if err != nil || len(ergebnisse) == 0 {
		return a, err
	}
	flach, err := gitLesend(root, "rev-parse", "--is-shallow-repository")
	if err != nil {
		return a, err
	}
	a.Flach = strings.TrimSpace(string(flach)) == "true"
	for _, p := range append(append([]string{}, ergebnisse...), slices...) {
		c, err := gitLesend(root, "log", "-1", "--no-renames", "--diff-filter=A", "--format=%H", "--", p)
		if err != nil {
			return a, err
		}
		if h := strings.TrimSpace(string(c)); h != "" {
			a.Add[p] = h
		}
	}
	for _, p := range ergebnisse {
		g := a.Add[p]
		if g == "" || a.Vorfahren[g] != nil {
			continue
		}
		liste, err := gitLesend(root, "rev-list", g)
		if err != nil {
			return a, err
		}
		menge := map[string]bool{}
		for _, h := range strings.Fields(string(liste)) {
			menge[h] = true
		}
		a.Vorfahren[g] = menge
	}
	return a, nil
}

// gitLesend startet git mit Kontext-Timeout und gibt stdout zurueck.
func gitLesend(root string, args ...string) ([]byte, error) {
	ctx, cancel := context.WithTimeout(context.Background(), 30*time.Second)
	defer cancel()
	b, err := exec.CommandContext(ctx, "git", append([]string{"-C", root}, args...)...).Output()
	if err != nil {
		return nil, fmt.Errorf("git %s: %w", strings.Join(args, " "), err)
	}
	return b, nil
}
