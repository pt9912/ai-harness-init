# Slice slice-shard-konsum-lief-vor-der-vorbereitung: Die Stempel-Lesung eines CI-Shards läuft vor seiner teuren Vorbereitung und bricht den Lauf ab, wenn alle Shards gedeckt sind

**Lifecycle:** Der Zustand dieses Slice ist das Verzeichnis, in dem diese Datei
liegt — eines von `open/`, `next/`, `in-progress/`, `done/`. Er wechselt nur
durch `git mv` — Baseline-Regelwerk `modul-05-planning-harness.md` §Lifecycle
als State Machine. Übernimmt ein anderer Slice den Gegenstand oder entfällt
er, geht diese Datei nach `done/` — §7 nennt in der Zeile `Gegenstand:`
Kennung oder Grund, die Liefer-Punkte der DoD bleiben leer.

**Welle:** ohne Welle ([`MR-016`](../../../../harness/conventions.md#mr-016--welle-oder-nicht-und-wo-wellenlose-arbeit-geführt-wird): **Bündel?** Nein — Lesung-Zug, Abbruch-Zug und Doku landen zusammen, kein mitlandendes Stück. **Gemeinsames Closure-Kriterium?** Nein — wäre die Abschrift der DoD. **Reaktiv oder gewollt?** Reaktiv — gemessener Wanduhr-Befand je gemessenen Shard-Vorbereitungen der Nacht-Läufe: die Konsum-Lesung ist ein reiner git/Bash-Zug, aber die Shard-Vorbereitung (Checkout, Träger-/Carrier-Fetches, Umgebungsschritte) läuft unvermeidbar *vor* jeder Auswertung ihrer Antwort, und je gedecktem Nacht-Stand bezahlt jeder Job sie vergeblich (gemessen je Dispatch `46605963058`/`46697376905`, je Shard ~10 min Setup je Fall-Kasse je gedeckter Lesung).

**Berührte Spec-Stellen:** `—` — [`spec/spezifikation.md`](../../../../spec/spezifikation.md) nennt den Night-Konsum nicht als Zusage ([CI je [`MR-014`](../../../../harness/conventions.md#mr-014--ci-auf-frischem-klon-github-actions) trägt die Läufer-Aussage]; der Slice ändert keinen ihrer Zusagen — er verschiebt, *wann* eine bestehende Lesung (je-fall-Stempel-Konsum je [`ADR-0116`](../../adr/0116-mutations-rot-stempel-je-fall.md) Festlegung 4) ihre Antwort liefert, und fügt einen Abbruch-Zug je Gesamt-Deckung hinzu. Der Verweis zeigt **aufwärts**: keine Spec-Stelle nennt dies.

**Verantwortlich:** Coordinator-Planner (Zweig konsum-vorlauf)

**Autor:** Planner (Rolle Coordinator-Planner). **Datum:** 2026-12-01.

---

## 1. Ziel und Abgrenzung

**Ziel:** Je Shard des nächtlichen Mutations-Workflows
([`.github/workflows/mutate.yml`](../../../../.github/workflows/mutate.yml))
läuft die je-fall-Stempel-Lesung (`make mutate-konsum`, ein reiner git/Bash-Zug
ohne Netz und ohne Werkzeug-Fetches) **vor** der teuren Shard-Vorbereitung —
Checkout der Träger-Fetch-Stufen, Carrier-Fetches, Umgebungsschritte. Je
gesamter Deckung (alle Shards gedeckt) bricht ein Vorab-Lauf den Workflow ab,
bevor ein Shard seine Vorbereitung bezahlt; je teilweiser Deckung startet jeder
heavy Shard nur, wenn seine bestellte Fall-Menge fahrende Fälle trägt.

**Herkunft (gemessener Beleg):** die zwei Dispatch-Läufe je gestempelten/
driftenden Stand liefern je Shard die Wanduhr-Belege — Setup-Kasse ~10 min je
Job je gedeckter Konsum-Lesung (Dispatch-Läufe je `46605963058` und
`46697376905`; ihr je-Step-Zeitplan je GitHub-Log je Meldung). Der Konsum ist
kein Netz-Zug ([`mutate-keys.sh`](../../../../harness/tools/mutate-keys.sh)
`konsum` liest die Tafeln je `# files:`-Menü je je-Check-Keys) — seine Lage
hinter der Vorbereitung ist Form, nicht Notwendigkeit.

**Ausdrücklich NICHT in diesem Slice** — je Punkt mit Begründung:

- Die je-Fall-Stempel-Lesung selbst (Formen, Selbst-Bindung, je-Check-Key-Kopplung) — sie
  trägt [`ADR-0116`](../../adr/0116-mutations-rot-stempel-je-fall.md) Festlegungen 2/4 und
  [`mutate-keys.sh`](../../../../harness/tools/mutate-keys.sh); dieser Slice ändert keinen
  Lesung-Zug, nur ihren Aufruf-Ort je Workflow-Schritt-Ordnung.
- Der Treiber je-Fall-Vorlauf-Fassung — trägt
  [`ADR-0121`](../../adr/0121-der-voll-vorlauf-der-full-smoke-stufe-faehrt-je-fall.md)
  (Proposed, Annahme je Auftraggeber); Abgrenzung je anderem Gegenstand.
- Der nächtliche `MUTATE_FORCE`-Vollsweep-Zug — der Night-Workflow fährt je
  Konsum-Schritt je Form; die Kosten-Klasse der Neufärbung trägt
  [`ADR-0121`](../../adr/0121-der-voll-vorlauf-der-full-smoke-stufe-faehrt-je-fall.md)
  (Teil-Supersede je Stufen-Satz), nicht dieser Slice.

## 2. Definition of Done

- [ ] **LP1 — Vorab-Lesung je Workflow-Kopf**: ein billiger Vorab-Lauf (Checkout +
  `make mutate-konsum` je Shard-Liste, kein Träger-Fetch, kein Umgebungsschritt)
  liest je Shard seine Deckung vor der Vorbereitung — je Gesamt-Deckung bricht
  der Workflow vor dem ersten heavy Shard ab, je Teildrift startet je heavy Shard
  nur je fahrenden Fällen.
- [ ] **LP2 — Abbruch je Gesamt-Deckung trägt je Konsum-Form**: der Vorab-Lauf
  liest je je-Check-Keys und je Tafel-Hashes dieselbe Lesung wie bestehend
  ([`mutate-keys.sh`](../../../../harness/tools/mutate-keys.sh) `konsum`) — ein
  gedeckter Nacht-Lauf meldet seine Stände je Lesung (Leere je fahrenden
  Fällen) und der Workflow bricht, ohne je Shard Setup zu fahren
  ([`LH-QA-02`](../../../../spec/lastenheft.md#lh-qa-02--reproduzierbarkeit): der
  Befund bleibt je Lesung nachvollziehbar).
- [ ] **LP3 — Doku je Night-Konsum-Ort**: [`harness/sensors/mutate.md`](../../../../harness/sensors/mutate.md)
  nennt den Lesung-Ort je Night-Konsum (vor der Vorbereitung; je Gesamt-Deckung
  Abbruch ohne Setup) als Grenze und Form am selben Ort.
- [ ] `make gates` grün.
- [ ] Review durchgeführt, Report unter `docs/reviews/` — Rollenwechsel nach Schritt 8
      des Minimal Agent Workflow ([`AGENTS.md`](../../../../AGENTS.md) §6), kein Self-Review (Modul 8).
- [ ] Doku-Update falls ein öffentlicher Vertrag berührt — der Contract je
      `mutate.yml` verändert die je-Check-Key-Deckung nicht; nur der Aufruf-Ort
      verschiebt sich je Workflow.
- [ ] Closure-Notiz mit Steering-Loop-Lerneintrag.
- [ ] Beobachtungs-Register fortgeschrieben — je Messwert je Setup-Kasse
      (Vorbereitung ~10 min je Shard je gedeckter Lesung) je
      `evidence/slice-shard-konsum-lief-vor-der-vorbereitung.md`; keine weitere
      Beobachtung angefallen ist ebenfalls eine Antwort je §7.
- [ ] Jedes Risiko aus §6 trägt einen Ausgang (eingetreten / entfallen / weiter offen).
- [ ] Die drei Paarungen (Anker · Folge-Slice · Register) sind getragen.

## 3. Plan (vor Code)

| Datei / Komponente | Änderungs-Art | Begründung |
|---|---|---|
| `.github/workflows/mutate.yml` | update | Vorab-Lesung je Workflow-Kopf (billiger Job je Konsum-Liste, kein Träger-Fetch); je Gesamt-Deckung Abbruch je `concurrency`-Fassung oder je `if:`-Kante je Shard; je Teildrift je Shard je `if:` je fahrenden Fällen |
| `harness/sensors/mutate.md` | update | Lesung-Ort je Night-Konsum je LP3 (vor Vorbereitung; je Gesamt-Deckung Abbruch ohne Setup) — Grenze am selben Ort |

- Der Vorab-Lauf ist billig, weil er kein Werkzeug-Fetch macht: der Konsum liest
  committete Tafeln und je-Check-Keys je [`mutate-keys.sh`](../../../../harness/tools/mutate-keys.sh) —
  der Checkout je Workflow-Fassung genügt. Die Vorbereitung ihrer Heavy-Shards
  verschiebt sich je Teildrift hinter die Lesung; je Gesamt-Deckung fährt kein
  Heavy-Shard Setup.

## 4. Trigger

**Start** (`next` → `in-progress`): Implementer übernimmt je eigenem Arbeitsbaum.

**Rückführungen — vorab benennen:** `in-progress` → `next` (zu groß): die
Vorab-Lesung wächst über den Konsum hinaus (z. B. je-fall-Stempel-Lesung je
anderen Nacht-Workflows mitziehen) — dann Zerlegung. `in-progress` → `open`
(blockiert): der Workflow-Zug bricht je GitHub-Form an der `if:`-Kante je
Konsum-Fassung (je Form je Actions-Runner nicht tragbar), dann Carveout-Frage
(Modul 7), nicht still weiterschieben.

## 5. Closure-Trigger

DoD vollständig — je Liefer-Punkt sein Beleg —, `make gates` grün, Review-Report
unter `docs/reviews/` und Closure-Notiz mit Lerneintrag. Die zwei beobachtbaren
Kriterien: je gedecktem Stand fährt der Night-Ablauf keine Heavy-Shard-Vorbereitung
(Abbruch je Vorab-Lesung), und die Sensor-Doku nennt den Lesung-Ort samt Grenze.

## 6. Risiken und offene Punkte

- Die Vorab-Lesung liest je Runner-Stand ein commit-angeschlossenes Set, aber
  der Night-Lauf je `schedule` fährt je `main`-Spitze — je Push je Konsum-Commit
  liegt der Stempel-Satz je HEAD je Lesung; je Drift je Tafel-Hashes je Konsum je
  Push (gemessene Amortisation je
  [`ADR-0116`](../../adr/0116-mutations-rot-stempel-je-fall.md) F2) — die Lesung
  trägt dieselbe Form. — **Ausgang:** bei Closure benannt.
- Das Abbruch-Zug-Form je `concurrency` kann je Workflow-Fassung einen
  Night-Lauf mit den Hand-Dispatch-Zügen konkurrieren lassen
  (gemessen je cancel-in-progress-Zug der Nacht-Form) — der Abbruch bricht nur
  je Gesamt-Deckung, nicht je Konkurrenz. — **Ausgang:** bei Closure benannt.

## 7. Closure-Notiz

*(Wird vor dem `git mv` nach `done/` gefüllt — hier leer.)*

## 8. Sub-Area-Prüfungen und Modus-Begründung

**Vorgelagert — Sub-Area-Wahl prüfen:** eine berührte Sub-Area,
`.github/workflows/` (CI-Anlagenschicht). Sie erfüllt die Schwelle ≥ 2 von 3
Achsen (Konventionen-Dichte — die Workflow-Formen sind je
[`MR-014`](../../../../harness/conventions.md#mr-014--ci-auf-frischem-klon-github-actions)
und [`ADR-0116`](../../adr/0116-mutations-rot-stempel-je-fall.md) verankert;
Phase-Reife je Night-Konsum-Fassung je gemessener Läufe). Keine zu grobe Achse —
nicht "CI" als Ganzes.

**Vorgelagert — offene Beobachtungen sichten:** Register gelesen (gemergter
Stand `76b0aec2`, 2026-12-01): je `BEO-ALL/*`-Einträge der CI-Kasse —
[`wache-misst-kopplung-nicht-ueber-konsum-bestand-der-ci-zuege`](../observations/BEO-ALL/wache-misst-kopplung-nicht-ueber-konsum-bestand-der-ci-zuege/observation.md)
(1 Beleg, Zähler 1), [`konsum-fenster-am-proc-lesen`](../observations/BEO-ALL/konkurrenz-fenster-am-proc-lesen/observation.md)
(1 Beleg, Zähler 1) — keiner trägt den Setup-Kassen-Gegenstand; keine
3×-Klasse unter diesem Gegenstand, keine weitere Treffer — notiert je §7.

### Sub-Area: .github/workflows/

- **Modus:** BF
- **Konventionen-Dichte:** die Workflow-Formen sind je
  [`MR-014`](../../../../harness/conventions.md#mr-014--ci-auf-frischem-klon-github-actions)
  (Night-Konsum Schrittform) und [`ADR-0116`](../../adr/0116-mutations-rot-stempel-je-fall.md)
  F4 verankert; die je-Check-Key-Kopplung trägt
  [`adr-0111`](../../adr/0111-ci-stempel-eingecheckt-committed-je-check-keys.md).
- **Phase-Reife:** Phase 4–5 — die Night-Konsum-Fassung ist je Dispatch-Läufen
  gemessen (Setup-Kasse, Skip-Kasse je 700 gedeckten Fällen).
- **Evidenz-/Diskrepanz-Risiko:** niedrig — der Lesung-Zug bleibt selbst
  unberührt; nur der Aufruf-Ort verschiebt sich, und je Abbruch-Zug je
  Gesamt-Deckung ist je Runner-Log je Zeitplan belegbar; keine Divergenz
  zwischen Code und Doku je erwarteter Form.
- **Reconciliation-Aufwand:** ein Workflow-Zug + je Sensor-Doku-Zug; kein
  Graduation-Trigger.
