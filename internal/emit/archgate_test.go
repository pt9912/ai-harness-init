package emit_test

import (
	"bytes"
	"context"
	"errors"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
	"testing"

	"github.com/pt9912/ai-harness-init/internal/emit"
)

// printedPin ist der Pin, den die --print-mk-Attrappe DRUCKT — bewusst ein anderer als
// der, mit dem sie „erzeugt" wurde. Genau diese Lage hat a-check v0.15.0 real: der im
// Binary gebackene Pin hinkt dem laufenden Image nach.
const printedPin = "sha256:1111111111111111111111111111111111111111111111111111111111111111"

const rawArchMK = `# a-check.mk — Architektur-Gate via a-check, zum ` + "`include`" + ` in das
# Makefile des konsumierenden Repos. Erzeugt von ` + "`a-check --print-mk`" + `.
#
# A_CHECK_IMAGE wird beim Release auf ` + "`@sha256:…`" + ` digest-gepinnt.
A_CHECK_IMAGE ?= ghcr.io/pt9912/a-check@` + printedPin + `

.PHONY: a-check a-check-graph
a-check: ## Architektur: Hexagon-Regeln via a-check (netzlos, read-only).
` + "\t" + `$(DOCKER) run --rm --network none -v "$(CURDIR)":/src:ro $(A_CHECK_IMAGE) /src

a-check-graph: ## Architektur-Graph (Mermaid) aus .a-check.yml auf stdout (read-only, kein Scan).
` + "\t" + `$(DOCKER) run --rm --network none -v "$(CURDIR)":/src:ro $(A_CHECK_IMAGE) --print-graph /src
`

func fakePrintMK(raw string, err error) emit.PrintMK {
	return func(context.Context, string) ([]byte, error) {
		if err != nil {
			return nil, err
		}
		return []byte(raw), nil
	}
}

// TestAdaptArchMK_PinsProducingRef (slice-046, LH-QA-02): das emittierte Fragment traegt
// den Digest, der es ERZEUGT hat — nicht den gedruckten. Ohne dieses Umpinnen emittierte
// der Bootstrap eine stille Unwahrheit („dieses Fragment stammt von Image X", waehrend
// Y lief). Rot-Gegenbeispiel: test/mutations laesst die Pin-Zeile unveraendert.
func TestAdaptArchMK_PinsProducingRef(t *testing.T) {
	ref := "ghcr.io/pt9912/a-check@" + emit.DefaultArchDigest
	got, err := emit.AdaptArchMK([]byte(rawArchMK), ref)
	if err != nil {
		t.Fatalf("AdaptArchMK: %v", err)
	}
	s := string(got)
	if !strings.Contains(s, "A_CHECK_IMAGE ?= "+ref+"\n") {
		t.Errorf("Fragment nicht auf die erzeugende Referenz gepinnt:\n%s", s)
	}
	if strings.Contains(s, printedPin) {
		t.Errorf("Fragment traegt weiter den GEDRUCKTEN Pin:\n%s", s)
	}
	if !strings.Contains(s, "Emittiert von ai-harness-init") {
		t.Errorf("Adopter-Kopf fehlt:\n%s", s)
	}
	if !strings.Contains(s, ".PHONY: a-check a-check-graph") {
		t.Errorf("Tool-Targets nicht verbatim uebernommen:\n%s", s)
	}
}

// TestAdaptArchMK_RootZieleTragenCarrierAuswahl (Entscheidung je Lauf, ADR-0109):
// die Adaption haengt dem tool-generierten Root-a-check.mk dieselbe Ablage-Auswahl an,
// die die d-check-Adaption und das modul-scoped Fragment tragen — die Rezepte fahren
// die Auswahl-Variablen, der Carrier-Zug faehrt die Binary mit der Scan-Wurzel,
// der docker-Lauf bleibt Rueffall-Zweig. Rot-Gegenbeispiel: test/mutations 873
// streicht den Carrier-Zug der Auswahl.
func TestAdaptArchMK_RootZieleTragenCarrierAuswahl(t *testing.T) {
	ref := "ghcr.io/pt9912/a-check@" + emit.DefaultArchDigest
	got, err := emit.AdaptArchMK([]byte(rawArchMK), ref)
	if err != nil {
		t.Fatalf("AdaptArchMK: %v", err)
	}
	s := string(got)
	for _, want := range []string{
		"A_CHECK_CARRIER ?= .harness/state/bin/a-check",
		"ifeq ($(wildcard $(A_CHECK_CARRIER)),)",
		`A_CHECK_RUN = $(DOCKER) run --rm --network none -v "$(CURDIR)":/src:ro $(A_CHECK_IMAGE) /src`,
		`A_CHECK_RUN = "$(A_CHECK_CARRIER)" "$(CURDIR)"`,
		`A_CHECK_RUN_GRAPH = "$(A_CHECK_CARRIER)" --print-graph "$(CURDIR)"`,
		"\t$(A_CHECK_RUN)\n",
		"\t$(A_CHECK_RUN_GRAPH)\n",
		"endif",
	} {
		if !strings.Contains(s, want) {
			t.Errorf("Root-Fragment ohne Carrier-Auswahl-Teil %q:\n%s", want, s)
		}
	}
	for _, zeile := range strings.Split(s, "\n") {
		if strings.HasPrefix(zeile, "\t") && strings.Contains(zeile, "docker") {
			t.Errorf("eine Root-Rezept-Zeile faehrt docker direkt statt ueber die Auswahl-Variable: %q", zeile)
		}
	}
}

// TestAdaptArchMK_RezeptFormVerrutscht (fail-closed je --print-mk-Format): traegt die
// Ausgabe ein a-check-Rezept in abweichender Form, haengt die Adaption ab, statt ein
// Fragment zu emittieren, dessen Rezepte am Daemon haetten.
func TestAdaptArchMK_RezeptFormVerrutscht(t *testing.T) {
	verrutscht := strings.Replace(rawArchMK, `$(DOCKER) run --rm --network none -v "$(CURDIR)":/src:ro $(A_CHECK_IMAGE) /src`,
		"docker run -it foo /src", 1)
	verrutscht = strings.Replace(verrutscht, `$(DOCKER) run --rm --network none -v "$(CURDIR)":/src:ro $(A_CHECK_IMAGE) --print-graph /src`,
		"docker run -it foo /src", 1)
	if _, err := emit.AdaptArchMK([]byte(verrutscht), "ref"); err == nil {
		t.Error("AdaptArchMK ueber abweichender Rezept-Form = nil, want Fehler")
	}
}

// TestAdaptArchMK_UnknownFormat (slice-046): aendert a-check sein --print-mk-Format so,
// dass der Anker fehlt, bricht die Adaption HART ab — statt ein halb adaptiertes (also
// falsch gepinntes) Fragment zu emittieren.
func TestAdaptArchMK_UnknownFormat(t *testing.T) {
	if _, err := emit.AdaptArchMK([]byte("# nur ein Kommentar\n"), "ref"); err == nil {
		t.Error("AdaptArchMK ohne Anker = nil, want Fehler")
	}
}

// TestArchGateMk_RootAndScoped (slice-046): am Root haengt das Fragment das Tool-eigene
// Target an GATE_CHECKS; im Unterverzeichnis definiert es ein modul-scoped Target, das
// NUR das Modul mountet — sonst liefe a-check mit der Modul-Config ueber dem ganzen Repo.
// Beide tragen den include-once-Waechter (zwei hexSlice-Module -> sonst `overriding recipe`).
func TestArchGateMk_RootAndScoped(t *testing.T) {
	root := emit.ArchGateMk("go", ".")
	if !strings.Contains(root, "GATE_CHECKS += a-check\n") {
		t.Errorf("Root-Fragment haengt a-check nicht an GATE_CHECKS:\n%s", root)
	}
	if strings.Contains(root, "a-check-go:") {
		t.Errorf("Root-Fragment definiert ein modul-scoped Target:\n%s", root)
	}
	scoped := emit.ArchGateMk("apps-hex", "apps/hex")
	for _, want := range []string{
		"\na-check-apps-hex: ##",
		"-v \"$(CURDIR)/apps/hex\":/src:ro",
		"GATE_CHECKS += a-check-apps-hex\n",
	} {
		if !strings.Contains(scoped, want) {
			t.Errorf("scoped Fragment ohne %q:\n%s", want, scoped)
		}
	}
	if strings.Contains(scoped, "GATE_CHECKS += a-check\n") {
		t.Errorf("scoped Fragment haengt das UNSCOPED Target an GATE_CHECKS (Kollision):\n%s", scoped)
	}
	for _, frag := range []string{root, scoped} {
		if !strings.Contains(frag, "ifndef ARCH_GATE_MK_INCLUDED\nARCH_GATE_MK_INCLUDED := 1\ninclude a-check.mk\nendif\n") {
			t.Errorf("Fragment ohne include-once-Waechter:\n%s", frag)
		}
	}
}

// TestArchGateMk_WaechterKeytNichtAufNutzerVariable (slice-046, Review F-1 / Verifier R-1):
// der include-once-Waechter darf NICHT auf A_CHECK_IMAGE keyen. make importiert die
// Umgebung, und A_CHECK_IMAGE ist der dokumentierte Adopter-Override (a-check.mk bietet
// sie per `?=` an): wer ihn benutzt, verlöre sonst den `include`, und im ROOT-Fragment
// zeigte `GATE_CHECKS += a-check` auf ein undefiniertes Target — der Override schaltete
// das Gate ab. Rot-Gegenbeispiel: test/mutations 70 setzt den Waechter auf A_CHECK_IMAGE
// zurueck. Das VERHALTEN unter gesetzter Variable belegt zusaetzlich make full-smoke.
func TestArchGateMk_WaechterKeytNichtAufNutzerVariable(t *testing.T) {
	for _, frag := range []string{emit.ArchGateMk("go", "."), emit.ArchGateMk("apps-hex", "apps/hex")} {
		if strings.Contains(frag, "ifndef A_CHECK_IMAGE") {
			t.Errorf("include-once-Waechter keyt auf den Adopter-Override A_CHECK_IMAGE:\n%s", frag)
		}
	}
}

// TestArchGate_WritesArtifacts (slice-046, LH-FA-07): der Emitter schreibt die drei
// Artefakte an ihre Plaetze — Config IM MODUL, Tool-Fragment im Ziel-Root, Gate-Fragment
// unter harness/mk/.
func TestArchGate_WritesArtifacts(t *testing.T) {
	dir := t.TempDir()
	opts := emit.Options{Image: emit.DefaultArchImage, Digest: emit.DefaultArchDigest}
	if err := emit.ArchGate(context.Background(), dir, "apps/hex", "apps-hex", "layers: …\n", opts, fakePrintMK(rawArchMK, nil)); err != nil {
		t.Fatalf("ArchGate: %v", err)
	}
	for _, rel := range []string{
		"apps/hex/" + emit.ArchConfigName,
		emit.ArchMkPath,
		emit.ArchGateMkPath("apps-hex"),
	} {
		if _, err := os.Stat(filepath.Join(dir, filepath.FromSlash(rel))); err != nil {
			t.Errorf("%s nicht emittiert: %v", rel, err)
		}
	}
}

// TestArchGate_IdempotenzKlassen (slice-046, ADR-0007/slice-038): die Schicht-Config ist
// SKIP-IF-PRESENT (der Adopter ersetzt example/greet durch seine Areas — ein Re-Lauf darf
// das nie clobbern), das tool-generierte Fragment KONVERGENT (heilt Drift/Digest-Bump).
func TestArchGate_IdempotenzKlassen(t *testing.T) {
	dir := t.TempDir()
	opts := emit.Options{Image: emit.DefaultArchImage, Digest: emit.DefaultArchDigest}
	src := fakePrintMK(rawArchMK, nil)
	if err := emit.ArchGate(context.Background(), dir, ".", "go", "kanonisch\n", opts, src); err != nil {
		t.Fatalf("ArchGate (1. Lauf): %v", err)
	}
	cfgPath := filepath.Join(dir, emit.ArchConfigName)
	if err := os.WriteFile(cfgPath, []byte("adopter-eigene Schichten\n"), 0o644); err != nil {
		t.Fatalf("setup: %v", err)
	}
	mkPath := filepath.Join(dir, emit.ArchMkPath)
	if err := os.WriteFile(mkPath, []byte("# drift\n"), 0o644); err != nil {
		t.Fatalf("setup: %v", err)
	}
	if err := emit.ArchGate(context.Background(), dir, ".", "go", "kanonisch\n", opts, src); err != nil {
		t.Fatalf("ArchGate (2. Lauf): %v", err)
	}
	if got := readFileT(t, cfgPath); got != "adopter-eigene Schichten\n" {
		t.Errorf(".a-check.yml wurde geclobbert (skip-if-present verletzt): %q", got)
	}
	if got := readFileT(t, mkPath); strings.Contains(got, "# drift") {
		t.Errorf("a-check.mk heilte die Drift nicht (konvergent verletzt): %q", got)
	}
}

// TestArchGate_PrintFehlerSchreibtNichts (slice-046): faellt die Fragment-Quelle, wird
// NICHTS geschrieben — kein halb emittiertes Gate (dieselbe Reihenfolge-Disziplin wie
// bei DocGate: erst die fallierbaren Schritte, dann die Schreibvorgaenge).
func TestArchGate_PrintFehlerSchreibtNichts(t *testing.T) {
	dir := t.TempDir()
	opts := emit.Options{Image: emit.DefaultArchImage, Digest: emit.DefaultArchDigest}
	err := emit.ArchGate(context.Background(), dir, ".", "go", "cfg\n", opts, fakePrintMK("", errors.New("kein docker")))
	if err == nil {
		t.Fatal("ArchGate mit fallierender Quelle = nil, want Fehler")
	}
	entries, readErr := os.ReadDir(dir)
	if readErr != nil {
		t.Fatalf("ReadDir: %v", readErr)
	}
	if len(entries) != 0 {
		t.Errorf("Zielverzeichnis nicht leer nach Fehlschlag: %v", entries)
	}
}

func readFileT(t *testing.T, path string) string {
	t.Helper()
	b, err := os.ReadFile(path)
	if err != nil {
		t.Fatalf("%s lesen: %v", path, err)
	}
	return string(b)
}

// TestArchGateMk_ModuleTargetTraegtCarrierAuswahl (slice-full-smoke-gates-echt-gruen,
// ADR-0109): das modul-scoped Arch-Gate-Fragment haengt seine Rezept-Auswahl an
// A_CHECK_CARRIER und liest deren VORHANDENSEIN per wildcard (dieselbe Form wie die
// $(DCHECK_RUN)-Auswahl des d-check-Fragments) — liegt die Ablage (make acheck-fetch)
// bzw. ist die Umgebung gesetzt, faehrt es die a-check-Binary am Host mit dem
// Modul-Pfad als Scan-Wurzel; sonst bleibt der docker-Lauf der Rueffall am opt-in Weg.
// Die Auswahl-Variable traegt den Modul-Namen (<MODUL>_A_CHECK_RUN); ihre
// Zusammensetzung ueber ZWEI Fragmente haelt TestArchGateMk_MonoRepoKompositionTraegtJeModulPfad.
// Ohne die Vorhandensein-Lese faehrt der Rueffall-Zweig des `make -j gates`-Zugs des
// full-smoke (ohne die Carrier-Umgebung) einen Pfad aus, an dem keine Binary liegt.
func TestArchGateMk_ModuleTargetTraegtCarrierAuswahl(t *testing.T) {
	scoped := emit.ArchGateMk("apps-hex", "apps/hex")
	for _, want := range []string{
		"A_CHECK_CARRIER ?= .harness/state/bin/a-check",
		"ifeq ($(wildcard $(A_CHECK_CARRIER)),)",
		`APPS_HEX_A_CHECK_RUN = docker run --rm --network none -v "$(CURDIR)/apps/hex":/src:ro $(A_CHECK_IMAGE) /src`,
		`APPS_HEX_A_CHECK_RUN = "$(A_CHECK_CARRIER)" "$(CURDIR)/apps/hex"`,
		"\t$(APPS_HEX_A_CHECK_RUN)\n",
		"endif",
	} {
		if !strings.Contains(scoped, want) {
			t.Errorf("scoped Fragment ohne Carrier-Auswahl-Teil %q:\n%s", want, scoped)
		}
	}
	for _, zeile := range strings.Split(scoped, "\n") {
		if strings.HasPrefix(zeile, "\t") && strings.Contains(zeile, "docker") {
			t.Errorf("eine Rezept-Zeile faehrt docker direkt statt ueber $(A_CHECK_RUN): %q", zeile)
		}
	}
	root := emit.ArchGateMk("go", ".")
	if strings.Contains(root, "A_CHECK_CARRIER") {
		t.Errorf("Root-Fragment traegt die Carrier-Auswahl (dort bleibt das tool-generierte a-check.mk Quelle):\n%s", root)
	}
}

// TestArchGateMk_MonoRepoKompositionTraegtJeModulPfad (ADR-0109): ZWEI HexSlice-Module
// in einem Ziel kommen ueber ZWEI ArchGate-Emissionen — deren
// Fragmente teilen den make-Namensraum des Aggregators (`include harness/mk/*.mk`,
// alphabetische Ordnung). An den Modul-Namen gebundene Auswahl-Variablen montieren
// JE Target seinen EIGENEN Pfad; an einer gemeinsamen A_CHECK_RUN klebte der
// gebackene Modul-Pfad am ZULETZT eingebundenen Fragment, und das Target des
// FRUEHER eingebundenen (hier: apps-cshex, c vor p) faehrt den fremden Pfad.
// Geprueft ist der EXPANDIERTE Ziel-Zug (`make -n gates`) ueber den EMITTIERENDEN
// Fragmenten, nicht einem nachgebauten Paar.
func TestArchGateMk_MonoRepoKompositionTraegtJeModulPfad(t *testing.T) {
	dir := t.TempDir()
	opts := emit.Options{Image: emit.DefaultArchImage, Digest: emit.DefaultArchDigest}
	for _, modul := range []struct{ name, pfad string }{
		{"apps-cshex", "apps/cshex"},
		{"apps-pyhex", "apps/pyhex"},
	} {
		if err := emit.ArchGate(context.Background(), dir, modul.pfad, modul.name, "layers: …\n",
			opts, fakePrintMK(rawArchMK, nil)); err != nil {
			t.Fatalf("ArchGate (%s): %v", modul.name, err)
		}
		frag := readFileT(t, filepath.Join(dir, filepath.FromSlash(emit.ArchGateMkPath(modul.name))))
		want := "\t$(" + strings.ToUpper(strings.ReplaceAll(modul.name, "-", "_")) + "_A_CHECK_RUN)\n"
		if !strings.Contains(frag, want) {
			t.Errorf("Fragment %s ohne Rezept-Zeile ueber der modul-eigenen Auswahl-Variable:\n%s", modul.name, frag)
		}
	}
	root := "include harness/mk/arch-apps-cshex.mk\ninclude harness/mk/arch-apps-pyhex.mk\n" +
		"gates: $(GATE_CHECKS)\n\n.PHONY: gates $(GATE_CHECKS)\n"
	if err := os.WriteFile(filepath.Join(dir, "Makefile"), []byte(root), 0o644); err != nil {
		t.Fatalf("Root-Makefile schreiben: %v", err)
	}
	stdout, stderr := &bytes.Buffer{}, &bytes.Buffer{}
	cmd := exec.Command("make", "-n", "gates")
	cmd.Dir, cmd.Env, cmd.Stdout, cmd.Stderr = dir, envOhneWaechter(t), stdout, stderr
	if err := cmd.Run(); err != nil {
		t.Fatalf("make -n gates (zwei Arch-Gate-Fragmente): %v\n%s", err, stderr.String())
	}
	for _, zeile := range strings.Split(stdout.String(), "\n") {
		if strings.Contains(zeile, "apps/pyhex") && strings.Contains(zeile, "apps/cshex") {
			t.Errorf("ein Ziel-Zug montiert BEIDE Modul-Pfade (Auswahl klebt am fremden Modul):\n%s", stdout.String())
		}
	}
	if !strings.Contains(stdout.String(), `-v "`+dir+`/apps/cshex":/src:ro`) {
		t.Errorf("Ziel-Zug der zweiten Emission (frueher eingebunden) traegt nicht ihren Pfad:\n%s", stdout.String())
	}
	if !strings.Contains(stdout.String(), `-v "`+dir+`/apps/pyhex":/src:ro`) {
		t.Errorf("Ziel-Zug des zweiten Moduls traegt nicht seinen Pfad:\n%s", stdout.String())
	}
}

// envOhneWaechter filtert A_CHECK_CARRIER aus der Umgebung heraus — der Test setzt
// jede Carrier-Form selbst, die aeussere Umgebung traegt sie nicht.
func envOhneWaechter(t *testing.T) []string {
	t.Helper()
	var env []string
	for _, kv := range os.Environ() {
		if strings.HasPrefix(kv, "A_CHECK_CARRIER=") {
			continue
		}
		env = append(env, kv)
	}
	return env
}

// trockenerZiellauf faehrt make -n ueber das VON ArchGate EMITTIERTE modul-scoped
// Fragment (nicht einem nachgebauten) im Ziel: die Auswahl-Form liest der expandierte
// Rezept-Zug. Ein Ablauf mit -n, weil der docker-Rueffall am Pruefzug nicht laufen
// soll — geprueft wird, WELCHE Form make waehlt.
func trockenerZiellauf(t *testing.T, dir string, env []string) string {
	t.Helper()
	stdout, stderr := &bytes.Buffer{}, &bytes.Buffer{}
	cmd := exec.Command("make", "-n", "-f", "harness/mk/arch-apps-hex.mk", "a-check-apps-hex")
	cmd.Dir, cmd.Env, cmd.Stdout, cmd.Stderr = dir, env, stdout, stderr
	if err := cmd.Run(); err != nil {
		t.Fatalf("make -n a-check-apps-hex: %v\n%s", err, stderr.String())
	}
	return stdout.String()
}

// TestArchGate_GoalWaehltAblageOderRueffall (ADR-0109): der Ziel-Zug ueber dem
// EMITTIERENDEN Fragment waehlt die Form am VORHANDENSEIN der Ablage — liegt
// .harness/state/bin/a-check (oder eine per Umgebung gesetzte Binary), faehrt das
// Rezept "$(A_CHECK_CARRIER)" mit dem Modul-Pfad; fehlt sie, bleibt der docker-Rueffall
// am opt-in Weg. Der Rueffall-Zweig ist der Zug, den der gates-Zug eines Ziels mit
// keinem acheck-fetch-Ablage-Feld faehrt: die Auswahl, nicht die Besorgung, traegt
// hier die Carrier-Form.
func TestArchGate_GoalWaehltAblageOderRueffall(t *testing.T) {
	dir := t.TempDir()
	if err := emit.ArchGate(context.Background(), dir, "apps/hex", "apps-hex", ".a-check.yml des Moduls",
		emit.Options{Image: emit.DefaultArchImage, Digest: emit.DefaultArchDigest}, fakePrintMK(rawArchMK, nil)); err != nil {
		t.Fatalf("ArchGate: %v", err)
	}

	env := envOhneWaechter(t)

	// Ohne Ablage: der Rueffall-Absatz faehrt docker, mit dem Pin der Emission.
	ohne := trockenerZiellauf(t, dir, env)
	if !strings.Contains(ohne, `docker run --rm --network none -v "`+dir+`/apps/hex":/src:ro `+emit.Options{Image: emit.DefaultArchImage, Digest: emit.DefaultArchDigest}.RunRef()) {
		t.Errorf("Ziel-Zug ohne Ablage waehlte nicht den docker-Rueffall mit dem emittierten Pin:\n%s", ohne)
	}
	if strings.Contains(ohne, `".harness/state/bin/a-check"`) {
		t.Errorf("Ziel-Zug ohne Ablage fuehrte eine Binary aus:\n%s", ohne)
	}

	// Mit der Ablage am Default-Pfad (make acheck-fetch im Ziel): der Carrier.
	ablage := filepath.Join(dir, ".harness", "state", "bin", "a-check")
	if err := os.MkdirAll(filepath.Dir(ablage), 0o755); err != nil {
		t.Fatalf("Ablage-Verzeichnis: %v", err)
	}
	if err := os.WriteFile(ablage, []byte("#!/bin/sh\nexit 2\n"), 0o755); err != nil {
		t.Fatalf("Ablage anlegen: %v", err)
	}
	mit := trockenerZiellauf(t, dir, env)
	if !strings.Contains(mit, `".harness/state/bin/a-check" "`+dir+`/apps/hex"`) {
		t.Errorf("Ziel-Zug mit Ablage waehlte nicht die Carrier-Form:\n%s", mit)
	}
	if strings.Contains(mit, "docker") {
		t.Errorf("Ziel-Zug mit Ablage liess den docker-Rueffall fuehren:\n%s", mit)
	}

	// Mit der Binary per Umgebung (die Override-Kante der Auswahl): dieselbe Form.
	sonstwo := filepath.Join(t.TempDir(), "a-check")
	if err := os.WriteFile(sonstwo, []byte("#!/bin/sh\nexit 2\n"), 0o755); err != nil {
		t.Fatalf("Umgebungs-Binary anlegen: %v", err)
	}
	umgebung := append(env, "A_CHECK_CARRIER="+sonstwo)
	override := trockenerZiellauf(t, dir, umgebung)
	if !strings.Contains(override, `"`+sonstwo+`" "`+dir+`/apps/hex"`) {
		t.Errorf("Ziel-Zug mit Umgebung-Binary waehlte nicht die Carrier-Form:\n%s", override)
	}
	if strings.Contains(override, "docker") {
		t.Errorf("Ziel-Zug mit Umgebung-Binary liess den docker-Rueffall fuehren:\n%s", override)
	}
}

// TestArchPrintMK_TraegtDenEigenenCarrier (slice-full-smoke-gates-echt-gruen): der
// a-check-Tor liest A_CHECK_CARRIER, NICHT den d-check-Carrier — d-check- und a-check-
// Binary sind zwei Teile, und ein gemeinsamer Name liesse am a-check-Tor die d-check-
// Binary laufen, deren Ausgabe an der A_CHECK_IMAGE-Anker-Zeile bricht.
func TestArchPrintMK_TraegtDenEigenenCarrier(t *testing.T) {
	carrierAblage := filepath.Join(t.TempDir(), "a-check")
	script := "#!/bin/sh\nprintf 'A_CHECK_IMAGE ?= vom-carrier\\n'\n"
	if err := os.WriteFile(carrierAblage, []byte(script), 0o755); err != nil {
		t.Fatalf("carrier stub: %v", err)
	}
	t.Setenv("A_CHECK_CARRIER", carrierAblage)
	t.Setenv("DCHECK_CARRIER", filepath.Join(t.TempDir(), "d-check")) // liegt nicht — wuerde als Docker-Fall fehlen, nicht am Arch-Tor laufen
	out, err := emit.ArchPrintMK(context.Background(), "ghcr.io/pt9912/a-check@sha256:1111")
	if err != nil {
		t.Fatalf("ArchPrintMK am Carrier: %v", err)
	}
	if !strings.Contains(string(out), "A_CHECK_IMAGE ?= vom-carrier") {
		t.Errorf("ArchPrintMK las nicht den a-check-Carrier: %q", out)
	}
	t.Setenv("A_CHECK_CARRIER", "")
	_, dockerErr := emit.ArchPrintMK(context.Background(), "ghcr.io/pt9912/a-check@sha256:1111")
	if dockerErr == nil || !strings.Contains(dockerErr.Error(), "docker run") {
		t.Errorf("ArchPrintMK ohne Carrier liess nicht den docker-Rueffall fallen: %v", dockerErr)
	}
}

// TestArchPrintMK_PinKoppeltMakefile (LH-QA-02): der Makefile-Pin des acheck-fetch
// (A_CHECK_IMAGE/A_CHECK_DIGEST) und der Default des Tool (DefaultArchImage/
// DefaultArchDigest) sind dieselbe Stelle in zwei Formen — ein Bump der einen Haelfte
// ohne die andere fuhr den Fetch an einen anderen Ursprung als den Tool-Bootstrap.
func TestArchPrintMK_PinKoppeltMakefile(t *testing.T) {
	mk, err := os.ReadFile(filepath.Join("..", "..", "Makefile"))
	if err != nil {
		t.Fatalf("Makefile lesen: %v", err)
	}
	s := string(mk)
	if !strings.Contains(s, "A_CHECK_IMAGE ?= "+emit.DefaultArchImage+"\n") {
		t.Errorf("Makefile pinnt A_CHECK_IMAGE nicht auf den Tool-Default %s", emit.DefaultArchImage)
	}
	if !strings.Contains(s, "A_CHECK_DIGEST ?= "+emit.DefaultArchDigest+"\n") {
		t.Errorf("Makefile pinnt A_CHECK_DIGEST nicht auf den Tool-Default %s", emit.DefaultArchDigest)
	}
}
