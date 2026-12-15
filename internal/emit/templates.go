package emit

import (
	"bytes"
	_ "embed" // fuer //go:embed templates/observations/README.md (observationsReadme)
	"errors"
	"fmt"
	"io"
	"io/fs"
	"os"
	"path"
	"path/filepath"
	"regexp"
	"sort"
	"strings"
)

// isRecurring markiert die elf wiederkehrenden Templates (LH-FA-02, ab 0.8.0):
// sie werden NICHT (mehr) emittiert. Sie liegen aus dem Fetch bereits vendored unter
// .harness/baseline/<tag>/templates/ und werden von dort je Artefakt kopiert (wie im
// Dogfood, ADR-0005) — eine co-located .md-Kopie waere Redundanz und widerspraeche
// der emittierten AGENTS.md, die genau dieses referenzierte Modell beschreibt (der
// Selbstwiderspruch, den slice-024s Voll-Smoke aufdeckte). Sie ist per .d-check.yml
// (scan.ignore **/*.template.md) zwar gate-neutral, aber eben ueberfluessig.
//
// WIEDERKEHREND heisst hier: die Vorlage nennt ihren Ziel-ORT mit einem
// Platzhalter darin, es gibt also mehr als ein Ziel je Repo. Wer einen Eintrag
// dazunimmt, sagt genau das zu. Der Ort steht im Template-Hinweis, und der Satz,
// der ihn einfuehrt, hat drei Formen:
//
//	KOPIERE-SATZ ("Kopiere … nach <pfad>.md" oder "Kopiere nach <pfad>"),
//	  darunter die Runbook-Vorlagen mit repo-eigenem Zielpfad und wave-results.template.md ("… docs/plan/planning/done/
//	  welle-<Kennung>-results.md": eine je Welle, neben die Welle-Plan-Datei, die
//	  ihrerseits aus wave.template.md kommt und schon hier steht),
//	  MR-NNN-title.template.md ("… harness/conventions/MR-<NNN>-<titel>.md …
//	  Ein Eintrag je Datei": eine je Adaption, dieselbe Form wie der ADR-Eintrag
//	  NNNN-title.template.md) und gate.template.md ("Kopiere nach
//	  harness/sensors/<target>.md": eine je Gate mit mehr als einem Satz
//	  Vertrag).
//	VERBLEIB-SATZ ("… liegen bleibt (<verzeichnis>/)") — so nennen ihn die zwei
//	  Archiv-Stubs. Sie werden nicht an einen Ort kopiert, sondern bleiben an der
//	  Stelle des archivierten Volltexts liegen: unter
//	  docs/plan/planning/done/<wave-id>/, je archiviertem Slice bzw. je
//	  archiviertem Welle-Plan einer (Baseline-Regelwerk modul-06-roadmap.md
//	  §Wellen-Closure-Prozedur, Schritt 4). Der Set-Index des vendored Satzes
//	  (templates/README.md §Ein- vs. wiederkehrende Templates) fuehrt beide
//	  ebenfalls unter den Wiederkehrenden — anders als bei isBrownfieldOnly folgt
//	  die Weiche ihm hier.
//	LEGE-SATZ ("Lege … an unter <verzeichnis>/") — so nennt ihn
//	  observation.template.md ("Lege sie an unter docs/plan/planning/
//	  observations/BEO-<KUERZEL>/<slug>/"): die Vorlage einer EINZELNEN
//	  Beobachtung, seit die Verzeichnis-Form ihre stehende Register-Datei abloest
//	  (ADR-0034). Anders als beim Verbleib-Satz ist ihr Ziel-Ort ein Verzeichnis
//	  MIT zwei Platzhaltern, nicht das feste Archiv-Verzeichnis eines Vorgangs.
//
// Dass die Aufzaehlung im Rumpf und diese Definition dasselbe meinen, misst
// test/courseset-fixture.bats ("emit.isRecurring fuehrt genau die Vorlagen mit
// Platzhalter im Ziel-Pfad") gegen den REALEN vendored Satz, nicht gegen die
// Fixture: er liest je Vorlage den Ziel-Ort ihres Template-Hinweises in ALLEN
// DREI Formen und haelt die abgeleitete Menge gegen den Rumpf dieser Funktion. Ohne
// ihn faengt kein Sensor den Fall, dass upstream einen Ziel-Ort umschreibt und
// die Liste hier stehen bleibt — Datei-Bestand und in-scope-Zahl bleiben dabei
// unberuehrt (test/mutations/219 faehrt diese Drift am Kopiere-Satz, 224 am
// Verbleib-Satz).
//
// GRENZE: die namentliche Aufzaehlung in LH-FA-02 ("ADR · slice · welle ·
// carveout · review-report") fuehrt fuenf der zehn nicht. Sie ist damit unvollstaendig
// — das Lastenheft ist Rang 1 der Source Precedence und wird nicht vom Emit
// fortgeschrieben; kein Gate sieht die Luecke, weil docs-check Kennungen und Links
// prueft, nicht die Vollstaendigkeit einer Aufzaehlung.
//
// GRENZE harness/sensors/: der Bootstrap legt den Ordner an (enforceFiles, .gitkeep,
// skip-if-present), und kein Waechter haelt seine Existenz. Das Modul `structure` des
// Doku-Gates kennt keinen Ordner-Selektor; eine Regel ueber `harness/sensors/*.md` meldet
// einen fehlenden Ordner, einen leeren und einen mit nur .gitkeep gleich und waere am
// frischen Ziel rot. Getragen wird die Zusage vom Emitter-Test und der E2E-Stufe, die
// den Lauf messen — ein im Ziel geloeschter Ordner bleibt unbemerkt.
//
// KOPPLUNG, die beim Aendern zaehlt: test/mutations/215, 216 und 218 verankern
// ihr sed-Muster auf der LETZTEN case-Zeile samt Doppelpunkt. Ein hinten
// angehaengter Eintrag nimmt ihnen den Anker; die Mutation greift dann ins Leere
// und der Fall meldet "keine Zaehne mehr" — laut, aber erst im Lauf von
// make mutate, der nicht in make gates steht. Neue Eintraege gehen davor.
func isRecurring(base string) bool {
	switch base {
	case "NNNN-title.template.md", "slice.template.md", "wave.template.md",
		"carveout.template.md", "review-report.template.md",
		"archive-stub-slice.template.md", "archive-stub-wave.template.md",
		"observation.template.md", "gate.template.md":
		return true
	case "incident-runbook.template.md", "release-checklist.template.md":
		return true
	case "wave-results.template.md", "MR-NNN-title.template.md":
		return true
	}
	return false
}

// isDerivativeIndex markiert die beiden derivativen Index-Vorlagen (ADR-Index,
// Carveout-Index). Sie werden NICHT als gestempelte Singletons emittiert
// (Fuelle-wenn-Inhalt-da, LH-FA-02 0.8.0): ein frisches Repo hat null ADRs/Carveouts,
// ihr als .md emittierter Platzhalter-Link ([<NNNN>](<NNNN>-titel.md) bzw.
// [CO-<NNN>](CO-<NNN>-titel.md)) braeche docs-check out-of-the-box — genau zwei der
// drei Befunde, die slice-024s Voll-Smoke aufdeckte. Der Planning-Index
// (docs/plan/planning/README.template.md) ist bewusst NICHT dabei: er dokumentiert die
// Lifecycle-Konvention (nuetzlich auch leer) und traegt keinen broken Link.
func isDerivativeIndex(rel string) bool {
	switch rel {
	case "docs/plan/adr/README.template.md", "docs/plan/carveouts/README.template.md":
		return true
	}
	return false
}

// isBrownfieldOnly markiert die Vorlage, deren Anlass ein Bootstrap-MODUS ist:
// docs/plan/planning/reconciliation.template.md traegt das Register des Rueckbaus
// und sagt in ihrem Template-Hinweis selbst "Ein reines Greenfield-Repo braucht die
// Datei nicht". Sie wird NICHT emittiert.
//
// Der Bootstrap kennt den Modus des Zielrepos nicht — das Werkzeug hat dafuer kein
// Flag (cmd/ai-harness-init/main.go fuehrt --lang, --name, --arch), und LH-FA-01
// setzt in beiden Happy-Path-Kriterien ein LEERES Git-Repo voraus. Entschieden ist
// entlang der Prozedur, die die Baseline fuer diese Datei selbst vorschreibt:
//
//	Erzeugt wird sie im Rueckbau, nicht im Skelett-Kopierschritt. Baseline-Regelwerk
//	  modul-02-harness-bootstrap.md legt docs/plan/planning/reconciliation.md in
//	  BF-Schritt 8 an ("Diskrepanz-Schock"), also nach der Code-Inventur und nach dem
//	  Vendoren der Skelette (BF-Schritt 3 / GF-Schritt 2); die GF-Schritttabelle nennt
//	  die Datei ueberhaupt nicht. Ein Emit legte sie VOR dem Schritt an, der sie
//	  fuellt — §Das Reconciliation-Register sagt dazu "beim Bootstrap-Ende ist es im
//	  Gegenteil voll".
//	Emittiert widerspraeche der emittierte Stand sich selbst: die mitemittierte
//	  docs/plan/planning/README.md spricht dem frischen Repo die Datei ab
//	  ("Greenfield-Repos haben die Datei nicht"). Das ist derselbe Selbstwiderspruch
//	  IM emittierten Stand, an dem slice-024s Voll-Smoke die wiederkehrenden Vorlagen
//	  entschied.
//	Nicht emittiert bleibt nichts unausgesprochen: dieselbe README nennt die Datei
//	  samt ihrer Bedingung im Ziel-Repo, und der Brownfield-Adopter legt sie dort an,
//	  wo die Prozedur sie ohnehin verlangt.
//
// GRENZE gegen den Set-Index des vendored Satzes: sein §"Ein- vs. wiederkehrende
// Templates" (.harness/baseline/<tag>/templates/README.md) fuehrt reconciliation
// unter den SINGLETONS, seit v5.12.0 und dort gezielt gesetzt. Diese Weiche
// widerspricht ihm nicht auf derselben Achse — die zwei Lebenszyklen dort
// beantworten, WIE sich eine Vorlage vervielfaeltigt (ein Ziel je Repo, Vorlage
// danach verworfen; gegenueber: Vorlage bleibt co-located), nicht, OB ein gegebenes
// Repo dieses Ziel hat. Eine geschlossene Taxonomie ist die Liste ebenfalls nicht:
// derivative Indexe, Planning-Index, wave-results und MR-NNN-title stehen in
// keinem der beiden Eimer. Im Adaptions-Block steht zu dieser Weiche kein
// Eintrag; wo keiner steht, gilt die Baseline unveraendert (MR-000
// Baseline-Aussage). Ob einer dazukommt, entscheidet der Architect (AGENTS 3.8)
// — nicht diese Datei und nicht der Lauf, der sie anfasst.
//
// Warum eine eigene Weiche und nicht eine der beiden daneben: isRecurring sagt
// "mehr als ein Ziel je Repo" zu, hier gibt es genau eines; isDerivativeIndex sagt
// "aus vorhandenen Originalen abgeleitet" zu, dieses Register ist aus nichts
// abgeleitet. Beide Namen waeren fuer diesen Eintrag falsch.
//
// GRENZE: LH-FA-02 fuehrt diese Disposition nicht — es nennt Singletons,
// Wiederkehrende, derivative Indexe, .gitkeeps und die nie kopierte Set-Index-README.
// Das Lastenheft ist Rang 1 und wird nicht vom Emit fortgeschrieben.
func isBrownfieldOnly(rel string) bool {
	return rel == "docs/plan/planning/reconciliation.template.md"
}

// (Bis slice-026 haing checkRoot an dem HART VERDRAHTETEN Namen
// "AGENTS.template.md" — ein Upstream-Rename haette den Bootstrap mit
// irrefuehrender Meldung gebrochen, Review-Befund slice-022b N-4. Die Pruefung
// ist jetzt STRUKTURELL und kommt ohne Dateinamen aus.)

// checkRoot prueft POSITIV, dass src am templates/-Verzeichnis gewurzelt ist.
//
// Der Leer-Guard in Templates reicht dafuer nicht (Review-Befund slice-022b F-2):
// eine VORFAHREN-Wurzelung (etwa `.harness/baseline/<tag>/` statt dessen
// `templates/`) ist nicht leer — sie liefert sogar MEHR Treffer — und umgeht
// zugleich beide Ausschluesse aus inScope, weil die am FS-Root verankert sind
// (`project-readme.template.md` hiesse dann `templates/project-readme.template.md`).
// Das Ergebnis waere ein Emit mit zu vielen Dateien und ohne Fehler. Lieber laut
// abbrechen, als eine plausible Falsch-Wurzelung durchzulassen.
//
// Geprueft wird die IDENTITAET des Satzes, nicht seine FORM — nach zwei
// gescheiterten Struktur-Versuchen (Review-Befunde slice-026 F-3 und N-1):
//   1. "ein in-scope-Template an der Wurzel" liess jede templatehaltige
//      Unterebene durch.
//   2. "an der Wurzel UND tiefer" ebenfalls: beide Eigenschaften sind fuer eine
//      Vorfahren- wie fuer eine Nachfahren-Wurzelung konstruierbar.
// Der Grund ist grundsaetzlich: "welches Verzeichnis IST die templates-Wurzel"
// ist keine Frage nach der Gestalt, sondern danach, WELCHER Satz hier liegt.
// Formmerkmale koennen sie nicht beantworten.
//
// Darum: bekannte Mitglieder an ihren bekannten RELATIVEN Pfaden. Mindestens
// zwei muessen zutreffen, damit ein einzelnes Upstream-Rename den Bootstrap
// nicht bricht (das war der Einwand gegen den urspruenglichen Ein-Datei-Anker,
// Befund slice-022b N-4). Aendert der Kurs seinen Satz strukturell, faellt das
// vorher in test/courseset-fixture.bats auf.
//
// KOPPLUNG, die beim Aendern zaehlt: der Wurzel-Nachweis nutzt dieselbe
// inScope-Regel wie der Emit. Ein bestandener checkRoot garantiert damit
// mindestens einen Plan-Eintrag — der frueher hier stehende `len(plan) == 0`-Guard
// war dadurch UNERREICHBAR und ist entfallen (Review-Befund slice-022b N-1: der
// Test, der ihn zu pruefen behauptete, sicherte im Rumpf das Gegenteil zu).
// rootMarkers sind Mitglieder des Kurs-Template-Satzes an ihren Pfaden RELATIV
// zur templates/-Wurzel. Sie sind bewusst ueber mehrere Ebenen verteilt: eine
// Vorfahren-Wurzelung findet sie unter templates/…, eine Nachfahren-Wurzelung
// gar nicht.
func rootMarkers() []string {
	return []string{
		"AGENTS.template.md",
		"spec/lastenheft.template.md",
		"docs/plan/planning/slice.template.md",
	}
}

// minRootMarkers ist die Schwelle: zwei von drei. Ein einzelnes Upstream-Rename
// bricht den Bootstrap damit nicht.
//
// Folge fuer die Mutations-Abdeckung (Review-Befund slice-026 N-8): eine Mutation
// an EINEM Marker kann per Konstruktion nichts brechen — genau das sagt die
// Schwelle zu, und TestCheckRoot_EinRenameGenuegtNicht haelt es fest. Das Set
// (test/mutations/07) mutiert deshalb die SCHWELLE, nicht die Liste; ein Fall,
// der zwei Marker gleichzeitig verbiegt, waere ein konstruierter Beleg fuer eine
// Eigenschaft, die der Test schon direkt prueft.
const minRootMarkers = 2

func checkRoot(src fs.FS) error {
	var found, missing []string
	for _, m := range rootMarkers() {
		switch _, err := fs.Stat(src, m); {
		case err == nil:
			found = append(found, m)
		case errors.Is(err, fs.ErrNotExist):
			missing = append(missing, m)
		default:
			return fmt.Errorf("%s pruefen: %w", m, err)
		}
	}
	if len(found) < minRootMarkers {
		return fmt.Errorf("quelle ist nicht am templates/-Verzeichnis gewurzelt: nur %d von %d Marker-Pfaden gefunden (fehlend: %s) — eine Ebene zu hoch oder zu tief?",
			len(found), len(rootMarkers()), strings.Join(missing, ", "))
	}
	return nil
}

// inScope entscheidet, welche Datei des Kurs-Template-Satzes der Bootstrap als
// Doc-Template-Schicht emittiert (LH-FA-02).
//
// Bis slice-022b existierte diese Regel NICHT im Code: der eingebettete Baum war
// beim Einbetten von Hand vorgefiltert, und ihre einzige Formulierung stand im
// Drift-Waechter test/skel-drift.bats. Mit dem Wechsel auf die gefetchte Quelle
// (die den VOLLEN Satz traegt) muss sie explizit sein.
//
// Bewusst als REGEL, nicht als aufgezaehlte Allowlist: ein upstream neu
// hinzugekommenes Template fliesst damit automatisch mit. Genau die Klasse
// "Baseline gebumpt, Emit nicht nachgezogen" bewachte die Vollstaendigkeits-Achse
// des geloeschten Drift-Waechters — sie verschwindet hier strukturell, statt
// einen Ersatz-Sensor zu brauchen.
func inScope(rel string) bool {
	switch {
	case !strings.HasSuffix(rel, ".template.md"):
		// Traegt der Satz auch: .d-check.yml (das Tool AUTORIERT seine eigene,
		// minimale — emit.DocGate), Makefile (Ziel-Form, gehoert zum Skelett-
		// Generator) und die Set-Index-README.md (nie ein Ziel-Artefakt).
		return false
	case rel == "project-readme.template.md":
		return false // Root-README: LH-FA-05, eigener Emit-Schritt (slice-005)
	default:
		// .harness/skills/{reviewer,closure-note-reviewer}.template.md sind seit
		// slice-030 in-scope: der Reviewer-/Closure-Skill wird als Singleton emittiert
		// (LH-FA-06 Skill-Teil; er bleibt Fetch, ADR-0006 — nur er liegt im Kurs-Satz).
		return true
	}
}

// TemplateTargets liefert die Ziel-Relpfade, die Templates() in targetDir
// SCHREIBEN wuerde — dieselbe Klassifikation (checkRoot + planTemplates), nur
// ohne die Schreibvorgaenge (fuer Tests/Inspektion). checkRoot laeuft hier mit:
// eine falsch gewurzelte gefetchte Baseline faellt so schon hier auf, mit lauter
// Meldung statt still leerem Emit (LH-QA-01).
func TemplateTargets(src fs.FS, name string) ([]string, error) {
	if err := checkRoot(src); err != nil {
		return nil, err
	}
	plan, err := planTemplates(src, name)
	if err != nil {
		return nil, err
	}
	targets := make([]string, 0, len(plan))
	for rel := range plan {
		targets = append(targets, rel)
	}
	sort.Strings(targets)
	return targets, nil
}

// Templates legt die Template-Baseline in targetDir ab (LH-FA-02): geschrieben
// werden die Singletons -> <ziel>.md (Template-Hinweis-Block gestrippt,
// <Projektname> gestempelt). Was NICHT geschrieben wird und warum, steht an den
// drei Weichen isRecurring / isDerivativeIndex / isBrownfieldOnly. name leer ->
// <Projektname> bleibt Platzhalter (Content-Urteil des Menschen). Ohne force wird
// eine vorhandene Zieldatei nicht ueberschrieben (LH-FA-01 Boundary-AC).
//
// src ist der Kurs-Template-Satz, gewurzelt am templates/-Verzeichnis — seit
// slice-022b die vom Bootstrap GEFETCHTE Baseline des Ziels statt eines
// eingebetteten Duplikats (ADR-0005: eine Quelle, der Kurs). Injiziert als fs.FS,
// damit die Tests hermetisch bleiben: der reale Baum liegt unter .harness/baseline/,
// das der Docker-Build-Kontext ausschliesst (.dockerignore laesst von .harness/
// allein .harness/skills/ hinein) — genau der Grund, warum
// der alte Drift-Waechter nach bats musste.
//
// vorlagen ist der slash-Pfad des Template-Satzes relativ zu targetDir
// (.harness/baseline/<tag>/templates), notice der Kanal fuer die Meldung zu einem
// stehengelassenen Skill (skillMeldung); beide reicht der Aufrufer herein, weil nur er
// den Tag kennt.
func Templates(src fs.FS, targetDir, name, vorlagen string, notice io.Writer) error {
	if err := checkRoot(src); err != nil {
		return err
	}
	plan, err := planTemplates(src, name)
	if err != nil {
		return err
	}
	// EINE Idempotenz-Klasse fuer den ganzen Satz: SKIP-IF-PRESENT (Adopter-Boden, ein
	// gefuelltes Singleton oder ein gefuellter Skill ueberlebt unberuehrt). Die Skills unter
	// .harness/skills/ tragen dazu die Meldung, wenn die liegende Fassung von der dieses
	// Laufs abweicht (ADR-0084 Festlegungen 1 und 2).
	for rel, content := range plan {
		// write ist die Stelle, an der ein Pfad seine Klasse bekommt.
		write := writeSkipIfPresent
		if isSkill(rel) {
			write = skillWriter(vorlagen, notice)
		}
		if err := write(targetDir, rel, content, 0o644); err != nil {
			return err
		}
	}
	return nil
}

// skillWriter ist writeSkipIfPresent mit vorangestellter skillMeldung: ein liegender Skill
// bleibt unberuehrt und wird genannt, wenn er von content abweicht; ein fehlender wird
// angelegt.
func skillWriter(vorlagen string, notice io.Writer) func(string, string, []byte, fs.FileMode) error {
	return func(targetDir, rel string, content []byte, mode fs.FileMode) error {
		if err := skillMeldung(targetDir, rel, content, vorlagen, notice); err != nil {
			return err
		}
		return writeSkipIfPresent(targetDir, rel, content, mode)
	}
}

// isSkill sagt, ob rel einer der Reviewer-Skills unter .harness/skills/ ist.
func isSkill(rel string) bool {
	return strings.HasPrefix(rel, ".harness/skills/")
}

// skillMeldung nennt auf notice einen Skill, der am Zielpfad liegt und NICHT byte-gleich
// content ist — der Fassung, die dieser Lauf ablegen wuerde —, samt der mitgelieferten
// Vorlage unter vorlagen zum Abgleich (ADR-0084 Festlegung 2, Form wie
// writeSkipIfPresentTold). Ein fehlender oder byte-gleicher Skill meldet nichts.
func skillMeldung(targetDir, rel string, content []byte, vorlagen string, notice io.Writer) error {
	liegt, err := os.ReadFile(filepath.Join(targetDir, filepath.FromSlash(rel)))
	switch {
	case errors.Is(err, fs.ErrNotExist):
		return nil
	case err != nil:
		return fmt.Errorf("%s pruefen: %w", rel, err)
	case bytes.Equal(liegt, content):
		return nil
	}
	vorlage := path.Join(vorlagen, strings.TrimSuffix(rel, ".md")+".template.md")
	fmt.Fprintf(notice, "ai-harness-init: %s liegt bereits — die Datei bleibt unberuehrt (skip-if-present). Sie weicht von der Fassung dieses Laufs ab; die mitgelieferte Vorlage zum Abgleich liegt unter %s.\n", rel, vorlage)
	return nil
}

// planTemplates klassifiziert den Quell-Baum in Ziel-Pfad -> Inhalt (LH-FA-02 0.8.0).
// Emittiert werden nur die Singletons; wiederkehrende Vorlagen, derivative Indexe und
// das Brownfield-Register bleiben ununemittiert (referenziert aus der vendored
// Baseline, Fuelle-wenn-Inhalt-da bzw. modus-gebunden). Zusaetzlich werden die
// tool-definierten Struktur-Verzeichnisse via .gitkeep gehalten (structureGitkeeps).
func planTemplates(src fs.FS, name string) (map[string][]byte, error) {
	targets, err := InitInvariantTargets()
	if err != nil {
		return nil, err
	}
	out := map[string][]byte{}
	err = fs.WalkDir(src, ".", func(rel string, d fs.DirEntry, walkErr error) error {
		if walkErr != nil {
			return walkErr
		}
		if d.IsDir() || !inScope(rel) {
			return nil
		}
		// Wiederkehrende Vorlagen, derivative Indexe und das Brownfield-Register
		// NICHT emittieren (ADR-0005): die Wiederkehrenden liegen aus dem Fetch
		// vendored und werden von dort je Artefakt kopiert; die Indexe sind
		// Fuelle-wenn-Inhalt-da (broken Platzhalter-Links in einem frischen Repo);
		// das Reconciliation-Register entsteht erst im Rueckbau eines
		// Brownfield-Bootstraps.
		//
		// WER HIER EINE VORLAGE NICHT EINTRAEGT, ENTSCHEIDET "Singleton" — das ist
		// die Voreinstellung. docs/plan/planning/observation.template.md faellt seit
		// dem v6.0.0-Baum NICHT mehr darunter: ihr Ziel-Ort traegt seit der
		// Verzeichnis-Form des Registers (ADR-0034) zwei Platzhalter ("Lege sie an
		// unter docs/plan/planning/observations/BEO-<KUERZEL>/<slug>/"), isRecurring
		// nennt sie deshalb ausdruecklich und die Weiche unten faengt sie vor dem
		// Default ab. Das emittierte Repo hat damit KEINE stehende Register-Datei
		// mehr — die Singleton-Zusage aus slice-130 galt fuer den vorigen Baum, nicht
		// fuer diesen; ein Ersatz-Traeger ist offen (slice-177, ADR-0034).
		if isRecurring(path.Base(rel)) || isDerivativeIndex(rel) || isBrownfieldOnly(rel) {
			return nil
		}
		content, readErr := fs.ReadFile(src, rel)
		if readErr != nil {
			return fmt.Errorf("template %s lesen: %w", rel, readErr)
		}
		body := stampName(StripHintBlock(string(content)), name)
		// Schritt 5 der Kopier-Prozedur direkt nach Schritt 4 (README.md
		// §Verwendung): der Blockquote ist weg, jetzt die HTML-Kommentar-Hilfen —
		// ausser den d-check:ignore-Markern.
		body = StripCommentHints(body)
		// Jedes Singleton geht durch die Ziel-Neutralisierung: der Vorlagen-Satz
		// gehoert dem Kurs (MR-008) und liegt unveraenderlich vendored (AGENTS 3.4),
		// die Ansprueche fallen darum emit-seitig (slice-087, LH-QA-01).
		body = NeutralizeMakeClaims(body, targets)
		// Dieselbe Lage eine Stelle weiter: ein Link, dessen Ziel-Pfad einen
		// <…>-Platzhalter traegt, zeigt im frischen Repo auf keine Datei.
		body = NeutralizePlaceholderLinks(body)
		body, jeDateiErr := neutralisiereJeDatei(rel, body, targets)
		if jeDateiErr != nil {
			return jeDateiErr
		}
		out[singletonTarget(rel)] = []byte(body)
		return nil
	})
	if err != nil {
		return nil, err
	}
	// Struktur-Verzeichnisse (tool-definiert, NICHT template-abgeleitet): der
	// Harness-Prozess sieht sie vor, ein frisches Repo laesst sie leer. Git trackt
	// keine leeren Verzeichnisse -> .gitkeep. docs/plan/adr/ traegt zugleich den
	// Verzeichnis-Link aus AGENTS.md/harness/README.md — nach dem Wegfall von Index
	// + NNNN-Template haelt nur .gitkeep es am Leben (sonst neuer docs-check-Befund).
	for _, k := range structureGitkeeps() {
		out[k] = []byte{}
	}
	// Der Register-Ort (ADR-0037 Festlegung 2, ADR-0034 Festlegung 1): anders als die
	// .gitkeeps oben eine Datei MIT Inhalt, tool-autoriert ohne Baseline-Vorlage
	// (ADR-0006) — drei mitemittierte Workflow-Commands nennen den Ort bereits als
	// vorhanden. Kopiert statt aliasiert: der Plan-Wert ist eigenstaendig und
	// teilt sich das Backing-Array nicht mit dem eingebetteten Paket-Global.
	out[observationsReadmeTarget] = bytes.Clone(observationsReadme)
	// Der Report-Stub als AUSFUELL-VORLAGE (Platzhalter bleiben): der Lauf im
	// Ziel liest sie ueber AusVorlage/Kuerze, das die Hinweis-Bloecke zum
	// Kopieren selbst entfernt — dieselbe Rollen-Verteilung wie bei den zwei
	// vendored Stub-Vorlagen. skip-if-present gilt sie: ein Ziel, das seine
	// Report-Stub-Form angepasst hat, ueberlebt unberuehrt.
	out[reportStubVorlageTarget] = bytes.Clone(reportStubVorlage)
	// Die Umzugs-Stub-Vorlage wie oben: Ausfüll-Vorlage mit Platzhaltern, tool-autoriert
	// (ADR-0112 Festlegung 2 — der Kurs-Satz führt die Klasse nicht), skip-if-present
	// durch die Idempotenz-Klasse des Laufs, Inhalt byte-gleich zur repo-eigenen
	// Vorlage — die Kopplung haelt test/archiv-stub-vorlagen.bats.
	out[umzugStubVorlageTarget] = bytes.Clone(umzugStubVorlage)
	// Der Adaptions-Eintrag des Report-Stubs in der Adopter-Fassung (MR-Form): die
	// emittierte Report-Stub-Vorlage trägt den Verweis auf ihn, und er reist mit
	// dem Bootstrap ins Ziel — im Ziel löst `MR-072` auf, wo die Report-Stub-
	// Vorlage ihn zitiert. Die drei kumulativen Bedingungen aus ADR-0037
	// Festlegung 1 trägt er je einzeln: (a) das mitemittierte Regelwerk und die
	// gestempelte `harness/conventions.md` führen `harness/conventions/` unbedingt
	// im Indikativ — der Eintrag füllt den geführten Ort, er öffnet keinen neuen;
	// (b) ohne den Bootstrap entsteht das Verzeichnis unverändert über den
	// .gitkeep-Block weiter unten, der davon nicht berührt wird; (c) der Eintrag
	// trägt keinen Platzhalter-Link und keinen Inline-Code-Pfad, der im frischen
	// Ziel ins Leere zeigt — die Baseline-Stelle steht in Zitier-Fassung, und die
	// Pfad-Nennung der Report-Stub-Vorlage trifft den Zielpfad, den dieser Lauf
	// nebenbei legt. skip-if-present gilt durch die Idempotenz-Klasse des Satzes:
	// ein Ziel, das den Eintrag an sein Repo angepasst hat, überlebt einen
	// Re-Lauf unberührt.
	out[mr072AdaptionTarget] = bytes.Clone(mr072Adaption)
	return out, nil
}

// neutralisiereJeDatei fuehrt die Schritte, die nur EINE Vorlage betreffen — anders als
// die Schritte davor, die jedes Singleton durchlaeuft. Sie stehen zusammen und nicht in
// der Walk-Schleife, damit dort eine Zeile je Belang bleibt.
//
// Der einzige Schritt mit Fehlerausgang ist die Baum-Aussage: sie faellt laut, wenn ihr
// Anker im Vorlagen-Satz fehlt oder ihr Text ein `make`-Ziel nennt, das die Init-Phase
// nicht schreibt. Die uebrigen sind Ersetzungen ueber einem Wortlaut und ohne Marker ein
// No-op.
func neutralisiereJeDatei(rel, body string, targets []string) (string, error) {
	switch rel {
	case roadmapTemplate:
		// Aeltere Kurs-Staende (COURSE_TAG) tragen eine Beispielzeile mit totem
		// ../done/-Link; am gepinnten Stand ist die Ersetzung ein No-op.
		return InjectRoadmapRuheMarker(NeutralizeRoadmap(body)), nil
	case conventionsTemplate:
		// Der Vorlagen-Pfad ist baseline-relativ (ADR-0037 Festlegung 1) — emit-seitig
		// entschaerfen, der vendored Fremdtext bleibt unveraendert (MR-007).
		body = NeutralizeConventionsTemplateRef(body)
		// Die drei Aussagen ueber den mitgelieferten Baum gehen in dieselbe Datei: sie
		// fuehrt den Baum als Quelle ein, und ohne sie schwiege das Ziel darueber, was der
		// Baum ist, dass er still altert und welche seiner Regelbloecke hier einen Traeger
		// haben. Der Schritt steht NACH den Neutralisierungen und traegt seine eigene.
		return InjectBaumAussage(body, targets)
	case planningReadmeTemplate:
		// docs/plan/carveouts/done entsteht erst bei der ersten Carveout-Aufloesung
		// (ADR-0037 Festlegung 4) — derselbe Marker, den die Baseline fuer denselben
		// Ort in carveout.template.md selbst setzt.
		return NeutralizePlanningReadmeCarveoutsDoneRef(body), nil
	case harnessReadmeTemplate:
		// Der Gate-Index des Repos verlinkt den werkzeug-eigenen Teil (WerkzeugIndex).
		return InjectWerkzeugIndexLink(body)
	}
	return body, nil
}

// structureGitkeeps liefert die .gitkeep-Zielpfade der Lifecycle-/Struktur-
// Verzeichnisse, die der Harness-Prozess vorsieht (LH-FA-02 0.8.0): die
// Slice-Lifecycle-Ebenen open/next/done (in-progress/ traegt bereits die Roadmap)
// sowie die ADR-/Carveout-/Reviews-Ordner. Tool-definiert und quell-unabhaengig —
// darum eine feste Liste, kein Ableiten aus src.
//
// harness/conventions traegt die drei kumulativen Bedingungen aus ADR-0037
// Festlegung 1 — je einzeln, nicht pauschal:
//
//	(a) Das mitemittierte Regelwerk fuehrt den Ort unbedingt im Indikativ
//	    (grundlagen-harness-dateien.md §Verzeichniskonvention: "harness/conventions/
//	    # ein MR je Datei"), und die Vorlage, aus der die emittierte
//	    harness/conventions.md gestempelt wird, nennt ihn im Rumpf ein zweites Mal
//	    ("Jede Adaption ist eine eigene Datei unter harness/conventions/").
//	(b) Ohne den Bootstrap entsteht das Verzeichnis nicht: git trackt kein
//	    leeres Verzeichnis, und ohne einen eigenen Traeger bliebe
//	    harness/conventions/ nach dem Emit unsichtbar, obwohl die emittierte
//	    harness/conventions.md es referenziert.
//	(c) Der Traeger ist ein leeres .gitkeep — kein Platzhalter-Link.
//
// docs/plan/carveouts/done und docs/plan/planning/observations bleiben aussen
// vor: Festlegung 4 traegt den ersten nicht (Ziel eines Vorgangs, der ein
// Ereignis voraussetzt — die erste Carveout-Aufloesung), der zweite braucht
// eine README.md statt eines .gitkeep (Festlegung 2) und ist kein Gegenstand
// dieser Liste.
func structureGitkeeps() []string {
	dirs := []string{
		"docs/plan/adr",
		"docs/plan/carveouts",
		"docs/reviews",
		"docs/plan/planning/open",
		"docs/plan/planning/next",
		"docs/plan/planning/done",
		"harness/conventions",
	}
	out := make([]string, len(dirs))
	for i, d := range dirs {
		out[i] = d + "/.gitkeep"
	}
	return out
}

// observationsReadme traegt den Register-Ort tool-autoriert (ADR-0006): anders als die
// uebrigen Singletons kommt dieser Text nicht aus dem gefetchten Kurs-Satz (src in
// planTemplates), sondern liegt eingebettet neben dem Emitter selbst — der vendored
// Baum fuehrt fuer die Register-README keine Vorlage. Der Inhalt ist generisch (Form,
// Schreib-/Lese-Rollen, Beleg-Form, die drei Ausgaenge), nicht die Fassung dieses Repos.
//
//go:embed templates/observations/README.md
var observationsReadme []byte

// reportStubVorlage traegt die Report-Stub-Form tool-autoriert (dieselbe
// Disposition wie observationsReadme: der Kurs-Satz fuehrt die Klasse nicht,
// es gibt kein vendored Original — ADR-0061 Festlegung 2). Der Zielpfad ist
// derselbe, an dem der Träger (archive-welle, internal/archive) sie liest.
// DIE ZWEI FASSENGEN STEHEN BEWUSST NICHT AUF EINER KENUNG: die emittierte
// Fassung traegt den Verweis auf den Adaptions-Eintrag (MR-072), der mit dem
// Bootstrap reist; die repo-eigene Vorlage des Dogfoods bleibt bei der
// Bestands-Kennung. Die Kopplung der Form (H1, Archiv-Zeiger, Feld-Block) und
// die Fassungs-Trennung haelt test/archiv-stub-vorlagen.bats.
//
//go:embed templates/planning/archive-stub-report.template.md
var reportStubVorlage []byte

// reportStubVorlageTarget ist der Ziel-Relpfad der Report-Stub-Vorlage im
// gebootstrappten Ziel. Sie liegt unter docs/plan/planning/ — der Ort, den
// reportVorlagePfad liest — und nicht unter dem vendored Satz, weil die Klasse
// dort nicht gefuehrt wird.
const reportStubVorlageTarget = "docs/plan/planning/archive-stub-report.template.md"

// umzugStubVorlage traegt die Umzugs-Stub-Form tool-autoriert (ADR-0112
// Festlegung 2 — dieselbe Disposition wie reportStubVorlage). Der Zielpfad ist
// derselbe Ort, an dem der Träger (archive-welle, internal/archive) sie liest;
// der Inhalt ist byte-gleich zur repo-eigenen Vorlage dieses Repos — die
// Kopplung haelt test/archiv-stub-vorlagen.bats.
//
//go:embed templates/planning/archive-stub-umzug.template.md
var umzugStubVorlage []byte

// umzugStubVorlageTarget ist der Ziel-Relpfad der Umzugs-Stub-Vorlage im
// gebootstrappten Ziel — planningVorlagePfad liest dort.
const umzugStubVorlageTarget = "docs/plan/planning/archive-stub-umzug.template.md"

// mr072Adaption traegt die Adopter-Fassung des Adaptions-Eintrags zum Report-
// Stub (MR-072) als Datei unter harness/conventions/ — dieselbe Disposition wie
// reportStubVorlage: tool-autoriert, der vendored Satz fuehrt keinen Eintrag von
// sich aus. Der Stand im Ziel ist ein eigener: er gilt dort, wo die Report-Stub-
// Vorlage ihn zitiert; er ist keine Kopie des Dogfood-Eintrags, dessen
// Kennungsverweise dort nur hier aufloesen. Der Quell-Relpfad trägt die
// .template.md-Form der mitgetragenen Kopien (dieselbe Klasse wie die zwei
// Stub-Vorlagen: die Quelle dieses Laufs, nicht ein Artefakt dieses Repos),
// der Zielpfad trägt den finalen Eintrags-Namen.
//
//go:embed templates/conventions/MR-072-review-report-bekommt-beim-archivieren-einen-stub.template.md
var mr072Adaption []byte

// mr072AdaptionTarget ist der Ziel-Relpfad des Adaptions-Eintrags — der Ort,
// dessen Inline-Code-Nennung in der emittierten Report-Stub-Vorlage codepaths
// im Ziel prueft: die Datei legt dieser Lauf nebenbei an.
const mr072AdaptionTarget = "harness/conventions/MR-072-review-report-bekommt-beim-archivieren-einen-stub.md"

// observationsReadmeTarget ist der Ziel-Relpfad des Registers (ADR-0037 Festlegung 2,
// ADR-0034 Festlegung 1).
const observationsReadmeTarget = "docs/plan/planning/observations/README.md"

// roadmapTemplate ist der Quell-Relpfad der Roadmap-Vorlage (templates/-gewurzelt).
const roadmapTemplate = "docs/plan/planning/roadmap.template.md"

// singletonTarget bildet einen Singleton-Template-Pfad auf sein .md-Ziel ab.
func singletonTarget(rel string) string {
	// Die Roadmap lebt unter in-progress/ — die emittierte planning/README.md
	// verweist dorthin; ein Ziel in planning/ liesse ihren Link brechen.
	if rel == roadmapTemplate {
		return "docs/plan/planning/in-progress/roadmap.md"
	}
	return strings.TrimSuffix(rel, ".template.md") + ".md"
}

// WortlautNeutralisierung ersetzt in genau einer Vorlage einen festen Wortlaut (Alt,
// der Marker) durch Neu. Ohne den Marker ist sie ein No-op.
type WortlautNeutralisierung struct {
	Vorlage string // Quell-Relpfad der Vorlage (templates/-gewurzelt)
	Alt     string // Marker: der Wortlaut der Vorlage
	Neu     string // Ersatz
}

// WortlautNeutralisierungen liefert die eine Tabelle aller Wortlaut-Neutralisierungen;
// neutralisiereWortlaut ist die einzige Stelle, die sie anwendet. Zusagen und ihre
// Sensoren:
//   - jeder strings.Replace/ReplaceAll/NewReplacer- und bytes.Replace/ReplaceAll-Aufruf
//     in dieser Datei bezieht seinen Marker aus der Tabelle (n.Alt) oder steht in
//     einer benannten Funktion ohne Wortlaut-Marker —
//     TestWortlautNeutralisierungen_EineTabelle (go/ast);
//   - jede Zeile steht auf einer Zeile, Vorlage und Alt sind Bezeichner einzeiliger
//     `const X = "…"`-Deklarationen — derselbe Test; das ist die Form, die
//     test/neutralisierung-marker.bats liest;
//   - jeder Marker trifft seine Vorlage am gepinnten Kurs-Stand so oft, wie die
//     Erwartungs-Tabelle in test/neutralisierung-marker.bats nennt.
func WortlautNeutralisierungen() []WortlautNeutralisierung {
	return []WortlautNeutralisierung{
		{Vorlage: roadmapTemplate, Alt: roadmapDoneLink, Neu: roadmapDoneLinkNew},
		{Vorlage: conventionsTemplate, Alt: conventionsPathRefOld, Neu: conventionsPathRefNew},
		{Vorlage: planningReadmeTemplate, Alt: carveoutsDoneRefOld, Neu: carveoutsDoneRefNew},
	}
}

// neutralisiereWortlaut wendet jede Zeile der Tabelle an, die vorlage nennt.
func neutralisiereWortlaut(vorlage, s string) string {
	for _, n := range WortlautNeutralisierungen() {
		if n.Vorlage == vorlage {
			s = strings.ReplaceAll(s, n.Alt, n.Neu)
		}
	}
	return s
}

// roadmapDoneLink ist die "Abgeschlossene Wellen"-Beispielzeile aelterer Kurs-Staende
// (der Kurs-Klon traegt sie an v3.5.2, v6.0.0, v6.5.0, nicht an v6.8.0): ein Link auf
// ../done/welle-NN-results.md, das im frischen Repo nicht existiert. Der gepinnte
// Stand traegt sie nicht; ein Bootstrap mit COURSE_TAG auf einem solchen Stand braucht
// die Ersetzung.
const roadmapDoneLink = "[`welle-NN-results.md`](../done/welle-NN-results.md)"
const roadmapDoneLinkNew = "`welle-NN-results.md`"

// NeutralizeRoadmap nimmt der Beispielzeile den toten Link und laesst ihren Text als
// Inline-Code stehen. TestTemplates_RoadmapGateSafe haelt die Wirkung ueber einem
// woertlichen Ausschnitt der alten Vorlage.
func NeutralizeRoadmap(s string) string {
	return neutralisiereWortlaut(roadmapTemplate, s)
}

// RoadmapOffeneWellen ist die Ueberschrift, unter der die emittierte .d-check.yml
// (planning.heading) den Ruhe-Marker sucht.
const RoadmapOffeneWellen = "## Offene Wellen"

// RoadmapRuheMarker ist der Ruhe-Marker der emittierten Roadmap; derselbe Wortlaut steht in
// planning.marker der emittierten .d-check.yml (TestDCheckConfig_PlanningBlock haelt beide
// gleich).
const RoadmapRuheMarker = "Nichts in Arbeit."

// InjectRoadmapRuheMarker setzt den Ruhe-Marker als eigenen Absatz an das Ende des
// Abschnitts "## Offene Wellen": ein frisches Ziel hat keinen Slice in in-progress/, und
// das Modul planning der emittierten .d-check.yml verlangt dann den Marker. Ohne die
// Ueberschrift, oder wenn der Abschnitt den Marker schon traegt, bleibt der Text
// unveraendert; das Fehlen der Ueberschrift meldet im Ziel docs-check (planning-drift).
// TestInjectRoadmapRuheMarker haelt die Wirkung ueber einem Ausschnitt der Vorlage; am
// vendored Vorlagen-Stand haelt sie der gruene Start der Stufe planning_im_ziel in
// harness/tools/full-smoke.sh.
func InjectRoadmapRuheMarker(s string) string {
	lines := strings.Split(s, "\n")
	start := -1
	for i, l := range lines {
		if l == RoadmapOffeneWellen {
			start = i
			break
		}
	}
	if start < 0 {
		return s
	}
	end := len(lines)
	for i := start + 1; i < len(lines); i++ {
		if strings.HasPrefix(lines[i], "## ") {
			end = i
			break
		}
		if strings.Contains(lines[i], RoadmapRuheMarker) {
			return s
		}
	}
	// Leerzeilen am Abschnittsende bleiben hinter dem Marker stehen.
	ins := end
	for ins > start+1 && strings.TrimSpace(lines[ins-1]) == "" {
		ins--
	}
	out := make([]string, 0, len(lines)+2)
	out = append(out, lines[:ins]...)
	out = append(out, "", RoadmapRuheMarker)
	out = append(out, lines[ins:]...)
	return strings.Join(out, "\n")
}

// conventionsTemplate ist der Quell-Relpfad der Konventionsspeicher-Vorlage
// (templates/-gewurzelt).
const conventionsTemplate = "harness/conventions.template.md"

// conventionsPathRefOld ist der zwei Zeilen lange Satzteil, der die
// Eintrags-Vorlage unter einem baseline-relativen Pfad nennt
// (`harness/conventions/MR-NNN-title.template.md`) — im emittierten Ziel liest
// ein Adopter ihn als repo-relativ, real liegt sie unter
// `.harness/baseline/<tag>/templates/harness/conventions/`. Der volle,
// tag-gebundene Pfad ist an dieser Stelle im Emitter nicht bekannt (kein
// Baseline-Tag als Parameter durchgereicht); die Neutralisierung entfernt
// darum die Pfad-FORM (ADR-0037 Festlegung 1, Fundstelle 1) statt einen
// erratenen Pfad einzusetzen.
const conventionsPathRefOld = "kopiert aus\n`harness/conventions/MR-NNN-title.template.md` der vendored Baseline;"
const conventionsPathRefNew = "kopiert aus der\ngleichnamigen Eintrags-Vorlage `MR-NNN-title.template.md` der vendored Baseline;"

// NeutralizeConventionsTemplateRef macht die emittierte harness/conventions.md
// codepath-sicher: die Vorlage nennt ihren eigenen Quell-Pfad
// (harness/conventions/MR-NNN-title.template.md) baseline-relativ; im Ziel-Repo
// gibt es unter diesem Pfad nichts. Ersetzt wird die Pfad-Form durch eine
// Nennung ohne Verzeichnis-Segment — der Dateiname bleibt lesbar, zeigt aber
// nicht mehr auf einen Ort, den es im Ziel-Repo nicht gibt. Ohne den Satzteil
// unveraendert. Der neutralisierte Defekt ist ein Inline-Code-Pfad, den allein
// `codepaths` liest. Die Zeile gilt Kurs-Staenden bis v6.18.0 (COURSE_TAG); die
// Vorlage des gepinnten Stands (fetch.DefaultTag) traegt den Pfad mit dem Praefix
// `.harness/baseline/<tag>/templates/`, der Marker trifft sie 0-mal, und das haelt
// test/neutralisierung-marker.bats am vendored Baum (ADR-0093 Festlegung 2).
func NeutralizeConventionsTemplateRef(s string) string {
	return neutralisiereWortlaut(conventionsTemplate, s)
}

// planningReadmeTemplate ist der Quell-Relpfad der Planning-Index-Vorlage
// (templates/-gewurzelt).
const planningReadmeTemplate = "docs/plan/planning/README.template.md"

// carveoutsDoneRefOld ist die Zeile, die `docs/plan/carveouts/done/` als Ziel
// der Carveout-Aufloesung nennt — ein Ort, den der Bootstrap nicht anlegt
// (ADR-0037 Festlegung 4, Fundstelle 2): `docs/plan/carveouts/done/` entsteht
// erst bei der ersten Carveout-Aufloesung, derselbe Grund, den
// carveout.template.md fuer denselben Ort selbst per d-check:ignore stumm
// schaltet.
const carveoutsDoneRefOld = "sondern in ihr eigenes `docs/plan/carveouts/done/` (Baseline-Regelwerk"
const carveoutsDoneRefNew = "sondern in ihr eigenes `docs/plan/carveouts/done/` <!-- d-check:ignore (done/ entsteht erst bei erster Carveout-Auflösung) --> (Baseline-Regelwerk"

// NeutralizePlanningReadmeCarveoutsDoneRef macht die emittierte
// docs/plan/planning/README.md codepath-sicher: sie setzt denselben
// d-check:ignore-Marker, den die Baseline in carveout.template.md fuer
// denselben Ort bereits fuehrt. Ohne die Zeile unveraendert. Der neutralisierte
// Defekt ist ein Inline-Code-Pfad, den allein `codepaths` liest; `codepaths` ist im
// emittierten Pruefbereich aktiv, ein Ausfall faerbt darum `make docs-check` des frischen
// Ziels mit `codepath-missing` rot (der gruene Start in harness/tools/full-smoke.sh; das Rot
// haelt test/mutations/578-carveouts-done-neutralisierung-faellt-im-ziel-aus.sh).
// Dass der Marker die Vorlage des gepinnten Kurs-Stands (fetch.DefaultTag) genau
// einmal trifft, haelt test/neutralisierung-marker.bats am vendored Baum.
func NeutralizePlanningReadmeCarveoutsDoneRef(s string) string {
	return neutralisiereWortlaut(planningReadmeTemplate, s)
}

// makeTargetPlaceholder tritt an die Stelle einer Ziel-Nennung, die im
// gebootstrappten Repo kein Ziel trifft. Die Form stammt aus dem Vorlagen-Satz
// selbst (harness/README.template.md fuehrt „`<make-target-1>`, `<make-target-2>`"
// fuer noch nicht behauptete Ziele): die Zeile bleibt als Form-Beispiel stehen und
// nennt nur kein Ziel mehr. Sie steht im emittierten Bestand durchgaengig in
// Inline-Code — ausserhalb davon liest ein Markdown-Renderer sie als Tag.
const makeTargetPlaceholder = "<make-target>"

// makeClaimPattern erfasst eine `make <ziel>`-Nennung samt einem unmittelbar
// folgenden Stern. Der Stern trennt Muster von Anspruch: `make verify-*` nennt
// ein Muster und damit kein Ziel (ADR-0020 Festlegung 4(e)).
//
// BREIT mit Absicht, und das kostet etwas: das Muster liest jedes Kleinwort nach
// `make ` als Ziel-Namen, auch eines im Fliesstext. Die enge Alternative — nur
// Nennungen in Inline-Code — liesse einen Anspruch ausserhalb der Backticks
// stehen, und der waere ein stilles falsches Gate (LH-QA-01); ein verstuemmeltes
// Wort ist dagegen im emittierten Text sichtbar. Das ist die fail-closed-Richtung
// aus MR-017. Der vendored Satz `v5.18.0` traegt kein solches Wort: alle
// `make `-Nennungen der Vorlagen und der Workflow-Commands sind Ziel-Nennungen
// oder die Muster-Nennung mit Stern.
const makeClaimPattern = `make ([a-z][a-z0-9-]*)(\*?)`

// makeRulePattern erfasst eine Ziel-Definition am Zeilenanfang eines
// Make-Fragments; gateCheckPattern erfasst die Ziele, die ein Fragment an
// GATE_CHECKS haengt. Beides ist noetig: das Rezept von `docs-check` liegt im zur
// Bootstrap-Zeit erzeugten d-check.mk, das Doc-Gate-Fragment traegt allein die
// GATE_CHECKS-Kante.
const (
	makeRulePattern  = `(?m)^([a-z][a-z0-9-]*):`
	gateCheckPattern = `(?m)^GATE_CHECKS[ \t]*\+=[ \t]*(.+)$`
)

// initFragments liefert den Inhalt der Make-Fragmente, die die Init-Phase in JEDER
// Bootstrap-Variante schreibt, JE ZIEL-RELPFAD: den Root-Aggregator (makefile.go), das
// Baseline-Fragment (baseline.go), das Doc-Gate-Fragment (emit.go) und jedes
// `.mk` der Durchsetzungsschicht (enforce.go). Der Durchsetzungs-Teil kommt aus
// enforceFiles(), damit ein dort neu hinzukommendes Fragment mitfliesst.
//
// Der Pfad ist der Schluessel, weil die Waechter der Nicht-Verdrahtung sagen muessen,
// IN WELCHER Datei ein Ziel auftaucht — "irgendwo in der Kette" ist kein Befund, den
// jemand beheben kann.
func initFragments() (map[string]string, error) {
	out := map[string]string{
		MakefilePath:       aggregatorMakefile,
		BaselineMkPath:     baselineMk,
		DocGateMkPath:      docGateMk,
		EnvironmentMkPath:  environmentMk,
	}
	for _, f := range enforceFiles() {
		if !strings.HasSuffix(f.dst, ".mk") {
			continue
		}
		content, err := enforceFS.ReadFile(f.src)
		if err != nil {
			return nil, fmt.Errorf("init-fragment %s lesen: %w", f.src, err)
		}
		out[f.dst] = string(content)
	}
	return out, nil
}

// InitFragments liefert dieselbe Menge je Ziel-Relpfad — die Make-Quellen, die die
// Init-Phase in JEDER Bootstrap-Variante ins Ziel schreibt.
//
// Exportiert fuer die Waechter der NICHT-Verdrahtung (slice-099): sie muessen die Kette
// DES ZIELS lesen. Eine im Test gepflegte Dateiliste waere die zweite Fassung, die
// driftet — ein neu hinzukommendes Fragment fiele aus ihr heraus, und der Waechter
// bliebe gruen, waehrend die Verdrahtung entstuende.
//
// GRENZE, dieselbe wie bei InitInvariantTargets: `d-check.mk` entsteht erst zur
// Bootstrap-Zeit aus `d-check --print-mk` und liegt hier nicht vor; aus ihm traegt die
// Menge allein die GATE_CHECKS-Kante des Doc-Gate-Fragments. Die Ziele der SPRACH-Phase
// liegen ebenfalls ausserhalb — sie kommen aus gen.CodeGateFragment.
func InitFragments() (map[string]string, error) { return initFragments() }

// InitInvariantTargets liefert sortiert die Make-Ziele, die die Init-Phase in
// jeder Bootstrap-Variante ins Ziel schreibt — aus den Fragmenten GELESEN, nicht
// aufgezaehlt: ein Fragment, das ein Ziel dazunimmt, waechst mit.
//
// AUSSERHALB der Menge liegen die Ziele der SPRACH-Phase (harness/mk/<lang>.mk:
// test, lint, build) und des konditionalen Arch-Gates (a-check) — beide fehlen in
// mindestens einer Bootstrap-Variante und sind darum nicht init-invariant.
//
// GRENZE: d-check.mk entsteht erst zur Bootstrap-Zeit aus `d-check --print-mk`
// und liegt hier nicht vor. Aus ihm traegt die Menge `docs-check` ueber die
// GATE_CHECKS-Kante des Doc-Gate-Fragments sowie `doc-immutable` und `doc-commits`
// ueber deren Vorbedingungs-Zeilen — die zwei history-lesenden Targets schreibt
// jeder Bootstrap, sie sind darum init-invariant. Die advisory `doc-*`-Rezepte
// fehlen weiter. Die Menge ist damit um diese zwei Ziele BREITER und im Uebrigen
// ENGER als die reale Ziel-Menge eines Bootstraps — die fail-closed-Richtung aus
// MR-017: ein Anspruch auf `doc-links` wuerde neutralisiert, obwohl das Ziel im
// Ziel-Repo existiert.
func InitInvariantTargets() ([]string, error) {
	fragments, err := initFragments()
	if err != nil {
		return nil, err
	}
	makeRule := regexp.MustCompile(makeRulePattern)
	gateCheck := regexp.MustCompile(gateCheckPattern)
	seen := map[string]bool{}
	for _, frag := range fragments {
		for _, m := range makeRule.FindAllStringSubmatch(frag, -1) {
			seen[m[1]] = true
		}
		for _, m := range gateCheck.FindAllStringSubmatch(frag, -1) {
			for _, t := range strings.Fields(m[1]) {
				seen[t] = true
			}
		}
	}
	// docs-check traegt das tool-generierte d-check.mk je Bootstrap-Lauf (Befund-Gate,
	// der opt-in Image-Weg; der Host-Weg docs-check-host lebt im Doc-Gate-Fragment oben).
	// Das Fragment selbst ist nicht statisch, das Ziel ist init-invariant — die Nennung
	// hier ist die Anspruchs-Menge, nicht das Rezept.
	seen["docs-check"] = true
	targets := make([]string, 0, len(seen))
	for t := range seen {
		targets = append(targets, t)
	}
	sort.Strings(targets)
	return targets, nil
}

// NeutralizeMakeClaims ersetzt jede `make <ziel>`-Nennung eines emittierten
// Dokuments durch makeTargetPlaceholder, sofern <ziel> nicht in targets liegt —
// die emit-seitige Neutralisierung. Eine Muster-Nennung mit Stern
// bleibt unveraendert.
//
// Deckungs-Grenze (ehrlich): rot faerbt eine verlorene Wirkung
// TestEmittierteDokumente_NurInitInvarianteZiele gegen eine anspruchstragende
// Fixture. Was ein KUENFTIGER Kurs-Stand an neuen Anspruechen mitbringt, faengt
// kein Test hier — es faengt die Regel selbst, die ueber Namen nicht verfuegt.
func NeutralizeMakeClaims(s string, targets []string) string {
	known := make(map[string]bool, len(targets))
	for _, t := range targets {
		known[t] = true
	}
	makeClaim := regexp.MustCompile(makeClaimPattern)
	return makeClaim.ReplaceAllStringFunc(s, func(m string) string {
		g := makeClaim.FindStringSubmatch(m)
		if g[2] != "" || known[g[1]] {
			return m
		}
		return makeTargetPlaceholder
	})
}

// placeholderLinkPattern erfasst einen Markdown-Inline-Link samt Ziel. Der Link-TEXT
// steht auf EINER Zeile (`\n` ist ausgeschlossen), das ZIEL traegt weder Klammern noch
// Leerraum — die Form, in der der Vorlagen-Satz seine Verweise fuehrt. Die
// Zeilen-Schranke haelt den Text-Teil kurz: eine offene eckige Klammer im Fliesstext
// bindet nur bis zum Zeilenende, nicht bis zum naechsten `](…)` weiter unten.
const placeholderLinkPattern = `\[([^\[\]\n]*)\]\(([^()\s]*)\)`

// placeholderPattern erfasst einen <…>-Platzhalter. Angelegt wird er am PFAD-Teil
// des Ziels (vor dem `#`): ueber die Aufloesbarkeit eines Links entscheidet der
// Pfad. Ein Platzhalter allein im Anker laesst den Link auf eine reale Datei zeigen —
// ueber den Anker urteilt im Zielrepo das anchors-Modul des Doc-Gates.
const placeholderPattern = `<[^<>]*>`

// NeutralizePlaceholderLinks nimmt jedem Markdown-Link, dessen Ziel-PFAD einen
// <…>-Platzhalter traegt, die Link-Syntax: der Link-Text bleibt VERBATIM stehen, das
// Ziel faellt weg. Die Zeile bleibt damit als Form-Beispiel erhalten und traegt keinen
// toten Link — die Bauart ueber eine FORM statt ueber
// einen Wortlaut. Der emittierte Stand ist out-of-the-box gate-sicher (LH-FA-02); der
// Vorlagen-Satz gehoert dem Kurs und liegt unveraenderlich vendored (AGENTS 3.4), die
// Reparatur faellt darum emit-seitig.
//
// Emit-seitig und NICHT im emittierten Pruefbereich (templates/d-check.yml): ein
// scan.ignore dort naehme dem Adopter die Meldung, ohne den Link zu heilen — sein
// frisches Repo truege weiter einen Verweis ins Leere, nur unsichtbar. MR-017 verlangt
// fuer emittierte Pruefbereiche die fail-closed-Richtung, und ein Ausschluss ist die
// andere.
//
// Was die Regel HAELT: eine Vorlage, die upstream mit einem <…>-Ziel neu dazukommt,
// faellt ohne Codeaenderung darunter — die Regel verfuegt ueber keinen Namen und keinen
// Wortlaut.
//
// Was sie NICHT haelt, vier Grenzen:
//  1. Ein Ziel in einer anderen Platzhalter-Schreibweise ({{…}}, @@…@@, %…%) bleibt
//     stehen. Im emittierten Baum sieht diese Form allein `make smoke`, und der laeuft
//     ausserhalb von `make gates`.
//  2. Ein Platzhalter allein im ANKER (`../conventions.md#mr-<NNN>`) bleibt stehen.
//  3. Ein Link, dessen Text ueber einen Zeilenumbruch geht oder dessen Ziel Leerraum
//     bzw. Klammern traegt, bleibt stehen (s. placeholderLinkPattern).
//  4. Der Link-Text bleibt unveraendert. Traegt er selbst die Gestalt eines HTML-Tags
//     (`<wave-id>`), liest ein Markdown-Renderer ihn als Tag — dieselbe Form,
//     die der Vorlagen-Satz in seinen Tabellen ohnehin fuehrt.
//
// Rot faerbt eine verlorene Wirkung TestTemplates_KeinPlatzhalterLinkImEmittiertenSatz
// gegen die courseSet()-Fixture; dass die Fixture jede Platzhalter-Pfad-FORM des REALEN
// Satzes fuehrt, haelt test/courseset-fixture.bats fest. Ob diese Regel einen realen
// Link ERREICHT, misst dagegen kein Gate: dafuer braeuchte EIN Lauf den realen Satz und
// diese Regel zugleich, und keiner in `make gates` hat beides. Ein Link nach Grenze 1
// oder 3 faellt darum allein `make smoke` auf, ausserhalb von `make gates`.
func NeutralizePlaceholderLinks(s string) string {
	link := regexp.MustCompile(placeholderLinkPattern)
	placeholder := regexp.MustCompile(placeholderPattern)
	return link.ReplaceAllStringFunc(s, func(m string) string {
		g := link.FindStringSubmatch(m)
		pfad, _, _ := strings.Cut(g[2], "#")
		if !placeholder.MatchString(pfad) {
			return m
		}
		return g[1]
	})
}

// stampName ersetzt den <Projektname>-Platzhalter, falls ein Name gesetzt ist.
func stampName(s, name string) string {
	if name == "" {
		return s
	}
	return strings.ReplaceAll(s, "<Projektname>", name)
}

// StripHintBlock entfernt den `> **Template-Hinweis.** …`-Blockquote (samt einer
// folgenden Leerzeile) aus einem Singleton — die Datei wird ein echtes Repo-File,
// keine Vorlage mehr. Ohne Marker unveraendert. Annahme (Review-L1): der Hinweis ist
// ein eigenstaendiger, blank-getrennter Blockquote (so in allen 10 Singletons) — ein
// ohne Leerzeile angeklebter Content-Blockquote waere markdown-semantisch derselbe
// Block und wuerde mitentfernt; die vendored Vorlagen halten diese Trennung ein.
func StripHintBlock(s string) string {
	lines := strings.Split(s, "\n")
	start := -1
	for i, ln := range lines {
		if strings.HasPrefix(ln, ">") && strings.Contains(ln, "Template-Hinweis") {
			start = i
			break
		}
	}
	if start < 0 {
		return s
	}
	end := start
	for end < len(lines) && strings.HasPrefix(lines[end], ">") {
		end++
	}
	if end < len(lines) && strings.TrimSpace(lines[end]) == "" {
		end++ // die Leerzeile nach dem Block mitnehmen
	}
	out := make([]string, 0, len(lines))
	out = append(out, lines[:start]...)
	out = append(out, lines[end:]...)
	return strings.Join(out, "\n")
}

// commentHintPattern erfasst einen HTML-Kommentar `<!-- ... -->` ueber Zeilen
// hinweg (DOTALL), non-greedy fuer den kuerzesten Abschluss — die Form, in der
// der Vorlagen-Satz seine Bedienhinweise fuehrt (README.md §Verwendung,
// Schritt 5).
const commentHintPattern = `(?s)<!--.*?-->`

// dcheckIgnoreMarker ist die eine Ausnahme, die Schritt 5 der Kopier-Prozedur
// selbst benennt (README.md §Verwendung: "HTML-Kommentar-Hilfen entfernen …
// außer `<!-- d-check:ignore … -->`-Marker"): ein Kommentar, der sie traegt,
// bleibt stehen.
const dcheckIgnoreMarker = "d-check:ignore"

// dcheckIgnoreMarkerPattern erkennt die MARKER-Form, nicht die Zeichenkette
// an beliebiger Stelle im Kommentar: der Marker beginnt unmittelbar nach dem
// Kommentar-Oeffner (optionaler Leerraum dazwischen). Ohne diese Verengung
// bliebe ein mehrzeiliger Bedienhinweis stehen, der die Ausnahme nur ERKLAERT
// (die Zeichenkette "d-check:ignore" irgendwo im Fliesstext traegt), statt
// sie zu SEIN.
var dcheckIgnoreMarkerPattern = regexp.MustCompile(`^<!--\s*` + regexp.QuoteMeta(dcheckIgnoreMarker) + `\b`)

// backtickSpanPattern erfasst eine einzeilige Inline-Code-Spanne `...` — die
// Form, in der der Vorlagen-Satz seine eigene Kommentar-SYNTAX zitiert, sei
// es als vollstaendiger Block ("`<!-- -->`-Block") oder als isoliertes
// Oeffner- bzw. Schliesser-Token ("`<!--`", "`-->`"). Sie ueberschreitet
// keinen Zeilenumbruch, wie jede Inline-Code-Spanne im heutigen Satz.
var backtickSpanPattern = regexp.MustCompile("`[^`\n]*`")

// maskQuotedCommentSyntax ersetzt, ZEILE FUER ZEILE, jede
// backtickSpanPattern-Spanne, die "<!--" oder "-->" traegt, durch einen
// Platzhalter ohne diese beiden Zeichenfolgen, und liefert den maskierten
// Text zusammen mit der Zuordnung fuer die Rueckuebersetzung
// (unmaskQuotedCommentSyntax).
//
// Die Funktion ist eine NAEHERUNG an eine Inline-Code-Span-Erkennung, KEIN
// Parser dafuer: backtickSpanPattern paart einzelne Backtick-Zeichen von
// links nach rechts innerhalb einer Zeile, deren Backtick-Gesamtzahl gerade
// ist (Entscheidung 1) — nicht CommonMarks Regel gleich langer
// Backtick-LAEUFE mit Bindung an die naechste vertraegliche Gegenspanne. Fuer
// welche Zeilenformen die beiden Verfahren auseinanderfallen und was das
// konkret bedeutet: siehe StripCommentHints, die diese Faelle als BEISPIELE
// (nicht als vollstaendige Liste) fuehrt.
//
// Zwei Entwurfsentscheidungen der Naeherung:
//
//  1. Bearbeitet wird nur eine Zeile, deren Backtick-Zahl GERADE ist. Das ist
//     eine notwendige, keine hinreichende Bedingung dafuer, dass jeder
//     Backtick der Zeile seinen Markdown-Partner traegt (siehe oben,
//     Backtick-Laeufe laenger als eins). Bei ungerader Zahl bindet ein
//     einzelner, unpaarig stehender Backtick sonst den naechsten,
//     UNABHAENGIGEN Backtick als Schliesser und reisst echten Text — samt
//     einer echten Kommentar-Hilfe dazwischen — in die (falsche) Spanne. Eine
//     ungerade Zeile bleibt darum unmaskiert; StripCommentHints verarbeitet
//     sie wie vor Einfuehrung dieser Funktion.
//  2. Ersetzt wird ueber die von FindAllStringIndex gelieferten OFFSETS,
//     nicht ueber den Fundstellen-STRING: Zwei Spannen mit identischem
//     Inhalt an verschiedenen Stellen einer Zeile — das Schluss-Backtick der
//     einen Spanne bildet zugleich mit einem spaeteren, unabhaengigen
//     Oeffner-Backtick denselben Literal-String — wuerden bei einer Suche
//     nach dem Literal die FALSCHE, fruehere Stelle treffen. `offset` haelt
//     die Verschiebung nach, die jede Ersetzung durch die (im Allgemeinen
//     andere) Platzhalter-Laenge erzeugt.
func maskQuotedCommentSyntax(s string) (string, map[string]string) {
	placeholders := make(map[string]string)
	n := 0
	lines := strings.Split(s, "\n")
	for li, line := range lines {
		if strings.Count(line, "`")%2 != 0 {
			continue
		}
		masked := line
		offset := 0
		for _, loc := range backtickSpanPattern.FindAllStringIndex(line, -1) {
			start, end := loc[0]+offset, loc[1]+offset
			span := masked[start:end]
			if !strings.Contains(span, "<!--") && !strings.Contains(span, "-->") {
				continue
			}
			placeholder := fmt.Sprintf("\x00\x01QUOTE-%d\x01\x00", n)
			n++
			placeholders[placeholder] = span
			masked = masked[:start] + placeholder + masked[end:]
			offset += len(placeholder) - len(span)
		}
		lines[li] = masked
	}
	return strings.Join(lines, "\n"), placeholders
}

// unmaskQuotedCommentSyntax macht maskQuotedCommentSyntax auf dem fertig
// gebauten Ergebnis rueckgaengig, indem sie jeden Platzhalter (strings.ReplaceAll,
// nicht positionsbezogen) durch seine Spanne ersetzt.
//
// Benannte Grenze: Getroffen wird jedes Vorkommen der Platzhalter-Byte-Folge
// im Text, nicht nur die von maskQuotedCommentSyntax gesetzte Fundstelle.
// Traegt der zu emittierende Quelltext dieselbe Byte-Folge bereits (die
// Platzhalter beginnen mit dem Steuerzeichen-Paar \x00\x01), ueberschreibt
// die Rueckuebersetzung diese fremde Stelle mit dem Inhalt einer anderen
// Spanne. Weder der vendored `v6.18.1`- noch der emittierte Vorlagen-Satz
// traegt ein NUL-Byte (`grep -rlP '\x00' .harness/baseline/v6.18.1/templates
// internal/emit/templates` — leer, kein Erwartungswert, gilt fuer den
// jeweils aktuellen Satz), die Grenze ist heute nicht ausloesbar.
func unmaskQuotedCommentSyntax(s string, placeholders map[string]string) string {
	for placeholder, span := range placeholders {
		s = strings.ReplaceAll(s, placeholder, span)
	}
	return s
}

// StripCommentHints entfernt jeden HTML-Kommentar `<!-- ... -->` aus einem
// Singleton — Schritt 5 der Kopier-Prozedur (README.md §Verwendung), die nach
// Schritt 4 (StripHintBlock) den Template-Hinweis-Block schon entfernt hat.
// Ausgenommen bleiben zwei Formen: ein `<!-- d-check:ignore … -->`-Marker
// (dcheckIgnoreMarkerPattern) — er unterdrueckt eine Falsch-Positive des
// Referenz-Gates fuer einen bewusst illustrativen Pfad und gehoert nach der
// Kopier-Prozedur selbst zu den bleibenden Zeilen — und ein Kommentar, den
// der Vorlagen-Satz nicht SETZT, sondern in Inline-Code ZITIERT
// (maskQuotedCommentSyntax maskiert jede solche Spanne, bevor
// commentHintPattern ueberhaupt sucht): ohne diese zweite Ausnahme
// verstuemmelt die Regel ein Zitat der eigenen Kommentar-Syntax (z. B.
// "`<!-- -->`-Block", oder ein isoliertes "`<!--`") zu einer leeren oder
// falsch geschlossenen Spanne. Ohne einen Kommentar unveraendert.
//
// Ein reiner `<!--`-Zaehler ueber dem emittierten Baum unterscheidet ein
// solches Zitat nicht von einer Kommentar-Hilfe — er zaehlt jedes Vorkommen
// der Zeichenfolge, diese Funktion nur die HILFEN. Ueber dem EMITTIERTEN Baum
// traegt eine Zeile ein Zitat (`.harness/skills/reviewer.md`, das Vorkommen
// "`<!-- -->`-Block"); ueber dem VENDORED Satz selbst sind es vier, in drei
// Dateien (`README.md` zweimal, `spec/lastenheft.template.md` und
// `.harness/skills/reviewer.template.md` je einmal) — die drei Uebrigen
// ueberleben den Emit nicht, weil sie in Kommentarbloecken liegen, die als
// Ganzes fallen, nicht weil das Zitat selbst verschwaende. Ein Kommando wie
//
//	find "$P" -name '*.md' -not -path '*/.git/*' -not -path '*/.harness/baseline/*' -print0 \
//	  | xargs -0 grep -n '<!--' | grep -v 'd-check:ignore' | grep -vc '/\.claude/'
//
// liefert ueber dem emittierten Baum darueber **1**, nicht 0: das gezaehlte
// Vorkommen ist ein Zitat, keine Kommentar-Hilfe, und ein reiner
// `<!--`-Zaehler trifft diese Unterscheidung nicht.
//
// Die zugrundeliegende Maskierung (maskQuotedCommentSyntax) ist eine
// Zeilen-Paritaets-NAEHERUNG, KEIN Parser fuer Inline-Code-Spannen — sie
// paart Backticks per Zeilen-Paritaet und Links-nach-rechts-Reihenfolge,
// nicht nach CommonMarks Lauf-Laengen-Regel. Daraus folgt: **die Menge der
// Faelle, in denen diese Regel eine echte Kommentar-Hilfe uebersieht oder ein
// Zitat der eigenen Syntax verstuemmelt, ist nicht geschlossen und wird hier
// nicht als geschlossen behauptet.** Bekannt sind mehrere Formen — als
// BEISPIELE, nicht als vollstaendige Liste:
//
//   - ein Kommentar VOR einem Mermaid-Pfeil (derselben Zeichenfolge `-->`)
//     innerhalb eines mehrzeiligen Code-Blocks (dreifacher Backtick, von
//     backtickSpanPattern nicht erfasst) kann den non-greedy Abschluss
//     vorzeitig binden ("Fence-Blindheit");
//   - ein Zitat der Kommentar-Syntax, dessen Backtick-Paar einen
//     Zeilenumbruch ueberschreitet ("zeilenuebergreifendes Zitat"), bleibt
//     unmaskiert und die Regel kann bis zum naechsten echten Gegenstueck
//     ausserhalb des Zitats Inhalt loeschen;
//   - ein Backtick-LAUF der Laenge zwei oder mehr um ein Zitat der
//     Kommentar-Syntax (z. B. "``<!--``", "Backtick-Lauf") faellt aus der
//     Paarungslogik von backtickSpanPattern (sie paart einzelne Backticks von
//     links) und wird nicht als eine zusammenhaengende Spanne erkannt;
//   - zwei einzelne, freistehende Backticks um eine echte Kommentar-Hilfe
//     ("zwei freistehende Backticks", nicht nur einer, siehe die
//     Wohlgeformtheits-Probe oben) machen die Zeile fuer die Paritaets-Probe
//     wieder gerade und die Hilfe ueberlebt.
//
// Jede dieser Formen ist ein GEGENBEISPIEL gegen Vollstaendigkeit, kein
// Katalog, den ein kuenftiger Fund nur noch ergaenzt. Kein Gate dieses Repos
// bewertet, ob eine weitere Form existiert.
//
// Was diese Regel gegen den heutigen Vorlagen-Satz traegt, ist nicht die
// Vollstaendigkeit der Naeherung, sondern eine GEMESSENE Abwesenheit EINZELNER
// der vier oben genannten Formen — keine der drei folgenden Proben deckt mehr
// als eine Form, und fuer "zwei freistehende Backticks" gibt es hier gar
// keine Probe: die Form ist per Konstruktion gerade-paarig und faellt aus
// jeder Paritaets-Pruefung heraus.
//
//	T=.harness/baseline/v6.18.1/templates
//	grep -rn '``' "$T" --include='*.md' | grep -e '<!--' -e '\-\->'          # leer -- "Backtick-Lauf"
//	grep -rn '``' internal/emit/templates/ | grep -e '<!--' -e '\-\->'       # leer -- dieselbe Form, zweiter Baum
//	find "$T" -name '*.md' -print0 | xargs -0 awk \
//	  '{ c=gsub(/`/,"`"); if (c%2==1 && ($0 ~ /<!--/ || $0 ~ /-->/)) print FILENAME":"FNR }'  # leer -- "zeilenuebergreifendes Zitat", nur auf Zeilen mit ungerader Backtick-Zahl
//
// Kein Erwartungswert — jede Zeile wandert mit dem Vorlagen-Satz; tragend ist
// allein, dass sie heute leer sind. Fuer "Fence-Blindheit" gibt es in diesem
// Block KEINE Probe — die Eigenschaft haengt heute an einer von Hand
// geprueften Reihenfolge, nicht an einem Kommando. **Diese drei Proben gelten
// fuer den Satz, gegen den sie gefahren wurden, und fuer keinen anderen: JEDER
// Re-Baseline (MR-008 tauscht `$T` vollstaendig gegen einen fremden Text) muss
// sie gegen den NEUEN Satz erneut fahren — sie sind eine NOTWENDIGE, keine
// hinreichende Bedingung dafuer, dass die Regel dem neuen Satz gegenueber
// sicher ist.** Ein
// nicht-leeres Ergebnis heisst nicht zwingend Datenverlust — es heisst, dass
// eine der oben genannten Formen jetzt vorkommt und von Hand geprueft werden
// muss.
//
// Rot faerbt eine verlorene Wirkung TestStripCommentHints (die pure Funktion,
// inklusive beider Ausnahmen) und
// TestTemplates_KeineKommentarHilfenImEmittiertenSatz (die Verdrahtung in
// planTemplates UND RootReadme, gegen die courseSet()-Fixture — der reale
// vendored Satz liegt unter .harness/, das der Docker-Build-Kontext
// ausschliesst). Ob die Regel den REALEN Vorlagen-Satz erreicht, misst kein
// Gate: `make smoke` prueft in seinem einzigen Inhalts-Schritt ein
// emittiertes `docs-check` mit `modules: [links, anchors]` — das sieht
// Link-Ziele, keinen Kommentar-Inhalt, und bliebe gruen, auch wenn diese
// Funktion gar nicht verdrahtet waere. `test/courseset-fixture.bats` haelt
// nur den Dateibestand und die Platzhalter-Pfad-Form der Fixture gegen den
// realen Satz, ebenfalls keine Kommentare. Die reale Wirkung ist damit eine
// gate-unsichtbare Eigenschaft dieser Funktion, keine Zusage, die ein Sensor
// dieses Repos traegt.
func StripCommentHints(s string) string {
	masked, placeholders := maskQuotedCommentSyntax(s)
	comment := regexp.MustCompile(commentHintPattern)
	locs := comment.FindAllStringIndex(masked, -1)
	if locs == nil {
		return s
	}
	var b strings.Builder
	last := 0
	for _, loc := range locs {
		start, end := loc[0], loc[1]
		b.WriteString(masked[last:start])
		m := masked[start:end]
		if dcheckIgnoreMarkerPattern.MatchString(m) {
			b.WriteString(m) // Ausnahme: der Marker bleibt stehen
		}
		last = end
	}
	b.WriteString(masked[last:])
	return unmaskQuotedCommentSyntax(b.String(), placeholders)
}
