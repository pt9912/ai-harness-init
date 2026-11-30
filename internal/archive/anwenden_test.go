package archive_test

import (
	"archive/zip"
	"bytes"
	"errors"
	"io/fs"
	"os"
	"path/filepath"
	"sort"
	"strings"
	"testing"
	"unicode/utf8"

	"github.com/pt9912/ai-harness-init/internal/archive"
)

// gitMitschreiber ist die Test-Verdrahtung der drei git-Operationen: `Mv`
// bewegt den synthetischen Baum wirklich (die folgenden Schritte muessen
// die Dateien an ihrer neuen Adresse finden), `Add` und `Commit` schreiben mit.
//
// Bei JEDEM Commit haelt er einen Schnappschuss fest: den Inhalt der beobachteten
// Datei und ob das Archiv schon liegt. Daran ist die Zwei-Commit-Trennung
// messbar, ohne ein Repo zu bewegen.
type gitMitschreiber struct {
	root      string
	beobachte string // repo-relativer Pfad, dessen Inhalt je Commit festgehalten wird
	zipPfad   string

	rufe      []string
	addPfade  []string
	commits   []string
	inhalte   []string
	zipDaLage []bool
}

func (g *gitMitschreiber) Mv(alt, neu string) error {
	g.rufe = append(g.rufe, "mv")
	ziel := filepath.Join(g.root, filepath.FromSlash(neu))
	if err := os.MkdirAll(filepath.Dir(ziel), 0o755); err != nil {
		return err
	}
	return os.Rename(filepath.Join(g.root, filepath.FromSlash(alt)), ziel)
}

func (g *gitMitschreiber) Add(pfade []string) error {
	g.rufe = append(g.rufe, "add")
	g.addPfade = append(g.addPfade, pfade...)
	return nil
}

func (g *gitMitschreiber) Commit(nachricht string) error {
	g.rufe = append(g.rufe, "commit")
	g.commits = append(g.commits, nachricht)
	b, _ := os.ReadFile(filepath.Join(g.root, filepath.FromSlash(g.beobachte)))
	g.inhalte = append(g.inhalte, string(b))
	_, err := os.Stat(filepath.Join(g.root, filepath.FromSlash(g.zipPfad)))
	g.zipDaLage = append(g.zipDaLage, err == nil)
	return nil
}

const volltextSlice100 = `# Slice slice-100: Der erste Gegenstand

**Welle:** wave-10

## 7. Closure-Notiz

**Rolle:** Planner · **Datum:** 2026-05-05

- **Beobachtungs-Register:** BEO-ALL/commit-message-ohne-traceability-kennung auf 9x erhoeht
- **Folge-Slices:** slice-176 (Nachfolger)
`

const volltextSlice101 = `# Slice slice-101: Der wellenlose

**Welle:** ohne Welle — die Closure-Bedingung ist die DoD

## 7. Closure-Notiz

- **Folge-Slices:** keine
`

const volltextSlice102 = `# Slice slice-102: Der fremde

**Welle:** wave-11

## 1. Ziel
`

const volltextPlan = `# Welle wave-10: Der Wellen-Titel

## 1. Ziel

Etwas.
`

// baueBaum legt den synthetischen Repo-Baum an: eine geschlossene wave-10 mit
// einem Mitglied, einem wellenlosen und einem fremden Slice, Welle-Plan,
// Ergebnisnotiz, einem Review-Report und je einem Verweis in allen drei Formen.
func baueBaum(t *testing.T) string {
	t.Helper()
	root := t.TempDir()
	vorlagenBaum(t, root)
	done := filepath.Join(root, "docs", "plan", "planning", "done")
	schreibe(t, filepath.Join(done, "wave-10-eine-welle.md"), volltextPlan)
	schreibe(t, filepath.Join(done, "wave-10-results.md"),
		"# wave-10 — Ergebnisse\n\n**Abschluss:** 2026-06-06\n\nGeliefert: [slice-100](slice-100-a.md).\n")
	schreibe(t, filepath.Join(done, "slice-100-a.md"), volltextSlice100)
	schreibe(t, filepath.Join(done, "slice-101-b.md"), volltextSlice101)
	schreibe(t, filepath.Join(done, "slice-102-c.md"), volltextSlice102)
	schreibe(t, filepath.Join(done, "wave-09", archivNameTest), "PK-Attrappe\n")
	schreibe(t, filepath.Join(root, "docs", "reviews", "2026-05-05-slice-100-runde-1.md"), "# Review\n")
	schreibe(t, filepath.Join(root, "docs", "plan", "adr", "0033-x.md"),
		"Siehe [slice-100](../planning/done/slice-100-a.md).\n")
	// Untrackter Fremdbestand: er liegt im Baum, steht aber in keiner ls-files-Liste
	// und darf in keinem Staging auftauchen.
	schreibe(t, filepath.Join(root, "fremd.txt"), "gehoert niemandem\n")
	return root
}

const archivNameTest = "archive.zip"

// indexDateien ist der Suchraum-Eingang, den der Aufrufer im Betrieb aus
// `git ls-files` bekommt: jede getrackte Datei. Die Attrappe fuehrt jede Datei
// des Baums AUSSER fremd.txt — genau die Trennung, die im Betrieb der Index
// zieht.
func indexDateien(t *testing.T, root string) []string {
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
		rel = filepath.ToSlash(rel)
		if rel == "fremd.txt" {
			return nil
		}
		out = append(out, rel)
		return nil
	})
	if err != nil {
		t.Fatal(err)
	}
	sort.Strings(out)
	return out
}

func einsammeln(t *testing.T, root, welle string) archive.Bestand {
	t.Helper()
	b, err := archive.Einsammeln(root, welle, archive.Abstammung{})
	if err != nil {
		t.Fatal(err)
	}
	return b
}

// TestAnwendenTrenntMoveVonInhalt misst AGENTS.md 3.3 am Lauf selbst: Commit 1
// sieht die bewegte Datei mit ihrem VOLLEN Text und ohne Archiv daneben — kein
// Byte Inhalt —, Commit 2 sieht den Stub und das Archiv. Faellt die Trennung, ist
// die Rename-Erkennung unter der Aehnlichkeits-Schwelle und die Herkunft der
// archivierten Datei aus dem Log nicht mehr ablesbar.
//
// Gegenbeispiel: den ersten Commit-Aufruf hinter den Inhalts-Schritt ziehen —
// dann traegt der erste Schnappschuss den Stub.
func TestAnwendenTrenntMoveVonInhalt(t *testing.T) {
	root := baueBaum(t)
	b := einsammeln(t, root, "wave-10")
	g := &gitMitschreiber{
		root:      root,
		beobachte: "docs/plan/planning/done/wave-10/slice-100-a.md",
		zipPfad:   "docs/plan/planning/done/wave-10/" + archivNameTest,
	}
	var aus bytes.Buffer
	if err := archive.Anwenden(root, b, indexDateien(t, root), g, &aus); err != nil {
		t.Fatal(err)
	}

	wantRufe := []string{"mv", "mv", "mv", "commit", "add", "commit"}
	if strings.Join(g.rufe, ",") != strings.Join(wantRufe, ",") {
		t.Fatalf("git-Aufrufe = %v, want %v", g.rufe, wantRufe)
	}
	if len(g.inhalte) != 2 {
		t.Fatalf("%d Commits, want 2", len(g.inhalte))
	}
	if g.inhalte[0] != volltextSlice100 {
		t.Errorf("Commit 1 sieht nicht den Volltext:\n%q", g.inhalte[0])
	}
	if g.zipDaLage[0] {
		t.Error("Commit 1 sieht das Archiv — der Move-Commit traegt damit Inhalt")
	}
	if !strings.Contains(g.inhalte[1], "> **ARCHIVIERT**") {
		t.Errorf("Commit 2 sieht keinen Stub:\n%q", g.inhalte[1])
	}
	if !g.zipDaLage[1] {
		t.Error("Commit 2 sieht das Archiv nicht")
	}
	if !strings.Contains(g.commits[0], "reiner Move") || !strings.Contains(g.commits[1], "zwei Commits") {
		t.Errorf("Commit-Nachrichten benennen die Trennung nicht: %q / %q", g.commits[0], g.commits[1])
	}
}

// TestZuStagenNenntNurArchivStubsUndNachgezogene ist ADR-0033 Abnahme-Kriterium 2
// in seiner schreibenden Haelfte: der Inhalts-Commit stagt eine AUFGEZAEHLTE
// Liste — Archiv, Stubs, nachgezogene Dateien — und nichts sonst. Der untrackte
// Fremdbestand liegt im Baum und steht in keiner davon; die ADR aus baueBaum
// ebenfalls nicht, seit ADR-0042 Festlegung 2 sie von der Ersetzung ausnimmt
// (SuchraumNachzug) — dieselbe Datei bleibt darum ungestaged.
// Gegenbeispiel: test/mutations/241-archive-welle-go-staging-explizit.sh.
func TestZuStagenNenntNurArchivStubsUndNachgezogene(t *testing.T) {
	root := baueBaum(t)
	b := einsammeln(t, root, "wave-10")
	g := &gitMitschreiber{root: root,
		beobachte: "docs/plan/planning/done/wave-10/slice-100-a.md",
		zipPfad:   "docs/plan/planning/done/wave-10/" + archivNameTest}
	var aus bytes.Buffer
	if err := archive.Anwenden(root, b, indexDateien(t, root), g, &aus); err != nil {
		t.Fatal(err)
	}
	got := append([]string{}, g.addPfade...)
	sort.Strings(got)
	want := []string{
		"docs/plan/planning/done/slice-100-a.md",
		"docs/plan/planning/done/wave-10-results.md",
		"docs/plan/planning/done/wave-10/archive.zip",
		"docs/plan/planning/done/wave-10/slice-100-a.md",
		"docs/plan/planning/done/wave-10/slice-101-b.md",
		"docs/plan/planning/done/wave-10/wave-10-eine-welle.md",
		"docs/reviews/2026-05-05-slice-100-runde-1.md",
	}
	if strings.Join(got, "\n") != strings.Join(want, "\n") {
		t.Fatalf("gestagte Pfade =\n%s\nwant\n%s", strings.Join(got, "\n"), strings.Join(want, "\n"))
	}
	for _, p := range got {
		if p == "fremd.txt" || p == "-A" || p == "." {
			t.Fatalf("Staging greift ueber die Aufzaehlung hinaus: %q", p)
		}
	}
}

// TestAnwendenSchreibtBeideStubArtenAusDerVorlage haelt ADR-0033 Festlegung 3:
// die Form kommt aus der Datei. Der Marker der Prueftext-Vorlage steht in keiner
// echten und in keinem Code — er kann nur aus der gelesenen Vorlage kommen. Dass
// er im STUB nicht mehr steht, ist die Kuerzung; dass der Lauf ohne die Vorlage
// faellt, ist TestAnwendenOhneVorlageNenntDenRueckweg.
func TestAnwendenSchreibtBeideStubArtenAusDerVorlage(t *testing.T) {
	root := baueBaum(t)
	b := einsammeln(t, root, "wave-10")
	g := &gitMitschreiber{root: root,
		beobachte: "docs/plan/planning/done/wave-10/slice-100-a.md",
		zipPfad:   "docs/plan/planning/done/wave-10/" + archivNameTest}
	var aus bytes.Buffer
	if err := archive.Anwenden(root, b, indexDateien(t, root), g, &aus); err != nil {
		t.Fatal(err)
	}

	mitglied := lesen(t, root, "docs/plan/planning/done/wave-10/slice-100-a.md")
	wantMitglied := "# slice-100 — Der erste Gegenstand\n" +
		"\n" +
		"> **ARCHIVIERT** — Volltext:\n" +
		"> `unzip -p docs/plan/planning/done/wave-10/archive.zip docs/plan/planning/done/wave-10/slice-100-a.md`\n" +
		"\n" +
		"**Welle:** [wave-10](wave-10-eine-welle.md)\n" +
		"**Archiviert mit:** wave-10 · **Geschlossen:** 2026-05-05\n" +
		// Der Folge-Slice slice-176 liegt in diesem Baum nirgends — er steht
		// darum ohne Link statt mit einem toten. Die Kette uebersteigt die
		// stubZeilenGrenze und steht in der Fortsetzungs-Form (Kopf von
		// umbrocheneStubZeilen); der BEO-Link-Token ist breiter als die Zeile
		// und wird darum hart geteilt — die benannte Grenze der Form.
		"**Hervorgegangen:**\n" +
			"  [`BEO-ALL/commit-message-ohne-traceability-kennung`](../../observations/BEO-ALL/commit-message-ohne-traceability-kennu\n" +
			"  ng/observation.md) · slice-176\n"
	if mitglied != wantMitglied {
		t.Errorf("Slice-Stub (Mitglied) =\n%q\nwant\n%q", mitglied, wantMitglied)
	}

	wellenlos := lesen(t, root, "docs/plan/planning/done/wave-10/slice-101-b.md")
	if !strings.Contains(wellenlos, "**Welle:** ohne Welle\n") {
		t.Errorf("wellenloser Stub traegt die Zugehoerigkeit falsch:\n%q", wellenlos)
	}
	if !strings.Contains(wellenlos, "**Archiviert mit:** wave-10 · **Geschlossen:** 2026-06-06\n") {
		t.Errorf("wellenloser Stub: ohne eigenes Datum gilt das der Welle:\n%q", wellenlos)
	}

	plan := lesen(t, root, "docs/plan/planning/done/wave-10/wave-10-eine-welle.md")
	wantPlan := "# wave-10 — Der Wellen-Titel\n" +
		"\n" +
		"> **ARCHIVIERT** — Volltext:\n" +
		"> `unzip -p docs/plan/planning/done/wave-10/archive.zip docs/plan/planning/done/wave-10/wave-10-eine-welle.md`\n" +
		"\n" +
		"**Geschlossen:** 2026-06-06 · **Ergebnisnotiz:** [wave-10-results.md](../wave-10-results.md)\n" +
		"**Archivierte Vorgänge:** 2 Slices, 1 Reviews\n"
	if plan != wantPlan {
		t.Errorf("Welle-Stub =\n%q\nwant\n%q", plan, wantPlan)
	}

	for _, p := range []string{
		"docs/plan/planning/done/wave-10/slice-100-a.md",
		"docs/plan/planning/done/wave-10/wave-10-eine-welle.md",
	} {
		if strings.Contains(lesen(t, root, p), vorlagenMarker) {
			t.Errorf("%s traegt den Vorlagen-Hinweis — die Kuerzung hat ihn nicht genommen", p)
		}
	}
	// Der fremde Slice bleibt liegen; der Review-Report bleibt an seiner
	// Adresse als Stub (ADR-0061 Festlegung 1) — der Volltext ist fort, der
	// Zeiger und die Zustaendigkeit stehen.
	if _, err := os.Stat(filepath.Join(root, "docs", "plan", "planning", "done", "slice-102-c.md")); err != nil {
		t.Errorf("der fremde Slice ist nicht liegen geblieben: %v", err)
	}
	wantReport := "# Review\n" +
		"\n" +
		"> **ARCHIVIERT** — Volltext:\n" +
		"> `unzip -p docs/plan/planning/done/wave-10/archive.zip docs/reviews/2026-05-05-slice-100-runde-1.md`\n" +
		"\n" +
		"**Archiviert mit:** wave-10\n"
	if got := lesen(t, root, "docs/reviews/2026-05-05-slice-100-runde-1.md"); got != wantReport {
		t.Errorf("Report-Stub am unveranderten Pfad =\n%q\nwant\n%q", got, wantReport)
	}
}

// TestAnwendenPacktJedesZeitdokumentInsArchiv: das Zip traegt die drei bewegten
// Dateien und den Review-Report unter ihren repo-relativen Pfaden — die Adresse,
// die der Stub als `unzip -p`-Zeiger abdruckt.
func TestAnwendenPacktJedesZeitdokumentInsArchiv(t *testing.T) {
	root := baueBaum(t)
	b := einsammeln(t, root, "wave-10")
	g := &gitMitschreiber{root: root,
		beobachte: "docs/plan/planning/done/wave-10/slice-100-a.md",
		zipPfad:   "docs/plan/planning/done/wave-10/" + archivNameTest}
	var aus bytes.Buffer
	if err := archive.Anwenden(root, b, indexDateien(t, root), g, &aus); err != nil {
		t.Fatal(err)
	}
	zr, err := zip.OpenReader(filepath.Join(root, "docs", "plan", "planning", "done", "wave-10", archivNameTest))
	if err != nil {
		t.Fatal(err)
	}
	defer func() { _ = zr.Close() }()
	got := map[string]string{}
	for _, f := range zr.File {
		rc, err := f.Open()
		if err != nil {
			t.Fatal(err)
		}
		var buf bytes.Buffer
		if _, err := buf.ReadFrom(rc); err != nil {
			t.Fatal(err)
		}
		_ = rc.Close()
		got[f.Name] = buf.String()
	}
	want := []string{
		"docs/plan/planning/done/wave-10/slice-100-a.md",
		"docs/plan/planning/done/wave-10/slice-101-b.md",
		"docs/plan/planning/done/wave-10/wave-10-eine-welle.md",
		"docs/reviews/2026-05-05-slice-100-runde-1.md",
	}
	if len(got) != len(want) {
		t.Fatalf("Zip traegt %d Eintraege, want %d", len(got), len(want))
	}
	for _, w := range want {
		if _, drin := got[w]; !drin {
			t.Errorf("Zip-Eintrag fehlt: %s", w)
		}
	}
	if got["docs/plan/planning/done/wave-10/slice-100-a.md"] != volltextSlice100 {
		t.Error("das Archiv traegt nicht den Volltext, sondern etwas anderes")
	}
}

// TestZipIstUeberZweiLaeufeByteGleich misst die Eigenschaft, die der
// git-archive-Weg ueber einen Tree-Operanden hatte und die hier aus der
// Standardbibliothek kommt: kein Eintrag traegt einen Zeitstempel aus der Uhr des
// Laufs, also liefern zwei Laeufe ueber demselben Inhalt dieselben Bytes
// (LH-QA-02). Gegenbeispiel: einem Eintrag ein `Modified` setzen.
func TestZipIstUeberZweiLaeufeByteGleich(t *testing.T) {
	root := t.TempDir()
	schreibe(t, filepath.Join(root, "a.md"), "Inhalt A\n")
	schreibe(t, filepath.Join(root, "b.md"), "Inhalt B\n")
	var bytesJeLauf [2][]byte
	for i := range bytesJeLauf {
		if err := archive.Zip(root, "lauf.zip", []string{"a.md", "b.md"}); err != nil {
			t.Fatal(err)
		}
		b, err := os.ReadFile(filepath.Join(root, "lauf.zip"))
		if err != nil {
			t.Fatal(err)
		}
		bytesJeLauf[i] = b
	}
	if !bytes.Equal(bytesJeLauf[0], bytesJeLauf[1]) {
		t.Fatalf("zwei Laeufe liefern verschiedene Bytes (%d vs. %d)", len(bytesJeLauf[0]), len(bytesJeLauf[1]))
	}
}

// TestAnwendenOhneVorlageNenntDenRueckweg: faellt die Stub-Erzeugung, ist der
// Baum zwischen den zwei Commits — Move committet, Archiv und Stubs ungestagt.
// Ein zweiter Aufruf scheitert dann an zwei eigenen Vorpruefungen zugleich, also
// nennt der Fehler den Weg zurueck.
func TestAnwendenOhneVorlageNenntDenRueckweg(t *testing.T) {
	root := baueBaum(t)
	weg := filepath.Join(root, ".harness", "baseline", pruefTag, "templates",
		"docs", "plan", "planning", "archive-stub-slice.template.md")
	if err := os.Remove(weg); err != nil {
		t.Fatal(err)
	}
	b := einsammeln(t, root, "wave-10")
	g := &gitMitschreiber{root: root,
		beobachte: "docs/plan/planning/done/wave-10/slice-100-a.md",
		zipPfad:   "docs/plan/planning/done/wave-10/" + archivNameTest}
	var aus bytes.Buffer
	err := archive.Anwenden(root, b, indexDateien(t, root), g, &aus)
	if err == nil {
		t.Fatal("ohne Slice-Vorlage kein Fehler")
	}
	for _, teil := range []string{"Abbruch nach Commit 1", "Vorlage fehlt", "git reset --hard HEAD~1"} {
		if !strings.Contains(err.Error(), teil) {
			t.Errorf("Fehlertext nennt %q nicht:\n%v", teil, err)
		}
	}
	if len(g.commits) != 1 {
		t.Errorf("%d Commits, want 1 (nur der Move)", len(g.commits))
	}
}

// vorlageSliceOhneZeiger ist die Slice-Vorlage ohne ihren Archiv-Zeiger-Block.
// Der Stub, der daraus entsteht, ist form-widrig — genau der Zustand, gegen den
// FormOK im Lauf steht.
const vorlageSliceOhneZeiger = `# slice-<Kennung> — <Titel>

> **Template-Hinweis.** ` + vorlagenMarker + ` — dieser Absatz faellt beim Kuerzen weg.

**Welle:** <wave-id | ohne Welle>
**Archiviert mit:** <wave-id> · **Geschlossen:** <JJJJ-MM-TT>
**Hervorgegangen:** <BEO-*, ADR-*, Folge-Slice — oder ` + "`— keine —`" + `>
`

// vorlageReportOhneZeiger ist die Report-Vorlage ohne ihren Archiv-Zeiger-Block.
// Der Stub, der daraus entsteht, ist form-widrig — genau der Zustand, gegen den
// reportForm im Report-Zweig steht.
const vorlageReportOhneZeiger = `# <Titel>

> **Template-Hinweis.** ` + vorlagenMarker + ` — dieser Absatz faellt beim Kuerzen weg.

**Archiviert mit:** <wave-id | altbestand>
`

// TestAnwendenBrichtBeiVerletzterStubFormAb misst die VERDRAHTUNG von FormOK,
// nicht ihre Logik: dass der Lauf sie zwischen Stub-Erzeugung und Schreibzugriff
// ruft und an ihrem Urteil abbricht. Die Logik selbst deckt
// TestFormOKMeldetStehengebliebeneUeberschrift — ein Test ueber der Funktion
// bleibt gruen, wenn niemand sie mehr aufruft.
//
// Vier Pruefungen, und die letzte ist die tragende: die bewegte Datei traegt
// nach dem Abbruch noch ihren VOLLTEXT. Damit ist gemessen, dass FormOK VOR dem
// os.WriteFile steht und nicht dahinter — ein Lauf, der erst schriebe und dann
// urteilte, liesse den form-widrigen Stub im Baum.
//
// Der Abbruch liegt ZWISCHEN den zwei Commits (harness/README.md: „eine
// verletzte Stub-Form bricht zwischen den zwei Commits ab und nennt den
// Rueckweg") — darum steht der Rueckweg im Fehlertext und der Move-Commit
// alleine da.
// Gegenbeispiel: test/mutations/243-archive-welle-go-stubform-verdrahtung.sh.
func TestAnwendenBrichtBeiVerletzterStubFormAb(t *testing.T) {
	root := baueBaum(t)
	schreibe(t, filepath.Join(root, ".harness", "baseline", pruefTag, "templates",
		"docs", "plan", "planning", "archive-stub-slice.template.md"), vorlageSliceOhneZeiger)
	b := einsammeln(t, root, "wave-10")
	g := &gitMitschreiber{root: root,
		beobachte: "docs/plan/planning/done/wave-10/slice-100-a.md",
		zipPfad:   "docs/plan/planning/done/wave-10/" + archivNameTest}
	var aus bytes.Buffer

	err := archive.Anwenden(root, b, indexDateien(t, root), g, &aus)

	if err == nil {
		t.Fatal("form-widriger Stub: want Fehler, got nil — FormOK ist nicht verdrahtet")
	}
	for _, teil := range []string{"kein Archiv-Zeiger", "Abbruch nach Commit 1", "git reset --hard HEAD~1"} {
		if !strings.Contains(err.Error(), teil) {
			t.Errorf("Fehlertext nennt %q nicht:\n%v", teil, err)
		}
	}
	if len(g.commits) != 1 {
		t.Errorf("%d Commits, want 1 (nur der Move — der Inhalts-Commit kommt nicht mehr)", len(g.commits))
	}
	if got := lesen(t, root, "docs/plan/planning/done/wave-10/slice-100-a.md"); got != volltextSlice100 {
		t.Errorf("der form-widrige Stub steht im Baum — FormOK laeuft nach dem Schreibzugriff:\n%q", got)
	}
}

// TestAnwendenBrichtBeiVerletzterReportStubFormAb misst die Form-Verdrahtung
// des REPORT-Zweigs am Lauf selbst — der Fall, den 243 nicht erreicht: die
// Slice-Vorlage ist unveraendert, ihre Stubs bestehen, und erst der Report-Zweig
// bricht an der verletzten Report-Form ab. Entthemen laesst sich nur diese
// Haelfte: test/mutations/819-archive-welle-go-report-stub-form-verdrahtung.sh.
//
// Der Abbruch liegt ZWISCHEN den zwei Commits — der Rueckweg steht im
// Fehlertext, der Move-Commit alleine da, und die zwei Originaldateien tragen
// noch ihren VOLLLTEXT: die Pruefung laeuft VOR dem Schreibzugriff.
func TestAnwendenBrichtBeiVerletzterReportStubFormAb(t *testing.T) {
	root := baueBaum(t)
	schreibe(t, filepath.Join(root, "docs", "plan", "planning", "archive-stub-report.template.md"), vorlageReportOhneZeiger)
	b := einsammeln(t, root, "wave-10")
	g := &gitMitschreiber{root: root,
		beobachte: "docs/plan/planning/done/wave-10/slice-100-a.md",
		zipPfad:   "docs/plan/planning/done/wave-10/" + archivNameTest}
	var aus bytes.Buffer

	err := archive.Anwenden(root, b, indexDateien(t, root), g, &aus)

	if err == nil {
		t.Fatal("form-widriger Report-Stub: want Fehler, got nil — die Form-Verdrahtung des Report-Zweigs ist nicht verdrahtet")
	}
	for _, teil := range []string{"docs/reviews/2026-05-05-slice-100-runde-1.md", "kein Archiv-Zeiger", "Abbruch nach Commit 1", "git reset --hard HEAD~1"} {
		if !strings.Contains(err.Error(), teil) {
			t.Errorf("Fehlertext nennt %q nicht:\n%v", teil, err)
		}
	}
	if len(g.commits) != 1 {
		t.Errorf("%d Commits, want 1 (nur der Move — der Inhalts-Commit kommt nicht mehr)", len(g.commits))
	}
	if got := lesen(t, root, "docs/reviews/2026-05-05-slice-100-runde-1.md"); got != "# Review\n" {
		t.Errorf("der form-widrige Report-Stub steht im Baum — die Pruefung laeuft nach dem Schreibzugriff:\n%q", got)
	}
}

// TestZweiterLaufZiehtDenAufsteigendenStubVerweisNach ist ADR-0033
// Abnahme-Kriterium 3, gefahren als das, was es ist: ZWEI Laeufe. Der erste
// archiviert wave-09 und schreibt dabei selbst einen Verweis der aufsteigenden
// Form — der Folge-Slice slice-100 liegt noch flach in done/, also steht im Stub
// `](../slice-100-a.md)`. Der zweite archiviert wave-10 und zieht slice-100 eine
// Ebene tiefer; ohne die aufsteigende Ersetzungsrichtung zeigte der Verweis
// danach ins Leere, und keine der beiden anderen Regeln erreichte ihn.
// Gegenbeispiel: test/mutations/240-archive-welle-go-aufsteigender-verweis.sh.
func TestZweiterLaufZiehtDenAufsteigendenStubVerweisNach(t *testing.T) {
	root := baueBaum(t)
	done := filepath.Join(root, "docs", "plan", "planning", "done")
	schreibe(t, filepath.Join(done, "wave-09-vorwelle.md"), "# Welle wave-09: Die Vorwelle\n\n## 1. Ziel\n")
	schreibe(t, filepath.Join(done, "wave-09-results.md"), "# wave-09 — Ergebnisse\n\n**Abschluss:** 2026-04-04\n")
	schreibe(t, filepath.Join(done, "slice-090-x.md"),
		"# Slice slice-090: Der Vorgaenger\n\n**Welle:** wave-09\n\n## 7. Closure-Notiz\n\n- **Folge-Slices:** slice-100 (Nachfolger)\n")
	// Das Archiv-Verzeichnis der Vorwelle wird von diesem Lauf selbst angelegt;
	// die Attrappe aus baueBaum liegt im Weg.
	if err := os.RemoveAll(filepath.Join(done, "wave-09")); err != nil {
		t.Fatal(err)
	}

	lauf := func(welle string) *gitMitschreiber {
		t.Helper()
		b := einsammeln(t, root, welle)
		g := &gitMitschreiber{root: root,
			beobachte: "docs/plan/planning/done/" + welle + "/" + archivNameTest,
			zipPfad:   "docs/plan/planning/done/" + welle + "/" + archivNameTest}
		var aus bytes.Buffer
		if err := archive.Anwenden(root, b, indexDateien(t, root), g, &aus); err != nil {
			t.Fatalf("%s: %v", welle, err)
		}
		return g
	}

	lauf("wave-09")
	stub := "docs/plan/planning/done/wave-09/slice-090-x.md"
	nachLauf1 := lesen(t, root, stub)
	if !strings.Contains(nachLauf1, "[slice-100](../slice-100-a.md)") {
		t.Fatalf("Lauf 1 schreibt die aufsteigende Form nicht:\n%s", nachLauf1)
	}

	g2 := lauf("wave-10")
	nachLauf2 := lesen(t, root, stub)
	if !strings.Contains(nachLauf2, "[slice-100](../wave-10/slice-100-a.md)") {
		t.Fatalf("Lauf 2 zieht den aufsteigenden Verweis nicht nach:\n%s", nachLauf2)
	}
	gestagt := strings.Join(g2.addPfade, "\n")
	if !strings.Contains(gestagt, stub) {
		t.Fatalf("die nachgezogene Datei ist nicht gestagt:\n%s", gestagt)
	}
}

func lesen(t *testing.T, root, rel string) string {
	t.Helper()
	b, err := os.ReadFile(filepath.Join(root, filepath.FromSlash(rel)))
	if err != nil {
		t.Fatal(err)
	}
	return string(b)
}

// TestAnwendenSchreibtDenStubEinesBenanntenSlice: der Stub eines benannten
// Slice traegt seine Kennung und seinen Titel ohne die Kennung, und sein Report
// geht ins Archiv. Gegenbeispiel: die Namens-Alternative aus sliceKennungRE
// streichen — die Kopfzeile lautet `# slice- — …` und der Report bleibt liegen.
func TestAnwendenSchreibtDenStubEinesBenanntenSlice(t *testing.T) {
	root := baueBaum(t)
	done := filepath.Join(root, "docs", "plan", "planning", "done")
	schreibe(t, filepath.Join(done, "slice-der-benannte.md"),
		"# Slice slice-der-benannte: Der benannte Gegenstand\n\n**Welle:** ohne Welle\n\n## 7. Closure-Notiz\n\n- **Folge-Slices:** keine\n")
	schreibe(t, filepath.Join(root, "docs", "reviews", "2026-05-06-slice-der-benannte-r2.md"), "# Review\n")
	b := einsammeln(t, root, "wave-10")
	g := &gitMitschreiber{root: root, zipPfad: "docs/plan/planning/done/wave-10/" + archivNameTest}
	var aus bytes.Buffer
	if err := archive.Anwenden(root, b, indexDateien(t, root), g, &aus); err != nil {
		t.Fatal(err)
	}
	stub := lesen(t, root, "docs/plan/planning/done/wave-10/slice-der-benannte.md")
	if kopf := strings.SplitN(stub, "\n", 2)[0]; kopf != "# slice-der-benannte — Der benannte Gegenstand" {
		t.Errorf("Stub-Kopfzeile = %q", kopf)
	}
	// Der Report des benannten Slice bleibt an seiner Adresse als Stub — dieselbe
	// Faehigkeit fuer die benannte Kennungs-Form (ADR-0061 Festlegung 1).
	report := lesen(t, root, "docs/reviews/2026-05-06-slice-der-benannte-r2.md")
	if !strings.Contains(report, "> **ARCHIVIERT**") ||
		!strings.Contains(report, "docs/plan/planning/done/wave-10/archive.zip docs/reviews/2026-05-06-slice-der-benannte-r2.md") {
		t.Errorf("Report-Stub des benannten Slice traegt Zeiger oder Adresse nicht:\n%s", report)
	}
	if !strings.Contains(report, "**Archiviert mit:** wave-10") {
		t.Errorf("Report-Stub des benannten Slice traegt die Zustaendigkeit nicht:\n%s", report)
	}
}

// TestAnwendenAltbestandOhneKennungBrichtVorDemMoveAb haelt ADR-0090 Festlegung 1:
// der Schluessel AltbestandSchluessel ohne Kennung des Aufrufers endet mit
// ErrKennungFehlt, bevor ein git-Aufruf laeuft und bevor done/altbestand/ entsteht —
// der Baum ist danach Datei fuer Datei der vorige, und kein Commit liegt vor. Die
// Meldung nennt das Argument und traegt selbst keine Kennung.
// Gegenbeispiel: test/mutations/643-archive-welle-go-altbestand-ohne-kennungspflicht.sh.
func TestAnwendenAltbestandOhneKennungBrichtVorDemMoveAb(t *testing.T) {
	root := baueBaum(t)
	b := einsammeln(t, root, archive.AltbestandSchluessel)
	b.Kennung = ""
	vorher := strings.Join(baumListe(t, root), "\n")
	g := &gitMitschreiber{root: root}
	var aus bytes.Buffer
	err := archive.Anwenden(root, b, indexDateien(t, root), g, &aus)
	if !errors.Is(err, archive.ErrKennungFehlt) {
		t.Fatalf("Fehler = %v, want ErrKennungFehlt", err)
	}
	if len(g.rufe) != 0 || len(g.commits) != 0 {
		t.Errorf("git-Aufrufe vor dem Abbruch: %v (Commits: %d)", g.rufe, len(g.commits))
	}
	if nachher := strings.Join(baumListe(t, root), "\n"); nachher != vorher {
		t.Errorf("der Baum hat sich veraendert:\nvorher:\n%s\nnachher:\n%s", vorher, nachher)
	}
	if !strings.Contains(err.Error(), "--kennung") || !strings.Contains(err.Error(), "KENNUNG=") {
		t.Errorf("die Meldung nennt das Argument nicht: %q", err.Error())
	}
	for _, verboten := range []string{"ADR-", "LH-", "MR-"} {
		if strings.Contains(err.Error(), verboten) {
			t.Errorf("die Meldung traegt eine Kennung (%s): %q", verboten, err.Error())
		}
	}
}

// TestAnwendenTraegtDieKennungDesAufrufersInBeidenCommits haelt die zweite Haelfte
// von ADR-0090 Festlegung 1: mit Kennung K tragen beide Commit-Nachrichten K, und
// keine traegt eine Kennung, die das Werkzeug selbst mitbringt. Gemessen am
// Welle-Lauf, an dem die Kennung optional ist; den Altbestand-Lauf mit Kennung
// misst TestArchiveWelleAltbestandSchreibtDieMengeDerVorschau in cmd/.
// Gegenbeispiel: test/mutations/644-archive-welle-go-kennung-konstant.sh.
func TestAnwendenTraegtDieKennungDesAufrufersInBeidenCommits(t *testing.T) {
	const k = "LH-XY-42"
	root := baueBaum(t)
	b := einsammeln(t, root, "wave-10")
	b.Kennung = k
	g := &gitMitschreiber{root: root}
	var aus bytes.Buffer
	if err := archive.Anwenden(root, b, indexDateien(t, root), g, &aus); err != nil {
		t.Fatal(err)
	}
	if len(g.commits) != 2 {
		t.Fatalf("%d Commits, want 2", len(g.commits))
	}
	for _, c := range g.commits {
		if !strings.HasSuffix(c, ", "+k+")") {
			t.Errorf("Commit-Nachricht endet nicht auf die Kennung %s: %q", k, c)
		}
		if strings.Contains(c, "ADR-0041") {
			t.Errorf("Commit-Nachricht traegt eine Kennung des Werkzeugs: %q", c)
		}
	}
}

// baumListe ist die sortierte Liste aller Pfade unter root samt Dateiinhalt — der
// Abdruck, an dem ein Abbruch "vor dem ersten Schreibzugriff" messbar ist.
func baumListe(t *testing.T, root string) []string {
	t.Helper()
	var out []string
	err := filepath.WalkDir(root, func(p string, d fs.DirEntry, err error) error {
		if err != nil {
			return err
		}
		inhalt := ""
		if !d.IsDir() {
			b, err := os.ReadFile(p)
			if err != nil {
				return err
			}
			inhalt = string(b)
		}
		rel, _ := filepath.Rel(root, p)
		out = append(out, filepath.ToSlash(rel)+"\x00"+inhalt)
		return nil
	})
	if err != nil {
		t.Fatal(err)
	}
	sort.Strings(out)
	return out
}

// TestStubZeilenHaltenHundertzwanzigJeStubArt misst die stubZeilenGrenze am
// echten Lauf je Stub-Art — Slice, Welle, Report und Umzug — mit Real-Werten:
// lange Datei-Namen treiben die Zeiger-Zeilen ueber die Grenze, eine lange
// Kennungs-Kette das `Hervorgegangen:`-Feld, die Stillgelegt-Fassung den
// Umzugs-Stub. Der Umbruch folgt der Fortsetzungs-Form (Kopf von
// umbrocheneStubZeilen); die Pfad-Tokens bleiben hier ganz auf einer
// Fortsetzung. Die Gegenprobe zu dieser Grenze haelt
// TestStubZeilenFortsetzungsFormBrichtDeterministisch fest; dem Entfernen des
// Grenzzaehlers dient test/mutations/893-stub-umbruch-grenze-hoch.sh.
func TestStubZeilenHaltenHundertzwanzigJeStubArt(t *testing.T) {
	root := baueBaum(t)
	done := filepath.Join(root, "docs", "plan", "planning", "done")
	sliceDatei := "slice-100-" + strings.Repeat("langer-name-", 5) + "ende.md"
	planDatei := "wave-10-" + strings.Repeat("namens-lange-", 5) + "ende.md"
	reportDatei := "2026-05-05-slice-100-runde-" + strings.Repeat("langer-name-", 5) + "ende.md"

	// Der Welle-Plan unter seinem langen Namen statt des kurzen aus baueBaum,
	// der lang titulierte Slice als zweites Mitglied, je ein Folge-Slice fuer
	// die Kennungs-Kette, der lange Report und die zweite ADR-Referenz, die
	// den Umzugs-Stub auf die lange Alt-Adresse zieht.
	schreibe(t, filepath.Join(done, planDatei),
		"# Welle wave-10: Der lange Wellen-Titel "+strings.Repeat("mit-zusatz-", 10)+"Ende\n\n## 1. Ziel\n")
	if err := os.Remove(filepath.Join(done, "wave-10-eine-welle.md")); err != nil {
		t.Fatal(err)
	}
	schreibe(t, filepath.Join(done, sliceDatei),
		"# Slice slice-100: Der lange Gegenstand mit einem Titel, der die Zeilen-Grenze des Stubs uebersteigt und in der Fortsetzungs-Form gebrochen wird\n\n"+
			"**Welle:** wave-10\n\n## 7. Closure-Notiz\n\n"+
			"- **Beobachtungs-Register:** BEO-ALL/name-des-laufenden-beobachtung auf 4x\n"+
			"  erhoeht (Belege im Register der Sub-Area-Archivierung)\n"+
			"- **Beobachtungs-Register:** BEO-ARC/zweiter-langer-name-fuer-die-kette auf 2x\n"+
			"- **Folge-Slices:** slice-179-lang (Vorgaenger) — liegt in `open/`,\n"+
			"  slice-180-lang (Nachfolger) — liegt in `next/`\n")
	schreibe(t, filepath.Join(root, "docs", "plan", "planning", "open", "slice-179-lang.md"), "# x\n")
	schreibe(t, filepath.Join(root, "docs", "plan", "planning", "next", "slice-180-lang.md"), "# x\n")
	schreibe(t, filepath.Join(root, "docs", "reviews", reportDatei), "# Review\n")
	schreibe(t, filepath.Join(root, "docs", "plan", "adr", "0034-lange-referenz.md"),
		"Siehe [slice-100](../planning/done/"+sliceDatei+").\n")

	b := einsammeln(t, root, "wave-10")
	g := &gitMitschreiber{root: root, zipPfad: "docs/plan/planning/done/wave-10/" + archivNameTest}
	var aus bytes.Buffer
	if err := archive.Anwenden(root, b, indexDateien(t, root), g, &aus); err != nil {
		t.Fatal(err)
	}

	lineGrenze := func(t *testing.T, stub string) {
		t.Helper()
		for _, zeile := range strings.Split(stub, "\n") {
			if utf8.RuneCountInString(zeile) > 120 {
				t.Errorf("Stub-Zeile mit %d Zeichen ueber stubZeilenGrenze: %q", utf8.RuneCountInString(zeile), zeile)
			}
		}
	}
	bestaetigt := func(t *testing.T, stub, zeile string) {
		t.Helper()
		if !strings.Contains(stub, zeile+"\n") {
			t.Errorf("Fortsetzungs-Form der Zeile fehlt:\n%q\nwant Zeile %q", stub, zeile)
		}
	}
	// beginnt meldet den Fund einer Zeile mit dem Praefix. Die Slice-Stubs
	// tragen dort zwei Grenzklassen des Umbruchs nebeneinander: der
	// BEO-ALL-Link (Token 116 Zeichen) steht als GANZES auf seiner
	// Fortsetzungs-Zeile, der BEO-ARC-Link (Token 124 Zeichen) wird hart
	// geteilt — die Token-Teilung misst
	// TestStubZeilenFortsetzungsFormBrichtDeterministisch, Fall 3, am
	// synthetischen Einzeiler.
	beginnt := func(t *testing.T, stub, praefix string) {
		t.Helper()
		for _, zeile := range strings.Split(stub, "\n") {
			if strings.HasPrefix(zeile, praefix) {
				return
			}
		}
		t.Errorf("keine Fortsetzungs-Zeile mit Praefix %q:\n%q", praefix, stub)
	}
	bewegt := []struct{ name, pfad string }{
		{"Slice-Stub", "docs/plan/planning/done/wave-10/" + sliceDatei},
		{"Welle-Stub", "docs/plan/planning/done/wave-10/" + planDatei},
		{"Report-Stub", "docs/reviews/" + reportDatei},
		{"Umzugs-Stub", "docs/plan/planning/done/" + sliceDatei},
	}
	zeigerzeile := "> `unzip -p " + "docs/plan/planning/done/wave-10/" + archivNameTest
	fortsetzung := map[string][]string{
		"Slice-Stub": {
			zeigerzeile,
			"  docs/plan/planning/done/wave-10/" + sliceDatei + "`",
		},
		"Welle-Stub": {
			zeigerzeile,
			"  docs/plan/planning/done/wave-10/" + planDatei + "`",
		},
		"Report-Stub": {
			zeigerzeile,
			"  docs/reviews/" + reportDatei + "`",
		},
		"Umzugs-Stub": {
			// Der Umzugs-Zeiger bleibt GANZ stehen: sein Pfad-Token (109
			// Zeichen) liegt unter der Grenze, die Zeile braucht keinen Bruch.
			"> `docs/plan/planning/done/wave-10/" + sliceDatei + "`",
			"  Der Umzugs-Stub behält diese Zeile an der alten Pfad-Adresse, weil ein Baum, den der Verweis-Nachzug nicht erreicht,",
		},
	}
	for _, bew := range bewegt {
		t.Run(bew.name, func(t *testing.T) {
			stub := lesen(t, root, bew.pfad)
			lineGrenze(t, stub)
			for _, z := range fortsetzung[bew.name] {
				bestaetigt(t, stub, z)
			}
			if bew.name == "Slice-Stub" {
				beginnt(t, stub, "  [`BEO-ALL/")
				bestaetigt(t, stub, "  [`BEO-ALL/name-des-laufenden-beobachtung`](../../observations/BEO-ALL/name-des-laufenden-beobachtung/observation.md)")
			}
		})
	}
}

// TestAnwendenBrichtVorDemKuerzenAb misst die Zusage der Rueckleseprobe: ein
// Archiv, das nach dem Schreiben nicht lesbar oder nicht byte-gleich zu seinen
// Quellen ist, beendet den Lauf, BEVOR ein Original zum Stub gekuerzt wird —
// ein Slice, ein Welle-Plan und ein Review-Report. Je Fall steht die Ursache im
// Fehlertext (Archiv und, wo es einen gibt, der Eintrag); gemessen wird der Baum
// nach dem Abbruch: die Volltexte stehen, auch der Report, es gab kein `add`
// und keinen zweiten Commit. Das Zip selbst bleibt liegen. Gegenbeispiel: den
// Aufruf der Probe in inhaltsSchritt wirkungslos machen (test/mutations/771).
func TestAnwendenBrichtVorDemKuerzenAb(t *testing.T) {
	const (
		done   = "docs/plan/planning/done/wave-10/"
		zipRel = done + archivNameTest
		erster = done + "slice-100-a.md"
	)
	faelle := []struct {
		name   string
		defekt func(t *testing.T, root, zielRel string, pfade []string) error
		want   []string
	}{
		{"abgeschnitten", func(t *testing.T, root, zielRel string, pfade []string) error {
			if err := archive.Zip(root, zielRel, pfade); err != nil {
				return err
			}
			p := filepath.Join(root, filepath.FromSlash(zielRel))
			b, err := os.ReadFile(p)
			if err != nil {
				return err
			}
			return os.WriteFile(p, b[:len(b)/2], 0o644)
		}, []string{"archiv " + zipRel + " nicht lesbar"}},
		{"eintrag-bytes-verfaelscht", func(t *testing.T, root, zielRel string, pfade []string) error {
			if err := archive.Zip(root, zielRel, pfade); err != nil {
				return err
			}
			p := filepath.Join(root, filepath.FromSlash(zielRel))
			b, err := os.ReadFile(p)
			if err != nil {
				return err
			}
			// Der erste lokale Header: Namenslaenge bei 26, Extra-Laenge bei 28,
			// danach beginnen die Daten des ersten Eintrags.
			start := 30 + int(b[26]) + int(b[27])<<8 + int(b[28]) + int(b[29])<<8
			b[start] ^= 0xFF
			b[start+1] ^= 0xFF
			return os.WriteFile(p, b, 0o644)
		}, []string{"archiv " + zipRel + ", Eintrag " + erster + " nicht lesbar"}},
		{"eintrag-gueltig-aber-andere-bytes", func(t *testing.T, root, zielRel string, pfade []string) error {
			f, err := os.Create(filepath.Join(root, filepath.FromSlash(zielRel)))
			if err != nil {
				return err
			}
			zw := zip.NewWriter(f)
			for i, rel := range pfade {
				w, err := zw.Create(rel)
				if err != nil {
					return err
				}
				inhalt := lesen(t, root, rel)
				if i == 0 {
					inhalt = "VERFAELSCHT\n"
				}
				if _, err := w.Write([]byte(inhalt)); err != nil {
					return err
				}
			}
			if err := zw.Close(); err != nil {
				return err
			}
			return f.Close()
		}, []string{"archiv " + zipRel + ", Eintrag " + erster + ": weicht von der Quelle ab"}},
		{"eintrag-fehlt", func(t *testing.T, root, zielRel string, pfade []string) error {
			return archive.Zip(root, zielRel, pfade[:len(pfade)-1])
		}, []string{"archiv " + zipRel + ": Eintrag docs/reviews/2026-05-05-slice-100-runde-1.md fehlt"}},
		{"eintrag-fremd", func(t *testing.T, root, zielRel string, pfade []string) error {
			return archive.Zip(root, zielRel, append(append([]string{}, pfade...), "fremd.txt"))
		}, []string{"archiv " + zipRel + ", Eintrag fremd.txt: gehoert nicht zu den Quellen"}},
		{"eintrag-doppelt", func(t *testing.T, root, zielRel string, pfade []string) error {
			return archive.Zip(root, zielRel, append(append([]string{}, pfade...), pfade[0]))
		}, []string{"archiv " + zipRel + ", Eintrag " + erster + ": doppelt"}},
	}
	for _, fall := range faelle {
		t.Run(fall.name, func(t *testing.T) {
			root := baueBaum(t)
			b := einsammeln(t, root, "wave-10")
			g := &gitMitschreiber{root: root, beobachte: erster, zipPfad: zipRel}
			var aus bytes.Buffer

			err := archive.AnwendenMitZip(root, b, indexDateien(t, root), g, &aus, func(r, z string, p []string) error {
				return fall.defekt(t, r, z, p)
			})

			if err == nil {
				t.Fatal("defektes Archiv: want Fehler, got nil — die Rueckleseprobe laeuft nicht")
			}
			for _, teil := range append(fall.want, "Abbruch nach Commit 1") {
				if !strings.Contains(err.Error(), teil) {
					t.Errorf("Fehlertext nennt %q nicht:\n%v", teil, err)
				}
			}
			if got := lesen(t, root, erster); got != volltextSlice100 {
				t.Errorf("das Original ist gekuerzt, obwohl das Archiv defekt ist:\n%q", got)
			}
			if got := lesen(t, root, "docs/reviews/2026-05-05-slice-100-runde-1.md"); got != "# Review\n" {
				t.Errorf("der Report ist verkuerzt, obwohl das Archiv defekt ist:\n%q", got)
			}
			if len(g.commits) != 1 || len(g.addPfade) != 0 {
				t.Errorf("%d Commit(s), %d gestagte Pfade, want 1 und 0 — nach der Probe darf nichts mehr laufen", len(g.commits), len(g.addPfade))
			}
			if _, err := os.Stat(filepath.Join(root, filepath.FromSlash(zipRel))); err != nil {
				t.Errorf("das defekte Zip liegt nicht mehr an seinem Pfad: %v", err)
			}
		})
	}
}

// TestAnwendenSchreibtDenUmzugsStubAnDerFlachenAdresse misst ADR-0112 Festlegung 1
// am Lauf: die ADR aus baueBaum verweist auf slice-100-a.md — der Nachzug nimmt
// die ADR aus (SuchraumNachzug), und genau deshalb traegt der Umzugs-Stub die
// Referenzen, die er nicht erreicht. Der Stub steht an der ALTEN Adresse
// done/slice-100-a.md: Identitaet (H1 aus dem Volltext), Umzugs-Zeiger auf die
// neue Arbeitsbaum-Adresse, Zustand `Archiviert mit:` — kein Archiv-Zeiger und
// keine Ueberschrift (Form, ADR-0112 Festlegung 2). Die Fitness-Zeile der
// ADR — ein ADR-Verweis loest nach dem Lauf an der alten Adresse weiter auf —
// haelt dieselbe Probe: der Link-Pfad der ADR (../planning/done/slice-100-a.md)
// ist nach dem Lauf die Stub-Datei, und die ADR selbst wurde nicht angefasst.
// Gegenbeispiel: test/mutations/826-archive-welle-go-umzug-differenzial.sh.
func TestAnwendenSchreibtDenUmzugsStubAnDerFlachenAdresse(t *testing.T) {
	root := baueBaum(t)
	b := einsammeln(t, root, "wave-10")
	g := &gitMitschreiber{root: root,
		beobachte: "docs/plan/planning/done/wave-10/slice-100-a.md",
		zipPfad:   "docs/plan/planning/done/wave-10/" + archivNameTest}
	var aus bytes.Buffer
	if err := archive.Anwenden(root, b, indexDateien(t, root), g, &aus); err != nil {
		t.Fatal(err)
	}
	altAdresse := "docs/plan/planning/done/slice-100-a.md"
	// Die Stillgelegt-Fassung ist breiter als stubZeilenGrenze und steht in
	// der Fortsetzungs-Form (Kopf von umbrocheneStubZeilen): Leit-Prefix leer,
	// Fortsetzung mit zwei Leerzeichen, Bruch am letzten Leerzeichen vor der
	// Grenze.
	want := "# Der erste Gegenstand\n" +
		"\n" +
		"> **UMZUGEZOGEN** — der Volltext liegt an der neuen Arbeitsbaum-Adresse:\n" +
		"> `docs/plan/planning/done/wave-10/slice-100-a.md`\n" +
		"\n" +
		"**Archiviert mit:** wave-10\n" +
		"## 2. Definition of Done\n" +
		"## 7. Closure-Notiz\n" +
		"- **Gegenstand:** wave-10 — der Volltext dieses Slices liegt byte-genau an der Adresse, die der Umzugs-Zeiger nennt.\n" +
		"  Der Umzugs-Stub behält diese Zeile an der alten Pfad-Adresse, weil ein Baum, den der Verweis-Nachzug nicht erreicht,\n" +
		"  auf sie verweist. Die Referenz löst nach dem Ablage-Lauf an dieser Adresse weiter auf, statt ins Leere zu zeigen. Der\n" +
		"  Originaltext liegt in der Archiv-Abgabe des Laufs, der Stub trägt die weiter auflösenden Adressen je eingehender\n" +
		"  Verweis.\n"
	if got := lesen(t, root, altAdresse); got != want {
		t.Errorf("Umzugs-Stub an der Alt-Adresse =\n%q\nwant\n%q", got, want)
	}
	if _, err := os.Stat(filepath.Join(root, filepath.FromSlash(altAdresse))); err != nil {
		t.Errorf("der ADR-Verweis loest nach dem Lauf nicht an der alten Adresse: %v", err)
	}
	if got := lesen(t, root, "docs/plan/adr/0033-x.md"); !strings.Contains(got, "(../planning/done/slice-100-a.md)") {
		t.Errorf("die ADR wurde angefasst (ADR-0042 Festlegung 2):\n%s", got)
	}
}

// TestAnwendenOhneReferenzSchreibtKeinenUmzugsStub ist die zweite Fitness-Zeile
// der ADR: ohne ausgenommene-Baum-Referenz kein Stub — die Adresse bleibt leer,
// statt die Umzugsflaeche mit ungekuerten Stub-Dateien zu strecken (ADR-0112
// Verglichene Alternativen, Variante D Contra).
func TestAnwendenOhneReferenzSchreibtKeinenUmzugsStub(t *testing.T) {
	root := baueBaum(t)
	if err := os.Remove(filepath.Join(root, "docs", "plan", "adr", "0033-x.md")); err != nil {
		t.Fatal(err)
	}
	b := einsammeln(t, root, "wave-10")
	g := &gitMitschreiber{root: root,
		beobachte: "docs/plan/planning/done/wave-10/slice-100-a.md",
		zipPfad:   "docs/plan/planning/done/wave-10/" + archivNameTest}
	var aus bytes.Buffer
	if err := archive.Anwenden(root, b, indexDateien(t, root), g, &aus); err != nil {
		t.Fatal(err)
	}
	if _, err := os.Stat(filepath.Join(root, "docs", "plan", "planning", "done", "slice-100-a.md")); err == nil {
		t.Error("ohne ausgenommene-Baum-Referenz steht ein Umzugs-Stub an der flachen Adresse")
	}
	if !strings.Contains(aus.String(), "0 Umzugs-Stub(s)") {
		t.Errorf("die Funde-Zeile nennt die Stub-Menge nicht:\n%s", aus.String())
	}
}

// TestAnwendenBrichtBeiVerletzterUmzugStubFormAb misst die Form-VERDRAHTUNG des
// Umzugs-Zweigs am Lauf selbst — dieselbe Form wie 243 (Slice-Stubs) und 819
// (Report-Stubs): die Umzugs-Vorlage steht ohne ihren Zeiger-Block, und der
// Umzugs-Zweig bricht an der verletzten Form ab. Der Abbruch liegt ZWISCHEN den
// zwei Commits; die Pruefung laeuft VOR dem Schreibzugriff — die Alt-Adresse
// traegt danach keinen form-widrigen Stub.
// Gegenbeispiel: test/mutations/825-archive-welle-go-umzug-stub-form-verdrahtung.sh.
func TestAnwendenBrichtBeiVerletzterUmzugStubFormAb(t *testing.T) {
	root := baueBaum(t)
	schreibe(t, filepath.Join(root, "docs", "plan", "planning", "archive-stub-umzug.template.md"), vorlageUmzugOhneZeiger)
	b := einsammeln(t, root, "wave-10")
	g := &gitMitschreiber{root: root,
		beobachte: "docs/plan/planning/done/wave-10/slice-100-a.md",
		zipPfad:   "docs/plan/planning/done/wave-10/" + archivNameTest}
	var aus bytes.Buffer

	err := archive.Anwenden(root, b, indexDateien(t, root), g, &aus)

	if err == nil {
		t.Fatal("form-widriger Umzugs-Stub: want Fehler, got nil — umzugForm ist nicht verdrahtet")
	}
	for _, teil := range []string{"kein Umzugs-Zeiger", "Abbruch nach Commit 1", "git reset --hard HEAD~1"} {
		if !strings.Contains(err.Error(), teil) {
			t.Errorf("Fehlertext nennt %q nicht:\n%v", teil, err)
		}
	}
	if len(g.commits) != 1 {
		t.Errorf("%d Commits, want 1 (nur der Move — der Inhalts-Commit kommt nicht mehr)", len(g.commits))
	}
	if _, statErr := os.Stat(filepath.Join(root, "docs", "plan", "planning", "done", "slice-100-a.md")); statErr == nil {
		t.Error("der form-widrige Umzugs-Stub steht im Baum — die Pruefung laeuft nach dem Schreibzugriff")
	}
}

// TestUmzugsStubVorDemNachziehenGesehen haelt die ORDNUNG des Umzugs-Stub-Write:
// er liegt VOR dem Nachziehen (ADR-0112 Festlegung 1), und der Nachzug liest den
// frisch geschriebenen Stub als Teil des Baums — dieselbe Ordnung, in der
// TestZweiterLaufZiehtDenAufsteigendenStubVerweisNach den Nachzug ueber die
// Slice-Stubs laufen laesst. Beobachtbar ist die Ordnung ueber einen Verweis im
// Stub selbst: die H1-Zeile des Volltexts traegt hier die Referenz auf einen
// ZWEITEN Umzug des Laufs in der Praefix-Form; mit der Ordnung schreibt der
// Nachzug sie auf die neue Adresse um, steht der Write NACH dem Nachzug,
// behaelt der Stub die veraltete Form — und der Verweis loest an der Stub-
// Adresse, die der zweite Umzug hinterlaesst, ins Leere.
// Gegenbeispiel: test/mutations/828-archive-welle-go-umzug-stub-nach-dem-nachzug.sh.
func TestUmzugsStubVorDemNachziehenGesehen(t *testing.T) {
	root := baueBaum(t)
	done := filepath.Join(root, "docs", "plan", "planning", "done")
	// slice-101-b.md wird bewegt, aber vom ausgenommenen Baum NICHT
	// referenziert — der Verweis auf ihn steht allein im Titel des ersten
	// Umzugs und kann folglich nur aus dem Stub selbst stammen.
	verweist := strings.Replace(volltextSlice100, "# Slice slice-100: Der erste Gegenstand",
		"# Slice slice-100: Verweist auf done/slice-101-b.md", 1)
	schreibe(t, filepath.Join(done, "slice-100-a.md"), verweist)
	b := einsammeln(t, root, "wave-10")
	g := &gitMitschreiber{root: root, zipPfad: "docs/plan/planning/done/wave-10/" + archivNameTest}
	var aus bytes.Buffer
	if err := archive.Anwenden(root, b, indexDateien(t, root), g, &aus); err != nil {
		t.Fatal(err)
	}
	stub := lesen(t, root, "docs/plan/planning/done/slice-100-a.md")
	if !strings.Contains(stub, "done/wave-10/slice-101-b.md") {
		t.Fatalf("der Nachzug hat den Umzugs-Stub nicht gesehen — der Verweis blieb veraltet:\n%s", stub)
	}
}

// TestFundeZeileUndGeschriebeneStubMengeHaltenAmLauf bindet die zwei Fassungen
// des Differenzial-Kriteriums am selben Lauf: die Funde-Zeile der Vorschau
// (UmzugsFunde ueber den Haenger-Apparat) und die Stub-Menge des schreibenden
// Laufs (referenzierteUmzuege ueber zieleTrifft) sind zwei getrennte
// Traversierungen desselben Suchraum-Differenzials — was der Bericht an
// Stub-Pflicht meldet und was der Lauf an der Alt-Adresse schreibt, ist
// dieselbe Menge. Der Baum traegt dafuer zwei Formen: die ADR verweist auf
// slice-100-a (Funde-Zeile und Stub an der Alt-Adresse), slice-103-d ist
// wave-10-Mitglied und unverweist — er wird bewegt und bekommt keinen Stub,
// seine Adresse bleibt leer. Weichen die Fassungen auseinander, meldet der
// Bericht eine Stub-Pflicht, die der Lauf nicht schreibt, oder der Lauf
// schreibt Stubs, die keine Funde-Zeile nennt.
// Gegenbeispiele: test/mutations/830-archive-welle-go-umzug-stub-schreiber-deaktiviert.sh
// (Schreiber-Seite leer) und test/mutations/827-archive-welle-go-umzug-funde-verdrahtung.sh
// (lesende Seite leer, die Stub-Menge bleibt).
func TestFundeZeileUndGeschriebeneStubMengeHaltenAmLauf(t *testing.T) {
	root := baueBaum(t)
	schreibe(t, filepath.Join(root, "docs", "plan", "planning", "done", "slice-103-d.md"),
		"# Slice slice-103: Der zweite\n\n**Welle:** wave-10\n\n"+
			"## 7. Closure-Notiz\n\n- **Folge-Slices:** keine\n")
	ber := vorschauVon(t, root, "wave-10", "")
	ziele := make(map[string]bool, len(ber.UmzugsStubs))
	for _, zeile := range ber.UmzugsStubs {
		teile := strings.SplitN(zeile, " -> ", 2)
		if len(teile) != 2 {
			t.Fatalf("Funde-Zeile ohne Ziel: %q", zeile)
		}
		ziele[teile[1]] = true
	}
	if len(ziele) != 1 {
		t.Fatalf("die Fixture fuehrt genau einen referenzierten Umzug, Funde-Ziele: %v", ziele)
	}

	g := &gitMitschreiber{root: root, zipPfad: "docs/plan/planning/done/wave-10/" + archivNameTest}
	var aus bytes.Buffer
	if err := archive.Anwenden(root, ber.Bestand, indexDateien(t, root), g, &aus); err != nil {
		t.Fatal(err)
	}

	stubs := make(map[string]bool, len(ziele))
	done := filepath.Join(root, "docs", "plan", "planning", "done")
	eintraege, err := os.ReadDir(done)
	if err != nil {
		t.Fatal(err)
	}
	for _, e := range eintraege {
		if e.IsDir() || !strings.HasSuffix(e.Name(), ".md") {
			continue
		}
		rel := "docs/plan/planning/done/" + e.Name()
		if strings.Contains(lesen(t, root, rel), "> **UMZUGEZOGEN**") {
			stubs[rel] = true
		}
	}
	for ziel := range ziele {
		if !stubs[ziel] {
			t.Errorf("die Funde-Zeile nennt %s, der Lauf schreibt keinen Stub dazu", ziel)
		}
	}
	for stub := range stubs {
		if !ziele[stub] {
			t.Errorf("der Lauf schreibt den Stub %s, die Funde-Zeile nennt ihn nicht", stub)
		}
	}
}
