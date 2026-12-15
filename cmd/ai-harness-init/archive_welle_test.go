package main

import (
	"bytes"
	"crypto/sha256"
	"errors"
	"fmt"
	"io/fs"
	"os"
	"os/exec"
	"path/filepath"
	"sort"
	"strings"
	"testing"

	"github.com/pt9912/ai-harness-init/internal/archive"
)

// gitStumm ist die Test-Verdrahtung der drei schreibenden git-Operationen: sie
// schreibt mit und tut nichts. Ein Lauf, der sie ueberhaupt beruehrt, hat die
// Vorpruefung passiert — genau das misst der Fall darunter.
type gitStumm struct{ rufe []string }

func (g *gitStumm) Mv(alt, neu string) error { g.rufe = append(g.rufe, "mv"); return nil }
func (g *gitStumm) Add(pfade []string) error { g.rufe = append(g.rufe, "add"); return nil }
func (g *gitStumm) Commit(nachricht string) error {
	g.rufe = append(g.rufe, "commit")
	return nil
}

// TestArchiveWelleSchreibendBrichtAnEinerSperreAb haelt die Reihenfolge-Zusage
// des schreibenden Zweigs: die Vorschau ist seine VORPRUEFUNG. Steht eine Sperre,
// endet er mit Exit 3, nennt sie — und hat bis dahin keine einzige git-Operation
// angefasst. Ein Zweig, der erst schriebe und dann urteilte, liesse den Baum
// zwischen zwei Zustaenden stehen.
//
// Die Sperre hier ist der unsaubere Arbeitsbaum, und zwar in seiner UNTRACKTEN
// Form (ADR-0033 Abnahme-Kriterium 2, lesende Haelfte).
func TestArchiveWelleSchreibendBrichtAnEinerSperreAb(t *testing.T) {
	root := t.TempDir()
	if err := os.MkdirAll(filepath.Join(root, "docs", "plan", "planning", "done"), 0o755); err != nil {
		t.Fatal(err)
	}
	g := &gitStumm{}
	var out, errb bytes.Buffer
	code := archiveWelleLauf(root, einCommit(t, root), "wave-10", "", false, "?? fremd.txt\n", nil, g, &out, &errb)
	if code != 3 {
		t.Fatalf("Exit %d, want 3 (Sperre steht)", code)
	}
	if len(g.rufe) != 0 {
		t.Fatalf("git-Operationen trotz Sperre: %v", g.rufe)
	}
	if !strings.Contains(out.String(), "[unsauber]") {
		t.Errorf("die Sperre steht nicht im Bericht: %q", out.String())
	}
}

// TestArchiveWelleVorschauSchreibtNichtsObwohlDerLaufLiefe misst die eine
// Eigenschaft, die den lesenden vom schreibenden Zweig trennt: `--vorschau`
// SCHREIBT NICHTS. Gemessen wird sie an dem Baum, an dem sie ueberhaupt etwas
// aussagt — einem OHNE Sperre, an dem der schreibende Lauf also liefe.
//
// Die erste Pruefung ist die tragende und keine Formalie: an einem Baum MIT
// Sperre endet der Zweig schon eine Zeile frueher (Exit 3), und ein Test, der
// das nicht ausschliesst, misst die Vorpruefung statt des Schalters — er bliebe
// gruen, auch wenn es den Schalter gar nicht mehr gaebe.
//
// Drei unabhaengige Wege ins Rot: der Exit-Code, die git-Aufrufe und der
// Baum-Abdruck. Der Abdruck ist der breiteste — er faellt schon beim ersten
// `os.MkdirAll` des schreibenden Zweigs, also bevor eine git-Operation faellt.
// Gegenbeispiel: test/mutations/242-archive-welle-go-vorschau-schaltet-nicht-ab.sh.
func TestArchiveWelleVorschauSchreibtNichtsObwohlDerLaufLiefe(t *testing.T) {
	root := sperrenfreierBaum(t)
	dateien := indexAttrappe(t, root)
	vorher := baumAbdruck(t, root)

	g := &gitStumm{}
	var out, errb bytes.Buffer
	code := archiveWelleLauf(root, einCommit(t, root), "wave-10", "", true, "", dateien, g, &out, &errb)

	// Zuerst die Vorbedingung, und sie ist die einzige mit Fatal: ohne sie sagen
	// die drei Pruefungen darunter nichts ueber den Schalter aus.
	if !strings.Contains(out.String(), "Sperren: keine") {
		t.Fatalf("der Prueftext traegt eine Sperre — gemessen waere die Vorpruefung, nicht der Schalter:\n%s", out.String())
	}
	// Danach alle drei Wege, keiner bricht ab: welche von ihnen faellt, ist der
	// Befund selbst — der Baum-Abdruck faellt frueher als die git-Aufrufe.
	if nachher := baumAbdruck(t, root); nachher != vorher {
		t.Errorf("der Vorschau-Zweig hat den Baum veraendert:\nvorher\n%s\nnachher\n%s", vorher, nachher)
	}
	if len(g.rufe) != 0 {
		t.Errorf("git-Operationen im Vorschau-Zweig: %v", g.rufe)
	}
	if code != 0 {
		t.Errorf("Exit %d, want 0 (Vorschau ohne Sperre; stderr: %q)", code, errb.String())
	}
}

// TestArchiveWelleSchreibendLaeuftAmSelbenBaum ist die Gegenprobe zum Fall
// darueber: DERSELBE Baum, nur ohne den Schalter — und dann faellt der Abdruck.
// Ohne sie sagte der Fall oben nur, dass an diesem Baum nichts passiert; mit ihr
// sagt er, dass der Schalter der Grund ist.
func TestArchiveWelleSchreibendLaeuftAmSelbenBaum(t *testing.T) {
	root := sperrenfreierBaum(t)
	dateien := indexAttrappe(t, root)
	vorher := baumAbdruck(t, root)

	g := &gitStumm{}
	var out, errb bytes.Buffer
	archiveWelleLauf(root, einCommit(t, root), "wave-10", "", false, "", dateien, g, &out, &errb)

	if len(g.rufe) == 0 {
		t.Fatalf("ohne --vorschau keine einzige git-Operation — der Baum traegt eine Sperre:\n%s", out.String())
	}
	if baumAbdruck(t, root) == vorher {
		t.Fatal("ohne --vorschau blieb der Baum unveraendert — der Fall oben misst dann nichts")
	}
}

// TestArchiveWelleSperrtAmFehlendenReportStubVorlagePfad haelt die Vorlagen-Klasse
// am Betriebs-Eingang (LP 1): fehlt eine Vorlage, die der schreibende Lauf liest,
// endet er mit Exit 3, nennt die Sperre und ihren Pfad — und fasst keine git-
// Operation an. Ohne die Vorpruefung braeche derselbe Lauf erst NACH Commit 1 am
// "Vorlage fehlt"-Ausgang, und der reine Move laege im Baum.
func TestArchiveWelleSperrtAmFehlendenReportStubVorlagePfad(t *testing.T) {
	root := sperrenfreierBaum(t)
	review := filepath.Join(root, "docs", "reviews", "slice-100-a-eine-runde.md")
	if err := os.MkdirAll(filepath.Dir(review), 0o755); err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(review, []byte("# Review zu slice-100\n\n**Befund:** keiner\n"), 0o644); err != nil {
		t.Fatal(err)
	}
	if err := os.Remove(filepath.Join(root, "docs", "plan", "planning", "archive-stub-report.template.md")); err != nil {
		t.Fatal(err)
	}
	schreibeDatei(t, root, "README.md", "[Review](docs/reviews/slice-100-a-eine-runde.md)\n")
	g := &gitStumm{}
	var out, errb bytes.Buffer
	code := archiveWelleLauf(root, einCommit(t, root), "wave-10", "", false, "", indexAttrappe(t, root), g, &out, &errb)
	if code != 3 {
		t.Fatalf("Exit %d, want 3 (Sperre): %s%s", code, out.String(), errb.String())
	}
	if len(g.rufe) != 0 {
		t.Fatalf("git-Operationen trotz Vorlagen-Sperre: %v", g.rufe)
	}
	if !strings.Contains(out.String(), "[vorlage]") ||
		!strings.Contains(out.String(), "docs/plan/planning/archive-stub-report.template.md") {
		t.Errorf("die Vorlagen-Sperre steht nicht namentlich im Bericht: %q", out.String())
	}
}

// sperrenfreierBaum legt den kleinsten Baum an, ueber dem KEINE der Sperren aus
// archive.Vorschau steht: Ergebnisnotiz da, genau ein Welle-Plan, ein eingesammelter Slice, kein
// done/wave-10/, kein wellenloser Slice (also keine Untergrenzen-Frage). Die
// drei Stub-Vorlagen liegen mit — die zwei vendored und die repo-eigene
// Report-Vorlage, weil der schreibende Zweig sonst schon vor seinem ersten
// Schreibzugriff ausfiele — und der Baum-Abdruck dann nichts mehr zeigte.
func sperrenfreierBaum(t *testing.T) string {
	t.Helper()
	root := t.TempDir()
	done := filepath.Join(root, "docs", "plan", "planning", "done")
	vorlagen := filepath.Join(root, ".harness", "baseline", "v7.1.0",
		"templates", "docs", "plan", "planning")
	stub := "# <Titel>\n\n> **ARCHIVIERT** — Volltext:\n" +
		"> `unzip -p done/<wave-id>/archive.zip <pfad-im-archiv>`\n\n" +
		"**Geschlossen:** <JJJJ-MM-TT>\n"
	report := "# <Titel>\n\n> **ARCHIVIERT** — Volltext:\n" +
		"> `unzip -p done/<wave-id>/archive.zip <pfad-im-archiv>`\n\n" +
		"**Archiviert mit:** <wave-id | altbestand>\n"
	for pfad, inhalt := range map[string]string{
		filepath.Join(vorlagen, "archive-stub-slice.template.md"):                          stub,
		filepath.Join(vorlagen, "archive-stub-wave.template.md"):                           stub,
		filepath.Join(root, "docs", "plan", "planning", "archive-stub-report.template.md"): report,
		filepath.Join(done, "wave-10-eine-welle.md"):                                       "# Welle wave-10: Der Plan\n\n## 1. Ziel\n",
		filepath.Join(done, "wave-10-results.md"):                                          "# wave-10 — Ergebnisse\n\n**Abschluss:** 2026-06-06\n",
		filepath.Join(done, "slice-100-a.md"):                                              "# Slice slice-100: Der Gegenstand\n\n**Welle:** wave-10\n",
	} {
		if err := os.MkdirAll(filepath.Dir(pfad), 0o755); err != nil {
			t.Fatal(err)
		}
		if err := os.WriteFile(pfad, []byte(inhalt), 0o644); err != nil {
			t.Fatal(err)
		}
	}
	return root
}

// indexAttrappe liefert den Suchraum-Eingang, den der Aufrufer im Betrieb aus
// `git ls-files` bekommt: jede Datei des Baums, repo-relativ.
func indexAttrappe(t *testing.T, root string) []string {
	t.Helper()
	var out []string
	err := filepath.WalkDir(root, func(p string, d fs.DirEntry, err error) error {
		if err != nil || d.IsDir() {
			return err
		}
		rel, rerr := filepath.Rel(root, p)
		if rerr != nil {
			return rerr
		}
		out = append(out, filepath.ToSlash(rel))
		return nil
	})
	if err != nil {
		t.Fatal(err)
	}
	sort.Strings(out)
	return out
}

// baumAbdruck ist ein Abdruck des gesamten Baums unter root: jeder Pfad mit der
// Laenge und dem Hash seines Inhalts, sortiert. Verzeichnisse stehen mit darin —
// ein angelegtes leeres Verzeichnis ist bereits ein Schreibzugriff.
func baumAbdruck(t *testing.T, root string) string {
	t.Helper()
	var zeilen []string
	err := filepath.WalkDir(root, func(p string, d fs.DirEntry, err error) error {
		if err != nil {
			return err
		}
		rel, rerr := filepath.Rel(root, p)
		if rerr != nil {
			return rerr
		}
		if d.IsDir() {
			zeilen = append(zeilen, filepath.ToSlash(rel)+"/")
			return nil
		}
		b, rerr := os.ReadFile(p)
		if rerr != nil {
			return rerr
		}
		zeilen = append(zeilen, fmt.Sprintf("%s %d %x", filepath.ToSlash(rel), len(b), sha256.Sum256(b)))
		return nil
	})
	if err != nil {
		t.Fatal(err)
	}
	sort.Strings(zeilen)
	return strings.Join(zeilen, "\n")
}

// attrappenEingang verdrahtet die Strecke zwischen Parser und Zweig auf einen
// synthetischen Baum: die Wurzel ist gesetzt, der Arbeitsbaum sauber, der
// Suchraum ist der Baum selbst, und die drei schreibenden git-Operationen gehen
// an den Mitschreiber. Kein Prozess, kein Repo — gemessen wird der Weg des
// geparsten Schalters, nicht git.
func attrappenEingang(t *testing.T, root string, g archive.Git) laufEingang {
	t.Helper()
	dateien := indexAttrappe(t, root)
	return laufEingang{
		wurzel:     func() (string, error) { return root, nil },
		porcelain:  func(string) (string, error) { return "", nil },
		dateien:    func(string) ([]string, error) { return dateien, nil },
		abstammung: func(string) (archive.Abstammung, error) { return einCommit(t, root), nil },
		schreibend: func(string) archive.Git { return g },
	}
}

// einCommit ist die Abstammung eines synthetischen Baums, in dem jede Datei im
// selben Commit hinzukam: jeder Pfad, den die Operation liest, traegt "c0", und
// c0 <= c0. Damit gehoert jeder wellenlose Slice zu jedem Lauf — die Einordnung
// des Baums ohne Grenze. Die Grenze selbst messen die Faelle in internal/archive
// und archive_welle_echt_test.go.
func einCommit(t *testing.T, root string) archive.Abstammung {
	t.Helper()
	ergebnisse, slices, err := archive.AbstammungsPfade(root)
	if err != nil {
		t.Fatal(err)
	}
	a := archive.Abstammung{Add: map[string]string{}, Vorfahren: map[string]map[string]bool{"c0": {"c0": true}}}
	for _, p := range append(ergebnisse, slices...) {
		a.Add[p] = "c0"
	}
	return a
}

// TestArchiveWelleReichtDenSchalterVomArgumentBisZumZweig misst die STRECKE, die
// ein realer Aufrufer nimmt: `--vorschau` steht als Argument im Feld, nicht als
// Parameter am Zweig. Gemessen wird damit auch die eine Zuweisung im Parser, aus
// der der Wert entsteht, und seine Weitergabe an archiveWelleLauf — beide waeren
// sonst durch keinen Test gedeckt, waehrend die Zusagen daneben vom SCHALTER
// sprechen.
//
// Derselbe sperrenfreie Baum wie beim Parameter-Fall, aus demselben Grund: an
// einem Baum mit Sperre endete der Lauf schon in der Vorpruefung, und der Fall
// bliebe gruen, auch wenn der Schalter nirgends mehr ankaeme. Die
// Vorbedingung steht darum als einziges Fatal vorweg.
//
// Gegenbeispiele: test/mutations/246-archive-welle-go-vorschau-flag-verloren.sh
// (der Parser gewinnt den Wert nicht mehr),
// test/mutations/247-archive-welle-go-schalter-erreicht-zweig-nicht.sh (er
// erreicht den Zweig nicht mehr).
func TestArchiveWelleReichtDenSchalterVomArgumentBisZumZweig(t *testing.T) {
	root := sperrenfreierBaum(t)
	vorher := baumAbdruck(t, root)

	g := &gitStumm{}
	var out, errb bytes.Buffer
	code := archiveWelleMit([]string{"--vorschau", "wave-10"}, attrappenEingang(t, root, g), &out, &errb)

	if !strings.Contains(out.String(), "Sperren: keine") {
		t.Fatalf("der Prueftext traegt eine Sperre — gemessen waere die Vorpruefung, nicht der Schalter:\n%s", out.String())
	}
	if nachher := baumAbdruck(t, root); nachher != vorher {
		t.Errorf("`--vorschau` im Argument-Feld hat den Baum veraendert:\nvorher\n%s\nnachher\n%s", vorher, nachher)
	}
	if len(g.rufe) != 0 {
		t.Errorf("git-Operationen trotz `--vorschau` im Argument-Feld: %v", g.rufe)
	}
	if code != 0 {
		t.Errorf("Exit %d, want 0 (Vorschau ohne Sperre; stderr: %q)", code, errb.String())
	}
}

// TestArchiveWelleOhneSchalterSchreibtAmSelbenArgumentFeld ist die Gegenprobe:
// DASSELBE Argument-Feld ohne `--vorschau` — und dann faellt der Abdruck. Ohne
// sie sagte der Fall darueber nur, dass an diesem Baum nichts passiert.
func TestArchiveWelleOhneSchalterSchreibtAmSelbenArgumentFeld(t *testing.T) {
	root := sperrenfreierBaum(t)
	vorher := baumAbdruck(t, root)

	g := &gitStumm{}
	var out, errb bytes.Buffer
	archiveWelleMit([]string{"wave-10"}, attrappenEingang(t, root, g), &out, &errb)

	if len(g.rufe) == 0 {
		t.Fatalf("ohne `--vorschau` keine einzige git-Operation — der Baum traegt eine Sperre:\n%s (stderr: %q)", out.String(), errb.String())
	}
	if baumAbdruck(t, root) == vorher {
		t.Fatal("ohne `--vorschau` blieb der Baum unveraendert — der Fall darueber misst dann nichts")
	}
}

// TestParseArchiveWelleGewinntDenSchalterAusDemArgument haelt die Parser-Haelfte
// der Strecke allein: aus welchem Argument-Feld welcher Wert entsteht. Die
// Position ist Teil der Zusage — `--vorschau` steht vor wie nach der Kennung —,
// und die dritte Zeile haelt die Gegenrichtung: ohne den Schalter ist der Wert
// falsch. Ein Fall nur ueber der ersten Zeile bliebe gruen, wenn der Wert
// konstant wahr waere.
// Gegenbeispiel: test/mutations/246-archive-welle-go-vorschau-flag-verloren.sh.
func TestParseArchiveWelleGewinntDenSchalterAusDemArgument(t *testing.T) {
	faelle := []struct {
		name     string
		kennung  string
		args     []string
		welle    string
		vorschau bool
	}{
		{"Schalter vor der Kennung", "", []string{"--vorschau", "wave-10"}, "wave-10", true},
		{"Schalter nach der Kennung", "", []string{"wave-10", "--vorschau"}, "wave-10", true},
		{"ohne Schalter", "", []string{"wave-10"}, "wave-10", false},
		{"Kennung als Paar", "LH-XY-42", []string{"--kennung", "LH-XY-42", "altbestand"}, "altbestand", false},
		{"Kennung mit Gleichheitszeichen", "LH-XY-42", []string{"altbestand", "--kennung=LH-XY-42", "--vorschau"}, "altbestand", true},
		{"leere Kennung", "", []string{"--kennung", "", "altbestand"}, "altbestand", false},
	}
	for _, f := range faelle {
		t.Run(f.name, func(t *testing.T) {
			var out, errb bytes.Buffer
			welle, kennung, vorschau, code := parseArchiveWelle(f.args, &out, &errb)
			if kennung != f.kennung {
				t.Errorf("Kennung %q, want %q — aus %v gewonnen", kennung, f.kennung, f.args)
			}
			if code != -1 {
				t.Fatalf("Exit %d, want -1 (der Aufruf laeuft weiter; stderr: %q)", code, errb.String())
			}
			if welle != f.welle {
				t.Errorf("Welle %q, want %q", welle, f.welle)
			}
			if vorschau != f.vorschau {
				t.Errorf("vorschau %v, want %v — aus %v gewonnen", vorschau, f.vorschau, f.args)
			}
		})
	}
}

// TestArchiveWelleAufrufFehler: fehlende Kennung, unbekanntes Flag und zwei
// Kennungen sind Aufruf-Fehler (Exit 2) mit Usage auf stderr; --help ist Exit 0
// mit Usage auf stdout.
//
// Der Fall „leeres Argument" ist die Form, die der Bedien-Einstieg erzeugt: das
// Rezept von `make archive-welle` gibt `"1001 27 1000 1001WAVE)"` weiter, und ohne gesetztes
// WAVE ist das eine leere Zeichenkette — ein Argument, das die Schleife
// durchlaeuft, im Gegensatz zum leeren Argument-FELD daneben. Beide enden auf
// derselben Pruefung nach der Schleife.
// Gegenbeispiel: test/mutations/255-archive-welle-go-leere-kennung-akzeptiert.sh
// ersetzt sie durch eine Laengen-Pruefung ueber dem Argument-Feld — das leere
// Feld bleibt dann Exit 2, die leere Kennung laeuft weiter.
func TestArchiveWelleAufrufFehler(t *testing.T) {
	faelle := []struct {
		name string
		args []string
		want int
	}{
		{"ohne Argument", []string{}, 2},
		{"leeres Argument", []string{""}, 2},
		{"nur --vorschau", []string{"--vorschau"}, 2},
		{"unbekanntes Flag", []string{"--bogus", "wave-10"}, 2},
		{"zwei Kennungen", []string{"--vorschau", "wave-10", "wave-11"}, 2},
		{"--kennung ohne Wert", []string{"altbestand", "--kennung"}, 2},
	}
	for _, f := range faelle {
		t.Run(f.name, func(t *testing.T) {
			var out, errb bytes.Buffer
			if code := archiveWelle(f.args, &out, &errb); code != f.want {
				t.Fatalf("Exit %d, want %d (stderr: %q)", code, f.want, errb.String())
			}
			if !strings.Contains(errb.String(), "archive-welle [--vorschau]") {
				t.Errorf("Usage fehlt auf stderr: %q", errb.String())
			}
		})
	}
}

func TestArchiveWelleHelp(t *testing.T) {
	var out, errb bytes.Buffer
	if code := archiveWelle([]string{"--help"}, &out, &errb); code != 0 {
		t.Fatalf("Exit %d, want 0", code)
	}
	if !strings.Contains(out.String(), "archive-welle [--vorschau]") {
		t.Fatalf("Usage fehlt auf stdout: %q", out.String())
	}
}

// TestUsageNenntAlleVierUnterkommandos: die Hilfe des Traegers fuehrt jedes
// Unterkommando, das main() dispatcht — sonst ist eine Faehigkeit vorhanden und
// unauffindbar.
func TestUsageNenntAlleVierUnterkommandos(t *testing.T) {
	for _, name := range []string{"span-emit", "span-report", "archive-welle", "vendor-baseline"} {
		if !strings.Contains(usage, name) {
			t.Errorf("usage nennt %q nicht", name)
		}
	}
}

// TestSubkommandoRouting_ArchiveWelleFaelltNichtInDenInitPfad misst den
// main()-Zweig als PROZESS, nicht die Funktion dahinter: Traegt das Argument
// keine Welle-Kennung, endet der Traeger mit Exit 2, schreibt nichts auf stdout
// und laesst das Arbeitsverzeichnis, wie es war.
//
// Der Durchfall ist die Gefahr, und er ist still: ohne den `case` landet
// `archive-welle` in run() — dort ist es ein Positionsargument, das der
// Flag-Parser stehen laesst, und der Init-Pfad SCHREIBT in das
// Arbeitsverzeichnis. Genau die Eigenschaft, die dieses Unterkommando traegt,
// kippte damit lautlos. Die dritte Pruefung unten faengt diesen Durchfall, die
// ersten zwei ein Umhaengen des Zweigs auf ein anderes Unterkommando.
// Gegenbeispiel: test/mutations/237-archive-welle-go-routing-vertauscht.sh.
func TestSubkommandoRouting_ArchiveWelleFaelltNichtInDenInitPfad(t *testing.T) {
	root := newRoot(t)
	stdout, err := runChild(t, root, "archive-welle", "")

	var ee *exec.ExitError
	if !errors.As(err, &ee) || ee.ExitCode() != 2 {
		t.Fatalf("Exit %v, want 2 (Aufruf-Fehler ohne <wave-id>)", err)
	}
	if stdout != "" {
		t.Errorf("stdout nicht leer: %q", stdout)
	}
	eintraege, lerr := os.ReadDir(root)
	if lerr != nil {
		t.Fatal(lerr)
	}
	if len(eintraege) != 1 || eintraege[0].Name() != ".git" {
		namen := make([]string, 0, len(eintraege))
		for _, e := range eintraege {
			namen = append(namen, e.Name())
		}
		t.Fatalf("Arbeitsverzeichnis nach dem Lauf = %v, want nur .git — der Zweig hat in den schreibenden Init-Pfad durchgereicht", namen)
	}
}

// TestSubkommandoRouting_UnbekannterNameSchreibtNicht misst dieselbe Gefahr eine
// Stufe frueher, am Namen selbst: `archive-well` ist der Bedien-Einstieg um
// einen Buchstaben gekuerzt. Er trifft den switch in main() nicht und ist in
// run() ein Positionsargument — dahinter liegt der Bootstrap, der in das
// Arbeitsverzeichnis schreibt.
//
// Der Fall faehrt den Traeger als PROZESS in einem leeren Repo und misst genau
// das, was ein Aufrufer sieht: Exit-Code, stdout und den Bestand des
// Arbeitsverzeichnisses. Der Unterschied zu
// TestInitPfadNimmtDenZielordnerUndSonstNurFlags ist der Eingang, nicht die Zusage —
// dort kommt der Name als Argument-Feld an run(), hier ueber die Kommandozeile
// eines echten Prozesses; und diese Strecke ist die, die das Makefile-Ziel
// `archive-welle` faehrt.
func TestSubkommandoRouting_UnbekannterNameSchreibtNicht(t *testing.T) {
	root := newRoot(t)
	stdout, err := runChild(t, root, "archive-well", "")

	var ee *exec.ExitError
	if !errors.As(err, &ee) || ee.ExitCode() != 2 {
		t.Fatalf("Exit %v, want 2 (Aufruf-Fehler) — ein unbekannter Unterkommando-Name endet nicht im Bootstrap", err)
	}
	if stdout != "" {
		t.Errorf("stdout nicht leer: %q", stdout)
	}
	eintraege, lerr := os.ReadDir(root)
	if lerr != nil {
		t.Fatal(lerr)
	}
	if len(eintraege) != 1 || eintraege[0].Name() != ".git" {
		namen := make([]string, 0, len(eintraege))
		for _, e := range eintraege {
			namen = append(namen, e.Name())
		}
		t.Fatalf("Arbeitsverzeichnis nach dem Lauf = %v, want nur .git — der vertippte Name ist in den schreibenden Init-Pfad durchgefallen", namen)
	}
}

// TestArchiveWelleNimmtDieBestandsFassungAn: die Ablage liest die Kennung, nicht
// ihr Praefix — der schreibende Lauf ueber der Bestands-Fassung welle-10 lebt
// denselben Zug wie ueber wave-10: er oeffnet sein Verzeichnis, ohne das Praefix
// zu benoetigen. Gegenprobe: das wave-10-Verzeichnis bleibt uneröffnet — der
// Lauf ueber eine Fassung zieht die andere nicht hinueber.
func TestArchiveWelleNimmtDieBestandsFassungAn(t *testing.T) {
	root := sperrenfreierBaumKennung(t, "welle-10")
	dateien := indexAttrappe(t, root)
	vorher := baumAbdruck(t, root)

	g := &gitStumm{}
	var out, errb bytes.Buffer
	archiveWelleLauf(root, einCommit(t, root), "welle-10", "", false, "", dateien, g, &out, &errb)

	if len(g.rufe) == 0 {
		t.Fatalf("ueber der Bestands-Fassung keine einzige git-Operation — der Zug liegt nicht:\n%s", out.String())
	}
	if _, err := os.Stat(filepath.Join(root, "docs/plan/planning/done/welle-10")); err != nil {
		t.Fatalf("der Lauf ueber welle-10 oeffnete done/welle-10 nicht:\n%s", out.String())
	}
	if _, err := os.Stat(filepath.Join(root, "docs/plan/planning/done/wave-10")); err == nil {
		t.Fatal("Gegenprobe: der Lauf ueber welle-10 oeffnete das wave-10-Verzeichnis — die Fassung trifft hinueber")
	}
	_ = vorher
}

// sperrenfreierBaumKennung legt denselben Sperr-freien Baum wie sperrenfreierBaum
// an, in der uebergebenen Kennungs-Fassung: Dateinamen und Kopf-Felder, die
// wave-10 tragen, lesen die uebergebene Kennung — die Ablage liest die Kennung,
// nicht ihr Praefix (MR-059).
func sperrenfreierBaumKennung(t *testing.T, kennung string) string {
	t.Helper()
	root := sperrenfreierBaum(t)
	done := filepath.Join(root, "docs", "plan", "planning", "done")
	zuordnung := map[string]string{
		"wave-10-eine-welle.md": kennung + "-eine-welle.md",
		"wave-10-results.md":    kennung + "-results.md",
	}
	for alt, neu := range zuordnung {
		inhalt, err := os.ReadFile(filepath.Join(done, alt))
		if err != nil {
			t.Fatal(err)
		}
		if err := os.WriteFile(filepath.Join(done, neu), bytes.ReplaceAll(inhalt, []byte("wave-10"), []byte(kennung)), 0o644); err != nil {
			t.Fatal(err)
		}
		if err := os.Remove(filepath.Join(done, alt)); err != nil {
			t.Fatal(err)
		}
	}
	if sliceInhalt, serr := os.ReadFile(filepath.Join(done, "slice-100-a.md")); serr == nil {
		_ = os.WriteFile(filepath.Join(done, "slice-100-a.md"), bytes.ReplaceAll(sliceInhalt, []byte("wave-10"), []byte(kennung)), 0o644)
	}
	return root
}
