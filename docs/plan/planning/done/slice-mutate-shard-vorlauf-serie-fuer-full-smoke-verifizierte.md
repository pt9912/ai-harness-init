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

- [x] **LP 1 — Treiber-Heal:** nach dem Heal trägt ein Konsum-Lauf je `verify: full-smoke`-Fall
      die Vorlauf-Spur (serielle Serie oder Vorlauf-Wiederholung) vor der Fall-Färbe — belegt
      am realen Treiber, nicht über eine nachgebaute Stub-Form; die Meldung „BEFUND (kein
      Ergebnis im Log)" trägt danach nur noch die verlorene-Zahn-Lesart, die Treiber-Klasse
      benennt der Log-Ort je Fall. — Bestätigt je Verify-Report: Vorlauf je Fall am echten
      Treiber (455,24 s je `full-smoke`-Fall gemessen, Fall 305 färbt am benannten Zahn;
      121 ok je `test/mutate-driver.bats`).
- [x] **LP 2 — Konsum-Nachbelegung:** die Fälle 897 und 900 (und die übrige
      je-kein-Ergebnis-Menge des Vollsweeps) sind je Fall am Konsum eines Healed-Laufs
      belegt — je-Fall-Rot-Stempel ([ADR-0116](../../adr/0116-mutations-rot-stempel-je-fall.md))
      je Konsum-Ergebnis; ein Fall, der weiterhin „kein Ergebnis im Log" endet, ist am
      Lerneintrag namentlich benannt, nicht still. — Bestätigt je Branch-ergebnis: Konsum
      je `gruen` 66/66 (`mutate-ergebnis.txt` auf
      `mutate/slice-mutate-shard-vorlauf-serie-fuer-full-smoke-verifizierte-de3d3e5d`,
      Shards 0–9 Exit 0, keine „BEFUND (kein Ergebnis im Log)"-Zeile); die laufende
      Nachbelegung trägt der nächtliche Vollsweep.
- [x] `make gates` grün — SKIP je je-Check-Key-Satz, Exit 0 je Verify; Stempel-Zug
      `93952e19` deckt den Merge `8c090570` (je `record-gates` je Coordinator-Kette).
- [x] Review durchgeführt, Report unter `docs/reviews/` liegt vor
      (`.harness/skills/reviewer.md`) — Rollenwechsel nach Schritt 8 des Minimal Agent
      Workflow ([AGENTS.md](../../../../AGENTS.md) §6), kein Self-Review (Modul 8). — 0 HIGH /
      1 MEDIUM / 1 LOW / 2 INFO; MEDIUM-1/LOW-1 je `51a62830` geheilt.
- [x] Doku-Update, falls ein öffentlicher Vertrag berührt — Abschnitt CI-Branch in
      [`harness/sensors/mutate.md`](../../../../harness/sensors/mutate.md), falls die
      Vorlauf-Spur den Konsum-Vertrag ändert; sonst Grenze im Review-Report benannt.
      — Berührt und geändert: §CI-Branch und der `--stamp-records`-Abschnitt je
      `8650398f`/`51a62830`.
- [x] Closure-Notiz mit Steering-Loop-Lerneintrag — siehe §7.
- [x] Beobachtungs-Register (`../observations/`) fortgeschrieben — oder „keine Beobachtung
      angefallen", je §7 notiert.
- [x] Jedes Risiko aus §6 trägt einen Ausgang — beide entfallen, je §6.
- [x] Die drei Paarungen (Anker · Folge-Slice · Register) sind geprüft — nach dem
      `git mv` je Vorlage: Anker — das Pflichtfeld `liegt in` je §7 zeigt auf
      `harness/sensors/mutate.md §CI-Branch`, das die Herkunfts-Zeiger
      `· seit slice-mutate-shard-vorlauf-serie-fuer-full-smoke-verifizierte` trägt;
      Folge-Slice — keines; Register — keine Änderung (siehe §7).

## 3. Plan (vor Code)

| Datei / Komponente | Änderungs-Art | Begründung |
|---|---|---|
| `harness/tools/mutate.sh` | update | je-Fall-Voll-Vorlauf der Stufe `full-smoke` vor der Fall-Färbe ([ADR-0120](../../adr/0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md) Festlegung 2 je Schnitt — die Verbreiterung je Fall über der Narrow-Form hinaus geht als Übergabe aus §6 an den Architect); ein roter je-Fall-Vorlauf liest als Treiber-Befund dieses Falls statt den Lauf zu brechen — je Fall sein Urteil, die satzweise Meldung „BEFUND (kein Ergebnis im Log)" entfällt; fail-closed bleibt am Konsum bei unlesbaren Formen |
| `.github/workflows/mutate-branch.yml` | update | die Vorläufe fahren im selben `make mutate`-Konsum-Aufruf (Kommentarblock „DER KONSUM-LAUF TRAEGT SEINE VORLAUFE SELBST", `mutate-branch.yml:114-121`) — der Konsum-Lauf trägt seine Vorläufe selbst statt getrennter Job-Anordnung je Shard-Job; nur Kommentarzeilen |
| `test/mutate-driver.bats` | update | Happy (Vorlauf je Fall vor der Fall-Färbe, je `verify`-Klasse) und Negativ (roter Vorlauf liest als Treiber-Befund dieses Falls, ohne den Lauf fail-closed zu brechen; der Abbruch-Zahn der übrigen Stufen — Fall 192, Modus `test-go` — bleibt unberührt) |
| `test/mutations/902-vorlauf-je-fall-stufe-inert.sh`, `test/mutations/903-treiber-befund-bricht-den-lauf.sh` | neu | je Rot-Beleg der zwei Treiber-Wächter (§3.6) am echten Treiber — ohne Plan-Zeile gebaut, je Verify nachgetragen; Grenze je Fall-Kopf: geprüft ist der je-Fall-Zug, nicht der Konsum-Lauf-Kontext am CI |
| `docs/reviews/…` | neu | Review-Report und Verify-Report — je LP der Rot-Beleg und die Konsum-Nachbelegung je Fall |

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

- Die Vorlauf-Spur verlängert die Shard-Jobs über die CI-Zeit-Grenze — **Ausgang:** entfallen:
  der Vorlauf ist je Fall gemessen (455,24 s je `full-smoke`-Fall je Konsum-Lauf,
  Verify-Report) und der geheilte Konsum je Branch-ergebnis trug die Shard-Zeit grün
  (66/66, Shards 0–9 Exit 0, längster Shard 635 s); greift die Laufzeit eines künftigen
  Nacht-Vollsweeps, greift die Plan-Rückführung „zu groß, LP 2 trennen" — kein Carveout
  an der Laufzeit-Grenze.
- Der Heal heilt nur die Vorlauf-Hälfte; tritt der Kotlin/Gradle-Konflikt auch auf dem
  Healed-Konsum ein, bleiben Fälle ohne CI-Beleg — **Ausgang:** entfallen: je Fall trägt
  der Konsum sein Urteil (66/66 je Branch-ergebnis, keine „BEFUND (kein Ergebnis im
  Log)"-Zeile), die Treiber-Klasse liest je Fall am Log-Ort (LP 1); der Runner-Last-Rest
  bleibt am Register-Eintrag `BEO-ALL/gruen-vorlauf-eines-mutate-workers-faellt-unter-runner-last`
  geführt.
- **Architect-Übergabe (offen):** die je-Fall-Stufen-Vorlauf-Verbreiterung über der
  Narrow-Form hinaus ([ADR-0120](../../adr/0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md)
  Festlegung 2 trägt den Vorlauf eines Narrow-Falls am benannten Wächter) ist je Review
  INFO-2 deklariert, nicht still; Annahme oder Folge-ADR trägt der Architect-Lauf — mit
  diesem Slice kein ADR-Commit.

## 7. Closure-Notiz

**Datum:** 2026-12-01 · **Closure:** Planner-Lauf (Modul 5,
[AGENTS.md](../../../../AGENTS.md) §3.10, frischer Kontext).

- **Was hat funktioniert:** LP 1 am echten Treiber belegt — Vorlauf je Fall je
  Konsum-Lauf (455,24 s je `full-smoke`-Fall gemessen, Fall 305 färbt am benannten
  Zahn); der geheilte Konsum je Branch-ergebnis trägt je Fall ein Urteil (Konsum je
  `gruen` 66/66, Shards 0–9 Exit 0, keine „BEFUND (kein Ergebnis im Log)"-Zeile).
  Review 0 HIGH / 1 MEDIUM / 1 LOW / 2 INFO; MEDIUM-1/LOW-1 je `51a62830` geheilt.
- **Was ging anders als geplant:** die Negativ-Seite (§3 `test/mutate-driver.bats`)
  liest am Treiber-Befund: ein roter je-Fall-Vorlauf liest als Treiber-Befund dieses
  Falls, ohne den Lauf fail-closed zu brechen — fail-closed bleibt am Konsum bei
  unlesbaren Formen. Die Job-Anordnung (§3 `mutate-branch.yml`) fährt die Vorläufe im
  selben `make mutate`-Konsum-Aufruf statt je eigenem Schritt. Beides je Review (INFO-1)
  und Verify fortgeschrieben; die Treiber-Befund-Form trägt der Sensor-Text seit
  `51a62830`.
- **Übernimmt:** der Sammel-Ausgang der drei Konsum-Urteile „Urteil: BEFUND" aus
  `slice-report-stub-adopter-abweichung` ist je Heal beantwortet — die Meldung liest
  je Fall seine Treiber-Klasse am Log-Ort; die Fälle 897/900 sitzen in der 66-Fallmenge
  je geheiltem Zug, die laufende Nachbelegung trägt der nächtliche Vollsweep (kein Zug
  dieses Slices). Kein Fall endet „kein Ergebnis im Log".
- **Steering-Loop-Eintrag:** [`harness/sensors/mutate.md`](../../../../harness/sensors/mutate.md)
  §CI-Branch geschärft: das Konsum-Urteil trägt je Fall die Treiber-Klasse statt des
  satzweisen „kein Ergebnis im Log" — je-Fall-Voll-Vorlauf der Stufe `full-smoke` vor
  der Fall-Färbe, roter Vorlauf liest als Treiber-Befund dieses Falls
  ([ADR-0120](../../adr/0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md)
  Festlegung 2 je Schnitt), Qualifikations-Trennung `--qualifikator infra` am
  Konsum-Aufruf — liegt in `harness/sensors/mutate.md §CI-Branch`. Auslöser: Klasse
  F-2 → F-Δ-1 → F-2-1 (Konsum-Urteile „Urteil: BEFUND" je CI-Zug; Übergabe aus
  `slice-report-stub-adopter-abweichung`). Grenze je Sensor-Text: die
  `--qualifikator`-Kopplung trägt keinen Wächter und keinen heutigen Aufrufer
  (LOW-1-Rest).
- **Beobachtungs-Register (`../observations/`):** keine Beobachtung angefallen — der
  Konsum-Urteil-Satz-Zustand trägt kein Register-Eintrag; die §8-Sichtung steht (zwei
  Treffer, jeweils unter der Schwelle).
- **Folge-Slices:** — (keines geplant; der LOW-1-Rest und der [ADR-0120](../../adr/0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md)-Schnitt stehen
  als Übergabe je §6).
- **Konsum-Branch:** Konsum je `gruen` 66/66 je Branch-ergebnis
  (`mutate-ergebnis.txt` auf
  `mutate/slice-mutate-shard-vorlauf-serie-fuer-full-smoke-verifizierte-de3d3e5d`,
  geprüfter Commit `de3d3e5d`); die Löschung des Branches nach dieser Lesung trägt der
  Coordinator-Lauf je Ablage-Regel.
- **Risiken aus §6:** beide entfallen — siehe §6; die Paarungen je Vorlage nach dem
  `git mv`.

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
