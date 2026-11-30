# Verifikation — slice-report-stub-adopter-abweichung

**Datum:** 2026-11-30 · **Arbeitsbaum:** `/Development/ai-harness-init-report-stub`, Zweig
`report-stub`, HEAD `c7eda326` (Basis `cb9454c5`) · **Plan:**
`docs/plan/planning/in-progress/slice-report-stub-adopter-abweichung.md` ·
**Diff:** `git diff cb9454c5..c7eda326 -- '!*.key'` (Keys `6d842a85`/`c50e84b4`/`989fa7cc`/
`b0ef500c`/`c7eda326` nicht geprüft) ·
**Review:** 3 Reports, **0 HIGH** / 2+1 MEDIUM / 1+2 LOW / 1 INFO (`docs/reviews/2026-11-30-slice-report-stub-adopter-abweichung.md`
samt `-folgeschlag.md` und `-folgeschlag-2.md`).
**Gutachten:** geprüft gegen Plan/DoD und die dort genannten ADRs — nicht gegen Plan/ADR-Stil.
Kein Commit, kein Push, kein Merge.

## Mutations-Ergebnis vom CI-Branch (gelesen, gelöscht nur je Auftrag — hier kein Push)

Vom Branch-Weg gelesen (ls-remote → three Spitzen; Fetch lehnte die Refs ab, Inhalt via
API-by-SHA): `mutate/slice-report-stub-adopter-abweichung-92e60342` (Spitze `bbfa75e0` geprüfter
Commit **92e60342**), `…-55d5162f` (Spitze `ce53a0e5`, **55d5162f**),
`…-1e6fdb6c` (Spitze `0ab5ffa5`, geprüfter Commit **1e6fdb6c**). Fallmenge je Lauf: **85 (Slice:
85)** — Werkzeug-Urteil, nicht Hand-Kürzung. Je Lauf endet `Urteil: BEFUND` (Shard-Jobs mit
Kotlin/Gradle-Konflikt — viele Fälle „kein Ergebnis im Log"). **Konsum je Fall über drei Pushes:**
896 ok (Shard 5, Läufe 92e60342 und 55d5162f) · 898 ok (Shard 6, Lauf 1e6fdb6c) · 899 ok (Shard
7, Lauf 1e6fdb6c) · 901 ok (Shard 9, Lauf 92e60342) · **897 nie ok am CI** (alle drei Läufe Shard
4, kein Ergebnis im Log) · **900 am CI BEFUND** (Shard 8 des Laufs 55d5162f, 65 s, Exit 2) — die
beiden Träger am CI unbelegt, lokal nachgelesen (siehe Rot-Belege). **Offen:** die drei
mutate-Branches sind nicht gelöscht (Auftrag dieses Laufs: kein Push — Nachzug an den lauf mit
Push-Recht), und die drei committed BEFUND-Urteile tragen keinen Ausgang (F-2-1, v r3) — die
„kein Ergebnis im Log"-Zeilen tragen beide Lesarten (Shard-Infrastuktur oder verlorener Zahn), bis
die Shard-Treiber-Klasse (Kotlin/Gradle-Konflikt) gelöst und der Vollsweep nachgelesen ist.
Geprüfter Commit des letzten Laufs = **1e6fdb6c**; HEAD `c7eda326` trägt danach nur je-Check-Keys
(`b0ef500c`, `c7eda326`) — der Inhalt des verifizierten Diffs ist der verifizierter Commit.

## DoD je Punkt (Plan §2)

- **LP 1 — `--vorschau`-Sperre `[vorlage]`:** **bestätigt.**
  - Quelle/Fassung (Selbstlesung): `internal/archive/stub.go:84–147` (`vorlagenSperren`) liest
    dieselben zwei Auflösungen wie der schreibende Lauf — `VorlagenVerzeichnis` (`stub.go:79`) und
    `planningVorlagePfad` (`anwenden.go:520`, gelesen je `umzugStub` `anwenden.go:507` /
    `reportStub` `anwenden.go:531`); keine zweite Quellen-Fassung des Vorlagen-Pfads. Verdrahtung
    `vorschau.go:78` — je Betriebsart an `ber.Sperren` angehängt.
  - Ein-Quelle-Bijektion (Selbstlesung, je Bedingung): **Slice-Vorlage** — schreibt, iff
    `Umzuege(b)` einen Nicht-Plan-Umzug tragt (`anwenden.go:38–46` + `schreibeStubs`:
    `welleStub` iff `u.Neu == planNeu`, sonst `sliceStub`); sperrt, iff `len(b.Slices()) > 0`
    (`traegtSliceVorlage`) — `Umzuege(b)` iteriert genau `b.Slices()`+`b.Plaene` (F-Δ-2-Bijektion
    des r3-Reports geprüft, kein Gegen-Beispiel gefunden); **Welle-Vorlage** — schreibt, iff
    `u.Neu == planNeu`, und das setzt `len(b.Plaene) > 0`; sperrt, iff `len(b.Plaene) > 0`
    (Altbestand hat keinen Plan und liest nicht) — Bijektion je Richtung; **Report-Vorlage** —
    schreibeReportStubs (`anwenden.go:370–371`) iteriert `b.Reviews`, liest die Vorlage je
    Iteration; sperrt, iff `len(b.Reviews) > 0`; **Umzugs-Vorlage** — schreibt, iff
    `len(ziele) > 0` (frueher Return `anwenden.go` `schreibeUmzugStubs`), Fund-Menge aus
    `referenzierteUmzuege` = `UmzugsFunde` über dasselbe `SuchraumDifferenzial(dateien)` +
    dieselbe Containment-Form (`treffer(` scan.go:234` / `zieleTrifft` — beide
    `strings.Contains(inhalt, filepath.Base(ziel))`), `weg[datei]`-Filter in beiden — Bijektion
    über den geteilten Kriterium-Kern.
  - Beide Richtungen gemessen: namentlich je fehlender Kandidat
    (`TestVorschauSperrtOhneFehlendeStubVorlageNamentlich`,
    `TestVorschauPrueftDieUmzugsVorlageNurBeiFund` — echte Pfade: die Tests entfernen die
    realen Template-Dateien aus dem `.harness/baseline/…/templates`-Baum, kein nachgebauter
    Standort); still bei vollständigem Satz
    (`TestVorschauMeldetKeineVorlagenSperreAmVollstaendigenSatz`); Exit 3 ohne git-Zugriff am
    Betriebs-Eingang (`TestArchiveWelleSperrtAmFehlendenReportStubVorlagePfad`,
    `archive_welle_test.go:121–146` — assertiert `code == 3` und `len(g.rufe) == 0` und die
    namentliche Nennung des fehlenden Pfads).
  - Rot gesehen: Fall 896 am CI ok (zweimal); F-1-Nachzüge je 899 (CI ok) / 900 (lokal, unten) /
    901 (CI ok); der Altstand-Abbruch (*„Abbruch nach Commit 1 (reiner Move)"*) r1-Evidenz im
    Review-Report.
- **LP 2 — emittierte Vorlage trägt MR-072, repo-eigene bleibt ADR-0061:** **bestätigt.**
  Emit-Fassung `internal/emit/templates/planning/archive-stub-report.template.md` tragt am
  Zitier-Regel-Block `MR-072` und keinen `ADR-0061`-Verweis; die repo-eigene
  `docs/plan/planning/archive-stub-report.template.md` ist im ganzen Range **unverändert** (kein
  Diff-Eintrag) und trägt die Bestands-Kennung weiter (bats-Faß 5). Der Kennungs-Wächter
  (`TestEmittierteDateienTragenNurImZielAufloesendeKennungen`, bootstrapper-real je 14 Varianten)
  trennt die zwei Fassungen über die Zielpfade — kein Test behauptet die Form über die Quelle.
  **Rot-Sehen selbst nachgezogen** (der Satzwechsel war in keinem Report am alten Satz gezeigt):
  `/tmp`-Klon von `c7eda326`, die alte Emit-Vorlage zurückgestellt
  (`git checkout cb9454c5 -- internal/emit/templates/planning/archive-stub-report.template.md`,
  2×`ADR-0061`, 0×`MR-072`) → `make test-go`: **rot** —
  `TestEmittierteDateienTragenNurImZielAufloesendeKennungen:
  docs/plan/planning/archive-stub-report.template.md: emittiert ADR-0061 — erlaubt: MR-072`.
  Der Wächter ist am neuen Satz lebendig. 897 ok lokal (unten) und 898 ok am CI halten die
  Gegenrichtung.
- **LP 3 — Abweichung tragbar:** **bestätigt mit Grenze.** Der Bootstrap liefert den
  Adaptions-Eintrag mit: `mr072AdaptionTarget` = `harness/conventions/MR-072-review-report-…md`
  (`templates.go:612–620`), Adopter-Fassung generisch (keine Dogfood-Kennung, Baseline-Stelle in
  Zitier-Form, kein Platzhalter-Link — r1-Evidenz), Quell-Relpfad in der `.template.md`-Form der
  mitgetragenen Kopien, `skip-if-present` über die Idempotenz-Klasse der Emittenten-Sätze
  (Templates-Test bestand bei `test-go` grün am Ende). **Die Wahl am Träger (Flag/Konfig mit
  dokumentiertem Default) ist nicht implementiert** — laut DoD-Text selbst dem Architect zur
  Folge-ADR übergeben (Übergabe im Review-Report §LP3-Übergabe; der Plan §3-Row `anwenden.go` ist
  damit Code-ohne-Plan — kein stiller Widerspruch, aber Plan-Nachzug beim Planner, siehe unten).
  898 ok am CI; `TestTemplates_EmittierterBestandVollstaendig` / `MinimalQuelle` zählen die
  mitgetragene Datei.
- **`make gates` grün:** **bestätigt** — im Arbeitsbaum: *„SKIP — der je-Check-Stempel deckt den
  vollstaendigen Satz"* (13 Targets, Keys bei HEAD committet, CI auf dem Push — ADR-0108/0111);
  `make test` frisch im Arbeitsbaum: bats ok + `go test -count=1 ./...` — alle Pakete ok (inkl.
  `cmd/ai-harness-init`, `internal/archive`, `internal/emit`); `make mutate-greift`: *„881
  Fall/Faelle, 881 greifen, 0 Befund(e)"*.
- **Review durchgeführt, Report unter `docs/reviews/`:** **bestätigt** — 3 Runden, je Report mit
  Findings-Klassen; 0 HIGH. **Befund (Ablage):** `-folgeschlag.md` und `-folgeschlag-2.md` liegen
  **untracked** im Arbeitsbaum — bei der Closure mit committen (kein Zug dieses Laufs).
- **Doku-Update bei berührtem öffentlichem Vertrag:** **bestätigt** — `docs/user/benutzerhandbuch.md`:
  der `archive-welle`-Satz trägt die `[vorlage]`-Sperre je Lesens-Bedingung je Vorlage; der
  Handbuch-Baum nennt die MR-072-Mitlieferung an der conventions/-Stelle (einmal, neben
  `.gitkeep` — F-Δ-3 heiled).
- **Closure-Notiz / Register §7 / §6-Ausgänge / drei Paarungen:** **offen — Planner.** §7 im
  Plan ist Platzhalter; kein Ausgang fehlt am Plan (§6 je Risiko einen Ausgang je Closure-Form
  zu tragen ist Planner-Diskretion dieses Übergangs, nicht Verifier-Fund).

## Plan-vs-Code (beide Richtungen)

- **Plan §3 nannte `internal/archive/grenze.go` als Ort der Sperren-Klasse — gebaut ist sie in
  `internal/archive/stub.go` (`vorlagenSperren`) verdrahtet in `vorschau.go`; `grenze.go` ist im
  ganzen Range unberührt.** Kein Plan-Befund (die Klasse sitzt am Stub-Träger, ihre Gebrauch-
  Stelle bleibt die Vorschau), aber der Ort weicht vom Plan-Tableau — Plan-Nachzug bzw. Benennung
  in der Closure-Notiz dem Planner übergeben.
- **Plan §3 `anwenden.go` (Wahl am Träger) — nicht gebaut, Übergabe-Artefakt an den Architect**
  (siehe LP 3). Dokumentiert im Review-Report, keine still verworfenen Plan-Zeile; Planner zieht
  sie bei der Closure nach (Plan §3-Zeile als Übergabe-Umdeutung benennen).
- Fall-Nummern: Plan §3 ohne Nummern; 892/893/894 → 896/897/898 per Coordinator-Zuweisung
  (reiner Move `ae474451`, Numstat 0/0 je Datei — §3.3 zwei-Commits-Form erfüllt, r1 geprüft);
  899/900/901 neu je Review-Fassungen F-1 (dc61d12e) / F-Δ-2 (55d5162f, 92e60342).
- Gebaut ohne Plan: nichts weiter im Range — Out-of-Scope-Grenzen des Plans (vendored Stub-
  Vorlagen, Umzugs-Stub, Altbestand, Gates) unberührt; kein `spec/`- oder
  `.harness/baseline/`-Commit im Range.

## Rot-Belege (Selbstmessung)

- `make mutate-greift` (Arbeitsbaum, HEAD): *„881 Fall/Faelle, 881 greifen, 0 Befund(e)"*.
- MR-071-Anker je Fall, im Quell-Bestand gezaehlt (jeweils 1): 896 →
  `ber.Sperren = append(ber.Sperren, vorlagenSperren(root, b, ber.UmzugsStubs)...)` in
  `vorschau.go`; 897 → `MR-072` in der Emit-Vorlage (3); 898 →
  `out[mr072AdaptionTarget] = bytes.Clone(mr072Adaption)` in `templates.go`; 899/900/901 →
  `func traegtSliceVorlage(b Bestand) bool { return len(b.Slices()) > 0 }` /
  `func traegtWelleVorlage(b Bestand) bool { return len(b.Plaene) > 0 }` in `anwenden.go`
  (900/901 teilen denselben Anker, je einmal am heutigen Bestand — r3 gemessen; `# files:` je
  Fall eindeutig).
- **Fall 897 und 900 lokal am echten Bestand nachgelesen** (`/tmp`-Klon von `c7eda326`, mit
  lokalem Träger-Unterhalt `.harness/state/bin`; `make MUTATE_CASES='897-… 900-…' mutate`):
  *Gruen-Vorlauf test-bats/test-go*, *„2 ok, 0 Befund(e)"* — 897 → *„die mitgetragene
  Report-Stub-Vorlage traegt die Stub-Form und den Adopter-Verweis rot"* (bats, 10,48 s); 900 →
  *„TestVorschauLiestDieSliceVorlageNurMitUmzug rot"* (test-go, 1,45 s). Vollständig-keit der
  Teillauf-2-Faelle gemeldet. **Damit sind die zwei CI-unbelegten Faeller 897 und 900 am echten
  Treiber rot.** (Teillauf — kein Beleg-Slot-Verbrauch; der naechtliche Vollsweep gehoert der
  Rest-Nachbelegung.)
- Mitfaerben/Saetze 899/900/901 (r3-Evidenz, keine Selbstmessung je Grenze): nur der benannte
  Test geskippt + Mutation angewandt → 900: Suite gruen (kein Mitfaerben) / 901: rot bleibt
  (TestVorschauLiestDieSliceVorlageNurAmEigenenSlice faerbt mit). Die Mitfaerben-Saetze der
  Fall-Köpfe (Fassung nach `1e6fdb6c`) tragen die gemessene Form.

## Handbuch-Baum (`30df-`, dokument only am emittierten Baum)

Beleg nicht neu gezogen (wie beauftragt — `make smoke` gruen im Implemen-tier-Bericht), die
Aussagen-Träger geprüft: Handbuch-Baum-Zeilen tragen den mitgelieferten Eintrag and der echten
Stelle; die Wächter desselben Gegenstandes laufen grün am Endstand:
`TestTemplates_EmittierterBestandVollstaendig` / `TestTemplates_MinimalQuelle` (emittierte
Baum-Menge inkl. MR-072-Datei, `internal/emit` ok, 29 s) + `TestEmittierteDateien…` (14 Varianten,
ok) + bats-Faesser. Kein eigener Emit- oder Smoke-Lauf nötig.

## Offene Punkte je Planner-Zug / Architect (kein Zug dieses Laufs)

1. **F-2-1-Ausgang:** drei committed BEFUND-Urteile am Konsum (Shard-Jobreihe Kotlin/Gradle,
   897/900 am CI ohne Zahn-Nachweis — lokal nachgeholt) — Ausgang in §6/§7; der Rest: die
   "kein Ergebnis im Log"-Lesarten an der Vollsweep-Nachbelegung (Re-Lauf nach Treiber-Heal).
2. **Treiber-heal-Übergabe** (serielle Vorlauf-Spur für full-smoke-verifizierte Faelle —
   Implementer-Handoff) an Planner/Architect; Konsum-Laeufe der Faelle, die am CI an der
   Treiber-Klasse hängen (897/900, plus je-kein-Ergebnis-Menge), erst danach.
3. **Architect-Folge-ADR Träger-Wahl** (LP 3): Übergabe-Artefakt liegt im Review-Report
   (§LP3-Übergabe); Wahl-Schalter und dokumentierter Default gehören dort, nicht in diesem
   Slice (`· seit`-Anker der emittierten Fassung bleibt an MR-072).
4. **F-3-Verhältnis-Satz:** kuratierte Faeller für den Range-Satz stehen 896–901 — die cmd-Ein-
  gangs-Waechter bleiben ohne eigenen Fall (Grenze am 896-Kopf benannt, Mitfaerben am
  `TestArchiveWelleSperrtAmFehlendenReportStubVorlagePfad` gemessen — 896 am CI ok schliesst sie
  mit). Benennt die Closure den Rest-Stand (kuratiered vs "je neuem Waechter ein Fall") am
  Lerneintrag.
5. **F-4-Grenze:** keine MR-072-Zeile im emittierten Index — als tragbar benannt (r1);
  Nachzug beim ersten Adopter-Zusatz-Eintrag.
6. **Plan-Nachzug:** §3-Tableau (grenze.go → stub.go/vorschau.go; anwenden.go → Übergabe)
   benennen; Plan §2/§6 je Risiko je Ausgang; Paarungen (Anker · Folge-Slice · Register) beim
   Übergang nach `done/`.
7. **CI-Ref-Räumung:** `git push origin --delete` der drei Branches
   `mutate/slice-report-stub-adopter-abweichung-{1e6fdb6c,55d5162f,92e60342}` (die einzige
   report-stub-Gruppe am Remote, Rest-Set `mutate/slice-report-stub*` leer) — hier nicht
   ausgefuert (Auftrag: kein Push).
8. **Ablage der Review-Folgeschlag-Reports:** `-folgeschlag.md`/`-folgeschlag-2.md` liegen
   untracked im Arbeitsbaum — bei der Closure committen.

## Zusammenfassung

- **LP 1 bestätigt**, **LP 2 bestätigt** (Rot-Beleg am alten Satz selbst nachgezogen — rot am
  Kennungs-Wächter, exakt die behauptete Meldung), **LP 3 bestätigt mit Grenze** (Wahl am Träger
  ist Architect-Übergabe, kein stiller Plan-Wegfall), **Gates bestätigt** (SKIP über den gedeckten
  je-Check-Satz + frisches `make test`/`mutate-greift` grün), Review-DoD bestätigt, Doku-DoD
  bestätigt; Closure-DoDs offen (Planner).
- Plan-vs-Code: beide Abweichungen (Sperren-Ort, LP3-Row) benannt, keine still entfallene
  Plan-Zeile; kein Gebautes ohne Plan über den Übergabe-Fall hinaus.
- Die drei CI-Konsum-Urteile (BEFUND) tragen keinen Ausgang, sind aber je Fall aufgelöst:
  896/898/899/901 ok am Konsum, 897/900 lokal am echten Treiber rot — die zwei verbleibenden
  Lesarten („kein Ergebnis im Log") hängen an der Kotlin/Gradle-Treiber-Klasse und gehoeren zum
  Treiber-heal-Übergabe-Set, nicht zu diesem Slice.
