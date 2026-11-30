# Slice stamp-keys-parser-nachzug: Der stamp-keys-Parser liest nur Fall-Urteil-Zeilen

**Lifecycle:** Der Zustand dieses Slice ist das Verzeichnis, in dem diese
Datei liegt — eines von `open/`, `next/`, `in-progress/`, `done/`. Er
wechselt nur durch `git mv`, siehe
Baseline-Regelwerk `modul-05-planning-harness.md` §Lifecycle als State Machine.
Übernimmt ein anderer Slice den Gegenstand oder entfällt er, geht diese Datei
aus `open/` oder `next/` nach `done/` — §7 nennt in der Zeile `Gegenstand:`
Kennung oder Grund, die Liefer-Punkte der DoD bleiben leer
(§Ein Slice, dessen Gegenstand ein anderer übernimmt).

**Welle:** ohne Welle — die Closure-Bedingung fällt mit der DoD zusammen; ein
Beleg, der über sie hinausgeht, fehlt (Baseline-Regelwerk
`modul-06-roadmap.md` §Wann Arbeit eine Welle braucht).

**Bezug:**
[`LH-QA-01`](../../../../spec/lastenheft.md#lh-qa-01--keine-halluzinierten-gates-f4-f5-f6),
[`ADR-0116`](../../adr/0116-mutations-rot-stempel-je-fall.md) (Festlegungen 3 und
4 — Teillauf-Rot-Zug je Fall, Konsum),
[`ADR-0111`](../../adr/0111-ci-stempel-eingecheckt-committed-je-check-keys.md)
(je-Check-Keys der Gates-Endläufe),
[`MR-071`](../../../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md),
[`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit)

**Berührte Spec-Stellen:**
[`LH-QA-01`](../../../../spec/lastenheft.md#lh-qa-01--keine-halluzinierten-gates-f4-f5-f6)
— die falls-tragenden Wächter halten die Fall-Ebene der Messmethode „keine
halluzinierten Gates"; die Spec nennt den stamp-keys-Parser nicht (seine
Prosa trägt [`harness/sensors/mutate.md`](../../../../harness/sensors/mutate.md)).
Der Verweis zeigt **aufwärts**.

**Verantwortlich:** Implementer-Lauf (Rolle Implementation, Commits `ae0350f1`,
`376d10dd`, `db2a946f`; Arbeitsbaum `/Development/ai-harness-init-stampkeyfix`)
— **Nachtrag, nicht Setzung am Übergang:** ein `open→next`-Moment liegt nicht
vor, das Feld wird retroaktiv vermerkt.

**Autor:** Planner (Rolle Planner, Nachzugs-Lauf). **Datum:** 2026-11-30.

> **Nachtrag — der Plan steht der Implementation nach.** Dieser Plan wurde
> **nachträglich** zur bereits umgesetzten Implementation verfasst
> (Planner-Fehlstand; der Implementer-Lauf hat ihn selbst begründet gemeldet).
> Die Implementation läuft ihm voraus: `ae0350f1` trägt Parser-Änderung,
> drei Fall-Anlagen und drei Wächter-Fälle, `376d10dd` und `db2a946f` tragen
> die je-Check-Keys der Gates-Endläufe. Die State-Machine-Verletzung —
> Implementation in `in-progress`-Lage vor Plan-Datei, kein
> `next→in-progress`-`git mv` — wird hier **benannt** statt durch stillen
> Umbuchungs-Zug kaschiert; sie ist Gegenstand des Lerneintrags (§7). Diese
> Datei liegt darum direkt in `in-progress/`, ohne Übergangs-`git mv`.

---

## 1. Ziel und Abgrenzung

**Ziel:** Der stamp-keys-Parser
(`MUTATE_FORCE=1 bash harness/tools/mutate.sh --stamp-keys <result-file>`)
liest nur die **Fall-Urteil-Zeilen** des Vollauf-Logs. Kopf-, Fortschritts-
und Summen-Zeilen der `^mutate:`-Form, die eingerückten Worker-Exzert-Zeilen
und die Treiber-BEFUND-Zeilen mit ihren Namen-Klassen (`worker-<N>`,
`vollstaendigkeit`, `zeitschraenke`, `host-baum`, `zeit-bilanz`) skippen **je
Form** statt den Zug zu brechen; eine Zeile keiner bekannten Form des Vorgangs
und eine Urteils-Zeile mit unresolvierbarem Fall-Namen bleiben **laut**
([`MR-059`](../../../../harness/conventions/MR-059-kennungs-erkennung-traegt-die-zugelassenen-formen.md),
[`MR-017`](../../../../harness/conventions/MR-017-default-regel-fuer-emittierte-pruefbereiche-fail-closed.md)).
Gelöst ist der Bruch `fall: unbound variable` (mutate.sh, Zeile 1424 — der
`kopf`-Zweig lief ohne `fall`-Setzung in den Fall-Urteils-Block), der über
einem **realen** Host-Vollauf-Log rot sah.

**Ausdrücklich NICHT in diesem Slice** — je Punkt mit Begründung:

- **Bestand bleibt bewusst stehen** — eine Fall-Datei, deren Datei-Stamm
  einem Treiber-Namen gleicht, liest der Stempel-Parser nicht: Die Stamm-Form
  ist unentscheidbar (der Parser kann einen Fall-Stamm nicht von der
  Treiber-Kolonne unterscheiden); die Grenze steht benannt in
  [`harness/sensors/mutate.md`](../../../../harness/sensors/mutate.md)
  §stamp-keys-Konsum. Ein Umformungs- oder Umbenennungs-Zug der Fall-Dateien
  wäre eine neue Konvention, kein Nachzug dieses Bruchs.
- **Es wäre ein anderer Vorgang** — der Konsum-Schritt
  (`make mutate-konsum`) und seine CI-Verdrahtung
  ([`.github/workflows/mutate.yml`](../../../../.github/workflows/mutate.yml))
  werden nicht geändert; nur die Lese-Seite des Stempel-Subkommandos.
- **Schicht-Abgrenzung** — kein Produktionscode (`cmd/`, `internal/`,
  `spec/`): die Berührung liegt an Treiber, Fall-Anlagen, Wächter-Fällen
  und Sensor-Doku.
- **Schreibverhalten unberührt** — der Parser schreibt und entzieht wie
  zuvor (Festlegung 5 [`ADR-0116`](../../adr/0116-mutations-rot-stempel-je-fall.md)):
  der Skip bindet nur Lese-Formen, kein Stempel-Zug entfällt.

## 2. Definition of Done

- [ ] **LP1** — Parser-Änderung in `harness/tools/mutate.sh`: Skip-Formen
      je Klasse (Kopf-, Fortschritts- und Summen-Zeilen der `^mutate:`-Form,
      eingerückte Worker-Exzert-Zeilen, Treiber-BEFUND-Zeilen der fünf
      Namen-Klassen); laut bleibende Zeilen keiner bekannten Form und
      unresolvierbarer Fall-Namen; der Bruch `fall: unbound variable` ist weg
      — Beleg: Commit `ae0350f1`, Wächter-Fälle je LP2.
- [ ] **LP2** — drei Fall-Anlagen nach
      [`MR-071`](../../../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md)
      — `test/mutations/877-stamp-keys-kopf-zeilen-skippen.sh`,
      `test/mutations/878-stamp-keys-exzert-zeile-skippt.sh`,
      `test/mutations/879-stamp-keys-treiber-befund-skippt.sh` — je eigener
      Teillauf-Rot-Zug am Wächter
      ([`ADR-0116`](../../adr/0116-mutations-rot-stempel-je-fall.md)
      Festlegung 3); Anlage 879 nach shellcheck-SC2016-Umformungs-Fix erneut
      rot belegt; je Fall ein Wächter-Fall in `test/mutate-keys.bats`
      (29 Tests grün).
- [ ] **LP3** — Doku-Nachzug in
      [`harness/sensors/mutate.md`](../../../../harness/sensors/mutate.md)
      §stamp-keys-Konsum: Fall-Liste ergänzt, Grenze benannt (Fall-Datei mit
      Treiber-Stamm liest der Stempel nicht).
- [ ] `make gates` grün (je-Check-Keys committet,
      [`ADR-0111`](../../adr/0111-ci-stempel-eingecheckt-committed-je-check-keys.md);
      Beleg: `376d10dd`, `db2a946f` — 864/864 `mutate-greift`,
      comment-claims 0 Befunde, Stempel `db2a946f`).
- [ ] Review durchgeführt, Report unter `docs/reviews/` liegt vor
      (`.harness/skills/reviewer.md`) — Rollenwechsel nach Schritt 8 des
      Minimal Agent Workflow (`AGENTS.md` §6), kein Self-Review (Modul 8).
- [ ] Closure-Notiz mit Steering-Loop-Lerneintrag (§Planner-Fehlstand).
- [ ] Beobachtungs-Register (`../observations/`) fortgeschrieben — oder
      „keine Beobachtung angefallen" in §7 notiert.
- [ ] Jedes Risiko aus §6 trägt einen Ausgang (eingetreten / entfallen /
      weiter offen).
- [ ] Die drei Paarungen (Anker · Folge-Slice · Register) sind getragen — im
      Repo **ohne** Wellen-Betrieb hier geprüft, im Repo **mit** Wellen von
      der nächsten Welle-Closure.

## 3. Plan (vor Code — nachträglich am Bestand gelesen)

**Nachtrag:** die Tabelle beschreibt den **vorgewiesenen** Bestand
(`ae0350f1`), nicht einen künftigen.

| Datei / Komponente | Änderungs-Art | Begründung |
|---|---|---|
| `harness/tools/mutate.sh` | update | Skip je Zeilen-Form des Vollauf-Logs; Bruchstelle Zeile 1424 (`kopf`-Zweig ohne `fall`-Setzung) weg — nach [`LH-QA-01`](../../../../spec/lastenheft.md#lh-qa-01--keine-halluzinierten-gates-f4-f5-f6):
keine halluzinierte Toleranz, jede Zeile einer bekannten Form des Vorgangs
benannt |
| `test/mutations/877-stamp-keys-kopf-zeilen-skippen.sh`, `878-stamp-keys-exzert-zeile-skippt.sh`, `879-stamp-keys-treiber-befund-skippt.sh` | neu | Fall-Anlage je [`MR-071`](../../../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md), je eine Mutations-Klasse (Kopf-Zeile · Exzert-Zeile · BEFUND-Zeile) |
| `test/mutate-keys.bats` | update (Fälle) | drei Wächter-Fälle, je Fall rot über dem Teillauf-Zug — Happy/Negative nach LP1/LP2 |
| [`harness/sensors/mutate.md`](../../../../harness/sensors/mutate.md) | update | §stamp-keys-Konsum: Fall-Liste + benannte Grenze (Treiber-Stamm unentscheidbar) |

## 4. Trigger

**Start** (`next` → `in-progress`): **retroaktiv ohne Zug** — die Arbeit lief
im Implementer-Arbeitsbaum, bevor dieser Plan existierte; die
State-Machine-Verletzung ist im Nachtrag-Block des Kopfes benannt. Der
Anspruch ist mit dem Commit dieser Datei in `in-progress/` sichtbar; ein
`git mv` über `open/` oder `next/` wird **nicht** nachgeholt.

**Rückführungen — vorab benennen:**

- `in-progress` → `next` (zu groß): zählt die Umsetzung mehr als die drei
  Formen-Klassen des Parsers (Kopf · Exzert · BEFUND) — etwa eine vierte
  Zeilen-Klasse oder eine Änderung am Konsum —, gehen die Züge in einen
  eigenen Folge-Slice, nicht in diesen Plan hinein.
- `in-progress` → `open` (blockiert — Carveout?): schweigt ein Wächter-Fall
  bei seinem Teillauf-Zug (Stempel ohne rot sah), steht der Fall-Anlagen-Zug
  still; keine Ersetzung der Lese-Seite durch Treiber-Verdrahtung als
  Ausweg.

## 5. Closure-Trigger

DoD aus §2 vollständig — insbesondere LP1–LP3 mit Rot-Beleg je Fall,
Review-Report unter `docs/reviews/` — und die Closure-Notiz mit dem
Lerneintrag: der Lerneintrag trägt den **Planner-Fehlstand** (Plan nach
Implementation, State-Machine-Verletzung benannt im Kopf) — eine der drei
Formen (geschärfte Regel · neuer Sensor · benannte Spec-Lücke), ohne ihn
bleibt das Versagensmuster unsichtbar und wiederholt sich.

## 6. Risiken und offene Punkte

- Eine Fall-Datei, deren Datei-Stamm einem Treiber-Namen gleicht, liest der
  Stempel-Parser nicht — die Stamm-Form ist unentscheidbar, die Grenze ist in
  [`harness/sensors/mutate.md`](../../../../harness/sensors/mutate.md)
  §stamp-keys-Konsum benannt — **Ausgang bei Closure:** weiter offen → als
  benannte Grenze im Register belegen (ein Ausgang *entfallen* träfe nicht
  zu: die Form bleibt unentscheidbar).
- Eine noch unbekannte Log-Zeilen-Klasse bricht den Stempel-Zug erneut laut —
  je Vorgang eine neue Anlage, kein stiller Skip — **Ausgang bei Closure:**
  je Vorgangs-Beleg; die laut bleibenden Formen (unbekannte Zeile,
  unresolvierbarer Fall-Name) sind die getragene Richtung.
- `make mutate-auswahl` verlangt einen Claim-Commit — ohne `open→next`-Zug
  existiert keiner für diesen Slice; der Abbruch-Zug über der Plan-Datei an
  Ort belegt den Fail-Closed-Grund — **Ausgang bei Closure:** je Ausgang des
  Abbruch-Zugs (fail-closed belegt oder Alternativ-Träger benannt).

## 7. Closure-Notiz

*(Platzhalter — die Closure füllt diese Sektion vor dem `git mv` nach
`done/`, hier steht sie leer.)*

- **Was hat funktioniert:** <…>
- **Was ging anders als geplant:** <…>
- **Steering-Loop-Eintrag:** <…>
- **Beobachtungs-Register (`../observations/`):** <…>
- **Folge-Slices:** <…>
- **Risiken aus §6:** <jedes mit genau einem Ausgang — siehe §6>
- **Drei Paarungen:** <Anker · Folge-Slice · Register, Ergebnis>

## 8. Sub-Area-Prüfungen und Modus-Begründung

**Vorgelagert — Sub-Area-Wahl prüfen:** berührt sind der Mutations-Treiber
(`harness/tools/`, Kürzel `TOOLS`) und der Fall-Bestand der Mutations-Anlage
(`test/mutations/` samt Wächter-Datei, Kürzel `ALL`) — beide erfüllen die
Schwelle ≥ 2 von 3 Achsen: Anlagen- und Anker-Konventionen je
[`MR-071`](../../../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md)/
[`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit),
eigene Meldungs-Formen des Treibers, Sensor-Text je
[`harness/sensors/mutate.md`](../../../../harness/sensors/mutate.md).

**Vorgelagert — offene Beobachtungen sichten:** Register gemergt gelesen
(`docs/plan/planning/observations/`). Treffer:

- [`BEO-ALL/neuer-waechter-ohne-mutations-fall`](../observations/BEO-ALL/neuer-waechter-ohne-mutations-fall/state.md)
  — **21×** (`ls evidence | wc -l`); dieser Slice legt drei neue Wächter
  **mit** je eigenem Fall an (LP2) und berührt die Klasse auf der erfüllten
  Hälfte; die Klasse ist verkörpert ([`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit),
  je-Fall-Rot-Stempel [`ADR-0116`](../../adr/0116-mutations-rot-stempel-je-fall.md)) —
  kein neuer Folge-Slice aus dieser Sichtungs-Lektüre.
- [`BEO-ALL/rot-stempel-zug-haelt-keinen-eigenen-waechter`](../observations/BEO-ALL/rot-stempel-zug-haelt-keinen-eigenen-waechter/state.md)
  — **1×**; der stamp-keys-Zug liest Fall-Urteile der Teillauf-Stempel und
  bringt selbst keinen Wächter-Zahn — der Bruch dieser Lage
  (`fall: unbound variable` über dem realen Log) ist hier Gegenstand; ein
  dritter Treffer wäre eine Lücke und brauchte einen eigenen Folge-Slice.

**Modus-Begründungsblock — Umfang:** alle berührten Sub-Areas GF — der
Modus-Begründungsblock entfällt.
