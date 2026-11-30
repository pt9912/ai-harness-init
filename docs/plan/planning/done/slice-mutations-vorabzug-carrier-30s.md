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

**Verantwortlich:** pt9912 (Zweig slice-mutations-vorabzug-carrier-30s)

**Autor:** Planner (NATS ai-harness-init-w1). **Datum:** 2026-11-30.

---

## 1. Ziel und Abgrenzung

**Ziel:** Ein Vorabzug im Mutations-Treiber (`harness/tools/mutate.sh`)
prüft **vor** dem Basis-Vorlauf (grün-Vorlauf, [`ADR-0120`](../../adr/0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md))
die zwei Carrier-Pfade — `DCHECK_CARRIER`/`A_CHECK_CARRIER` je Umgebung — je
Existenz, je Ausführbarkeit und je Probe-Instanz (je `--help`-Form); an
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

- [x] Der Treiber endet an einem Carrier-Fehlschlag (fehlt · nicht
      ausführbar · Probe schweigt) **vor** dem Basis-Vorlauf mit der
      benannten Form (Prüfart, Carrier-Pfad, Probe-Ausgang) — Bats-Fall über
      dem Workflow-Nachbau, der ohne die Vorabzug-Schaltung rot liefe
      ([`AGENTS.md`](../../../../AGENTS.md) §3.6, rot je Form). **Beleg:**
      rot je Form frisch gesehen (Entzug des Vorabzug-Zugs färbt 5/5 Wachen
      rot, exakt zurückgesetzt, Baum clean) —
      [Verifikations-Bericht](../../../reviews/2026-11-30-slice-mutations-vorabzug-carrier-30s-verify.md).
- [x] Der Grün-Pfad bleibt messbar unverändert: alle Bestands-Fälle laufen
      unverändert grün; der Vorabzug schaltet keinen Zahn um und keinen
      Vorlauf-Zug ab (`make mutate` mit liegendem Carrier, Fall-Set
      unverändert). **Beleg geteilt:** lokal die Block-Gruppe
      Carrier-Vorabzug 5/5 grün (Wache 5, Basis-Zug test-bats-Suite grün in
      der Isolationskopie,
      [Verifikations-Bericht](../../../reviews/2026-11-30-slice-mutations-vorabzug-carrier-30s-verify.md));
      die **„alle Bestands-Fälle“**-Hälfte trägt der CI-/Nacht-Lauf
      ([`mutate.yml`](../../../../.github/workflows/mutate.yml), Stufe
      Post-integration) — nicht lokal belegt, vermerkt in §7.
- [x] `make gates` grün (Exit 0 am Prüfstand `361ac4de`, Fast-Pfad je
      [`ADR-0108`](../../adr/0108-stempel-synthese-je-check-pruefgegenstand.md));
      die Grenze der Vorabzug-Prüfung steht in
      [`harness/sensors/mutate.md`](../../../../harness/sensors/mutate.md)
      (was sie prüft, was nicht).

## 3. Plan (vor Code)

| Datei / Komponente | Änderungs-Art | Begründung |
|---|---|---|
| `harness/tools/mutate.sh` | update | Vorabzug-Zug vor dem Basis-Vorlauf-Zug ([`ADR-0120`](../../adr/0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md)): je Carrier-Pfad Existenz + Ausführbarkeit + eine Probe-Instanz (`--help`); je Fehlschlag sofortiges Ende mit benannter Form, fail-closed ([`MR-017`](../../../../harness/conventions.md#mr-017--default-regel-für-emittierte-prüfbereiche-fail-closed)) |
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
  ändert die Ausgangsform je Probe) — **Ausgang bei Closure: entfallen** —
  der Lauf misst die Probe je `--help`-Form (beide Carrier-Binaries
  antworten auf `--help` mit Exit 0, `--version` kennen sie nicht — Review
  F-1; der Plan-Wortlaut zieht in diesem Commit nach); ein veraltetes Binary
  am richtigen Pfad geht durch und ist als Grenze benannt
  ([`harness/sensors/mutate.md`](../../../../harness/sensors/mutate.md),
  Fall-877-Kopf) — die Pin-Richtigkeit trägt der Fetch-Zug je Digest-Kette
  ([`ADR-0109`](../../adr/0109-gates-lauefer-docker-los-image-weg-opt-in.md)).
- Der Vorabzug verlängert jeden Grün-Lauf um die Probe-Zeiten (zwei
  Binär-Proben je Lauf) — **Ausgang bei Closure: entfallen** — gemessen
  2–4 ms je Binary
  ([Verifikations-Bericht](../../../reviews/2026-11-30-slice-mutations-vorabzug-carrier-30s-verify.md));
  gegen die Messbasis (9 min Wanduhr bis zur ersten carrier-gebundenen
  Stufe) unerheblich.
- Ein Umgebungs-Ausfall am Carrier wird vom Vorabzug benannt statt als
  Verdeckungs-Fehler — Anlass-Klasse steht im Register
  (`BEO-ALL/docker-aussetzer-im-vorlauf-wird-als-falscher-grund-gemeldet`);
  dieser Zug schärft genau diese Kante — **Ausgang bei Closure: entfallen**
  — die Kante der Klasse ist verkörpert und trägt in
  [`harness/tools/mutate.sh`](../../../../harness/tools/mutate.sh) ihren
  Anker `seit slice-mutate-treiber-host-modi`; dieser Vorgang erweitert die
  Ursachentrennung um die Carrier-Vorbedingung (Exit 4, je Form benannt,
  vor dem Basis-Vorlauf) und legt seinen Beleg im Register ab (Zähler 4,
  siehe §7).

## 7. Closure-Notiz

Gefüllt vor dem `git mv` (Rolle Planner, 2026-11-30); die drei Paarungen
fahren in einem eigenen Commit nach dem Move. Quellen: der
[Verifikations-Bericht](../../../reviews/2026-11-30-slice-mutations-vorabzug-carrier-30s-verify.md)
(Prüfstand `361ac4de`) und der
[Review-Report](../../../reviews/2026-11-30-slice-mutations-vorabzug-carrier-30s.md)
(0 HIGH · 0 MEDIUM · 3 LOW · 2 INFO — F-2 im Commit `361ac4de` nachgezogen;
F-1 und F-3 im Commit dieser Closure).

- **Was hat funktioniert:** die Vorabzug-Kette trägt — je Carrier-Pfad
  (`DCHECK_CARRIER`/`A_CHECK_CARRIER`) Existenz · Ausführbarkeit ·
  Probe-Instanz, je Form benannter Abbruch Exit 4 (**fehlt · nicht
  ausführbar · Probe schweigt**), geschaltet vor Fall-Selektion,
  Beleg-Lesung, Beleg-Entwertung, Isolationskopie und Basis-Vorlauf; rot je
  Form frisch gesehen (Entzug des Vorabzug-Zugs färbt die Block-Gruppe 5/5
  rot, exakt zurückgesetzt, Baum clean); Fall 877 Grün (Exit 0), der
  [`MR-071`](../../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand)-Anker
  trifft die reale Quell-Zeile; Probe-Kosten gemessen 2–4 ms je Binary.
- **Was ging anders als geplant:** (1) Probe-Form — der Plan nannte
  `--version`, der Lauf misst `--help`; die Plan-Form ging am realen Binary
  fehl (Review F-1 LOW, Plan-Nachzug in diesem Commit). (2) Gebaut über §3
  hinaus — CI-Zeile in
  [`mutate.yml`](../../../../.github/workflows/mutate.yml) (der a-check-Carrier
  wird je CI-Lauf neben dem d-check-Carrier abgelegt) und zwei Wachen über
  die drei Form-Fälle hinaus: Ordnungs-Zug (bei totem Carrier ruft der
  Basis-Vorlauf kein `make`) und Grün-Pfad-Zahn — zielkohärent, kein
  Befund. (3) Die **„alle Bestands-Fälle“**-Hälfte des DoD-2 ist lokal
  nicht belegt — sie trägt der CI-/Nacht-Lauf (Stufe Post-integration,
  [`mutate.yml`](../../../../.github/workflows/mutate.yml)); lokal belegt
  ist die Block-Gruppe 5/5. (4) Der Fall-877-Lauf meldete ein Aufräum-Race
  am Lock des Treiber-Workers — laut, ohne Verdikt-Wirkung, Bestand
  außerhalb der `# files:` dieses Slices → Neuanlage im Register (unten),
  nicht verworfen.
- **Steering-Loop-Eintrag:** geschärfte Regel — **der Mutations-Treiber
  belegt die Carrier je Existenz · Ausführbarkeit · Probe je `--help`-Form,
  bevor der Basis-Vorlauf `make` ruft; ein Carrier-Ausfall stirbt je Form
  benannt (Exit 4) am Anfang des Laufs, nicht still an der ersten
  carrier-gebundenen Stufe (~9 min Wanduhr bis zur „kein Ergebnis im
  Log“-Klasse).** Pflichtfeld: `liegt in harness/tools/mutate.sh` — der
  Anker `seit slice-mutations-vorabzug-carrier-30s` steht am Vorabzug-Zug
  (Kommentar über der Funktion, je Anker-Regel wohlformuliert).
- **Beobachtungs-Register (`../observations/`):**
  [`BEO-ALL/docker-aussetzer-im-vorlauf-wird-als-falscher-grund-gemeldet`](../observations/BEO-ALL/docker-aussetzer-im-vorlauf-wird-als-falscher-grund-gemeldet/state.md)
  — der Vorabzug erweitert die Ursachentrennung um die Carrier-Vorbedingung
  (Beleg
  [`evidence/slice-mutations-vorabzug-carrier-30s.md`](../observations/BEO-ALL/docker-aussetzer-im-vorlauf-wird-als-falscher-grund-gemeldet/evidence/slice-mutations-vorabzug-carrier-30s.md),
  Zähler 4); Neuanlage
  [`BEO-ALL/mutations-treiber-worker-raeumt-die-light-lock-scheiternd`](../observations/BEO-ALL/mutations-treiber-worker-raeumt-die-light-lock-scheiternd/state.md)
  (Beleg dieser Closure, Zähler 1, unter der Schwelle).
- **Folge-Slices:** keiner aus dieser Closure — die drei offenen
  Geschwister des Planungs-Schnitts (je-Fall-Anlage · Shard-Last ·
  E2E-Narrow) liegen bereits. **Offene Punkte:** der CI-Branch-Nachzug
  (`make mutate-auswahl`/Push, Branch
  `mutate/slice-mutations-vorabzug-carrier-30s-53a125c4`) braucht den
  ausdrücklichen Auftrag des Menschen; die je-Check-Keys des
  Verifikations-Laufs blieben uncommitted und wurden von dieser Closure
  nicht berührt — die Keys des Gates-Endlaufs kommen je
  [`ADR-0111`](../../adr/0111-ci-stempel-eingecheckt-committed-je-check-keys.md)
  mit der Keys-Abgabe nach.
- **Risiken aus §6:** je drei Ausgänge, je Zeile in §6 — Probe-Fassungsform
  entfallen (Grund je §6) · Probe-Zeiten entfallen (gemessen 2–4 ms je
  Binary) · Umgebungs-Ausfall-Kante entfallen mit Register-Beleg (Zähler 4).
- **Drei Paarungen:** (kein Wellen-Betrieb — Anker · Folge-Slice ·
  Register) **geprüft am 2026-11-30, nach dem `git mv`** — Anker:
  `harness/tools/mutate.sh` existiert ab Repo-Wurzel und trägt den Anker
  `seit slice-mutations-vorabzug-carrier-30s` (grep: 1 Treffer) ·
  Folge-Slice: die Geschwister, die §1 nennt
  (`slice-mutations-einlad-je-fall`,
  `slice-mutations-shard-last-balancing`), existieren je als Datei unter
  `next/` · Register: die zwei genannten Einträge tragen je ein nicht
  leeres `evidence/` (4 und 1 Beleg) — zweite Hälfte über das ganze
  Register: 2 Verzeichnisse ohne Beleg (`evidence/*.md` leer), namentlich
  `BEO-ALL/einstiegs-datei-weicht-von-der-pflichtgliederung-ab` und
  `BEO-ALL/konsum-skizze-traegt-adresse-ohne-slice-datei`; nicht als
  getragen behauptet.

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
