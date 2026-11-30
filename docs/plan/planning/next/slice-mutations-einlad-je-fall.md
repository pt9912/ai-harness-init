# Slice mutations-einlad-je-fall: Einladen je Fall — der Treiber läuft jeden Fall nur an seiner Träger-Datei (Name→Träger-Datei-Map, je einmal je Lauf gebaut)

**Welle:** ohne Welle — die Closure-Bedingung fällt mit der DoD zusammen; ein
Beleg über sie hinaus fehlt (Baseline-Regelwerk `modul-06-roadmap.md`
§Wann Arbeit eine Welle braucht).

**Bezug:** [`LH-QA-01`](../../../../spec/lastenheft.md#lh-qa-01--keine-halluzinierten-gates-f4-f5-f6), [`LH-QA-02`](../../../../spec/lastenheft.md#lh-qa-02--reproduzierbarkeit), [`ADR-0116`](../../adr/0116-mutations-rot-stempel-je-fall.md), [`ADR-0120`](../../adr/0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md), [`MR-014`](../../../../harness/conventions.md#mr-014--ci-auf-frischem-klon-github-actions), [`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit), [`MR-071`](../../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand), [`MR-017`](../../../../harness/conventions.md#mr-017--default-regel-für-emittierte-prüfbereiche-fail-closed)

**Berührte Spec-Stellen:** [`LH-QA-01`](../../../../spec/lastenheft.md#lh-qa-01--keine-halluzinierten-gates-f4-f5-f6) · [`LH-QA-02`](../../../../spec/lastenheft.md#lh-qa-02--reproduzierbarkeit) — die Fall-Läufer
müssen messbar und ohne halluzinierte Deckung bleiben: Ein Fall, der nur
seine Träger-Datei startet, deckt genau den Wächter, den seine Anlage nennt
([`MR-071`](../../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand));
die Spec nennt den Treiber nicht.

**Verantwortlich:** —

**Autor:** Planner (NATS ai-harness-init-w1). **Datum:** 2026-11-30.

---

## 1. Ziel und Abgrenzung

**Ziel:** Der Treiber (`harness/tools/mutate.sh`) baut **je Lauf einmal** eine
Map Fall-Name → Träger-Datei (Bats-Wächter-Datei bzw. Go-Paket) und startet
je Fall-Lauf **nur die Träger-Datei**, die seinen Wächter hält:
`bats --filter <name> test/<träger>.bats` bzw. `go test -run <name> <paket>`
— statt der Suite-Aufrufform über das ganze `test/` bzw. `./...`.
Basis der Messung: Fall-Start 5,24 s (ganz `test/`) gegen 0,52 s (eine
Datei) = **10× je Fall-Start je leichter Klasse**. Fail-closed: Eine Map,
die einen Fall ohne Träger-Datei lässt, bricht den Lauf ab, nicht den Fall
([`MR-017`](../../../../harness/conventions.md#mr-017--default-regel-für-emittierte-prüfbereiche-fail-closed)).

**Ausdrücklich NICHT in diesem Slice:**

- **Die shard-Zuteilung** (Gewichte, Balancierung der Vorlauf-Zeiten) —
  übernimmt `slice-mutations-shard-last-balancing` (liegt in `next/`); die
  Map hier misst Start-Zeiten, sie zählt sie nicht in eine Verteilung.
- **Die Vorabzug-Prüfung der Carrier** (Existenz · Ausführbarkeit ·
  Probe-Instanz vor dem Basis-Vorlauf) — übernimmt
  `slice-mutations-vorabzug-carrier-30s` (liegt in `next/`); der Zug hier
  läuft nach dem Basis-Vorlauf und fässt ihn nicht an.
- **Der Narrow-Zug der `# verify:`-Stufen** — übernimmt
  `slice-mutations-e2e-stufe-narrow-je-fall` (liegt in `next/`); die
  Träger-Datei-Map schaltet die Stufen-Form voller E2E nicht um.

## 2. Definition of Done

- [ ] Die Map steht je Lauf einmal; je Fall-Lauf startet nur seine
      Träger-Datei. Messung dokumentiert: Fall-Start je leichter Klasse von
      5,24 s auf die Ein-Datei-Form (~0,5 s) — Befund im Slice-Abschluss
      gegen die Ausgangsmessung am Plan ([`LH-QA-02`](../../../../spec/lastenheft.md#lh-qa-02--reproduzierbarkeit)).
- [ ] Die Fall-Klasse 872 (Filter-Form am Wächter) trägt die je
      Träger-Datei zugeschnittene Filter-Form; je neuer Filter trägt
      sein je-Fall-Rot — neue Fälle ab **877** (`ls test/mutations/*.sh`;
      858–876 tragen die Merge-Welle), die ohne die Map bzw. die
      zugeschnittene Filter-Form rot liefe ([`AGENTS.md`](../../../../AGENTS.md) §3.6).
- [ ] `make gates` grün; die Selektionsform und ihre Grenze (was eine
      Träger-Datei deckt und was sie nicht deckt) stehen in
      [`harness/sensors/mutate.md`](../../../../harness/sensors/mutate.md).

## 3. Plan (vor Code)

| Datei / Komponente | Änderungs-Art | Begründung |
|---|---|---|
| `harness/tools/mutate.sh` | update | Map je einmal je Lauf (Fall-Name → Träger-Datei); `sensor_lauf`-Zug: je Fall nur `bats --filter <name> test/<träger>.bats` bzw. `go test -run <name> <paket>`; kein Treffer je laut fail-closed ([`MR-017`](../../../../harness/conventions.md#mr-017--default-regel-für-emittierte-prüfbereiche-fail-closed)) |
| `test/mutations/872-*.sh` (Klasse 872) | update | Filter-Form je Wächter an die Map — je Fall trägt die Träger-Datei, die seinen Wächter hält; je Anlage deckt die Form ([`MR-071`](../../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand)) |
| `test/*.bats` + `test/mutations/877-<slug>.sh` | neu / update | je-Fall-Rot je neuer Filter je Fall (neue Fälle ab über dem Bestand, ab 877); Bats-Fall über der Map: fehlende Träger-Datei bricht den Lauf laut ab, nicht leise |

## 4. Trigger

**Start** (`next` → `in-progress`): Implementer-Lauf übernimmt; `git mv`
landet auf dem Hauptzweig, vor der Arbeit.

**Rückführungen:**

- `in-progress` → `next` (zu groß): Die Map verlangt über die zwei Formen
  (Bats / Go) hinaus eine dritte Träger-Klasse (etwa Python-hexslice) — dann
  schneidet die dritte Klasse in ihren eigenen Zug.
- `in-progress` → `open` (blockiert): Die Klassen-Zuordnung je Fall ist
  gegen den Bestand nicht eindeutig lesbar (mehrere Anlagen-Kandidaten
  tragen denselben Filter) — erst Bestands-Klärung, dann Zug.

## 5. Closure-Trigger

DoD vollständig (inkl. Rot-Beleg je neuer Filter) + Review-Schluss
(`docs/reviews/`) + Lerneintrag in §7.

## 6. Risiken und offene Punkte

- Die Map veraltet gegen den Bestand, wenn eine Anlage ihren Träger wechselt
  (Wächter-Datei umbenannt, Filter verschoben) — der Lauf bricht laut
  fail-closed, die Reparatur ist eine Bestand-Anpassung — **Ausgang:**
  bei Closure.
- Die Start-Messung (5,24 s / 0,52 s) trägt nur die leichte Klasse; die
  schwere Klasse (plan_self_contained) kann von der Map kaum gewinnen —
  **Ausgang:** bei Closure.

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

**Vorgelagert — Sub-Area-Wahl prüfen:** *Mutations-Treiber / Fall-Anlagen* —
(1) Strukturregeln am Adaptions-Block
([`MR-071`](../../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand),
[`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit));
(2) testbare Einheit (bats über der Treiber-Kante); (3) eigene Befundform je
Fall. Schwelle ≥ 2 erfüllt.

**Vorgelagert — offene Beobachtungen sichten:** keine Treffer — Lesung des
Registers zum Treiber- und Träger-Thema am 2026-11-30 (`docs/plan/planning/observations/`);
die Docker-Vorlauf-Beobachtung trägt der Vorabzug-Slice, nicht dieser.

### Sub-Area: Mutations-Treiber / Fall-Anlagen

- **Modus:** BF — Bestand (Treiber, `test/mutations/`, je Fall-Anlage) liegt
  in Phase 4; die Doku ([`harness/sensors/mutate.md`](../../../../harness/sensors/mutate.md))
  führt, der Code folgt.
- **Konventionen-Dichte:** [`MR-071`](../../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand),
  [`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit),
  [`MR-017`](../../../../harness/conventions.md#mr-017--default-regel-für-emittierte-prüfbereiche-fail-closed),
  [`ADR-0116`](../../adr/0116-mutations-rot-stempel-je-fall.md).
- **Phase-Reife:** Phase 4 — die Fall-Anlagen sind Bestand des laufenden
  Sensors; der Slice schärft die Start-Form, keinen Neu-Aufbau.
- **Evidenz-/Diskrepanz-Risiko:** niedrig — jede Anlage deckt ihren Wächter
  je `# files:`; die Map ändert den Prüfbereich je Fall nur auf die
  Träger-Datei, die die Anlage ohnehin nennt.
- **Reconciliation-Aufwand:** gering — kein Inventur-Fund; Trigger entfällt.
