# Slice mutations-vorabzug-carrier-30s: Der Mutations-Treiber prüft die Carrier vor dem Basis-Vorlauf — Existenz · Ausführbarkeit · Probe-Instanz, fail-closed je benannter Form

**Welle:** ohne Welle — die Closure-Bedingung fällt mit der DoD zusammen; ein
Beleg, der über sie hinausgeht, fehlt (Baseline-Regelwerk
`modul-06-roadmap.md` §Wann Arbeit eine Welle braucht).

**Bezug:** [`LH-QA-01`](../../../../spec/lastenheft.md#lh-qa-01--keine-halluzinierten-gates-f4-f5-f6), [`LH-QA-02`](../../../../spec/lastenheft.md#lh-qa-02--reproduzierbarkeit), [`ADR-0120`](../../adr/0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md), [`ADR-0116`](../../adr/0116-mutations-rot-stempel-je-fall.md), [`ADR-0109`](../../adr/0109-gates-lauefer-docker-los-image-weg-opt-in.md), [`MR-014`](../../../../harness/conventions.md#mr-014--ci-auf-frischem-klon-github-actions), [`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit), [`MR-071`](../../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand)

**Berührte Spec-Stellen:** [`LH-QA-01`](../../../../spec/lastenheft.md#lh-qa-01--keine-halluzinierten-gates-f4-f5-f6) · [`LH-QA-02`](../../../../spec/lastenheft.md#lh-qa-02--reproduzierbarkeit) — die Lastenheft-Zusagen
(halluzinierte Gates ausgeschlossen; reproduzierbare Läufer) tragen beide
Kanten des Slices. Die Carrier-Form selbst liegt an
[`ADR-0109`](../../adr/0109-gates-lauefer-docker-los-image-weg-opt-in.md),
die Treiber-Form an [`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit); die Spec nennt
den Treiber nicht.

**Verantwortlich:** —

**Autor:** Planner (NATS ai-harness-init-w1). **Datum:** 2026-11-30.

---

## 1. Ziel und Abgrenzung

**Ziel:** Ein Vorabzug im Mutations-Treiber (`harness/tools/mutate.sh`)
prüft **vor** dem Basis-Vorlauf (grün-Vorlauf, [`ADR-0120`](../../adr/0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md))
die zwei Carrier-Pfade — `DCHECK_CARRIER`/`A_CHECK_CARRIER` je Umgebung — je
Existenz, je Ausführbarkeit und je Probe-Instanz (je `--version`-Form); an
einem Fehlschlug endet der Lauf **sofort** fail-closed und benennt die Form
des Fehlschlags (Prüfart · Pfad · Probe-Ausgang). Basis der Messung: die
Befund-Fähre 46367190034 brauchte ~9 min Wanduhr, um an der ersten
carrier-gebundenen Stufe mit „kein Ergebnis im Log" je Fall zu sterben.

**Ausdrücklich NICHT in diesem Slice:**

- **Die Carrier-Form selbst bleibt, wie sie ist** (Pfade, Binär-Ablage,
  [`ADR-0109`](../../adr/0109-gates-lauefer-docker-los-image-weg-opt-in.md)-Bindung) — *anderer Vorgang*: der Vorabzug prüft den Bestand,
  er entscheidet ihn nicht.
- **Der Grün-Vorlauf wird nicht umgebaut** (Basis-Suite einmal je Lauf,
  [`ADR-0120`](../../adr/0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md))
  — *Schicht-Abgrenzung*: der Vorabzug läuft davor und fässt ihn an keiner
  Stelle an; eine Änderung seiner Form ist ein Folge-ADR, kein Zug hier.
- **Kein je-Fall-Zaehl- oder Filter-Zug** — je-Fall-Start und Träger-Datei-
  Selektionsform übernimmt `slice-mutations-einlad-je-fall` (liegt in
  `next/`, nimmt den Gegenstand in §1); auch der Zuteilungs-Zug liegt dort
  bzw. in `slice-mutations-shard-last-balancing`.

## 2. Definition of Done

- [ ] Der Treiber endet an einem Carrier-Fehlschlag (fehlt · nicht
      ausführbar · Probe schweigt) **vor** dem Basis-Vorlauf mit der
      benannten Form (Prüfart, Carrier-Pfad, Probe-Ausgang) — Bats-Fall über
      dem Workflow-Nachbau, der ohne die Vorabzug-Schaltung rot liefe
      ([`AGENTS.md`](../../../../AGENTS.md) §3.6, rot je Form).
- [ ] Der Grün-Pfad bleibt messbar unverändert: alle Bestands-Fälle laufen
      unverändert grün; der Vorabzug schaltet keinen Zahn um und keinen
      Vorlauf-Zug ab (`make mutate` mit liegendem Carrier, Fall-Set
      unverändert).
- [ ] `make gates` grün; die Grenze der Vorabzug-Prüfung steht in
      [`harness/sensors/mutate.md`](../../../../harness/sensors/mutate.md)
      (was sie prüft, was nicht).

## 3. Plan (vor Code)

| Datei / Komponente | Änderungs-Art | Begründung |
|---|---|---|
| `harness/tools/mutate.sh` | update | Vorabzug-Zug vor dem Basis-Vorlauf-Zug ([`ADR-0120`](../../adr/0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md)): je Carrier-Pfad Existenz + Ausführbarkeit + eine Probe-Instanz (`--version`); je Fehlschlag sofortiges Ende mit benannter Form, fail-closed ([`MR-017`](../../../../harness/conventions.md#mr-017--default-regel-für-emittierte-prüfbereiche-fail-closed)) |
| `test/mutate-driver.bats` (oder eigener Bats-Fall unter `test/`) | update | je Form je Workflow-Nachbau (§3.6): Carrier fehlt / nicht ausführbar / Probe schweigt — je eigener Fall, rot ohne die Schaltung |
| `test/mutations/877-<slug>.sh` | neu | Mutations-Fall ab **877** — der Bestand endet bei 876 (858–876 tragen die Merge-Welle); Anlage hält den Vorabzug-Zug je `# files:` ([`MR-071`](../../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand)), Anker am Commit ([`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit)) |

## 4. Trigger

**Start** (`next` → `in-progress`): Implementer-Lauf übernimmt; der `git mv`
landet auf dem Hauptzweig, vor der Arbeit (WIP-Limit je Lauf je Slot).

**Rückführungen:**

- `in-progress` → `next` (zu groß): Die Probe-Instanz verlangt mehr als eine
  Binär-Kante (etwa ein versionsspezifisches Skelett je Stufe) — dann liegt
  hier zwei Züge, und der zweite schneidet ab.
- `in-progress` → `open` (blockiert): Die Carrier-Binaries liegen am
  `make traeger-fetch`-Zug ([`ADR-0109`](../../adr/0109-gates-lauefer-docker-los-image-weg-opt-in.md))
  und der Netzzug fällt dauerhaft aus — Carveout-Prüfung, bis dahin offen.

## 5. Closure-Trigger

DoD vollständig (inkl. Rot-Beleg je Form je §3.6) + Review-Schluss
(`docs/reviews/`) + Lerneintrag in §7.

## 6. Risiken und offene Punkte

- Die `--version`-Probe trägt nicht je Carrier-Fassung (Fassungs-Wechsel
  ändert die Ausgangsform je Probe) — **Ausgang:** bei Closure
  (eingetreten → Folge-Slice je Fassungs-Form · entfallen mit Grund ·
  weiter offen ins Register).
- Der Vorabzug verlängert jeden Grün-Lauf um die Probe-Zeiten (zwei
  Binär-Proben je Lauf) — **Ausgang:** bei Closure.
- Ein Umgebungs-Ausfall am Carrier wird vom Vorabzug benannt statt als
  Verdeckungs-Fehler — Anlass-Klasse steht im Register
  (`BEO-ALL/docker-aussetzer-im-vorlauf-wird-als-falscher-grund-gemeldet`);
  dieser Zug schärft genau diese Kante — **Ausgang:** bei Closure.

## 7. Closure-Notiz

*(fällt bei Closure — Reihenfolge: vor dem `git mv` füllen, Paarungen danach.)*

- **Was hat funktioniert:**
- **Was ging anders als geplant:**
- **Steering-Loop-Eintrag:**
- **Beobachtungs-Register (`../observations/`):**
- **Folge-Slices:**
- **Risiken aus §6:**
- **Drei Paarungen:** (kein Wellen-Betrieb — Anker · Folge-Slice · Register)

## 8. Sub-Area-Prüfungen und Modus-Begründung

**Vorgelagert — Sub-Area-Wahl prüfen:** *Mutations-Treiber* — (1)
Strukturregeln am Adaptions-Block verankert
([`MR-071`](../../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand),
[`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit),
Sensor-Text [`harness/sensors/mutate.md`](../../../../harness/sensors/mutate.md));
(2) testbare Einheit (bats über dem Treiber); (3) eigene Fehlerform je
Treiber-Befund. Schwelle ≥ 2 erfüllt.

**Vorgelagert — offene Beobachtungen sichten:** Getroffen:
`BEO-ALL/docker-aussetzer-im-vorlauf-wird-als-falscher-grund-gemeldet` —
dort „benannt, nicht gezählt"; dieser Slice greift genau die benannte Kante
(Nacht-Vorlauf-Fehlgrund wird beim Carrier-Ausfall benannt statt
verdeckend), **der Zähler folgt aus der Evidenz-Datei dieser Closure**.

### Sub-Area: Mutations-Treiber

- **Modus:** BF — Bestand (`mutate.sh`, `test/mutations/`, Bats-Hüllen) liegt
  in Phase 4 (Qualität); die Doku ([`harness/sensors/mutate.md`](../../../../harness/sensors/mutate.md))
  führt, der Code folgt an der beschriebenen Kante.
- **Konventionen-Dichte:** [`MR-071`](../../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand),
  [`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit),
  [`MR-017`](../../../../harness/conventions.md#mr-017--default-regel-für-emittierte-prüfbereiche-fail-closed),
  [`ADR-0116`](../../adr/0116-mutations-rot-stempel-je-fall.md),
  [`ADR-0120`](../../adr/0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md) —
  die Kanten des Treibers tragen je einen verankerten Träger.
- **Phase-Reife:** Phase 4 — Gates stehen; der Vorabzug ist eine
  Schärfung der Kante in deren Bestand, kein Neu-Aufbau.
- **Evidenz-/Diskrepanz-Risiko:** niedrig — Code und Sensor-Doku ändern am
  selben Zug; beide Richtungen werden von den je-Check-Keys des
  Doku-Gates gelesen.
- **Reconciliation-Aufwand:** gering — kein Inventur-Fund; Trigger
  entfällt (keine Graduation).
