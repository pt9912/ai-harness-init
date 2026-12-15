package archive_test

import (
	"os"
	"path/filepath"
	"strings"
	"testing"
	"unicode/utf8"

	"github.com/pt9912/ai-harness-init/internal/archive"
)

// pruefTag ist der <tag> des synthetischen Baseline-Baums der Tests.
const pruefTag = "v7.1.0"

// vorlagenMarker steht NUR in den Prueftext-Vorlagen und in keiner echten. Ein
// Stub, der ihn traegt, kann seine Form nicht aus dem Code haben.
const vorlagenMarker = "PRUEFBAUM-MARKER"

const vorlageSlice = `# slice-<Kennung> — <Titel>

> **Template-Hinweis.** ` + vorlagenMarker + ` — dieser Absatz faellt beim Kuerzen weg.

Regeln dieses Artefakts: irgendwo im Regelwerk.

## Eine Abschnittsueberschrift, die der Stub nicht traegt

<!-- BEDIENHINWEIS

mehrzeilig, mit Leerzeile darin.
-->

> **ARCHIVIERT** — Volltext:
> ` + "`unzip -p done/<wave-id>/archive.zip <pfad-im-archiv>`" + `

**Welle:** <wave-id | ohne Welle>
**Archiviert mit:** <wave-id> · **Geschlossen:** <JJJJ-MM-TT>
**Hervorgegangen:** <BEO-*, ADR-*, Folge-Slice — oder ` + "`— keine —`" + `>
`

const vorlageWelle = `# <wave-id> — <Titel>

> **Template-Hinweis.** ` + vorlagenMarker + ` — dieser Absatz faellt beim Kuerzen weg.

## Eine Abschnittsueberschrift, die der Stub nicht traegt

> **ARCHIVIERT** — Volltext:
> ` + "`unzip -p done/<wave-id>/archive.zip <pfad-im-archiv>`" + `

**Geschlossen:** <JJJJ-MM-TT> · **Ergebnisnotiz:** <wave-id>-results.md
**Archivierte Vorgänge:** <N Slices, M Reviews>
`

const vorlageReport = `# <Titel>

> **Template-Hinweis.** ` + vorlagenMarker + ` — dieser Absatz faellt beim Kuerzen weg.

## Eine Abschnittsueberschrift, die der Stub nicht traegt

<!-- BEDIEHNHINWEIS, mehrzeilig.

mit Leerzeile darin.
-->

> **ARCHIVIERT** — Volltext:
> ` + "`unzip -p done/<wave-id>/archive.zip <pfad-im-archiv>`" + `

**Archiviert mit:** <wave-id | altbestand>
`

const vorlageUmzug = `# <Titel>

> **Template-Hinweis.** ` + vorlagenMarker + ` — dieser Absatz faellt beim Kuerzen weg.

Regeln dieses Artefakts: irgendwo im Regelwerk, und der Absatz faellt weg.

## Eine Abschnittsueberschrift, die der Stub nicht traegt

> **UMZUGEZOGEN** — der Volltext liegt an der neuen Arbeitsbaum-Adresse:
> ` + "`done/<wave-id>/<pfad-im-arbeitsbaum>`" + `

**Archiviert mit:** <wave-id | altbestand>
## 2. Definition of Done
## 7. Closure-Notiz
- **Gegenstand:** <wave-id | altbestand> — der Volltext dieses Slices liegt byte-genau an der Adresse, die der Umzugs-Zeiger nennt. Der Umzugs-Stub behält diese Zeile an der alten Pfad-Adresse, weil ein Baum, den der Verweis-Nachzug nicht erreicht, auf sie verweist. Die Referenz löst nach dem Ablage-Lauf an dieser Adresse weiter auf, statt ins Leere zu zeigen. Der Originaltext liegt in der Archiv-Abgabe des Laufs, der Stub trägt die weiter auflösenden Adressen je eingehender Verweis.
`

// vorlageUmzugOhneZeiger ist die Umzugs-Stub-Vorlage ohne ihren Zeiger-Block —
// der Stub daraus ist form-widrig und bricht den Lauf an umzugForm
// (TestAnwendenBrichtBeiVerletzterUmzugStubFormAb).
const vorlageUmzugOhneZeiger = `# <Titel>

> **Template-Hinweis.** ` + vorlagenMarker + ` — dieser Absatz faellt beim Kuerzen weg.

**Archiviert mit:** <wave-id | altbestand>
`

// vorlagenBaum legt den synthetischen vendored Baum an und liefert sein
// templates-Verzeichnis. Die Report-Vorlage liegt nebenbei im REPO-EIGENEN
// planning-Baum — dort liest der Träger sie (ADR-0061 Festlegung 2), und die
// Umzugs-Stub-Vorlage (ADR-0112 Festlegung 2) ebenso.
//
// Die zwei Vorlagen sind ABSICHTLICH nicht die echten: sie tragen einen Marker,
// den keine echte traegt. Ein Stub, der ihn abdruckt, hat seine Form aus der
// Datei gelesen — das ist die Eigenschaft, die ADR-0033 Festlegung 3 verlangt.
// Die Deckung gegen die ECHTEN Vorlagen liegt nicht hier: `.dockerignore` haelt
// .harness/baseline aus dem Build-Kontext der Go-Test-Stufe (von .harness/ steht
// allein .harness/skills/ darin), und die Platzhalter-Kopplung
// traegt test/archiv-stub-vorlagen.bats.
func vorlagenBaum(t *testing.T, root string) string {
	t.Helper()
	dir := filepath.Join(root, ".harness", "baseline", pruefTag, "templates", "docs", "plan", "planning")
	schreibe(t, filepath.Join(dir, "archive-stub-slice.template.md"), vorlageSlice)
	schreibe(t, filepath.Join(dir, "archive-stub-wave.template.md"), vorlageWelle)
	schreibe(t, filepath.Join(root, "docs", "plan", "planning", "archive-stub-report.template.md"), vorlageReport)
	schreibe(t, filepath.Join(root, "docs", "plan", "planning", "archive-stub-umzug.template.md"), vorlageUmzug)
	return dir
}

// TestVorlagenVerzeichnisEntdecktDenEinenTag: der <tag> wird gefunden, nicht
// geraten — und zwei Tags sind ein Fehler, kein Rateversuch.
func TestVorlagenVerzeichnisEntdecktDenEinenTag(t *testing.T) {
	root := t.TempDir()
	vorlagenBaum(t, root)
	dir, err := archive.VorlagenVerzeichnis(root)
	if err != nil {
		t.Fatal(err)
	}
	if !strings.Contains(filepath.ToSlash(dir), "/"+pruefTag+"/templates/docs/plan/planning") {
		t.Fatalf("VorlagenVerzeichnis = %q", dir)
	}
	if err := os.MkdirAll(filepath.Join(root, ".harness", "baseline", "v9.99.1"), 0o755); err != nil {
		t.Fatal(err)
	}
	if _, err := archive.VorlagenVerzeichnis(root); err == nil {
		t.Fatal("zwei <tag>-Verzeichnisse: want Fehler, got nil")
	}
}

// TestAusVorlageFaelltOhneVorlageAus ist das rote Gegenbeispiel zu ADR-0033
// Festlegung 3: fehlt die Vorlage, faellt der Aufruf aus, statt eine Form zu
// erfinden.
func TestAusVorlageFaelltOhneVorlageAus(t *testing.T) {
	root := t.TempDir()
	dir := vorlagenBaum(t, root)
	weg := filepath.Join(dir, "archive-stub-slice.template.md")
	if err := os.Remove(weg); err != nil {
		t.Fatal(err)
	}
	text, err := archive.AusVorlage(weg, nil)
	if err == nil {
		t.Fatalf("ohne Vorlage kein Fehler, stattdessen: %q", text)
	}
	if !strings.Contains(err.Error(), "Vorlage fehlt") {
		t.Fatalf("Fehlertext nennt die fehlende Vorlage nicht: %v", err)
	}
}

// TestKuerzeLaesstNurH1ZeigerUndFeldblock: die Kuerzung nimmt genau die drei
// Teile mit, die die Ziel-Form ausmachen — H1, Archiv-Zeiger, letzter Absatz.
// Alles dazwischen schreibt an den Kopierenden und faellt weg.
func TestKuerzeLaesstNurH1ZeigerUndFeldblock(t *testing.T) {
	got := archive.Kuerze(vorlageSlice)
	want := "# slice-<Kennung> — <Titel>\n" +
		"\n" +
		"> **ARCHIVIERT** — Volltext:\n" +
		"> `unzip -p done/<wave-id>/archive.zip <pfad-im-archiv>`\n" +
		"\n" +
		"**Welle:** <wave-id | ohne Welle>\n" +
		"**Archiviert mit:** <wave-id> · **Geschlossen:** <JJJJ-MM-TT>\n" +
		"**Hervorgegangen:** <BEO-*, ADR-*, Folge-Slice — oder `— keine —`>\n"
	if got != want {
		t.Fatalf("Kuerze =\n%q\nwant\n%q", got, want)
	}
}

// TestFormOKMeldetStehengebliebeneUeberschrift haelt die tragende Haelfte der
// Form-Pruefung. Ein Stub mit Zeiger UND vollem Text waere die Archivierung, die
// nicht stattfand — die Ueberschrift ist das Merkmal, an dem das ablesbar ist.
// Gegenbeispiel: test/mutations/239-archive-welle-go-stub-ueberschrift.sh.
func TestFormOKMeldetStehengebliebeneUeberschrift(t *testing.T) {
	gekuerzt := archive.Kuerze(vorlageSlice)
	if err := archive.FormOK(gekuerzt); err != nil {
		t.Fatalf("gekuerzte Vorlage soll die Form erfuellen: %v", err)
	}
	mitUeberschrift := gekuerzt + "\n## Ziel\n\nvoller Text\n"
	err := archive.FormOK(mitUeberschrift)
	if err == nil {
		t.Fatal("Abschnittsueberschrift im Stub: want Fehler, got nil")
	}
	if !strings.Contains(err.Error(), "Abschnittsueberschriften") {
		t.Fatalf("Fehlertext nennt die Ueberschrift nicht: %v", err)
	}
	if err := archive.FormOK("# slice-100 — T\n\n**Welle:** wave-10\n"); err == nil {
		t.Fatal("Stub ohne Archiv-Zeiger: want Fehler, got nil")
	}
}

// TestFormOKUmzugMeldetDieFehlendeMarke haelt die Form-Logik der Umzugsvariante
// am Ort: Umzugs-Zeiger muss da sein, Archiv-Zeiger darf NICHT da sein (der
// Volltext des Umzugs-Stubs liegt an der neuen Arbeitsbaum-Adresse, nicht im
// Zip — ADR-0112 Festlegung 2), Ueberschrift bleibt die tragende Haelfte.
// Gegenbeispiel zur Verdrahtung: test/mutations/825-archive-welle-go-umzug-stub-form-verdrahtung.sh.
func TestFormOKUmzugMeldetDieFehlendeMarke(t *testing.T) {
	gut := "# T\n\n> **UMZUGEZOGEN** — der Volltext liegt an der neuen Arbeitsbaum-Adresse:\n> `done/altbestand/slice-100-a.md`\n\n**Archiviert mit:** altbestand\n"
	if err := archive.FormOKUmzug(gut); err != nil {
		t.Fatalf("Umzugs-Form erfuellt: %v", err)
	}
	if err := archive.FormOKUmzug(gut + "\n## 2. Definition of Done\n## 7. Closure-Notiz\n- **Gegenstand:** altbestand — der Volltext liegt an der neuen Adresse, die der Umzugs-Zeiger nennt. Der Umzugs-Stub behält diese Zeile an der alten Pfad-Adresse, weil ein Baum den Verweis nicht erreicht. Die Referenz löst weiter auf. Der Originaltext liegt in der Archiv-Abgabe.\n"); err != nil {
		t.Fatalf("die Stillgelegt-Fassung gehört zur Umzugs-Form, wie sie das planning-Modul verlangt: %v", err)
	}
	if err := archive.FormOKUmzug(gut + "\n## Ziel\n\nvoller Text\n"); err == nil {		t.Fatal("Abschnittsueberschrift im Umzugs-Stub: want Fehler, got nil")
	}
	if err := archive.FormOKUmzug("# T\n\n**Archiviert mit:** altbestand\n"); err == nil {
		t.Fatal("Umzugs-Stub ohne Umzugs-Zeiger: want Fehler, got nil")
	}
	widrig := "# T\n\n> **ARCHIVIERT** — Volltext:\n> `unzip -p done/x/archive.zip x`\n\n**Archiviert mit:** altbestand\n"
	err := archive.FormOKUmzug(widrig)
	if err == nil || !strings.Contains(err.Error(), "Archiv-Zeiger") {
		t.Fatalf("Archiv-Zeiger im Umzugs-Stub: want Fehler mit Archiv-Zeiger, got %v", err)
	}
}

// TestTitelVonStreiftDenNamen: die benannte Kennung geht samt Trenner vom Titel,
// wie die Nummer. Gegenbeispiel: kennungRE wieder auf `[0-9]+` am Kennungs-Anfang
// verengen — der Name bleibt im Titel stehen.
func TestTitelVonStreiftDenNamen(t *testing.T) {
	faelle := []struct{ kopf, want string }{
		{"# Slice slice-archivierung-erkennt-benannte-slices: Die Archivierung", "Die Archivierung"},
		{"# slice-foo-bar — Der Titel", "Der Titel"},
		{"# Welle wave-adopter-weg-im-ziel — Der Titel", "Der Titel"},
		{"# Welle welle-87: Der Titel", "Der Titel"},
		{"# welle-09-modul-15-konformitaet — Der Titel", "Der Titel"},
		// Gegenprobe: das Wort wellenlos ohne Praefix-Bindestrich trifft die
		// welle-Alternative nicht hinueber — es bleibt im Titel stehen.
		{"# Welle wellenlos-geblieben: Der Titel", "wellenlos-geblieben: Der Titel"},
	}
	for _, f := range faelle {
		if got := archive.TitelVon(f.kopf); got != f.want {
			t.Errorf("TitelVon(%q) = %q, want %q", f.kopf, got, f.want)
		}
	}
}

// TestTitelVonLaesstDenNummernRestStehen misst die vier getroffenen H1-Formen UND
// die zwei Grenzen, die der Funktionskopf benennt: `# Slice 190: T` traegt das
// Wort ohne `slice-`-Praefix, die dritte Ersetzung greift dort nicht, und der Rest
// `190:` bleibt stehen; fehlt der Trenner hinter der Kennung, faellt nur ihr Teil
// bis zum letzten inneren Bindestrich, ohne inneren Bindestrich nichts. Die Faelle
// stehen hier, damit die Zusage nicht weiter reicht als der Code.
func TestTitelVonLaesstDenNummernRestStehen(t *testing.T) {
	faelle := []struct{ kopf, want string }{
		{"# Slice slice-190: Der Titel", "Der Titel"},
		{"# slice-190 — Der Titel", "Der Titel"},
		{"# Welle wave-87: Der Titel", "Der Titel"},
		{"# wave-87 — Der Titel", "Der Titel"},
		{"# slice-001a - Der Titel", "Der Titel"},
		{"# Ganz ohne Kennung", "Ganz ohne Kennung"},
		{"# Slice 190: Der Titel", "190: Der Titel"},
		{"# slice-foo-bar Der Titel", "bar Der Titel"},
		{"# slice-190-2 Der Titel", "2 Der Titel"},
		{"# slice-190 Der Titel", "slice-190 Der Titel"},
	}
	for _, f := range faelle {
		if got := archive.TitelVon(f.kopf); got != f.want {
			t.Errorf("TitelVon(%q) = %q, want %q", f.kopf, got, f.want)
		}
	}
}

// TestGeschlossenDatumNimmtDieLetzteRollenZeile: eine Slice-Datei kann mehrere
// `**Rolle:** … **Datum:**`-Zeilen tragen (Review-Runden); der Abschluss ist die
// letzte. Ohne eine solche Zeile gilt der Ersatz.
func TestGeschlossenDatumNimmtDieLetzteRollenZeile(t *testing.T) {
	inhalt := "**Rolle:** Reviewer · **Datum:** 2026-01-02\n\ntext\n\n**Rolle:** Planner · **Datum:** 2026-03-04\n"
	if got := archive.GeschlossenDatum(inhalt, "—"); got != "2026-03-04" {
		t.Errorf("GeschlossenDatum = %q, want 2026-03-04", got)
	}
	if got := archive.GeschlossenDatum("ohne Zeile\n", "2026-09-09"); got != "2026-09-09" {
		t.Errorf("GeschlossenDatum ohne Zeile = %q, want den Ersatz", got)
	}
}

// TestWelleDatumAusDerErgebnisnotiz liest das Abschluss-Datum der Welle; ohne
// Zeile steht der Leerwert.
func TestWelleDatumAusDerErgebnisnotiz(t *testing.T) {
	if got := archive.WelleDatum("**Abschluss:** 2026-08-01 (Beleg)\n"); got != "2026-08-01" {
		t.Errorf("WelleDatum = %q, want 2026-08-01", got)
	}
	if got := archive.WelleDatum("keine Zeile\n"); got != "—" {
		t.Errorf("WelleDatum ohne Zeile = %q, want —", got)
	}
}

// TestHervorgegangenBautAnkerLinks: jede Kennung wird als Anker-Link NEU gebaut —
// die Pfade der Closure-Notiz gelten fuer die flache done/-Ebene, der Stub liegt
// eine Ebene tiefer, und die ID-Link-Pflicht des Doku-Gates gilt im Stub. Eine
// ADR ohne Datei faellt aus dem Feld, statt einen toten Link zu tragen.
func TestHervorgegangenBautAnkerLinks(t *testing.T) {
	root := t.TempDir()
	schreibe(t, filepath.Join(root, "docs", "plan", "adr", "0033-wellen-archivierung.md"), "# ADR\n")
	schreibe(t, filepath.Join(root, "docs", "plan", "planning", "open", "slice-176-folge.md"), "# x\n")

	inhalt := strings.Join([]string{
		"## 7. Closure-Notiz",
		"- **Beobachtungs-Register:** BEO-ALL/commit-message-ohne-traceability-kennung auf 9x erhoeht",
		"- **Folge-Slices:** slice-176 (Titel) — liegt in `open/`; ADR-0033 traegt den Rest",
		"- **Risiken:** ADR-0099 wird hier nicht als Datei gefuehrt",
	}, "\n")

	got := archive.Hervorgegangen(root, inhalt, "wave-10")
	want := "[`BEO-ALL/commit-message-ohne-traceability-kennung`](../../observations/BEO-ALL/commit-message-ohne-traceability-kennung/observation.md) · " +
		"[`ADR-0033`](../../../adr/0033-wellen-archivierung.md) · [slice-176](../../open/slice-176-folge.md)"
	if got != want {
		t.Fatalf("Hervorgegangen =\n%q\nwant\n%q", got, want)
	}
	if got := archive.Hervorgegangen(root, "## 7\n- **Was lief anders:** nichts\n", "wave-10"); got != "— keine —" {
		t.Fatalf("ohne Ausgangs-Zeile = %q, want den Leerwert", got)
	}
}

// TestHervorgegangenAlteDreistelligeFormBleibtUnerkannt haelt die im
// Funktionskopf von beoRE begruendete Entscheidung: die vor ADR-0034 gefuehrte
// Form `BEO-NNN` wird NICHT mehr erkannt — eine Zeile, die nur sie traegt,
// liefert den Leerwert statt eines Links, den niemand aufloesen koennte.
func TestHervorgegangenAlteDreistelligeFormBleibtUnerkannt(t *testing.T) {
	inhalt := "## 7\n- **Beobachtungs-Register:** BEO-009 auf 9x erhoeht\n"
	if got := archive.Hervorgegangen(t.TempDir(), inhalt, "wave-10"); got != "— keine —" {
		t.Fatalf("Hervorgegangen = %q, want den Leerwert (alte Form nicht mehr erkannt)", got)
	}
}

// TestHervorgegangenUebernimmtBenannteSliceKennung: eine Folge-Slice-Kennung
// ohne Ziffern-Praefix (lowercase Kebab-Case) wird ERKANNT UND AUFGELOEST,
// wenn ihre Datei noch im Lifecycle liegt — mit demselben Anker-Link, den
// eine nummerierte Kennung bekaeme. Die Datei traegt hier KEINEN Titel-Suffix
// (`slice-<slug>.md`, MR-057 Setzung 1) — anders als eine nummerierte, die
// immer einen Titel-Suffix hinter der Nummer traegt.
func TestHervorgegangenUebernimmtBenannteSliceKennung(t *testing.T) {
	root := t.TempDir()
	schreibe(t, filepath.Join(root, "docs", "plan", "planning", "open", "slice-benannter-slug.md"), "# x\n")
	inhalt := "## 7. Closure-Notiz\n- **Folge-Slices:** slice-benannter-slug (Titel) — liegt in `open/`\n"

	got := archive.Hervorgegangen(root, inhalt, "wave-10")
	want := "[slice-benannter-slug](../../open/slice-benannter-slug.md)"
	if got != want {
		t.Fatalf("Hervorgegangen = %q, want %q", got, want)
	}
}

// TestHervorgegangenBenannteKennungOhneDateiBleibtBar: eine benannte Kennung,
// die der Lifecycle nicht mehr fuehrt (keine Datei unter irgendeiner der
// beiden Formen aus sliceDateiMuster aufloesbar), steht bar da statt mit
// einem toten Link — dieselbe Regel wie fuer eine nummerierte Kennung ohne
// Datei (siehe TestSlicePfadRelativLiefertDieAufsteigendeForm, Fall "999").
func TestHervorgegangenBenannteKennungOhneDateiBleibtBar(t *testing.T) {
	root := t.TempDir()
	inhalt := "## 7. Closure-Notiz\n- **Folge-Slices:** slice-nie-angelegter-slug (Titel) — liegt in `open/`\n"

	got := archive.Hervorgegangen(root, inhalt, "wave-10")
	want := "slice-nie-angelegter-slug"
	if got != want {
		t.Fatalf("Hervorgegangen = %q, want %q (kein Lifecycle-Treffer)", got, want)
	}
}

// TestHervorgegangenMischtBenannteUndNummerierteSliceKennung: eine Zeile mit
// beiden Formen liefert fuer BEIDE den Anker-Link, wenn beide Dateien
// existieren — Boundary-Fall fuer die erweiterte Erkennung ueber die
// Ziffern-Grenze hinweg.
func TestHervorgegangenMischtBenannteUndNummerierteSliceKennung(t *testing.T) {
	root := t.TempDir()
	schreibe(t, filepath.Join(root, "docs", "plan", "planning", "open", "slice-176-folge.md"), "# x\n")
	schreibe(t, filepath.Join(root, "docs", "plan", "planning", "open", "slice-benannter-slug.md"), "# x\n")
	inhalt := "## 7\n- **Folge-Slices:** slice-176 (A) und slice-benannter-slug (B) — liegt in `open/`\n"

	got := archive.Hervorgegangen(root, inhalt, "wave-10")
	want := "[slice-176](../../open/slice-176-folge.md) · [slice-benannter-slug](../../open/slice-benannter-slug.md)"
	if got != want {
		t.Fatalf("Hervorgegangen =\n%q\nwant\n%q", got, want)
	}
}

// TestSliceKennungAusTitelSuffixBleibtDieNummer: eine Folge-Slices-Zeile mit
// dem VOLLEN Dateinamen (Titel-Suffix hinter der Nummer, wie ihn Autoren aus
// einem Datei-Browser oder einer Dateiliste kopieren) liefert die
// nummerierte Kennung ALLEIN — die Alternativen-Reihenfolge in sliceRE ist
// dafuer tragend (Go waehlt leftmost-first, nicht leftmost-longest).
// Gegenbeispiel: test/mutations/318-stub-slicere-alternativen-reihenfolge.sh.
func TestSliceKennungAusTitelSuffixBleibtDieNummer(t *testing.T) {
	inhalt := "## 7\n- **Folge-Slices:** slice-170-archivierungs-werkzeug — liegt in `open/`\n"

	got := archive.Hervorgegangen(t.TempDir(), inhalt, "wave-10")
	want := "slice-170"
	if got != want {
		t.Fatalf("Hervorgegangen = %q, want %q (Titel-Suffix darf nicht in die Kennung wandern)", got, want)
	}
}

// TestHervorgegangenFliesstextTokenBleibtVonEchterKennungUnunterscheidbar
// haelt eine GEMESSENE GRENZE fest, keine Zusage: ein Fliesstext-Token
// "slice-mv" (aus einem Befehlsnamen wie "make slice-mv"), das keine Datei
// im Lifecycle referenziert, erscheint bar — genau wie eine echte benannte
// Kennung ohne (mehr) aufloesbare Datei (siehe
// TestHervorgegangenBenannteKennungOhneDateiBleibtBar). Ein Existenz-Guard
// wie in harness/tools/slice-mv.sh rewrite_outgoing_bare_in_file() gibt es
// fuer die Go-Seite nicht (Grenze, dokumentiert am Funktionskopf von
// Hervorgegangen()).
func TestHervorgegangenFliesstextTokenBleibtVonEchterKennungUnunterscheidbar(t *testing.T) {
	root := t.TempDir()
	inhalt := "## 7\n- **Folge-Slices:** keine; der Nachzug via `make slice-mv` genuegt\n"

	got := archive.Hervorgegangen(root, inhalt, "wave-10")
	want := "slice-mv"
	if got != want {
		t.Fatalf("Hervorgegangen = %q, want %q (dokumentierte Grenze, kein Existenz-Guard)", got, want)
	}
}

// TestHervorgegangenLiestDenGanzenListenpunkt: eine Mark-Zeile, deren Listenpunkt
// ueber eingerueckte Zeilen umbrochen ist, traegt ihre Kennungen auch aus den
// Folgezeilen ins Feld — derselbe Verbund, den beoRE, adrRE und sliceRE lesen.
// Die Lesung liegt an ausgangsZeilen; gemessen wird hier der echte Pfad
// (Hervorgegangen). Gegenbeispiel:
// test/mutations/892-stub-lesung-folgezeilen-weg.sh streicht die Folgezeilen.
func TestHervorgegangenLiestDenGanzenListenpunkt(t *testing.T) {
	root := lesungsBaum(t)
	mehrzeilig := strings.Join([]string{
		"## 7. Closure-Notiz",
		"- **Beobachtungs-Register:** BEO-ALL/lesung-liest-den-ganzen-punkt auf 1x",
		"  erhoeht (Beleg: evidence/lesung-umbruch.md); siehe",
		"  ADR-0061 am selben Ort",
		"- **Folge-Slices:** slice-182 (Titel) — liegt in `open/`,",
		"  slice-lesung-umbruch (Titel) — liegt in `next/`",
		"- **Risiken:** keine offenen",
	}, "\n")
	got := archive.Hervorgegangen(root, mehrzeilig, "wave-10")
	want := "[`BEO-ALL/lesung-liest-den-ganzen-punkt`](../../observations/BEO-ALL/lesung-liest-den-ganzen-punkt/observation.md) · " +
		"[`ADR-0061`](../../../adr/0061-y.md) · " +
		"[slice-182](../../open/slice-182-vorgaenger.md) · [slice-lesung-umbruch](../../next/slice-lesung-umbruch.md)"
	if got != want {
		t.Fatalf("Hervorgegangen (umbrochener Punkt) =\n%q\nwant\n%q", got, want)
	}
}

// lesungsBaum legt den Baum fuer die Lesungs-Tests an: eine ADR-0061-Datei und
// zwei Folge-Slices an zwei Lifecycle-Orten.
func lesungsBaum(t *testing.T) string {
	root := t.TempDir()
	schreibe(t, filepath.Join(root, "docs", "plan", "adr", "0061-y.md"), "# ADR\n")
	schreibe(t, filepath.Join(root, "docs", "plan", "planning", "open", "slice-182-vorgaenger.md"), "# x\n")
	schreibe(t, filepath.Join(root, "docs", "plan", "planning", "next", "slice-lesung-umbruch.md"), "# x\n")
	return root
}

// TestHervorgegangenUmbruchLiestWieDieEinzeiligeFassung: derselbe Ausgangs-
// Listenpunkt — einzeilig und ueber eingerueckte Folgezeilen umbrochen — liefert
// byte-identische Felder. Die Lesung darf die Umbruch-Fassung nur als andere
// Form desselben Punkts lesen, nicht als anderen Inhalt.
func TestHervorgegangenUmbruchLiestWieDieEinzeiligeFassung(t *testing.T) {
	root := lesungsBaum(t)
	einzeilig := "- **Beobachtungs-Register:** BEO-ALL/lesung-liest-den-ganzen-punkt auf 1x erhoeht (Beleg: evidence/lesung-umbruch.md); siehe ADR-0061 am selben Ort\n" +
		"- **Folge-Slices:** slice-182 (Titel) — liegt in `open/`, slice-lesung-umbruch (Titel) — liegt in `next/`\n"
	mehrzeilig := strings.Join([]string{
		"- **Beobachtungs-Register:** BEO-ALL/lesung-liest-den-ganzen-punkt auf 1x",
		"  erhoeht (Beleg: evidence/lesung-umbruch.md); siehe",
		"  ADR-0061 am selben Ort",
		"- **Folge-Slices:** slice-182 (Titel) — liegt in `open/`,",
		"  slice-lesung-umbruch (Titel) — liegt in `next/`",
	}, "\n")
	got := archive.Hervorgegangen(root, mehrzeilig, "wave-10")
	want := archive.Hervorgegangen(root, einzeilig, "wave-10")
	if got != want {
		t.Fatalf("umbrochener Punkt =\n%q\nwant identisch zur einzeiligen Fassung\n%q", got, want)
	}
}

// TestHervorgegangenLesungEndetAnDerNichteingeruecktenZeile haelt das Ende der
// Listenpunkt-Lesung fest, wie es am ausgangsZeilen-Kopf steht: eine
// nicht-eingerueckte Zeile schliesst den laufenden Punkt, und eine Leerzeile
// ebenso — eine eingerueckte Zeile hinter beiden gehoert nicht mehr zum Mark.
func TestHervorgegangenLesungEndetAnDerNichteingeruecktenZeile(t *testing.T) {
	faelle := []struct{ name, inhalt, want string }{
		{
			"nicht-eingerueckte Zeile schliesst den Punkt",
			"## 7\n" +
				"- **Beobachtungs-Register:** BEO-ALL/lesungs-ende auf 1x\n" +
				"**Rolle:** Planner · **Datum:** 2026-01-01\n" +
				"  BEO-XY/hinter-dem-schluss-gehoert-nicht-zum-punkt\n",
			"[`BEO-ALL/lesungs-ende`](../../observations/BEO-ALL/lesungs-ende/observation.md)",
		},
		{
			"Leerzeile schliesst den Punkt",
			"## 7\n" +
				"- **Beobachtungs-Register:** BEO-ALL/lesungs-ende-auf 1x\n" +
				"\n" +
				"  BEO-XY/nach-der-leerzeile-gehoert-nicht-zum-punkt\n",
			"[`BEO-ALL/lesungs-ende-auf`](../../observations/BEO-ALL/lesungs-ende-auf/observation.md)",
		},
	}
	for _, f := range faelle {
		t.Run(f.name, func(t *testing.T) {
			if got := archive.Hervorgegangen(t.TempDir(), f.inhalt, "wave-10"); got != f.want {
				t.Fatalf("Hervorgegangen = %q, want %q", got, f.want)
			}
		})
	}
}

// TestStubZeilenFortsetzungsFormBrichtDeterministisch haelt die Fortsetzungs-
// Form des Umbruchs byte-genau fest, wie sie am Kopf von stubZeilenGrenze und
// umbrocheneStubZeilen steht: Leit-Prefix wiederholt sich, die Fortsetzung
// traegt zwei Leerzeichen, der Bruch liegt am letzten Leerzeichen vor der
// Grenze; reicht dort keins, bricht die Zeile hart und teilt den Token. Die
// drei Faelle decken die drei Bruch-Klassen: Trennzeichen-Bruch am Zeiger,
// Trennzeichen-Bruch im Feld und den harten Schnitt um das Token.
func TestStubZeilenFortsetzungsFormBrichtDeterministisch(t *testing.T) {
	root := t.TempDir()
	pfad := filepath.Join(vorlagenBaum(t, root), "form-vorlage.template.md")
	vorlage := "# T\n\n> **ARCHIVIERT** — Volltext:\n> `unzip -p done/x/archive.zip <Pfad>`\n\n**Feld:** <Wert>\n"
	schreibe(t, pfad, vorlage)

	// Zwoelf Token zu je zehn Zeichen, mit Leerzeichen verbunden: 131 Zeichen.
	token := make([]string, 12)
	for i := range token {
		token[i] = "abcdefghij"
	}
	tokens := strings.Join(token, " ")

	faelle := []struct {
		name  string
		pfadW string
		wertW string
		want  string
	}{
		{
			"Bruch am letzten Leerzeichen vor der Grenze (Zeiger)",
			// Der Pfad-Token (93 Zeichen) laesst sich nicht mehr auf die
			// Zeiger-Zeile ziehen; der Bruch liegt hinter der Archiv-Adresse,
			// der Token geht GANZ auf die Fortsetzung.
			strings.Repeat("ab", 45) + ".md",
			"kurz",
			"# T\n\n> **ARCHIVIERT** — Volltext:\n" +
				"> `unzip -p done/x/archive.zip\n" +
				">   " + strings.Repeat("ab", 45) + ".md`\n" +
				"\n**Feld:** kurz\n",
		},
		{
			"Bruch am letzten Leerzeichen vor der Grenze (Feld)",
			// Neun Token passen hinter das Feld-Label in 108 Zeichen; der
			// Zehnte waere ueber der Grenze und startet die Fortsetzung.
			"kurz",
			tokens,
			"# T\n\n> **ARCHIVIERT** — Volltext:\n" +
				"> `unzip -p done/x/archive.zip kurz`\n" +
				"\n**Feld:** " + strings.Join(token[:9], " ") + "\n" +
				"  " + strings.Join(token[9:], " ") + "\n",
		},
		{
			"haarter Schnitt, wenn das Token allein die Grenze uebersteigt",
			// Ein Token aus 130 Zeichen ohne ein einziges Leerzeichen: der
			// Bruch am Feld-Label legt es auf eine eigene Zeile, und diese
			// Zeile wird an Zeichen 118 hart geteilt — der eine Fall, in dem
			// ein Token geteilt wird, wie es der Kopf von umbrocheneZeile
			// benennt.
			"kurz",
			strings.Repeat("abcdefghij", 13),
			"# T\n\n> **ARCHIVIERT** — Volltext:\n" +
				"> `unzip -p done/x/archive.zip kurz`\n" +
				"\n**Feld:**\n" +
				"  " + strings.Repeat("abcdefghij", 11) + "abcdefgh\n" +
				"  ijabcdefghij\n",
		},
	}
	for _, f := range faelle {
		t.Run(f.name, func(t *testing.T) {
			text, err := archive.AusVorlage(pfad, []archive.Ersetzung{{"<Pfad>", f.pfadW}, {"<Wert>", f.wertW}})
			if err != nil {
				t.Fatal(err)
			}
			if text != f.want {
				t.Fatalf("Umbruch =\n%q\nwant\n%q", text, f.want)
			}
			for _, zeile := range strings.Split(text, "\n") {
				if utf8.RuneCountInString(zeile) > 120 {
					t.Errorf("erzeugte Zeile ueber stubZeilenGrenze (%d): %q", utf8.RuneCountInString(zeile), zeile)
				}
			}
		})
	}
}

// TestSlicePfadRelativLiefertDieAufsteigendeForm: ein Folge-Slice, der noch flach
// in done/ liegt, wird vom Stub aus mit `../<datei>.md` adressiert. Genau diese
// Form schreibt das Werkzeug damit selbst in den Bestand — sie ist der Grund, aus
// dem der Verweis-Nachzug eine dritte Ersetzungsrichtung fuehrt. Dieselben vier
// Lagen tragen eine BENANNTE Kennung (Datei exakt, kein Titel-Suffix) ebenso wie
// eine nummerierte (Titel-Suffix hinter der Nummer) — beide Formen aus
// sliceDateiMuster nebeneinander im selben Fall-Katalog.
func TestSlicePfadRelativLiefertDieAufsteigendeForm(t *testing.T) {
	root := t.TempDir()
	done := filepath.Join(root, "docs", "plan", "planning", "done")
	schreibe(t, filepath.Join(done, "slice-176-flach.md"), "# x\n")
	schreibe(t, filepath.Join(done, "wave-09", "slice-177-frueher.md"), "# x\n")
	schreibe(t, filepath.Join(done, "wave-10", "slice-178-eigen.md"), "# x\n")
	schreibe(t, filepath.Join(root, "docs", "plan", "planning", "next", "slice-179-offen.md"), "# x\n")
	schreibe(t, filepath.Join(done, "slice-flach-benannt.md"), "# x\n")
	schreibe(t, filepath.Join(done, "wave-09", "slice-frueher-benannt.md"), "# x\n")
	schreibe(t, filepath.Join(done, "wave-10", "slice-eigen-benannt.md"), "# x\n")
	schreibe(t, filepath.Join(root, "docs", "plan", "planning", "next", "slice-offen-benannt.md"), "# x\n")

	faelle := []struct{ kennung, want string }{
		{"178", "slice-178-eigen.md"},
		{"176", "../slice-176-flach.md"},
		{"177", "../wave-09/slice-177-frueher.md"},
		{"179", "../../next/slice-179-offen.md"},
		{"999", ""},
		{"eigen-benannt", "slice-eigen-benannt.md"},
		{"flach-benannt", "../slice-flach-benannt.md"},
		{"frueher-benannt", "../wave-09/slice-frueher-benannt.md"},
		{"offen-benannt", "../../next/slice-offen-benannt.md"},
		{"nie-existierender-slug", ""},
	}
	for _, f := range faelle {
		if got := archive.SlicePfadRelativ(root, f.kennung, "wave-10"); got != f.want {
			t.Errorf("SlicePfadRelativ(%s) = %q, want %q", f.kennung, got, f.want)
		}
	}
}

// TestVorschauMeldetKeineVorlagenSperreAmVollstaendigenSatz ist die Happy-Haelfte
// der Vorlagen-Klasse: liegen alle Stub-Vorlagen an den Pfaden, die der
// schreibende Lauf liest — die zwei vendored ueber VorlagenVerzeichnis und die
// zwei repo-eigenen ueber planningVorlagePfad —, steht keine [vorlage]-Sperre,
// auch dann, wenn der Lauf die Report- und die Umzugs-Vorlage dieses Mal nicht
// liest (keine Reviews, kein Umzugs-Verweis).
func TestVorschauMeldetKeineVorlagenSperreAmVollstaendigenSatz(t *testing.T) {
	b := vorschauVon(t, vollstaendigerBaum(t), "wave-10", "")
	if hatSperre(b, "vorlage") {
		t.Fatalf("Sperren = %v, want keine [vorlage]-Sperre am vollstaendigen Satz", kennungen(b))
	}
}

// TestVorschauSperrtOhneFehlendeStubVorlageNamentlich ist die Negativ-Haelfte der
// Vorlagen-Klasse: fehlt eine Vorlage, die der Lauf liest, steht die Sperre im
// Bericht und nennt den Pfad, an dem der schreibende Lauf sonst erst NACH Commit 1
// am "Vorlage fehlt"-Ausgang braeche. Die Pfad-Form kommt aus
// planningVorlagePfad, der Quelle des Laufs — kein nachgebauter Vorlagen-Standort.
// Die Umzugs-Vorlage bleibt liegen: sie liest der Lauf erst bei einem Umzugs-Verweis
// (TestVorschauPrueftDieUmzugsVorlageNurBeiFund), und der Baum traegt keinen.
func TestVorschauSperrtOhneFehlendeStubVorlageNamentlich(t *testing.T) {
	root := vollstaendigerBaum(t)
	schreibe(t, filepath.Join(root, "docs", "reviews", "slice-100-a-eine-runde.md"),
		"# Review zu slice-100\n\n**Befund:** keiner\n")
	if err := os.Remove(filepath.Join(root, "docs", "plan", "planning", "archive-stub-report.template.md")); err != nil {
		t.Fatal(err)
	}
	schreibe(t, filepath.Join(root, "README.md"), "[Review](docs/reviews/slice-100-a-eine-runde.md)\n")
	b := vorschauVon(t, root, "wave-10", "")
	var s *archive.Sperre
	for i := range b.Sperren {
		if b.Sperren[i].Kennung == "vorlage" {
			s = &b.Sperren[i]
		}
	}
	if s == nil {
		t.Fatalf("Sperren = %v, want [vorlage]", kennungen(b))
	}
	if !strings.Contains(s.Grund, "1 Stub-Vorlage(n) fehlen") {
		t.Errorf("Grund = %q, want die Zahl der fehlenden Vorlagen", s.Grund)
	}
	zeilen := strings.Join(s.Zeilen, "\n")
	if !strings.Contains(zeilen, "docs/plan/planning/archive-stub-report.template.md") {
		t.Errorf("die Sperre nennt die fehlende Report-Vorlage nicht: %v", s.Zeilen)
	}
	if strings.Contains(zeilen, "archive-stub-umzug.template.md") {
		t.Errorf("die Umzugs-Vorlage steht im Sperren-Block ohne Umzugs-Verweis: %v", s.Zeilen)
	}
}

// TestVorschauPrueftDieUmzugsVorlageNurBeiFund haelt die Bedingung der
// Vorlagen-Klasse: die Umzugs-Vorlage sperrt nur, wenn ein Verweis aus dem
// Suchraum-Differenzial einen Umzugs-Stub ausloesen wuerde. Der Pfad des
// geprueften Kandidaten ist derselbe, an dem der schreibende Lauf liest.
func TestVorschauPrueftDieUmzugsVorlageNurBeiFund(t *testing.T) {
	root := vollstaendigerBaum(t)
	schreibe(t, filepath.Join(root, "docs", "plan", "adr", "0099-titel.md"),
		"# ADR-0099\n\nSiehe [slice-100](../planning/done/slice-100-a.md).\n")
	if err := os.Remove(filepath.Join(root, "docs", "plan", "planning", "archive-stub-umzug.template.md")); err != nil {
		t.Fatal(err)
	}
	b := vorschauVon(t, root, "wave-10", "")
	if !hatSperre(b, "vorlage") {
		t.Fatalf("Sperren = %v, want [vorlage] bei Umzugs-Fund", kennungen(b))
	}
	ohne := vollstaendigerBaum(t)
	schreibe(t, filepath.Join(ohne, "docs", "plan", "adr", "0099-titel.md"),
		"# ADR-0099\n\nSiehe [slice-100](../planning/done/slice-100-a.md).\n")
	b2 := vorschauVon(t, ohne, "wave-10", "")
	if hatSperre(b2, "vorlage") {
		t.Fatalf("ohne Umzugs-Verweis steht eine Vorlagen-Sperre: %v", kennungen(b2))
	}
}

// TestVorschauSperrtGanzBeiNichtAufloesbaremVorlagenSatz haelt den fail-closed-
// Ausgang der tag-Aufloesung: der Lauf haette am selben Ausgang abgebrochen, die
// Vorschau nennt ihn im Sperren-Block und ohne Vorlagen, weil sie den Satz nicht
// aufloesen konnte.
func TestVorschauSperrtGanzBeiNichtAufloesbaremVorlagenSatz(t *testing.T) {
	root := vollstaendigerBaum(t)
	if err := os.MkdirAll(filepath.Join(root, ".harness", "baseline", "v9.99.1"), 0o755); err != nil {
		t.Fatal(err)
	}
	b := vorschauVon(t, root, "wave-10", "")
	var s *archive.Sperre
	for i := range b.Sperren {
		if b.Sperren[i].Kennung == "vorlage" {
			s = &b.Sperren[i]
		}
	}
	if s == nil {
		t.Fatalf("Sperren = %v, want [vorlage] beim nicht aufloesbaren Satz", kennungen(b))
	}
	if !strings.Contains(s.Grund, "nicht aufloesbar") {
		t.Errorf("Grund = %q, want die nicht aufloesbare Aufloesung", s.Grund)
	}
	abhilfe := strings.Join(s.Zeilen, "\n")
	if !strings.Contains(abhilfe, "wiederherstellen") {
		t.Errorf("Zeilen = %v, want die Abhilfe des satzweiten Ausgangs", s.Zeilen)
	}
}

// TestVorschauLiestDieWelleVorlageNurMitPlan haelt die Lesens-Bedingung der
// Welle-Vorlage: der Altbestand-Lauf hat keinen Welle-Plan und liest die
// Vorlage nicht (schreibeStubs baut den Welle-Stub nur fuer den Plan) — eine
// fehlende Welle-Vorlage sperrt ihn darum NICHT, wohl aber den Welle-Lauf,
// dessen Plan die Vorlage verlangt.
func TestVorschauLiestDieWelleVorlageNurMitPlan(t *testing.T) {
	altbestand := t.TempDir()
	vorlagenBaum(t, altbestand)
	done := filepath.Join(altbestand, "docs", "plan", "planning", "done")
	schreibe(t, filepath.Join(done, "slice-100-a.md"), "# Slice slice-100: A\n\n**Welle:** ohne Welle.\n")
	if err := os.Remove(filepath.Join(altbestand, ".harness", "baseline", pruefTag,
		"templates", "docs", "plan", "planning", "archive-stub-wave.template.md")); err != nil {
		t.Fatal(err)
	}
	b := vorschauVon(t, altbestand, "altbestand", "")
	if hatSperre(b, "vorlage") {
		t.Fatalf("Altbestand ohne Welle-Vorlage sperrt mit falschem Grund: %v", kennungen(b))
	}
	mitPlan := vollstaendigerBaum(t)
	if err := os.Remove(filepath.Join(mitPlan, ".harness", "baseline", pruefTag,
		"templates", "docs", "plan", "planning", "archive-stub-wave.template.md")); err != nil {
		t.Fatal(err)
	}
	b2 := vorschauVon(t, mitPlan, "wave-10", "")
	var s *archive.Sperre
	for i := range b2.Sperren {
		if b2.Sperren[i].Kennung == "vorlage" {
			s = &b2.Sperren[i]
		}
	}
	if s == nil {
		t.Fatalf("Welle-Lauf ohne Welle-Vorlage sperrt nicht: %v", kennungen(b2))
	}
	if !strings.Contains(strings.Join(s.Zeilen, "\n"), "archive-stub-wave.template.md") {
		t.Errorf("die Sperre nennt die Welle-Vorlage nicht: %v", s.Zeilen)
	}
}

// TestVorschauLiestDieSliceVorlageNurMitUmzug haelt die Lesens-Bedingung der
// Slice-Vorlage: schreibeStubs ruft sliceStub je eigenen Slice — ein Lauf
// ohne eigenen Slice (auch mit Welle-Plan) liest sie nicht und sperrt nicht
// an ihrer Fehlle, ein Lauf mit eigenem Slice schon. Den Zustand, in dem
// allein der Welle-Plan umzieht, haelt
// TestVorschauLiestDieSliceVorlageNurAmEigenenSlice.
func TestVorschauLiestDieSliceVorlageNurMitUmzug(t *testing.T) {
	ohneUmzug := t.TempDir()
	vorlagenBaum(t, ohneUmzug)
	done := filepath.Join(ohneUmzug, "docs", "plan", "planning", "done")
	schreibe(t, filepath.Join(done, "slice-900-fremd.md"), "# Slice slice-900: Fremd\n\n**Welle:** wave-99.\n")
	if err := os.Remove(filepath.Join(ohneUmzug, ".harness", "baseline", pruefTag,
		"templates", "docs", "plan", "planning", "archive-stub-slice.template.md")); err != nil {
		t.Fatal(err)
	}
	b := vorschauVon(t, ohneUmzug, "wave-10", "")
	if hatSperre(b, "vorlage") {
		t.Fatalf("Lauf ohne Umzug sperrt wegen der Slice-Vorlage falsch: %v", kennungen(b))
	}
	if !hatSperre(b, "kein-slice") {
		t.Fatalf("der Baum traegt keine Slices — die kein-slice-Sperre fehlt, der Vorlagen-Fall misst dann nichts: %v", kennungen(b))
	}
	mitUmzug := vollstaendigerBaum(t)
	if err := os.Remove(filepath.Join(mitUmzug, ".harness", "baseline", pruefTag,
		"templates", "docs", "plan", "planning", "archive-stub-slice.template.md")); err != nil {
		t.Fatal(err)
	}
	b2 := vorschauVon(t, mitUmzug, "wave-10", "")
	if !hatSperre(b2, "vorlage") {
		t.Fatalf("Lauf mit Umzug sperrt ohne die fehlende Slice-Vorlage nicht: %v", kennungen(b2))
	}
}

// TestVorschauLiestDieSliceVorlageNurAmEigenenSlice haelt die Lesens-Bedingung
// am NICHT-Plan-Umzug: sliceStub fuellt je Nicht-Plan-Umzug — ein Lauf, der
// allein den Welle-Plan umzieht (0 Slices), liest die Slice-Vorlage nicht und
// sperrt an deren Fehlen nicht, auch wenn der Welle-Plan die Umzugs-Menge
// traegt.
func TestVorschauLiestDieSliceVorlageNurAmEigenenSlice(t *testing.T) {
	planOhneSlice := t.TempDir()
	vorlagenBaum(t, planOhneSlice)
	done := filepath.Join(planOhneSlice, "docs", "plan", "planning", "done")
	schreibe(t, filepath.Join(done, "wave-11-eine-welle.md"), "# Welle wave-11: Der Plan\n")
	schreibe(t, filepath.Join(done, "wave-11-results.md"), "# Ergebnis\n\n**Abschluss:** 2026-11-01\n")
	if err := os.Remove(filepath.Join(planOhneSlice, ".harness", "baseline", pruefTag,
		"templates", "docs", "plan", "planning", "archive-stub-slice.template.md")); err != nil {
		t.Fatal(err)
	}
	b := vorschauVon(t, planOhneSlice, "wave-11", "")
	if hatSperre(b, "vorlage") {
		t.Fatalf("Welle-Plan ohne eigenen Slice sperrt an der Slice-Vorlage falsch: %v", kennungen(b))
	}
	if !hatSperre(b, "kein-slice") {
		t.Fatalf("der Baum traegt keinen Slice — die kein-slice-Sperre fehlt, der Vorlagen-Fall misst dann nichts: %v", kennungen(b))
	}
}
