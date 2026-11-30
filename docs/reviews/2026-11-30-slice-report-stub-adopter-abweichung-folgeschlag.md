# Review — slice-report-stub-adopter-abweichung (Folgeschlag-Delta, r2)

**Datum:** 2026-11-30 · **Arbeitsbaum:** `/Development/ai-harness-init-report-stub`, Zweig
`report-stub`, HEAD `989fa7cc` · **Delta:** `dc61d12e..989fa7cc` (F-1-Code-Zug `dc61d12e`,
Handbuch-Baum `31c2df8d`, Review-Ablage `670d9ef9`, Pfad-Berichtigung `26791024`,
Keys `989fa7cc`) · **Erster Report:**
[2026-11-30-slice-report-stub-adopter-abweichung.md](2026-11-30-slice-report-stub-adopter-abweichung.md)
(F-1 MEDIUM, F-2 MEDIUM, F-3 LOW, F-4 INFO) ·
**Plan:** [`docs/plan/planning/in-progress/slice-report-stub-adopter-abweichung.md`](../plan/planning/in-progress/slice-report-stub-adopter-abweichung.md) ·
**Bezüge:**
[MR-091](../../harness/conventions/MR-091-mutations-faelle-eines-slice-ab-neun-ueber-einen-ci-branch.md)
Setzung 1, [ADR-0041](../plan/adr/0041-wellenloser-altbestand-geht-in-ein-sammel-archiv.md)
Festlegung 2, [ADR-0033](../plan/adr/0033-wellen-archivierung-als-unterkommando.md)
Festlegung 3, [MR-072](../../harness/conventions/MR-072-review-report-bekommt-beim-archivieren-einen-stub.md),
[`AGENTS.md`](../../AGENTS.md) §3.6/§3.7 ·
**Gutachten:** geprüft gegen Plan/ADR/Hard Rules und den ersten Report, nicht gegen DoD.

## Evidenz-Kommandos (dieses Review)

- Delta: `git log --oneline dc61d12e..989fa7cc` (5 Commits), `git diff --stat
  dc61d12e..989fa7cc` — Berührungsmenge: Keys, Review-Report, `docs/user/benutzerhandbuch.md`;
  `internal/archive/` nur in `dc61d12e`.
- Zähne je Entzugs-Beleg in `/tmp/review-reportstub-r2` (Worktree von `989fa7cc`, **nicht** im
  Arbeitsbaum; nach den Läufen entfernt — kein Rest; eigene Probe-Targets `probe-run` /
  `probe-all` / `probe-fassung` an der Makefile der Kopie, `go` nur hinter `make`):
  - **Rot vorab am Altstand:** Kopie auf `dc61d12e~1`, `stub_test.go` aus `dc61d12e` darüber —
    `make probe-run` → rot: `TestVorschauLiestDieWelleVorlageNurMitPlan` („Altbestand ohne
    Welle-Vorlage sperrt mit falschem Grund: [vorlage]") und
    `TestVorschauLiestDieSliceVorlageNurMitUmzug` („Lauf ohne Umzug sperrt … falsch:
    [ergebnisnotiz kein-plan kein-slice vorlage]"). Die zwei Wächter messen den F-1-Defekt
    am Altbestand, nicht ihre heutige Implementierung.
  - **899 am echten Bestand:** Kopie auf `dc61d12e` grün (`make probe-run`); Fall angewandt
    (Derivation → `return true`) → rot: der benannte Wächter. Mitfärben-Gegenprobe (nur der
    benannte Test geskippt, Mutation angewandt, `make probe-all`): **rot bleibt** —
    `TestArchiveWelleAltbestandSchreibtDieMengeDerVorschau` (cmd) färbt mit. Strukturaler
    Nebeneffekt derselben Stelle (`traegtWelleVorlage` treibt Sperre **und** Schreib-Menge),
    kein Exklusivitäts-Anspruch im Fall-Kopf → kein Befund.
  - **900 am echten Bestand:** Fall angewandt → rot: der benannte Wächter; nur der benannte
    Test geskippt, Mutation angewandt → **Suite grün** (`internal/archive`,
    `cmd/ai-harness-init` beide `ok`). Kein Mitfärben.
  - **Fassungs-Probe:** neuer Probe-Test (Plan-ohne-Slice-Baum: Welle-Plan + Ergebnisnotiz +
    fremder Slice, `archive-stub-slice.template.md` entfernt) → rot: `[kein-slice vorlage]` —
    siehe F-Δ-2.
- Bestallung: `make mutate-auswahl SLICE=slice-report-stub-adopter-abweichung` im Arbeitsbaum
  → *„84 Fall/Faelle ueber c11017584d15..HEAD (Schwelle 8 lokal)"* + Push-Anweisung
  `refs/heads/mutate/slice-report-stub-adopter-abweichung-989fa7cc`, „Fehler 10" (Exit 2 über
  `make`) — kein Push gefahren (Auftrag; dieselbe Grenze wie der Implementer).
- Report-Verweise: alle 9 Relativ-Ziele von
  `docs/reviews/2026-11-30-slice-report-stub-adopter-abweichung.md` gegen den Ruheort
  `docs/reviews/` gelöst (`[ -e ]` je Ziel) → alle vorhanden.
- Sensoren im Arbeitsbaum: `make mutate-auswahl` (oben), `make gates` → *„SKIP — der
  je-Check-Stempel deckt den vollstaendigen Satz"*, Exit 0 (Keys-Zug `989fa7cc`).

## Findings

### F-Δ-1 — MEDIUM · MR-091-Pflicht-Probe: Fallmenge handschriftlich gekürzt, CI-Hälfte offen

- `kategorie`: MEDIUM
- `quelle`: [MR-091](../../harness/conventions/MR-091-mutations-faelle-eines-slice-ab-neun-ueber-einen-ci-branch.md)
  Setzung 1 · [`AGENTS.md`](../../AGENTS.md) §3.6
- `pfad`: Implementations-Übergabe zum Delta („12 Fälle bestellt über Claim `dc61d12e`, Urteil
  „CI-Branch"", „bewusst nicht gepusht") · Fallbestand `test/mutations/`
- `befund`: Das Werkzeug bestellt seine Fallmenge selbst (`basis` = Commit, der den Slice-Plan
  anlegt → `c11017584`; kein Claim-Override im Aufruf) und ordert am Delta-Ende **84 Fälle**;
  die Übergabe nennt 12 über einen anderen Grund (`dc61d12e..` der Diff-Dateien) — eine
  hand-ausgewählte Teilmenge, nicht das Werkzeug-Urteil, dem Setzung 1 verlangt zu folgen.
  Der Pflicht-Push nach `mutate/**` und der CI-Lauf fehlen; damit sind die zwei
  `verify: full-smoke`-Fälle (772, 773) in dieser Lieferung **nirgends** gefahren — die
  lokalen Läufe der 10 non-full-smoke-Fälle (Beleg dazu: keine ablegbare Ausgabe im Repo)
  ersetzen die CI-Hälfte nicht („Beide Formen sind Pflicht, keine ist Wahl"). Die Zähne der
  neuen Fälle 899/900 sind unabhängig belegt (Evidenz oben), der Befund trifft die Probe-
  Disziplin, nicht die Wächter.
- `verifizierbar`: ja — der Push der Push-Anweisung und `git show FETCH_HEAD:mutate-ergebnis.txt`
  (oder `make mutate-auswahl` am Merge-Stand → 84 Fälle).
- `klasse`: Pflicht-Probe über dem Fall-Satz nicht gefahren bzw. nicht bis ans Werkzeug-Urteil
  geführt (zweites Auftreten nach F-2)

### F-Δ-2 — LOW · `traegtSliceVorlage` leitet breiter ab, als die Slice-Vorlage gelesen wird

- `kategorie`: LOW
- `quelle`: Plan LP 1 („die zwei Betriebsarten lesen dieselben Stub-Vorlagen", Fortwirkung der
  F-1-Klasse) · [`AGENTS.md`](../../AGENTS.md) §3.7
- `pfad`: `internal/archive/anwenden.go:282` (`traegtSliceVorlage`: `len(Umzuege(b)) > 0`), `:313`
  (`sliceStub` nur je Umzug mit `u.Neu != planNeu`) ·
  `internal/archive/anwenden.go:278–282` (Kommentar: „schreibeStubs ruft sliceStub je Umzug") ·
  `internal/archive/stub.go:104–106`
- `befund`: `Umzuege(b)` = Slices **samt Welle-Plan**; `sliceStub` (und damit die Lese-Berührung
  der Slice-Vorlage) läuft nur je Nicht-Plan-Umzug. Im Zustand „Welle-Plan vorhanden, 0
  eingesammelte Slices" ordert die Vorschau dadurch eine `[vorlage]`-Sperre an einer
  Slice-Vorlage, die der Lauf nie liest — Probe rot (Evidenz; sie tritt neben die ohnehin
  korrekte `kein-slice`-Sperre, ein gültiger Lauf wird deshalb nicht fälschlich geblockt,
  nur der Grund neben dem Block ist falsch). Zugleich misst der Kommentar den Aufruf falsch:
  für den Welle-Plan ruft `schreibeStubs` `welleStub`, nicht `sliceStub` — der Kopf
  beschreibt das Verhalten an dieser Stelle nicht.
- `verifizierbar`: ja — die Fassungs-Probe im Evidenz-Abschnitt.
- `klasse`: Sperren-Kandidat nicht je Betriebsart an der Vorlagen-Lese-Menge bedingt (Rest von
  F-1, schmaler)

### F-Δ-3 — LOW · Handbuch-Baum: `.gitkeep` doppelt, zwei `└──`-Geschwister unter `conventions/`

- `kategorie`: LOW
- `quelle`: [`AGENTS.md`](../../AGENTS.md) §3.7 (Beschreibung dessen, was da ist) ·
  [`LH-FA-02`](../../spec/lastenheft.md#lh-fa-02--zweiklassige-template-ablage-f3) (Baum-Nennung
  der dokument-only-Dateien)
- `pfad`: `docs/user/benutzerhandbuch.md:533–536` (`<!-- baum: dokument-only -->`-Baum)
- `befund`: Der eingefügte MR-072-Eintrag listet `.gitkeep` **zweimal** unter
  `harness/conventions/` (einmal `├──` vor, einmal `└──` nach dem Eintrag) und lässt zwei
  `└──`-Geschwister hintereinander stehen — die Eintrag-Zeile und der Wurzel-Satz tragen die
  Mitlieferung korrekt, der Baum zeichnet den Ist-Bestand (eine `.gitkeep`) nicht. Die
  Bestands-Fälle (614/616/617, 767–770) halten Richtung „genannt ohne emission" und
  „erfundener Pfad" und fassen den Duplikat-Eintrag nicht — die Abweichung bleibt unbewacht.
- `verifizierbar`: ja — `sed -n 533,536p docs/user/benutzerhandbuch.md`; der Fall-Kern der
  Bestands-Fälle bestätigt die Lücke (Duplikat ist ein emitierter Pfad, die Richtung
  „ungeannt"/„erfunden" misst andere Fälle).
- `klasse`: Baum-Nennung des Handbuchs trägt den emittierten Bestand nicht exakt

## Geprüft, ohne Befund

- **§3.6 Zähne des Deltas:** beide neuen Wächter rot vorab am Altstand (Evidenz: beide
  FAIL-Zeilen mit je dem F-1-Grund am Altbestand bzw. am umzugslosen Lauf), danach grün am Fix
  (`make probe-run` → `ok`); Fall 899 bindet die Welle-Bedienung am Altbestand-Lauf, Fall 900
  die Umzug-Bedierung am umzugslosen Lauf — die je-Fall-Entzüge färben am echten Bestand, die
  `# files:`-Anker passen (beide sed-Zeilen trafen `internal/archive/anwenden.go`; MR-071).
  Die Mitfärben-Proben: 899 ein legitimer strukturaler Mitfärber in cmd, 900 exklusiv gebunden.
- **Ein-Quellen-Fassung (Welle):** `traegtWelleVorlage` steht einmal (`anwenden.go:276`) und
  wird von beiden Seiten gerufen (`stub.go:121` Sperre, `anwenden.go:291` Schreiben); das
  Literal `len(b.Plaene) > 0` am alten Aufrufer ist weg. Die Restliterale tragen andere
  Kriterien (anwenden.go:121 Abbruch-Garde, :253 Ausgabeform, collect.go:198
  `EinPlanVorhanden`, vorschau.go:192 `planSperre`) — keine Kopie des Vorlagen-Kriteriums.
- **Ein-Quellen-Fassung (Umzug):** `schreibeStubs` erhält `umzuege` aus demselben `Umzuege(b)`
  (anwenden.go:132 → :218), keine zweite Formel — abgesehen von der Weite F-Δ-2 keine zweite
  Fassung.
- **Report-Verweise (26791024):** alle 9 Relativ-Ziele des Reports lösen vom Ruheort
  `docs/reviews/` auf — die 4-Ebenen-Formen (`../../harness/…`, `../plan/…`) sind die wahren
  Tiefen. Kein restlos falsches Ziel; der Commit-Nachzug der Kennungen trägt wie angegeben.
- **§3.7 an den neuen Kommentar-Köpen:** `traegtWelleVorlage`, der überarbeitete
  `vorlagenSperren`-Kopf und der Prüf-Kommentar der Wächter tragen Zusage/Kopplung/Grenze, keine
  Chronik, keine Befund-Kennung als Grund; die Tests nennen die Eigenschaft, die sie messen
  (beide Richtungen am Lauf), nicht die Implementierung. Abweichung nur die Fassungs-Ungenauigkeit
  in F-Δ-2.
- **Out-of-Scope des Plans:** das Delta berührt kein `spec/`, kein `.harness/baseline/`, keinen
  Kurse-Baum — die Grenzen (Kurse/Baseline, Spec-Doku) unberührt.
- **Handbuch-Satz:** die MR-072-Zeile nennt den mitgelieferten Eintrag je Datei, die
  Wurzel-Zeile sagt die Mitlieferung („der Bootstrap legt einen mit") — keine Zusage-Änderung
  an der Mitlieferung selbst; die dokument-only-Deklaration deckt mit den Bestands-Fällen, die
  sie tragen. Form-Abweichung des Baums: F-Δ-3.
- **Sensoren:** `make gates` im Arbeitsbaum → SKIP über je-Check-Stempel, Exit 0 (Evidenz);
  `make mutate-auswahl` lief das Werkzeug-Urteil ab (F-Δ-1), kein Rest im Arbeitsbaum, die
  Probe-Kopie ist entfernt.

## Zusammenfassung je Klasse

- **HIGH: 0** — kein Verstoß gegen aktive ADR oder Hard Rule, keine Gate-Lockerung, kein
  Stilles-Grün-Pfad, kein halluziniertes Gate im Delta.
- **MEDIUM: 1** — F-Δ-1 (MR-091 Setzung 1: Fallmenge hand-gekürzt statt Werkzeug-Urteil, Push
  nach `mutate/**` und CI-Lauf offen; 772/773 nirgends gefahren).
- **LOW: 2** — F-Δ-2 (`traegtSliceVorlage` breiter als die Lese-Menge, falscher `[vorlage]`-Grund
  im Plan-ohne-Slice-Zustand; Kommentar misst den Aufruf nicht exakt), F-Δ-3 (Baum-Duplikat
  `.gitkeep` im Handbuch).
- **INFO: 0** — die Bewertung des ersten Reports (F-4) ist durch das Delta nicht berührt.

Vor Merge zu klären: F-Δ-1 (der Push der ordinierten Menge und dessen Ergebnis). F-Δ-2 und
F-Δ-3 sind je Implementer-Entscheidung zu ziehen oder als Grenze zu tragen; F-Δ-2 ist ein
Rest derselben F-1-Klasse und gehört mit der Schließung des Slice in die Paarung.
