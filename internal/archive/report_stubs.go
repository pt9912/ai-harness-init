package archive

import (
	"errors"
	"fmt"
	"net/url"
	"os"
	"path"
	"path/filepath"
	"slices"
	"sort"
	"strings"

	"github.com/yuin/goldmark"
	"github.com/yuin/goldmark/ast"
	"github.com/yuin/goldmark/extension"
	"github.com/yuin/goldmark/text"
	"github.com/yuin/goldmark/util"
)

type reportStubPlan struct {
	vorlage  string
	behalten map[string]bool
	alt      bool
}

func planeReportStubs(root, vorlagen string, b Bestand, dateien []string) (reportStubPlan, error) {
	plan := reportStubPlan{
		vorlage:  filepath.Join(vorlagen, "..", "..", "reviews", stubVorlageReport),
		behalten: make(map[string]bool, len(b.Reviews)),
	}
	if len(b.Reviews) == 0 {
		return plan, nil
	}
	suchraum := Suchraum(dateien)
	for _, report := range b.Reviews {
		if _, ok := slices.BinarySearch(suchraum, report); !ok {
			return plan, fmt.Errorf("%s fehlt im Git-Index. Vor der Archivierung versionieren", report)
		}
	}
	var err error
	plan.vorlage, plan.alt, err = reportVorlage(root, vorlagen, plan.vorlage)
	if err != nil {
		return plan, err
	}
	if plan.alt {
		for _, report := range b.Reviews {
			plan.behalten[report] = true
		}
		return plan, nil
	}
	return plan, sammleBleibendeReportLinks(root, b, suchraum, plan.behalten)
}

func reportVorlage(root, vorlagen, kursVorlage string) (string, bool, error) {
	_, err := os.Stat(kursVorlage)
	if err == nil {
		return kursVorlage, false, nil
	}
	if !errors.Is(err, os.ErrNotExist) {
		return kursVorlage, false, fmt.Errorf("%s prüfen: %w", kursVorlage, err)
	}
	if !alteReportBaseline(vorlagen) {
		return kursVorlage, false, nil
	}
	alt := planningVorlagePfad(root, stubVorlageReport)
	_, err = os.Stat(alt)
	if errors.Is(err, os.ErrNotExist) {
		return alt, false, nil
	}
	if err != nil {
		return alt, false, fmt.Errorf("%s prüfen: %w", alt, err)
	}
	return alt, true, nil
}

func sammleBleibendeReportLinks(root string, b Bestand, suchraum []string, behalten map[string]bool) error {
	archiviert := make(map[string]bool)
	for _, p := range b.Verschwindend() {
		archiviert[p] = true
	}
	reports := make(map[string]bool, len(b.Reviews))
	for _, p := range b.Reviews {
		reports[p] = true
		archiviert[p] = true
	}
	markdown := goldmark.New(goldmark.WithExtensions(extension.Table))
	for _, datei := range suchraum {
		if archiviert[datei] || !strings.EqualFold(path.Ext(datei), ".md") {
			continue
		}
		inhalt, ok, err := lies(root, datei)
		if err != nil {
			return err
		}
		if !ok {
			continue
		}
		doc := markdown.Parser().Parse(text.NewReader([]byte(inhalt)))
		if err := markiereReportLinks(doc, datei, reports, behalten); err != nil {
			return err
		}
		if len(behalten) == len(reports) {
			break
		}
	}
	return nil
}

func markiereReportLinks(doc ast.Node, datei string, reports, behalten map[string]bool) error {
	return ast.Walk(doc, func(n ast.Node, entering bool) (ast.WalkStatus, error) {
		if link, ok := n.(*ast.Link); entering && ok {
			ziel := lokalesReportLinkziel(datei, link.Destination)
			if reports[ziel] {
				behalten[ziel] = true
			}
		}
		return ast.WalkContinue, nil
	})
}

// Für ältere Baselines trägt die im Ziel vorhandene Adopter-Vorlage die Report-Stub-Form.
func alteReportBaseline(vorlagen string) bool {
	tag := filepath.Base(filepath.Join(vorlagen, "..", "..", "..", ".."))
	var major, minor int
	n, _ := fmt.Sscanf(tag, "v%d.%d", &major, &minor)
	return n == 2 && (major < 7 || major == 7 && minor < 2)
}

func lokalesReportLinkziel(datei string, adresse []byte) string {
	ziel, err := url.Parse(string(util.URLEscape(adresse, true)))
	if err != nil || ziel.IsAbs() || ziel.Host != "" || ziel.Path == "" {
		return ""
	}
	if strings.HasPrefix(ziel.Path, "/") {
		return strings.TrimPrefix(path.Clean(ziel.Path), "/")
	}
	return path.Join(path.Dir(datei), ziel.Path)
}

type reportAbschluss struct {
	welle  string
	slices map[string]string
}

func reportAbschluesse(root string, b Bestand, plan reportStubPlan, umzuege []Umzug) (reportAbschluss, error) {
	abschluss := reportAbschluss{welle: WelleDatum(""), slices: make(map[string]string)}
	if plan.alt || len(plan.behalten) == 0 {
		return abschluss, nil
	}
	if b.Ergebnis != "" {
		inhalt, _, err := lies(root, b.Ergebnis)
		if err != nil {
			return abschluss, err
		}
		abschluss.welle = WelleDatum(inhalt)
	}
	for _, u := range umzuege {
		if kennung := SliceNummer(path.Base(u.Alt)); kennung != "" {
			inhalt, _, err := lies(root, u.Neu)
			if err != nil {
				return abschluss, err
			}
			abschluss.slices[kennung] = GeschlossenDatum(inhalt, "")
		}
	}
	return abschluss, nil
}

func (a reportAbschluss) fuerReview(review string, alleKennungen []string) (string, string) {
	var kennungen []string
	var datum string
	for kennung, geschlossen := range a.slices {
		if ReviewTrifft(path.Base(review), kennung, alleKennungen...) {
			kennungen = append(kennungen, "slice-"+kennung)
			if geschlossen > datum {
				datum = geschlossen
			}
		}
	}
	if datum == "" {
		datum = a.welle
	}
	if len(kennungen) == 0 {
		return leerwert, datum
	}
	sort.Strings(kennungen)
	return strings.Join(kennungen, ", "), datum
}
