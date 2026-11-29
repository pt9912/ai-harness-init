package main

import (
	"archive/zip"
	"bytes"
	"context"
	"crypto/sha256"
	"encoding/hex"
	"errors"
	"io"
	"net/http"
	"net/http/httptest"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"strings"
	"testing"

	"github.com/pt9912/ai-harness-init/internal/emit"
	"github.com/pt9912/ai-harness-init/internal/fetch"
	"github.com/pt9912/ai-harness-init/internal/gen"
)

// baselineFixture liefert ein minimales Bundle (beide Baeume) samt seinem
// sha256 — so traegt der Test denselben Pin, den run() prueft, ohne Netz.
func baselineFixture(t *testing.T, extra ...struct{ name, content string }) (fetch.AssetFetch, string) {
	t.Helper()
	var buf bytes.Buffer
	zw := zip.NewWriter(&buf)
	for _, e := range append([]struct{ name, content string }{
		{"regelwerk/README.md", "index"},
		// Zwei Root-Marker: emit.TemplateTargets (Phase-3-Pre-Flight) verlangt via
		// checkRoot mindestens zwei, damit ein einzelnes Upstream-Rename den
		// Bootstrap nicht bricht (minRootMarkers). Ein Marker liesse den Pre-Flight
		// schon an checkRoot scheitern, nicht an der zu testenden Kollision.
		{"templates/AGENTS.template.md", "agents"},
		{"templates/spec/lastenheft.template.md", "lastenheft"},
	}, extra...) {
		w, err := zw.Create(e.name)
		if err != nil {
			t.Fatalf("zip Create %s: %v", e.name, err)
		}
		if _, err := w.Write([]byte(e.content)); err != nil {
			t.Fatalf("zip Write %s: %v", e.name, err)
		}
	}
	if err := zw.Close(); err != nil {
		t.Fatalf("zip Close: %v", err)
	}
	data := buf.Bytes()
	sum := sha256.Sum256(data)
	return func(context.Context, string) (io.ReadCloser, error) {
		return io.NopCloser(bytes.NewReader(data)), nil
	}, hex.EncodeToString(sum[:])
}

// archMKFixture ist die netzlose Attrappe von `a-check --print-mk` (slice-046). Sie
// traegt bewusst einen ANDEREN Pin als den, mit dem sie „erzeugt" wurde — genau die
// Lage beim realen a-check v0.15.0 (der gedruckte Pin hinkt nach). So belegt der
// Emit-Pfad im Test, dass AdaptArchMK auf die ERZEUGENDE Referenz umpinnt.
const archMKFixturePin = "sha256:0000000000000000000000000000000000000000000000000000000000000000"

func archMKFixture() emit.PrintMK {
	return func(context.Context, string) ([]byte, error) {
		return []byte("# a-check.mk — erzeugt von `a-check --print-mk`.\n" +
			"A_CHECK_IMAGE ?= ghcr.io/pt9912/a-check@" + archMKFixturePin + "\n" +
			"# die andere (slice-082).\n" +
			"DOCKER ?= docker\n" +
			"\n.PHONY: a-check a-check-graph\n" +
			"a-check: ## Architektur: Hexagon-Regeln via a-check (netzlos, read-only).\n" +
			"\t$(DOCKER) run --rm --network none -v \"$(CURDIR)\":/src:ro $(A_CHECK_IMAGE) /src\n" +
			"a-check-graph: ## Architektur-Graph (Mermaid) aus .a-check.yml auf stdout (read-only, kein Scan).\n" +
			"\t$(DOCKER) run --rm --network none -v \"$(CURDIR)\":/src:ro $(A_CHECK_IMAGE) --print-graph /src\n"), nil
	}
}

// testSources buendelt die netzlose Baseline-Fixture fuer run(). Das Sprachskelett
// braucht keine Fixture mehr — internal/gen erzeugt es lokal (slice-023); die
// Arch-Gate-Fragment-Quelle (slice-046) ist injiziert, damit der add-lang-Erfolgsfall
// ohne Docker laeuft.
func testSources(t *testing.T) sources {
	t.Helper()
	asset, sum := baselineFixture(t)
	return sources{baseline: asset, baselineSHA: sum, archMK: archMKFixture(), docMK: emit.DocPrintMK}
}

// gitRepo legt ein temporaeres, leeres Git-Repo an. Der Zielordner des
// Init-Bootstraps ist ein bestehendes Git-Repo (LH-FA-01), und der Check dafuer
// ist Bestandteil der run()-Sperren — die Init-Faelle richten darum echte
// Git-Repos ein, nicht freie Verzeichnisse.
func gitRepo(t *testing.T) string {
	t.Helper()
	dir := t.TempDir()
	cmd := exec.Command("git", "init", "-q", dir)
	if out, err := cmd.CombinedOutput(); err != nil {
		t.Fatalf("git init %s: %v\n%s", dir, err, out)
	}
	return dir
}

// dirEntries liest die Namen eines Verzeichnisses; die Unveraendertheit eines
// stehenden Repos misst sie vor und nach dem Aufruf.
func dirEntries(t *testing.T, dir string) []string {
	t.Helper()
	entries, err := os.ReadDir(dir)
	if err != nil {
		t.Fatalf("verzeichnis lesen %s: %v", dir, err)
	}
	namen := make([]string, 0, len(entries))
	for _, e := range entries {
		namen = append(namen, e.Name())
	}
	return namen
}

// TestHelp_NenntDieZweiKlassenDesReLaufs haelt die Aussage der Hilfe ueber den Re-Lauf gegen
// die Klassifikation, die Enforce faehrt: die kanonischen Teile werden neu geschrieben, jede
// andere Datei — die Pruef-Konfiguration .d-check.yml eingeschlossen — nur an einem freien
// Pfad angelegt. Die Aufteilung lautet "kanonisch gegen jede andere Datei", nicht "tool-eigen
// gegen adopter-gefuellt": die Formel "heilt Drift), adopter-gefuellte" steht nicht in der
// Hilfe. Der Pfad .githooks/commit-msg gehoert zur zweiten Klasse; emit.PathClass nennt seine.
func TestHelp_NenntDieZweiKlassenDesReLaufs(t *testing.T) {
	var out, errb bytes.Buffer
	if code := run([]string{"--help"}, t.TempDir(), testSources(t), &out, &errb); code != 0 {
		t.Fatalf("--help Exit %d, stderr %q", code, errb.String())
	}
	help := strings.Join(strings.Fields(out.String()), " ")

	for _, want := range []string{
		"Die kanonischen Teile der Infrastruktur",
		"auf den mitgelieferten Stand neu geschrieben",
		"jede andere Datei",
		".d-check.yml",
		"nur an einem freien Pfad angelegt und bleibt sonst unberuehrt",
	} {
		if !strings.Contains(help, want) {
			t.Errorf("die Hilfe nennt %q nicht:\n%s", want, out.String())
		}
	}
	if strings.Contains(help, "heilt Drift), adopter-gefuellte") {
		t.Errorf("die Hilfe traegt die ersetzte Zwei-Klassen-Aussage (tool-eigen gegen adopter-gefuellt):\n%s", out.String())
	}
	if got := emit.PathClass(".githooks/commit-msg"); got != emit.SkipIfPresent {
		t.Errorf("Klasse von .githooks/commit-msg = %v, die Hilfe fuehrt sie unter \"nur an einem freien Pfad\" (skip-if-present)", got)
	}
}

// TestRun deckt die Arg-Parser-Pfade von LH-FA-01 ab (Exit-Codes + korrekter Stream).
// Den erfolgreichen Bootstrap mit realem `docker run <d-check>` (Doc-Gate) verifiziert Tier 2
// (`make smoke`); netzlos mit Attrappe faehrt ihn TestRun_BootstrapMeldetNeueTargets. Diese
// Fälle kehren vor dem Fetch/Emit zurück.
func TestRun(t *testing.T) {
	tests := []struct {
		name     string
		args     []string
		wantCode int
		wantOut  string
		wantErr  string
	}{
		{"--help -> Exit 0 + Usage stdout", []string{"--help"}, 0, "Verwendung:", ""},
		{"-h -> Exit 0 + Usage stdout", []string{"-h"}, 0, "Verwendung:", ""},
		{"unbekanntes Flag -> Exit 2 + Usage stderr", []string{"--bogus"}, 2, "", "Fehler"},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			var out, errb bytes.Buffer
			code := run(tt.args, t.TempDir(), testSources(t), &out, &errb)

			if code != tt.wantCode {
				t.Errorf("Exit-Code = %d, want %d", code, tt.wantCode)
			}
			if tt.wantOut != "" && !strings.Contains(out.String(), tt.wantOut) {
				t.Errorf("stdout = %q, soll %q enthalten", out.String(), tt.wantOut)
			}
			if tt.wantErr != "" && !strings.Contains(errb.String(), tt.wantErr) {
				t.Errorf("stderr = %q, soll %q enthalten", errb.String(), tt.wantErr)
			}
			if tt.wantCode == 0 && errb.Len() > 0 {
				t.Errorf("Exit 0, aber stderr nicht leer: %q", errb.String())
			}
			if tt.wantCode == 2 && !strings.Contains(errb.String(), "Verwendung:") {
				t.Errorf("Exit 2, aber Usage fehlt auf stderr: %q", errb.String())
			}
			if tt.wantCode == 2 && out.Len() > 0 {
				t.Errorf("Exit 2, aber stdout nicht leer: %q", out.String())
			}
		})
	}
}

// TestRun_SprachlosKeinExit2 belegt LH-FA-01/ADR-0007: --lang ist OPTIONAL. Fehlt es,
// gibt es KEINEN Exit 2 mehr — der Bootstrap laeuft sprach-agnostisch und bricht (netzlos,
// via kollidierender .d-check.yml) erst am Phase-3-Emit-Pre-Flight ab (Exit 1). Ein Exit 2
// hier hiesse, das alte --lang-Refuse ist zurueck. Rot-Gegenbeispiel: test/mutations/41
// macht hasLang immer true -> sprachlos laeuft gen.Generate("") -> UnknownLangError -> Exit 2.
func TestRun_SprachlosKeinExit2(t *testing.T) {
	dir := gitRepo(t)
	var out, errb bytes.Buffer
	code := run([]string{dir}, dir, testSources(t), &out, &errb) // Zielordner aus dem Argument, KEIN --lang
	// Der Kern (slice-035): KEIN Exit 2 (das alte --lang-Refuse ist gefallen). Der Lauf
	// laeuft sprach-agnostisch weiter und scheitert erst netzlos an DocGate (docker,
	// im Test nicht vorhanden) -> Exit 1 — NICHT an einem --lang-Refuse. Seit slice-038
	// gibt es keinen Pre-Flight-refuse mehr, der frueher vor Docker abbrach.
	if code == 2 {
		t.Fatalf("Exit 2 ohne --lang — das --lang-Refuse ist zurueck (soll optional sein). stderr: %q", errb.String())
	}
	// Sprachlos: KEIN Skelett generiert (gen/wire entfallen).
	if _, err := os.Stat(filepath.Join(dir, ".harness", "skeleton")); !errors.Is(err, os.ErrNotExist) {
		t.Errorf(".harness/skeleton trotz sprachlosem Init angelegt: %v", err)
	}
}

// TestRun_UnknownLang: unbekannte Sprache -> Exit 2 (Fetch-first, netzlos via Fixture).
func TestRun_UnknownLang(t *testing.T) {
	ziel := gitRepo(t)
	var out, errb bytes.Buffer
	code := run([]string{"--lang", "rust", ziel}, ziel, testSources(t), &out, &errb)
	if code != 2 {
		t.Errorf("Exit-Code = %d, want 2 (unbekannte Sprache)", code)
	}
	if !strings.Contains(errb.String(), "unbekannte Sprache") {
		t.Errorf("stderr = %q, soll die unbekannte Sprache melden", errb.String())
	}
}

// TestRun_SkelGoVersionOverride belegt die Verdrahtung env -> generiertes Skelett:
// SKEL_GO_VERSION faedelt bis ins Dockerfile des generierten Skeletts. Der Lauf
// scheitert netzlos an DocGate (docker, im Test nicht vorhanden) -> Exit 1, aber das
// Skelett ist in Phase 1 (vor Docker) schon generiert und liegt in .harness/skeleton
// (wire.Place laeuft erst in Phase 3, nach DocGate, also hier nie).
func TestRun_SkelGoVersionOverride(t *testing.T) {
	t.Setenv("SKEL_GO_VERSION", "1.29.9")
	dir := gitRepo(t)
	var out, errb bytes.Buffer
	run([]string{"--lang", "go", dir}, dir, testSources(t), &out, &errb)
	df, err := os.ReadFile(filepath.Join(dir, ".harness", "skeleton", "Dockerfile"))
	if err != nil {
		t.Fatalf("generiertes Dockerfile lesen: %v", err)
	}
	if !strings.Contains(string(df), "ARG GO_VERSION=1.29.9") {
		t.Errorf("SKEL_GO_VERSION=1.29.9 nicht ins generierte Dockerfile gefaedelt:\n%s", df)
	}
}

// TestRun_SkelCppVersionOverride belegt die generalisierte Versions-Verdrahtung (slice-039):
// SKEL_CPP_VERSION faedelt bis ins Dockerfile des generierten cpp-Skeletts (ARG CXX_VERSION).
// Beweist, dass skelVersion je Sprache den richtigen Env-Namen bildet — nicht mehr Go-fest.
func TestRun_SkelCppVersionOverride(t *testing.T) {
	t.Setenv("SKEL_CPP_VERSION", "22.04")
	dir := gitRepo(t)
	var out, errb bytes.Buffer
	run([]string{"--lang", "cpp", dir}, dir, testSources(t), &out, &errb)
	df, err := os.ReadFile(filepath.Join(dir, ".harness", "skeleton", "Dockerfile"))
	if err != nil {
		t.Fatalf("generiertes cpp-Dockerfile lesen: %v", err)
	}
	if !strings.Contains(string(df), "ARG CXX_VERSION=22.04") {
		t.Errorf("SKEL_CPP_VERSION=22.04 nicht ins generierte Dockerfile gefaedelt:\n%s", df)
	}
}

// TestTemplatesDir_ZeigtAufDieGefetchteQuelle koppelt die Wurzelung, die
// emit.Templates bekommt, an das, was fetch.Baseline tatsaechlich schreibt.
//
// Bis zum Review hatte sie NULL Zusicherung (Befund slice-022b F-3). Der Lauf
// scheitert netzlos an DocGate (docker) -> Exit 1, aber ERST nach dem Baseline-Fetch
// (Phase 2). Deshalb liegt die gefetchte templates/-Wurzel bereits im Ziel, und
// templatesDir muss genau dorthin zeigen.
func TestTemplatesDir_ZeigtAufDieGefetchteQuelle(t *testing.T) {
	dir := gitRepo(t)
	var out, errb bytes.Buffer
	run([]string{"--lang", "go", dir}, dir, testSources(t), &out, &errb)
	// Die Baseline liegt jetzt im Ziel. Genau dorthin muss templatesDir zeigen —
	// und dort muss der Wurzel-Anker liegen, den emit.Templates prueft.
	src := templatesDir(dir, fetch.DefaultTag)
	if _, err := os.Stat(filepath.Join(src, "AGENTS.template.md")); err != nil {
		t.Errorf("templatesDir zeigt nicht auf die gefetchte templates/-Wurzel (%s): %v", src, err)
	}
}

// TestLangExitCode deckt die Exit-Abbildung netzlos ab: unbekannte Sprache
// (gen.UnknownLangError) -> 2, sonstiger Fehler -> 1, nil -> 0.
func TestCallExitCode(t *testing.T) {
	if got := callExitCode(nil); got != 0 {
		t.Errorf("nil -> %d, want 0", got)
	}
	if got := callExitCode(&gen.UnknownLangError{Lang: "rust"}); got != 2 {
		t.Errorf("UnknownLangError -> %d, want 2", got)
	}
	if got := callExitCode(&gen.UnknownArchError{Arch: "onion"}); got != 2 {
		t.Errorf("UnknownArchError -> %d, want 2 (slice-045b)", got)
	}
	if got := callExitCode(errors.New("emit weg")); got != 1 {
		t.Errorf("sonstiger Fehler -> %d, want 1", got)
	}
}

// initializedRepo legt ein minimal "gebootstrapptes" Ziel an: nur der Aggregator
// (Root-Makefile) muss existieren, damit add-lang das Fragment verdrahtet sieht
// (kein Baseline-Fetch noetig — add-lang ergaenzt nur ein Sprachmodul).
func initializedRepo(t *testing.T) string {
	t.Helper()
	dir := t.TempDir()
	if err := os.WriteFile(filepath.Join(dir, "Makefile"), []byte("include harness/mk/*.mk\n"), 0o644); err != nil {
		t.Fatalf("Aggregator anlegen: %v", err)
	}
	return dir
}

// TestRun_AddLangDropsModule (slice-037, LH-FA-04): `add-lang go apps/api` dropt das
// <pfad>-verortete Skelett + das modul-scoped Code-Gate-Fragment (Build-Kontext apps/api)
// + blocked/go und raeumt das Staging auf. Rot-Gegenbeispiel: test/mutations entfernt den
// add-lang-Dispatch -> der Init-Pfad laeuft, das Modul fehlt -> rot.
func TestRun_AddLangDropsModule(t *testing.T) {
	dir := initializedRepo(t)
	var out, errb bytes.Buffer
	if code := run([]string{"add-lang", "go", "apps/api"}, dir, testSources(t), &out, &errb); code != 0 {
		t.Fatalf("add-lang exit %d, stderr: %q", code, errb.String())
	}
	for _, rel := range []string{
		"apps/api/go.mod", "apps/api/Dockerfile", "apps/api/cmd/app/main.go", "apps/api/.golangci.yml",
		"harness/mk/apps-api.mk", "tools/harness/blocked/go",
	} {
		if _, err := os.Stat(filepath.Join(dir, filepath.FromSlash(rel))); err != nil {
			t.Errorf("%s nicht gedroppt: %v", rel, err)
		}
	}
	frag := readFile(t, filepath.Join(dir, filepath.FromSlash("harness/mk/apps-api.mk")))
	for _, want := range []string{"test-apps-api:", "--target test -t apps-api:test apps/api", "GATE_CHECKS += lint-apps-api build-apps-api test-apps-api"} {
		if !strings.Contains(frag, want) {
			t.Errorf("apps-api.mk enthaelt %q nicht:\n%s", want, frag)
		}
	}
	// wire.Place raeumt das transiente Staging auf.
	if _, err := os.Stat(filepath.Join(dir, ".harness", "skeleton")); !os.IsNotExist(err) {
		t.Errorf(".harness/skeleton nicht aufgeraeumt: %v", err)
	}
}

// TestRun_AddLangCpp (slice-039, LH-FA-04 Mono-Repo gemischter Sprachen): `add-lang cpp
// apps/engine` dropt das cpp-Skelett (CMake/Dockerfile/.clang-tidy), das modul-scoped
// Code-Gate-Fragment und blocked/cpp — dieselbe Mechanik wie go, nur ein anderes Profil.
// Beweist, dass eine zweite Sprache ohne Umbau der add-lang-Mechanik verdrahtet.
func TestRun_AddLangCpp(t *testing.T) {
	dir := initializedRepo(t)
	var out, errb bytes.Buffer
	if code := run([]string{"add-lang", "cpp", "apps/engine"}, dir, testSources(t), &out, &errb); code != 0 {
		t.Fatalf("add-lang cpp exit %d, stderr: %q", code, errb.String())
	}
	for _, rel := range []string{
		"apps/engine/CMakeLists.txt", "apps/engine/Dockerfile", "apps/engine/src/main.cpp",
		"apps/engine/.clang-tidy", "apps/engine/tests/test_main.cpp",
		"harness/mk/apps-engine.mk", "tools/harness/blocked/cpp",
	} {
		if _, err := os.Stat(filepath.Join(dir, filepath.FromSlash(rel))); err != nil {
			t.Errorf("%s nicht gedroppt: %v", rel, err)
		}
	}
	blocked := readFile(t, filepath.Join(dir, filepath.FromSlash("tools/harness/blocked/cpp")))
	for _, want := range []string{"g++", "cmake", "clang-tidy"} {
		if !strings.Contains(blocked, want) {
			t.Errorf("blocked/cpp enthaelt %q nicht:\n%s", want, blocked)
		}
	}
}

// assertAddLangDropt: `add-lang <lang> <pfad>` dropt die Skelett-Dateien <rels> (relativ zum
// Repo), das modul-scoped Fragment und blocked/<lang>, und blocked/<lang> nennt jedes Wort aus
// <blockedWorte>. Ein Eingriff, der den Dispatch der Sprache aus add-lang nimmt, laesst das
// Modul fehlen.
func assertAddLangDropt(t *testing.T, lang, pfad string, rels, blockedWorte []string) {
	t.Helper()
	dir := initializedRepo(t)
	var out, errb bytes.Buffer
	if code := run([]string{"add-lang", lang, pfad}, dir, testSources(t), &out, &errb); code != 0 {
		t.Fatalf("add-lang %s exit %d, stderr: %q", lang, code, errb.String())
	}
	for _, rel := range append(rels, "tools/harness/blocked/"+lang) {
		if _, err := os.Stat(filepath.Join(dir, filepath.FromSlash(rel))); err != nil {
			t.Errorf("%s nicht gedroppt: %v", rel, err)
		}
	}
	blocked := readFile(t, filepath.Join(dir, filepath.FromSlash("tools/harness/blocked/"+lang)))
	for _, want := range blockedWorte {
		if !strings.Contains(blocked, want) {
			t.Errorf("blocked/%s enthaelt %q nicht:\n%s", lang, want, blocked)
		}
	}
}

// TestRun_AddLangJava (LH-FA-04, LH-FA-06, ADR-0094): `add-lang java apps/jv` dropt das
// Gradle-Geruest samt Checkstyle-Config, das modul-scoped Fragment und blocked/java mit
// mvn und mvnw.
func TestRun_AddLangJava(t *testing.T) {
	assertAddLangDropt(t, "java", "apps/jv", []string{
		"apps/jv/settings.gradle.kts", "apps/jv/build.gradle.kts", "apps/jv/Dockerfile",
		"apps/jv/config/checkstyle/checkstyle.xml",
		"apps/jv/src/main/java/app/Main.java", "apps/jv/src/test/java/app/MainTest.java",
		"harness/mk/apps-jv.mk",
	}, []string{"gradle", "javac", "checkstyle", "mvn", "mvnw"})
}

// TestRun_AddLangJavaHexslice (LH-FA-04, LH-FA-07, ADR-0094 Festlegung 4): `add-lang java
// apps/jv --arch hexslice` dropt die Schicht-Pakete, die Schicht-Config im Modul und das
// Arch-Gate-Fragment.
func TestRun_AddLangJavaHexslice(t *testing.T) {
	dir := initializedRepo(t)
	var out, errb bytes.Buffer
	code := run([]string{"add-lang", "java", "apps/jv", "--arch", "hexslice"}, dir, testSources(t), &out, &errb)
	if code != 0 {
		t.Fatalf("add-lang java --arch hexslice exit %d, stderr: %q", code, errb.String())
	}
	for _, rel := range []string{
		"apps/jv/src/main/java/app/hexagon/domain/example/Greeting.java",
		"apps/jv/src/main/java/app/adapters/driven/notify/StdoutNotifier.java",
		"apps/jv/src/main/java/app/Main.java", "apps/jv/src/test/java/app/GreetTest.java",
		"apps/jv/.a-check.yml", "harness/mk/apps-jv.mk", "harness/mk/arch-apps-jv.mk",
	} {
		if _, err := os.Stat(filepath.Join(dir, filepath.FromSlash(rel))); err != nil {
			t.Errorf("%s nicht gedroppt: %v", rel, err)
		}
	}
}

// TestRun_AddLangJavaHexagonalIstExit2 (ADR-0094 Festlegung 4): java rendert flat und
// hexslice, hexagonal nicht — Exit 2 mit der Liste der Sprache, ohne Modul.
func TestRun_AddLangJavaHexagonalIstExit2(t *testing.T) {
	dir := initializedRepo(t)
	var out, errb bytes.Buffer
	code := run([]string{"add-lang", "java", "apps/jv", "--arch", "hexagonal"}, dir, testSources(t), &out, &errb)
	if code != 2 {
		t.Fatalf("add-lang java --arch hexagonal exit %d, want 2; stderr: %q", code, errb.String())
	}
	if !strings.Contains(errb.String(), "verfuegbar: flat, hexslice") {
		t.Errorf("Meldung nennt die Liste der Sprache nicht: %q", errb.String())
	}
	if _, err := os.Stat(filepath.Join(dir, "apps", "jv")); !os.IsNotExist(err) {
		t.Errorf("abgelehnte Kombination legte apps/jv an: %v", err)
	}
}

// TestRun_AddLangPython (LH-FA-04, LH-FA-06, ADR-0095): `add-lang python apps/py` dropt
// pyproject.toml, requirements-dev.txt, Dockerfile, Paket und Test, das modul-scoped Fragment
// und blocked/python mit den Werkzeug-Namen der ADR.
func TestRun_AddLangPython(t *testing.T) {
	assertAddLangDropt(t, "python", "apps/py", []string{
		"apps/py/pyproject.toml", "apps/py/requirements-dev.txt", "apps/py/Dockerfile",
		"apps/py/src/app/__init__.py", "apps/py/src/app/main.py", "apps/py/tests/test_main.py",
		"harness/mk/apps-py.mk",
	}, []string{"python", "pytest", "ruff", "mypy", "uv", "poetry"})
}

// TestRun_AddLangPythonHexslice (LH-FA-04, LH-FA-07, ADR-0095 Festlegung 5): `add-lang python
// apps/py --arch hexslice` dropt die Schicht-Verzeichnisse, die Schicht-Config im Modul und das
// Arch-Gate-Fragment.
func TestRun_AddLangPythonHexslice(t *testing.T) {
	dir := initializedRepo(t)
	var out, errb bytes.Buffer
	code := run([]string{"add-lang", "python", "apps/py", "--arch", "hexslice"}, dir, testSources(t), &out, &errb)
	if code != 0 {
		t.Fatalf("add-lang python --arch hexslice exit %d, stderr: %q", code, errb.String())
	}
	for _, rel := range []string{
		"apps/py/src/app/hexagon/domain/example/greeting.py",
		"apps/py/src/app/adapters/driven/notify/stdout_notifier.py",
		"apps/py/src/app/main.py", "apps/py/tests/test_greet.py",
		"apps/py/.a-check.yml", "harness/mk/apps-py.mk", "harness/mk/arch-apps-py.mk",
	} {
		if _, err := os.Stat(filepath.Join(dir, filepath.FromSlash(rel))); err != nil {
			t.Errorf("%s nicht gedroppt: %v", rel, err)
		}
	}
}

// TestRun_AddLangPythonHexagonalIstExit2 (ADR-0095 Festlegung 5): python rendert flat und
// hexslice, hexagonal nicht — Exit 2 mit der Liste der Sprache, ohne Modul.
func TestRun_AddLangPythonHexagonalIstExit2(t *testing.T) {
	dir := initializedRepo(t)
	var out, errb bytes.Buffer
	code := run([]string{"add-lang", "python", "apps/py", "--arch", "hexagonal"}, dir, testSources(t), &out, &errb)
	if code != 2 {
		t.Fatalf("add-lang python --arch hexagonal exit %d, want 2; stderr: %q", code, errb.String())
	}
	if !strings.Contains(errb.String(), "verfuegbar: flat, hexslice") {
		t.Errorf("Meldung nennt die Liste der Sprache nicht: %q", errb.String())
	}
	if _, err := os.Stat(filepath.Join(dir, "apps", "py")); !os.IsNotExist(err) {
		t.Errorf("abgelehnte Kombination legte apps/py an: %v", err)
	}
}
// TestRun_AddLangCsharp (LH-FA-04, LH-FA-06, ADR-0096): `add-lang csharp apps/cs` dropt Solution,
// beide Projekte, Directory.Build.props, .editorconfig und Dockerfile, das modul-scoped Fragment
// und blocked/csharp mit den Namen der ADR.
func TestRun_AddLangCsharp(t *testing.T) {
	assertAddLangDropt(t, "csharp", "apps/cs", []string{
		"apps/cs/app.sln", "apps/cs/Directory.Build.props", "apps/cs/.editorconfig", "apps/cs/Dockerfile",
		"apps/cs/src/App/App.csproj", "apps/cs/src/App/Program.cs",
		"apps/cs/tests/App.Tests/App.Tests.csproj", "apps/cs/tests/App.Tests/ProgramTests.cs",
		"harness/mk/apps-cs.mk",
	}, []string{"dotnet", "msbuild", "nuget", "csc"})
}

// TestRun_AddLangCsharpHexslice (LH-FA-04, LH-FA-07, ADR-0096 Festlegung 5): `add-lang csharp
// apps/cs --arch hexslice` dropt die Schicht-Verzeichnisse, die Schicht-Config im Modul und das
// Arch-Gate-Fragment.
func TestRun_AddLangCsharpHexslice(t *testing.T) {
	dir := initializedRepo(t)
	var out, errb bytes.Buffer
	code := run([]string{"add-lang", "csharp", "apps/cs", "--arch", "hexslice"}, dir, testSources(t), &out, &errb)
	if code != 0 {
		t.Fatalf("add-lang csharp --arch hexslice exit %d, stderr: %q", code, errb.String())
	}
	for _, rel := range []string{
		"apps/cs/src/App/Hexagon/Domain/Example/Greeting.cs",
		"apps/cs/src/App/Adapters/Driven/Notify/StdoutNotifier.cs",
		"apps/cs/src/App/Program.cs", "apps/cs/tests/App.Tests/GreetTests.cs",
		"apps/cs/.a-check.yml", "harness/mk/apps-cs.mk", "harness/mk/arch-apps-cs.mk",
	} {
		if _, err := os.Stat(filepath.Join(dir, filepath.FromSlash(rel))); err != nil {
			t.Errorf("%s nicht gedroppt: %v", rel, err)
		}
	}
}

// TestRun_AddLangCsharpHexagonalIstExit2 (ADR-0096 Festlegung 5): csharp rendert flat und
// hexslice, hexagonal nicht — Exit 2 mit der Liste der Sprache, ohne Modul.
func TestRun_AddLangCsharpHexagonalIstExit2(t *testing.T) {
	dir := initializedRepo(t)
	var out, errb bytes.Buffer
	code := run([]string{"add-lang", "csharp", "apps/cs", "--arch", "hexagonal"}, dir, testSources(t), &out, &errb)
	if code != 2 {
		t.Fatalf("add-lang csharp --arch hexagonal exit %d, want 2; stderr: %q", code, errb.String())
	}
	if !strings.Contains(errb.String(), "verfuegbar: flat, hexslice") {
		t.Errorf("Meldung nennt die Liste der Sprache nicht: %q", errb.String())
	}
	if _, err := os.Stat(filepath.Join(dir, "apps", "cs")); !os.IsNotExist(err) {
		t.Errorf("abgelehnte Kombination legte apps/cs an: %v", err)
	}
}

// TestRun_AddLangCsharpTagOhneMajorMinorIstExit2 (ADR-0096 Festlegung 2): ein Wert von
// SKEL_CSHARP_VERSION ohne Major.Minor beendet add-lang mit Exit 2 und legt weder das Modul noch
// das gestagte Skelett an. Die Klasse des Fehlers (Exit 2 statt 1) haelt callExitCode.
func TestRun_AddLangCsharpTagOhneMajorMinorIstExit2(t *testing.T) {
	for _, tag := range []string{"latest", "10"} {
		t.Setenv("SKEL_CSHARP_VERSION", tag)
		dir := initializedRepo(t)
		var out, errb bytes.Buffer
		if code := run([]string{"add-lang", "csharp", "apps/cs"}, dir, testSources(t), &out, &errb); code != 2 {
			t.Fatalf("add-lang csharp mit SKEL_CSHARP_VERSION=%s: exit %d, want 2; stderr: %q", tag, code, errb.String())
		}
		if !strings.Contains(errb.String(), "Major.Minor") {
			t.Errorf("Meldung nennt Major.Minor nicht: %q", errb.String())
		}
		for _, rel := range []string{"apps/cs", ".harness/skeleton/Directory.Build.props"} {
			if _, err := os.Stat(filepath.Join(dir, filepath.FromSlash(rel))); !os.IsNotExist(err) {
				t.Errorf("abgelehnter Wert %s legte %s an: %v", tag, rel, err)
			}
		}
	}
}

// TestRun_AddLangRoot: `add-lang go .` verortet am Root und liefert die UNSCOPED Fassung
// (harness/mk/go.mk, test/lint/build, docker build .) — dieselbe wie der --lang-One-Shot.
func TestRun_AddLangRoot(t *testing.T) {
	dir := initializedRepo(t)
	var out, errb bytes.Buffer
	if code := run([]string{"add-lang", "go", "."}, dir, testSources(t), &out, &errb); code != 0 {
		t.Fatalf("add-lang go . exit %d: %q", code, errb.String())
	}
	for _, rel := range []string{"go.mod", "Dockerfile", "cmd/app/main.go", "harness/mk/go.mk", "tools/harness/blocked/go"} {
		if _, err := os.Stat(filepath.Join(dir, filepath.FromSlash(rel))); err != nil {
			t.Errorf("%s nicht gedroppt (Root): %v", rel, err)
		}
	}
	if frag := readFile(t, filepath.Join(dir, filepath.FromSlash("harness/mk/go.mk"))); !strings.Contains(frag, "GATE_CHECKS += lint build test") {
		t.Errorf("Root-Fragment nicht unscoped:\n%s", frag)
	}
}

// TestRun_BootstrapKotlinRoot (LH-FA-01, LH-FA-04, ADR-0088): der One-Shot `--lang kotlin`
// und `--lang kotlin --arch hexslice` legt das Kotlin-Skelett in einem Lauf am Repo-Root ab —
// Gradle-Geruest und Kotlin-Dockerfile am Root, das UNSCOPED Fragment harness/mk/kotlin.mk mit
// dem Build-Kontext ".", blocked/kotlin; hexslice zusaetzlich die .a-check.yml mit der
// Auflösung fixed-root src/main/kotlin/app (der Gate-Lauf am Root mountet das ganze Ziel, die
// Config ist modul-relativ und das Modul ist der Root) samt Arch-Gate-Fragment, flat keines.
// Gemessen ist die abgelegte Datei-Menge und ihr Inhalt, nicht ein Gate-Lauf. Einen Gate-Lauf
// am Root faehrt allein fuer hexslice die full-smoke-Stufe "Root-Bootstrap (--lang kotlin
// --arch hexslice)"; flat am Root deckt nur dieser Test, ohne Gate-Lauf.
// Grenze: die Verdrahtung in cmd/ (emitAll -> wireLang mit Pfad ".") ist sprachunabhaengig und
// traegt keine kotlin-eigene Stelle; was hier sprachspezifisch bricht, liegt in internal/gen/
// und faellt dort zuerst (test/mutations/626, 627). Ein Bruch des Pfads "." in emitAll faerbt
// neben diesem Test auch TestRun_BootstrapMeldetNeueTargets rot (--lang go) — dieser Test
// bindet die cmd-Stelle nicht allein, darum fuehrt sie keinen Mutationsfall auf ihn.
func TestRun_BootstrapKotlinRoot(t *testing.T) {
	for _, v := range []struct {
		name string
		args []string
		hex  bool
	}{
		{"flat", []string{"--lang", "kotlin"}, false},
		{"hexslice", []string{"--lang", "kotlin", "--arch", "hexslice"}, true},
	} {
		dir := gitRepo(t)
		src := testSources(t)
		src.baseline, src.baselineSHA = baselineFixture(t, struct{ name, content string }{
			"templates/project-readme.template.md", "# <Projektname>\n"})
		src.docMK = docMKFixture(t)
		var out, errb bytes.Buffer
		if code := run(append(append([]string{}, v.args...), dir), dir, src, &out, &errb); code != 0 {
			t.Fatalf("%s: Bootstrap exit %d: %s", v.name, code, errb.String())
		}
		hexDateien := []string{".a-check.yml", "a-check.mk", "harness/mk/arch-kotlin.mk",
			"src/main/kotlin/app/hexagon/domain/example/Greeting.kt"}
		pflicht := []string{"settings.gradle.kts", "build.gradle.kts", "detekt.yml", "Dockerfile",
			"src/main/kotlin/app/Main.kt", "harness/mk/kotlin.mk", "tools/harness/blocked/kotlin"}
		if v.hex {
			pflicht = append(pflicht, hexDateien...)
		}
		for _, rel := range pflicht {
			if _, err := os.Stat(filepath.Join(dir, filepath.FromSlash(rel))); err != nil {
				t.Errorf("%s: %s liegt nicht am Root: %v", v.name, rel, err)
			}
		}
		for _, rel := range []string{"go.mod", "CMakeLists.txt", "harness/mk/go.mk", "harness/mk/cpp.mk"} {
			if _, err := os.Stat(filepath.Join(dir, filepath.FromSlash(rel))); err == nil {
				t.Errorf("%s: %s liegt am Root — der One-Shot hat eine fremde Sprache verdrahtet", v.name, rel)
			}
		}
		if !v.hex {
			for _, rel := range hexDateien {
				if _, err := os.Stat(filepath.Join(dir, filepath.FromSlash(rel))); err == nil {
					t.Errorf("flat: %s liegt am Root — ein flaches Ziel bekommt kein Arch-Gate (LH-QA-01)", rel)
				}
			}
		}
		if df := readFile(t, filepath.Join(dir, "Dockerfile")); !strings.Contains(df, "FROM gradle:${GRADLE_TAG} AS toolchain") {
			t.Errorf("%s: das Root-Dockerfile ist nicht das Kotlin-Dockerfile:\n%s", v.name, df)
		}
		frag := readFile(t, filepath.Join(dir, filepath.FromSlash("harness/mk/kotlin.mk")))
		for _, want := range []string{"\nGRADLE_TAG ?= ", "--target test -t $(IMAGE):test .\n", "--target lint -t $(IMAGE):lint .\n",
			"--target build -t $(IMAGE):build .\n", "GATE_CHECKS += lint build test\n"} {
			if !strings.Contains(frag, want) {
				t.Errorf("%s: das Root-Fragment ist nicht die unscoped Fassung mit Kontext \".\", es fehlt %q:\n%s", v.name, want, frag)
			}
		}
		if v.hex {
			cfg := readFile(t, filepath.Join(dir, ".a-check.yml"))
			for _, want := range []string{"\n    roots: [\"src/main/kotlin/app\"]\n", "\n    package_base: \"app\"\n"} {
				if !strings.Contains(cfg, want) {
					t.Errorf("hexslice: die Root-.a-check.yml traegt %q nicht:\n%s", want, cfg)
				}
			}
		}
	}
}

// TestRun_AddLangMixedRoot: am gemischten Root — ein zweites Sprach-Fragment liegt unter
// harness/mk/ — kommt das neue Fragment in der gemischten Fassung (modul-scoped Targets +
// unscoped Praezedenz-Erweiterung OHNE eigenes Rezept); das zuerst geschriebene Fragment
// behaelt die unscoped Rezepte. Rot-Gegenbeispiel: waere das zweite Fragment ebenfalls
// unscoped, meldete make die Rezept-Ueberschreibung und die letzte Definition gewaenne —
// ein Kontext faelle still heraus (der direkte Aufruf am gemischten Root misst es im
// Voll-E2E). Der Re-Lauf des zuerst geschriebenen Fragments waehlt danach ebenfalls die
// gemischte Fassung — die Praezedenz-Erweiterung des anderen bleibt, und die unscoped
// Ziele komponieren ohne Rezept-Konflikt.
func TestRun_AddLangMixedRoot(t *testing.T) {
	dir := initializedRepo(t)
	var out, errb bytes.Buffer
	if code := run([]string{"add-lang", "go", "."}, dir, testSources(t), &out, &errb); code != 0 {
		t.Fatalf("add-lang go . exit %d: %q", code, errb.String())
	}
	gomk := readFile(t, filepath.Join(dir, filepath.FromSlash("harness/mk/go.mk")))
	if !strings.Contains(gomk, "\ntest: ##") {
		t.Errorf("das alleinige Root-Fragment soll die unscoped Rezepte tragen:\n%s", gomk)
	}
	if code := run([]string{"add-lang", "cpp", "."}, dir, testSources(t), &out, &errb); code != 0 {
		t.Fatalf("add-lang cpp . exit %d: %q", code, errb.String())
	}
	gomk = readFile(t, filepath.Join(dir, filepath.FromSlash("harness/mk/go.mk")))
	cppmk := readFile(t, filepath.Join(dir, filepath.FromSlash("harness/mk/cpp.mk")))
	if !strings.Contains(gomk, "\ntest: ##") {
		t.Errorf("das zuerst geschriebene Fragment soll die unscoped Rezepte weiter tragen:\n%s", gomk)
	}
	if !strings.Contains(cppmk, "test: test-cpp") || !strings.Contains(cppmk, "GATE_CHECKS += test lint build") {
		t.Errorf("das zweite Root-Fragment soll die gemischte Fassung tragen:\n%s", cppmk)
	}
	if strings.Contains(cppmk, "\ntest: ##") {
		t.Errorf("die gemischte Fassung traegt ein eigenes unscoped Rezept (Ueberschreibung):\n%s", cppmk)
	}
	// Konvergenz: der Re-Lauf des zuerst geschriebenen Fragments liest denselben Zustand
	// (ein zweites Root-Fragment liegt) und schreibt die gemischte Fassung — die
	// Erweiterung des anderen bleibt, kein Rezept-Konflikt entsteht.
	if code := run([]string{"add-lang", "go", "."}, dir, testSources(t), &out, &errb); code != 0 {
		t.Fatalf("add-lang go . Re-Lauf exit %d: %q", code, errb.String())
	}
	gomk = readFile(t, filepath.Join(dir, filepath.FromSlash("harness/mk/go.mk")))
	if !strings.Contains(gomk, "test: test-go") || strings.Contains(gomk, "\ntest: ##") {
		t.Errorf("der Re-Lauf soll die gemischte Fassung schreiben (Erweiterung ohne Rezept):\n%s", gomk)
	}
	cppmk = readFile(t, filepath.Join(dir, filepath.FromSlash("harness/mk/cpp.mk")))
	if !strings.Contains(cppmk, "test: test-cpp") {
		t.Errorf("die Erweiterung des anderen Fragments fehlt nach dem Re-Lauf:\n%s", cppmk)
	}
}

// TestRun_AddLangMixedRootCppFirst: dieselbe Wahl in umgekehrter Reihenfolge — das zuerst
// geschriebene cpp-Fragment behaelt die unscoped Rezepte, das spaeter kommende go-Fragment
// kommt in der gemischten Fassung. Die Wahl haengt am Root-Zustand, nicht an der Sprache.
func TestRun_AddLangMixedRootCppFirst(t *testing.T) {
	dir := initializedRepo(t)
	var out, errb bytes.Buffer
	if code := run([]string{"add-lang", "cpp", "."}, dir, testSources(t), &out, &errb); code != 0 {
		t.Fatalf("add-lang cpp . exit %d: %q", code, errb.String())
	}
	if code := run([]string{"add-lang", "go", "."}, dir, testSources(t), &out, &errb); code != 0 {
		t.Fatalf("add-lang go . exit %d: %q", code, errb.String())
	}
	cppmk := readFile(t, filepath.Join(dir, filepath.FromSlash("harness/mk/cpp.mk")))
	gomk := readFile(t, filepath.Join(dir, filepath.FromSlash("harness/mk/go.mk")))
	if !strings.Contains(cppmk, "\ntest: build ##") {
		t.Errorf("das zuerst geschriebene cpp-Fragment soll die unscoped Rezepte tragen:\n%s", cppmk)
	}
	if !strings.Contains(gomk, "test: test-go") || strings.Contains(gomk, "\ntest: ##") {
		t.Errorf("das spaeter kommende go-Fragment soll die gemischte Fassung tragen:\n%s", gomk)
	}
}

// TestRun_AddLangMixedRootStatError (F-3, AGENTS.md §3.6): codeGateFragmentFor bricht ab,
// wenn das Pruefen des ANDEREN Sprach-Fragments einen Stat-Fehler liefert, der nicht
// Nicht-Existenz ist — statt die Fassung still zu waehlen. Rot-Gegenbeispiel: liegt
// harness/mk als REGULAERE DATEI statt als Verzeichnis vor, liefert os.Stat auf
// harness/mk/cpp.mk einen ENOTDIR-Fehler (kein fs.ErrNotExist); `add-lang go .` muss
// darauf mit Exit != 0 und der Meldung "harness/mk/cpp.mk pruefen" abbrechen.
func TestRun_AddLangMixedRootStatError(t *testing.T) {
	dir := initializedRepo(t)
	if err := os.MkdirAll(filepath.Join(dir, "harness"), 0o755); err != nil {
		t.Fatalf("harness/ anlegen: %v", err)
	}
	if err := os.WriteFile(filepath.Join(dir, "harness", "mk"), []byte("keine Verzeichnis-Fassung"), 0o644); err != nil {
		t.Fatalf("harness/mk als Datei anlegen: %v", err)
	}
	var out, errb bytes.Buffer
	if code := run([]string{"add-lang", "go", "."}, dir, testSources(t), &out, &errb); code == 0 {
		t.Fatalf("add-lang go . soll bei Stat-Fehler != ErrNotExist abbrechen, exit 0: stdout=%q stderr=%q", out.String(), errb.String())
	}
	if !strings.Contains(errb.String(), "harness/mk/cpp.mk pruefen") {
		t.Errorf("Fehlermeldung nennt nicht die gepruefte Datei:\n%s", errb.String())
	}
}

// TestRun_AddLangRepeatable (slice-037, Mono-Repo-Kern): zwei add-lang-Aufrufe (apps/api +
// apps/web) legen ZWEI Module an; das geteilte blocked/go wird beim zweiten Lauf NICHT
// clobbert und ist KEIN Fehler (skip-if-present). Rot-Gegenbeispiel: macht blocked
// refuse-if-present, bricht der zweite Lauf ab.
func TestRun_AddLangRepeatable(t *testing.T) {
	dir := initializedRepo(t)
	var out, errb bytes.Buffer
	if code := run([]string{"add-lang", "go", "apps/api"}, dir, testSources(t), &out, &errb); code != 0 {
		t.Fatalf("erstes add-lang exit %d: %q", code, errb.String())
	}
	out.Reset()
	errb.Reset()
	if code := run([]string{"add-lang", "go", "apps/web"}, dir, testSources(t), &out, &errb); code != 0 {
		t.Fatalf("zweites add-lang (Mono-Repo) exit %d: %q", code, errb.String())
	}
	for _, rel := range []string{"apps/api/go.mod", "apps/web/go.mod", "harness/mk/apps-api.mk", "harness/mk/apps-web.mk", "tools/harness/blocked/go"} {
		if _, err := os.Stat(filepath.Join(dir, filepath.FromSlash(rel))); err != nil {
			t.Errorf("%s fehlt nach zwei add-lang: %v", rel, err)
		}
	}
}

// TestRun_AddLangNoAggregator: ohne Root-Makefile (Repo nicht initialisiert) bricht
// add-lang mit Hinweis ab (Exit 1), statt ein unverdrahtetes Fragment zu droppen.
func TestRun_AddLangNoAggregator(t *testing.T) {
	var out, errb bytes.Buffer
	code := run([]string{"add-lang", "go", "apps/api"}, t.TempDir(), testSources(t), &out, &errb)
	if code != 1 {
		t.Fatalf("add-lang ohne Aggregator exit %d, want 1", code)
	}
	if !strings.Contains(errb.String(), "kein Aggregator") {
		t.Errorf("kein Aggregator-Hinweis: %q", errb.String())
	}
}

// TestRun_AddLangMissingArgs: add-lang braucht zwei Positionsargumente -> Exit 2.
func TestRun_AddLangMissingArgs(t *testing.T) {
	var out, errb bytes.Buffer
	if code := run([]string{"add-lang", "go"}, initializedRepo(t), testSources(t), &out, &errb); code != 2 {
		t.Fatalf("add-lang mit einem Arg exit %d, want 2", code)
	}
}

// TestRun_AddLangUnknownLang: eine Sprache ohne gen-Profil -> Exit 2 (fail-fast, wie Init).
func TestRun_AddLangUnknownLang(t *testing.T) {
	var out, errb bytes.Buffer
	if code := run([]string{"add-lang", "rust", "apps/api"}, initializedRepo(t), testSources(t), &out, &errb); code != 2 {
		t.Fatalf("add-lang unbekannte Sprache exit %d, want 2", code)
	}
}

// TestRun_AddLangArchHexslice (slice-045b, LH-FA-04 Arch-Achse CLI-Teil): `add-lang go
// <pfad> --arch hexslice` emittiert das hexSlice-Layout unter <pfad> (die Schicht-Rollen
// aus slice-045a). Das `--arch`-Flag steht NACH den Positionsargumenten. Rot-Gegenbeispiel:
// eine Mutation, die den geparsten arch-Wert nicht an GenerateArch faedelt, liefert das
// flache Skelett -> die hexagon-Dateien fehlen -> rot (test/mutations 64).
func TestRun_AddLangArchHexslice(t *testing.T) {
	dir := initializedRepo(t)
	var out, errb bytes.Buffer
	if code := run([]string{"add-lang", "go", "apps/hex", "--arch", "hexslice"}, dir, testSources(t), &out, &errb); code != 0 {
		t.Fatalf("add-lang --arch hexslice exit %d, stderr: %q", code, errb.String())
	}
	for _, rel := range []string{
		"apps/hex/internal/hexagon/domain/example/greeting.go",
		"apps/hex/internal/hexagon/application/example/greet/handler.go",
		"apps/hex/internal/adapters/driving/cli/example/cli.go",
		"apps/hex/cmd/app/main.go", "apps/hex/go.mod",
	} {
		if _, err := os.Stat(filepath.Join(dir, filepath.FromSlash(rel))); err != nil {
			t.Errorf("hexSlice-Datei %s nicht gedroppt: %v", rel, err)
		}
	}
}

// TestRun_AddLangArchHexsliceEmitsArchGate (slice-046, LH-FA-07): der schichten-tragende
// add-lang-Lauf dropt das Architektur-Gate — Schicht-Config IM MODUL, tool-generiertes
// Fragment im Ziel-Root und das modul-scoped Gate-Fragment, das a-check-<modul> an
// GATE_CHECKS haengt. Rot-Gegenbeispiel: test/mutations (ArchGateConfig meldet nie ok
// -> kein Artefakt) bzw. der Wegfall des ArchGate-Aufrufs.
func TestRun_AddLangArchHexsliceEmitsArchGate(t *testing.T) {
	dir := initializedRepo(t)
	var out, errb bytes.Buffer
	if code := run([]string{"add-lang", "go", "apps/hex", "--arch", "hexslice"}, dir, testSources(t), &out, &errb); code != 0 {
		t.Fatalf("add-lang --arch hexslice exit %d, stderr: %q", code, errb.String())
	}
	cfg := readFile(t, filepath.Join(dir, "apps", "hex", emit.ArchConfigName))
	if !strings.Contains(cfg, "internal/hexagon/domain/**") {
		t.Errorf("Schicht-Config ohne Domain-Glob:\n%s", cfg)
	}
	mk := readFile(t, filepath.Join(dir, emit.ArchMkPath))
	if strings.Contains(mk, archMKFixturePin) {
		t.Errorf("a-check.mk traegt den GEDRUCKTEN (nachhinkenden) Pin statt des erzeugenden:\n%s", mk)
	}
	if !strings.Contains(mk, emit.DefaultArchDigest) {
		t.Errorf("a-check.mk ist nicht auf den erzeugenden Digest gepinnt:\n%s", mk)
	}
	frag := readFile(t, filepath.Join(dir, filepath.FromSlash(emit.ArchGateMkPath("apps-hex"))))
	for _, want := range []string{"include " + emit.ArchMkPath, "GATE_CHECKS += a-check-apps-hex", "$(CURDIR)/apps/hex"} {
		if !strings.Contains(frag, want) {
			t.Errorf("Arch-Gate-Fragment ohne %q:\n%s", want, frag)
		}
	}
}

// TestRun_AddLangArchFlatEmitsNoArchGate (slice-046, LH-QA-01): ein FLACHES Modul
// bekommt KEIN Arch-Gate — kein `.a-check.yml`, kein `a-check.mk`, kein Gate-Fragment.
// Ein Gate ueber leerem Pruefbereich waere genau der halluzinierte Gate, den LH-QA-01
// verbietet. Rot-Gegenbeispiel: test/mutations (die Konditionalitaet faellt weg).
func TestRun_AddLangArchFlatEmitsNoArchGate(t *testing.T) {
	dir := initializedRepo(t)
	var out, errb bytes.Buffer
	if code := run([]string{"add-lang", "go", "apps/flat"}, dir, testSources(t), &out, &errb); code != 0 {
		t.Fatalf("add-lang ohne --arch exit %d, stderr: %q", code, errb.String())
	}
	for _, rel := range []string{
		"apps/flat/" + emit.ArchConfigName, emit.ArchConfigName,
		emit.ArchMkPath, emit.ArchGateMkPath("apps-flat"),
	} {
		if _, err := os.Stat(filepath.Join(dir, filepath.FromSlash(rel))); !os.IsNotExist(err) {
			t.Errorf("flat-Modul emittierte Arch-Gate-Artefakt %s (halluziniertes Gate, LH-QA-01): %v", rel, err)
		}
	}
}

// TestRun_AddLangArchDefaultFlat (slice-045b, LH-QA-02): ohne `--arch` bleibt das flache
// Skelett — cmd/app/main.go liegt, aber KEINE hexagon-Schicht. Der Default-Pfad ist
// byte-identisch zum Vor-045b-Verhalten.
func TestRun_AddLangArchDefaultFlat(t *testing.T) {
	dir := initializedRepo(t)
	var out, errb bytes.Buffer
	if code := run([]string{"add-lang", "go", "apps/flat"}, dir, testSources(t), &out, &errb); code != 0 {
		t.Fatalf("add-lang ohne --arch exit %d, stderr: %q", code, errb.String())
	}
	if _, err := os.Stat(filepath.Join(dir, filepath.FromSlash("apps/flat/cmd/app/main.go"))); err != nil {
		t.Errorf("flat-Entry-Point fehlt: %v", err)
	}
	if _, err := os.Stat(filepath.Join(dir, filepath.FromSlash("apps/flat/internal/hexagon"))); !os.IsNotExist(err) {
		t.Errorf("flat-Skelett traegt eine hexagon-Schicht (Default nicht flat!): %v", err)
	}
}

// TestRun_AddLangUnknownArch (slice-045b, Negative-AC): eine unbekannte Architektur ->
// Exit 2 (spiegelbildlich zur unbekannten Sprache). Rot-Gegenbeispiel: test/mutations 62
// (callExitCode bildet UnknownArchError nicht mehr auf 2 ab).
func TestRun_AddLangUnknownArch(t *testing.T) {
	var out, errb bytes.Buffer
	if code := run([]string{"add-lang", "go", "apps/api", "--arch", "onion"}, initializedRepo(t), testSources(t), &out, &errb); code != 2 {
		t.Fatalf("add-lang unbekannte Architektur exit %d, want 2", code)
	}
}

// TestRun_AddLangUnknownArchRejected (slice-045b/slice-053 — die Arch-Validierung):
// `add-lang <sprache> <pfad> --arch <unbekannt>` -> Exit 2, und es entsteht KEIN Artefakt.
// Ohne die Pruefung emittierte der Aufruf still ein Geruestung-only-Skelett.
//
// Die Zusage ist mit slice-053 GEWANDERT, nicht entfallen: bis dahin trug sie
// `cpp --arch hexslice` (der cpp-Renderer kannte das Layout nicht). Seit cpp hexslice
// rendert, ist eine unbekannte Architektur der verbliebene reale Ablehnungs-Fall — die
// Zusage wurde umgeschrieben statt danebengestellt. Rot-Gegenbeispiel: test/mutations 63.
func TestRun_AddLangUnknownArchRejected(t *testing.T) {
	dir := initializedRepo(t)
	var out, errb bytes.Buffer
	if code := run([]string{"add-lang", "cpp", "apps/engine", "--arch", "onion"}, dir, testSources(t), &out, &errb); code != 2 {
		t.Fatalf("add-lang cpp --arch onion exit %d, want 2: %q", code, errb.String())
	}
	if _, err := os.Stat(filepath.Join(dir, filepath.FromSlash("apps/engine/CMakeLists.txt"))); !os.IsNotExist(err) {
		t.Errorf("unbekannte Architektur legte ein Geruestung-Artefakt an (still statt Exit 2): %v", err)
	}
}

// TestRun_AddLangArchMixed (slice-045b, LH-FA-04 „--arch je Modul"): zwei add-lang-Laeufe
// mit VERSCHIEDENER Architektur koexistieren im Mono-Repo (apps/flat flach, apps/hex
// hexSlice).
func TestRun_AddLangArchMixed(t *testing.T) {
	dir := initializedRepo(t)
	var out, errb bytes.Buffer
	if code := run([]string{"add-lang", "go", "apps/flat"}, dir, testSources(t), &out, &errb); code != 0 {
		t.Fatalf("erstes add-lang (flat) exit %d: %q", code, errb.String())
	}
	if code := run([]string{"add-lang", "go", "apps/hex", "--arch", "hexslice"}, dir, testSources(t), &out, &errb); code != 0 {
		t.Fatalf("zweites add-lang (hexslice) exit %d: %q", code, errb.String())
	}
	if _, err := os.Stat(filepath.Join(dir, filepath.FromSlash("apps/flat/cmd/app/main.go"))); err != nil {
		t.Errorf("apps/flat (flach) fehlt: %v", err)
	}
	if _, err := os.Stat(filepath.Join(dir, filepath.FromSlash("apps/hex/internal/hexagon/domain/example/greeting.go"))); err != nil {
		t.Errorf("apps/hex (hexSlice) fehlt: %v", err)
	}
}

// TestRun_InitUnknownArch (slice-045b, Negative-AC am Init-One-Shot): `--lang go --arch
// <unbekannt>` -> Exit 2. Der Fehler faellt in Phase 1 (Skelett generieren) VOR jedem
// Baseline-Fetch/Emit -> netzloser Unit-Fall.
func TestRun_InitUnknownArch(t *testing.T) {
	var out, errb bytes.Buffer
	ziel := gitRepo(t)
	if code := run([]string{"--lang", "go", "--arch", "onion", ziel}, ziel, testSources(t), &out, &errb); code != 2 {
		t.Fatalf("Init --arch onion exit %d, want 2: %q", code, errb.String())
	}
}

// TestRun_AddLangIdempotent (slice-038): ein zweiter add-lang-Lauf FUER DASSELBE Modul
// ist idempotent (Exit 0) — der Skelett-Code ist skip-if-present (adopter-modifiziert
// ueberlebt), Fragment + blocked sind konvergent (kanonisch neu). Kein Refuse mehr (das
// Pre-Flight-Modell ist gefallen). Rot-Gegenbeispiel: eine Mutation, die wire.Place oder
// einen konvergenten Emitter refusen laesst, faerbt den zweiten Lauf rot (Exit != 0).
func TestRun_AddLangIdempotent(t *testing.T) {
	dir := initializedRepo(t)
	var out, errb bytes.Buffer
	if code := run([]string{"add-lang", "go", "apps/api"}, dir, testSources(t), &out, &errb); code != 0 {
		t.Fatalf("erstes add-lang exit %d: %q", code, errb.String())
	}
	// Adopter-Modifikation am Skelett-Code (skip-if-present-Boden).
	mainGo := filepath.Join(dir, filepath.FromSlash("apps/api/cmd/app/main.go"))
	if err := os.WriteFile(mainGo, []byte("// adopter-gewachsen\npackage main\n"), 0o644); err != nil {
		t.Fatalf("Modifikation: %v", err)
	}
	out.Reset()
	errb.Reset()
	// Zweiter Lauf DESSELBEN Moduls: idempotent (Exit 0), kein Refuse.
	if code := run([]string{"add-lang", "go", "apps/api"}, dir, testSources(t), &out, &errb); code != 0 {
		t.Fatalf("zweites add-lang (idempotent) exit %d: %q", code, errb.String())
	}
	// Skelett-Code skip-if-present: die Adopter-Modifikation ueberlebt UNBERUEHRT.
	if got := readFile(t, mainGo); got != "// adopter-gewachsen\npackage main\n" {
		t.Errorf("main.go clobbert beim Re-Lauf (skip-if-present verletzt): %q", got)
	}
	// Fragment + blocked konvergent: da (kanonisch neu geschrieben).
	for _, rel := range []string{"harness/mk/apps-api.mk", "tools/harness/blocked/go"} {
		if _, err := os.Stat(filepath.Join(dir, filepath.FromSlash(rel))); err != nil {
			t.Errorf("%s fehlt nach idempotentem Re-Lauf: %v", rel, err)
		}
	}
}

func readFile(t *testing.T, path string) string {
	t.Helper()
	b, err := os.ReadFile(path)
	if err != nil {
		t.Fatalf("lesen %s: %v", path, err)
	}
	return string(b)
}

// TestRun_AddLangPathEscape (Review-M-1): ein absoluter oder `..`-ausbrechender <pfad>
// schreibt NICHTS aus dem Repo heraus, sondern bricht mit Exit 2 ab (Containment). Rot-
// Gegenbeispiel: test/mutations neutralisiert den Containment-Check -> das Skelett landet
// im Elternverzeichnis, Exit != 2 -> rot.
func TestRun_AddLangPathEscape(t *testing.T) {
	parent := t.TempDir()
	repo := filepath.Join(parent, "repo")
	if err := os.MkdirAll(repo, 0o755); err != nil {
		t.Fatalf("setup: %v", err)
	}
	if err := os.WriteFile(filepath.Join(repo, "Makefile"), []byte("include harness/mk/*.mk\n"), 0o644); err != nil {
		t.Fatalf("setup: %v", err)
	}
	for _, path := range []string{"..", "../evil", "/etc/evil"} {
		var out, errb bytes.Buffer
		if code := run([]string{"add-lang", "go", path}, repo, testSources(t), &out, &errb); code != 2 {
			t.Errorf("add-lang go %q exit %d, want 2 (Containment)", path, code)
		}
	}
	// Nichts ausserhalb des Repos geschrieben (kein Ausbruch ins Elternverzeichnis).
	if _, err := os.Stat(filepath.Join(parent, "go.mod")); !os.IsNotExist(err) {
		t.Errorf("add-lang schrieb go.mod ins Elternverzeichnis (Containment-Ausbruch!): %v", err)
	}
}

// TestRun_AddLangExcessArg (Review-LOW): ein ueberzaehliges Positionsargument wird NICHT
// still verschluckt, sondern faellt als Aufruf-Fehler (Exit 2) auf.
func TestRun_AddLangExcessArg(t *testing.T) {
	var out, errb bytes.Buffer
	if code := run([]string{"add-lang", "go", "apps/api", "extra"}, initializedRepo(t), testSources(t), &out, &errb); code != 2 {
		t.Fatalf("add-lang mit ueberzaehligem Arg exit %d, want 2", code)
	}
}

// TestInitPfadNimmtDenZielordnerUndSonstNurFlags misst die Sperre in run() dort, wo sie
// netzlos und eindeutig ist: ein Vertippter Unterkommando-Name mit Extra-Argument
// ist ein Aufruf-Fehler (Exit 2), der das Token nennt, und das Zielverzeichnis
// bleibt leer.
//
// Der gemessene Eingang ist ein VERTIPPTER Unterkommando-Name. Er trifft weder
// den switch in main() noch den add-lang-Zweig, kommt als Positionsargument bei
// fs.Parse an — und ohne die Mehrfach-Sperre laege hinter dem ersten das Ziel des
// Init-Bootstraps. Die Namen der drei Faelle sind die drei Unterkommandos des
// Traegers, je um einen Buchstaben gekuerzt; sie stehen fuer jeden Namen, den ein
// Aufrufer aus einer zweiten Quelle bezieht.
//
// DIE MEHRFACH-FORM ist der gemessene Fall: der Init-Pfad nimmt den Zielordner
// und sonst nur Flags, mehr als ein Positionsargument ist der Fehler. Die
// zweiteilige Sperre darunter: die Form OHNE Extra-Argument bricht am
// Git-Repo-Check (ein vertippter Name ist dort kein bestehendes Git-Repo) —
// derselbe Test misst sie mit und haelt die Meldung dagegen; unter einer
// Mutation, die die Mehrfach-Sperre inert stellt, waere der Name sonst als
// Zielordner gelesen worden und die Meldung eine andere.
//
// Die Verzeichnis-Pruefung ist die tragende: Exit 2 allein bekaeme man auch von
// einem Bootstrap, der unterwegs scheitert.
// Gegenbeispiel: test/mutations/253-archive-welle-go-init-pfad-positionsargument.sh.
func TestInitPfadNimmtDenZielordnerUndSonstNurFlags(t *testing.T) {
	for _, arg := range []string{"archive-well", "span-repor", "add-lan"} {
		t.Run(arg, func(t *testing.T) {
			dir := t.TempDir()
			var out, errb bytes.Buffer
			code := run([]string{arg, "welle-10"}, dir, testSources(t), &out, &errb)
			if code != 2 {
				t.Fatalf("Exit %d fuer %q, want 2 (Aufruf-Fehler) — der Name ist in run() ein Positionsargument, und dahinter liegt der schreibende Init-Pfad; stderr: %q", code, arg, errb.String())
			}
			if !strings.Contains(errb.String(), "unbekanntes Argument") {
				t.Errorf("stderr nennt den Mehrfach-Fall nicht (unbekanntes Argument): %q", errb.String())
			}
			if !strings.Contains(errb.String(), arg) {
				t.Errorf("stderr nennt das Token %q nicht: %q", arg, errb.String())
			}
			eintraege, err := os.ReadDir(dir)
			if err != nil {
				t.Fatal(err)
			}
			if len(eintraege) != 0 {
				namen := make([]string, 0, len(eintraege))
				for _, e := range eintraege {
					namen = append(namen, e.Name())
				}
				t.Fatalf("Zielverzeichnis nach dem Aufruf = %v, want leer — der Aufruf ist in den schreibenden Init-Pfad durchgefallen", namen)
			}
		})
		t.Run(arg+"-ohne-extra-argument", func(t *testing.T) {
			dir := t.TempDir()
			var out, errb bytes.Buffer
			code := run([]string{arg}, dir, testSources(t), &out, &errb)
			if code != 2 {
				t.Fatalf("Exit %d fuer %q, want 2 — der vertippte Name ist kein bestehendes Git-Repo und bricht am Git-Repo-Check, laut; stderr: %q", code, arg, errb.String())
			}
			if !strings.Contains(errb.String(), "kein bestehendes Git-Repo") {
				t.Errorf("stderr faellt am Git-Repo-Check aus: %q", errb.String())
			}
			eintraege, err := os.ReadDir(dir)
			if err != nil {
				t.Fatal(err)
			}
			if len(eintraege) != 0 {
				namen := make([]string, 0, len(eintraege))
				for _, e := range eintraege {
					namen = append(namen, e.Name())
				}
				t.Fatalf("Zielverzeichnis nach dem Aufruf = %v, want leer — der Aufruf ist in den schreibenden Init-Pfad durchgefallen", namen)
			}
		})
	}
}

// TestRun_OhneZielordnerBrichtLaut misst die Leer-Argument-Sperre (LH-FA-01,
// Register-Beobachtung ohne-argument-startet-das-werkzeug-den-init-pfad):
// ohne Positionsargument endet der Init-Pfad LAUT mit der Usage (Exit 2,
// fail-closed) und beruehrt kein Verzeichnis. Rot-Gegenprobe: faellt der Zweig
// auf den stillen Init-Pfad zurueck, bootstrappt der Lauf das Ziel — die
// Meldung und die Verzeichnis-Pruefung faerben rot
// (test/mutations/377-init-argumentlos-stiller-init.sh am Prozess, Fall
// TestUnfallVektor_OhneArgumentImRepoWurzel).
func TestRun_OhneZielordnerBrichtLaut(t *testing.T) {
	dir := t.TempDir()
	var out, errb bytes.Buffer
	code := run([]string{}, dir, testSources(t), &out, &errb)
	if code != 2 {
		t.Fatalf("Exit %d ohne Zielordner, want 2 (fail-closed) — der Init-Pfad faellt still auf das Arbeitsverzeichnis zurueck; stderr: %q", code, errb.String())
	}
	if !strings.Contains(errb.String(), "kein Zielordner") {
		t.Errorf("stderr nennt den fehlenden Zielordner nicht: %q", errb.String())
	}
	if !strings.Contains(errb.String(), "Verwendung:") {
		t.Errorf("stderr fuehrt die Usage nicht: %q", errb.String())
	}
	if out.Len() > 0 {
		t.Errorf("stdout nicht leer: %q", out.String())
	}
	if n := len(dirEntries(t, dir)); n != 0 {
		t.Fatalf("Zielverzeichnis nach dem Aufruf = %d Eintraege, want 0 — der Aufruf schreibt", n)
	}
}

// TestRun_KeinGitRepoZielBrichtLaut misst die Ziel-Pruefung: ein Zielordner ohne
// .git ist kein Bootstrap-Ziel (LH-FA-01), bricht laut mit Exit 2 und wird
// nicht angefasst.
func TestRun_KeinGitRepoZielBrichtLaut(t *testing.T) {
	ziel := t.TempDir() // kein .git
	var out, errb bytes.Buffer
	code := run([]string{ziel}, ziel, testSources(t), &out, &errb)
	if code != 2 {
		t.Fatalf("Exit %d fuer Ziel ohne .git, want 2 (Aufruf-Fehler); stderr: %q", code, errb.String())
	}
	if !strings.Contains(errb.String(), "kein bestehendes Git-Repo") {
		t.Errorf("stderr nennt den fehlenden Git-Repo-Status nicht: %q", errb.String())
	}
	if out.Len() > 0 {
		t.Errorf("stdout nicht leer: %q", out.String())
	}
	if n := len(dirEntries(t, ziel)); n != 0 {
		t.Fatalf("Ziel ohne .git nach dem Aufruf = %d Eintraege, want 0 — der Lauf schreibt", n)
	}
}

// TestZielordner_AusDemArgument belegt die Ziel-Aufloesung (LH-FA-01): der
// Bootstrap richtet das Repo unter dem ARGUMENT ein, nicht unter dem injizierten
// targetDir — der Parameter ist fuer den Init-Pfad unbenutzt (der add-lang-Zweig
// nimmt ihn, TestRun_AddLang* decken ihn). Der Lauf holt die Baseline-Fixture in
// das Ziel und scheitert netzlos an DocGate (docker fehlt in der Stufe, Exit 1);
// die Baseline liegt trotzdem unter dem Zielordner aus dem Argument, und das
// injizierte Verzeichnis bleibt unangetastet. Rot-Gegenprobe: loest der Init-Pfad
// sein Ziel wieder aus targetDir, faerbt die Baseline-Pruefung rot.
func TestZielordner_AusDemArgument(t *testing.T) {
	ziel := gitRepo(t)
	injiziert := t.TempDir()
	var out, errb bytes.Buffer
	code := run([]string{ziel}, injiziert, testSources(t), &out, &errb)
	if _, err := os.Stat(filepath.Join(ziel, ".harness", "baseline", fetch.DefaultTag)); err != nil {
		t.Errorf("Baseline nicht unter dem Zielordner aus dem Argument (%s): %v", ziel, err)
	}
	if n := len(dirEntries(t, injiziert)); n != 0 {
		t.Errorf("das injizierte targetDir wurde angefasst (%d Eintraege), want 0", n)
	}
	if code == 2 {
		t.Errorf("Exit 2 — der Zielordner aus dem Argument wurde nicht als Ziel genommen; stderr: %q", errb.String())
	}
}

// TestUnfallVektor_OhneArgumentImRepoWurzel misst den Unfall-Vektor am PROZESS,
// nicht geerbt aus der Unfall-Erinnerung (Slice-Plan §5): der Aufruf, der den
// Unfall fuhr — Traeger ohne Argument, gestanden im Repo-Wurzel-Verzeichnis eines
// Git-Repos —, endet laut (Exit 2, Usage auf stderr, stdout leer) und OHNE
// Schaden: das stehende Repo bleibt unangetastet. Vor dem Feature legte derselbe
// Aufruf einen Bootstrap im stehenden Repo an (Register-Beobachtung
// BEO-ALL/ohne-argument-startet-das-werkzeug-den-init-pfad).
//
// `make test-go` faehrt den `docker run`-Aufruf unter --network none; Docker
// haelt lo dabei offen (gemessen: docker run --network none + eine
// Loopback-Verbindung im selben Container gelingt). Der Prozess hier bekommt
// darum einen LOKALEN Baseline-Fetch (Loopback-Server + die beiden
// Opt-in-Overrides AI_HARNESS_INIT_BASELINE_URL_BASE/BASELINE_SHA256), statt
// sich auf echte Netzerreichbarkeit zu verlassen: ohne ihn bricht der
// produktive Baseline-Download unter --network none sofort am Netz — VOR
// jedem Schreibzugriff (internal/fetch/baseline.go Baseline(): Fetch vor
// jedem Schreiben) —, und ein mutierter Aufruf von bootstrap() bliebe
// folgenlos: die Verzeichnis-Pruefung unten saehe unter der Mutation keinen
// Unterschied mehr, weil der Schreibpfad gar nicht erreicht wuerde. Im
// UNMUTIERTEN Pfad bleibt der lokale Server unbenutzt, weil bootstrap() dort
// nie faellt.
//
// Rot-Gegenprobe 1 (stiller Init-Pfad zurueck, test/mutations/377): der Aufruf
// bootstrappt das stehende Repo — die Verzeichnis-Pruefung faerbt rot.
// Rot-Gegenprobe 2 (geschwaechte Zusicherung: bricht, aber schreibt): der Zweig
// druckt die Usage und bootstrappt TROTZDEM — Exit-Code und Meldung stimmen, und
// die Verzeichnis-Pruefung bleibt rot. Der gelistete Zahn ist
// test/mutations/378-init-argumentlos-bricht-aber-schreibt.sh.
func TestUnfallVektor_OhneArgumentImRepoWurzel(t *testing.T) {
	bin := filepath.Join(t.TempDir(), "ai-harness-init")
	// "." — der Test laeuft IM Paketverzeichnis; der Bau baut genau dieses Command.
	build := exec.Command("go", "build", "-o", bin, ".")
	if out, err := build.CombinedOutput(); err != nil {
		t.Fatalf("go build: %v\n%s", err, out)
	}
	repo := gitRepo(t)
	if err := os.WriteFile(filepath.Join(repo, "Makefile"), []byte("include harness/mk/*.mk\n"), 0o644); err != nil {
		t.Fatalf("Bestand im stehenden Repo anlegen: %v", err)
	}

	asset, sum := baselineFixture(t)
	rc, err := asset(context.Background(), fetch.DefaultTag)
	if err != nil {
		t.Fatalf("fixture-asset lesen: %v", err)
	}
	data, err := io.ReadAll(rc)
	if err != nil {
		t.Fatalf("fixture-asset lesen: %v", err)
	}
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, _ *http.Request) {
		_, _ = w.Write(data)
	}))
	defer srv.Close()

	vorher := dirEntries(t, repo)
	var out, errb bytes.Buffer
	cmd := exec.Command(bin)
	cmd.Dir = repo
	cmd.Env = append(os.Environ(),
		"AI_HARNESS_INIT_BASELINE_URL_BASE="+srv.URL+"/",
		"BASELINE_SHA256="+sum,
	)
	cmd.Stdout = &out
	cmd.Stderr = &errb
	runErr := cmd.Run()
	exitCode := 0
	if runErr != nil {
		var ee *exec.ExitError
		if !errors.As(runErr, &ee) {
			t.Fatalf("Prozess: %v", runErr)
		}
		exitCode = ee.ExitCode()
	}
	if exitCode != 2 {
		t.Errorf("Exit %d ohne Argument, want 2 (fail-closed); stderr: %q", exitCode, errb.String())
	}
	if !strings.Contains(errb.String(), "kein Zielordner") {
		t.Errorf("stderr nennt den fehlenden Zielordner nicht: %q", errb.String())
	}
	if !strings.Contains(errb.String(), "Verwendung:") {
		t.Errorf("stderr fuehrt die Usage nicht: %q", errb.String())
	}
	if out.Len() > 0 {
		t.Errorf("stdout nicht leer: %q", out.String())
	}
	nach := dirEntries(t, repo)
	if !sameEntries(vorher, nach) {
		t.Fatalf("das stehende Repo wurde angefasst: vorher %v, nachher %v — der Unfall fuhr wieder", vorher, nach)
	}
}

// sameEntries vergleicht zwei Verzeichnis-Bestaende als Mengen der Namen.
func sameEntries(a, b []string) bool {
	if len(a) != len(b) {
		return false
	}
	zaehler := make(map[string]int, len(a))
	for _, n := range a {
		zaehler[n]++
	}
	for _, n := range b {
		zaehler[n]--
		if zaehler[n] < 0 {
			return false
		}
	}
	return true
}

// TestRun_AddLangMeldetNeueTargets haelt die Meldung des Laufs auf stdout (LH-QA-01): das erste
// add-lang legt den Werkzeug-Teil an und nennt nur die Zahlen; ein zweites Modul nennt je
// neuem Target eine Zeile, ein Gate mit der Marke NEUES GATE, dazu den Satz zum Doku-Gate; ein
// Re-Lauf desselben Moduls nennt keines; ein vom Repo abgelegtes Fragment harness/mk/probe.mk
// bringt ein Target ohne Gate-Anspruch, das der naechste Lauf mit `(kein Gate)` nennt.
func TestRun_AddLangMeldetNeueTargets(t *testing.T) {
	dir := initializedRepo(t)
	var out, errb bytes.Buffer
	if code := run([]string{"add-lang", "go", "apps/api"}, dir, testSources(t), &out, &errb); code != 0 {
		t.Fatalf("erstes add-lang exit %d: %q", code, errb.String())
	}
	if !strings.Contains(out.String(), "harness/mk/ai-harness-init.md angelegt — ") || strings.Contains(out.String(), "make lint-apps-api") {
		t.Errorf("Erstlauf: erwartet die Zahlen-Zeile ohne Einzelnennung, stdout:\n%s", out.String())
	}
	out.Reset()
	if code := run([]string{"add-lang", "go", "apps/web"}, dir, testSources(t), &out, &errb); code != 0 {
		t.Fatalf("zweites add-lang exit %d: %q", code, errb.String())
	}
	for _, n := range []string{"lint-apps-web", "build-apps-web", "test-apps-web"} {
		want := "ai-harness-init: >>> NEUES GATE: make " + n + " — neu in der Gate-Tabelle von harness/mk/ai-harness-init.md.\n"
		if !strings.Contains(out.String(), want) {
			t.Errorf("stdout nennt das neue Gate %s nicht, stdout:\n%s", n, out.String())
		}
	}
	if strings.Contains(out.String(), "make lint-apps-api") || !strings.Contains(out.String(), "das Doku-Gate meldet sie nicht") {
		t.Errorf("zweites Modul: ein altes Target genannt oder der Satz zum Doku-Gate fehlt, stdout:\n%s", out.String())
	}
	out.Reset()
	if code := run([]string{"add-lang", "go", "apps/web"}, dir, testSources(t), &out, &errb); code != 0 {
		t.Fatalf("Re-Lauf exit %d: %q", code, errb.String())
	}
	if strings.Contains(out.String(), "make ") || strings.Contains(out.String(), "angelegt") {
		t.Errorf("Re-Lauf ohne neues Target nennt eines, stdout:\n%s", out.String())
	}
	// Ein Fragment, das das Repo unter harness/mk/ ablegt, bringt ein Target ohne GATE_CHECKS:
	// der naechste Lauf nennt es mit der Zeile `neues Target … (kein Gate)`, nicht als Gate.
	probe := "probe-report: ## Probe-Bericht.\n\t@true\n"
	if err := os.WriteFile(filepath.Join(dir, "harness", "mk", "probe.mk"), []byte(probe), 0o644); err != nil {
		t.Fatal(err)
	}
	out.Reset()
	if code := run([]string{"add-lang", "go", "apps/web"}, dir, testSources(t), &out, &errb); code != 0 {
		t.Fatalf("Lauf mit probe.mk exit %d: %q", code, errb.String())
	}
	want := "ai-harness-init: neues Target: make probe-report (kein Gate) — Zeile in harness/mk/ai-harness-init.md.\n"
	if !strings.Contains(out.String(), want) || strings.Contains(out.String(), "NEUES GATE: make probe-report") {
		t.Errorf("stdout nennt das neue Nicht-Gate-Target probe-report nicht als kein Gate, stdout:\n%s", out.String())
	}
}

// docMKFixture ist die netzlose Attrappe von `d-check --print-mk`: die Roh-Ausgabe, gegen die
// internal/emit AdaptMK prueft. Sie ersetzt nur den Docker-Lauf; Adaption und Schreiben laufen
// real.
func docMKFixture(t *testing.T) emit.PrintMK {
	t.Helper()
	raw, err := os.ReadFile(filepath.Join("..", "..", "internal", "emit", "testdata", "raw-print-mk.txt"))
	if err != nil {
		t.Fatalf("Fixture lesen: %v", err)
	}
	return func(context.Context, string) ([]byte, error) { return raw, nil }
}

// TestRun_BootstrapMeldetNeueTargets haelt die Meldung im Bootstrap-Pfad: ein sprachloser
// Bootstrap legt den Werkzeug-Teil an (Zahlen-Zeile), ein zweiter mit --lang go bringt das
// Code-Gate-Fragment und nennt dessen Targets mit der Marke NEUES GATE. Rot wird der Fall,
// wenn der Bootstrap den Bericht nicht an meldeWerkzeugIndex gibt.
func TestRun_BootstrapMeldetNeueTargets(t *testing.T) {
	dir := gitRepo(t)
	src := testSources(t)
	// Der Erfolgsfall emittiert auch die Root-README; ihre Vorlage braucht der Bootstrap.
	src.baseline, src.baselineSHA = baselineFixture(t, struct{ name, content string }{
		"templates/project-readme.template.md", "# <Projektname>\n"})
	src.docMK = docMKFixture(t)
	var out, errb bytes.Buffer
	if code := run([]string{dir}, dir, src, &out, &errb); code != 0 {
		t.Fatalf("erster Bootstrap exit %d: %q", code, errb.String())
	}
	if !strings.Contains(out.String(), "harness/mk/ai-harness-init.md angelegt — ") {
		t.Errorf("Erstlauf: erwartet die Zahlen-Zeile, stdout:\n%s", out.String())
	}
	out.Reset()
	if code := run([]string{"--lang", "go", dir}, dir, src, &out, &errb); code != 0 {
		t.Fatalf("zweiter Bootstrap exit %d: %q", code, errb.String())
	}
	for _, n := range []string{"lint", "build", "test"} {
		want := "ai-harness-init: >>> NEUES GATE: make " + n + " — neu in der Gate-Tabelle von harness/mk/ai-harness-init.md.\n"
		if !strings.Contains(out.String(), want) {
			t.Errorf("stdout nennt das neue Gate %s nicht, stdout:\n%s", n, out.String())
		}
	}
	if strings.Contains(out.String(), "angelegt") || !strings.Contains(out.String(), "das Doku-Gate meldet sie nicht") {
		t.Errorf("zweiter Bootstrap: Zahlen-Zeile statt Einzelnennung oder der Satz zum Doku-Gate fehlt, stdout:\n%s", out.String())
	}
}

// TestUsage_NenntJedeSpracheUndIhrenKnopf: der Hilfetext ist der oeffentliche Vertrag der
// Sprach-Achse (LH-FA-04) — jede Sprache mit gen-Profil steht in der add-lang-Hilfe, und ihr
// Versions-Knopf SKEL_<LANG>_VERSION steht in der Umgebungs-Liste der Haupthilfe. Die Sprache
// zaehlt nur als eigenes Wort: "go" als Teilstring von "hexagonal" deckt sie nicht.
func TestUsage_NenntJedeSpracheUndIhrenKnopf(t *testing.T) {
	for _, lang := range gen.SupportedLangs() {
		wort := regexp.MustCompile(`(^|[^[:alnum:]])` + regexp.QuoteMeta(lang) + `([^[:alnum:]]|$)`)
		if !wort.MatchString(addLangUsage) {
			t.Errorf("add-lang-Hilfe nennt die Sprache %q nicht", lang)
		}
		knopf := "SKEL_" + strings.ToUpper(lang) + "_VERSION"
		if !strings.Contains(usage, knopf) {
			t.Errorf("Haupthilfe nennt den Knopf %s nicht", knopf)
		}
	}
}
