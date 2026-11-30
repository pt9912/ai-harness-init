# Slice slice-isolations-umbau-faehrt-waechter-neu-und-nennt-die-ursache: Ein Isolations-Umbau fährt die Wächter der Stelle neu und der Treiber nennt die Kopie-Ursache

**Lifecycle:** Der Zustand dieses Slice ist das Verzeichnis, in dem diese
Datei liegt — eines von `open/`, `next/`, `in-progress/`, `done/`. Er
wechselt nur durch `git mv`, siehe
Baseline-Regelwerk `modul-05-planning-harness.md` §Lifecycle als State Machine.
Übernimmt ein anderer Slice den Gegenstand oder entfällt er, geht diese
Datei aus `open/` oder `next/` nach `done/` — §7 nennt in der Zeile `Gegenstand:`
Kennung oder Grund, die Liefer-Punkte der DoD bleiben leer
(§Ein Slice, dessen Gegenstand ein anderer übernimmt).

**Welle:** ohne Welle ([`MR-016`](../../../../harness/conventions.md#mr-016--welle-oder-nicht-und-wo-wellenlose-arbeit-geführt-wird): **Bündel?** Ja — beide Liefer-Punkte sind Ausgänge derselben 3×-Lücke; die Ursache-Nennung allein lässt die Klasse ungetragen, die Regel ohne die gemessene Ursache bleibt unbelegt. **Gemeinsames Closure-Kriterium?** Nein — je Punkt sein DoD. **Reaktiv oder gewollt?** Reaktiv — Auslöser ist der 3×-Übertritt des Beobachtungs-Registers.)

**Bezug:** [`LH-QA-01`](../../../../spec/lastenheft.md#lh-qa-01--keine-halluzinierten-gates-f4-f5-f6)
(Beleg-Ebene der Mutations-Messung),
[`ADR-0116`](../../adr/0116-mutations-rot-stempel-je-fall.md) (Rot-Stempel je Fall),
[`MR-071`](../../../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md),
[`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit),
[`AGENTS.md`](../../../../AGENTS.md) §3.6,
Register [`BEO-ALL/neue-isolation-entzahnt-bestehende-waechter`](../observations/BEO-ALL/neue-isolation-entzahnt-bestehende-waechter/observation.md)
(Stand „geplant“ je dieser Kennung), Abgeber
[`slice-mutate-isolation-traeger`](../done/slice-mutate-isolation-traeger.md) §7.

**Berührte Spec-Stellen:** — (die Treiber-Meldung und die Skill-Zeile tragen keine Spec-Kennung; [`spec/spezifikation.md`](../../../../spec/spezifikation.md) nennt `make mutate` nur an der RTM-Zeile.)

**Verantwortlich:** —

**Autor:** Planner (Rolle Planner). **Datum:** 2026-11-30.

---

## 1. Ziel und Abgrenzung

**Ziel:** Zwei Lieferungen aus dem 3×-Übertritt der Klasse
*Neue Isolation entzahnt bestehende Wächter* — belegt an den drei Belegen des
Registers, zuletzt dem Erstlauf-Befund von
`slice-mutate-isolation-traeger` (65 `# verify: full-smoke`-Fälle fielen je
Kopie am Gates-Zug, Verdikt „AUSGANG BAUM“ statt der Ursache „Kopie ohne
Carrier“, während derselbe Baum direkt zweimal Exit 0 fuhr):

1. **Der Treiber nennt die Kopie-Ursache.** Ein Kopie-seitiger Fehlschlag des
   Mutations-Laufs (Basis-Zug, Stufen-Zug, Carrier-Zug der Isolationskopie
   <N>) wird mit der Ursache gemeldet — „Kopie <N> …“ — und nicht dem Baum
   attestiert; ein Befund über dem Baum lautet auf den Baum, ein Befund über
   der Kopie auf die Kopie mit ihrer Nummer. **Herkunfts-Anker:**
   `· seit slice-isolations-umbau-faehrt-waechter-neu-und-nennt-die-ursache` am Meldungs-Zug.
2. **Die Klassen-Regel steht.** „Nach jedem Isolations-Umbau sind die Wächter
   der betroffenen Stelle gegen ihre Mutations-Fälle neu zu fahren, bevor ihr
   Grün als unverändert gelesen wird“ trägt in `.harness/skills/reviewer.md`
   (HIGH-Liste, Form je Baseline-Regelwerk
   `grundlagen-traceability.md` §Herkunfts-Anker). Die Verkörperung ist
   Architect-Arbeit je Modul 8 (Planner → Architect → Planner); der Slice
   trägt den Zielort und den Anker.

**Anlass** (dritter Beleg,
`BEO-ALL/neue-isolation-entzahnt-bestehende-waechter/evidence/slice-mutate-isolation-traeger.md`):
die Isolations-Ausschluss-Menge `ISOLATION_EXCLUDES=(./.harness/state)`
entzahnte die Kopie-Ebene des Mutations-Treibers selbst — die Kopien trugen
weder Carrier noch je-Check-Key-Ablage, die Wachen gegen die
`full-smoke`-Fälle blieben am Baum grün, während die Kopien vor jeder
Mutation scheiterten. Der Mechanik-Ort (Carrier je Kopie, drei Wachen in
`test/mutate-driver.bats`) ist mit dem Abgeber-Slice behoben; offen bleibt:
die Befund-Klasse trägt die Ursache nicht, und die Klassen-Regel steht an
keinem Zielort.

**Ausdrücklich NICHT in diesem Slice** — je Punkt mit Begründung:

- Neue Fall-Anlagen für die drei bestehenden Wachen der Carrier-Ebene —
  Bestand bleibt bewusst stehen: der Abgeber-Slice lieferte je Wache ihren
  Fall (890, 891) je
  [`MR-071`](../../../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md);
  dieser Slice ändert die Meldungs-Attribution, nicht die Wachen.
- Umstellung der Isolation selbst (`ISOLATION_EXCLUDES`,
  `ISOLATION_KEY_EXEMPT`) — es wäre ein anderer Vorgang: die Klasse handelt
  vom Befund der Wächter unter einem Isolations-Umbau, nicht von der Menge.
- Die `full-smoke`-Färbung der 65 Fälle am erwarteten Grund — übernimmt
  [`slice-mutations-faelle-ueber-full-smoke-faerben-am-erwarteten-grund`](slice-mutations-faelle-ueber-full-smoke-faerben-am-erwarteten-grund.md)
  (`open/`); dieser Slice legt der Meldung die Ursache, nicht die
  Erwartungs-Prüfung.

## 2. Definition of Done

- [ ] **LP1 — Ursache je Kopie:** `harness/tools/mutate.sh` meldet einen
      Kopie-seitigen Fehlschlag (Basis-/Stufen-/Carrier-Zug der
      Isolationskopie <N>) mit der Ursache „Kopie <N> …“ statt einem
      Baum-Verdikt; ein Baum-seitiger Fehlschlag meldet weiter den Baum.
      Wache je `test/mutate-driver.bats`: eine Kopie-Meldung ohne
      Ursache-Zeile bricht laut; Fall je
      [`MR-071`](../../../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md)/[`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit)
      entzieht die Ursache-Nennung und färbt den Wächter rot (je Teillauf am
      echten Treiber). **Rot:** eine Kopie <N>, deren Fehlschlag keine
      „Kopie <N>“-Zeile trägt.
- [ ] **LP2 — Regel am Zielort:** die Klassen-Regel steht in
      `.harness/skills/reviewer.md` (HIGH-Liste) mit Herkunfts-Anker
      `· seit slice-isolations-umbau-faehrt-waechter-neu-und-nennt-die-ursache`,
      das Pflichtfeld `liegt in` auf derselben Zeile — die Anker-Paarung
      (Sensor 1, von der Closure-Notiz nach außen) grün. **Rot:** das Feld
      fehlt oder das Ziel trägt den Anker nicht.
- [ ] `make gates` grün.
- [ ] Review durchgeführt, Report unter `docs/reviews/` liegt vor
      (`.harness/skills/reviewer.md`) — kein Self-Review (Modul 8).
- [ ] Closure-Notiz mit Steering-Loop-Lerneintrag.
- [ ] Beobachtungs-Register (`../observations/`) fortgeschrieben — der
      Eintrag `BEO-ALL/neue-isolation-entzahnt-bestehende-waechter` erhält je
      §7 den Ausgang „verkörpert“ (Zielort je LP2, Anker am Zielort) oder
      eine Umplanung mit Grund.
- [ ] Jedes Risiko aus §6 trägt einen Ausgang.
- [ ] Die drei Paarungen (Anker · Folge-Slice · Register) sind getragen —
      im Repo **ohne** Wellen-Betrieb hier geprüft.

## 3. Plan (vor Code)

| Datei / Komponente | Änderungs-Art | Begründung |
|---|---|---|
| `harness/tools/mutate.sh` | update | Verdikt-Attribution: Kopie-Befund nennt „Kopie <N> …“, Baum-Befund den Baum — LP1 |
| `test/mutate-driver.bats` | update | Wache zur Meldungs-Form (positiv: Ursache-Zeile je Kopie; negativ: Meldung ohne Ursache bricht laut) — LP1 |
| `test/mutations/<N>-mutate-ursache-der-kopie.sh` (Nr je freiem Slot je Union) | neu | [`MR-071`](../../../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md)-Anlage entzieht die Ursache-Nennung; `# expect:` je Wache — LP1 |
| `.harness/skills/reviewer.md` | update | HIGH-Liste-Zeile je Herkunfts-Anker-Form — LP2 |

**Ansatz:** die Verdikt-Stelle des Treibers, die je Ergebnis-Typ die Ursache
wählt, liest die Herkunft des Fehlschlags (Kopie-Nummer am Worker, Baum beim
Host-Zug); die Meldungs-Fassung bleibt je Klasse stabil, so dass die
Stempel- und Konsum-Lesungen der Fall-Urteile unverändert lesen.

## 4. Trigger

**Start** (`open` → `next`): Lücken-Folge-Slice zur 3×-Klasse
`BEO-ALL/neue-isolation-entzahnt-bestehende-waechter`, angelegt je §7 der
Closure von
[`slice-mutate-isolation-traeger`](../done/slice-mutate-isolation-traeger.md).

**Rückführungen — vorab benennen, nicht erst im Nachhinein begründen:**

- `in-progress` → `next` (zu groß): die Verdikt-Stelle trägt mehr als zwei
  Herkunfts-Klassen (Kopie/Baum) — Zerlegung je Klasse, nicht still
  weiterfahren.
- `in-progress` → `open` (blockiert): die Kopie-Herkunft eines Fehlschlags
  ist am Treiber-Zug nicht unterscheidbar — Carveout-Frage mit
  Folge-Slice-Kennung, nicht still.

## 5. Closure-Trigger

DoD vollständig — LP1 am echten Treiber gemessen (je Teillauf-Verfahren, kein
Fixture-Grün), die Anker-Paarung von der Closure-Notiz nach außen grün, der
Review-Report unter `docs/reviews/`, die Closure-Notiz trägt den
Lerneintrag; die drei Paarungen prüfen die gerade entstandenen
Register-Einträge.

## 6. Risiken und offene Punkte

- Die Ursache-Zeile wird an der falschen Herkunft gesetzt (Meldung „Kopie
  <N> …“ für einen Baum-Fehlschlag) — der Zug tauscht falsches Verdikt gegen
  falsche Nummer — **Ausgang:** entfallen, wenn die Wache beide Richtungen
  misst (Kopie je Nummer am Worker, Baum am Host-Zug); zeigt sie eine
  Vertauschung, ist der Ausgang **eingetreten** — Folge-Slice
  (Herkunfts-Ampel je Zug) legt die Closure an.
- Die Regel-Zeile in `.harness/skills/reviewer.md` bleibt Prosa ohne
  Prüfpunkte — die Verkörperung trägt dann den Anker, nicht die Pflicht —
  **Ausgang:** weiter offen → Beobachtungs-Register, Beleg je Closure;
  erreicht die Klasse 3×, legt die Closure den Folge-Slice an.

## 7. Closure-Notiz

*(Das Pflichtfeld `liegt in` steht je LP2 auf der Regel-Zeile; die
Closure-Notiz führt die Anker-Paarung von der Notiz nach außen —
Baseline-Regelwerk `grundlagen-traceability.md` §Sensor 1.)*

- **Was hat funktioniert:** <…>
- **Was ging anders als geplant:** <…>
- **Steering-Loop-Eintrag:** Reviewer-Skill <ergänzt>: <die Klassen-Regel>
  — liegt in `<.harness/skills/reviewer.md>`.
  Auslöser: `BEO-ALL/neue-isolation-entzahnt-bestehende-waechter`
  (slice-go-testlauf-bekommt-einen-ressourcendeckel,
  slice-mutations-faelle-305-und-171-bekommen-ihren-zahn-oder-nennen-die-luecke,
  slice-mutate-isolation-traeger — 3×).
- **Beobachtungs-Register (`../observations/`):** <…>
- **Folge-Slices:** <…>
- **Risiken aus §6:** <jedes mit genau einem Ausgang — siehe §6>
- **Drei Paarungen:** <Anker · Folge-Slice · Register, Ergebnis>

## 8. Sub-Area-Prüfungen und Modus-Begründung

**Vorgelagert — Sub-Area-Wahl prüfen:** Zwei Sub-Areas — *Mutations-Treiber*
(`harness/tools/mutate.sh`, `test/mutate-driver.bats`, `test/mutations/`) und
*Reviewer-Skill* (`.harness/skills/reviewer.md`). Beide erfüllen die Schwelle
≥ 2 von 3 Achsen: der Treiber über Konventionen-Dichte
([`MR-071`](../../../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md),
[`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit),
[`ADR-0035`](../../adr/0035-beleg-statt-lauf-und-die-bezugsmenge-des-schluessels.md),
[`ADR-0116`](../../adr/0116-mutations-rot-stempel-je-fall.md) klammern den
Änderungsort), Phase-Reife (Phase 5, in Betrieb) und offene Beobachtung; der
Skill über Konventionen-Dichte (Form je Baseline-Regelwerk
`grundlagen-traceability.md` §Herkunfts-Anker,
[`AGENTS.md`](../../../../AGENTS.md) §3.6 bindet Vertrags-Zeilen) und
Phase-Reife (Phase 5 — versioniert am Gate-Index, im Betrieb).

**Vorgelagert — offene Beobachtungen sichten:**
`BEO-ALL/neue-isolation-entzahnt-bestehende-waechter` (gemergter Stand:
**3 Belege**, `state.md` Stand „geplant“ je dieser Kennung) — genau diese
Lücke ist der Schnitt des Slices; mit LP2 trägt sie ihren Ausgang
„verkörpert“. `BEO-ALL/mutations-fall-wird-von-berechtigter-aenderung-entwaffnet`
(verkörpert je
[`MR-071`](../../../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md))
berührt den Fall-Anker am gleichen Ort — nicht der Gegenstand dieses Slices.
Keine Treffer für die Sub-Area *Reviewer-Skill*.

### Sub-Area: Mutations-Treiber

- **Modus:** BF
- **Konventionen-Dichte:** die Fall-Anlagen-Ebene
  ([`MR-071`](../../../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md),
  [`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit))
  plus [`ADR-0035`](../../adr/0035-beleg-statt-lauf-und-die-bezugsmenge-des-schluessels.md)/[`ADR-0116`](../../adr/0116-mutations-rot-stempel-je-fall.md)
  klammern den Änderungsort.
- **Phase-Reife:** Phase 5 — Treiber und Anlage laufen in Betrieb.
- **Evidenz-/Diskrepanz-Risiko:** die 3×-Klasse steht im Register, Stand
  „geplant“ — mit LP1/LP2 trägt der Slice beide Ausgänge der Lücke.
- **Reconciliation-Aufwand:** ein Treiber-Zug. Graduation-Trigger: keiner —
  die Lücke schließt mit diesem Slice.

### Sub-Area: Reviewer-Skill

- **Modus:** BF
- **Konventionen-Dichte:** die Anker-Form je Baseline-Regelwerk
  `grundlagen-traceability.md` §Herkunfts-Anker;
  [`AGENTS.md`](../../../../AGENTS.md) §3.6 bindet Vertrags-Zeilen —
  verankert, nicht ungeschrieben.
- **Phase-Reife:** Phase 5 — versioniert, im Betrieb.
- **Evidenz-/Diskrepanz-Risiko:** niedrig — die Regel-Zeile folgt der
  dreifach belegten Klasse; Inventur prüft Konformität.
- **Reconciliation-Aufwand:** eine Zeile. Graduation-Trigger: keiner.
