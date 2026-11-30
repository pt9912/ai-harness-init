# Verifikation — slice-mutate-lauf-stempel-skip

**Geprüft gegen:** Plan
`docs/plan/planning/in-progress/slice-mutate-lauf-stempel-skip.md` je
Prüfstand `33a5d8f6` (Zweig `slice-mutate-lauf-stempel-skip`, Arbeitsbaum
`/Development/ai-harness-init-stempelskip`; Range `ff6a67e5..33a5d8f6`).
Review-Report:
`docs/reviews/2026-11-30-slice-mutate-lauf-stempel-skip.md` (Zug
`8f3fb9e2`, 0 HIGH / 0 MEDIUM / 1 LOW nachgezogen / 2 INFO, (a) nachgezogen).

## Liefer-Punkte je frisch bestätigt

- **LP1 — Skip-Zug im Treiber:** die Fall-Auswahl liest die je-Fall-Deckung
  über die geteilte Konsum-Lesung (`harness/tools/mutate-keys.sh`), je einen
  Aufruf je Frage — die reale Lesung am **leeren Bestand** fährt (Exit 0,
  kein Abbruch in einen Fehler); ein gezielter Bruch je Lesungs-Stelle wird
  je Form laut.
- **LP2 — Wachen je Skip-Form:** die Fall-Anlagen
  `885-stempel-skip-deckend-skippt`, `886-stempel-skip-key-ohne-deckung-faehrt`,
  `887-stempel-skip-stempel-fehlt-faehrt`, `888-stempel-skip-force-refaerbt`,
  `889-stempel-skip-leerer-bestand-faehrt` färben je Form ihren Wächter rot —
  je **Frisch-Rotation 5/5** („5 ok, 0 Befund", `TEILLAUF 5 von 870`, kein
  Beleg-Zug, Beleg-Slot unberührt, kein Basis-Zug) am realen Treiber.
- **LP3 — Doku:** `harness/sensors/mutate.md` §Skip-Lesung trägt die
  Zustandsformen (deckend · Stempel ohne gedeckten Key · fehlender Stempel ·
  FORCE · leerer Bestand · Lesung bricht · alle decken) samt
  Reichweiten-Absatz; die Gate-Index-Zelle von `make mutate` in
  `harness/README.md` liest sich je Zustand — **243 ≤ 260** je d-check
  Zellgrenze (Messung je d-check-Lauf, Stand `33a5d8f6`).

## Weitere Belege

- Anker je Fall-Anlage je einmal am Commit je MR-090 (Anker-Hashes je
  Implementer-Angabe, Stand `33a5d8f6`).
- `make mutate-greift` **870/870** frisch — keine Anlage entzahnte sich
  durch den Skip-Zug.
- `make gates` SKIP je vollständigem je-Check-Satz je `33a5d8f6`; die
  Stempel-Commits rotieren keinen Baum-Hash (ADR-0111, *Ein Stempel deckt
  sich nicht selbst*) — der Record-only-Nachzugs-Zug (`e3ba5654`,
  `33a5d8f6`) trägt je gedecktem Satz.

## Plan-vs-Code-Diff (Übergabe an den Planner)

- **§1 Knopf-Entscheidung:** je Code-Zug `d609f497` getroffen
  (deckende genannte Fälle skippen ohne `MUTATE_FORCE`, FORCE re-färbt
  alles, leerer Bestand fährt), der Plan trug sie noch als offene
  Entscheidung — nachgetragen je Closure mit Datum/Zug.
- **§1/§Skip-Lesung Reichweite:** der Beleg-Ausgang und die Vollauf-Sperre
  stehen vor der Lesung; sie trägt Teilläufe und CI-Shards, nie den Vollauf
  (Zug `e3ba5654`, je Review-LOW) — die SKIP-Meldung nennt, was der Lauf
  nicht misst.
- **DoD-3:** die Gate-Index-Zelle trägt mehr als der Plan versprach —
  erweiterte Form je Begründung.
- **Anlagen-Doppelung 880/881 (Review-INFO):** in diesem Schluss-Stand trägt
  weder dieser Zweig noch `main` eine 880- oder 881-Anlage in
  `test/mutations/`; die Lösung liegt je isolation-Zweig (`07514499`, hier
  nicht abrufbar) und kommt mit dessen Merge.

## Grenzen (nicht gemessen)

- Der Nacht-Vollsweep-Aufrufer (`make mutate-konsum`) ist je §1 nicht
  Gegenstand — seine Paarung trägt ADR-0116 Festlegung 4 unverändert.
- Die Naht konsum-Schritt ↔ Treiber-Lesung läuft zwei make-Züge über
  denselben Stand — kein Sensor hält beide gegen denselben Commit (je
  `harness/sensors/mutate.md` *Was kein Wächter hält*); jeder Zug fail-closed.
- Die SKIP-Meldung belegt die Nicht-Messung der geskippten Fälle; die
  Rot-Aussage steht im Stempel-Bestand, nicht in diesem Lauf.
