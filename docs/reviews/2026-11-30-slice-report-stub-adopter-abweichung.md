# Review — slice-report-stub-adopter-abweichung

**Datum:** 2026-11-30 · **Arbeitsbaum:** `/Development/ai-harness-init-report-stub`, Zweig
`report-stub`, HEAD `c50e84b4` · **Diff:** `cb9454c5..c50e84b4` (Arbeitszug `e1694fe2`,
Nachzug `3ab7a352`, reiner Move `ae474451` je [`AGENTS.md`](../../../AGENTS.md) §3.3;
`6d842a85`/`c50e84b4` je-Check-Ablage, nicht geprüft) ·
**Plan:** [`docs/plan/planning/in-progress/slice-report-stub-adopter-abweichung.md`](../plan/planning/in-progress/slice-report-stub-adopter-abweichung.md) ·
**Bezüge:** [ADR-0061](../../adr/0061-review-report-bekommt-beim-archivieren-einen-stub.md)
Festlegungen 1/2 (+1), [ADR-0033](../../adr/0033-wellen-archivierung-als-unterkommando.md)
Festlegung 3, [ADR-0037](../../adr/0037-bootstrap-stellt-den-tag-0-zustand-her.md) Festlegung 1,
[MR-072](../../../harness/conventions/MR-072-review-report-bekommt-beim-archivieren-einen-stub.md),
[MR-091](../../../harness/conventions/MR-091-mutations-faelle-eines-slice-ab-neun-ueber-einen-ci-branch.md),
[`LH-FA-02`](../../../spec/lastenheft.md#lh-fa-02--zweiklassige-template-ablage-f3) ·
**Gutachten:** geprüft gegen Plan/ADR/Hard Rules, nicht gegen DoD.

## Evidenz-Kommandos (dieses Review)

- Diff: `git merge-base main report-stub` → `cb9454c5`; `git diff --stat cb9454c5..c50e84b4`;
  `git show --numstat ae474451` (renames, 0/0 — reiner Move), `git show --numstat 3ab7a352`
  (Nachzug, 2 Dateien), `git show --stat e1694fe2`.
- Zähne je Entzugs-Beleg in `/tmp/review-reportstub-1` (lokaler Klon von `c50e84b4`, **nicht**
  im Arbeitsbaum; nach den Läufen zurückgesetzt und gelöscht — kein Rest):
  - `896-archive-welle-go-vorlagen-sperre-weg.sh` angewandt, `make test-go` → rot:
    `TestVorschauSperrtOhneFehlendeStubVorlageNamentlich`, `TestVorschauPrueftDieUmzugsVorlageNurBeiFund`,
    `TestVorschauSperrtGanzBeiNichtAufloesbaremVorlagenSatz` (internal/archive) sowie
    `TestArchiveWelleSperrtAmFehlendenReportStubVorlagePfad` (cmd — Mitfärbung der gemeinsamen
    Verdrahtungs-Stelle; der Fall-Kopf behauptet keine Exklusivität), und der Run-Log zeigt
    an derselben Mutation den Alt-Zustand: *„Abbruch nach Commit 1 (reiner Move)"* — den Defekt,
    den LP 1 verhindert.
  - `898-emit-mr072-adaption-weg.sh` angewandt, `make test-go` → rot:
    `TestEmittierteDateienTragenNurImZielAufloesendeKennungen` (Kennung ohne Variante),
    `TestTemplates_EmittierterBestandVollstaendig`, `TestTemplates_MinimalQuelle` — genau die drei
    Träger, die der Fall-Kopf nennt.
  - `897-emit-report-stub-verweis-weg.sh` angewandt,
    `make test-bats BATS_TARGET=test/archiv-stub-vorlagen.bats` → Faß 4 rot
    („die mitgetragene Report-Stub-Vorlage traegt die Stub-Form und den Adopter-Verweis"),
    Faß 5 (Gegenrichtung, repo-eigene Fassung) grün; Fäßer 2/3/6–10 grün.
  - Kandidaten-Bedingungen `len(b.Reviews) > 0` / `len(umzugsFunde) > 0` entzogen („if true"),
    `make test-go` → 11 cmd-`archive-welle`-Tests rot: die Bedingungs-Zusagen sind über die
    Bestands-Happy-Tests gebunden, nicht zahnlos.
- Bestands-Sensoren im Arbeitsbaum: `make comment-claims` → *114 Datei(en) geprueft, 0 Befund(e)* ·
  `make docs-check-host` → *3257 Datei(en) geprueft, 0 Befund(e)* (pinsync 3 Pins) ·
  `make gates` → *SKIP — der je-Check-Stempel deckt den vollstaendigen Satz*, Exit 0.

## Findings

### F-1 — MEDIUM · Sperren-Kandidat der Welle-Vorlage liest der Altbestand-Lauf nicht

- `kategorie`: MEDIUM
- `quelle`: Plan LP 1 („die zwei Betriebsarten lesen dieselben Stub-Vorlagen") ·
  [`AGENTS.md`](../../../AGENTS.md) §3.7
- `pfad`: `internal/archive/stub.go:96–118` (`vorlagenSperren`) ·
  `internal/archive/anwenden.go:283–300` (`schreibeStubs`: `welleStub` nur bei `len(b.Plaene) > 0`) ·
  `docs/user/benutzerhandbuch.md` (Neu-Satz in der `archive-welle`-Zeile)
- `befund`: `vorlagenSperren` prüft die zwei vendored Stub-Vorlagen **unbedingt**; der
  schreibende Lauf liest die Welle-Vorlage nur, wenn ein Welle-Plan umzieht — im
  `WAVE=altbestand`-Lauf nie. Fehlt dort nur die Welle-Vorlage, sperrt die Vorschau einen Lauf,
  der nichts gelesen hätte, mit dem Grund, er bräche „erst NACH Commit 1" — der trifft den
  Altbestand-Zweig nicht. Der Kommentar („die zwei vendored Stub-Vorlagen liest der Lauf je
  Umzug, sie werden darum ohne Bedingung geprueft"; „Nur eine Vorlage, die der Lauf WIRKLICH
  liest, sperrt einzeln") und der Handbuch-Satz („Fehlt dem Repository eine Stub-Vorlage, die
  ein Lauf liest") tragen das Verhalten an diesem Zweig nicht.
- `verifizierbar`: ja — ein Test (altbestand-Vorschau, Welle-Vorlage entfernt, erwartet: keine
  `[vorlage]`-Sperre) färbt am heutigen Stand rot.
- `klasse`: Sperren-Kandidat nicht je Betriebsart an der Vorlagen-Lese-Menge bedingt

### F-2 — MEDIUM · Pflicht-Probe `make mutate-auswahl` nicht gefahren

- `kategorie`: MEDIUM
- `quelle`: [`MR-091`](../../../harness/conventions/MR-091-mutations-faelle-eines-slice-ab-neun-ueber-einen-ci-branch.md)
  Setzung 1
- `pfad`: Implementations-Bericht zum Commit-Zug `e1694fe2..c50e84b4` (Ablage:
  `test/mutations/896–898`)
- `befund`: Die Fallmenge des Slices ist 3 (< 9) — nach MR-091 Setzung 1 führt der Implementer
  die Probe **lokal** über `make mutate-auswahl SLICE=slice-report-stub-adopter-abweichung` und
  folgt dem Urteil; „Beide Formen sind Pflicht, keine ist Wahl". Der Lauf blieb aus (Begründung
  im Bericht: Anlauf-6-Grenze). Die Zähne sind anderweitig belegt — von-Hand-Mutationen des
  Implementers und die drei Entzugs-Läufe dieses Review je Fall — die Probe selbst ist trotzdem
  nicht gefahren; der Ausgang gehört in §6/§7 der Closure bzw. in die Verifier-Übergabe.
- `verifizierbar`: ja — ein nachgeholter `make mutate-auswahl`-Lauf belegt oder widerlegt die
  Grenze.
- `klasse`: Pflicht-Probe über dem Fall-Satz nicht gefahren, Zähne anderweitig belegt

### F-3 — LOW · Mutations-Registry dünner als Plan §3 („je neuem Wächter ein Fall")

- `kategorie`: LOW
- `quelle`: Plan §3, Zeile `test/mutations/` ·
  [`harness/README.md`](../../../harness/README.md) §`make mutate` („gelistet heißt: wer keinen
  Fall in `test/mutations/` hat, ist unbewacht")
- `pfad`: `test/mutations/896-archive-welle-go-vorlagen-sperre-weg.sh` … `898-emit-mr072-adaption-weg.sh`
- `befund`: Acht neue Test-Behauptungen stehen im Diff (fünf Go, zwei bats-Fäßer, dazu die
  Umgebungs-Ergänzung `vorlagenBaum`); kuratierte Fälle tragen 3. Die Kandidaten-Bedingungen in
  `stub.go:115–120` und der cmd-Eingang binden über Happy-Tests des Bestands (Beleg: der
  Bedingungs-Entzug dieses Review färbt 11 Bestands-Tests) — aber kein gelisteter Fall,
  weshalb der Nacht-Sweep ihre Zähne nicht führt. Der Fall-Kopf von 896 benennt die Grenze
  selbst („der Fall misst die Verdrahtung …, nicht die Kandidaten-Bedingung je Vorlage").
- `verifizierbar`: ja — die Entzugs-Läufe im Evidenz-Abschnitt.
- `klasse`: Wächter-Zahn lebt außerhalb der kuratierten Fall-Anlage

### F-4 — INFO · Benannte Grenze bewertet: keine MR-072-Zeile im emittierten Index

- `kategorie`: INFO
- `quelle`: Plan LP 3 („in die emittierte `harness/conventions/`") und §1 Out-of-Scope ·
  Bewertungsauftrag des Handoffs
- `pfad`: `internal/emit/templates.go:462–474` und `:613–614` ·
  `.harness/baseline/v7.0.0/templates/harness/conventions.template.md:39` (§Baseline)
- `befund`: Kein Planbruch: LP 3 verlangt die **Mitlieferung des Eintrags** als Datei unter
  `harness/conventions/` — genau die legt `mr072AdaptionTarget` ab — und keine Index-Zeile. Die
  Kennung löst im Ziel über die mitgelieferte Datei (Name trägt sie), die Zitier-Fassung
  `harness/conventions.md §Baseline` löst gegen die Vorlage der emittierten Index-Datei. Der
  `§Adaptions-Block` des frischen Ziels führt nur MR-000 — der Eintrag ist für einen Adopter
  nur über den Stub-Verweis oder das Verzeichnis auffindbar. Grenze akzeptabel; eine
  Index-Zeile wäre beim ersten Adopter-Zusatz-Eintrag (Re-Baseline-/Adoptions-Slice)
  nachzuziehen, damit derselbe Ort nicht zwei Formen der Auffindbarkeit führt.
- `verifizierbar`: nein — Urteil, kein Gate; ablesbar an den oben genannten Zeilen.

## LP3-Übergabe (kein Code-Zug)

`anwenden.go` ist im Diff nicht berührt — der Wahl-Mechanismus (Baseline-Konformität vs.
Report-Stub am Träger) ist nicht implementiert, sonde­rn als Übergabe an den Architect benannt
(Folge-ADR Träger-Wahl). Das deckt LP 3 in seiner DoD-Hälfte („dem Architect zur Folge-ADR
übergeben … nicht in diesem Slice still entschieden") und den §6-Ausgang des Plans
(„Übergabe an den Architect in der Sequenz"); der Plan-§3-Tableau-Eintrag `anwenden.go` ist
dadurch nicht still entfallen, sondern über den Risiken-Ausgang abgelöst. Kein stiller
Widerspruch gegen [ADR-0061](../../adr/0061-review-report-bekommt-beim-archivieren-einen-stub.md)
Festlegung 3: kein Byte der Fähigkeit wurde zurückgebaut; die emittierte Fassung beschreibt die
Adaption, die der ausgelieferte Träger heute fährt.

## Geprüft, ohne Befund

- **LP 1 Quelle/Fassung:** `vorlagenSperren` misst dieselben zwei Auflösungen wie der
  schreibende Lauf — `VorlagenVerzeichnis` und `planningVorlagePfad` (`anwenden.go:506`), keine
  zweite Quellen-Fassung des Vorlagen-Pfads; die Umzugs-Fund-Menge ist dieselbe, aus der der
  Lauf seine Stub-Menge zieht (`referenzierteUmzuege`/`UmzugsFunde` über
  `SuchraumDifferenzial`+`Haenger`, gleicher Kern, gleiche Containment-Form `treffer`/
  `zieleTrifft`; Gleichheit gehalten von `TestFundeZeileUndGeschriebeneStubMengeHaltenAmLauf`).
  Kein Befund — außer der Betriebsart-Lücke F-1.
- **§3.3 Commit-Zuschnitt:** `ae474451` ein reiner `git mv` (numstat 0/0 je Datei), Inhalt und
  Verweise getrennt in `3ab7a352`, beide Messages tragen die Slice-Kennung. Kein Befund.
- **Zähne:** 896 (4 Wächter rot inkl. cmd-Eingang), 897 (bats Faß 4 rot, Faß 5 grün),
  898 (3 Wächter rot), Bedingungs-Entzug (11 Bestands-Tests rot) — alle je von Hand in der
  `/tmp`-Kopie gezogen, keins stutig. Kein Befund; Reste bei F-3.
- **§3.7 an den neuen Stellen:** `vorlagenSperren`-Kopf, Verdrahtungs-Kommentar in
  `vorschau.go`, `mr072Adaption`/`mr072AdaptionTarget`-Köpfe, `reportStubVorlage`-Kopf und die
  `kennungen_test.go`-Kommentare tragen Zusage/Kopplung/Abgrenzung/Grenze, keine Chronik, keine
  Befund-Kennung als Grund; Herkunft nur als ein auflösbares Feld (`slice-report-stub-adopter-abweichung`).
  Kein Befund — außer F-1 an der Vorlagen-Lese-Zusage.
- **ADR-0061 Festlegungen 1/2/3:** Stub an unveränderter Adresse, minimale Stub-Form, kein
  Mechanismus-Neubau — die Form-Proben (bats Fäßer 9/10) bleiben grün; die Stub-Form
  ([ADR-0033](../../adr/0033-wellen-archivierung-als-unterkommando.md) Festlegung 3) ist
  unberührt, die zwei vendored Vorlagen nicht angefasst. Kein Befund.
- **Repo-eigene Vorlage byte-unverändert / Fassungs-Trennung:** die dogfood-Vorlage trägt die
  Bestands-Kennung weiter (bats Faß 5; auch unter 897 grün), die mitgetragene trägt MR-072 und
  keine Dogfood-Kennung; `[ADR-0061]` steht in keiner emittierten Vorlage mehr außer der
  Umzugs-Vorlage — dort ausdrücklich Out-of-Scope des Plans (§1, ADR-0112 nicht umgebaut). Kein
  Befund.
- **MR-072 Adopter-Fassung gate-sicher im Ziel:** generischer Wortlaut, keine Dogfood-Kennung,
  Baseline-Stelle in Zitier-Form (`modul-06-roadmap.md` ohne Pfad-Präfix), kein Markdown-Link,
  `harness/conventions.md §Baseline` löst gegen die emittierte Index-Vorlage, der Inline-Code
  der Vorlage trifft den Zielpfad, den derselbe Lauf legt. Dem `make smoke`-Beleg gefolgt, kein
  zweiter Emit-Lauf nötig — die statische Prüfung deckt dieselben Stellen. Kein Befund.
- **MR-071 (Fall-Anlagen):** alle drei sed-Anker im Quell-Bestand angewandt (diesesReview hat
  sie je gefahren) — `files:`-Zeilen treffen reale Dateien. Kein Befund.
- **MR-091 Schwelle:** 3 Fälle < 9 — der CI-Branch-Weg wäre nicht zuständig gewesen; der
  Befund betrifft nur den lokal Pflicht-Teil (F-2).

## Zusammenfassung je Klasse

- **HIGH: 0** — kein Verstoß gegen aktive ADR oder Hard Rule, keine Gate-Lockerung, kein
  Stilles-Grün-Pfad, kein halluziniertes Gate im Diff.
- **MEDIUM: 2** — F-1 (Sperren-Kandidat unbedingt über der Welle-Vorlage trotz
  Betriebsart-Lese-Split), F-2 (MR-091 Pflicht-Probe nicht gefahren, Zähne anderweitig belegt).
- **LOW: 1** — F-3 (kuratierte Fall-Anlage dünner als Plan §3 versprach; Zähne über
  Bestands-Tests lebendig).
- **INFO: 1** — F-4 (benannte Grenze Index-Zeile geprüft und als tragbar bewertet).

Vor Merge zu klären: F-1 und F-2. F-3 kann je Implementer-Entscheidung mit oder ohne
Folge-Fällen geschlossen werden; F-4 trägt die Bewertung, verlangt keinen Zug in diesem Slice.
