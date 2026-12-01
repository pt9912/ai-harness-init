# Slice slice-mutate-shard-vorlauf-serie-fuer-full-smoke-verifizierte: Mutations-Konsum je Shard-Job — serielle Vorlauf-Spur für full-smoke-verifizierte Fälle

**Welle:** — ohne Welle.

**Übernimmt:** `slice-report-stub-adopter-abweichung` — den Sammel-Ausgang der drei
committed Konsum-Urteile „Urteil: BEFUND" (Run `46511830430`/`46518597768`/`4651859…`,
Branches `mutate/slice-report-stub-adopter-abweichung-*`) und die Konsum-Nachbelegung der
am CI unbelegten Fälle 897 und 900 (lokal am echten Treiber belegt; Verifikations-Report
samt Review-Fassungen F-2/F-Δ-1/F-2-1 der Klasse).

**Bezug:** [`LH-QA-02`](../../../../spec/lastenheft.md#lh-qa-02--reproduzierbarkeit),
[MR-091](../../../../harness/conventions/MR-091-mutations-faelle-eines-slice-ab-neun-ueber-einen-ci-branch.md)
Setzung 1/2 (Konsum-Form), [ADR-0116](../../adr/0116-mutations-rot-stempel-je-fall.md)
Festlegung 4 (je-Fall-Rot-Stempel je Konsum),
[harness/sensors/mutate.md](../../../../harness/sensors/mutate.md) §CI-Branch.

**Berührte Spec-Stellen:** `—` — der Mutations-Treiber trägt seine Zusage im
Sensor-Text und den ADRs, nicht in der Spec.

**Verantwortlich:** Coordinator-Planner (Zweig shard-vorlauf)

**Autor:** Planner (Lauf `ai-harness-init-w1`). **Datum:** 2026-11-30.

---

## 1. Ziel und Abgrenzung

**Ziel:** Die Konsum-Läufe des Mutations-Treibers
(`harness/tools/mutate.sh`, `.github/workflows/mutate-branch.yml`) tragen die Unterscheidung
der zwei Lesarten der Meldung „BEFUND (kein Ergebnis im Log)" nicht mehr am Urteil des
Lesers: jeder Fall, dessen Konsum ein `full-smoke`-verifiziertes Ergebnis verlangt, bekommt
vor dem Shard-Konsum einen Vorlauf (serielle Spur oder Vorlauf-Wiederholung je
Treiber-Klasse — der Kotlin/Gradle-Konflikt der Shard-Jobs, parallele arbeitende Worker),
und nach dem Heal sind die am CI offen gebliebenen Fälle (897, 900) je Fall am Konsum
eines Healed-Laufs belegt — das Urteil je Fall unterscheidet dann Treiber-Befund von
verlorenem Zahn am selben Ort.

**Ausdrücklich NICHT in diesem Slice** — je Punkt mit Begründung:

- **Bestand bleibt bewusst stehen —** die Runner-Last-Klasse
  (`BEO-ALL/gruen-vorlauf-eines-mutate-workers-faellt-unter-runner-last`, 2 Belege) und die
  Stamm-Treiber-Gleichheit (`BEO-ALL/fall-stamm-treiber-gleich-liest-der-stempel-nicht`,
  Grenze im Sensor-Text) werden nicht umgebaut; ihre Zustände sind eigene Klassen mit
  eigenen Beleg-Läufen. Begründung: anderer Symptom-Ort (Grün-Vorlauf, Stempel-Parser) —
  der Heal an der Konsum-Kante löst sie nicht, und ein Slice, der alle drei Klassen auf
  einmal zieht, ist zu groß.
- **Schicht-Abgrenzung —** der Nacht-Vollsweep (`mutate.yml`), die je-Check-Keys-Mechanik
  ([ADR-0108](../../adr/0108-stempel-synthese-je-check-pruefgegenstand.md),
  [ADR-0111](../../adr/0111-ci-stempel-eingecheckt-committed-je-check-keys.md)) und der
  mutate-ergebnis-Commit-Pfad bleiben unverändert; der Slice berührt nur die
  Vorlauf-/Reihenfolge-Mechanik zwischen Fall-Bestellung und Fall-Konsum.
- **Es wäre ein anderer Vorgang —** das Löschen der drei
  `mutate/slice-report-stub-adopter-abweichung-*`-Branches am Remote trägt der
  Coordinator-Lauf mit Push-Recht als Verifikations-Schluss, nicht dieser Slice
  (kein Code-Gegenstand).

## 2. Definition of Done

- [ ] **LP 1 — Treiber-Heal:** nach dem Heal trägt ein Konsum-Lauf je `verify: full-smoke`-Fall
      die Vorlauf-Spur (serielle Serie oder Vorlauf-Wiederholung) vor der Fall-Färbe — belegt
      am realen Treiber, nicht über eine nachgebaute Stub-Form; die Meldung „BEFUND (kein
      Ergebnis im Log)" trägt danach nur noch die verlorene-Zahn-Lesart, die Treiber-Klasse
      benennt der Log-Ort je Fall.
- [ ] **LP 2 — Konsum-Nachbelegung:** die Fälle 897 und 900 (und die übrige
      je-kein-Ergebnis-Menge des Vollsweeps) sind je Fall am Konsum eines Healed-Laufs
      belegt — je-Fall-Rot-Stempel ([ADR-0116](../../adr/0116-mutations-rot-stempel-je-fall.md))
      je Konsum-Ergebnis; ein Fall, der weiterhin „kein Ergebnis im Log" endet, ist am
      Lerneintrag namentlich benannt, nicht still.
- [ ] `make gates` grün.
- [ ] Review durchgeführt, Report unter `docs/reviews/` liegt vor
      (`.harness/skills/reviewer.md`) — Rollenwechsel nach Schritt 8 des Minimal Agent
      Workflow ([AGENTS.md](../../../../AGENTS.md) §6), kein Self-Review (Modul 8).
- [ ] Doku-Update, falls ein öffentlicher Vertrag berührt — Abschnitt CI-Branch in
      [`harness/sensors/mutate.md`](../../../../harness/sensors/mutate.md), falls die
      Vorlauf-Spur den Konsum-Vertrag ändert; sonst Grenze im Review-Report benannt.
- [ ] Closure-Notiz mit Steering-Loop-Lerneintrag.
- [ ] Beobachtungs-Register (`../observations/`) fortgeschrieben — oder „keine Beobachtung
      angefallen" in §7 notiert.
- [ ] Jedes Risiko aus §6 trägt einen Ausgang (eingetreten / entfallen / weiter offen).
- [ ] Die drei Paarungen (Anker · Folge-Slice · Register) sind getragen — hier geprüft
      (Repo ohne Wellen-Betrieb).

## 3. Plan (vor Code)

| Datei / Komponente | Änderungs-Art | Begründung |
|---|---|---|
| `harness/tools/mutate.sh` | update | Vorlauf-Kante je Shard: Fälle mit `verify: full-smoke`-Konsum (bzw. die Treiber-Klasse je Shard-Job) fahren Vorlauf-Wiederholung oder serielle Spur vor der Färbe; die „kein Ergebnis im Log"-Meldung bekommt die je-Fall-Treiber-Zuordnung |
| `.github/workflows/mutate-branch.yml` | update | Job-Anordnung je Shard-Job (Vorlauf vor Konsum, serielles Strang-Budget), dass der Konsum-Lauf der `verify: full-smoke`-Fälle auf dem Vorlauf-Ergebnis steht |
| `test/mutate-driver.bats` | update | Happy (Vorlauf vor Konsum, je `verify`-Klasse) und Negativ (Vorlauf fehlt → Konsum-Lauf bricht fail-closed, kein Urteil „BEFUND (kein Ergebnis)") nach LP 1 |
| `docs/reviews/…` | neu | je LP der Rot-Beleg und die Konsum-Nachbelegung je Fall |

## 4. Trigger

**Start** (`next` → `in-progress`): Implementer-Lauf übernimmt, Abhängigkeiten gelöst (Push-Recht
für den Konsum-Branch der Probe — [MR-091](../../../../harness/conventions/MR-091-mutations-faelle-eines-slice-ab-neun-ueber-einen-ci-branch.md)
Setzung 2), WIP-Slot frei.

**Rückführungen — vorab benennen:**

- `in-progress` → `next` (zu groß, zurück zur Zerlegung): Führt der Heal an der
  Vorlauf-Kante zu einer CI-Laufzeit, die nicht mit `mutate.yml` (nächtlich) zu tragen
  ist, zerlegt der Slice — LP 1 bleibt, LP 2 geht als eigener Slice zurück in `next/`.
- `in-progress` → `open` (blockiert — Carveout?): Der Heal verlangt einen Treiber-Lauf
  gegen die echte CI-Umgebung, und keine Runner-Lösung trägt die Kotlin/Gradle-Klasse
  (Konflikt bleibt am geheelten Treiber reproduzierbar) — dann steht die Grenze vor dem
  Slice, kein Carveout trägt sie befristet.

## 5. Closure-Trigger

DoD vollständig + Review-Report unter `docs/reviews/` + LP 2 je Fall mit rot-gesehenem
Gegenbeispiel (je Case der Fall-Zahn am echten Treiber entzogen — der Healed-Lauf meldet
ihn namentlich, nicht als „kein Ergebnis im Log") + der Lerneintrag §7 trägt die Klasse
„Konsum-Urteil am Treiber-Kontext" als beantwortet oder nennt den verbleibenden Rest.

## 6. Risiken und offene Punkte

- Die Vorlauf-Spur verlängert die Shard-Jobs über die CI-Zeit-Grenze — **Ausgang:** offen;
  tritt sie ein, greift die Rückführung zu groß (LP 2 trennt), kein Carveout an der
  Laufzeit-Grenze.
- Der Heal heilt nur die Vorlauf-Hälfte; tritt der Kotlin/Gradle-Konflikt auch auf dem
  Healed-Konsum ein, bleiben Fälle ohne CI-Beleg — **Ausgang:** offen; dann trägt die
  je-Fall-Meldung die Treiber-Klasse als Grund (LP 1), und der verbleibende Rest geht an
  die Runner-Klasse (`BEO-ALL/gruen-vorlauf-eines-mutate-workers-faellt-unter-runner-last`),
  nicht still.

## 7. Closure-Notiz

*(wird beim Übergang nach `done/` gefüllt — §6 je Risiko ein Ausgang, §7 trägt den
Steering-Loop-Eintrag der drei Formen.)*

## 8. Sub-Area-Prüfungen und Modus-Begründung

**Vorgelagert — Sub-Area-Wahl prüfen:** die berührte Sub-Area — *Mutations-Treiber und
CI-Konsum* (`harness/tools/` + `.github/workflows/`) — ist ausdifferenziert gegen ihre
Nachbarn (je-Check-Keys-Mechanik, Nacht-Vollsweep ausgenommen, siehe §1); sie erfüllt die
Schwelle ≥ 2: eigene Datei-Basis (Treiber-Skript + Workflow), eigene Konventions-Schnitt
([MR-091](../../../../harness/conventions/MR-091-mutations-faelle-eines-slice-ab-neun-ueber-einen-ci-branch.md)),
Diskrepanz-Risiko an Konsum-Urteil gegen Fall-Zahn.

**Vorgelagert — offene Beobachtungen sichten:** Register `../observations/` durchgegangen —
zwei Treffer: `BEO-ALL/gruen-vorlauf-eines-mutate-workers-faellt-unter-runner-last` (2 Belege —
Zähler-Stand 2×, die Runner-Last trifft den Grün-Vorlauf, nicht die Konsum-Läufe; §1 hält sie
bewusst außen, mit dieser Slice keine dritte Berührung) und
`BEO-ALL/fall-stamm-treiber-gleich-liest-der-stempel-nicht` (1 Beleg, Grenze am Sensor-Text —
kein Zähler-Übertritt). Kein Eintrag erreicht mit diesem Slice 3×; die Konsum-Urteil-Klasse
des Auftrags (F-2 → F-Δ-1 → F-2-1) ist kein Register-Eintrag — ihre Adresse trägt dieses
Slice als `Übernimmt:` aus `slice-report-stub-adopter-abweichung` §7.

**Modus-Begründungsblock:** alle berührten Sub-Areas GF — der Treiber und der CI-Konsum sind
Doc-führende, phasenreife Sektionen (Phase 4–5): Konventionen-Dichte hoch
([MR-091](../../../../harness/conventions/MR-091-mutations-faelle-eines-slice-ab-neun-ueber-einen-ci-branch.md),
[ADR-0116](../../adr/0116-mutations-rot-stempel-je-fall.md)), Evidenz-Risiko niedrig — der
Treiber-Bestand ist die Quelle, die Diskrepanz ist dieses Slice selbst.
