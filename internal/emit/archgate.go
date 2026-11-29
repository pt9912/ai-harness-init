package emit

import (
	"context"
	"errors"
	"fmt"
	"strings"
)

// Arch-Gate-Emission (slice-046, LH-FA-07, ADR-0009). Dasselbe Muster wie das
// Doc-Gate: die Schicht-Config ist tool-autoriert (sie muss zum generierten Skelett
// passen), das `.mk`-Fragment entsteht zur Bootstrap-Zeit aus `a-check --print-mk`
// und wird mechanisch adaptiert. KONDITIONAL: der Aufrufer emittiert nur, wenn das
// Modul ein schichten-tragendes Layout traegt (gen.ArchGateConfig) — ueber einem
// flachen Skelett gaebe es keinen Pruefbereich (LH-QA-01).

// DefaultArchImage ist die per Default gepinnte a-check-Tag-Referenz, DefaultArchDigest
// der zugehoerige Pin (LH-QA-02). Beide sind per Env (A_CHECK_IMAGE/A_CHECK_DIGEST)
// bewusst ueberschreibbar; die Semantik (Digest sticht Tag) ist dieselbe wie beim
// Doc-Gate. Der Digest ist der des OCI-Image-Index (linux/amd64 + linux/arm64), gelesen
// mit `docker buildx imagetools inspect` auf den Tag (v0.23.2 — die emittierte Config
// traegt `direction:` auf den Port-Schichten, eine Form, die erst ab v0.20.0 dekodiert
// wird; TestArchImagePin_CouplesToDirectionPorts haelt den Tag auf mindestens v0.20.0).
const (
	DefaultArchImage  = "ghcr.io/pt9912/a-check:v0.23.2"
	DefaultArchDigest = "sha256:2368f7b3a84f1dc5d075edccfe2201e19947d12fcbc8eaf4df84ef162d94f422"
)

// ArchConfigName ist der Dateiname der Schicht-Config IM MODUL (bei <pfad>="." also
// im Ziel-Root). ArchMkPath ist der Zielpfad des tool-generierten Fragments — es liegt
// wie d-check.mk im Ziel-Root, weil die Fragmente von dort per `include` aufgeloest werden.
const (
	ArchConfigName = ".a-check.yml"
	ArchMkPath     = "a-check.mk"
)

// archAdopterHeader ersetzt den a-check-eigenen Kopf-Kommentar im emittierten Fragment.
// „Referenz" statt „Digest": gepinnt wird Options.RunRef() — der Digest, wenn einer
// gesetzt ist, sonst die Tag-Referenz. Der Default setzt einen Digest; wer ihn per
// A_CHECK_DIGEST="" leert, bekommt den Tag und soll das im Kopf auch lesen (Review F-6).
const archAdopterHeader = "# a-check.mk — Architektur-Gate via a-check. Emittiert von ai-harness-init,\n" +
	"# adaptiert aus `a-check --print-mk`: A_CHECK_IMAGE auf die Referenz gepinnt, die das\n" +
	"# Fragment ERZEUGT hat (Digest, sonst Tag) — der vom Tool gedruckte Pin kann nachhinken.\n" +
	"# Eingebunden vom Arch-Gate-Fragment unter harness/mk/; die .a-check.yml liegt im Modul.\n"

// archIncludeSentinel macht `include a-check.mk` include-once. Er ist bewusst eine
// TOOL-EIGENE Variable und NICHT A_CHECK_IMAGE (Review F-1 / Verifier R-1): make
// importiert die Umgebung, und A_CHECK_IMAGE ist der dokumentierte Adopter-Override
// (`a-check.mk` bietet sie per `?=` an). Auf ihr zu keyen hiesse: wer den Override
// benutzt, verliert den `include` — und im ROOT-Fall zeigt `GATE_CHECKS += a-check`
// dann auf ein undefiniertes Target („No rule to make target"). Der Override und das
// Gate wuerden sich gegenseitig ausschliessen, in den beiden Zweigen sogar
// gegensaetzlich. Ein eigener Sentinel entkoppelt beides.
// archLaufScan und archLaufGraph sind die Rezept-Vorbereitungen, mit denen die
// `a-check --print-mk`-Ausgabe ihrer zwei Targets ansetzt (Fassung v0.23.2). Die
// Adaption ersetzt sie durch $(A_CHECK_RUN) / $(A_CHECK_RUN_GRAPH); der Grip bricht ab,
// wenn die Ausgabe in dieser Form keine Rezepte mehr traegt.
const (
	archLaufScan = `$(DOCKER) run --rm --network none -v "$(CURDIR)":/src:ro $(A_CHECK_IMAGE) /src`
	archLaufGraph = `$(DOCKER) run --rm --network none -v "$(CURDIR)":/src:ro $(A_CHECK_IMAGE) --print-graph /src`
)

// archCarrierBlock haengt dem Root-Tor dieselbe Ablage-Auswahl an, die das
// modul-scoped Fragment und die d-check-Emission tragen: die Rezepte fahren am
// Carrier, wenn die Ablage liegt (make acheck-fetch); sonst bleibt der docker-Lauf
// der Rueffall am opt-in Weg. Beide Formen lesen denselben Pin (A_CHECK_IMAGE).
const archCarrierBlock = "# Host-Carrier-Weg: die Rezepte fahren $(A_CHECK_RUN) und $(A_CHECK_RUN_GRAPH) —\n" +
	"# die gefetchte a-check-Binary (make acheck-fetch legt die Ablage ab) faehrt am\n" +
	"# Host, wenn sie liegt; sonst bleibt der docker-Lauf der Rueffall am opt-in Weg.\n" +
	"# Beide Formen lesen denselben Pin (A_CHECK_IMAGE).\n" +
	"A_CHECK_CARRIER ?= .harness/state/bin/a-check\n" +
	"\n" +
	"ifeq ($(wildcard $(A_CHECK_CARRIER)),)\n" +
	"A_CHECK_RUN = " + archLaufScan + "\n" +
	"A_CHECK_RUN_GRAPH = " + archLaufGraph + "\n" +
	"else\n" +
	"A_CHECK_RUN = \"$(A_CHECK_CARRIER)\" \"$(CURDIR)\"\n" +
	"A_CHECK_RUN_GRAPH = \"$(A_CHECK_CARRIER)\" --print-graph \"$(CURDIR)\"\n" +
	"endif\n"

const archIncludeSentinel = "ARCH_GATE_MK_INCLUDED"

// ArchGateMkPath ist der Zielpfad des Arch-Gate-Fragments eines Moduls — modul-scoped
// wie das Code-Gate-Fragment (slice-037), damit zwei hexSlice-Module in einem Mono-Repo
// koexistieren, statt sich eine Root-Config zu teilen.
func ArchGateMkPath(modul string) string { return "harness/mk/arch-" + modul + ".mk" }

// modulRunVar gibt der Arch-Gate-Auswahl-Variable den Modul-Namen
// (<MODUL>_A_CHECK_RUN, Grossschreibung, `_` statt `-`). Die Fragmente mehrerer
// HexSlice-Module in einem Ziel teilen den make-Namensraum des Aggregators
// (`include harness/mk/*.mk`) — nur der Modul-Namen im Variablen-Namen haelt
// jede modul-scoped Auswahl an ihrem eigenen Pfad.
func modulRunVar(modul string) string {
	return strings.ToUpper(strings.ReplaceAll(modul, "-", "_")) + "_A_CHECK_RUN"
}

// ArchGateMk liefert den Inhalt des Arch-Gate-Fragments fuer Modul modul am Pfad path.
// Am Root (path ".") haengt es das Tool-eigene Target `a-check` an GATE_CHECKS
// (byte-nah an der kanonischen Nutzung); im Unterverzeichnis definiert es das
// modul-scoped `a-check-<modul>`, das NUR das Modul-Verzeichnis mountet — sonst liefe
// a-check mit der Modul-Config ueber dem ganzen Repo (die Globs traefen nichts bzw. das
// Falsche). Der Sentinel-Waechter macht `include a-check.mk` include-once: ohne ihn
// wuerde ein zweites hexSlice-Modul dieselben Targets ein zweites Mal definieren
// (`overriding recipe`); belegt in full-smoke mit ZWEI hexSlice-Modulen.
func ArchGateMk(modul, path string) string {
	head := "# " + ArchGateMkPath(modul) + " — Arch-Gate-Fragment (Modul " + modul + "), emittiert von\n" +
		"# ai-harness-init. Bindet das tool-generierte a-check.mk ein und haengt das\n" +
		"# Architektur-Gate an GATE_CHECKS; der Root-Aggregator faehrt es via make gates.\n" +
		"# Der Sentinel haelt den include ein-malig, ohne auf A_CHECK_IMAGE zu keyen — die\n" +
		"# Variable ist der Adopter-Override und darf das Gate nicht abschalten.\n" +
		"ifndef " + archIncludeSentinel + "\n" +
		archIncludeSentinel + " := 1\n" +
		"include " + ArchMkPath + "\n" +
		"endif\n"
	if path == "." {
		return head + "GATE_CHECKS += a-check\n"
	}
	target := "a-check-" + modul
	runVar := modulRunVar(modul)
	return head +
		"\n# Host-Carrier des Arch-Gates. Die Auswahl-Variable " + runVar + " traegt\n" +
		"# den Modul-Namen: die Fragmente mehrerer HexSlice-Module eines Ziels\n" +
		"# teilen den make-Namensraum des Aggregators (`include harness/mk/*.mk`),\n" +
		"# und nur der Modul-Namen im Variablen-Namen haelt jede modul-scoped\n" +
		"# Auswahl an ihrem eigenen Pfad. Die Auswahl liest per wildcard, ob die\n" +
		"# a-check-Binary liegt — dieselbe Form wie die $(DCHECK_RUN)-Auswahl des\n" +
		"# d-check-Fragments. Liegt sie (Umgebung oder Ablage am Default-Pfad\n" +
		"# .harness/state/bin/a-check), faehrt sie am Host; fehlt sie, bleibt der docker-\n" +
		"# Lauf der Rueffall am opt-in Weg. Beide Formen lesen denselben Pin\n" +
		"# (A_CHECK_IMAGE).\n" +
		"# DAS ZIEL TRAEGT KEINE BESORGUNG FUER DIESE BINARY — der d-check-Seite liegt\n" +
		"# ihre Besorgung emittiert bei, der a-check-Seite nicht; die Binary kommt von\n" +
		"# aussen (make acheck-fetch im Ziel oder Umgebung) oder der Lauf faellt auf\n" +
		"# das Bild zurueck.\n" +
		"# Das TOOL-generierte a-check.mk (Modul-Root, Target a-check) wird in der\n" +
		"# Adaption auf dieselbe Ablage-Auswahl umgehaengt (AdaptArchMK) — dieselbe Form\n" +
		"# wie hier; der Carrier-Weg traegt beide Tore, der docker-Lauf bleibt der\n" +
		"# Rueffall am opt-in Weg.\n" +
		"A_CHECK_CARRIER ?= .harness/state/bin/a-check\n" +
		"\nifeq ($(wildcard $(A_CHECK_CARRIER)),)\n" +
		runVar + " = docker run --rm --network none -v \"$(CURDIR)/" + path + "\":/src:ro $(A_CHECK_IMAGE) /src\n" +
		"else\n" +
		runVar + " = \"$(A_CHECK_CARRIER)\" \"$(CURDIR)/" + path + "\"\n" +
		"endif\n" +
		"\n.PHONY: " + target + "\n" +
		target + ": ## Architektur-Gate Modul " + modul + " (a-check, netzlos, read-only)\n" +
		"\t$(" + runVar + ")\n" +
		"GATE_CHECKS += " + target + "\n"
}

// PrintMK ist die Quelle des tool-generierten Gate-Fragments: `docker run <ref> --print-mk`
// oder der Carrier am Host, je Tor. Als Typ injizierbar, damit der Emit-Pfad OHNE
// Docker unit-testbar bleibt (der add-lang-Pfad hat, anders als der Bootstrap,
// netzlose Erfolgs-Faelle) — dieselbe Linie wie die injizierte Baseline-Quelle in cmd.
type PrintMK func(ctx context.Context, ref string) ([]byte, error)

// ArchGate emittiert das Architektur-Gate eines Moduls nach targetDir: die Schicht-Config
// <path>/.a-check.yml (SKIP-IF-PRESENT — der Adopter passt seine Schichten an, sobald er
// example/greet durch eigene Areas ersetzt), das tool-generierte a-check.mk und das
// Arch-Gate-Fragment (beide KONVERGENT — tool-generiert, heilen Drift/Digest-Bump;
// Idempotenz-Klassen nach ADR-0007/slice-038). Reihenfolge wie bei DocGate: erst die
// fallierbaren Schritte (docker --print-mk, Adaption), dann die Schreibvorgaenge.
func ArchGate(ctx context.Context, targetDir, path, modul, config string, opts Options, printFragment PrintMK) error {
	raw, err := printFragment(ctx, opts.RunRef())
	if err != nil {
		return err
	}
	mk, err := AdaptArchMK(raw, opts.RunRef())
	if err != nil {
		return err
	}
	cfgRel := ArchConfigName
	if path != "." {
		cfgRel = path + "/" + ArchConfigName
	}
	if err := writeSkipIfPresent(targetDir, cfgRel, []byte(config), 0o644); err != nil {
		return err
	}
	if err := writeFileMode(targetDir, ArchMkPath, mk, 0o644); err != nil {
		return err
	}
	return writeFileMode(targetDir, ArchGateMkPath(modul), []byte(ArchGateMk(modul, path)), 0o644)
}

// AdaptArchMK wandelt rohe `a-check --print-mk`-Ausgabe in das Adopter-Fragment: der
// a-check-eigene Kopf wird ersetzt und A_CHECK_IMAGE auf ref gepinnt — die Referenz, mit
// der das Fragment ERZEUGT wurde. Das ist kein Ritual: a-check druckt einen im Binary
// gebackenen Pin, der dem laufenden Image nachhinken kann (gemessen bei v0.15.0). Wer ihn
// uebernaehme, emittierte eine stille Unwahrheit (LH-QA-02). Bricht ab, wenn der Anker
// fehlt oder der Pin nicht greift — statt ein halb adaptiertes Fragment zu emittieren.
func AdaptArchMK(raw []byte, ref string) ([]byte, error) {
	const anchor = "A_CHECK_IMAGE ?="
	s := string(raw)
	i := strings.Index(s, anchor)
	if i < 0 {
		return nil, fmt.Errorf("unerwartete --print-mk-ausgabe: %q nicht gefunden", anchor)
	}
	body := s[i:]
	nl := strings.Index(body, "\n")
	if nl < 0 {
		return nil, fmt.Errorf("unerwartete --print-mk-ausgabe: %q ohne Zeilenende", anchor)
	}
	body = anchor + " " + ref + body[nl:]
	if !strings.Contains(body, anchor+" "+ref+"\n") {
		return nil, fmt.Errorf("pinnen von A_CHECK_IMAGE auf %s fehlgeschlagen (--print-mk-format geaendert?)", ref)
	}
	// Host-Carrier-Weg am ROOT-Tor (wie die d-check-Adaption): die zwei Rezepte
	// fahren die Auswahl-Variablen, archCarrierBlock haengt die Ablage-Auswahl an
	// (Carrier, wenn sie liegt; docker-Rueckfall am opt-in Weg, ADR-0109). Ein
	// Rezept, das der Ersatz uebrig laesst, ist eine geaenderte --print-mk-Form —
	// hart abbrechen statt ein Fragment zu emittieren, dessen Rezepte am Daemon
	// haetten.
	if strings.Count(body, archLaufScan) == 0 && strings.Count(body, archLaufGraph) == 0 {
		return nil, fmt.Errorf("carrier-lauf-ersatz schlug fehl: die --print-mk-ausgabe traegt kein a-check-Rezept in der erwarteten Form (--print-mk-format geaendert?)")
	}
	body = strings.Replace(body, archLaufScan, "$(A_CHECK_RUN)", 1)
	body = strings.Replace(body, archLaufGraph, "$(A_CHECK_RUN_GRAPH)", 1)
	// Die Block-Einsetzung haengt an einem .PHONY-Tag als Anker, wie die d-check-Adaption.
	if !strings.Contains(body, "\n.PHONY:") {
		return nil, errors.New("einsatz des arch-carrier-blocks schlug fehl: die --print-mk-ausgabe traegt kein .PHONY-Tag (--print-mk-format geaendert?)")
	}
	body = strings.Replace(body, "\n.PHONY:", "\n"+archCarrierBlock+"\n.PHONY:", 1)
	if !strings.Contains(body, archCarrierBlock) {
		return nil, errors.New("einsatz des arch-carrier-blocks schlug fehl (--print-mk-format geaendert?)")
	}
	return []byte(archAdopterHeader + streicheFremdeKennungen(body)), nil
}
