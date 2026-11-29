# ADR-0118: Die zweite Wellen-Fassung an den `waves`-Glob-Zeilen baut über den d-check-Pin — Weg a: Folge-Slice auf dem Pin-Bump, die Skalar-Spec der Werkzeug-Fassung stundet die Config-Zeilen

**Status:** Accepted

**Datum:** 2026-11-29

**Autor:** Architect (ai-harness-init-Team, pt9912)

**Bezug:**
[ADR-0117](0117-die-wellen-kennungs-fassung-kehrt-zur-baseline-fassung-wave-zurueck.md)
Festlegung 3 (die Dogfood-Glob-Zeilen tragen beide Fassungen — der gebundene
Gegenstand, dessen Config-Hälfte hier gestundet wird), Festlegungen 1 und 2
(`wave-`-Neuvergabe, `welle-`-Bestand), Festlegung 4 (die emittierte Ebene,
die dieser ADR nicht anfasst),
[`MR-096`](../../../harness/conventions.md#mr-096--die-emittierte-planning-konfig-aktiviert-die-waves-fähigkeit-am-dogfood-tragen-die-glob-zeilen-die-bestandsform)
(der Eintrag, der die Bestandsform an den Glob-Zeilen trägt — der
Retirement-Gegenstand dieser ADR),
[`MR-010`](../../../harness/conventions.md#mr-010--d-check-gate-fragment-tool-generiert)
(die d-check-Pin-Achse; das Bump-Muster trägt der Vorgänger
[`MR-080`](../../../harness/conventions.md#mr-080--d-check-pin-v0820-targetsauthority-nimmt-eine-liste),
der dieselbe Weg-Form für eine Werkzeug-Fähigkeit fuhr),
[`MR-059`](../../../harness/conventions.md#mr-059--jede-kennungs-erkennung-trägt-die-zugelassenen-formen-die-fundliste-steht-im-vorgang)
(die Kennungs-Form-Seite des zweiten Zugs),
[`LH-QA-01`](../../../spec/lastenheft.md#lh-qa-01--keine-halluzinierten-gates-f4-f5-f6)
(die Config-Zeilen baut nur, was das Werkzeug liest — der Blocker ist diese
Regel, nicht ihre Umgehung),
[`MR-072`](../../../harness/conventions.md#mr-072--ein-review-report-bekommt-beim-archivieren-einen-stub-entgegen-dem-wortlaut-der-ziel-form)
(die Form-Frage der Festlegung 6, geprüft am Ablage-Baum)

**Schärft:**
[`MR-096`](../../../harness/conventions.md#mr-096--die-emittierte-planning-konfig-aktiviert-die-waves-fähigkeit-am-dogfood-tragen-die-glob-zeilen-die-bestandsform)
(Projekt-ADR ohne Spec-Stratum — der Schärfungs-Gegenstand sind die zwei
Glob-Zeilen des Eintrags: ihre Form wird hier als werkzeuggebunden deklariert,
ihr zweiter Eintrag als Pin-geborgen an den Folge-Slice gebunden).

---

## Kontext

Der Dogfood trägt die Wellen-Klasse in zwei Fassungen
([ADR-0117](0117-die-wellen-kennungs-fassung-kehrt-zur-baseline-fassung-wave-zurueck.md):
`welle-` Bestand, `wave-` Neuvergabe). Die Festlegung 3 jenes ADRs bindet die
Dogfood-Glob-Zeilen, beide Fassungen je eigenem Eintrag zu tragen — und der
Implementer-Lauf von
[`slice-wave-kennungs-mechanik-v1`](../../../docs/plan/planning/in-progress/slice-wave-kennungs-mechanik-v1.md)
fand die Werkzeug-Grenze, die diesen Zug nicht baut: der gepinnte d-check liest
`planning.waves.glob` und `results-glob` je als **Skalar** (`d-check --manual
planning` §W1: je Block genau ein Wert je Zeile, `mode: one | many`). Gemessen
am realen Binary (`.harness/state/bin/d-check`), Sondierungs-Konfigurationen
neben dem git-Baum, `modules: [planning]` plus dem `planning`-Block des Ist:

```sh
# 1. Die Bestandsform trägt (der grüne Ist, Referenz):
.harness/state/bin/d-check --enable planning; echo EXIT=$?
# d-check: 3153 Datei(en) geprüft, 0 Befund(e)   EXIT=0

# 2. Listen-Form an `glob` (je Fassung eine Zeile):
.harness/state/bin/d-check --config <cfg> --enable planning; echo EXIT=$?
# d-check: error: … yaml: unmarshal errors:
#   line 9: cannot unmarshal !!seq into string     EXIT=2

# 3. Ein zweiter `waves:`-Block unter `planning:` (je Fassung ein Block):
.harness/state/bin/d-check --config <cfg> --enable planning; echo EXIT=$?
# d-check: error: … yaml: unmarshal errors:
#   line 11: mapping key "waves" already defined at line 6   EXIT=2
```

Die Zahl der Zeile 1 ist kein Erwartungswert
([`MR-025`](../../../harness/conventions.md#mr-025--eine-zahl-im-text-steht-neben-dem-kommando-das-sie-liefert)
Setzung 2) — sie wandert mit dem Lifecycle.

Dazu die zweite Spec-Lage, je `--manual planning` §W2/§W3/§W4:
**die Kennungs-Extraction der `waves`-Fähigkeit liest die Kennung als
„literales Glob-Präfix plus die unmittelbar folgende Ziffernfolge"** — an allen
drei Stellen (W2 Datei-Menge, W3 Prosa-Menge unter `mode: many`, W4
Register-Tabellen). Die Namens-Fassung der Neuvergabe
([ADR-0117](0117-die-wellen-kennungs-fassung-kehrt-zur-baseline-fassung-wave-zurueck.md)
Festlegung 1, `wave-<name>` nach
[`MR-057`](../../../harness/conventions.md#mr-057--die-kennungs-form-für-neue-slices-und-wellen-ist-der-name-nicht-die-nummer))
liest die Fähigkeit damit nicht zuordnen; die Grenze ist benannt und geprüft
([`harness/sensors/docs-check.md`](../../../harness/sensors/docs-check.md)
§Grenze, Modul planning — nur die Datei-ohne-Zeiger-Richtung bleibt stumm, ein
Zeiger ohne Datei färbt über das Modul `links`). Der Implementer-Lauf trug den
Config-Blocker je `.d-check.yml`-Kommentar (GRENZE Träger-Form) und je Plan §4
(Rückführung-Fall, Sondierung) in die Übergabe; der Rest des
[`MR-096`](../../../harness/conventions.md#mr-096--die-emittierte-planning-konfig-aktiviert-die-waves-fähigkeit-am-dogfood-tragen-die-glob-zeilen-die-bestandsform)-Gegenstands
ist gebaut.

## Entscheidung

Wir wählen: **Die zweite Fassung an den `waves`-Glob-Zeilen baut über einen
d-check-Pin-Bump als Folge-Slice; bis dahin tragen die Config-Zeilen die
Bestandsform ausdrücklich — die Stundung ist dokumentiert, der gebundene
Gegenstand der Festlegung 3 von
[ADR-0117](0117-die-wellen-kennungs-fassung-kehrt-zur-baseline-fassung-wave-zurueck.md)
bleibt, supersedet wird nichts.** Sieben Festlegungen:

**1. Der Weg ist der Pin-Bump.** Der Config-Zug der zweiten Fassung braucht eine
Werkzeug-Fassung, die die Listen-Form an `glob`/`results-glob` liest (je Fassung
ein eigener Eintrag, keine Alternation — der Retirement je Fassung einzeln, der
Form-Grund der Festlegung 3). Diese Fassung trägt der gepinnte Stand heute nicht
(Messung 2). Der Weg ist derselbe Mechanismus, der die vorangegangenen
Werkzeug-Fähigkeiten fuhr — als engster Vorgänger
[`MR-080`](../../../harness/conventions.md#mr-080--d-check-pin-v0820-targetsauthority-nimmt-eine-liste)
(`targets.authority` nimmt eine Liste), daneben
[`MR-073`](../../../harness/conventions.md#mr-073--d-check-pin-v0790-links-lookahead-und-referenz-definitionen-standardmäßig-aktiv),
[`MR-079`](../../../harness/conventions.md#mr-079--d-check-pin-v0810-vcs-bricht-über-leerer-range-ab),
[`MR-082`](../../../harness/conventions.md#mr-082--d-check-pin-v0830-targetsauthority-disjoint-verfügbar-aktiv-nur-im-emittierten-ziel),
[`MR-084`](../../../harness/conventions.md#mr-084--d-check-pin-v0840-multi-arch-index-prüfverhalten-unverändert)
— je Bump die
[`MR-010`](../../../harness/conventions.md#mr-010--d-check-gate-fragment-tool-generiert)-Form
an denselben Pin-Stellen: `d-check.mk` (`DCHECK_IMAGE`/`DCHECK_DIGEST`) und
`internal/emit/emit.go` (emittierter Default-Pin).

**2. Ein zweiter `waves:`-Block entfällt — gemessen, nicht nur abgeschätzt.**
Die Werkzeug-Spec führt `planning.waves` als **ein** Mapping je Modul-Konfig;
ein zweiter gleichnamiger Key bricht den Lauf vor dem ersten Befund (Messung 3,
`mapping key "waves" already defined`). Der Weg entfällt an der Werkzeug-Spec
selbst, und selbst eine legale Fassung eines künftigen Werkzeug-Standes brächte
keine zweite Fassung weiter: die Alternation innerhalb eines Eintrags bleibt
verboten
([ADR-0117](0117-die-wellen-kennungs-fassung-kehrt-zur-baseline-fassung-wave-zurueck.md)
Festlegung 3, der Retirement-Grund), und die Kennungs-Blockade der
Festlegung 5 bliebe dieselbe.

**3. Die Bestandsform je Zeile als Dauerzustand wäre ein stiller Widerspruch
gegen die Festlegung 3 — verworfen.** Zwei Fassungen des Weges stehen gegen
ihn: die Blocker-Doku still stehen lassen (kein Folgezug), oder die Festlegung 3
superseden. Für die erste liegt der Deckel falsch herum:
[`LH-QA-01`](../../../spec/lastenheft.md#lh-qa-01--keine-halluzinierten-gates-f4-f5-f6)
verbietet eine Umgehung, nicht ein dokumentiertes Ausbleiben — aber die
Bijektion der `waves`-Fähigkeit bliebe für die Neuvergabe-Fassung dauerhaft
außerhalb des Doku-Gate-Satzes, die gesamte künftige Welle-Klasse ungeächtert.
Für die zweite fehlt die Evidenz: die Messung zeigt eine **bautbare**
Werkzeug-Fähigkeit im Pin-Mechanismus (Festlegung 1), nicht die Entbehrlichkeit
der Festlegung. Die Stundung ist damit ein befristeter Zustand mit
dokumentiertem Träger — der Blocker-Kommentar am Block und Plan §4 —, keine
Ausnahme ohne Ende.

**4. Die bautbaren Züge des Kennungs-Slices gelten; die Stundung trägt sie
nicht weg.** Aus der Übergabe
([`slice-wave-kennungs-mechanik-v1`](../../../docs/plan/planning/in-progress/slice-wave-kennungs-mechanik-v1.md)):
der `exempt-paths`-Zug trägt `done/wave-*.md` neben `done/welle-*.md`
(Stubs-Aussnahme, je Fassung ein eigener Eintrag — Retirement je Form); die
Ablage-Werkzeuge erkennen die Baseline-Fassung neben dem Bestand (`kennungRE`
trägt `welle-` neben `slice`/`wave`, `archive_welle` nimmt die Kennung je Form
an); die Fall-Anlage trägt je Form und je Gegenprobe
([`MR-071`](../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand)/
[`MR-090`](../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit)).
Die zwei Glob-Zeilen (`glob`, `results-glob`) sind der einzige geblockte Rest;
der Konsequenzen-Absatz nennt ihre Form.

**5. Der Rest baut als Folge-Slice auf dem Pin; die Kennungs-Form an dessen
zweiter Fähigkeit.** Kennung durch den Planner, Vorschlag der Form:
`slice-dcheck-waves-glob-liste` (Namens-Form nach
[`MR-057`](../../../harness/conventions.md#mr-057--die-kennungs-form-für-neue-slices-und-wellen-ist-der-name-nicht-die-nummer)).
Zwei Züge je Festlegung:

- **Zug 1 — die Listen-Form je Glob-Zeile:** der Pin-Bump (Festlegung 1), die
  `.d-check.yml`-Glob-Zeilen je Form (`welle-` bleibt, `wave-` kommt — Plan LP
  (a)) samt `test/waves-modul-wiring.bats` je Fall je Form je
  [`MR-071`](../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand)/
  [`MR-090`](../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit)-Anlage.
  Der Auslöser ist ein d-check-Release, das die Listen-Form liest. **Die
  emittierte Ebene baut an diesem Zug nichts nach:** sie trägt die
  Baseline-Fassung allein
  ([ADR-0117](0117-die-wellen-kennungs-fassung-kehrt-zur-baseline-fassung-wave-zurueck.md)
  Festlegung 4) und braucht am frischen Ziel nie die zweite Form — der
  `internal/emit/templates/d-check.yml`-Block bleibt unverändert.
- **Zug 2 — der Kennungs-Form-Ausweg der Namens-Fassung:** Erst wenn ein
  Release die Slug-Fassung in der Kennungs-Extraction trägt (W2/W3/W4 nach
  [`MR-059`](../../../harness/conventions.md#mr-059--jede-kennungs-erkennung-trägt-die-zugelassenen-formen-die-fundliste-steht-im-vorgang)),
  ist die Bijektion der Fähigkeit für die Namens-Fassung voll. Bis dahin bleibt
  die
  [`Grenze`](../../../harness/sensors/docs-check.md) benannt, nicht geschlossen —
  kein Wächter behauptet die Namens-Fassung. Zug 1 baut auch ohne Zug 2: die
  Festlegung-3-Zeilen tragen dann die Form, die
  [ADR-0117](0117-die-wellen-kennungs-fassung-kehrt-zur-baseline-fassung-wave-zurueck.md)
  bindet, und die Grenze bleibt dokumentiert; kein Bump-Zug bleibt an einen
  Kennungs-Fähigkeits-Umfang gebunden, den die Zeilen nicht tragen.

**6. Die [`MR-072`](../../../harness/conventions.md#mr-072--ein-review-report-bekommt-beim-archivieren-einen-stub-entgegen-dem-wortlaut-der-ziel-form)-Form-Frage
greift an keinem Ablage-Baum der Entscheidung — akzeptiertes Negativ.**
[`MR-072`](../../../harness/conventions.md#mr-072--ein-review-report-bekommt-beim-archivieren-einen-stub-entgegen-dem-wortlaut-der-ziel-form)
setzt Review-Report-Stubs an ihrem unveränderten Pfad `docs/reviews/` — ein
Baum, den die `waves`-Fähigkeit nicht liest (`waves.dir` ist
`docs/plan/planning`, nicht rekursiv). Der Welle-Plan-Stub wandert nach
`done/<wave-id>/` — ebenfalls nicht flach, ebenso unsichtbar für den
`dir`-Listing-Zug (W2); die Kennung im Stub bleibt Adresse je
[ADR-0117](0117-die-wellen-kennungs-fassung-kehrt-zur-baseline-fassung-wave-zurueck.md)
Festlegung 2. Keine Konventions-Zelle ändert sich, kein Eintrag folgt; die
Prüfung steht hier statt an einer Konvention, weil der Befund eine einzelne
Lage trägt und nicht wiederkehrt.

**7. Die Spec trägt keine Zeile des ADRs — `—`, mit Begründung.** Die
d-check-Pin-Fähigkeit lebt an den Pin-Stellen der Festlegung 1 und ihrer
MR-Achse ([`MR-010`](../../../harness/conventions.md#mr-010--d-check-gate-fragment-tool-generiert),
Bump-Form je
[`MR-080`](../../../harness/conventions.md#mr-080--d-check-pin-v0820-targetsauthority-nimmt-eine-liste));
die Spezifikation nennt den d-check nur als Werkzeug-Pflicht des
`environment-check` (`SPEC-099` mit der Anwesenheits-Ausnahme
`probe_dcheck_ablage` in
[`spec/spezifikation.md`](../../../spec/spezifikation.md)), sie spricht die
Config-Form der Doku-Gate-Konfiguration nicht an — nichts, was der ADR schärft
oder widerspricht. Die `waves`-Glob-Form bleibt Adaptions-Ebene
([`MR-096`](../../../harness/conventions.md#mr-096--die-emittierte-planning-konfig-aktiviert-die-waves-fähigkeit-am-dogfood-tragen-die-glob-zeilen-die-bestandsform),
Fork-Form).

## Verglichene Alternativen

| Option | Pro | Contra |
|---|---|---|
| **A — Pin-Bump als Folge-Slice (gewählt)** | kleinster Zusatzaufwand, der die Festlegung 3 baut: derselbe Pin-Mechanismus wie [`MR-080`](../../../harness/conventions.md#mr-080--d-check-pin-v0820-targetsauthority-nimmt-eine-liste), die Blocker-Doku bleibt Träger der Stundung, die Zeilen bauen mit Zug 1 auch ohne Zug 2 | der Zwischen-Zustand trägt die zweite Fassung an den Zeilen nicht — die `waves`-Bijektion bleibt an der Grenze; der Folge-Slice-Auslöser ist ein Release-Satz, nicht ein Fähigkeits-Report |
| B — zweiter `waves:`-Block je Fassung | je Fassung ein eigener Block, kein Werkzeug-Zug | untauglich, **gemessen** (Kontext-Messung 3, Exit 2); die Schema-Form trägt je Modul-Konfig genau ein `waves`-Mapping, und selbst bei Legalausgabe bliebe die Kennungs-Blockade des Zug 2 dieselbe |
| C — Bestandsform je Zeile als Dauerzustand | null Zusatzaufwand, der grüne Ist bleibt unverändert | verworfen je Festlegung 3 — die Bijektion für die Neuvergabe-Fassung bliebe dauerhaft außerhalb des Gate-Satzes; ein Supersedes der Festlegung 3 trägt keine eigene Evidenz (die bautbare Pin-Fähigkeit ist nachweisbar), und die falsch herum liegende [`LH-QA-01`](../../../spec/lastenheft.md#lh-qa-01--keine-halluzinierten-gates-f4-f5-f6)-Lage trug die Festlegung 3 nicht |

## Konsequenzen

- Positiv: Der geblockte Rest hängt an einem Folge-Slice mit benanntem
  Auslöser, nicht am Dauerzustand — die Festlegung 3 von
  [ADR-0117](0117-die-wellen-kennungs-fassung-kehrt-zur-baseline-fassung-wave-zurueck.md)
  bleibt gebunden, der Pin-Mechanismus ist der nachweisbare Weg (Festlegung 1).
- Positiv: Der Implementer-Lauf schließt seine Bauten ohne Blocker-Fehler —
  die drei Züge der Festlegung 4 sind je ihrer
  [ADR-0117](0117-die-wellen-kennungs-fassung-kehrt-zur-baseline-fassung-wave-zurueck.md)-Festlegung
  gebaut und je Wächter geprüft.
- Negativ: Bis zum Zug 1 tragen die zwei Glob-Zeilen die Bestandsform allein;
  die zweite Fassung bleibt an der
  [`Grenze`](../../../harness/sensors/docs-check.md) der `waves`-Fähigkeit
  dokumentiert — der Zustand ist je `.d-check.yml`-Kommentar und Plan §4
  benannt, kein stiller.
- Negativ: Die Namens-Fassung bleibt für die `waves`-Bijektion unsichtbar, bis
  der Zug 2 fällt — ein `wave-<name>`-Zeiger ohne flache Datei färbt über das
  Modul `links`, die Datei-ohne-Zeiger-Richtung schweigt; die Grenze ist
  dieselbe, die der
  [`MR-096`](../../../harness/conventions.md#mr-096--die-emittierte-planning-konfig-aktiviert-die-waves-fähigkeit-am-dogfood-tragen-die-glob-zeilen-die-bestandsform)-Eintrag
  schon trägt.

## Fitness Function

**Lücke, mit Grund:** kein Wächter hält heute die Form dieses ADRs — der
Blocker-Zustand (Skalar-Spec) ist gemessen, sein Rot liegt nicht am
Config-Baum, sondern an der Werkzeug-Fassung, die der Folge-Slice bringt: der
`waves-modul-wiring`-Wächter fällt, wenn die zweite Fassung an ihren Zeilen
abgezogen wird (Plan LP (a), je Fall je Form — der Rot entsteht im Zug 1).
Der Auslöser des Folge-Slices ist nicht maschinell lesbar: der Tag-Report der
Nacht-Regel meldet den Release-Stand, nicht die Fähigkeit der Fassung —
benannte Lücke; ihr Träger ist der Lauf des Folge-Slices am realen Binary
(dieselbe Sondierungs-Form wie im Kontext). Vor dem Bau behauptet dieser ADR
keine Wächter-Existenz.

## Re-Evaluierungs-Trigger

Nicht permanent, drei beobachtbare Bedingungen, jede einzeln auslösend:

1. **Ein d-check-Release trägt die Listen-Form** an `planning.waves.glob`/
   `results-glob` — der Zug 1 des Folge-Slices beginnt (Pin-Bump, Glob-Zeilen
   je Form, Wächter je Fall je Form).
2. **Ein Release trägt die Slug-Fassung in der Kennungs-Extraction** (W2/W3/W4
   nach [`MR-059`](../../../harness/conventions.md#mr-059--jede-kennungs-erkennung-trägt-die-zugelassenen-formen-die-fundliste-steht-im-vorgang)) —
   der Zug 2 erweitert die Bijektion je Namens-Fassung; bis dahin bleibt die
   Grenze des
   [`MR-096`](../../../harness/conventions.md#mr-096--die-emittierte-planning-konfig-aktiviert-die-waves-fähigkeit-am-dogfood-tragen-die-glob-zeilen-die-bestandsform)-Eintrags
   benannt.
3. **Der `welle-`-Bestand endet** ([ADR-0117](0117-die-wellen-kennungs-fassung-kehrt-zur-baseline-fassung-wave-zurueck.md)
   Re-Evaluierungs-Trigger 2) — die Bestands-Einträge der Glob-Zeilen fallen
   je Fassung einzeln (der Form-Grund der Festlegung 3), dieselbe Zug-Form wie
   der Retirement im Zug 1.

## Geschichte

| Datum | Ereignis | Verweis |
|---|---|---|
| 2026-11-29 | **Accepted** | Architektur-Übergabe-Artefakt auf die Implementer-Übergabe (Blocker-Doku je `.d-check.yml`-Kommentar und Plan §4, Messungen am gepinnten Binary); Annahme im Architektur-Lauf je [ADR-0117](0117-die-wellen-kennungs-fassung-kehrt-zur-baseline-fassung-wave-zurueck.md)-Muster |
