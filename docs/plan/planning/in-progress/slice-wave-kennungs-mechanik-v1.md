# Slice wave-kennungs-mechanik-v1: Die Wellen-Kennungs-Fassung — beide Fassungen an den Glob-Zeilen, in der Ablage und im E2E-Guard

**Welle:** ohne Welle — die Closure-Bedingung dieses Slice ist seine DoD; weder
die Roadmap (§Offene Wellen: `welle-09-modul-15-konformitaet`,
`welle-baseline-sprung-v7-0-0` — beide Bestand, [ADR-0117](../../adr/0117-die-wellen-kennungs-fassung-kehrt-zur-baseline-fassung-wave-zurueck.md)
Festlegung 2) führt diesen Zug noch verlangt er eine Closure jenseits der DoD.

**Bezug:** [`ADR-0117`](../../adr/0117-die-wellen-kennungs-fassung-kehrt-zur-baseline-fassung-wave-zurueck.md) —
Festlegungen 1–6 (Scope), [ADR-0112](../../adr/0112-umzugs-stub-traegt-die-referenzen-die-der-nachzug-nicht-erreicht.md),
[ADR-0030](../../adr/0030-eingefrorene-adresse-auf-den-planning-lifecycle.md),
[ADR-0033](../../adr/0033-wellen-archivierung-als-unterkommando.md),
[ADR-0041](../../adr/0041-wellenloser-altbestand-geht-in-ein-sammel-archiv.md),
[`MR-057`](../../../../harness/conventions.md#mr-057--die-kennungs-form-für-neue-slices-und-wellen-ist-der-name-nicht-die-nummer),
[`MR-059`](../../../../harness/conventions.md#mr-059--jede-kennungs-erkennung-trägt-die-zugelassenen-formen-die-fundliste-steht-im-vorgang),
[`MR-071`](../../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand),
[`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit),
[`MR-025`](../../../../harness/conventions.md#mr-025--eine-zahl-im-text-steht-neben-dem-kommando-das-sie-liefert),
[`LH-FA-02`](../../../../spec/lastenheft.md#lh-fa-02--zweiklassige-template-ablage-f3),
[`LH-QA-01`](../../../../spec/lastenheft.md#lh-qa-01--keine-halluzinierten-gates-f4-f5-f6).

**Berührte Spec-Stellen:** `—` — die Kennungs-Fassung der Welle trägt keine
Spec-Stelle: `spec/lastenheft.md` und `spec/spezifikation.md` nennen beide
Formen nicht als Anforderung (`grep -n 'welle-\|wave-' spec/lastenheft.md` → nur
Historie-Spalten; `spec/spezifikation.md` → nicht). Die Form-Deklaration liegt
im Adaptions-Block ([`MR-057`](../../../../harness/conventions.md#mr-057--die-kennungs-form-für-neue-slices-und-wellen-ist-der-name-nicht-die-nummer)),
die Schärfung bindet [ADR-0117](../../adr/0117-die-wellen-kennungs-fassung-kehrt-zur-baseline-fassung-wave-zurueck.md) §Schärft.

**Verantwortlich:** pt9912 (Zweig slice-wave-kennungs-mechanik-v1)

**Autor:** pt9912 (Rolle Planner). **Datum:** 2026-11-29.

---

## 1. Ziel und Abgrenzung


**Ziel:** Die Welle-Klasse trägt beide Kennungs-Fassungen — die Bestands-Fassung
`welle-` und die Baseline-Fassung `wave-` — an den drei Stellen, die [ADR-0117](../../adr/0117-die-wellen-kennungs-fassung-kehrt-zur-baseline-fassung-wave-zurueck.md)
Festlegungen 3 und 5 binden: der Doku-Gate-Satz ([`.d-check.yml`](../../../../.d-check.yml)
Modul `planning.waves` und die `exempt-paths`-Zeile), die Ablage-Werkzeuge
(`internal/archive/` + `cmd/ai-harness-init/archive_welle.go`) und der
Kennungs-Guard je full-smoke. Neuvorgaben nach diesem ADR: je Fassung ein
eigener Eintrag, keine Alternation (Festlegung 3); das Bestands-Rename ist
ausgeschlossen (Festlegung 2).

**Übernimmt:** — *(kein Gegenstand eines anderen; [ADR-0117](../../adr/0117-die-wellen-kennungs-fassung-kehrt-zur-baseline-fassung-wave-zurueck.md) Konsequenzen
Implementations-Zug trägt die drei Liefer-Punkte vollständig.)*

**Ausdrücklich NICHT in diesem Slice** — je Punkt mit Begründung:

- **Umbenennen des `welle-`-Bestands** (die 47 Ablagen, die committeten
  Zip-Mengen, die konkreten Anker wie `· seit welle-15`) — Bestand bleibt
  bewusst stehen: [ADR-0117](../../adr/0117-die-wellen-kennungs-fassung-kehrt-zur-baseline-fassung-wave-zurueck.md)
  Festlegung 2; ein Rename trägt die eingefrorenen Referenzen nicht
  ([ADR-0112](../../adr/0112-umzugs-stub-traegt-die-referenzen-die-der-nachzug-nicht-erreicht.md)),
  und [ADR-0030](../../adr/0030-eingefrorene-adresse-auf-den-planning-lifecycle.md)
  verlangt den Adress-Check *vor* jedem Move — der hier nicht stattfindet.
- **Die Implementation zu [ADR-0116](../../adr/0116-mutations-rot-stempel-je-fall.md) (Zug `slice-mutate-rot-stempel-v1`)** —
  anderer Vorgang: seine Stufe liegt in einer anderen Zusage-Klasse. Beim
  Planungs-Zeitpunkt war der Zug nicht in `next/` angelegt; ein paralleler
  Planner-Commit (`53339e1b`) hat ihn inzwischen dorthin gelegt — die Adresse
  ist seine Kennung, und dieser Slice claimt ihn nicht.
- **Der Leakt-Zug `slice-mutate-cases-leakt-nicht-am-teillauf`** (liegt in
  `next/` — die Adresse; er läuft über den eigenen Arbeitsbaum
  `../ai-harness-init-leakt` <!-- d-check:ignore (Pfad außerhalb dieses Baums: Arbeitsbaum-Nachbar des Leakt-Zugs, entsteht bei dessen Start) -->) — anderer Vorgang und eigener Lauf; dieser
  Slice claimt ihn nicht, und der erste Implementer-Lauf hier braucht seinen
  eigenen `git worktree` neben dem des Leakt-Zugs.
- **Die emittierte Vorlagenebene (`internal/emit/templates/d-check.yml`)** —
  Festlegung 4: sie trägt die Baseline-Fassung allein und **bleibt
  unverändert**; was ein Zielrepo an Fassung bekommt, entscheidet der
  Tool-Ebene-Slice des Ziels (anderer Vorgang).
- **Die Anker-Notation der Hard Rules (§3.7 auf `· seit wave-<Kennung>`)** —
  bereits im Architect-Commit `8e76bc6c` vollzogen ([ADR-0117](../../adr/0117-die-wellen-kennungs-fassung-kehrt-zur-baseline-fassung-wave-zurueck.md)
  Festlegung 6), Bestand, kein Arbeitstitel hier.

## 2. Definition of Done

<!-- je Zeile ein pruefbares Kriterium; je Liefer-Punkt der Rot-Beleg nennen. -->

**Liefer-Punkte** (drei, je [ADR-0117](../../adr/0117-die-wellen-kennungs-fassung-kehrt-zur-baseline-fassung-wave-zurueck.md) Konsequenzen):

- [ ] **(a) Config-Zeilen je Fassung:** `.d-check.yml` Modul `planning.waves`
  (`glob`, `results-glob`) und die `exempt-paths`-Zeile tragen **je Fassung
  einen eigenen Eintrag** (`welle-*.md` Bestand bleibt, `wave-*.md` kommt;
  keine Alternation in einem Eintrag — Festlegung 3). Wächter-Nachzug
  `test/waves-modul-wiring.bats` je Fassung je Eintrag, Rot-Beleg je Fall
  (`test/mutations/`, [`MR-071`](../../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand)/[`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit)).
- [ ] **(b) Ablage-Werkzeuge je Fassung:** `internal/archive/` (Sammel-, Grenz-
  und Refs-Züge) und `cmd/ai-harness-init/archive_welle.go` erkennen die
  Baseline-Fassung (`wave-*`) neben dem Bestand (`welle-*`) — die
  Kennungs-Ableitung im Ablage-Lauf trägt beide Fassungen, die waves-Fähigkeit
  liest sie je Kennung. Go-Wächter (`internal/archive/*_test.go`) je Ablage je
  Form **+ je Gegenprobe** (die andere Fassung trifft nicht hinüber),
  Rot-Beleg je reale Quelle ([§3.6](../../../../AGENTS.md), Falsch-Form Fixture).
- [ ] **(c) Kennungs-Guard je full-smoke trägt die `wave`-Fassung:** den
  in-flight-Stand des Hauptkontexts (Commit `be35b14e` — die drei
  Gegenbeispielformen und ihre Schwaechungen je `wave`-Klasse) *halten, was er
  ließ*, je Fall der drei Formen je `wave`-Klasse behauptet und behalten;
  die Dogfood-Config-Zeilen aus (a) tragen ihre Fälle je Form je
  Wächter-Nachzug dort (derselbe Fall-Anlage-Auftrag wie (a)).

**Feste DoD-Reste:**

- [ ] `make gates` grün.
- [ ] Review durchgeführt, Report unter `docs/reviews/` liegt vor
      (`.harness/skills/reviewer.md`) — Rollenwechsel nach Schritt 8 des
      Minimal Agent Workflow (`AGENTS.md` §6), kein Self-Review (Modul 8).
- [ ] Doku-Update, falls ein öffentlicher Vertrag berührt ist: die Sensor-Zelle
      der `docs-check`-Fähigkeit ([`harness/sensors/docs-check.md`](../../../../harness/sensors/docs-check.md))
      und die `planning`-Zelle ihrer Module-Liste nennen die `waves`-Eintrag-Form —
      wächst sie um die zweite Fassung, zieht die Doku nach.
- [ ] Closure-Notiz mit Steering-Loop-Lerneintrag.
- [ ] Reconciliation-Register (`../reconciliation.md` <!-- d-check:ignore (Platzhalter-Pfad: existiert nur in einem Brownfield-Bootstrap, dieses Repos führt die Datei nicht) -->) fortgeschrieben, **falls dieser Slice einen Inventur-Fund auflöst** — Zeile mit Datum und auflösendem Artefakt nach *Aufgelöste Einträge* verschoben. Repos ohne Brownfield-Bootstrap haben die Datei nicht; dann entfällt das Item.
- [ ] Beobachtungs-Register (`../observations/`) fortgeschrieben — neues Verzeichnis `BEO-<KUERZEL>/<slug>/` oder eine weitere Datei in dessen `evidence/`; **kein Zaehler wird gesetzt**, er folgt aus den Dateien. Keine Beobachtung angefallen ist ebenfalls eine Antwort und wird in §7 notiert.
- [ ] Jedes Risiko aus §6 trägt einen Ausgang (eingetreten / entfallen / weiter offen).
- [ ] Die drei Paarungen (Anker · Folge-Slice · Register) sind getragen — im Repo **ohne** Wellen-Betrieb hier geprüft, im Repo **mit** Wellen von der nächsten Welle-Closure (auch für Slices ohne Wellen-Zugehörigkeit).

## 3. Plan (vor Code)


| Datei / Komponente | Änderungs-Art | Begründung |
|---|---|---|
| [`.d-check.yml`](../../../../.d-check.yml) (`planning.waves`) | update | `glob` und `results-glob` je Fassung ein eigener Eintrag (`welle-*` bleibt, `wave-*` kommt) — Festlegung 3, je LP (a) |
| [`.d-check.yml`](../../../../.d-check.yml) (`exempt-paths`) | update | die Stubs-Aussnahme je Fassung: `docs/plan/planning/done/welle-*.md` bleibt, `wave-*.md` je Form daneben — Festlegung 3, je LP (a) |
| `test/waves-modul-wiring.bats` | update | Fälle je Fassung je Eintrag (Glob-Zeilen und Aussnahmen-Zeile); je Fall-Anlage ([`MR-071`](../../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand)/[`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit)) — LP (a) |
| `internal/archive/grenze.go` | update | `ergebnisMuster` trägt beide Fassungen bereits (`(?:welle|wave)`, Fundliste `slice-c2-template-renames-und-kennungs-formen-v7-0-0` §3); restliche Grenz-Züge je Fassung behaupten — LP (b) |
| `internal/archive/collect.go` · `scan.go` · `refs.go` | update | Ablage-Züge erkennen `wave-*` neben `welle-*` (Einsammeln, Suchraum, Verweise); je Zug je Form je Go-Wächter — LP (b) |
| `internal/archive/anwenden.go` · `stub.go` | update | Stub- und Urkunden-Formen je Form (`done/<wave-id>/…` liest die Kennung, nicht ihr Präfix); je Go-Wächter — LP (b) |
| `cmd/ai-harness-init/archive_welle.go` | update | Ablage-Lauf nimmt beide Fassungen an (`<wave-id>` je Kennung); Fall je Ablage je Form — LP (b) |
| `internal/archive/*_test.go` je Zug | update | Fälle je Ablage je Form **+ je Gegenprobe** (die andere Fassung trifft nicht hinüber) — LP (b), Rot-Beleg je reale Quelle |
| `harness/tools/full-smoke.sh` | update | Kennungs-Guard hält den in-flight-Stand (`be35b14e`): drei Gegenbeispielformen je `wave`-Klasse — LP (c) |
| `test/mutations/…` (je Fall) | neu | Fallanlage je Form: die `(a)`-Zeilen am bats-Wächter, die `(c)`-Zeilen am Fall-Anlage-Auftrag je `wave`-Klasse — [`MR-071`](../../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand)/[`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit) |

**Ansatz:**

- LP (a): je Fassung ein eigener Glob-/Aussnahmen-Eintrag, **keine Alternation
  in einem Eintrag** — der Retirement je Fassung (Re-Evaluierungs-Trigger 2
  des ADRs) zieht je einen Eintrag je Zeile ab, nicht ein Muster. Ist die
  Zwei-Entry-Form (Liste) für das fetchte d-check unlesbar, ist das der
  Blocker-Fall aus §4.
- LP (b): die Kennungs-Erkennung trägt die Fassung der Kennung, ihr Präfix
  geht sie nicht an — `nenntWelle` vergleicht `QuoteMeta(welleID)` je Kennung
  (`collect.go`); beständig bleibt, was [ADR-0117](../../adr/0117-die-wellen-kennungs-fassung-kehrt-zur-baseline-fassung-wave-zurueck.md)
  Konsequenzen je Zug nennt, je Zug eine Fundliste im Vorgang
  ([`MR-059`](../../../../harness/conventions.md#mr-059--jede-kennungs-erkennung-trägt-die-zugelassenen-formen-die-fundliste-steht-im-vorgang)).

## 4. Trigger


**Start** (`next` → `in-progress`): Implementer-Lauf übernimmt — der
WIP-Slot am Lauf ist frei (der Leakt-Zug hält seinen eigenen Arbeitsbaum
`../ai-harness-init-leakt` <!-- d-check:ignore (Pfad außerhalb dieses Baums: Arbeitsbaum-Nachbar des Leakt-Zugs, entsteht bei dessen Start) -->, nie dieselbe Arbeitskopie); der `git mv` landet
auf dem Hauptzweig vor der Arbeit.

**Rückführungen — vorab benennen, nicht erst im Nachhinein begründen:**

- `in-progress` → `next` (zu groß, zurück zur Zerlegung): einer der drei
  Liefer-Punkte wächst über eine Review-Sitzung hinaus — typischerweise,
  wenn LP (a) und LP (c) die Fallanlagen je Form über denselben Wächter
  ziehen; dann zerlegt der Zug je Ablage-Zug (LP (b) trägt seine Züge
  einzeln), und die Grenze dieses Plans wird je Teil-Plan neu gezogen.
- `in-progress` → `open` (blockiert — Carveout?): das gefetchte d-check
  liest `planning.waves.glob`/`results-glob` nicht als Mehr-Entry-Form — dann
  ist je Stufe der Blocker zu dokumentieren, und der Zug geht zurück statt
  still alternierend zu emittieren, was das Werkzeug nicht liest.

## 5. Closure-Trigger


DoD vollständig geprüft (je Liefer-Punkt der Rot-Beleg gesehen: der
`waves-modul-wiring`-Wächter fällt, wenn eine der Fassungen an ihren Zeilen
abgezogen wird; der Go-Wächter-Fall fällt, wenn eine Ablage-Zeile eine
Fassung nicht erkennt oder hinübertrifft; der Fall zur `wave`-Klasse fällt
am Kennungs-Guard) + Review-Report unter `docs/reviews/` vorliegt, danach
Closure-Notiz mit Lerneintrag fortgeschrieben.

## 6. Risiken und offene Punkte


- **Das fetchte d-check liest `planning.waves.glob`/`results-glob` als
  Skalar; die Mehr-Entry-Form kennt es nicht** — Ausgang: falls eingetreten,
  Carveout je Stufe mit Folge-Slice; der Beleg ist der Lauf, der eine
  `wave-*`-Datei im gebootstrappten Ziel liest (`make full-smoke`), nicht die
  Config-Zeile selbst.
- **Zwei Fassungen in einer Klasse tragen Zweideutigkeit in Review-Greifen**:
  ein Kennungs-Greif, der die eine sieht, sucht die zweite nicht
  ([ADR-0117](../../adr/0117-die-wellen-kennungs-fassung-kehrt-zur-baseline-fassung-wave-zurueck.md)
  Konsequenzen) — Ausgang: **weiter offen** →
  `BEO-ALL/zwei-fassungen-eines-waechters-ohne-vergleichenden-sensor` im
  Register; der vergleichende Sensor-Zug (`slice-zwei-fassungen-eines-waechters-bekommt-ihren-vergleichenden-sensor`,
  in `open/`) trägt die Schärfung.
- **Die Ziffern-Grenze der Klasse trifft die neue Namensform anders** —
  `wave-<name>` ohne Ziffern-Langform gegen die Grenze, die `welle-1` von
  `welle-14` trennt (`nenntWelle`) — Ausgang: falls eingetreten, Folge-Slice
  je Grenz-Zug; die Gegenprobe-Fälle von LP (b) decken sie und sind der
  Rot-Beleg, solange die Suite grün bleibt.
- **`make mutate` färbt einen neuen Fall an der falschen Stelle** (die
  `(c)`-Fallanlage am `full-smoke`-Greif: ein Fall mit `wave`-Klasse färbt eine
  andere Zeile der drei Formen als die behauptete) — Ausgang:
  falls eingetreten, der Fall korrigiert; die Fallanlage nennt je Fall die
  rot färbende Stelle am Commit ([`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit)).

## 7. Closure-Notiz

<!-- §7 vor dem `git mv` nach done/ fuellen (Rolle Planner, §3.10); die
Paarungen suchen in `done/`, also nach dem `git mv`. -->

- **Was hat funktioniert:** <…>
- **Was ging anders als geplant:** <…>
- **Gegenstand:** <übernommen von `slice-<Kennung>` | entfallen: <Grund>>
  *(nur beim Ausgang ohne Arbeit; sonst Zeile löschen)*
- **Steering-Loop-Eintrag:** <Guide oder Sensor> <geschärft/ergänzt>: <was genau>
  — liegt in `<AGENTS.md §X | Makefile:<target> | .harness/skills/…>`.
  Auslöser: `BEO-<KUERZEL>/<slug>` (<slice-kennung-a>, <slice-kennung-b>, <slice-kennung-c> — 3×).
  *(Wurde mit diesem Slice nichts verkörpert — der Normalfall —, entfällt die
  Teil-Zeile `— liegt in …` ersatzlos. Der Eintrag ist dann gezählt, nicht
  verkörpert.)*
- **Beobachtungs-Register (`../observations/`):** <`BEO-<KUERZEL>/<slug>/` neu angelegt, Beleg `evidence/slice-<Kennung>.md` | `evidence/slice-<Kennung>.md` in `BEO-<KUERZEL>/<slug>/` ergaenzt — Zaehler steht damit bei <N>x | keine Beobachtung angefallen>
- **Folge-Slices:** <slice-<Kennung> (<Titel>) — ist eine Datei in `open/`>
- **Risiken aus §6:** <jedes mit genau einem Ausgang — siehe §6>
- **Drei Paarungen:** <nur im Repo ohne Wellen-Betrieb — Anker · Folge-Slice · Register, Ergebnis>

## 8. Sub-Area-Prüfungen und Modus-Begründung

**Vorgelagert — Sub-Area-Wahl prüfen:** drei berührte Sub-Areas, je drei
Achsen mit Schwellen ≥ 2 — (1) *Doku-Gate-Konfiguration (planning-Modul)*:
`.d-check.yml` + `test/waves-modul-wiring.bats`, durch Konventionen verankert
([`MR-071`](../../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand)/[`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit),
[`harness/sensors/docs-check.md`](../../../../harness/sensors/docs-check.md))
— erfüllt; (2) *Archivierungs-Werkzeug (`internal/archive/`, `cmd/…/archive_welle.go`)*:
durch [ADR-0033](../../adr/0033-wellen-archivierung-als-unterkommando.md),
[ADR-0041](../../adr/0041-wellenloser-altbestand-geht-in-ein-sammel-archiv.md),
[ADR-0081](../../adr/0081-altbestand-grenze-aus-der-commit-abstammung.md),
[`MR-059`](../../../../harness/conventions.md#mr-059--jede-kennungs-erkennung-trägt-die-zugelassenen-formen-die-fundliste-steht-im-vorgang)
verankert — erfüllt; (3) *E2E-Werkzeuge (`harness/tools/full-smoke.sh` +
`test/mutations/`)*: durch
[`harness/sensors/full-smoke.md`](../../../../harness/sensors/full-smoke.md),
[LH-FA-02](../../../../spec/lastenheft.md#lh-fa-02--zweiklassige-template-ablage-f3),
[`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit)
verankert — erfüllt. Keine zu grobe Sub-Area im Spiel.

**Vorgelagert — offene Beobachtungen sichten:** Register (`docs/plan/planning/observations/`)
durchgegangen, Beleg-Zählung je berührter Sub-Area (je
`find … -path "*<slug>/evidence/*" | wc -l`, 2026-11-29):

- Doku-Gate-Konfiguration: `BEO-ALL/zwei-fassungen-eines-waechters-ohne-vergleichenden-sensor` —
  **6 Belege**; die 3×-Schwelle ist überschritten, der Zug liegt als
  `slice-zwei-fassungen-eines-waechters-bekommt-ihren-vergleichenden-sensor`
  in `open/` (Adresse) — dieser Slice berührt denselben Gegenstand von der
  Config-Seite und trägt seinen Beleg in die `evidence/` desselben Eintrags.
  Ferner `BEO-ALL/nachzug-raender-am-doku-gate-ohne-melder-oder-ohne-nennung` —
  **1 Beleg**.
- Archivierungs-Werkzeug: `BEO-ALL/vorgeschriebener-ortswechsel-macht-adresse-tot` —
  **4 Belege**; `BEO-ALL/werkzeug-nimmt-einen-ortswechsel-an-den-der-lifecycle-nicht-fuehrt` —
  **1 Beleg**; `BEO-ALL/abgeschaffte-kennung-in-unveraenderlichem-artefakt` —
  **1 Beleg** (direkt an der Kennungs-Fassung). Keiner wird durch diesen
  Slice schwellen-überschritten — er führt keinen Ortswechsel aus (Festlegung 2,
  kein Rename).
- E2E-Werkzeuge: keine Treffer zu dieser Sub-Area in der Sichtung.
- Ferner genannt, weil im Bestand geplant stehend angetroffen:
  `slice-162-versions-sensor-baseline-pins` liegt in `open/` — er berührt die
  Pin-Achse der Baseline, nicht die Kennungs-Fassung; kein Gegenstand hier.

**Modus-Begründungsblock:** alle berührten Sub-Areas GF — jede der drei ist
an der lebenden Konfiguration und an der Spec/ADR-Kette geführt (Doku führt),
die Phase-Reife 3–4 je Sub-Area gegen die Phase × Modus-Matrix; der
Reconciliation-Aufwand ist 0 — keine Inventur-Lücke, weil keine Aussage-Berührung
des Code-Bestands gegen eine Doku-Aussage im Spiel ist (die Kennungs-Fassung
trägt keine Spec-Stelle, siehe Kopf).
