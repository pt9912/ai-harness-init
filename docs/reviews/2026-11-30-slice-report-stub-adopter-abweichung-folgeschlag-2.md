# Review — slice-report-stub-adopter-abweichung (Folgeschlag 2, r3)

**Datum:** 2026-11-30 · **Arbeitsbaum:** `/Development/ai-harness-init-report-stub`, Zweig
`report-stub`, HEAD `b0ef500c` · **Delta:** `989fa7cc..b0ef500c` (F-Δ-2-Fix `55d5162f`,
Rückverankerung `92e60342`, Keys `b0ef500c`) · **Vorgänger:**
[2026-11-30-slice-report-stub-adopter-abweichung-folgeschlag.md](2026-11-30-slice-report-stub-adopter-abweichung-folgeschlag.md)
(0 HIGH / 1 MEDIUM / 2 LOW) ·
**Plan:** [`docs/plan/planning/in-progress/slice-report-stub-adopter-abweichung.md`](../plan/planning/in-progress/slice-report-stub-adopter-abweichung.md) ·
**Bezüge:**
[MR-091](../../harness/conventions/MR-091-mutations-faelle-eines-slice-ab-neun-ueber-einen-ci-branch.md)
Setzung 1/2,
[MR-071](../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md),
[`AGENTS.md`](../../AGENTS.md) §3.6/§3.7 ·
**Gutachten:** geprüft gegen Plan/ADR/Hard Rules und die zwei Vorgänger-Reports, nicht gegen DoD.

## Evidenz-Kommandos (dieses Review)

- Delta: `git log --oneline 989fa7cc..b0ef500c` (3 Commits); Code-Berührungsmenge nur
  `55d5162f` (`anwenden.go:283`, `stub.go`-Kopf, `stub_test.go` neuer Wächter,
  `benutzerhandbuch.md` Baum/Satz) und `92e60342` (`test/mutations/900…`, neu `901…`); `b0ef500c`
  nur je-Check-Keys.
- **F-Δ-2-Bedingung gegen die Lese-Menge:** `Umzuege(b)` iteriert `b.Slices()` + `b.Plaene`
  (`anwenden.go:38–46`), `schreibeStubs` ruft `sliceStub` je Umzug mit `u.Neu != planNeu`
  (`anwenden.go:311–314`) — je Slice genau ein Nicht-Plan-Umzug. `grenzeAnwenden` entfernt
  NachGrenze-Slices aus `Wellenlose` (`grenze.go:145–151`), verbleibende OhneAdd-Slices sperren
  denselben Lauf an `add-commit`. Kein Bestand-Zustand mit `Slices() > 0` ohne
  Nicht-Plan-Umzug-Schreiben gefunden; einziger Rand: eine Slice-Datei mit `planName`-Treffer
  (bestehender Rand, beide Bedingungs-Fassungen dort identisch, vom Fix unberührt).
- **Welle-Plan + 0 Slices:** der neue Wächter
  `TestVorschauLiestDieSliceVorlageNurAmEigenenSlice` (Diff bestätigt, `stub_test.go:626–649`)
  sperrent nicht an `[vorlage]` und verlangt die `kein-slice`-Sonde (Positiv-Beleg gegen die
  leere Menge im selben Test). Rot-seen gegen den Altstand: **Fall 901** (Rückkehr auf
  `len(Umzuege(b)) > 0`) — Treiber-Lauf unten.
- **MR-071:** `grep -c 'func traegtSliceVorlage(b Bestand) bool { return len(b\.Slices()) > 0 }'
  internal/archive/anwenden.go` → **1** (Anker einmalig am heutigen Bestand, beide seds
  messen); `# files:` eindeutig je Fall (`internal/archive/anwenden.go` je Zeile 2 beider
  Fälle).
- **Zähne je Fall im Treiber** — Kopie des HEAD als getrennter Worktree `/tmp/review-reportstub-f2`
  (nach den Läufen entfernt — kein Rest im Baum, `git worktree list` bereinigt; die zwei
  local-Test-Targets standen in einer `probe.mk` neben der Makefile der Kopie, `go` nur hinter
  `make`):
  - `make MUTATE_CASES='900-archive-welle-go-slice-vorlage-bedingung-weg 901-archive-welle-go-slice-vorlage-am-plan-allein'
    mutate` → Gruen-Vorlauf, *„2 ok, 0 Befund(e)"*: Fall 900 →
    `TestVorschauLiestDieSliceVorlageNurMitUmzug rot`, Fall 901 →
    `TestVorschauLiestDieSliceVorlageNurAmEigenenSlice rot`.
  - **Mitfärben-Gegenprobe 900** (immer-true-Form, nur der benannte Wächter geskippt,
    `internal/archive` + `cmd/ai-harness-init`): **rot bleibt — genau der neue Wächter**
    (`TestVorschauLiestDieSliceVorlageNurAmEigenenSlice FAIL`, sonst `ok`) — die im 901-Kopf
    genannte Kopplung („die immer-true-Form von 900 färbt diesen Wächter mit") belegt.
  - **Mitfärben-Gegenprobe 901** (Umzugs-Rückkehr, nur der neue Wächter geskippt): **Suite
    grün** beide Pakete — die Exklusivität „unter ihr bleibt TestVorschauLiest…NurMitUmzug
    grün und färbt nur dieser Wächter" belegt.
- **Konsum-Form (MR-091):** `git branch -r | grep mutate/slice-report-stub` local → Spitzen
  `55d5162f`/`92e60342`; `git ls-remote` → Remote-Spitzen `ce53a0e5`/`bbfa75e0`; `git fetch
  origin …` (kein Push; zwei remote-tracking-Refs auf frischen Stand) → **`bbfa75e0` = Commit
  `mutate-ergebnis: slice-report-stub-adopter-abweichung @ 92e60342f0fa`, enthält `92e60342`**,
  `mutate-ergebnis.txt` committed: *„Fallmenge: 85 (Slice: 85)"* — das Werkzeug-Urteil, nicht
  eine Hand-Kürzung; **„Urteil: BEFUND"**, 51 Zeilen `BEFUND (kein Ergebnis im Log)`, darunter
  **Fall 900 selbst** (Shard 8, Exit 2, 65 s); 901 `ok` (Shard 9). Dieselbe Lage am Zug
  `55d5162f` (`ce53a0e5`, ebenfalls „Urteil: BEFUND").
- **Sensoren im Arbeitsbaum:** `make gates` → *„SKIP — der je-Check-Stempel deckt den
  vollstaendigen Satz"*, Exit 0 (Keys-Zug `b0ef500c`). Kein Rest im Baum: `git status` trägt
  nur diese Report-Datei (untracked).

## Findings

### F-2-1 — MEDIUM · Konsum-Urteil des CI-Mutationslaufs committed als BEFUND, unbeantwortet

- `kategorie`: MEDIUM
- `quelle`: [MR-091](../../harness/conventions/MR-091-mutations-faelle-eines-slice-ab-neun-ueber-einen-ci-branch.md)
  Setzung 1 · [`AGENTS.md`](../../AGENTS.md) §3.6 · [LH-QA-02](../../spec/lastenheft.md#lh-qa-02--reproduzierbarkeit)
- `pfad`: `origin/mutate/slice-report-stub-adopter-abweichung-92e60342` (Spitze `bbfa75e0`,
  `mutate-ergebnis.txt`) und `…-55d5162f` (Spitze `ce53a0e5`); Arbeitsbaum-Zug `92e60342`/`b0ef500c`
- `befund`: Die Konsum-Form ist je Folgeschlag-Zug geformt — Push nach `mutate/<Kennung>-<sha8>`,
  Fallmenge 85 als Werkzeug-Urteil (heilt die Fallmenge-Hälfte von F-Δ-1), Ergebnis committed.
  Beide committed Urteile enden **„Urteil: BEFUND"** — 51 von 85 Fällen „kein Ergebnis im Log"
  (Shards 0/2/4/6/7/8 Exit 2), darunter **Fall 900**, die Rückverankerung dieses Deltas; kein
  Commit nach `92e60342` (bis `b0ef500c` Keys) und kein Report-Teil trägt einen Ausgang. Die
  Lokal-Läufe dieses Reviews belegen die zwei Zähne unabhängig — der Befund trifft das
  Konsum-Verhältnis: ein committed rotes Konsum-Urteil am gelieferten Stand ist offen und die
  „BEFUND (kein Ergebnis im Log)"-Form trägt beide Lesarten (Shard-Infrastruktur oder verlorene
  Zähne), solange sie unaufgelöst dasteht.
- `verifizierbar`: ja — `git show origin/mutate/slice-report-stub-adopter-abweichung-92e60342:mutate-ergebnis.txt`.
- `klasse`: Pflicht-Probe (Konsum) nicht bis zum beantworteten Urteil geführt — drittes
  Auftreten der F-2/F-Δ-1-Klasse (Steering-Loop-Zähler am Slice-Closure §7)

### F-2-2 — LOW · Fall-900-Kopf trägt die frühere Anlagen-Fassung als Chronik

- `kategorie`: LOW
- `quelle`: [`AGENTS.md`](../../AGENTS.md) §3.7
- `pfad`: `test/mutations/900-archive-welle-go-slice-vorlage-bedingung-weg.sh:12` („Vor der
  Bedingung len(b.Slices()) > 0 trug diese Anlage die Form len(Umzuege(b)) > 0 (seit dem
  Folgeschlag-Fix steht die Bedingung am eigenen Slice).")
- `befund`: Der Kopf-Satz beschreibt die frühere Anlagen-Fassung und den Anlass ihrer Änderung —
  abwesender Text und Herkunft, nicht die geltende Zusage; die Herkunft ist als
  `· seit slice-report-stub-adopter-abweichung` (Fußzeile desselben Skripts, vorhanden)
  auflösbar, die frühere Form hält `git`. Keine der fünf Kommentar-Klassen trägt den Satz.
- `verifizierbar`: ja — Text des Fall-Kopfs.
- `klasse`: Kommentar trägt Chronik der früheren Fassung statt geltender Zusage

### F-2-3 — LOW · Mitfärben-Satz am Fall-900-Kopf zweideutig, eine Lesart durch Gegenprobe widerlegt

- `kategorie`: LOW
- `quelle`: [`AGENTS.md`](../../AGENTS.md) §3.6 (Mutations-Fall nennt einen Test, die Mutation
  färbt mehrere; Kopf-Behauptungen)
- `pfad`: `test/mutations/900-archive-welle-go-slice-vorlage-bedingung-weg.sh:11` („der Fall 901
  trägt die zweite (die Rückkehr zum Umzugs-Satz) und mitfärbt an denselben Zustand")
- `befund`: Die Behauptung „901 … mitfärbt" trägt zwei Lesarten. Gelesen als „901 färbt [den
  expect von 900] mit" ist sie falsch — Gegenprobe: unter 901s Mutation bleibt
  `TestVorschauLiestDieSliceVorlageNurMitUmzug` grün (Suite grün mit dem neuen Wächter
  geskippt, beide Pakete `ok`). Gelesen als „[900s immer-true-Form] färbt an denselben Zustand
  mit" tragen beide Gegenproben sie. Die exakte Form steht am Fall-901-Kopf; der 900-Kopf
  behauptet dasselbe Verhältnis in einer Form, die die Gegenprobe für eine Lesart nicht trägt.
- `verifizierbar`: ja — die zwei Mitfärben-Gegenproben im Evidenz-Abschnitt.
- `klasse`: Fall-Kopf trägt Mitfärben-Behauptung in zweideutiger Form (eine Lesart refuted)

### F-2-4 — LOW · Kommentar am Alt-Wächter trägt die Bedingung von vor dem Fix

- `kategorie`: LOW
- `quelle`: [`AGENTS.md`](../../AGENTS.md) §3.7 (Cutoff-bewusst) · Maintainability
- `pfad`: `internal/archive/stub_test.go:596–598` (Dok-Kommentar von
  `TestVorschauLiestDieSliceVorlageNurMitUmzug`)
- `befund`: Der Kommentar nennt die Lesens-Bedingung als „sliceStub ruft je Umzug … ein Lauf
  mit Umzug schon" — seit `55d5162f` liest die Slice-Vorlage nur je eigenem Slice; der
  Plan-allein-Umzug ist ein Umzug, der sie nicht liest (gemessen vom neuen Wächter wenige
  Zeilen darunter). Der Kommentar wurde in diesem Delta nicht geschrieben oder geändert — nach
  §3.7-Gutoff Bestand, kein Arbeitsauftrag; gemeldet als Drift an dem Gegenstand, den das Delta
  umbaut, und an der Stelle, die der Fall-900-Kopf (92e60342) als expect weiterführt.
- `verifizierbar`: ja — Text am Stand `b0ef500c` gegen `anwenden.go:283`.
- `klasse`: Zusage am Alt-Wächter komplementär zum geänderten Verhalten (Rest-Drift des
  F-Δ-2-Umbaus)

## Geprüft, ohne Befund

- **F-Δ-2 (heiled):** die Bedingung `len(b.Slices()) > 0` misst die Nicht-Plan-Umzüge —
  Bijektion über `Umzuege(b)`/`schreibeStubs` (Evidenz oben), kein falscher Sperren-Zustand
  gefunden, Kommentar (Kopf `traegtSliceVorlage`, `vorlagenSperren`) zieht mit und nennt die
  echte Aufruf-Menge; der Plan-ohne-Slice-Zustand sperrt nicht, gesichert durch die
  `kein-slice`-Sonde im selben Test (Positiv-Beleg gegen die leere Menge).
- **Fall 900/901 Zähne:** Treiber-Läufe je Fall ok (MR-071-Anker `grep -c` = 1 am heutigen
  Bestand, `# files:` eindeutig, beide seds messen); Rot-Beleg lokal im Treiber, 901 zusätzlich
  ok im CI-Konsum (Shard 9), der als Rückverankerungs-Verankerung des neuen Wächters gegen den
  Altstand rot färbt.
- **F-Δ-3 (heiled):** der korrigierte Handbuch-Baum nennt `.gitkeep` einmal unter
  `harness/conventions/`; der emittierte Bestand trägt genau eine `.gitkeep` und die
  MR-072-Datei (`internal/emit/templates_test.go:181/317/487`).
- **§3.7 an den neu geschriebenen Köpfen:** `traegtSliceVorlage`-Kopf, `vorlagenSperren`-Kopf,
  neuer Wächter-Kommentar und Fall-901-Kopf tragen Zusage/Kopplung/Grenze, keine Chronik, keine
  Befund-Kennung; Reste nur F-2-2/F-2-3.
- **Konsum-Kontrolle (Auftrag Punkt 3):** `git branch -r` + `git show` je Branch — Spitze
  `92e60342` bzw. (gefetcht) `bbfa75e0 <Commit „mutate-ergebnis: … @ 92e60342f0fa">` enthält
  `92e60342`; kein Push gefahren, kein fetch-tracked Ref verändert die Arbeitskopie.
- **Keys-Zug `b0ef500c`:** nur je-Check-Stempel; `make gates` im Arbeitsbaum SKIP über den
  gedeckten Satz (ADR-0108 Festlegung 3), Exit 0.
- **Out-of-Scope des Plans:** das Delta berührt kein `spec/`, kein `.harness/baseline/`, keinen
  Kurs-Baum.

## Zusammenfassung je Klasse

- **HIGH: 0** — kein Verstoß gegen aktive ADR oder Hard Rule, keine Gate-Lockerung, kein
  Stilles-Grün-Pfad, kein halluziniertes Gate im Delta.
- **MEDIUM: 1** — F-2-1 (MR-091 Setzung 1: Konsum-Form geformt, aber beide committed
  Konsum-Urteile „BEFUND" — Fall 900 eingeschlossen — ohne Ausgang im Zug; vor Merge zu
  klären).
- **LOW: 3** — F-2-2 (Chronik-Satz im Fall-900-Kopf statt geltender Zusage), F-2-3 (Mitfärben-
  Behauptung zweideutig, eine Lesart durch Gegenprobe widerlegt), F-2-4 (Kommentar des
  Alt-Wächters auf der Bedingung vor dem Fix — Cutoff-Bestand, Drift am umbauten Gegenstand).
- **INFO: 0** — die Bewertung der Vorgänger-INFO ist nicht berührt.

Vor Merge zu klären: F-2-1 (der Ausgang des committed BEFUND-Urteils am Konsum-Zug — Shard-Zähl
und Fall-900). F-2-2/F-2-3/F-2-4 sind je Implementer-Entscheidung zu ziehen oder als Grenze zu
tragen; die drei LOW teilen die Fall-900/Slice-Vorlage-Oberfläche mit F-Δ-2 und gehören mit der
Schließung des Slice in die Paarung.
