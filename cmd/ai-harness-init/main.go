// Command ai-harness-init bootstrappt ein bestehendes Git-Repo mit dem
// AI-Harness-Prozess. bootstrap() fuehrt die Kette in drei Phasen aus:
// (1) Sprachskelett deterministisch generieren (slice-023) -> (2) Baseline
// vendoren (slice-022a) -> (3) emittieren (Doc-Gate, Verifier, Template-Baseline,
// Durchsetzung, Commands, Aggregator, Skelett-Verdrahtung).
//
// IDEMPOTENZ-KLASSIFIKATION (slice-038, ADR-0007): das Pre-Flight-refuse-Modell
// (slice-025) ist gefallen. Jede emittierte Datei traegt genau eine Klasse —
// KONVERGENT (tool-eigene Infrastruktur: bei jedem Lauf kanonisch neu geschrieben,
// heilt Drift/Baseline-Bump, prunt nie) oder SKIP-IF-PRESENT (Adopter-Boden:
// Doc-Chain/README/Skelett-Code, nur geschrieben wenn abwesend, nie clobbern). Ein
// zweiter Lauf ist damit IDEMPOTENT (Exit 0), ohne --force und ohne Refuse. Die
// Klassen leben in den Emittern (internal/emit, internal/wire, internal/fetch).
package main

import (
	"context"
	"errors"
	"flag"
	"fmt"
	"io"
	"io/fs"
	"os"
	"path/filepath"
	"strings"
	"time"

	"github.com/pt9912/ai-harness-init/internal/emit"
	"github.com/pt9912/ai-harness-init/internal/fetch"
	"github.com/pt9912/ai-harness-init/internal/gen"
	"github.com/pt9912/ai-harness-init/internal/wire"
)

const usage = `ai-harness-init — bootstrappt ein Git-Repo mit dem AI-Harness-Prozess.

Verwendung:
  ai-harness-init [--lang <sprache>] [--arch <arch>] [--name <name>] <zielordner>
  ai-harness-init add-lang <sprache> <pfad> [--arch <arch>]
  ai-harness-init span-emit
  ai-harness-init span-report [<ablageort>]
  ai-harness-init archive-welle [--vorschau] <wave-id>
  ai-harness-init archive-lesen <archiv.zip> [eintrag...]
  ai-harness-init vendor-baseline <tag> <sha256>
  ai-harness-init --version
  ai-harness-init --licenses

<zielordner> ist das Git-Repo, das der Init-Bootstrap einrichtet — er loest sein
Ziel aus DIESEM Argument, nie aus dem Arbeitsverzeichnis. Das Standard-flag-Paket
parst Flags nur vor dem ersten Positionsargument: Flags stehen darum vor dem
Zielordner. Ohne Argument bricht der Lauf LAUT mit dieser Usage ab (Exit 2,
fail-closed) — er startet keinen stillen Init-Pfad gegen das Repo, in dem er
steht. Der Zielordner muss ein bestehendes Git-Repo sein; alles andere bricht
ebenfalls laut (Exit 2), bevor etwas geschrieben wird.

Der Init-Lauf ist IDEMPOTENT: ein zweiter Lauf ist Exit 0. Die kanonischen
Teile der Infrastruktur (Regelwerk, Makefile mit Bausteinen, Skripte, Hook-Skripte)
werden auf den mitgelieferten Stand neu geschrieben; jede andere Datei — die
Pruef-Konfiguration .d-check.yml, .golangci.yml, das Dockerfile, die Rollen-Anweisungen,
die Doc-Chain, README, Skelett-Code — wird nur an einem freien Pfad angelegt und bleibt
sonst unberuehrt. Kein --force noetig, kein Refuse. Die Aufteilung Datei fuer Datei steht
im Benutzerhandbuch, Abschnitt "Ein Repository erneut aufsetzen".

Init-Flags:
  --lang        Zielsprache (optional; ohne → sprach-agnostischer Init, doc-only-Gate).
                --lang <X> = Init + ein add-lang(<X>, .) als One-Shot-Kurzform.
  --arch        Ziel-Architektur des Skeletts (flat|hexagonal|hexslice, Default flat; nur
                mit --lang wirksam). hexagonal = die drei klassischen Schichten
                core/port/adapter, hexslice = HexSlice mit Use-Case-Slices.
                Welche Architekturen eine SPRACHE traegt, sagt die
                Fehlermeldung bei einer nicht getragenen Kombination.
  --name        Projektname (optional)
  -h, --help    diese Hilfe anzeigen

Fassungs-Auskunft:
  ai-harness-init --version
  ai-harness-init --licenses
  Meldet die Fassung des geschnittenen Tags, die der Release-Bau per ldflags
  injiziert hat. Ein Bau ohne Injektion — der Quell-Bau, ein plain go build —
  meldet den Fehlt-Fall laut mit Exit 2: nicht leer, nicht der Pin-Stand des
  Makefiles.

Subkommando add-lang <sprache> <pfad>:
  Fuegt einem bereits gebootstrappten Repo ein Sprachmodul hinzu (WIEDERHOLBAR, Mono-Repo):
  Skelett unter <pfad> + Code-Gate-Fragment harness/mk/<modul>.mk + blocked/<sprache>.
  <pfad>=. verortet am Repo-Root.

Subkommando span-emit:
  Liest eine Hook-Payload von stdin und schreibt EINEN Span in den gitignorierten
  Zustands-Bereich (.harness/state/spans/ unter der Repo-Wurzel). stdout bleibt leer,
  der Exit-Code ist auf 0 geklemmt — ein Hook darf den Lauf, den er
  beobachtet, nicht blockieren.

Subkommando span-report [<ablageort>]:
  Rechnet aus dem Span-Bestand eine Token-Bilanz je Rolle auf stdout. Ohne Argument
  der Ablageort unter der Repo-Wurzel des Arbeitsverzeichnisses. Ein Bericht, kein
  Gate: er prueft nichts und faerbt nichts rot.

Subkommando archive-welle [--vorschau] <wave-id>:
  Archiviert die Zeitdokumente einer geschlossenen Welle: Slice-Dateien,
  Welle-Plan und Review-Reports wandern nach done/<wave-id>/archive.zip, an der
  Stelle von Slice und Plan bleibt je ein gekuerzter Stub aus der vendored
  Vorlage, an der Stelle des Review-Reports ein Stub aus der repo-eigenen
  Vorlage an unveranderter Adresse. Verlangt einen sauberen Arbeitsbaum, setzt
  zwei getrennte Commits (reiner Move, dann Inhalt) und bricht an jeder Sperre
  ab, bevor er etwas anfasst. Mit --vorschau wird nur gesagt, was der Lauf taete.

Subkommando archive-lesen <archiv.zip> [eintrag...]:
  Liest ein Archiv am Host: jeden Eintrag bis zum Ende (der CRC-Vergleich liegt
  am Ende des Lesens) und die Namensliste des Archivs auf stdout. Leseprobe
  hinter einem abgeschlossenen Lauf, ohne Vergleich gegen Quellen — die
  Rueckleseprobe des Traegers (archive-welle) haelt die Bytes gegen seine
  Quellen und gilt fuer den Zeitpunkt der Probe; dieses Unterkommando liest die
  Datei, die der Lauf hinterlassen hat. Ein Befund endet laut mit Exit 1.

Subkommando vendor-baseline <tag> <sha256>:
  Legt den vendored Baum DIESES Repos (.harness/baseline/<tag>/) aus dem
  verifizierten Release-Asset an — sha256 gegen <sha256> pruefen, regelwerk/
  UND templates/ entpacken, SHA256SUMS schreiben. KONVERGENT: ein
  vorhandenes <tag>-Verzeichnis, das GENAU <tag> heisst, wird ersetzt. Liegt
  statt dessen ein ANDERER Tag da (Tag-Bump), bricht der Lauf VOR jedem
  Zugriff ab, statt ein zweites Verzeichnis anzulegen. Bricht der sha256-Pin,
  bleibt ein bestehender Baum ebenso unveraendert.

Umgebung (bewusster Opt-in-Override der gepinnten Werte):
  COURSE_TAG        Kurs-Version für die Baseline (Regelwerk + Templates)
  BASELINE_SHA256   erwarteter sha256 des Baseline-Assets
  DCHECK_IMAGE      d-check-Tag-Referenz
  DCHECK_DIGEST     d-check-Digest (sticht den Tag)
  A_CHECK_IMAGE     a-check-Tag-Referenz (Arch-Gate, nur bei geschichtetem --arch)
  A_CHECK_DIGEST    a-check-Digest (sticht den Tag)
  SKEL_<LANG>_VERSION  Toolchain-Version des Skeletts je Sprache (SKEL_GO_VERSION, SKEL_CPP_VERSION,
                       SKEL_KOTLIN_VERSION = Tag des gradle-Images;
                       SKEL_JAVA_VERSION = Tag des gradle-Images;
                       SKEL_PYTHON_VERSION = Tag des python-Images (<ver>-slim);
                       SKEL_CSHARP_VERSION = Tag des dotnet-sdk-Images (<major>.<minor>[.<patch>]);
                       Default gepinnt, deterministisch)
  AI_HARNESS_INIT_BASELINE_URL_BASE  Basis-URL des Baseline-Fetches (Default: der gepinnte
                       GitHub-Release-Pfad des Kurses). Nur für Tests/Entwicklung gedacht —
                       aendert NICHT den sha256-Pin: BASELINE_SHA256 wird unbedingt geprueft,
                       unabhaengig von der Fetch-Quelle.
`

// sources buendelt die injizierbare Netz-Quelle des Bootstraps — nur noch die
// Baseline; das Sprachskelett generiert internal/gen lokal (slice-023, ADR-0005
// Tool-als-Quelle) — samt dem erwarteten Baseline-Pin. Als Struct, damit die
// Folge-Slices die run()-Signatur nicht bei jeder neuen Quelle erneut brechen.
type sources struct {
	baseline    fetch.AssetFetch // Regelwerk + Templates (LH-FA-09)
	baselineSHA string           // erwarteter sha256 des Baseline-Assets (LH-QA-02)
	// archMK liefert das Arch-Gate-Fragment (`a-check --print-mk`, slice-046). Injiziert
	// wie die Baseline-Quelle, weil der add-lang-Pfad — anders als der Bootstrap —
	// netzlose ERFOLGS-Faelle hat, die sonst an Docker haengen wuerden.
	archMK emit.PrintMK
	// docMK liefert das Doc-Gate-Fragment (`d-check --print-mk`); injiziert, damit der
	// Bootstrap-Erfolgsfall netzlos testbar ist.
	docMK emit.PrintMK
}

// run parst die Argumente und liefert den Exit-Code. Ein-/Ausgabe, das
// Arbeitsverzeichnis des add-lang-Zweigs und die Netz-Quellen sind injiziert, damit
// die Fehler- und Emit-Pfade ohne Prozess-Exit, ohne CWD-Mutation und ohne Netz
// testbar sind. Exit-Codes: 0 = Erfolg, 2 = Aufruf-/Argument-Fehler (Usage),
// 1 = Emit-Fehler zur Laufzeit; `--version` ohne Injektion endet ebenfalls mit 2 —
// eine Meldung ueber den Zustand des Binary, keine Usage (ADR-0063 Festlegung 2).
//
// DER INIT-PFAD LOEST SEIN ZIEL AUS DEM ARGUMENT, NICHT AUS targetDir (LH-FA-01):
// der erste Positionsargument IST der Zielordner, und bootstrap() richtet das
// Git-Repo dort ein. Ohne Positionsargument bricht der Lauf laut mit der Usage ab
// (fail-closed) — es gibt keinen Default mehr, der still aufs Arbeitsverzeichnis
// faellt. targetDir ist damit der Kanal des add-lang-Zweigs: `add-lang` richtet
// sein Modul am bereits gebootstrappten Repo des Arbeitsverzeichnisses ein; fuer
// den Init-Pfad bleibt der Parameter unbenutzt, und run() nimmt ihn nur noch
// fuer add-lang entgegen.
//
// GRENZE: vier Unterkommandos erreichen diese Funktion nicht — die zwei der
// ERFASSUNG (`span-emit`, `span-report`), `archive-welle` und
// `vendor-baseline`; main() zweigt sie vorher ab. Fuer den Schreiber ist die
// Stelle tragend (seine Klemme muss den ganzen Prozess ueberdecken). Fuer die
// drei anderen loesen ihre Repo-Wurzel sich selbst auf — `add-lang` nimmt das
// injizierte Arbeitsverzeichnis. Wer run() direkt mit einem der vier Namen ruft,
// bekommt Exit 2 — hier ist der Name ein Positionsargument, und mehr als eines
// ist ein Aufruf-Fehler.
func run(args []string, targetDir string, src sources, stdout, stderr io.Writer) int {
	// Subkommando-Dispatch (slice-037): `add-lang <sprache> <pfad>` ist der wiederholbare
	// Mono-Repo-Pfad; alles andere ist der Default-Init. Die Unterscheidung steht VOR dem
	// Flag-Parsing, weil add-lang Positionsargumente traegt, der Init nur Flags.
	if len(args) > 0 && args[0] == "add-lang" {
		return runAddLang(args[1:], targetDir, src, stdout, stderr)
	}

	// FAESSUNGS-AUSKUNFT (ADR-0063 Festlegung 2): `--version` allein ist ein
	// gefuehrter Ausgang im Dispatch, kein Fall im Init-Pfad — er startet keinen
	// Bootstrap und verlangt keinen Zielordner. Die Form ist exakt, beides die
	// Schraegstrich-Fassungen des std-flag-Pakets: mit einem weiteren Argument
	// faellt `--version` durchs Flag-Parsen und bricht am unbekannten Flag laut
	// (Exit 2) — der Name wird nicht erraten, dieselbe Abgrenzung wie bei den
	// Unterkommando-Namen weiter unten. Ohne Injektion meldet der Ausgang den
	// Fehlt-Fall laut mit Exit 2 statt still zu starten
	// (TestVersionFehltFallIstLaut).
	if len(args) == 1 && (args[0] == "--version" || args[0] == "-version") {
		return runVersion(stdout, stderr)
	}

	if len(args) == 1 && args[0] == "--licenses" {
		fmt.Fprintln(stdout, "Goldmark")
		fmt.Fprint(stdout, goldmarkLicense)
		return 0
	}

	fs := flag.NewFlagSet("ai-harness-init", flag.ContinueOnError)
	fs.SetOutput(io.Discard) // Ausgabe/Streams steuern wir selbst

	lang := fs.String("lang", "", "Zielsprache (optional)")
	name := fs.String("name", "", "Projektname")
	arch := fs.String("arch", gen.DefaultArch, "Ziel-Architektur des Skeletts (flat|hexagonal|hexslice; nur mit --lang)")

	switch err := fs.Parse(args); {
	case err == flag.ErrHelp:
		// --help / -h → Usage auf stdout, Exit 0.
		fmt.Fprint(stdout, usage)
		return 0
	case err != nil:
		// unbekanntes Flag u. a. → Usage auf stderr, Exit 2.
		fmt.Fprintln(stderr, "Fehler:", err)
		fmt.Fprint(stderr, usage)
		return 2
	}

	// ZIELORDNER (LH-FA-01): der erste Positionsargument IST das Ziel-Repo, das der
	// Init-Bootstrap einrichtet; sein Ziel loest sich aus DEM Argument, nie aus dem
	// Arbeitsverzeichnis. OHNE Positionsargument bricht der Lauf LAUT mit der Usage
	// ab (Exit 2, fail-closed) — er faellt NICHT aufs Arbeitsverzeichnis zurueck und
	// startet keinen stillen Init-Pfad gegen das Repo, in dem der Traeger steht:
	// der Defekt der Register-Beobachtung
	// ohne-argument-startet-das-werkzeug-den-init-pfad (BEO-ALL) ist hier
	// geschlossen. TestRun_OhneZielordnerBrichtLaut haelt die Meldung und die
	// Leere des Ziels, TestUnfallVektor_OhneArgumentImRepoWurzel den Vektor am
	// Prozess.
	//
	// MEHR ALS EIN Positionsargument ist ein Aufruf-Fehler, und die Meldung nennt
	// das Token. Das ist die Sperre fuer den vertippten Unterkommando-Namen in der
	// Form mit Extra-Argument (`archive-welle` ohne e, plus welle-id): der Name
	// trifft den switch in main() nicht und kommt hier als zweites Positionsargument
	// an. Die Sperre fuer die Form OHNE Extra-Argument lebt im Git-Repo-Check unten
	// — ein vertippter Name ohne Extra-Argument ist dort kein bestehendes Git-Repo
	// und bricht ebenso laut, nichts geschrieben. Die Aufrufer, die solche Namen aus
	// einer zweiten Quelle beziehen, sind das Makefile-Ziel `archive-welle` und die
	// Hooks in `.claude/settings.json`; beide Quellen haelt
	// test/unterkommando-kopplung.bats an den Dispatch in main(). Am Hook-Kanal ist
	// der Exit 2 von hier zugleich der Wert, mit dem ein Hook blockiert — die
	// Klemme aus ADR-0011 Festlegung 6 sitzt in spanEmit() und liegt dahinter
	// (s. den Block in main()). Gedeckt von TestInitPfadNimmtDenZielordnerUndSonstNurFlags;
	// test/mutations/253-archive-welle-go-init-pfad-positionsargument.sh nimmt die
	// Mehrfach-Sperre weg.
	//
	// ABGRENZUNG: der Name wird nicht auf Aehnlichkeit zu einem bekannten
	// geprueft und keiner erraten. Ein einzelnes Positionsargument wird als
	// Zielordner gelesen — ein Name, der wie ein Unterkommando aussieht, ist damit
	// ein gueltiger Zielordner-Name; die Meldung des Mehrfach-Falls nennt das Token
	// und druckt die Usage, die jedes Unterkommando fuehrt
	// (TestUsageNenntAlleVierUnterkommandos).
	if fs.NArg() == 0 {
		fmt.Fprintln(stderr, "Fehler: kein Zielordner angegeben — der Init-Bootstrap loest sein Ziel aus dem Argument, nicht aus dem Arbeitsverzeichnis.")
		fmt.Fprint(stderr, usage)
		return 2
	}
	if fs.NArg() > 1 {
		fmt.Fprintf(stderr, "Fehler: unbekanntes Argument %q — der Init-Pfad nimmt den Zielordner und sonst nur Flags; Unterkommandos siehe unten\n", fs.Arg(0))
		fmt.Fprint(stderr, usage)
		return 2
	}

	// Der Zielordner muss ein bestehendes Git-Repo sein (LH-FA-01): der Bootstrap
	// richtet ein Git-Repo ein, kein freies Verzeichnis. Fail-closed VOR jedem
	// Schreibzugriff — ein Nicht-Repo bricht laut mit Exit 2, und der Lauf
	// beruehrt das Ziel nicht.
	ziel := fs.Arg(0)
	if !istGitRepo(ziel) {
		fmt.Fprintf(stderr, "Fehler: Zielordner %q ist kein bestehendes Git-Repo (fehlendes oder unlesbares .git) — der Init-Bootstrap braucht eines.\n", ziel)
		fmt.Fprint(stderr, usage)
		return 2
	}

	// --lang ist OPTIONAL (slice-035, ADR-0007): fehlt es, laeuft der Bootstrap
	// sprach-agnostisch (doc-only-Gate, kein Skelett). Der fruehere Exit 2 (LH-FA-01
	// Negative-AC „fehlt --lang") ist mit ADR-0007 gefallen. --arch (slice-045b) waehlt
	// das Code-Layout des Skeletts (Default flat = byte-identisch); ohne --lang ist es
	// mangels Skelett inert. Unbekannte Sprache/Architektur und unbekannte Flags liefern
	// weiter Exit 2 (via bootstrap/Parse).
	return bootstrap(ziel, *lang, *name, *arch, src, stdout, stderr)
}

// istGitRepo meldet, ob dir die Wurzel eines bestehenden Git-Repos ist: ein
// Verzeichnis, das einen .git-Eintrag traegt — Verzeichnis oder Datei, denn ein
// Worktree fuehrt .git als Datei. Netzlos, ohne git-Aufruf, fail-closed Richtung
// "kein Repo": ein unlesbarer oder fehlender Eintrag ist kein Repo.
func istGitRepo(dir string) bool {
	_, err := os.Stat(filepath.Join(dir, ".git"))
	return err == nil
}

const addLangUsage = `ai-harness-init add-lang <sprache> <pfad> [--arch <arch>]

Fuegt einem bereits gebootstrappten Repo ein Sprachmodul hinzu (WIEDERHOLBAR, Mono-Repo):
generiert das Skelett unter <pfad>, dropt das Code-Gate-Fragment harness/mk/<modul>.mk
(Build-Kontext <pfad>) und das blocked/<sprache>-Fragment. Mehrere Aufrufe ergeben ein
Mono-Repo. <pfad>=. verortet am Repo-Root. Idempotent: das Fragment/blocked
wird konvergent kanonisch geschrieben, vorhandener Skelett-Code bleibt unberuehrt.

Argumente:
  <sprache>   Zielsprache (gen-Profil: go, cpp, kotlin, java, python, csharp)
  <pfad>      Zielort des Moduls (. = Repo-Root)
  --arch      Ziel-Architektur (flat|hexagonal|hexslice, Default flat).
              Eine von der Sprache nicht getragene Architektur (z.B. cpp+hexagonal) -> Exit 2
              mit der Liste, die DIESE Sprache traegt. Ein geschichtetes Layout dropt
              zusaetzlich das Architektur-Gate (.a-check.yml + a-check.mk +
              harness/mk/arch-<modul>.mk); flat bekommt keines (kein Gate ueber leerem
              Pruefbereich) und bleibt damit Docker-frei.
`

// runAddLang parst `add-lang <sprache> <pfad>` und liefert den Exit-Code (0 = Erfolg,
// 2 = Aufruf-Fehler, 1 = Laufzeit-Fehler). Genau zwei Positionsargumente, keine Flags.
func runAddLang(args []string, targetDir string, src sources, stdout, stderr io.Writer) int {
	if len(args) == 1 && (args[0] == "-h" || args[0] == "--help") {
		fmt.Fprint(stdout, addLangUsage)
		return 0
	}
	// --arch <arch> ist ein OPTIONALES Flag NACH den zwei Positionsargumenten (slice-045b) —
	// das Standard-flag-Paket parst Flags nur VOR dem ersten Positionsargument, also von Hand
	// heraustrennen. Der Rest muss genau die zwei Positionsargumente sein.
	arch := gen.DefaultArch
	var pos []string
	for i := 0; i < len(args); i++ {
		switch a := args[i]; {
		case a == "--arch":
			if i+1 >= len(args) {
				fmt.Fprintln(stderr, "Fehler: --arch braucht einen Wert")
				fmt.Fprint(stderr, addLangUsage)
				return 2
			}
			arch = args[i+1]
			i++
		case strings.HasPrefix(a, "--arch="):
			arch = strings.TrimPrefix(a, "--arch=")
		default:
			pos = append(pos, a)
		}
	}
	if len(pos) != 2 || strings.HasPrefix(pos[0], "-") || strings.HasPrefix(pos[1], "-") {
		fmt.Fprintln(stderr, "Fehler: add-lang braucht genau <sprache> und <pfad> (optional --arch <arch>)")
		fmt.Fprint(stderr, addLangUsage)
		return 2
	}
	// pos[0]=sprache(lang), pos[1]=pfad(path). addLang nimmt (targetDir, path, lang, arch, …).
	return addLang(targetDir, pos[1], pos[0], arch, src, stdout, stderr)
}

// addLang fuehrt das add-lang-Subkommando aus (slice-037/038, wiederholbar/Mono-Repo,
// idempotent): Skelett generieren -> platzieren (skip-if-present) + Fragment + blocked
// (beide konvergent). Kein Pre-Flight-refuse mehr (slice-038): die Idempotenz-Klassen
// erledigen das Kollisions-Handling je Datei. Netzlos: add-lang setzt einen bereits
// gebootstrappten Aggregator voraus (Root-Makefile mit include harness/mk/*.mk).
func addLang(targetDir, path, lang, arch string, src sources, stdout, stderr io.Writer) int {
	// Containment (Review-M-1): <pfad> ist das erste nutzer-kontrollierte Ziel, das
	// wire.Place erreicht. Ein absoluter Pfad oder ein `..`-Ausbruch schriebe Skelett-
	// Dateien AUS dem Ziel-Repo heraus. Fail-fast mit Exit 2, bevor etwas generiert wird.
	if clean := filepath.ToSlash(filepath.Clean(path)); filepath.IsAbs(path) || clean == ".." || strings.HasPrefix(clean, "../") {
		fmt.Fprintln(stderr, "Fehler: <pfad> muss innerhalb des Repos liegen (kein absoluter Pfad, kein ..).")
		return 2
	}
	// Vorbedingung: der Aggregator (Root-Makefile) muss existieren — sonst wird das
	// Fragment nicht verdrahtet (kein `make gates`). Freundlicher Abbruch statt Halbstand.
	switch _, err := os.Stat(filepath.Join(targetDir, emit.MakefilePath)); {
	case errors.Is(err, fs.ErrNotExist):
		fmt.Fprintln(stderr, "Fehler: kein Aggregator ("+emit.MakefilePath+") — zuerst `ai-harness-init` (Init) im Repo laufen lassen.")
		return 1
	case err != nil:
		fmt.Fprintln(stderr, "Fehler:", err)
		return 1
	}

	version := skelVersion(lang)
	skelDir := filepath.Join(targetDir, ".harness", "skeleton")
	// Skelett generieren — fail-fast Sprach- UND Arch-Validierung (unbekannte Sprache oder
	// sprach-fremde Architektur -> Exit 2 mit Liste; slice-045b, INFO-1).
	if err := gen.GenerateArch(skelDir, lang, version, arch); err != nil {
		fmt.Fprintln(stderr, "Fehler:", err)
		return callExitCode(err)
	}
	if err := wireLang(targetDir, skelDir, path, lang, version, arch, src.archMK); err != nil {
		fmt.Fprintln(stderr, "Fehler:", err)
		return 1
	}
	// Das neue Fragment bringt Targets mit; der Werkzeug-Teil des Gate-Index zieht im selben
	// Lauf nach.
	bericht, err := emit.WerkzeugIndex(targetDir)
	if err != nil {
		fmt.Fprintln(stderr, "Fehler:", err)
		return 1
	}
	fmt.Fprintf(stdout, "ai-harness-init: add-lang %s nach %s — Skelett + harness/mk/%s.mk + %s.\n",
		lang, path, gen.ModuleName(path, lang), emit.BlockedFragmentPath(lang))
	meldeWerkzeugIndex(stdout, bericht)
	return 0
}

// meldeWerkzeugIndex nennt auf stdout, was der Lauf am Werkzeug-Teil des Gate-Index neu
// gefuehrt hat: je neuem Target eine Zeile, ein neues Gate (Zeile der Gate-Tabelle, ohne Marke
// `kein Gate`) mit der Marke `NEUES GATE` vorn, danach ein Satz, dass das Doku-Gate keines davon
// meldet. Ohne neues Target keine dieser Zeilen; im Erstlauf eine Zeile mit den Zahlen statt
// Einzelzeilen (emit.WerkzeugIndex, ERSTLAUF). Grenze: die Gate-Eigenschaft ist die
// Klassifikation des Index (GATE_CHECKS und `gates`), nicht ein Lauf von `make gates`; ein
// entfallenes Target nennt die Meldung nicht. Gehalten von TestRun_AddLangMeldetNeueTargets
// (add-lang) und TestRun_BootstrapMeldetNeueTargets (Bootstrap).
func meldeWerkzeugIndex(stdout io.Writer, b emit.WerkzeugIndexBericht) {
	if b.Erstlauf {
		fmt.Fprintf(stdout, "ai-harness-init: %s angelegt — %d Targets, davon %d in der Gate-Tabelle; ohne vorigen Stand keine Einzelnennung.\n",
			emit.WerkzeugIndexPath, b.Targets, b.Gates)
		return
	}
	if len(b.Neu) == 0 {
		return
	}
	for _, t := range b.Neu {
		if t.Gate {
			fmt.Fprintf(stdout, "ai-harness-init: >>> NEUES GATE: make %s — neu in der Gate-Tabelle von %s.\n", t.Name, emit.WerkzeugIndexPath)
		} else {
			fmt.Fprintf(stdout, "ai-harness-init: neues Target: make %s (kein Gate) — Zeile in %s.\n", t.Name, emit.WerkzeugIndexPath)
		}
	}
	fmt.Fprintf(stdout, "ai-harness-init: %d neue Zeile(n) in %s — das Doku-Gate meldet sie nicht; sichtbar sind sie hier und im Diff dieser Datei.\n",
		len(b.Neu), emit.WerkzeugIndexPath)
}

// wireLang platziert das gestagte Skelett am Zielort <pfad> (skip-if-present: Skelett-Code
// ist Adopter-Boden) und ergaenzt sein Code-Gate-Fragment (harness/mk/<modul>.mk, konvergent
// — kanonisch neu geschrieben), das Arch-Gate (KONDITIONAL, slice-046) + das
// blocked/<lang>-Fragment (konvergent). Gemeinsamer Kern des --lang-One-Shots (Phase 4,
// <pfad>=".") und des add-lang-Subkommandos (beliebiger <pfad>) — beide Eintrittspunkte
// tragen damit dieselbe Arch-Gate-Bedingung, statt sie zweimal zu formulieren.
func wireLang(targetDir, skelDir, path, lang, version, arch string, archMK emit.PrintMK) error {
	if err := wire.Place(skelDir, filepath.Join(targetDir, filepath.FromSlash(path))); err != nil {
		return err
	}
	frag, err := codeGateFragmentFor(targetDir, path, lang, version)
	if err != nil {
		return err
	}
	// Das Code-Gate-Fragment ist KONVERGENT (slice-038): kanonisch neu schreiben
	// (os.WriteFile ueberschreibt), kein Refuse, 0644 (kein Exec-Bit -> kein Chmod noetig).
	fragRel := filepath.Join("harness", "mk", gen.ModuleName(path, lang)+".mk")
	dst := filepath.Join(targetDir, fragRel)
	if err := os.MkdirAll(filepath.Dir(dst), 0o755); err != nil {
		return fmt.Errorf("%s anlegen: %w", filepath.ToSlash(filepath.Dir(fragRel)), err)
	}
	if err := os.WriteFile(dst, []byte(frag), 0o644); err != nil {
		return fmt.Errorf("%s schreiben: %w", filepath.ToSlash(fragRel), err)
	}
	// Inventar-Zeilen des Tool-/Versions-Checks (erster Check der Gates-Kante,
	// ADR-0109): der Bootstrap haengt die Sprach-Zeilen ans emittierte Inventar an —
	// Soll abgeleitet vom Pin im Fragment (emit.EnvironmentMk/goGateFragment). Der
	// Lauf ist konvergent und dedupliert je Werkzeugname (emit.EnsureInventoryRows).
	if _, err := emit.EnsureInventoryRows(targetDir, gen.InventoryRows(lang, version)); err != nil {
		return fmt.Errorf("inventar-Zeilen %s: %w", filepath.ToSlash(fragRel), err)
	}
	// Arch-Gate KONDITIONAL (slice-046, LH-FA-07/LH-QA-01): nur wenn (lang, arch) ein
	// schichten-tragendes Layout rendert, gibt es einen Pruefbereich — sonst waere
	// a-check ein Gate ueber leerer Flaeche. gen entscheidet das (dieselbe Quelle wie
	// die Rollen-Pfade), cmd verdrahtet nur.
	if cfg, ok := gen.ArchGateConfig(lang, arch); ok {
		archOpts := emit.Options{
			Image:  envOr("A_CHECK_IMAGE", emit.DefaultArchImage),
			Digest: envOr("A_CHECK_DIGEST", emit.DefaultArchDigest),
		}
		// Eigenes Zeitbudget fuer den `a-check --print-mk`-Lauf (wie emitAll es fuer
		// DocGate haelt): der flache Pfad bleibt davon unberuehrt: er kommt hier nie an
		// und damit ohne Docker/Netz aus (slice-037-Eigenschaft).
		ctx, cancel := context.WithTimeout(context.Background(), 120*time.Second)
		defer cancel()
		if err := emit.ArchGate(ctx, targetDir, cleanRel(path), gen.ModuleName(path, lang), cfg, archOpts, archMK); err != nil {
			return err
		}
	}
	return emit.BlockedFragment(targetDir, lang)
}

// cleanRel normalisiert den Modul-Pfad zu einem slash-Relpfad ("" -> "."), damit der
// Emitter Root und Unterverzeichnis unterscheiden kann, ohne den Aufrufer-String zu raten.
func cleanRel(path string) string {
	if path == "" {
		return "."
	}
	return filepath.ToSlash(filepath.Clean(path))
}

// codeGateFragmentFor liefert den Fragment-Inhalt fuer lang am Zielpfad. Am Root in der
// gemischten Fassung, sobald ein zweites Sprach-Fragment am Root liegt
// (harness/mk/<andere>.mk): die unscoped Ziele test/lint/build bekommen dort nur
// Praezedenz-Erweiterungen ohne eigenes Rezept, und make test/lint/build bedient beide
// Sprach-Kontexte ohne Rezept-Ueberschreibung. Geprueft wird bei jedem Aufruf nur, ob am
// Root JETZT ein anderes Sprach-Fragment liegt — welches der beiden Fragmente das eigene
// Rezept traegt, haengt damit vom Verlauf der add-lang-Aufrufe ab, nicht davon, wer zuerst
// geschrieben hat. Ohne zweites Root-Fragment die Root- bzw. Subdir-Fassung wie bisher;
// ein Stat-Fehler ausser Nicht-Existenz bricht ab, statt die Fassung still zu waehlen.
func codeGateFragmentFor(targetDir, path, lang, version string) (string, error) {
	frag, err := gen.CodeGateFragment(lang, path, version)
	if err != nil {
		return "", err
	}
	if cleanRel(path) != "." {
		return frag, nil
	}
	for _, other := range gen.FragmentLangs() {
		if other == lang {
			continue
		}
		switch _, statErr := os.Stat(filepath.Join(targetDir, "harness", "mk", other+".mk")); {
		case statErr == nil:
			return gen.CodeGateFragmentMixed(lang, path, version)
		case !errors.Is(statErr, fs.ErrNotExist):
			return "", fmt.Errorf("harness/mk/%s.mk pruefen: %w", other, statErr)
		}
	}
	return frag, nil
}

// bootstrap fuehrt die Kette in drei Phasen aus (Ueberblick im Package-Doc): (1) Skelett
// generieren, (2) Baseline holen (konvergent), (3) emittieren (jede Datei mit ihrer
// Idempotenz-Klasse). Seit slice-038 gibt es keinen Pre-Flight-refuse mehr; die
// Fehlerpfade DRUCKEN UND RETURNEN im selben Block (der Beobachtungswert ist an die
// Wirkung gebunden — eine Mutation, die nur den Abbruch entfernt, entfernt auch die Meldung).
func bootstrap(targetDir, lang, name, arch string, src sources, stdout, stderr io.Writer) int {
	tag := envOr("COURSE_TAG", fetch.DefaultTag)
	skelDir := filepath.Join(targetDir, ".harness", "skeleton")
	version := skelVersion(lang)
	baseDir := baselineDir(targetDir)
	ctx, cancel := context.WithTimeout(context.Background(), 120*time.Second)
	defer cancel()

	// --lang optional (slice-035, ADR-0007): ohne Sprache laeuft der Bootstrap
	// sprach-agnostisch — kein Skelett (gen/wire entfallen), aber Aggregator + die
	// sprach-agnostischen Fragmente + Durchsetzung werden emittiert, `make gates` ist
	// doc-only gruen (docs-check + baseline-verify + record-gates).
	hasLang := lang != ""

	// Phase 1 — Skelett ZUERST deterministisch generieren (ADR-0005 Tool-als-Quelle;
	// kein Netz) — das validiert die Sprache fail-fast (unbekannt -> Exit 2 mit Profil-
	// Liste; die --lang-Validierung hing bis slice-023 am Skelett-Fetch und darf nicht
	// ersatzlos verschwinden). Kein Pre-Flight-refuse mehr (slice-038): die Idempotenz-
	// Klassen erledigen das Kollisions-Handling je Datei, ein Re-Lauf ist idempotent.
	//
	// Toolchain-Version: gepinnter Default je Sprache (skelVersion), per SKEL_<LANG>_VERSION
	// explizit ueberschreibbar (deterministisch — der Nutzer nennt den Wert).
	if hasLang {
		if err := gen.GenerateArch(skelDir, lang, version, arch); err != nil {
			fmt.Fprintln(stderr, "Fehler:", err)
			return callExitCode(err)
		}
	}

	// Phase 2 — Baseline holen (LH-FA-09, sha256-Pin vor dem Entpacken). KONVERGENT
	// (slice-038): ein vorhandenes <tag>-Verzeichnis wird durch die kanonische Fassung
	// ersetzt (heilt Baseline-Bump), kein Refuse.
	if err := fetch.Baseline(ctx, baseDir, tag, src.baselineSHA, src.baseline); err != nil {
		fmt.Fprintln(stderr, "Fehler:", err)
		return 1
	}

	// Phase 3 — Emit. DocGate ZUERST (Docker-Lauf = reales Fehlerrisiko), dann Verifier,
	// Templates usw. Jede Datei traegt ihre Idempotenz-Klasse (slice-038, ADR-0007):
	// konvergent (tool-Infra, kanonisch neu) oder skip-if-present (Adopter-Boden, nie
	// clobbern). Ein zweiter Lauf ist damit idempotent (Exit 0), ohne Pre-Flight-refuse.
	opts := emit.Options{
		Image:  envOr("DCHECK_IMAGE", emit.DefaultImage),
		Digest: envOr("DCHECK_DIGEST", emit.DefaultDigest),
	}
	if err := emitAll(targetDir, skelDir, tag, name, lang, version, arch, hasLang, opts, src.archMK, src.docMK, stderr); err != nil {
		fmt.Fprintln(stderr, "Fehler:", err)
		return 1
	}
	// Der werkzeug-eigene Teil des Gate-Index liest die Make-Dateien, die emitAll geschrieben
	// hat — er steht darum nach ihm.
	bericht, err := emit.WerkzeugIndex(targetDir)
	if err != nil {
		fmt.Fprintln(stderr, "Fehler:", err)
		return 1
	}

	langNote := "sprach-agnostisch (doc-only Gate)"
	if hasLang {
		langNote = "--lang=" + lang + " (Skelett verdrahtet)"
	}
	fmt.Fprintf(stdout, "ai-harness-init: Bootstrap (Baseline %s vendored + Doc-Gate + Aggregator + Durchsetzung + Template-Baseline) — %s.\n", tag, langNote)
	meldeWerkzeugIndex(stdout, bericht)
	return 0
}

// emitAll fuehrt die Emit-Schritte (Phase 3) aus: Doc-Gate, Verifier, Templates, README,
// Durchsetzung, Commands, Rollen-Typen und den Aggregator (immer) — und nur mit Sprache
// die Skelett-Verdrahtung. Jeder Emitter traegt seine Idempotenz-Klasse (slice-038):
// konvergent (Enforce/Makefile/BaselineVerify/DocGate-Fragmente) oder skip-if-present
// (Templates/README/Commands/Rollen-Typen/Skelett). Erste fehlgeschlagene Stufe gewinnt;
// bootstrap druckt den Fehler einmal. DocGate zuerst (Docker-Lauf = reales Fehlerrisiko).
//
// notice ist der Kanal fuer einen Schritt, der AUSFAELLT, ohne den Bootstrap zu
// beenden — die Erfassungsschicht (ADR-0022 Festlegung 5a): scheitert die Ablage des
// Traegers, nennt Enforce dort den Grund und gibt keinen Fehler zurueck. Templates nennt
// dort jeden stehengelassenen Skill, der von der Fassung des Laufs abweicht (ADR-0084).
func emitAll(targetDir, skelDir, tag, name, lang, version, arch string, hasLang bool, opts emit.Options, archMK, docMK emit.PrintMK, notice io.Writer) error {
	if err := emit.DocGate(context.Background(), targetDir, opts, docMK); err != nil {
		return err
	}
	if err := emit.BaselineVerify(targetDir); err != nil {
		return err
	}
	if err := emit.Templates(os.DirFS(templatesDir(targetDir, tag)), targetDir, name, ".harness/baseline/"+tag+"/templates", notice); err != nil {
		return err
	}
	// Root-README (slice-005): eigenes Ziel README.md, aus dem Templates-Emit ausgeschlossen.
	if err := emit.RootReadme(os.DirFS(templatesDir(targetDir, tag)), targetDir, name); err != nil {
		return err
	}
	// Durchsetzung (slice-031/032): Gate-Nachweis + Stop-Hook + Command-Guard + awk +
	// .harness/.gitignore. SPRACH-AGNOSTISCH (slice-037): der Guard traegt den Boden
	// gebacken; das Sprach-Set (blocked/<lang>) droppt wireLang unten, nicht Enforce.
	//
	// UND DIE ERFASSUNG (slice-096, ADR-0022 Festlegung 4): Traeger, Hook-Wrapper und
	// Erfassungs-Block teilen diese eine Emissionsstelle, weil sie EINE Entscheidung
	// sind. Scheitert die Ablage, schreibt Enforce keinen der drei, nennt den Grund auf
	// notice und gibt kein Fehler zurueck — der Bootstrap endet erfolgreich.
	if err := emit.EnforceWithReleaseTag(targetDir, notice, fassung); err != nil {
		return err
	}
	// Workflow-Commands (slice-033): die Slash-Command-Anleitung, sprach-agnostisch.
	if err := emit.Commands(targetDir); err != nil {
		return err
	}
	// Rollen-Typen (slice-097, LH-FA-10 / ADR-0022 Festlegung 3): die sechs kanonischen
	// Typen unter .claude/agents/, unter denen eine Rolle startbar ist. UNBEDINGT und
	// sprach-agnostisch — sie haengen an keinem Laufzeit-Ausgang, anders als Traeger,
	// Wrapper und Hook-Eintrag aus Enforce oben.
	if err := emit.Agents(targetDir); err != nil {
		return err
	}
	// Quellen-Pointer (MR-035/LH-FA-01): die drei Symlinks unter .claude/rules/ auf die
	// kanonischen Quellen des Ziels und den Regelwerk-Index der Baseline. NACH
	// fetch.Baseline (Phase 2): ohne den vendored Baseline-Zweig loest der
	// Baseline-Pointer beim Anlegen ins Leere. Bestands-Behandlung je exaktem Name traegt
	// emit.Rules.
	if err := emit.Rules(targetDir, tag); err != nil {
		return err
	}
	// Aggregator-Root-Makefile (slice-035, Init-Emitter) — IMMER, auch sprachlos: sie
	// bindet die Gate-Fragmente per Glob ein (`make gates`).
	if err := emit.Makefile(targetDir); err != nil {
		return err
	}
	// Verdrahten (slice-037): das gestagte Skelett am Root platzieren + sein Code-Gate-
	// Fragment (harness/mk/<lang>.mk) + blocked/<lang> droppen — der --lang-One-Shot ist
	// Init + ein addLang(<pfad>="."). NUR mit Sprache; ohne --lang gibt es kein Skelett.
	if hasLang {
		return wireLang(targetDir, skelDir, ".", lang, version, arch, archMK)
	}
	return nil
}

// baselineDir und templatesDir halten das Ziel-Layout an EINER Stelle: die
// vendored Baseline liegt unter .harness/baseline/<tag>/, der Kurs-Template-Satz
// in deren templates/. Als Funktionen (statt inline zusammengesetzt), damit die
// Wurzelung eine Zusicherung bekommt — sie hatte vorher keine, und ein falsch
// gewurzeltes emit.Templates faellt sonst erst im Ziel auf (Review-Befund
// slice-022b F-3).
func baselineDir(targetDir string) string {
	return filepath.Join(targetDir, ".harness", "baseline")
}

func templatesDir(targetDir, tag string) string {
	return filepath.Join(baselineDir(targetDir), tag, "templates")
}

// envOr liefert den Wert der Umgebungsvariable key oder def, wenn sie leer/ungesetzt ist.
func envOr(key, def string) string {
	if v := os.Getenv(key); v != "" {
		return v
	}
	return def
}

// skelVersion loest die Toolchain-Version des Skeletts je Sprache auf: SKEL_<LANG>_VERSION
// (bewusster Env-Override, deterministisch) oder der gepinnte gen.DefaultVersion(lang).
// Generisch statt Go-fest (slice-039): SKEL_GO_VERSION wirkt fuer go weiter, SKEL_CPP_VERSION
// kommt hinzu — „Version" heisst je Sprache etwas anderes (go: Go-Version; cpp: ubuntu-Tag),
// das gen-Profil interpretiert sie. Sprachlos (lang="") -> "" (unbenutzt, kein Skelett).
func skelVersion(lang string) string {
	if lang == "" {
		return ""
	}
	return envOr("SKEL_"+strings.ToUpper(lang)+"_VERSION", gen.DefaultVersion(lang))
}

// callExitCode bildet einen Generator-Fehler auf den Exit-Code ab: ein AUFRUF-Fehler —
// unbekannte Sprache (gen.UnknownLangError) ODER sprach-fremde/unbekannte Architektur
// (gen.UnknownArchError, slice-045b) oder nicht ableitbare Toolchain-Version
// (gen.InvalidVersionError, ADR-0096 Festlegung 2) — ist Exit 2, sonst Emit-Fehler (1). Rein/netzlos
// testbar.
func callExitCode(err error) int {
	if err == nil {
		return 0
	}
	var ule *gen.UnknownLangError
	var uae *gen.UnknownArchError
	var ive *gen.InvalidVersionError
	if errors.As(err, &ule) || errors.As(err, &uae) || errors.As(err, &ive) {
		return 2
	}
	return 1
}

func main() {
	// UNTERKOMMANDO-ZWEIG DER ERFASSUNG, und er steht als ERSTE Anweisung des
	// Prozesses (ADR-0022 Festlegung 2: ein Traeger, zwei Unterkommandos; der Hook
	// dieses Repos ruft denselben Einstiegspunkt wie ein Zielrepo). Die Stelle ist
	// tragend, nicht Stil: `span-emit` traegt seine Klemme selbst (ADR-0011
	// Festlegung 6), und was VOR ihr liegt, deckt sie nicht. DREI Zweige liegen
	// davor, und an einem Hook ist jeder von ihnen ein Beobachter, der ueber den
	// Lauf mitentscheidet: der os.Getwd()-Zweig des add-lang-Falls endet mit einer
	// Zeile auf stderr und Exit 1, die Mehrfach-Sperre in run() endet bei mehr als
	// einem Positionsargument mit der Usage auf stderr und Exit 2, und der
	// Git-Repo-Check dahinter bricht an einem Ziel ohne .git ebenfalls mit Exit 2 —
	// dem Wert, mit dem ein Hook blockiert. Erreichbar sind die letzten beiden ueber
	// einen Namen, den dieser switch nicht fuehrt:
	// `.claude/settings.json` nennt `span-emit` aus zweiter Quelle und ruft den
	// Traeger direkt, ohne das Wrapper-Skript, das ein emittiertes Repo bekommt.
	// Die Namensgleichheit haelt test/unterkommando-kopplung.bats (der Fall ueber
	// `.claude/settings.json`); die drei Formen, unter denen sie bricht, sind
	// test/mutations/257-span-emit-hook-name-vertippt.sh (Name vertippt),
	// test/mutations/258-span-emit-hook-ohne-unterkommando.sh (Name ganz weg) und
	// test/mutations/260-span-emit-hook-name-mit-ziffer.sh (Name um ein Zeichen
	// verlaengert, dessen Praefix ein gueltiger Name bleibt).
	// Vor dem Flag-Parsing steht der add-lang-Zweig in run(): beide tragen
	// Positionsargumente — der Init seinen Zielordner, add-lang sein Paar aus
	// Sprache und Modul-Pfad —, darum dispatcht der switch beide Namen VOR dem
	// Flag-Parsing.
	//
	// Ein Zahn bewacht hier genau eine Eigenschaft, und das ist das ROUTING: zeigt
	// `span-emit` auf die Auswertung, faellt TestClampSurvivesBrokenPayload. Der Fall
	// dazu ist test/mutations/154-unterkommando-routing-vertauscht.sh.
	//
	// GRENZE, benannt statt verschwiegen: die POSITION haelt kein Waechter. Wer
	// diesen Block hinter os.Getwd() schiebt, laesst `make test-go` und `make
	// span-check` gruen — gemessen am 2026-08-25 in einem eigenen Arbeitsbaum, beide
	// Exit 0. Die Go-Tests rufen spanEmit() und run() direkt statt den Prozess, und
	// span-check laeuft aus einem lesbaren Arbeitsverzeichnis, in dem os.Getwd() nie
	// scheitert. Ein Zahn dafuer braeuchte einen Lauf des gebauten Binaers gegen ein
	// GELOESCHTES Arbeitsverzeichnis — Kandidat, kein Bestand.
	// Der Fuenfte Zweig ist `add-lang`: er loest als EINZIGER Zweig das
	// Arbeitsverzeichnis auf — sein Modul-Pfad verortet sich am bereits
	// gebootstrappten Repo des Arbeitsverzeichnisses, <pfad> ist der Modul-Pfad,
	// nicht das Ziel. Der Init-Pfad loest sein Ziel NICHT aus dem
	// Arbeitsverzeichnis: sein Ziel kommt aus dem Argument, und ohne Argument
	// bricht run() laut ab. Die Faelle oben tragen ihre Klemmen selbst; was
	// dahinter liegt, decken sie nicht.
	if len(os.Args) > 1 {
		switch os.Args[1] {
		case "span-emit":
			spanEmit(os.Stdin)
			return
		case "span-report":
			os.Exit(spanReport(os.Args[2:], os.Stdout, os.Stderr))
		case "archive-welle":
			os.Exit(archiveWelle(os.Args[2:], os.Stdout, os.Stderr))
		case "archive-lesen":
			os.Exit(archiveLesen(os.Args[2:], os.Stdout, os.Stderr))
		case "vendor-baseline":
			os.Exit(vendorBaseline(os.Args[2:], os.Stdout, os.Stderr))
		case "add-lang":
			wd, err := os.Getwd()
			if err != nil {
				fmt.Fprintln(os.Stderr, "Fehler: Arbeitsverzeichnis nicht bestimmbar:", err)
				os.Exit(1)
			}
			os.Exit(run(os.Args[1:], wd, initSources(), os.Stdout, os.Stderr))
		}
	}

	// ZIEL-AUFLOESUNG AUS DEM ARGUMENT (LH-FA-01): os.Args[1] ist hier der
	// Zielordner des Init-Bootstraps — oder es fehlt, und dann endet der Lauf in
	// run() LAUT mit der Usage und Exit 2 (fail-closed). Der Init-Pfad richtet
	// keinen stillen Lauf gegen das Repo ein, in dem der Traeger steht — derselbe
	// Defekt, den die Register-Beobachtung
	// ohne-argument-startet-das-werkzeug-den-init-pfad (BEO-ALL) traegt. Der
	// Fall zum Aufruf ist TestUnfallVektor_OhneArgumentImRepoWurzel.
	os.Exit(run(os.Args[1:], "", initSources(), os.Stdout, os.Stderr))
}

// initSources baut die Netz-Quellen des Init-Bootstraps an EINER Stelle — der
// add-lang-Zweig und der Init-Pfad in main() teilen denselben Satz.
func initSources() sources {
	return sources{
		baseline:    fetch.DownloadBaseline,
		baselineSHA: envOr("BASELINE_SHA256", fetch.DefaultBaselineSHA256),
		archMK:      emit.ArchPrintMK,
		docMK:       emit.DocPrintMK,
	}
}
