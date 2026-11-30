# Slice slice-mutations-range-deckung-hat-einen-waechter: Ein Wächter hält die Range-Deckung der Fall-Auswahl

**Lifecycle:** Der Zustand dieses Slice ist das Verzeichnis, in dem diese
Datei liegt — eines von `open/`, `next/`, `in-progress/`, `done/`. Er
wechselt nur durch `git mv`, siehe
Baseline-Regelwerk `modul-05-planning-harness.md` §Lifecycle als State Machine.

**Welle:** ohne Welle — die Closure-Bedingung fällt mit der DoD zusammen.

**Bezug:**
[`LH-QA-01`](../../../../spec/lastenheft.md#lh-qa-01--keine-halluzinierten-gates-f4-f5-f6) (Scope),
[`ADR-0116`](../../adr/0116-mutations-rot-stempel-je-fall.md) (Festlegung 3 — der
automatisierte Teillauf-Rot-Zug über `make mutate-auswahl`),
[`MR-025`](../../../../harness/conventions.md#mr-025--eine-zahl-im-text-steht-neben-dem-kommando-das-sie-liefert) (Zahl neben ihrem Kommando).

**Berührte Spec-Stellen:**
[`LH-QA-01`](../../../../spec/lastenheft.md#lh-qa-01--keine-halluzinierten-gates-f4-f5-f6) —
die Messmethode „keine halluzinierten Gates" misst je Fall; die Fall-Auswahl
dafür trägt heute keinen Wächter. Der Verweis zeigt **aufwärts**.

**Verantwortlich:** —

**Autor:** Planner. **Datum:** 2026-11-30.

---

## 1. Ziel und Abgrenzung

**Ziel:** Ein Wächter hält die Range-Deckung der Mutations-Fall-Auswahl: ein
`make mutate-auswahl`-Lauf, dessen Range (`<Claim-Commit>..HEAD`) die
Fall-Anlagen seinen Slices nicht sieht, steht nicht mehr laut mit
`0 Fall/Faelle` und Exit 0 — der Wächter färbt rot, wenn die Auswahl über
einem Bestand läuft, der Anlagen zur angefragten Kennung trägt, und die
Menge leer bleibt. Auslöser:
[`BEO-ALL/mutate-auswahl-sieht-anlagen-vor-dem-claim-commit-nie`](../observations/BEO-ALL/mutate-auswahl-sieht-anlagen-vor-dem-claim-commit-nie/observation.md)
(3× — Rekonstruktions-Nachzüge führten den Rot-Beleg je Fall handgefahren,
kein Sensor hält die Range-Deckung).

**Ausdrücklich NICHT in diesem Slice** — je Punkt mit Begründung:

- **Umstellung der Range-Form selbst** (Claim-Commit-Ermittlung,
  `harness/tools/mutate.sh`-Selektion) — anderer Vorgang: der Wächter misst
  die Deckung der bestehenden Form; wie die Range gebildet wird, ändern kann,
  wer sie ändert — dann ändert der Wächter mit.
- **Der CI-Branch-Lauf (`make mutate-branch`, `mutate-branch.yml`)** —
  Schicht-Abgrenzung: er verbraucht die Auswahl-Ausgabe, die Lesart der
  Reichweiten (Shard/Teillauf) trägt
  [`harness/sensors/mutate.md`](../../../../harness/sensors/mutate.md) §CI-Branch.

## 2. Definition of Done

- [ ] **Wächter am Auswähl-Lauf:** ein
      [MR-071](../../../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md)-Fall-Anlage-Muster
      misst die Auswahl-Lesung (`harness/tools/` am realen Aufruf): eine
      angefragte Kennung, deren Fall-Anlagen im Bestand liegen, aber aus der
      berechneten Menge herausfallen, färbt rot statt der leeren Menge mit
      Exit 0. **Rot:** die Anlage wandert aus der Range und keine Wache
      springt an; die leere Menge läuft laut und eine Wache bleibt grün.
- [ ] **Doku:** [`harness/sensors/mutate.md`](../../../../harness/sensors/mutate.md)
      §CI-Branch trägt den Wächter je Ist-Form (was er hält, was er nicht
      hält) — `seit slice-mutations-range-deckung-hat-einen-waechter`.
- [ ] `make gates` grün.
- [ ] Review durchgeführt, Report unter `docs/reviews/` liegt vor —
      Rollenwechsel nach Schritt 8 des Minimal Agent Workflow, kein
      Self-Review (Modul 8).
- [ ] Beobachtungs-Register fortgeschrieben — der
      [`BEO-ALL/mutate-auswahl-sieht-anlagen-vor-dem-claim-commit-nie`](../observations/BEO-ALL/mutate-auswahl-sieht-anlagen-vor-dem-claim-commit-nie/observation.md)-Stand
      trägt den Wächter je Verifikation; keine neue Beobachtung angefallen ist
      ebenfalls eine Antwort und wird in §7 notiert.
- [ ] Jedes Risiko aus §6 trägt einen Ausgang.
- [ ] Die drei Paarungen (Anker · Folge-Slice · Register) sind getragen.

## 3. Plan (vor Code)

| Datei / Komponente | Änderungs-Art | Begründung |
|---|---|---|
| `test/mutations/` (eine Anlage) | neu | [MR-071](../../../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md)-Anlage über die Auswahl-Lesung |
| `test/mutate*.bats` | update | Der Rot am realen Aufruf — leere Menge bei liegender Anlage wird laut, die Wache färbt |
| `harness/sensors/mutate.md` | update | §CI-Branch: der Wächter je Ist-Form |

## 4. Trigger

**Start** (`next` → `in-progress`): ein Implementer-Lauf übernimmt; beim
Übergang setzt `Verantwortlich:` Person und Zweig, der Move landet auf dem
Hauptzweig, vor der Arbeit.

**Rückführungen — vorab benennen, nicht erst im Nachhinein begründen:**

- `in-progress` → `next` (zu groß): der Wächter verlangt eine Änderung an
  der Range-Form selbst — dann ist die Ermittlung ein eigener
  Liefer-Gegenstand; dieser Slice schneidet auf den Wächter zurück.
- `in-progress` → `open` (blockiert): die Auswahl-Form driftet
  ([ADR-0116](../../adr/0116-mutations-rot-stempel-je-fall.md) Festlegung 3),
  sodass der Wächter gegen eine Form baut, die am Merge nicht mehr liegt.

## 5. Closure-Trigger

DoD vollständig (Wächter je realer Aufruf rot gesehen, nicht nur die grüne
Suite) + `make gates` grün + Review-Report unter `docs/reviews/` +
Closure-Notiz mit Lerneintrag; jedes Risiko aus §6 mit Ausgang. Wellenlos:
die drei Paarungen trägt die §7 selbst.

## 6. Risiken und offene Punkte

- Der Wächter misst die Fixture statt der realen Anlagelage — der Fall ist
  über eine nachgebaute Anlage gehalten, während die reale Range-Deckung
  unbeobachtet bleibt — **Ausgang:** <eingetreten → der Fall misst am realen
  Bestand je `[AGENTS.md §3.6](../../../../AGENTS.md)` — rote Rotation am
  reale Anlage, nicht nur am Nachbau; sonst weiter offen →
  `BEO-ALL/mutate-auswahl-sieht-anlagen-vor-dem-claim-commit-nie` im Register>
- Die leere Menge ist legitim (kein Fall im Scope) — der Wächter färbt einen
  berechtigt leeren Lauf rot und fälscht eine Messung — **Ausgang:**
  <entfallen zu begründen, wenn der Wächter nur über einer angefragten
  Kennung mit liegenden Anlagen urteilt; sonst eingetreten → Folge-Slice>

## 7. Closure-Notiz

- **Was hat funktioniert:** <…>
- **Was ging anders als geplant:** <…>
- **Steering-Loop-Eintrag:** <…>
- **Beobachtungs-Register (`../observations/`):** <evidence-Datei je zitiertem Treffer oder „keine Beobachtung angefallen">
- **Folge-Slices:** <slice-<Kennung> (<Titel>) — ist eine Datei in `open/`>
- **Risiken aus §6:** <jedes mit genau einem Ausgang — siehe §6>
- **Drei Paarungen:** <Anker · Folge-Slice · Register, Ergebnis>

## 8. Sub-Area-Prüfungen und Modus-Begründung

**Vorgelagert — Sub-Area-Wahl prüfen:** Eine Sub-Area „Mutations-Auswahl"
(`harness/tools/`-Selektion + `test/mutations/`-Anlagen + `test/mutate*.bats`
+dokumentierte Sensors-Seite). Drei Achsen: Konventionen-Dichte
([MR-071](../../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand),
[MR-090](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit),
[MR-025](../../../../harness/conventions.md#mr-025--eine-zahl-im-text-steht-neben-dem-kommando-das-sie-liefert)),
Phase-Reife (Phase 5 — der Lauf fährt produktiv in CI), Evidenz-Risiko (ein
Eintrag der Auswahl-Klasse trägt 3× Belege im Register) — Schwelle ≥ 2
erfüllt.

**Vorgelagert — offene Beobachtungen sichten:** Register durchgegangen:
[`BEO-ALL/mutate-auswahl-sieht-anlagen-vor-dem-claim-commit-nie`](../observations/BEO-ALL/mutate-auswahl-sieht-anlagen-vor-dem-claim-commit-nie/observation.md)
direkt getroffen (dieser Slice ist seine Ausgangs-Antwort);
[`BEO-ALL/rot-stempel-zug-haelt-keinen-eigenen-waechter`](../observations/BEO-ALL/rot-stempel-zug-haelt-keinen-eigenen-waechter/observation.md)
Rand-Berührung (Stempel-Klasse, nicht Range-Klasse), sonst keine Treffer
dieser Sub-Area.

### Sub-Area: Mutations-Auswahl

- **Modus:** BF — die Auswahl-Form ist Code und trägt den Vertrag; die
  Doku folgt der Implementation.
- **Konventionen-Dichte:** hoch ([MR-071](../../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand),
  [MR-090](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit),
  [MR-025](../../../../harness/conventions.md#mr-025--eine-zahl-im-text-steht-neben-dem-kommando-das-sie-liefert),
  [ADR-0116](../../adr/0116-mutations-rot-stempel-je-fall.md)).
- **Phase-Reife:** Phase 5 — der Auswahl-Lauf fährt produktiv in CI und über
  `make mutate-greift` in `make gates`.
- **Evidenz-/Diskrepanz-Risiko:** der
  [`BEO-ALL/mutate-auswahl-sieht-anlagen-vor-dem-claim-commit-nie`](../observations/BEO-ALL/mutate-auswahl-sieht-anlagen-vor-dem-claim-commit-nie/observation.md)-Eintrag
  trägt ihn — Code-Bestand (Anlagen im Baum) und Doku-Aussage (Menge je
  Range) weichen sichtbar, ohne dass ein Sensor meldet.
- **Reconciliation-Aufwand:** gering — kein Inventur-Fund; Folgetrigger ist
  das Risiko „Fixture statt realer Anlagelage" (§6), sonst Graduation.
