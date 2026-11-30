# Slice mutations-shard-last-balancing: Die shard-Zuteilung liest reale Vorlauf-Zeiten statt der Klassen-Heuristik — Gewicht je Fall, langsammster Shard minimiert

**Welle:** ohne Welle — die Closure-Bedingung fällt mit der DoD zusammen; ein
Beleg über sie hinaus fehlt (Baseline-Regelwerk `modul-06-roadmap.md`
§Wann Arbeit eine Welle braucht).

**Bezug:** [`LH-QA-01`](../../../../spec/lastenheft.md#lh-qa-01--keine-halluzinierten-gates-f4-f5-f6), [`LH-QA-02`](../../../../spec/lastenheft.md#lh-qa-02--reproduzierbarkeit), [`ADR-0116`](../../adr/0116-mutations-rot-stempel-je-fall.md), [`ADR-0114`](../../adr/0114-mutations-gruen-vorlauf-je-driftfaecher.md), [`MR-014`](../../../../harness/conventions.md#mr-014--ci-auf-frischem-klon-github-actions), [`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit), [`MR-071`](../../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand), [`MR-017`](../../../../harness/conventions.md#mr-017--default-regel-für-emittierte-prüfbereiche-fail-closed)

**Berührte Spec-Stellen:** [`LH-QA-01`](../../../../spec/lastenheft.md#lh-qa-01--keine-halluzinierten-gates-f4-f5-f6) · [`LH-QA-02`](../../../../spec/lastenheft.md#lh-qa-02--reproduzierbarkeit) — die Zuteilung verteilte
Befund-Läufer ([`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit));
eine Heuristik, die die reale Last verdeckt, ist genau die
Halluzinierungs-Klasse auf der Verteilungs-Ebene. Die Spec nennt die
shard-Achse nicht.

**Verantwortlich:** —

**Autor:** Planner (NATS ai-harness-init-w1). **Datum:** 2026-11-30.

---

## 1. Ziel und Abgrenzung

**Ziel:** Die Zuteilung (`zuteilen` in `harness/tools/mutate-auswahl.sh`)
liest **reale Vorlauf-Zeiten je Fall** statt der reinen Klassen-Heuristik
(`fall_gewicht` je Modus): Die Gewichte werden je Fall-Läufen der ersten
Züge gemessen und je Anlagen-Klasse geschätzt, je Bestands-Änderung
fortgeschrieben; die Balancierung (awk-LGS über `last[]`) bleibt als Zug
bestehen und minimiert den langsammsten Shard über die gemessene Eingabe.
Basis der Messung: die 61-Fall-Fähre endete mit **8–11 min Streuung je
Shards** (04:54:00–04:58:02, je Run 46355302640).

**Ausdrücklich NICHT in diesem Slice:**

- **Die je-Fall-Start-Form** (Name→Träger-Datei-Map, Ein-Datei-Start je
  Fall) — übernimmt `slice-mutations-einlad-je-fall` (liegt in `next/`);
  dieser Slice verteilt Fälle, er startet sie nicht anders.
- **Die Carrier-Vorabzug-Prüfung** — übernimmt
  `slice-mutations-vorabzug-carrier-30s` (liegt in `next/`); die
  Vorlauf-Zeiten hier werden je bestehender Vorlauf-Form gemessen.
- **Die CI-Verdrahtung des shard-Zugs** (Matrix, Ergebnis-Job,
  [`MR-014`](../../../../harness/conventions.md#mr-014--ci-auf-frischem-klon-github-actions)-Push-Form) —
  Bestand bleibt bewusst stehen; sie trägt den Zug bereits, ihre
  Umstellung wäre ein anderer Vorgang.

## 2. Definition of Done

- [ ] `zuteilen` liest je Fall ein gemessenes bzw. je Anlagen-Klasse
      geschätztes Vorlauf-Gewicht; die Reihenfolge des langsammsten Shards
      ist gegen die Klassen-Heuristik gemessen kürzer — Dokumentation: je
      Wiederholungsmessung am 61-Fall-Set, Streuung gegen die Ausgangsmessung
      8–11 min am Plan ([`LH-QA-02`](../../../../spec/lastenheft.md#lh-qa-02--reproduzierbarkeit)).
- [ ] Fail-closed je fehlendem Gewicht: Ein Fall ohne messbares/geschätztes
      Gewicht fällt auf die Klassen-Heuristik zurück und **benennt** den
      Rückfall im Lauf-Protokoll — kein stiller Auswechsel des Gewichts;
      je-Fall-Rot je neuer Ordnung: neue Fälle ab **877**, die ohne die
      gemessenen Gewichte rot liefe ([`AGENTS.md`](../../../../AGENTS.md) §3.6).
- [ ] `make gates` grün; die Gewicht-Form und ihre Grenze (was die Schätzung
      je Anlagen-Klasse trägt, was nicht) stehen in
      [`harness/sensors/mutate.md`](../../../../harness/sensors/mutate.md)
      bzw. der shard-Achse des Sensors.

## 3. Plan (vor Code)

| Datei / Komponente | Änderungs-Art | Begründung |
|---|---|---|
| `harness/tools/mutate-auswahl.sh` | update | `zuteilen`: Gewichte aus je-Fall-Vorlauf-Zeiten (erste Züge gemessen, je Anlagen-Klasse geschätzt) statt nur `fall_gewicht`-Modus-Klasse; `schwer` (plan_self_contained) bleibt Vorordnung, die Sekundärordnung trägt die gemessenen Zeiten |
| `test/*.bats` (je Zuteilungs-Kante) | update | Verteilungs-Fall: je 61-Fall-Set gegen die gemessene Ordnung — ohne gemessene Gewichte rote Färbung je Form (§3.6) |
| `test/mutations/877-<slug>.sh` | neu | je-Fall-Rot ab über dem Bestand (877+) — je neuer Ordnung je Fall ([`MR-071`](../../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand), Anker am Commit [`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit)) |

## 4. Trigger

**Start** (`next` → `in-progress`): Implementer-Lauf übernimmt; `git mv`
landet auf dem Hauptzweig, vor der Arbeit.

**Rückführungen:**

- `in-progress` → `next` (zu groß): Die Gewicht-Messung verlangt eine eigene
  Persistenz-Form (je-Datei-Bestand am Repo statt Lauf-Protokoll) — dann
  schneidet die Messung ihren eigenen Zug.
- `in-progress` → `open` (blockiert): Die ersten Züge liefern keine
  messbaren je-Fall-Zeiten (Protokoll-Form verdeckt sie) — erst
  Protokoll-Schärfung, dann Zug.

## 5. Closure-Trigger

DoD vollständig (inkl. Rot-Beleg je neuer Ordnung) + Review-Schluss
(`docs/reviews/`) + Lerneintrag in §7.

## 6. Risiken und offene Punkte

- Die Schätzung je Anlagen-Klasse driftet gegen den Bestand, wenn neue
  Anlagen-Klassen dazukommen und die Schätzung sie nicht trägt —
  **Ausgang:** bei Closure.
- Das gemessene Gewicht trägt die Läufer-Umgebung am CI-Branch, nicht jede
  lokale Umgebung; eine Shard-Verteilung, die lokal anders ausfällt, ist
  kein Befund — **Ausgang:** bei Closure.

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

**Vorgelagert — Sub-Area-Wahl prüfen:** *Mutations-Verteilung (shard-Zug)* —
(1) Strukturregel am Sensor-Text (shard-Achse,
[`harness/sensors/mutate.md`](../../../../harness/sensors/mutate.md)) und
[`MR-014`](../../../../harness/conventions.md#mr-014--ci-auf-frischem-klon-github-actions) am
Verdrahtungs-Bestand verankert; (2) testbare Einheit (`zuteilen` über
stdin/stdout); (3) eigene Befundform je Verteilung. Schwelle ≥ 2 erfüllt.

**Vorgelagert — offene Beobachtungen sichten:** keine Treffer — Lesung des
Registers zur shard- und Verteilungs-Achse am 2026-11-30
(`docs/plan/planning/observations/`).

### Sub-Area: Mutations-Verteilung (shard-Zug)

- **Modus:** BF — der shard-Zug ist Bestand
  (`mutate-auswahl.sh`, Workflow-Verdrahtung je
  [`MR-014`](../../../../harness/conventions.md#mr-014--ci-auf-frischem-klon-github-actions));
  die Doku führt, die Zuteilung folgt.
- **Konventionen-Dichte:** [`MR-014`](../../../../harness/conventions.md#mr-014--ci-auf-frischem-klon-github-actions),
  [`ADR-0114`](../../adr/0114-mutations-gruen-vorlauf-je-driftfaecher.md),
  [`ADR-0116`](../../adr/0116-mutations-rot-stempel-je-fall.md),
  [`MR-017`](../../../../harness/conventions.md#mr-017--default-regel-für-emittierte-prüfbereiche-fail-closed).
- **Phase-Reife:** Phase 4 — Verteilung steht im Betriebspfad des Sensors;
  der Slice ändert die Eingabe der bestehenden Balancierung.
- **Evidenz-/Diskrepanz-Risiko:** mittel — gemessene Gewichte und
  Befund-Läufer werden je dieselbe Achse gelesen ([`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit)); die Messung muss
  dieselben Fall-Belege lesen, die der Treiber schreibt.
- **Reconciliation-Aufwand:** gering — kein Inventur-Fund; Trigger entfällt.
