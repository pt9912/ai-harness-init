// Package emit schreibt die Gate-Baselines in ein Zielrepo — das Doc-Gate (hier)
// und, konditional bei einem schichten-tragenden Layout, das Arch-Gate (archgate.go).
// Beide folgen demselben Muster: tool-autorierte Config + tool-generiertes
// `.mk`-Fragment aus `--print-mk`.
//
// Zwei Artefakte mit bewusst verschiedener Herkunft:
//   - .d-check.yml — vom Tool AUTORIERTE Config; welche Module aktiv sind, steht
//     in internal/emit/templates/d-check.yml selbst (DCheckConfig()).
//   - d-check.mk   — zur BOOTSTRAP-Zeit erzeugt via `--print-mk` (ADR-0109:
//     mit gesetztem DCHECK_CARRIER am Host, sonst `docker run <d-check>` — der
//     docker-Lauf bleibt Rueffall des opt-in Wegs) und mechanisch
//     adaptiert (AdaptMK). So traegt das Tool kein driftendes Fragment, nur den Pin
//     + die Transform; das emittierte Fragment ist immer das aktuelle d-check-Target-Set
//     mit exakt dem Digest, der es erzeugt hat (LH-QA-02).
package emit

import (
	"bytes"
	"context"
	_ "embed" // fuer die //go:embed-Direktive (dcheckConfig)
	"errors"
	"fmt"
	"os"
	"os/exec"
	"regexp"
	"strings"
)

// DefaultImage ist die per Default gepinnte d-check-Tag-Referenz (landet im
// emittierten DCHECK_IMAGE). DefaultDigest ist der zugehoerige Pin (LH-QA-02) — er
// treibt den docker-Lauf UND das emittierte DCHECK_DIGEST. Beide sind per Env
// (DCHECK_IMAGE/DCHECK_DIGEST) fuer bewussten Opt-in-Override ueberschreibbar; die
// Semantik (Digest sticht Tag) ist dieselbe wie im emittierten Fragment.
const (
	DefaultImage  = "ghcr.io/pt9912/d-check:v0.94.0"
	DefaultDigest = "sha256:93734a1b3deb9c2c30195b84ba53e78a110e6b66de32cbdcc9b4f7968b49faf0"
)

//go:embed templates/d-check.yml
var dcheckConfig string

// adopterHeader ersetzt den d-check-eigenen Kopf-Kommentar im emittierten Fragment.
const adopterHeader = "# d-check.mk — Doku-Referenz-Gate via d-check. Emittiert von ai-harness-init,\n" +
	"# adaptiert aus `d-check --print-mk`: doc-check -> docs-check (das Befund-Gate,\n" +
	"# einziges als Gate behauptetes Target) und DCHECK_DIGEST auf den erzeugenden\n" +
	"# Image-Digest gepinnt (Reproduzierbarkeit). advisory doc-*-Targets verbatim, ohne\n" +
	"# die Kennungen aus dem Register von d-check in Kommentaren und Hilfetexten.\n" +
	"# Einbinden: `include d-check.mk`; eigene .d-check.yml danebenlegen.\n"

// DCheckConfig liefert die eingebettete .d-check.yml-Vorlage; welche Module sie
// aktiviert, steht in internal/emit/templates/d-check.yml selbst.
func DCheckConfig() string { return dcheckConfig }

// DocGateMkPath ist der Zielpfad des Doc-Gate-Fragments. Es bindet das
// tool-generierte d-check.mk ein und haengt docs-check an GATE_CHECKS an;
// der Root-Aggregator faehrt es via make gates.
const DocGateMkPath = "harness/mk/doc-gate.mk"

// docGateMk ist der Inhalt des Doc-Gate-Fragments — verbatim (der Digest/Pin lebt in
// d-check.mk, nicht hier). `include d-check.mk` loest relativ zum Ziel-Root auf (make
// laeuft dort), nicht relativ zum Fragment-Verzeichnis harness/mk/.
//
// Es traegt auch den Vorlauf-Waechter der zwei history-lesenden Targets: die Vorbedingung
// `doc-immutable: history-range-guard` (und dieselbe fuer `doc-commits`) ergaenzt die
// Targets aus d-check.mk, ohne ihr Rezept anzuruehren — die Datei schreibt das Werkzeug
// bei jedem Bootstrap kanonisch neu, ein zweites Rezept hier waere beim naechsten Lauf weg.
// Die Vorbindung ist nur zulaessig, solange d-check.mk die zwei Targets fuehrt
// (requireVorbindungsTargets). Beide Targets stehen NICHT in GATE_CHECKS: ihre Range setzt
// der Aufrufer, ohne sie ist der Pruefbereich nicht hermetisch.
const docGateMk = `# harness/mk/doc-gate.mk — Doc-Gate-Fragment, emittiert von ai-harness-init.
# Bindet das tool-generierte d-check.mk ein (Befund-Gate docs-check) und haengt
# docs-check an GATE_CHECKS an; der Root-Aggregator faehrt es via make gates.
include d-check.mk

# VORLAUF-WAECHTER fuer die zwei history-lesenden Targets: ueber einer aufloesbaren,
# aber LEEREN Commit-Range melden doc-immutable und doc-commits am emittierten
# .d-check.yml "0 Befund(e)", Exit 0 — gruen ueber leerem Pruefbereich. Beide haengen
# darum an history-range-guard, der VOR dem Modul-Lauf mit einer Meldung abbricht; das
# Rezept der beiden Targets bleibt das aus d-check.mk, und die Emission prueft, dass
# diese Datei die zwei Targets fuehrt.
#
# FAIL-CLOSED, je Ziel: die Vorbindung setzt voraus, dass das eingebundene d-check.mk das
# Ziel MIT REZEPT fuehrt. Die Probe steht EINMAL (DOC_GATE_ZIEL) und wird je Ziel mit seinem
# Namen aufgerufen; nur der belegte Ausgang waehlt die Bindung, jeder andere — kein Treffer,
# eine Ziel-Zeile ohne Rezept, kein Probe-Werkzeug (awk) oder eine leere Ausgabe — faellt in
# den Abbruch mit Exit 2. Eine Vorbindung ueber einem Ziel ohne Rezept laesst make mit Exit 0
# enden und den Waechter allein laufen; dagegen steht diese Bedingung. Gelesen wird dieselbe
# Datei, die das include oben einbindet (awk, kein Bild, kein Netz).
#
# KEIN GATE: die Range setzt der Aufrufer, ohne sie ist der Pruefbereich nicht
# hermetisch — das Ziel steht darum nicht in GATE_CHECKS.
.PHONY: history-range-guard

history-range-guard: ## Vorlauf-Waechter: RANGE muss aufloesbar UND nicht leer sein (STAGED=1 prueft den Index; den STAGED-Zweig fuehrt nur doc-immutable)
	@bash tools/harness/history-range-guard.sh "$(if $(STAGED),--staged,$(RANGE))"

# DOC_GATE_ZIEL <ziel> — die EINE Probe: "da", wenn d-check.mk das Ziel mit einer
# Rezept-Zeile fuehrt, "rezeptlos", wenn es die Ziel-Zeile ohne Rezept traegt. Kein Treffer,
# ein fehlendes Probe-Werkzeug und jede leere Ausgabe lassen den Vergleich scheitern.
# Die Zuweisung traegt override: die Kommandozeile setzt diese Variable nicht, ein Aufruf wie
#   make DOC_GATE_ZIEL=da <ziel>
# aendert die Entscheidung also nicht. Rekursiv zugewiesen (nicht :=), sonst expandiert $(1)
# schon hier.
override DOC_GATE_ZIEL = $(shell awk '/^$(1):/{f=1;next} f&&/^[[:space:]]*$$/{next} f{print (substr($$0,1,1)=="\t" ? "da" : "rezeptlos");exit}' d-check.mk 2>/dev/null)

ifeq ($(call DOC_GATE_ZIEL,doc-immutable),da)
doc-immutable: history-range-guard
else
doc-immutable:
	@echo "harness/mk/doc-gate.mk: d-check.mk fuehrt 'doc-immutable' nicht als Ziel mit Rezept (oder awk fehlt) — die Vorbindung des Vorlauf-Waechters haette dort kein Rezept." >&2
	@exit 2
endif

ifeq ($(call DOC_GATE_ZIEL,doc-commits),da)
doc-commits: history-range-guard
else
doc-commits:
	@echo "harness/mk/doc-gate.mk: d-check.mk fuehrt 'doc-commits' nicht als Ziel mit Rezept (oder awk fehlt) — die Vorbindung des Vorlauf-Waechters haette dort kein Rezept." >&2
	@exit 2
endif

# HOST-WEG des Doku-Gates (die docker-los Form): der Pflicht-Weg des Ziels faehrt das
# gelieferte d-check-Binary (DCHECK_CARRIER) am Host; die d-check.mk-Rezepte waehlen
# denselben Weg ueber ihre eigene Rezept-Auswahl (DCHECK_RUN — Carrier, wenn die Ablage
# liegt, sonst bleibt der docker-Lauf der opt-in Weg). Die Ablage fehlt im frischen Klon —
# make dcheck-fetch legt sie an (curl + sha256sum + tar, Netz an genau diesem
# Aufruf, Digest-Kette gegen den DCHECK_DIGEST-Pin aus d-check.mk). Bis dahin
# bricht docs-check-host am Diagnose-Ausgang (Exit 2, fail-closed), nicht am Bild.
DCHECK_CARRIER ?= .harness/state/bin/d-check

.PHONY: dcheck-fetch docs-check-host

dcheck-fetch: ## d-check-Binary nach .harness/state/bin/ ziehen (docker-los, Netz an diesem Aufruf) — kein Gate
	@DCHECK_IMAGE="$(DCHECK_IMAGE)" DCHECK_DIGEST="$(DCHECK_DIGEST)" bash tools/harness/dcheck-fetch.sh

docs-check-host: ## Doku-Referenzen pruefen docker-los (fetched d-check, make dcheck-fetch) — IN gates (docker-los); der Image-Weg bleibt opt-in (d-check.mk)
	@[ -x "$(DCHECK_CARRIER)" ] || { echo "docs-check-host: $(DCHECK_CARRIER) fehlt — make dcheck-fetch legt die fetched Ablage an (braucht Netz an genau diesem Aufruf)." >&2; exit 2; }
	"$(DCHECK_CARRIER)"

GATE_CHECKS += docs-check-host
`

// DocGateMk liefert den Inhalt des Doc-Gate-Fragments (fuer Tests/Inspektion) — der
// netzlose Waechter auf die docs-check-Verdrahtung, weil DocGate selbst den print-mk-
// Zugang braucht (Carrier, sonst docker). Ohne ihn traege nur full-smoke die Zusage
// „docs-check-host haengt in gates".
func DocGateMk() string { return docGateMk }

// vorbindungsTargets sind die zwei history-lesenden Targets, an die das Doc-Gate-Fragment den
// Vorlauf-Waechter als Vorbedingung haengt (s. docGateMk). Die Bindung setzt voraus, dass das
// erzeugte d-check.mk sie fuehrt: eine Vorbindungs-Zeile ohne Rezept macht aus einem fehlenden
// Target einen STILLEN Erfolg — `make doc-immutable` meldet dann Exit 0 und faehrt allein den
// Waechter, wo es ohne die Zeile mit "Keine Regel" abbraeche (LH-QA-01, MR-017: fail-closed ist
// der Default fuer emittierte Pruefbereiche).
//
// Als Funktion (nicht als Paket-Variable), gochecknoglobals-konform.
func vorbindungsTargets() []string { return []string{"doc-immutable", "doc-commits"} }

// dockerLauf ist die Rezept-Vorbereitung, mit der die --print-mk-Ausgabe jedes Modul-Lauf
// ansetzt. Die Adaption ersetzt sie durch $(DCHECK_RUN), damit die Rezepte am Carrier faehren
// (Host-Weg) und der docker-Lauf als Rueffall in der Auswahl-Variable liegt; der Grip bricht
// ab, wenn die Ausgabe in dieser Form kein docker-Pruefzept mehr traegt.
const dockerLauf = `docker run --rm --network none -v "$(CURDIR):/repo:ro" $(DCHECK_REF)`

// carrierBlock ist der Host-Carrier-Weg im emittierten Fragment (ADR-0109): die Rezepte
// fahren $(DCHECK_RUN), und die Auswahl entscheidet am Vorhandensein der Ablage — liegt sie
// (make dcheck-fetch hat sie abgelegt), faehrt der Lauf das Binary am Host; fehlt sie
// (frischer Klon), bleibt der docker-Lauf der Rueffall am opt-in Weg. Beide Formen lesen
// denselben Pin (DCHECK_REF). Das Block-Fragment steht nach dem Docker-Ersatz in der Adaption,
// sein docker-Absatz ist darum die einzige docker-Form, die im emittierten Fragment bleibt.
const carrierBlock = "# Host-Carrier-Weg: die Rezepte fahren $(DCHECK_RUN) — das gefetchte d-check\n" +
	"# am Host (make dcheck-fetch legt die Ablage ab), wenn sie liegt; sonst bleibt\n" +
	"# der docker-Lauf der Rueffall am opt-in Weg. Beide Formen lesen denselben Pin\n" +
	"# (DCHECK_REF).\n" +
	"DCHECK_CARRIER ?= .harness/state/bin/d-check\n" +
	"\n" +
	"ifeq ($(wildcard $(DCHECK_CARRIER)),)\n" +
	"DCHECK_RUN = " + dockerLauf + "\n" +
	"else\n" +
	"DCHECK_RUN = \"$(DCHECK_CARRIER)\"\n" +
	"endif\n"

// requireVorbindungsTargets prueft die Target-Zeile im erzeugten d-check.mk, nicht ein
// Vorkommen des Namens: `.PHONY: doc-immutable` allein traegt kein Rezept und liesse dieselbe
// stille Luecke offen.
func requireVorbindungsTargets(mk string) error {
	for _, ziel := range vorbindungsTargets() {
		if !strings.Contains(mk, "\n"+ziel+":") {
			return fmt.Errorf("--print-mk-Ausgabe fuehrt das Target %q nicht — die Vorbindung des Doc-Gate-Fragments haette dort kein Rezept", ziel)
		}
	}
	return nil
}

// Options steuert den Doc-Gate-Emit.
type Options struct {
	Image  string // Tag-Referenz -> emittiertes DCHECK_IMAGE
	Digest string // sha256-Pin -> emittiertes DCHECK_DIGEST + docker-Rueffall in der Rezept-Auswahl
}

// RunRef ist die Referenz fuer den docker-Lauf: per Digest, wenn gesetzt (sticht
// den Tag), sonst die Tag-Referenz. Rein (kein Docker) und exportiert, damit die
// gepinnte repo@digest-Achse (LH-QA-02) einen Tier-1-Test hat.
func (o Options) RunRef() string {
	if o.Digest == "" {
		return o.Image
	}
	repo := o.Image
	if i := strings.LastIndex(repo, ":"); i > strings.LastIndex(repo, "/") {
		repo = repo[:i] // nur den Tag entfernen (Registry-Port bleibt) -> repo@digest
	}
	return repo + "@" + o.Digest
}

// DocGate emittiert .d-check.yml + d-check.mk + doc-gate.mk nach targetDir. GEMISCHTE
// Idempotenz-Klasse (ADR-0007): `.d-check.yml` ist SKIP-IF-PRESENT (Adopter-
// Boden — er kann Module aktivieren), `d-check.mk` + `doc-gate.mk` sind KONVERGENT (tool-
// generiert, heilen Drift/Digest-Bump). Reihenfolge: erst die fallierbaren Schritte
// (pm: `d-check --print-mk`, Adaption), dann die Schreibvorgaenge — kein halb geschriebener
// Stand. pm ist im Lauf DockerPrintMK; injiziert, damit der Bootstrap-Erfolgsfall netzlos
// testbar ist.
func DocGate(ctx context.Context, targetDir string, opts Options, pm PrintMK) error {
	raw, err := pm(ctx, opts.RunRef())
	if err != nil {
		return err
	}
	mk, err := AdaptMK(raw, opts.Digest)
	if err != nil {
		return err
	}
	// .d-check.yml: skip-if-present (Adopter darf Module aktivieren, nie clobbern).
	if err := writeSkipIfPresent(targetDir, ".d-check.yml", []byte(dcheckConfig), 0o644); err != nil {
		return err
	}
	// d-check.mk + doc-gate.mk: konvergent (tool-generiert, kanonisch neu).
	if err := writeFileMode(targetDir, "d-check.mk", mk, 0o644); err != nil {
		return err
	}
	return writeFileMode(targetDir, DocGateMkPath, []byte(docGateMk), 0o644)
}

// AdaptMK wandelt rohe `d-check --print-mk`-Ausgabe in das Adopter-Fragment: der
// d-check-Kopf wird durch den ai-harness-init-Header ersetzt, das Befund-Gate
// doc-check -> docs-check umbenannt (advisory doc-*-Targets bleiben), DCHECK_DIGEST
// auf digest gepinnt, der doc-help-Grep auf docs?- erweitert (die MR-010-Handgriffe,
// hier mechanisch) und jedes docker-Pruefzept auf den Host-Carrier-Weg umgehängt
// (die Auswahl-Variable $(DCHECK_RUN) in carrierBlock, ADR-0109). Bricht ab, wenn
// sich das --print-mk-Format so aendert, dass ein
// Handgriff nicht greift, und wenn eines der zwei Targets fehlt, an die das Doc-Gate-
// Fragment den Vorlauf-Waechter haengt (requireVorbindungsTargets) — dann ist Tier-2
// (echter Lauf) die Instanz, die es faengt.
func AdaptMK(raw []byte, digest string) ([]byte, error) {
	const anchor = "DCHECK_IMAGE ?="
	s := string(raw)
	i := strings.Index(s, anchor)
	if i < 0 {
		return nil, fmt.Errorf("unerwartete --print-mk-ausgabe: %q nicht gefunden", anchor)
	}
	body := s[i:]
	// Rename NUR das Befund-Gate-Target doc-check, zeilen-verankert — ein kuenftiges
	// doc-check-* Target wuerde von einem substring-ReplaceAll still mit-umbenannt.
	body = strings.Replace(body, ".PHONY: doc-check\n", ".PHONY: docs-check\n", 1)
	body = strings.Replace(body, "\ndoc-check:", "\ndocs-check:", 1)
	// DCHECK_DIGEST pinnen (die leere --print-mk-Zeile fuellen).
	body = strings.Replace(body, "DCHECK_DIGEST ?=\n", "DCHECK_DIGEST ?= "+digest+"\n", 1)
	// doc-help-Grep auf docs?- weiten, damit das umbenannte docs-check gelistet wird.
	body = strings.Replace(body, "'^doc-[a-z-]+:", "'^docs?-[a-z-]+:", 1)
	// Host-Carrier-Weg (ADR-0109): jedes docker-Pruefzept faehrt ueber die Auswahl-Variable
	// — der Carrier-Weg faehrt die Module am Host, der docker-Lauf bleibt der Rueffall in
	// carrierBlock. Ein docker-Aufruf, den der Ersatz uebrig laesst, hat sich das
	// --print-mk-Format geaendert — hart abbrechen statt ein Fragment zu emittieren, dessen
	// Rezepte am Daemon haetten.
	if strings.Count(body, dockerLauf) == 0 {
		return nil, errors.New("docker-lauf-ersatz schlug fehl: die --print-mk-ausgabe traegt kein docker-Pruefzept in der erwarteten Form (--print-mk-format geaendert?)")
	}
	body = strings.ReplaceAll(body, dockerLauf, "$(DCHECK_RUN)")
	// Die Block-Einsetzung braucht ein .PHONY-Target als Anker — die Adaption haengt den
	// Carrier-Block VOR das erste Target-Set. Ohne Anker ist das --print-mk-Format geaendert.
	if !strings.Contains(body, "\n.PHONY:") {
		return nil, errors.New("einsatz des carrier-blocks schlug fehl: die --print-mk-ausgabe traegt kein .PHONY-Target (--print-mk-format geaendert?)")
	}
	body = strings.Replace(body, "\n.PHONY:", "\n"+carrierBlock+"\n.PHONY:", 1)
	// Jeder MR-010-Handgriff MUSS gegriffen haben — sonst hat sich das --print-mk-Format
	// geaendert; hart abbrechen statt ein halb-adaptiertes Fragment zu emittieren.
	switch {
	case !strings.Contains(body, "\ndocs-check:"):
		return nil, errors.New("rename doc-check -> docs-check schlug fehl (--print-mk-format geaendert?)")
	case !strings.Contains(body, "'^docs?-[a-z-]+:"):
		return nil, errors.New("weitung des doc-help-grep schlug fehl (--print-mk-format geaendert?)")
	case digest != "" && !strings.Contains(body, "DCHECK_DIGEST ?= "+digest):
		return nil, errors.New("pinnen von DCHECK_DIGEST fehlgeschlagen (--print-mk-format geaendert?)")
	}
	// Die zwei Vorbindungs-Zeilen des Doc-Gate-Fragments setzen diese Targets voraus — ohne
	// die Pruefung waere ein fehlendes Rezept ein stiller Erfolg statt eines lauten Abbruchs.
	if err := requireVorbindungsTargets(body); err != nil {
		return nil, err
	}
	return []byte(adopterHeader + streicheFremdeKennungen(body)), nil
}

// printMK ruft `--print-mk` auf und liefert die rohe Ausgabe. ADR-0109: ist die
// Carrier-Umgebung gesetzt und ausfuehrbar, faehrt der Lauf das Binary am Host (der
// Carrier-Weg, wie ihn `make dcheck-fetch` in diesem Repo und im Ziel anlegt); der
// docker-Lauf (`docker run <ref> --print-mk`) bleibt unveraenderter Rueffall fuer den
// opt-in Weg mit Daemon. --network none haertet den docker-Lauf (--print-mk braucht
// kein Netz; der Image-Pull, falls noetig, laeuft ueber den Daemon, nicht das
// Container-Netz). d-check und a-check teilen dieselbe --print-mk-Konvention, aber
// NICHT dieselbe Binary — der Carrier-Name ruft der Lauf darum je Tor separat
// umgebungsgesetzt: der d-check-Tor ueber DocPrintMK (DCHECK_CARRIER), der a-check-Tor
// ueber ArchPrintMK (A_CHECK_CARRIER). Ein gemeinsamer Name wuerde am a-check-Tor die
// d-check-Binary mit der a-check-Referenz laufen lassen und an der fehlenden
// A_CHECK_IMAGE-Anker-Zeile mit "unerwartete --print-mk-ausgabe" abbrechen.
func printMK(ctx context.Context, ref, carrierEnvName string) ([]byte, error) {
	carrier := os.Getenv(carrierEnvName)
	if carrier != "" {
		out, err := exec.CommandContext(ctx, carrier, "--print-mk").Output()
		if err != nil {
			return nil, fmt.Errorf("%s --print-mk: %w", carrier, execErr(err))
		}
		return out, nil
	}
	out, err := exec.CommandContext(ctx, "docker", "run", "--rm", "--network", "none", ref, "--print-mk").Output()
	if err != nil {
		return nil, fmt.Errorf("docker run %s --print-mk: %w", ref, execErr(err))
	}
	return out, nil
}

// DocPrintMK ist die reale PrintMK-Bindung des Doc-Gate-Tors: der d-check-Carrier
// (DCHECK_CARRIER) am Host, sonst der docker-Rueffall am opt-in Weg.
func DocPrintMK(ctx context.Context, ref string) ([]byte, error) { return printMK(ctx, ref, "DCHECK_CARRIER") }

// ArchPrintMK ist die reale PrintMK-Bindung des Arch-Gate-Tors: der a-check-Carrier
// (A_CHECK_CARRIER) am Host, sonst der docker-Rueffall am opt-in Weg. Zwei Tore, zwei
// Umgebungen — s. printMK.
func ArchPrintMK(ctx context.Context, ref string) ([]byte, error) { return printMK(ctx, ref, "A_CHECK_CARRIER") }

// execErr haengt den stderr eines fehlgeschlagenen Kommandos an die Fehlermeldung.
func execErr(err error) error {
	var ee *exec.ExitError
	if errors.As(err, &ee) && len(ee.Stderr) > 0 {
		return fmt.Errorf("%w (%s)", err, bytes.TrimSpace(ee.Stderr))
	}
	return err
}

// fremdeKennung ist eine Kennung aus dem Register eines Nachbar-Werkzeugs, wie sie seine
// --print-mk-Ausgabe in Kommentaren und `##`-Hilfetexten fuehrt: eine Anforderung von
// d-check (DC-FA-CLI-009) oder a-check (AC-QA-03), eine ADR des Werkzeugs (ADR-0030, im
// Fragment von a-check) oder eine Slice-/Wave-Nummer in der Ziffern-Form
// (slice-082, wave-082). Im Ziel loest keine
// davon auf. Andere Grossbuchstaben-Ziffer-Formen (UTF-8, ISO-8601, SHA-256) gehoeren zu
// keiner dieser Familien und bleiben stehen; eine Kennung einer weiteren Familie im
// realen Fragment meldet full-smoke (fremde_kennungen_im_fragment), statt dass sie still
// faellt.
const fremdeKennung = `(?:(?:DC|AC)(?:-[A-Z]+)+-[0-9]+|ADR-[0-9]{4}|slice-[0-9]+|wave-[0-9]+)`

// streicheFremdeKennungen entfernt fremde Kennungen aus dem Kommentar-Teil jeder Zeile —
// ab dem ersten `#`, der Rezept- und Zuweisungs-Teil davor bleibt unberuehrt. Erkannt wird
// eine Kennung nur als ganzes Element einer Klammer: `(K)` faellt samt Klammer und dem
// Leerzeichen davor, `, K)` als letztes Element einer Aufzaehlung faellt bis zur Klammer.
// GRENZE: eine Kennung ausserhalb dieser zwei Formen (frei im Satz, erstes von mehreren
// Elementen einer Klammer) bleibt stehen; sie zeigt der Waechter am realen Fragment im
// Ziel (harness/tools/full-smoke.sh, fremde_kennungen_im_fragment).
func streicheFremdeKennungen(body string) string {
	allein := regexp.MustCompile(` ?\(` + fremdeKennung + `\)`)
	zuletzt := regexp.MustCompile(`, ` + fremdeKennung + `\)`)
	zeilen := strings.Split(body, "\n")
	for i, z := range zeilen {
		j := strings.Index(z, "#")
		if j < 0 {
			continue
		}
		kommentar := allein.ReplaceAllString(z[j:], "")
		zeilen[i] = z[:j] + zuletzt.ReplaceAllString(kommentar, ")")
	}
	return strings.Join(zeilen, "\n")
}
