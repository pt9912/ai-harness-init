# Slice rot-stempel-satz-aktualitaet-waechter: Der committete Rot-Stempel-Satz trägt einen eigenen Wächter

**Lifecycle:** Der Zustand dieses Slice ist das Verzeichnis, in dem diese
Datei liegt — eines von `open/`, `next/`, `in-progress/`, `done/`. Er
wechselt nur durch `git mv`, siehe
Baseline-Regelwerk `modul-05-planning-harness.md` §Lifecycle als State Machine.
Übernimmt ein anderer Slice den Gegenstand oder entfällt er, geht diese Datei
aus `open/` oder `next/` nach `done/` — §7 nennt in der Zeile `Gegenstand:`
Kennung oder Grund, die Liefer-Punkte der DoD bleiben leer
(§Ein Slice, dessen Gegenstand ein anderer übernimmt).

**Welle:** ohne Welle — ohne Welle immer dann, wenn es keine
Closure-Bedingung gibt, die von der DoD dieses Slice verschieden ist
(Baseline-Regelwerk `modul-06-roadmap.md` §Wann Arbeit eine Welle braucht).

**Bezug:**
[`ADR-0116`](../../adr/0116-mutations-rot-stempel-je-fall.md) (Festlegungen 1
und 3 — der Schreiber-Zug `harness/tools/mutate.sh --stamp-keys` schreibt und
entzieht nur aus einem echten Vollsweep),
[`LH-QA-01`](../../../../spec/lastenheft.md#lh-qa-01--keine-halluzinierten-gates-f4-f5-f6)
(keine halluzinierten Gates — der Wächter trägt sein rotes Gegenbeispiel am
echten Stand),
[`MR-071`](../../../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md),
[`MR-017`](../../../../harness/conventions/MR-017-default-regel-fuer-emittierte-pruefbereiche-fail-closed.md)

**Berührte Spec-Stellen:** — — die Spec nennt den Mutations-Treiber nicht
(ihre Prosa trägt `harness/sensors/mutate.md`). Der Verweis zeigt **aufwärts**.

**Verantwortlich:** —

**Autor:** Planner (Rolle Planner, Closure-Lauf
`slice-stamp-keys-konsum-formen`). **Datum:** 2026-11-30.

---

## 1. Ziel und Abgrenzung

**Ziel:** Der committete je-Fall-Rot-Stempel-Satz — die Keys, die
`harness/tools/mutate.sh --stamp-keys` aus dem echten Vollsweep schreibt und
entzieht ([`ADR-0116`](../../adr/0116-mutations-rot-stempel-je-fall.md)
Festlegungen 1 und 3) — trägt einen eigenen Wächter: er hält die **Aktualität
des Satzes gegen den Fall-Bestand** fest (fehlt der je-Fall-Key oder bleibt
der Key eines entzogenen Falls stehen, bricht der Wächter **laut**), statt
dass die Aktualität allein am Schreiber-Zug hängt.

**Ausdrücklich NICHT in diesem Slice** — je Punkt mit Begründung:

- **Bestand bleibt bewusst stehen** — die Konsum-Lesung des Stempels (drei
  zweispacige Formen-Klassen des echten Vollauf-Logs, zweispaciger Rest laut,
  je `slice-stamp-keys-konsum-formen`) bleibt unverändert: der Wächter liest
  den Satz und den Fall-Bestand, nicht die Konsum-Formen.
- **Es wäre ein anderer Vorgang** — die Enumeration der übrigen
  Abbruch-Fortsetzungen des Treibers bleibt bewusst ausgeschlossen (sie
  stehen nicht in der Ausgabe eines gelaufenen Vollaufs und sind je
  exaktem Meldungstext eine driftende Menge; Grenze benannt im Sensor).
- **Schicht-Abgrenzung** — kein `spec/`, kein `cmd/`/`internal/`: die
  Berührung liegt am Treiber-Zug (`harness/tools/`), einem Wächter
  (`test/`) und der Sensor-Doku.

## 2. Definition of Done

- [ ] **LP1** — der Wächter hält die Aktualität des committeten
      je-Fall-Rot-Stempel-Satzes gegen den Fall-Bestand und bricht bei
      veraltetem, fehlendem oder schwebend-entzogenem Key **laut**; das rote
      Gegenbeispiel ist am **echten Stand** gebrochen (ein realer Drift, keine
      Fixture — `AGENTS.md` §3.6), einmal rot gesehen.
- [ ] **LP2** — der Wächter ist je Fall-Anlage nach
      [`MR-071`](../../../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md)
      rot gebunden ([`ADR-0116`](../../adr/0116-mutations-rot-stempel-je-fall.md)
      Festlegung 3) und läuft grün im Gate-Verbund.
- [ ] **LP3** — Sensor-Doku trägt Zusage und Grenze: die Prosa nennt, was der
      Wächter misst (Aktualität je Fall-Key) und was nicht (Konsum-Formen der
      Lesung, Inhaltstiefe je Key) — am selben Ort wie
      `harness/sensors/mutate.md` §stamp-keys-Konsum.
- [ ] `make gates` grün (je-Check-Keys committet,
      [`ADR-0111`](../../adr/0111-ci-stempel-eingecheckt-committed-je-check-keys.md)).
- [ ] Review durchgeführt, Report unter `docs/reviews/` liegt vor
      (`.harness/skills/reviewer.md`) — kein Self-Review (Modul 8).
- [ ] Closure-Notiz mit Steering-Loop-Lerneintrag.
- [ ] Beobachtungs-Register (`../observations/`) fortgeschrieben — der Stand
      je `BEO-ALL/rot-stempel-zug-haelt-keinen-eigenen-waechter` wandert bei
      Verkörperung auf `verkörpert (`seit slice-rot-stempel-satz-aktualitaet-waechter`)`.
- [ ] Jedes Risiko aus §6 trägt einen Ausgang (eingetreten / entfallen /
      weiter offen).
- [ ] Die drei Paarungen (Anker · Folge-Slice · Register) sind getragen.

## 3. Plan (vor Code)

| Datei / Komponente | Änderungs-Art | Begründung |
|---|---|---|
| `harness/tools/mutate.sh` oder eigenes Wächter-Skript am selben Ort | neu / update | der Aktualitäts-Wächter: committeter je-Fall-Rot-Stempel-Satz gegen Fall-Bestand je oben |
| `test/` (bats-Suite samt Fall-Anlage) | neu / update | Wächter-Fall, rot gebunden am echten Stand je LP1 |

## 4. Trigger

**Start** (`next` → `in-progress`): Priorisierung — die Lücke trägt drei
Belege
(`BEO-ALL/rot-stempel-zug-haelt-keinen-eigenen-waechter`, Ausgang `geplant`
je dieser Kennung).

**Rückführungen — vorab benennen:**

- `in-progress` → `next` (zu groß, zurück zur Zerlegung): führt der Wächter
  über die Aktualität hinaus einen zweiten Gegenstand (je Plattform, je
  Arbeitsbaum, Fall-Bestand-Inhaltsprüfung), gehen die Züge in eigenes
  Slice.
- `in-progress` → `open` (blockiert — Carveout?): das rote Gegenbeispiel ist
  nur über eine synthetisierte Eingabe (Fixture, Stub-Ablage) reproduzierbar,
  nicht am echten Stand — der Zug steht still, statt die Zusage über eine
  Fixture zu belegen ([`AGENTS.md`](../../../../AGENTS.md) §3.6).

## 5. Closure-Trigger

DoD aus §2 vollständig — insbesondere LP1 mit rot gesehenem Gegenbeispiel am
echten Stand — und die Closure-Notiz; bei Verkörperung wandert der
`Stand:`-Ausgang des Register-Eintrags je `BEO-ALL/rot-stempel-zug-haelt-keinen-eigenen-waechter`
auf `verkörpert (`seit slice-rot-stempel-satz-aktualitaet-waechter`)`.

## 6. Risiken und offene Punkte

- **Rot nur über synthetisierte Eingabe** — der Bruch ließe sich nur an einem
  nachgebauten Pin oder einer Stub-Ablage zeigen: die Zusage hinge an der
  Fixture, während die reale Quelle (der Schreiber-Zug) unbeobachtet bliebe
  ([`AGENTS.md`](../../../../AGENTS.md) §3.6) — **Ausgang bei Closure:** je
  Beleg des echten Bruchs oder benannte Lücke mit Ausgang ins Register.
- **Konkurrenz-Zug am selben Bestand** — der parallele
  `stamp-skip`-Zweig (`slice-mutate-lauf-stempel-skip`) ändert an derselben
  Konsum-Seite des Treibers; der Wächter liest die geschriebenen Keys, nicht
  die Konsum-Lesung — Zuschnitt-Konflikt je Rebase abgestuift — **Ausgang bei
  Closure:** je Merge-Lage.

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
(`test/`, Kürzel `ALL`) — beide erfüllen die Schwelle ≥ 2 von 3 Achsen:
Anlagen- und Anker-Konventionen je
[`MR-071`](../../../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md) /
[`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit),
eigene Meldungs-Formen des Treibers, Sensor-Text am selben Ort.

**Vorgelagert — offene Beobachtungen sichten:** Register gemergt gelesen
(`docs/plan/planning/observations/`). Treffer:
[`BEO-ALL/rot-stempel-zug-haelt-keinen-eigenen-waechter`](../observations/BEO-ALL/rot-stempel-zug-haelt-keinen-eigenen-waechter/state.md)
— **3×** je `slice-stamp-keys-konsum-formen` (§7 dessen Closure); dieses
Slice ist der Ausgang (`Stand: geplant` je
[`ADR-0116`](../../adr/0116-mutations-rot-stempel-je-fall.md)). Weiter:
[`BEO-ALL/neuer-waechter-ohne-mutations-fall`](../observations/BEO-ALL/neuer-waechter-ohne-mutations-fall/state.md)
— 21×, verkörpert je
[`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit) /
[`ADR-0116`](../../adr/0116-mutations-rot-stempel-je-fall.md): dieses Slice
legt den neuen Wächter **mit** je eigenem Fall an, kein Zusatz-Slice aus
dieser Lektüre.
Keine weiteren Treffer.

**Modus-Begründungsblock — Umfang:** alle berührten Sub-Areas GF — der
Modus-Begründungsblock entfällt.
