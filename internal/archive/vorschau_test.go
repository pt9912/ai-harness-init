package archive_test

import (
	"io/fs"
	"os"
	"path/filepath"
	"strings"
	"testing"

	"github.com/pt9912/ai-harness-init/internal/archive"
)

// kennungen sammelt die Sperren-Kennungen eines Berichts.
func kennungen(b archive.Bericht) []string {
	out := make([]string, 0, len(b.Sperren))
	for _, s := range b.Sperren {
		out = append(out, s.Kennung)
	}
	return out
}

// hatSperre sagt, ob eine Kennung im Bericht steht.
func hatSperre(b archive.Bericht, kennung string) bool {
	for _, s := range b.Sperren {
		if s.Kennung == kennung {
			return true
		}
	}
	return false
}

// vollstaendigerBaum traegt alles, was ein schreibender Lauf braucht: Welle-Plan,
// Ergebnisnotiz, ein Mitglied und eine bestehende Untergrenze.
func vollstaendigerBaum(t *testing.T) string {
	t.Helper()
	root := t.TempDir()
	vorlagenBaum(t, root)
	done := filepath.Join(root, "docs", "plan", "planning", "done")
	schreibe(t, filepath.Join(done, "wave-10-re-baseline.md"), "# Welle wave-10: Re-Baseline\n")
	schreibe(t, filepath.Join(done, "wave-10-results.md"), "# Ergebnis\n\n**Abschluss:** 2026-09-01\n")
	schreibe(t, filepath.Join(done, "slice-100-a.md"), "# Slice slice-100: A\n\n**Welle:** wave-10.\n")
	schreibe(t, filepath.Join(done, "wave-09", "archive.zip"), "PK\n")
	return root
}

// indexVon steht fuer den `git ls-files`-Aufruf, den der Traeger vor
// archive.Vorschau fuehrt: jeder Pfad des Baums, ohne Dateityp-Achse. Ueber einem
// synthetischen Verzeichnis ist die Aufzaehlung der Index.
func indexVon(t *testing.T, root string) []string {
	t.Helper()
	var out []string
	err := filepath.WalkDir(root, func(p string, d fs.DirEntry, err error) error {
		if err != nil || d.IsDir() {
			return err
		}
		rel, relErr := filepath.Rel(root, p)
		if relErr != nil {
			return relErr
		}
		out = append(out, filepath.ToSlash(rel))
		return nil
	})
	if err != nil {
		t.Fatal(err)
	}
	return out
}

// vorschauVon fuehrt die Vorschau ueber einem synthetischen Baum mit dem
// vollstaendigen Suchraum dieses Baums.
func vorschauVon(t *testing.T, root, welle, porcelain string) archive.Bericht {
	t.Helper()
	b, err := archive.Vorschau(root, welle, porcelain, indexVon(t, root), einCommit(t, root))
	if err != nil {
		t.Fatal(err)
	}
	return b
}

// TestVorschauOhneSperreLaeuftDurch: ein vollstaendiger Baum mit sauberem
// Arbeitsbaum traegt keine Sperre — die Umkehr-Probe zu allen Sperren-Tests.
func TestVorschauOhneSperreLaeuftDurch(t *testing.T) {
	b := vorschauVon(t, vollstaendigerBaum(t), "wave-10", "")
	if len(b.Sperren) != 0 {
		t.Fatalf("Sperren = %v, want keine", kennungen(b))
	}
	if len(b.Bestand.Mitglieder) != 1 {
		t.Fatalf("Mitglieder = %v, want 1", b.Bestand.Mitglieder)
	}
}

// TestVorschauSperrtOhneUntergrenze traegt den Untergrenzen-Waechter: liegt ein
// wellenloser Slice flach in done/ und existiert kein done/*/archive.zip, faellt
// der Lauf fail-closed aus, statt den gesamten Altbestand mitzunehmen.
func TestVorschauSperrtOhneUntergrenze(t *testing.T) {
	root := vollstaendigerBaum(t)
	done := filepath.Join(root, "docs", "plan", "planning", "done")
	schreibe(t, filepath.Join(done, "slice-101-b.md"), "# Slice slice-101: B\n\n**Welle:** ohne Welle (Wartung).\n")

	b := vorschauVon(t, root, "wave-10", "")
	if hatSperre(b, "untergrenze") {
		t.Fatalf("Sperre 'untergrenze' steht, obwohl done/wave-09/archive.zip die Grenze setzt: %v", kennungen(b))
	}

	// Dieselbe Lage OHNE bestehendes Archiv: jetzt muss sie stehen.
	if err := os.RemoveAll(filepath.Join(done, "wave-09")); err != nil {
		t.Fatal(err)
	}
	b = vorschauVon(t, root, "wave-10", "")
	if !hatSperre(b, "untergrenze") {
		t.Fatalf("Sperre 'untergrenze' fehlt ohne jedes done/*/archive.zip: %v", kennungen(b))
	}
}

// TestVorschauSperrtBeiUnsauberemBaum fuehrt die lesende Haelfte von
// Abnahme-Kriterium 2 ueber die Verdrahtung: die porcelain-Ausgabe kommt als
// Wert herein, und eine untrackte Fremddatei allein sperrt den Lauf.
func TestVorschauSperrtBeiUnsauberemBaum(t *testing.T) {
	b := vorschauVon(t, vollstaendigerBaum(t), "wave-10", "?? scratch.txt\n")
	if !hatSperre(b, "unsauber") {
		t.Fatalf("Sperre 'unsauber' fehlt bei untracktem Bestand: %v", kennungen(b))
	}
}

// TestVorschauFuehrtKeineReportZieleMehr misst die Aenderung, die ADR-0061
// Festlegung 1 an der Haenger-Vorpruefung macht: ein Report, der ins Archiv
// geht, ueberlebt als Stub an unveranderter Adresse — ein bleibender Report,
// der auf ihn verlinkt, ist kein Haenger mehr, und die Sperre hat keinen
// Gegenstand. Rot zu sehen ist die Umsetzung selbst: die Haenger-Ziele von
// ADR-0061 rueckgaengig machen, und dieselbe Lage faerbt.
func TestVorschauFuehrtKeineReportZieleMehr(t *testing.T) {
	root := vollstaendigerBaum(t)
	schreibe(t, filepath.Join(root, "docs", "reviews", "2026-09-01-slice-100-r1.md"), "# Runde 1\n")
	schreibe(t, filepath.Join(root, "docs", "reviews", "2026-09-02-slice-900-r1.md"),
		"# Fremder Report\n\nSiehe [Vorrunde](2026-09-01-slice-100-r1.md).\n")

	b := vorschauVon(t, root, "wave-10", "")
	if hatSperre(b, "haenger") {
		t.Fatalf("Sperre 'haenger' steht ueber einem Report-Verweis — die Report-Ziele der Haenger-Vorpruefung sind nicht abgenommen: %v", kennungen(b))
	}
	if len(b.Sperren) != 0 {
		t.Fatalf("roter Grund ohne Haenger? Sperren = %v", kennungen(b))
	}
	if len(b.Bestand.Reviews) != 1 || b.Bestand.Reviews[0] != "docs/reviews/2026-09-01-slice-100-r1.md" {
		t.Fatalf("der Report ist nicht Ziel des Laufs: %v", b.Bestand.Reviews)
	}
}

// TestVorschauSperrtOhnePlanUndOhneErgebnisnotiz: die zwei strukturellen
// Vorbedingungen der Wellen-Closure stehen als eigene Ausgaenge da.
func TestVorschauSperrtOhnePlanUndOhneErgebnisnotiz(t *testing.T) {
	root := t.TempDir()
	done := filepath.Join(root, "docs", "plan", "planning", "done")
	schreibe(t, filepath.Join(done, "slice-100-a.md"), "# Slice slice-100: A\n\n**Welle:** wave-10.\n")

	b := vorschauVon(t, root, "wave-10", "")
	for _, k := range []string{"kein-plan", "ergebnisnotiz"} {
		if !hatSperre(b, k) {
			t.Errorf("Sperre %q fehlt: %v", k, kennungen(b))
		}
	}
}

// TestAltbestandSchluesselTraegtDenWertAusADR0041 haelt den Literal-Wert selbst
// fest: ADR-0041 Festlegung 2 setzt "altbestand", kein selbst gewaehlter Name.
// Verglichen wird gegen das Literal "altbestand", nicht gegen die Konstante
// archive.AltbestandSchluessel selbst.
func TestAltbestandSchluesselTraegtDenWertAusADR0041(t *testing.T) {
	if archive.AltbestandSchluessel != "altbestand" {
		t.Fatalf("AltbestandSchluessel = %q, ADR-0041 Festlegung 2 setzt %q", archive.AltbestandSchluessel, "altbestand")
	}
}

// TestAltbestandHebtWelleUndUntergrenzeSperrenAuf: derselbe Baum, der unter
// einer Welle-Kennung "kein-plan" (bzw. bei zwei Kandidaten
// "mehrdeutiger-plan"), "ergebnisnotiz" und "untergrenze" traegt, sperrt unter
// dem Schluessel aus ADR-0041 Festlegung 2 an keiner der vier Stellen mehr.
func TestAltbestandHebtWelleUndUntergrenzeSperrenAuf(t *testing.T) {
	root := t.TempDir()
	done := filepath.Join(root, "docs", "plan", "planning", "done")
	// zwei Dateien mit dem Praefix "altbestand" -- planSperre() zaehlt sie als
	// "mehrdeutiger-plan", wenn welleGebunden gilt.
	schreibe(t, filepath.Join(done, "altbestand-a.md"), "# A\n")
	schreibe(t, filepath.Join(done, "altbestand-b.md"), "# B\n")
	schreibe(t, filepath.Join(done, "slice-100-a.md"), "# Slice slice-100: A\n\n**Welle:** ohne Welle.\n")

	b := vorschauVon(t, root, "altbestand", "")
	for _, k := range []string{"ergebnisnotiz", "kein-plan", "mehrdeutiger-plan", "untergrenze"} {
		if hatSperre(b, k) {
			t.Errorf("Sperre %q steht unter dem Schluessel 'altbestand', sie muss aufgehoben sein: %v", k, kennungen(b))
		}
	}
}

// TestAltbestandBehaeltHaengerSperre ist der Gegenstand von ADR-0041
// Festlegung 4 am APPARAT: die Sperren-Verdrahtung hebt die vier
// wellen- und untergrenzen-gebundenen Ausgaenge unter dem Schluessel auf und
// laesst 'haenger' stehen. Der Fall konstruiert die Haenger-Liste ueber der
// Test-Kante (SperrenFuerTest), weil sie an der Vorschau seit ADR-0061
// Festlegung 1 keinen Fall mehr traegt; die Verdrahtung selbst misst er.
// Rot zu sehen ist die Mutation an derselben Bedingung:
// test/mutations/310-archive-welle-go-altbestand-hebt-haenger-mit-auf.sh.
func TestAltbestandBehaeltHaengerSperre(t *testing.T) {
	haenger := []string{"docs/notizen.md -> docs/reviews/x.md"}
	s := archive.SperrenFuerTest(archive.AltbestandFuerTest(), "", haenger)
	if !davon(s, "haenger") {
		t.Fatal("Sperre 'haenger' fehlt unter dem Schluessel 'altbestand' — sie wurde mit aufgehoben")
	}
	for _, k := range []string{"ergebnisnotiz", "kein-plan", "mehrdeutiger-plan", "untergrenze"} {
		if davon(s, k) {
			t.Errorf("Sperre %q steht unter dem Schluessel 'altbestand', sie muss aufgehoben sein", k)
		}
	}
}

// davon sagt, ob eine Sperren-Kennung unter den gegebenen steht — dieselbe
// Frage wie hatSperre, ueber einer Liste statt einem Bericht.
func davon(s []archive.Sperre, kennung string) bool {
	for _, sperre := range s {
		if sperre.Kennung == kennung {
			return true
		}
	}
	return false
}

// TestAltbestandTraegtKeineReportVerweisSperre an der Vorschau unter dem
// Schluessel 'altbestand': die Haenger-Ziele sind leer, die Sperre faerbt ueber
// einem Report-Verweis nichts — ADR-0061 Festlegung 1 · seit
// slice-report-stub-am-unveraenderten-pfad. Die Sperren-Verdrahtung am Apparat
// haelt TestAltbestandBehaeltHaengerSperre (test/mutations/310).
func TestAltbestandTraegtKeineReportVerweisSperre(t *testing.T) {
	root := t.TempDir()
	vorlagenBaum(t, root)
	done := filepath.Join(root, "docs", "plan", "planning", "done")
	schreibe(t, filepath.Join(done, "slice-100-a.md"), "# Slice slice-100: A\n\n**Welle:** ohne Welle.\n")
	schreibe(t, filepath.Join(root, "docs", "reviews", "2026-09-01-slice-100-r1.md"), "# Runde 1\n")
	schreibe(t, filepath.Join(root, "docs", "reviews", "2026-09-02-slice-900-r1.md"),
		"# Fremder Report\n\nSiehe [Vorrunde](2026-09-01-slice-100-r1.md).\n")

	b := vorschauVon(t, root, "altbestand", "")
	if len(b.Sperren) != 0 {
		t.Fatalf("Sperren unter dem Schluessel 'altbestand' ueber einem Report-Verweis: %v", kennungen(b))
	}
}

// TestAltbestandSperrtBeiUnsauberemBaum, TestAltbestandSperrtBeiKeinSlice und
// TestAltbestandSperrtBeiBereitsArchiviert sind die Kalibrierung der
// aufgehobenen Menge: unsauber, kein-slice und archiviert bleiben unter dem
// Schluessel aus ADR-0041 Festlegung 2 unveraendert stehen.
func TestAltbestandSperrtBeiUnsauberemBaum(t *testing.T) {
	root := t.TempDir()
	done := filepath.Join(root, "docs", "plan", "planning", "done")
	schreibe(t, filepath.Join(done, "slice-100-a.md"), "# Slice slice-100: A\n\n**Welle:** ohne Welle.\n")

	b := vorschauVon(t, root, "altbestand", "?? scratch.txt\n")
	if !hatSperre(b, "unsauber") {
		t.Fatalf("Sperre 'unsauber' fehlt unter dem Schluessel 'altbestand': %v", kennungen(b))
	}
}

func TestAltbestandSperrtBeiKeinSlice(t *testing.T) {
	root := t.TempDir()
	done := filepath.Join(root, "docs", "plan", "planning", "done")
	if err := os.MkdirAll(done, 0o755); err != nil {
		t.Fatal(err)
	}

	b := vorschauVon(t, root, "altbestand", "")
	if !hatSperre(b, "kein-slice") {
		t.Fatalf("Sperre 'kein-slice' fehlt unter dem Schluessel 'altbestand': %v", kennungen(b))
	}
}

// TestAltbestandOhnePlanDateiSperrtNicht: der Schluessel hat keinen Welle-Plan;
// der schreibende Pfad besteht (ADR-0041 Festlegung 2), also steht weder
// 'kein-schreib-pfad' noch 'altbestand-plan' am sauberen Baum.
func TestAltbestandOhnePlanDateiSperrtNicht(t *testing.T) {
	root := t.TempDir()
	vorlagenBaum(t, root)
	done := filepath.Join(root, "docs", "plan", "planning", "done")
	schreibe(t, filepath.Join(done, "slice-100-a.md"), "# Slice slice-100: A\n\n**Welle:** ohne Welle.\n")

	b := vorschauVon(t, root, "altbestand", "")
	if len(b.Sperren) != 0 {
		t.Fatalf("Sperren unter 'altbestand' am sauberen Baum: %v", kennungen(b))
	}
}

// TestAltbestandSperrtBeiPlanDatei haelt die Fail-closed-Entscheidung F1: eine
// Datei `altbestand*.md` in done/ (Plan oder Ergebnisnotiz) wird vom Lauf nicht
// bewegt; die Vorpruefung sperrt, statt sie zu ignorieren.
func TestAltbestandSperrtBeiPlanDatei(t *testing.T) {
	for _, name := range []string{"altbestand-plan.md", "altbestand-results.md"} {
		root := t.TempDir()
		done := filepath.Join(root, "docs", "plan", "planning", "done")
		schreibe(t, filepath.Join(done, "slice-100-a.md"), "# Slice slice-100: A\n\n**Welle:** ohne Welle.\n")
		schreibe(t, filepath.Join(done, name), "# X\n")

		b := vorschauVon(t, root, "altbestand", "")
		if !hatSperre(b, "altbestand-plan") {
			t.Errorf("%s: Sperre 'altbestand-plan' fehlt: %v", name, kennungen(b))
		}
	}
}

// TestVorschauEchteWelleTraegtKeineAltbestandPlanSperre: die Sperre gehoert dem
// Schluessel; fuer eine Welle-Kennung deckt planSperre() den Plan-Fall.
func TestVorschauEchteWelleTraegtKeineAltbestandPlanSperre(t *testing.T) {
	root := t.TempDir()
	done := filepath.Join(root, "docs", "plan", "planning", "done")
	schreibe(t, filepath.Join(done, "slice-100-a.md"), "# Slice slice-100: A\n\n**Welle:** wave-10.\n")

	b := vorschauVon(t, root, "wave-10", "")
	if hatSperre(b, "altbestand-plan") || hatSperre(b, "kein-schreib-pfad") {
		t.Fatalf("Sperre des Schluessels steht unter einer echten Welle: %v", kennungen(b))
	}
}

func TestAltbestandSperrtBeiBereitsArchiviert(t *testing.T) {
	root := t.TempDir()
	done := filepath.Join(root, "docs", "plan", "planning", "done")
	schreibe(t, filepath.Join(done, "altbestand", "archive.zip"), "PK\n")

	b := vorschauVon(t, root, "altbestand", "")
	if !hatSperre(b, "archiviert") {
		t.Fatalf("Sperre 'archiviert' fehlt unter dem Schluessel 'altbestand': %v", kennungen(b))
	}
}

// TestSchreibeNenntDieVierZahlenUndDieSperren: die Ausgabe traegt die vier
// Einsammel-Zahlen — Mitglieder, wellenlos, fremd, Review-Reports — und nennt
// jede Sperre mit ihrer Kennung.
func TestSchreibeNenntDieVierZahlenUndDieSperren(t *testing.T) {
	root := vollstaendigerBaum(t)
	b := vorschauVon(t, root, "wave-10", "?? scratch.txt\n")
	text := archive.Schreibe(b)
	for _, teil := range []string{
		"archive-welle --vorschau: wave-10",
		"Mitglieder (Welle-Feld nennt wave-10): 1",
		"wellenlos (seit der letzten Closure): 0",
		"fremd (andere Welle, bleibt liegen):  0",
		"Review-Reports (mit Stub):            0",
		"Verweise:",
		"[unsauber]",
	} {
		if !strings.Contains(text, teil) {
			t.Errorf("Ausgabe nennt %q nicht:\n%s", teil, text)
		}
	}
}

// TestSchreibeTrenntDateienVonFundstellen: die Verweis-Zeile traegt ZWEI
// Einheiten, und beide sind beschriftet. Der Fall ist so gebaut, dass die
// Fundstellen-Summe die Datei-Zahl uebersteigt — genau die Lage, in der ein
// gemeinsames "Datei(en)"-Label die drei Klammer-Zahlen als Teilmenge der ersten
// ausgaebe.
func TestSchreibeTrenntDateienVonFundstellen(t *testing.T) {
	root := vollstaendigerBaum(t)
	done := filepath.Join(root, "docs", "plan", "planning", "done")
	schreibe(t, filepath.Join(done, "wave-10-results.md"),
		"# Ergebnis\n\n**Abschluss:** 2026-09-01\n\n"+
			"Geliefert: [a](slice-100-a.md), nochmal [a](done/slice-100-a.md), "+
			"und [plan](wave-10-re-baseline.md).\n")

	text := archive.Schreibe(vorschauVon(t, root, "wave-10", ""))
	want := "  Verweise: 1 Datei(en) betroffen (1 Praefix-, 2 geschwister-relative, 0 aufsteigende Fundstelle(n))"
	if !strings.Contains(text, want) {
		t.Fatalf("Verweis-Zeile nennt die zwei Einheiten nicht getrennt:\nwant %q\n%s", want, text)
	}
}

// TestSchreibeSagtKeineSperre: null Sperren ist eine Aussage und steht als Satz
// da, nicht als Auslassung.
func TestSchreibeSagtKeineSperre(t *testing.T) {
	b := vorschauVon(t, vollstaendigerBaum(t), "wave-10", "")
	if !strings.Contains(archive.Schreibe(b), "Sperren: keine") {
		t.Fatalf("Ausgabe sagt nicht, dass keine Sperre steht:\n%s", archive.Schreibe(b))
	}
}

// TestVorschauNenntUmzugsStubsJeVerweisenderDatei haelt ADR-0112 Festlegung 3
// an der Vorschau: eine Accepted-ADR verweist auf einen Umzug — die Funde-Zeile
// nennt je verweisender Datei die umzogene Ziel-Datei (Haenger-Ziele der
// Klasse), und die [haenger]-Sperre bleibt LEER, weil der schreibende Lauf die
// Pflicht selbst traegt. Gegenbeispiel:
// test/mutations/827-archive-welle-go-umzug-funde-verdrahtung.sh.
func TestVorschauNenntUmzugsStubsJeVerweisenderDatei(t *testing.T) {
	root := vollstaendigerBaum(t)
	schreibe(t, filepath.Join(root, "docs", "plan", "adr", "0033-x.md"),
		"Siehe [slice-100](../planning/done/slice-100-a.md).\n")
	b := vorschauVon(t, root, "wave-10", "")

	want := "docs/plan/adr/0033-x.md -> docs/plan/planning/done/slice-100-a.md"
	if len(b.UmzugsStubs) != 1 || b.UmzugsStubs[0] != want {
		t.Fatalf("UmzugsStubs = %v, want [%s]", b.UmzugsStubs, want)
	}
	if hatSperre(b, "haenger") {
		t.Fatal("die [haenger]-Sperre steht — ihre Rolle bleibt fuer ersatzlos geloeschte Klassen")
	}
	text := archive.Schreibe(b)
	if !strings.Contains(text, want) {
		t.Fatalf("die Funde-Zeile fehlt im Bericht:\n%s", text)
	}
}

// TestVorschauSagtKeinenUmzugsStubOhneReferenz: ohne ausgenommene-Baum-Referenz
// ist die Funde-Zeile leer — ausgeschrieben (ADR-0112 §Fitness Function).
func TestVorschauSagtKeinenUmzugsStubOhneReferenz(t *testing.T) {
	root := vollstaendigerBaum(t)
	b := vorschauVon(t, root, "wave-10", "")
	if len(b.UmzugsStubs) != 0 {
		t.Fatalf("UmzugsStubs = %v, want leer", b.UmzugsStubs)
	}
	text := archive.Schreibe(b)
	if !strings.Contains(text, "Umzugs-Stubs: keine") {
		t.Fatalf("die leere Funde-Zeile steht nicht ausgeschrieben:\n%s", text)
	}
}
