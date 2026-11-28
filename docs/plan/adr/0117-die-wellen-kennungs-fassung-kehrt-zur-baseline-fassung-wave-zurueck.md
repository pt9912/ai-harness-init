# ADR-0117: Die Wellen-Kennungs-Fassung kehrt zur Baseline-Fassung `wave-` zurück — neu vergebene Wellen-Kennungen tragen `wave-`, der `welle-`-Bestand behält seine Fassung in seinen Ablagen

**Status:** Accepted

**Datum:** 2026-11-28

**Autor:** Architect (ai-harness-init-Team, pt9912)

**Bezug:**
[`MR-057`](../../../harness/conventions.md#mr-057--die-kennungs-form-für-neue-slices-und-wellen-ist-der-name-nicht-die-nummer)
(die Deklaration der Namens-Form, die dieser ADR fortbindet — sein Setzung-2-Cutoff ist
derselbe, den die Festlegung 2 hier für die Präfix-Fassung fährt),
[`MR-059`](../../../harness/conventions.md#mr-059--jede-kennungs-erkennung-trägt-die-zugelassenen-formen-die-fundliste-steht-im-vorgang)
(die Erkennungs-Seite: die freie Slug-Fassung deckt `wave-<name>`, die Nummernform
`welle-<NN>` bleibt Bestand; die Fundliste steht im Vorgang, nicht hier),
[`MR-058`](../../../harness/conventions.md#mr-058--eine-messung-die-ihr-eigener-vorgang-bewegt-wird-nach-dem-vorgang-genommen)
(die Bestands-Zahl der Berichtigung ist nach dem Schreib-Vorgang genommen),
[`LH-FA-02`](../../../spec/lastenheft.md#lh-fa-02--zweiklassige-template-ablage-f3)
(die emittierte Vorlage trägt die Baseline-Fassung bereits — Festlegung 4 ist die
bestätigende Hälfte),
[ADR-0033](0033-wellen-archivierung-als-unterkommando.md) (die Archiv-Ablage
`done/<wave-id>/archive.zip` — der Kennung ist Adresse),
[ADR-0041](0041-wellenloser-altbestand-geht-in-ein-sammel-archiv.md) (das Sammel-Archiv
`done/altbestand/archive.zip` als committete, byte-feste Ablage),
[ADR-0112](0112-umzugs-stub-traegt-die-referenzen-die-der-nachzug-nicht-erreicht.md)
(die Kennung bleibt Adresse — ein Rename der Bestands-Ablagen zieht die Referenzen nicht nach),
[ADR-0030](0030-eingefrorene-adresse-auf-den-planning-lifecycle.md) (die eingefrorene
Adresse auf den Planning-Lifecycle — der Move unter eingefrorenen Artefakten),
[`AGENTS.md`](../../../AGENTS.md) §3.7 (Cutoff — der Bestand ist kein Arbeitsauftrag;
Herkunfts-Anker), §3.11 (eine Adresse, die der Prozess bewegt, steht nicht in einem
einfrierenden Artefakt — hier umgekehrt: der Bestand bewegt sich nicht, seine Adresse bleibt),
Baseline `grundlagen-source-precedence.md`
(`.harness/baseline/v7.0.0/regelwerk/`) §Vergabe
(*„Welche Form gilt, deklariert das Repo — in `harness/conventions.md`"* — der
Deklarations-Mechanismus, an den dieser ADR zurückweist)

**Schärft:** [`MR-057`](../../../harness/conventions.md#mr-057--die-kennungs-form-für-neue-slices-und-wellen-ist-der-name-nicht-die-nummer)
(Projekt-ADR ohne Spec-Stratum — der Schärfungs-Gegenstand ist der Adaptions-Eintrag, dessen
Form-Beispiele und Bestands-Kommando auf die Präfix-Frage hier gesetzt werden). Der Eintrag
selbst bleibt von der Schärfung berührt, nicht aufgelöst: Seine Namens-Form (Setzung 1 und 3)
gilt fort, seine Cutoff-Logik (Setzung 2) ist der Träger der Festlegung 2.

---

## Kontext

Der Dogfood trägt die Welle-Klasse in einer Fassung (`welle-`), die der adoptierte
Baseline-Stand v7.0.0 nicht führt: Das Regelwerk verankert `seit wave-<Kennung>` — die
Beleg-Messung steht unter Festlegung 1 —, und die Vorlagen nennen die Welle-Dateien
`wave-<Kennung>.md` beziehungsweise `done/<wave-id>/archive.zip` (Baseline-Template
`wave-results.template.md`, `wave.template.md`). Der Doppelbestand ist gemessen:

```sh
ls docs/plan/planning/welle-*.md docs/plan/planning/done/welle-*.md | wc -l   # 47
ls docs/plan/planning/wave-*.md docs/plan/planning/done/wave-*.md 2>/dev/null \
  | wc -l                                                                     # 0
grep -ro 'wave-' .harness/baseline/v7.0.0/regelwerk/ | wc -l                  # 41
grep -ro 'welle-' .harness/baseline/v7.0.0/regelwerk/ | wc -l                 # 1
```

Alle vier Zahlen sind **keine Erwartungswerte**
([`MR-025`](../../../harness/conventions.md#mr-025--eine-zahl-im-text-steht-neben-dem-kommando-das-sie-liefert)
Setzung 2) — die ersten beiden wandern mit dem Lifecycle, die letzten beiden mit dem
Baseline-Tag. Die vierte ist die ehrliche Hälfte: auch der vendored Baum trägt ein Einzels
`welle-` (ein Vorkommen in einem Zitat); die Regel-Form der Baseline ist aber `wave-`,
in 41 Vorkommen gegen jenem einen.

[`MR-057`](../../../harness/conventions.md#mr-057--die-kennungs-form-für-neue-slices-und-wellen-ist-der-name-nicht-die-nummer)
deklariert, dass jede neu vergebene Slice- und Welle-Kennung ein **Name** ist — und schweigt
zur Präfix-Fassung. Faktisch sind bisher alle Welle-Kennungen dieses Repos mit `welle-`
vergeben worden; die emittierte Vorlage dagegen trägt die Baseline-Fassung
(`internal/emit/templates/d-check.yml`: `glob: 'wave-*.md'`,
`results-glob: 'wave-*-results.md'`, Regel-Token `wave-`, mit eigener Setzung im
Config-Kommentar). Damit divergieren die zwei Ebenen derselben Klasse, und jede neue
Welle-Datei vergrößert die Fassung, die kein Gate liest: Die Dogfood-waves-Glob-Zeilen
([`.d-check.yml`](../../../.d-check.yml) Modul `planning.waves`,
`glob: 'welle-*.md'` / `results-glob: 'welle-*-results.md'`) und die
Archiv-Aussnahmen binden an der Bestands-Fassung allein.

Die Auftraggeber-Entscheidung (2026-11-28, bindend vor diesem ADR):
die Wellen-Kennungs-Fassung kehrt zur Baseline-Fassung `wave-` zurück.

## Entscheidung

Wir wählen: **Neu vergebene Welle-Kennungen tragen die Baseline-Fassung `wave-<name>`; der
`welle-`-Bestand behält seine Fassung samt Namen, Ort und Anchorn in seinen Ablagen — kein
Umbenennungs-Auftrag.** Sechs Festlegungen:

**1. Die Präfix-Fassung — die Baseline-Fassung ist die Form jeder Neuvergabe.** Eine ab
diesem ADR neu vergebene Welle-Kennung ist `wave-<name>`, `<name>` die Namens-Form aus
[`MR-057`](../../../harness/conventions.md#mr-057--die-kennungs-form-für-neue-slices-und-wellen-ist-der-name-nicht-die-nummer)
Setzung 1 — freier Slug in lowercase-Kebab-Case oder das Präfix eines vorhandenen Ankers —
unberührt vom Präfix-Wortlaut: dieser ADR setzt die Fassung, nicht die Namens-Form. Gemessen
am adoptierten Stand ist die Fassung die der Baseline (Kontext-Messung, drittes und viertes
Kommando). Die zwei zurzeit offenen Wellen (`welle-09-modul-15-konformitaet`,
`welle-baseline-sprung-v7-0-0`) sind **Bestand** — ihr Anlass liegt vor diesem ADR — und
behalten die `welle-`-Fassung; die erste Welle, die nach diesem ADR eröffnet wird, trägt
`wave-`. **Slices sind von dieser Festlegung nicht berührt** — die Slice-Präfix-Fassung
existiert nicht, [`MR-057`](../../../harness/conventions.md#mr-057--die-kennungs-form-für-neue-slices-und-wellen-ist-der-name-nicht-die-nummer)
Setzung 2 bindet sie nicht, und keine Zeile dieses ADRs zieht ein Slice-Umbenennen nach.

**2. Der Bestand behält seine Fassung `welle-` — Cutoff, kein Umbenennungs-Auftrag.** Gebunden
ist die Kennung, die **vergeben** wird ([`AGENTS.md`](../../../AGENTS.md) §3.7-Muster, dasselbe
Vorgehen, das [`MR-057`](../../../harness/conventions.md#mr-057--die-kennungs-form-für-neue-slices-und-wellen-ist-der-name-nicht-die-nummer)
Setzung 2 für die Nummern-Fassung fährt). Dasselbe Argument wie dort trägt auch hier:
eine Welle-Kennung steht in Closure-Notizen, Registern, Anker-Zeilen
(`· seit welle-15` in [`AGENTS.md`](../../../AGENTS.md) §3.10 und §3.7 — gemessen,
Zahl unten), in `Accepted`-ADRs, in committeten Archiv-Zips
(`done/altbestand/archive.zip`,
[ADR-0041](0041-wellenloser-altbestand-geht-in-ein-sammel-archiv.md)) und in der
`migration.md`-Referenz des Doku-Gate-Satzes
([`.d-check.yml`](../../../.d-check.yml) Modul `migration`, `refs:`-Zeile auf
`docs/plan/planning/done/welle-10-re-baseline.md`); für die eingefrorenen Stellen gibt es keine
Antwort an einem Rename, außer dem Umzugs-Stub
([ADR-0112](0112-umzugs-stub-traegt-die-referenzen-die-der-nachzug-nicht-erreicht.md)) —
und der Stub wäre für jede der 47 Ablagen und jede Zip-Menge ein eigener Zug.
**Konkrete Anker bleiben Bestands-Fassung** (Festlegung 6): `· seit welle-15` löst weiter
in einem Hop nach `docs/plan/planning/done/welle-15-results.md`, und die Referenzen, die
[`ADR-0030`](0030-eingefrorene-adresse-auf-den-planning-lifecycle.md) als
Kennung statt Pfad verlangt, wandern nicht.

```sh
grep -c 'welle-' AGENTS.md    # 3 — die Anker-Notation §3.7 und zwei konkrete `seit welle-15`
```

**3. Die Kennungs-Erkennung trägt beide Fassungen der Welle-Klasse.** Die Dogfood-Glob-Zeilen
tragen beide Fassungen — **eine Klasse je Form**, also je Fassung ein eigener
Glob-Eintrag (oder — je Stufe — ein eigener Eintrag in der Liste), keine Alternation
innerhalb eines Eintrags: Der Grund ist der Retirement je Fassung — wenn der
`welle-`-Bestand endet (Re-Evaluierungs-Trigger 2), ist die Fassung an ihren Zeilen
**einzeln** entfernbar, und ein Alternations-Muster machte den Abzug am geänderten Muster
statt am gestrichenen Eintrag sichtbar. Die betroffenen Stellen des Doku-Gate-Satzes sind der
`planning.waves`-Block (`glob`, `results-glob`) und die `exempt-paths`-Zeile auf
`done/welle-*.md` (Stubs-Aussnahme). Die Werkzeug-Ebene erkennt im Übrigen beide Fassungen
bereits durch
[`MR-059`](../../../harness/conventions.md#mr-059--jede-kennungs-erkennung-trägt-die-zugelassenen-formen-die-fundliste-steht-im-vorgang)
Setzung 1: die freie Slug-Fassung deckt `wave-<name>`, die Nummernform `welle-<NN>` bleibt
als Bestands-Fassung. **Die Fundliste der Berührung steht im Vorgang**
([`MR-059`](../../../harness/conventions.md#mr-059--jede-kennungs-erkennung-trägt-die-zugelassenen-formen-die-fundliste-steht-im-vorgang)
Setzung 2-Form) — nicht in diesem ADR und nicht im Eintrag.

**4. Die Emissions-Ebene trägt die Baseline-Fassung allein und bleibt unverändert.**
`internal/emit/templates/d-check.yml` führt dieselbe Klasse als `wave-`-Sammlung samt
Regel-Token — das ist die Setzung dieser Vorlage und trifft
[`LH-FA-02`](../../../spec/lastenheft.md#lh-fa-02--zweiklassige-template-ablage-f3); hier
wird sie bestätigt, nicht fortgeschrieben. Was ein Zielrepo an Kennungs-Fassung bekommt,
entscheidet der Slice, der die Tool-Ebene entscheidet — dieselbe Grenze wie bei
[`MR-059`](../../../harness/conventions.md#mr-059--jede-kennungs-erkennung-trägt-die-zugelassenen-formen-die-fundliste-steht-im-vorgang)
Setzung 4.

**5. Der Kennungs-Guard je full-smoke prüft die Baseline-Fassung; die Dogfood-Config-Zeilen
halten ihren eigenen Wächter.** Der Kennungs-Guard der E2E-Stufen-Matrix trägt die
`wave-`-Fassung (in-flight des Hauptkontexts umgestellt) und prüft am gebootstrappten Ziel —
wo die Vorlage die Baseline-Fassung allein trägt. Die Dogfood-Glob-Zeilen beider Festlegung 3
sind kein Gegenstand dieses Guards: sie halten ihr Wächter-Dach am
Dogfood (`test/waves-modul-wiring.bats`, erweitert um die zweite Fassung;
[`MR-071`](../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand)-Form,
Konsequenzen). Eine Fassung, die der Guard nicht führt, ist kein stiller Zweifach-Bestand —
sie steht bei ihrer Ablage und ihrem Wächter.

**6. Anker-Notation wandert, konkrete Anker bleiben.** Die Herkunfts-Anker-Notation der Hard
Rules ([`AGENTS.md`](../../../AGENTS.md) §3.7, die Aufzählung der Begründung-Felder) trägt
ab diesem ADR `· seit wave-<Kennung>` statt der `welle-`-Form — sie ist die Form, die der
nächste Regel-Schreiber kopiert, und ihre Fassung wäre sonst die erste gedriftete Stelle.
Konkrete Bestands-Anker (`· seit welle-15`) bleiben unberührt, aus demselben Grund wie
Festlegung 2: sie lösen an ihren Ablagen, und ein Umbenennen läge nicht in ihrer
Verantwortung, sondern beim Bestand.

## Verglichene Alternativen

| Option | Pro | Contra |
|---|---|---|
| **A — Bestand behält, Neuvergabe auf `wave-` (gewählt)** | kleinster Zusatzaufwand: keine Ablage, kein Zip, kein eingefrorenes Artefakt wandert; konkrete Anker bleiben hopfest; die Glob-Zeilen tragen je Fassung einen Eintrag, entfernbar je Retirement | Doppelbestand an den Glob-Zeilen und je Messung (zwei Fassungen in jedem Kommando der Klasse), so lange der `welle-`-Bestand lebt |
| B — Voll-Rename des Bestands (Ablagen, Zip-Mengen, `done/welle-*` gesamt nach §3.3 je zwei Commits) | eine Fassung, keine Doppelung, die Messungen der Klasse einstellig | Umbenennungs-Antworten an jeder eingefrorenen Stelle fehlen — dieselbe Begründung, die [`MR-057`](../../../harness/conventions.md#mr-057--die-kennungs-form-für-neue-slices-und-wellen-ist-der-name-nicht-die-nummer) Setzung 2 für die Nummern-Fassung fährt; die committeten Zip-Mengen sind byte-fest und tragen den Rename nicht; §3.11 verlangt die Referenz-Prüfung **vor** jedem Move über beide Adress-Formen; der Gewinn ist rein kosmetisch — keine Regel liest das Präfix als Eigenschaft |
| C — beide Fassungen dauerhaft für Neuvergaben (je Welle frei) | kein Umbenennen **und** keiner Bestands-Zwangs | die Deklaration verliert ihre Form: [`MR-057`](../../../harness/conventions.md#mr-057--die-kennungs-form-für-neue-slices-und-wellen-ist-der-name-nicht-die-nummer) deklariert *eine* Form, und eine Neuvergabe zwischen zwei Fassungen ist eine Entscheidung ohne Träger; die Messtechnik der Klasse braucht je Klasse eine Ausschließung statt einer Fassung |

## Konsequenzen

- Positiv: Die zwei Ebenen derselben Klasse konvergieren — der Dogfood trägt für Neuvergaben
  dieselbe Fassung wie Vorlage und Regelwerk, und die erste nach diesem ADR eröffnete Welle
  wird vom Doku-Gate-Satz gelesen, der bis dahin nur `welle-*` sah.
- Positiv: Der Bestand zahlt nichts — die 47 Ablagen behalten Namen, Ort und Anker; keine
  Zip-Menge öffnet sich für einen Rename.
- Negativ: Der Doppelbestand bleibt an den Glob- und Aussnahme-Zeilen sichtbar, so lange
  `welle-*`-Ablagen leben; jede Messcommando der Klasse braucht beide Fassungen — eine
  einseitige Zahl wäre [`LH-QA-01`](../../../spec/lastenheft.md#lh-qa-01--keine-halluzinierten-gates-f4-f5-f6) eine Ebene tiefer (ein Kommando, das nur `welle-*` zählt
  und als Bestands-Zahl ausgegeben wird, läge falsch).
- Negativ: Zwei Fassungen in einer Klasse tragen Zweideutigkeit in Review-Greifen — ein
  Kennungs-Greif, der die eine Fassung sieht, muss die zweite suchen; die Festlegung 3
  belegt die Zeilen, und die Fundliste steht im Vorgang.

**Implementations-Zug (Skizze, Kennung durch den Planner):** ein Implementations-Slice, ≤ 3
Lieferpunkte, je höchstens zwei Schichten:

1. **Die Config-Zeilen beide Fassungen** — `planning.waves` (`glob`, `results-glob`) und die
   `exempt-paths`-Stubs-Zeile in [`.d-check.yml`](../../../.d-check.yml) tragen je Fassung
   einen Eintrag samt Wächter-Nachzug (`test/waves-modul-wiring.bats` um die
   Baseline-Fassung erweitert; je Fall-Anlage je [`MR-071`](../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand)/[`MR-090`](../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit)).
2. **Die Dogfood-Tool-Ebene beide Fassungen** — die Archiv- und Move-Werkzeuge
   (`internal/archive/` Sammel-, Grenz- und Refs-Züge, `cmd/ai-harness-init/archive_welle.go`)
   erkennen die Baseline-Fassung neben dem Bestand, samt deren Go-Wächter
   (`internal/archive/*_test.go` je Fall).
3. **Der Kennungs-Guard je full-smoke auf der Baseline-Fassung** — in-flight des
   Hauptkontexts begonnen; der Zug hält nur, was der Hauptkontext lauf ließ
   (`harness/tools/full-smoke.sh` Kennungs-Guard-Zeilen, je Fall-Anlage).

Die `slice-mv`/`archive-welle`-Werkzeug-Messages tragen ihre Kennung unverändert.

## Fitness Function

**Lücke:** kein Wächter hält heute die Glob-Zeilen beider Fassungen — der Zustand, den dieser
ADR verlangt, ist noch nicht gebaut, und ein über dem Ist-Bestand laufender Greif würde die
Baseline-Fassung als fehlend melden, nicht als gewählt. Der Rot entsteht im
Implementations-Zug (Wächter-Nachzug der Skizze); vor dem Bau behauptet dieser ADR keine
Wächter-Existenz. Die konkreten Anker der Festlegung 6 hält kein Sensor — dieselbe Lage, die
[`AGENTS.md`](../../../AGENTS.md) §3.7 für ihre Anker-Notation feststellt.

## Re-Evaluierungs-Trigger

Nicht permanent, drei beobachtbare Bedingungen, jede einzeln auslösend:

1. **Der Baseline-Stand wechselt die Fassung** (ein künftiger Tag führt die `welle-`-Form oder
   eine dritte als Regel-Form — dann trägt die Neuvergabe dessen Fassung; im Extremfall per
   Folge-ADR mit `Supersedes ADR-0117`).
2. **Der `welle-`-Bestand endet** — die `welle-`-Ablagen sind archiviert oder entfallen
   (beobachtbar am Kommando der Kontext-Messung auf 0), dann sind die Glob- und
   Aussnahmen-Einträge der Bestands-Fassung zu retirieren und der Rest dieses ADRs bleibt.
3. **Ein Zielrepo verlangt eine eigene, von der Vorlage abweichende Fassung** — dieselbe
   Grenze wie
   [`MR-059`](../../../harness/conventions.md#mr-059--jede-kennungs-erkennung-trägt-die-zugelassenen-formen-die-fundliste-steht-im-vorgang)
   Setzung 4, eigene Entscheidung je Tool-Ebene-Slice.

## Geschichte

| Datum | Ereignis | Verweis |
|---|---|---|
| 2026-11-28 | **Accepted** | Architektur-Übergabe-Artefakt auf die Auftraggeber-Entscheidung (*„die Wellen-Kennungs-Form kehrt zur Baseline-Form `wave-` zurück"*); Annahme durch den Auftraggeber am 2026-11-28 |

Nach `Accepted` wird diese Datei **nicht mehr inhaltlich überschrieben**.
Spätere Korrekturen oder Schärfungen entstehen als neue ADR mit
`Supersedes ADR-0117` (Baseline-Regelwerk `modul-04-adrs.md`
§Hard Rule für Accepted-ADRs).
