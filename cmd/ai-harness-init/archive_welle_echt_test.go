package main

import (
	"archive/zip"
	"bytes"
	"errors"
	"os"
	"os/exec"
	"path/filepath"
	"strconv"
	"strings"
	"testing"
)

// Diese Datei faehrt den BETRIEBS-EINGANG. Die Faelle in archive_welle_test.go
// verdrahten laufEingang selbst (attrappenEingang) und erreichen echterEingang()
// darum nie; hier startet der Traeger als PROZESS in einem echten git-Repo, und
// die vier Felder der Verdrahtung tragen den Lauf: repoWurzel loest die Wurzel
// ueber dem Arbeitsverzeichnis auf, gitStatusPorcelain und gitLsFiles starten
// `git`, gitSchreibend fuehrt die drei schreibenden Operationen aus.
//
// DIE ZWEI SPERREN SIND DER MASSSTAB, beide fail-closed: der unsaubere
// Arbeitsbaum haengt an gitStatusPorcelain, der Haenger-Schutz an gitLsFiles. Ein
// Feld, das `git` weiter startet und seine Antwort verwirft, uebersetzt — und
// nimmt dem Unterkommando genau eine der zwei Sperren, ohne dass eine andere
// Stufe der Kette faellt. Die Faelle test/mutations/249 bis 252 nehmen je eines
// der Felder bzw. den ersten schreibenden Aufruf weg.
//
// KOPPLUNG an den Baum daneben: der Ausgangs-Baum ist derselbe sperrenfreie wie
// bei den Attrappen-Faellen (sperrenfreierBaum), damit eine Aenderung an der
// Einsammel-Regel beide Seiten zugleich trifft statt eine still veralten zu
// lassen.

// echterReport ist der Review-Report, den jeder Lauf dieser Datei einsammelt.
// Seine Nummer trifft slice-100-a.md aus dem sperrenfreien Baum.
const echterReport = "docs/reviews/2026-01-01-slice-100-review.md"

// schreibeDatei legt eine repo-relative Datei samt Verzeichnissen an.
func schreibeDatei(t *testing.T, root, rel, inhalt string) {
	t.Helper()
	p := filepath.Join(root, filepath.FromSlash(rel))
	if err := os.MkdirAll(filepath.Dir(p), 0o755); err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(p, []byte(inhalt), 0o644); err != nil {
		t.Fatal(err)
	}
}

// gitLauf fuehrt ein git-Kommando im Pruef-Repo aus und bricht den Test ab, wenn
// es scheitert — ein misslungener Aufbau darf nicht als Befund durchgehen.
func gitLauf(t *testing.T, root string, args ...string) string {
	t.Helper()
	aus, err := exec.Command("git", append([]string{"-C", root}, args...)...).CombinedOutput()
	if err != nil {
		t.Fatalf("git %s: %v: %s", strings.Join(args, " "), err, aus)
	}
	return strings.TrimSpace(string(aus))
}

// echtesRepo baut aus dem sperrenfreien Baum ein echtes git-Repo: dieselbe
// Struktur, die die Attrappen-Faelle synthetisch fahren, dazu der Review-Report
// zum eingesammelten Slice und ein Ausgangs-Commit. `zusatz` legt weitere
// Dateien VOR dem Commit an — sie sind damit getrackt und stehen im Suchraum,
// den `git ls-files` liefert.
//
// Die Identitaet steht LOKAL im Pruef-Repo: der schreibende Lauf committet
// selbst, und ein Container ohne globale git-Konfiguration haette sonst keine.
func echtesRepo(t *testing.T, zusatz map[string]string) string {
	t.Helper()
	return echtesRepoMitBaseline(t, "v7.1.0", zusatz)
}

func echtesRepoMitBaseline(t *testing.T, tag string, zusatz map[string]string) string {
	t.Helper()
	root := sperrenfreierBaum(t)
	if tag != "v7.1.0" {
		basis := filepath.Join(root, ".harness", "baseline")
		if err := os.Rename(filepath.Join(basis, "v7.1.0"), filepath.Join(basis, tag)); err != nil {
			t.Fatal(err)
		}
	}
	schreibeDatei(t, root, echterReport, "# Review slice-100 — Runde 1\n")
	for rel, inhalt := range zusatz {
		schreibeDatei(t, root, rel, inhalt)
	}
	gitLauf(t, root, "init", "-q")
	gitLauf(t, root, "config", "user.email", "harness@example.invalid")
	gitLauf(t, root, "config", "user.name", "Harness Test")
	gitLauf(t, root, "add", "-A")
	gitLauf(t, root, "commit", "-q", "-m", "Ausgangsstand")
	return root
}

// traegerLauf startet dieses Test-Binary als Traeger — TestMain zweigt vor dem
// Framework ab, das Kind laeuft also durch main() und damit durch den realen
// Dispatch und echterEingang(). `dir` ist sein Arbeitsverzeichnis; von dort loest
// repoWurzel die Wurzel auf.
func traegerLauf(t *testing.T, dir string, args ...string) (stdout, stderr string, code int) {
	t.Helper()
	cmd := exec.Command(os.Args[0], args...)
	cmd.Env = append(os.Environ(), childEnv+"=1")
	cmd.Dir = dir
	var aus, fehler bytes.Buffer
	cmd.Stdout, cmd.Stderr = &aus, &fehler
	if err := cmd.Run(); err != nil {
		var ee *exec.ExitError
		if !errors.As(err, &ee) {
			t.Fatalf("Traeger nicht startbar: %v", err)
		}
		code = ee.ExitCode()
	}
	return aus.String(), fehler.String(), code
}

// commitZahl ist die Zahl der Commits auf HEAD — das Mass dafuer, ob ein Lauf
// geschrieben hat.
func commitZahl(t *testing.T, root string) int {
	t.Helper()
	roh := gitLauf(t, root, "rev-list", "--count", "HEAD")
	n, err := strconv.Atoi(roh)
	if err != nil {
		t.Fatalf("Commit-Zahl %q: %v", roh, err)
	}
	return n
}

// sperrtAb faehrt den Traeger schreibend (ohne `--vorschau`) und haelt fest, dass
// er an der genannten Sperre abbricht, ohne einen Commit zu setzen und ohne das
// Ziel-Verzeichnis anzulegen. Die erste Pruefung ist die tragende: steht die
// erwartete Sperre nicht im Bericht, sagt der Rest nichts ueber sie aus.
func sperrtAb(t *testing.T, root, dir, kennung string) {
	t.Helper()
	vorher := commitZahl(t, root)
	aus, fehler, code := traegerLauf(t, dir, "archive-welle", "wave-10")
	if !strings.Contains(aus, "["+kennung+"]") {
		t.Fatalf("die Sperre [%s] steht nicht im Bericht:\n%s\nstderr: %s", kennung, aus, fehler)
	}
	if code != 3 {
		t.Errorf("Exit %d, want 3 (Sperre steht; stderr: %q)", code, fehler)
	}
	if nachher := commitZahl(t, root); nachher != vorher {
		t.Errorf("Commits %d -> %d — der Lauf hat trotz Sperre geschrieben", vorher, nachher)
	}
	if _, err := os.Stat(filepath.Join(root, filepath.FromSlash("docs/plan/planning/done/wave-10"))); err == nil {
		t.Error("done/wave-10/ ist angelegt — der Lauf hat trotz Sperre geschrieben")
	}
}

// TestArchiveWelleEchtSperrtAmUnsauberenArbeitsbaum misst die Sauberkeits-Sperre
// dort, wo sie im Betrieb entsteht: an der Ausgabe von `git status --porcelain`,
// die echterEingang() dem Zweig unterschiebt. Die Sperren-LOGIK ist daneben
// gedeckt (TestUnsauberGrundZaehltUntrackte); was hier faellt, ist die Strecke
// aus der Aussenwelt in sie hinein.
//
// Der Traeger laeuft aus einem UNTERVERZEICHNIS des Pruef-Repos. Das ist keine
// Beilaeufigkeit: nur so traegt der Fall auch das Feld `wurzel` — ein
// Arbeitsverzeichnis, das selbst die Wurzel ist, macht jede Aufloesung richtig.
//
// Der Schmutz liegt auf der Slice-Datei, die dieser Lauf bewegt. Faellt die
// Sperre, wandert die nicht committete Zeile ins Archiv-Zip, waehrend der
// Move-Commit den sauberen Blob traegt.
// Gegenbeispiele: test/mutations/249-archive-welle-go-wurzel-ohne-aufstieg.sh,
// test/mutations/250-archive-welle-go-porcelain-verworfen.sh.
func TestArchiveWelleEchtSperrtAmUnsauberenArbeitsbaum(t *testing.T) {
	root := echtesRepo(t, nil)
	schreibeDatei(t, root, "docs/plan/planning/done/slice-100-a.md",
		"# Slice slice-100: Der Gegenstand\n\n**Welle:** wave-10\n\nnoch nicht committet\n")

	sperrtAb(t, root, filepath.Join(root, "docs"), "unsauber")
}

// TestArchiveWelleEchtArchiviertMitReportVerweisAusFremdemRang misst die
// Eigenschaft, die ADR-0061 Festlegung 1 an der Adresse hängt, und die Strecke
// aus der Aussenwelt in den Verweis-Nachzug hinein: `git ls-files` (echterEingang)
// ist sein Suchraum-Eingang. Zwei Verweise liegen im Rang über docs/: der
// Report-Verweis in spec/lastenheft.md — mit dem Report-Stub löst er NACH dem
// Lauf unverändert weiter auf — und der Praefix-Verweis auf die bewegte
// Slice-Datei in eigener Notiz, die der Nachzug auf die neue Adresse umhängt.
// Fällt die Strecke, wird der Praefix-Verweis nicht umgehängt (Mutation
// test/mutations/251-archive-welle-go-suchraum-leer.sh); fällt der Stub-Weg,
// verschwindet der Report.
func TestArchiveWelleEchtArchiviertMitReportVerweisAusFremdemRang(t *testing.T) {
	root := echtesRepo(t, map[string]string{
		"spec/lastenheft.md": "# Lastenheft\n\nBeleg: [Runde 1](../" + echterReport + ")\n",
		"docs/notizen.md":    "Siehe [den Slice](done/slice-100-a.md).\n",
	})
	aus, fehler, code := traegerLauf(t, root, "archive-welle", "wave-10")
	if code != 0 {
		t.Fatalf("Exit %d, want 0:\n%s\nstderr: %s", code, aus, fehler)
	}
	report := filepath.Join(root, filepath.FromSlash(echterReport))
	stub, err := os.ReadFile(report)
	if err != nil {
		t.Fatalf("der Report liegt nicht mehr an seiner unveränderten Adresse: %v", err)
	}
	for _, w := range []string{"> **ARCHIVIERT**", "**Archiviert mit:** wave-10", echterReport} {
		if !strings.Contains(string(stub), w) {
			t.Errorf("der Report-Stub traegt %q nicht:\n%s", w, stub)
		}
	}
	lastenheft, err := os.ReadFile(filepath.Join(root, "spec", "lastenheft.md"))
	if err != nil {
		t.Fatal(err)
	}
	if !strings.Contains(string(lastenheft), echterReport) {
		t.Errorf("der Verweis aus dem Lastenheft wurde angefasst:\n%s", lastenheft)
	}
	notizen, err := os.ReadFile(filepath.Join(root, "docs", "notizen.md"))
	if err != nil {
		t.Fatal(err)
	}
	if !strings.Contains(string(notizen), "done/wave-10/slice-100-a.md") {
		t.Errorf("der Praefix-Verweis auf die bewegte Datei wurde nicht nachgezogen:\n%s", notizen)
	}
}

func TestArchiveWelleEchtBehaeltNurReportsMitBleibendemLink(t *testing.T) {
	const ohneLink = "docs/reviews/2026-01-02-slice-100-review.md"
	const nurArchivLink = "docs/reviews/2026-01-03-slice-100-review.md"
	root := echtesRepoMitBaseline(t, "v7.2.0", map[string]string{
		"docs/reviews/2026-01-04-slice-200-review.md": "# Bleibender Report\n\n[Erste Runde][runde]\n\n[runde]: " + filepath.Base(echterReport) + "\n",
		"docs/notizen.md": "Nur Dateiname: " + ohneLink + "\n\n`[Beispiel](../" + ohneLink + ")`\n",
		ohneLink:          "# Zweite Runde\n\n[Untereinander](" + filepath.Base(nurArchivLink) + ")\n",
		nurArchivLink:     "# Dritte Runde\n",
		".harness/baseline/v7.2.0/templates/docs/reviews/archive-stub-report.template.md": "# <Überschrift des Reports, unverändert>\n\n> **ARCHIVIERT** — Volltext:\n> `unzip -p done/<wave-id>/archive.zip docs/reviews/<datei>.md`\n\n**Slice:** <slice-Kennung>\n**Archiviert mit:** <wave-id> · **Geschlossen:** <JJJJ-MM-TT>\n",
	})
	aus, fehler, code := traegerLauf(t, root, "archive-welle", "wave-10")
	if code != 0 {
		t.Fatalf("Exit %d:\n%s\n%s", code, aus, fehler)
	}
	stub, err := os.ReadFile(filepath.Join(root, echterReport))
	if err != nil || !strings.Contains(string(stub), "> **ARCHIVIERT**") {
		t.Fatalf("der verlinkte Report braucht einen Stub: %s (%v)", stub, err)
	}
	for _, report := range []string{ohneLink, nurArchivLink} {
		if _, err := os.Stat(filepath.Join(root, report)); !os.IsNotExist(err) {
			t.Errorf("%s: Report ohne bleibenden Link liegt noch im Arbeitsbaum (%v)", report, err)
		}
	}
	inhalt, err := os.ReadFile(filepath.Join(root, "docs/plan/planning/done/wave-10/archive.zip"))
	if err != nil {
		t.Fatal(err)
	}
	archiv, err := zip.NewReader(bytes.NewReader(inhalt), int64(len(inhalt)))
	if err != nil {
		t.Fatal(err)
	}
	eintraege := make(map[string]bool)
	for _, datei := range archiv.File {
		eintraege[datei.Name] = true
	}
	for _, report := range []string{echterReport, ohneLink, nurArchivLink} {
		if !eintraege[report] {
			t.Errorf("%s fehlt im Archiv", report)
		}
	}
}

func TestArchiveWelleEchtSchuetztIgnoriertenReportVorDemMove(t *testing.T) {
	root := echtesRepoMitBaseline(t, "v7.2.0", map[string]string{
		".gitignore": "/" + echterReport + "\n",
		".harness/baseline/v7.2.0/templates/docs/reviews/archive-stub-report.template.md": "# <Überschrift des Reports, unverändert>\n",
	})
	vorher := commitZahl(t, root)
	aus, fehler, code := traegerLauf(t, root, "archive-welle", "wave-10")
	if code == 0 || !strings.Contains(fehler, "Git-Index") || !strings.Contains(fehler, echterReport) {
		t.Errorf("erwartet Abbruch am unversionierten Report, Exit %d:\n%s\n%s", code, aus, fehler)
	}
	if nachher := commitZahl(t, root); nachher != vorher {
		t.Errorf("Commits %d -> %d trotz unversioniertem Report", vorher, nachher)
	}
	if inhalt, err := os.ReadFile(filepath.Join(root, echterReport)); err != nil || string(inhalt) != "# Review slice-100 — Runde 1\n" {
		t.Errorf("ignorierter Volltext verändert: %q, %v", inhalt, err)
	}
}

// TestArchiveWelleEchtArchiviertUndSetztZweiCommits ist die Gegenprobe zur
// Sperre dazu und zugleich der einzige Fall, der die drei schreibenden
// git-Aufrufe wirklich ausfuehrt: derselbe Baum ohne jeden Defekt, und dann
// laeuft die Operation durch.
//
// Ohne diesen Fall blieb der Sperren-Fall gruen, auch wenn das
// Unterkommando gar nichts mehr taete — "bricht ab" ist keine Aussage, solange
// niemand misst, dass es sonst laeuft.
//
// Vier unabhaengige Wege ins Rot, absteigend nach Reichweite: der Exit-Code, die
// zwei Commits, der leere Arbeitsbaum danach (er faellt, sobald ein Schritt seinen
// Pfad nicht stagt) und die Stub-Form an der neuen Adresse.
// Gegenbeispiel: test/mutations/252-archive-welle-go-mv-ohne-git.sh.
func TestArchiveWelleEchtArchiviertUndSetztZweiCommits(t *testing.T) {
	root := echtesRepo(t, nil)
	vorher := commitZahl(t, root)

	aus, fehler, code := traegerLauf(t, root, "archive-welle", "wave-10")
	if code != 0 {
		t.Fatalf("Exit %d, want 0:\n%s\nstderr: %s", code, aus, fehler)
	}
	if nachher := commitZahl(t, root); nachher != vorher+2 {
		t.Errorf("Commits %d -> %d, want %d (Move und Inhalt getrennt)", vorher, nachher, vorher+2)
	}
	if rest := gitLauf(t, root, "status", "--porcelain"); rest != "" {
		t.Errorf("Arbeitsbaum nach dem Lauf nicht sauber — ein Schritt hat seinen Pfad nicht gestagt:\n%s", rest)
	}
	reportStub, err := os.ReadFile(filepath.Join(root, filepath.FromSlash(echterReport)))
	if err != nil {
		t.Fatalf("der Report liegt nicht mehr an seiner unveränderten Adresse: %v", err)
	}
	if !strings.Contains(string(reportStub), "> **ARCHIVIERT**") || !strings.Contains(string(reportStub), "**Archiviert mit:** wave-10") {
		t.Errorf("der Report-Stub traegt Zeiger oder Zustand nicht:\n%s", reportStub)
	}
	stub, err := os.ReadFile(filepath.Join(root, filepath.FromSlash("docs/plan/planning/done/wave-10/slice-100-a.md")))
	if err != nil {
		t.Fatalf("Stub an der neuen Adresse: %v", err)
	}
	if !strings.Contains(string(stub), "> **ARCHIVIERT**") {
		t.Errorf("der Stub traegt keinen Archiv-Zeiger:\n%s", stub)
	}
}

// TestArchiveWelleEchtGrenzeLaesstDenSpaetenSliceLiegen misst die Werte der
// Grenze dort, wo sie entstehen: gitAbstammung liest Add-Commits und Abstammung
// aus einem echten Repo. Ein wellenloser Slice im Ausgangsstand (gleicher Commit
// wie die Ergebnisnotiz) gehoert zur Welle, einer aus einem spaeteren Commit
// bleibt liegen (ADR-0081 Festlegungen 1 und 3).
func TestArchiveWelleEchtGrenzeLaesstDenSpaetenSliceLiegen(t *testing.T) {
	ohne := "# Slice\n\n**Welle:** ohne Welle\n"
	root := echtesRepo(t, map[string]string{"docs/plan/planning/done/slice-401-frueh.md": ohne})
	schreibeDatei(t, root, "docs/plan/planning/done/slice-402-spaet.md", ohne)
	// Der fruehe Slice wird im spaeteren Commit nur GEAENDERT: sein Add-Commit
	// bleibt der Ausgangsstand (--diff-filter=A), nicht der juengste Commit.
	schreibeDatei(t, root, "docs/plan/planning/done/slice-401-frueh.md", ohne+"\nnachgetragen\n")
	gitLauf(t, root, "add", "-A")
	gitLauf(t, root, "commit", "-q", "-m", "spaeter Slice")

	// Der Exit-Code traegt hier nichts: der Baum hat kein done/*/archive.zip, und
	// [untergrenze] steht fuer den eingesammelten fruehen Slice. Gemessen werden
	// die zwei Zahlen und die Abwesenheit der Grenz-Sperren.
	aus, fehler, _ := traegerLauf(t, root, "archive-welle", "--vorschau", "wave-10")
	for _, sperre := range []string{"[flacher-klon]", "[add-commit]"} {
		if strings.Contains(aus, sperre) {
			t.Fatalf("Sperre %s steht im vollen Repo:\n%s\nstderr: %s", sperre, aus, fehler)
		}
	}
	for _, zeile := range []string{"wellenlos (seit der letzten Closure): 1", "bleibt liegen (nach der Grenze):      1"} {
		if !strings.Contains(aus, zeile) {
			t.Errorf("Zeile %q fehlt:\n%s", zeile, aus)
		}
	}
}

// TestArchiveWelleEchtSperrtImFlachenKlon misst ADR-0081 Festlegung 4(a) an
// einem echten `git clone --depth 1`: dort erscheint der Graft-Commit als
// Add-Commit jeder Datei, und der Lauf sperrt, statt ueber ihm einzuordnen.
func TestArchiveWelleEchtSperrtImFlachenKlon(t *testing.T) {
	root := echtesRepo(t, nil)
	schreibeDatei(t, root, "docs/plan/planning/done/slice-402-spaet.md", "# Slice\n\n**Welle:** ohne Welle\n")
	gitLauf(t, root, "add", "-A")
	gitLauf(t, root, "commit", "-q", "-m", "spaeter Slice")
	klon := filepath.Join(t.TempDir(), "klon")
	gitLauf(t, root, "clone", "-q", "--depth", "1", "file://"+root, klon)

	aus, fehler, code := traegerLauf(t, klon, "archive-welle", "--vorschau", "wave-10")
	if !strings.Contains(aus, "[flacher-klon]") {
		t.Fatalf("die Sperre [flacher-klon] steht nicht im Bericht:\n%s\nstderr: %s", aus, fehler)
	}
	if code != 3 {
		t.Errorf("Exit %d, want 3", code)
	}
}
