package emit

import (
	"fmt"
	"regexp"
)

// TraegerMkPath ist der Zielort des Fragments des Traeger-Fetch: das
// Gate-Fragment-Verzeichnis des Ziels (ADR-0058 Festlegung 3, Muster MR-010). Das
// Praefix ist die Adresse, unter der der Root-Aggregator die Fragmente per Glob
// einbindet; nur dort fahren die `make`-Laeufe des Adopters es.
const TraegerMkPath = "harness/mk/traeger.mk"

// traegerMkSrc ist der eingebettete Quellpfad des Fragments (enforceFS).
const traegerMkSrc = "templates/enforce/traeger.mk"

var traegerReleaseTag = regexp.MustCompile(`^v[0-9]+\.[0-9]+\.[0-9]+(?:-[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)*)?(?:\+[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)*)?$`)
var traegerPinLine = regexp.MustCompile(`(?m)^TRAEGER_TAG \?= [^\r\n]+$`)

func traegerMkWithTag(content []byte, tag string) ([]byte, error) {
	if len(traegerPinLine.FindAllIndex(content, 2)) != 1 {
		return nil, fmt.Errorf("%s: genau eine TRAEGER_TAG-Zeile erwartet", traegerMkSrc)
	}
	return traegerPinLine.ReplaceAllLiteral(content, []byte("TRAEGER_TAG ?= "+tag)), nil
}

// traegerMkFile bildet das Fragment auf seinen Ziel-Relpfad ab — KONVERGENT wie die
// uebrige tool-eigene Infrastruktur (ADR-0007 Festlegung 3), UNBEDINGT wie das
// Fragment der Wellen-Archivierung: es behauptet nichts ueber einen Lauf. Gerade der
// frische Klon OHNE Traeger ist sein Fall — haette es den Zweig des Traegers geteilt,
// waere der Fetch genau dort nicht erreichbar, wo er die Grenze aus ADR-0022
// Festlegung 5(b) mit einem Kommando ueberwindbar machen soll (ADR-0058 Festlegung 5).
func traegerMkFile() enforceFile {
	return enforceFile{src: traegerMkSrc, dst: TraegerMkPath, mode: 0o644, class: Konvergent}
}

// TraegerFetchShPath ist der Ort des Transport-Skripts im emittierten Layout
// tools/harness/ (LH-FA-06, MR-005); das Fragment ruft genau diesen Pfad. Der
// Funktionskoerper des emittierten Skripts liegt byte-gleich neben dem der
// docker-losen Dogfood-Fassung (harness/tools/traeger-fetch-host.sh — derselbe
// Transport am Host-curl, kein gepinntes Bild); den Spiegel haelt
// test/traeger-fetch.bats.
const TraegerFetchShPath = "tools/harness/traeger-fetch.sh"

// traegerFetchShSrc ist der eingebettete Quellpfad des Skripts (enforceFS).
const traegerFetchShSrc = "templates/enforce/traeger-fetch.sh"

// traegerFetchShFile bildet das Skript auf seinen Ziel-Relpfad ab — KONVERGENT,
// 0755 wie jedes ausfuehrbare Werkzeug (carrierMode-Klasse): ein Traeger-Fetch, der
// nicht starten kann, ist keiner.
func traegerFetchShFile() enforceFile {
	return enforceFile{src: traegerFetchShSrc, dst: TraegerFetchShPath, mode: 0o755, class: Konvergent}
}
