# Slice mutations-vorlauf-split-v1: Der Mutations-Grün-Vorlauf spaltet — Basis-Suite einmal je Lauf, Fall-Wächter am `# expect:`-Target (Zug 1), diff-geleitete Auswahl-Form (Zug 2) und Mutations-Branch-Nachzug ohne Warteschleife (Zug 3)

**Welle:** ohne Welle — der Auslöser ist der Auftraggeber-Entwurf über den
Mutationstreiber, keine Closure-Bedingung, die von der DoD dieses Slice
verschieden wäre; die Konsum-Pflicht der Wächter-Fälle steht in
[ADR-0120](../../adr/0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md)
Festlegung 5, nicht in einer Welle.

**Bezug:** [ADR-0120](../../adr/0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md)
(implementiert; Festlegungen 1–5), [ADR-0114](../../adr/0114-mutations-gruen-vorlauf-je-driftfaecher.md)
(Festlegung 1 teilsuperseded durch
[ADR-0120](../../adr/0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md);
Festlegung 2 env-Auszug in Kraft,
Festlegung 3 Fall-Sensor-Form), [ADR-0116](../../adr/0116-mutations-rot-stempel-je-fall.md)
(Festlegung 4 — Konsum-Selektion; Festlegung 3 — kein Rück-Stempel),
[ADR-0111](../../adr/0111-ci-stempel-eingecheckt-committed-je-check-keys.md)
Festlegung 5 (kein Schreiber am Mutations-Zug),
[ADR-0107](../../adr/0107-die-mutations-record-granularitaet-ist-je-fall.md)
(Record-Granularität je Fall),
[`MR-017`](../../../../harness/conventions.md#mr-017--default-regel-für-emittierte-prüfbereiche-fail-closed)
(fail-closed-Richtung des Basis-Zugs),
[`MR-071`](../../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand),
[`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit)
(Anlagen-Disziplin je neuem/geändertem Fall),
[`MR-059`](../../../../harness/conventions.md#mr-059--jede-kennungs-erkennung-trägt-die-zugelassenen-formen-die-fundliste-steht-im-vorgang)
(Fall-Namen und Push-Ref-Namen),
[`MR-014`](../../../../harness/conventions.md#mr-014--ci-auf-frischem-klon-github-actions)
(CI-Konsum am Push),
[`LH-QA-02`](../../../../spec/lastenheft.md#lh-qa-02--reproduzierbarkeit),
[`LH-QA-01`](../../../../spec/lastenheft.md#lh-qa-01--keine-halluzinierten-gates-f4-f5-f6).

**Berührte Spec-Stellen:** `—` — der Mutations-Treiber trägt keinen
Gate-Vertrag ([ADR-0120](../../adr/0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md),
Absatz „Schärft"); die Form-Zusagen leben an
[`harness/sensors/mutate.md`](../../../../harness/sensors/mutate.md) und den
genannten ADRs.

**Verantwortlich:** pt9912 (Zweig `slice-mutations-vorlauf-split-v1`) —
Implementer-Lauf im eigenen Arbeitsbaum (`git worktree` neben dem Repo,
Modul 5 §Lifecycle als State Machine).

**Autor:** pt9912 (Rolle Planner). **Datum:** 2026-11-29.

---

## 1. Ziel und Abgrenzung

**Ziel:** Der Mutations-Grün-Vorlauf spaltet in die zwei Züge der
Accepted-[ADR-0120](../../adr/0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md)
— **Zug 1 (Treiber, LP1):** die Basis-Suite (`make test-bats` / `make
test-go`) fährt einmal je Vollauf/Teillauf an der ersten Isolationskopie
(beide Stufen, fail-closed vor der ersten Mutation); je Fall fährt nur der
genannte Wächter aus der `# expect:`-Zeile (Bats `-f` je Wächter-Form / Go
`-run` je Test-Namen) über der Fall-Kopie — vor der Mutation grün, nach ihr
rot, am selben Wächter; die faulen je-Worker-je-Modus-Vorläufe entfallen.
Daneben zwei Züge aus demselben Auftraggeber-Entwurf: **Zug 2 (Auswahl,
LP2):** [`harness/tools/mutate-auswahl.sh`](../../../../harness/tools/mutate-auswahl.sh)
trägt eine diff-geleitete Form — geänderte `test/mutations/`-Pfade gehen nach
Anlagen-Form direkt auf Fall-Namen, statt den
O(geänderte Pfade × Fall-Anlagen)-Einlese-Loop zu fahren (gemessen: drei
hängende Läufe à über 400 s Pipe-Wartet bei 99 geänderten Pfaden, Exit 124 je
Wache); die Ausgabe bleibt dieselbe — Fallmenge, CI-Branch-Urteil, lokale
Fall-Zeile. **Zug 3 (Nachzug, LP3):** je geändertem Fall-Satz pusht der
Implementer-Zug die Mutations-Rot-Stempel-Konsum-Kette je neuem Ref-Namen
(die fail-closed Form-Namen-Kontrolle an den Namen bleibt), und der
CI-Konsum liest `mutate-ergebnis.txt` — kein Warten in Abfrage-Schleife.
Alle drei Züge gehören derselben Schicht (Harness-Mechanik bash + bats-Wachen)
und sind einzeln lieferbar.

**Ausdrücklich NICHT in diesem Slice** — je Punkt mit Begründung:

- **Die Wächter-Fälle (b-1)/(b-2) und die README-Zelle der Konsum-Skizze** —
  im Konsum-Zug je [ADR-0120](../../adr/0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md)
  Festlegung 5; die Kennung `slice-mutate-vorlauf-je-driftfaecher-v1` bleibt
  als Konsum-Adresse stehen (Klasse 1 — ein Folge-Slice übernimmt es; seine
  Eröffnung als Slice-Datei ist Folgepflicht des Konsums, nicht dieses Slices,
  s. §6).
- **Kein Umbau der Stempel-Kette** — kein Treiber-Zug schreibt je-Check-Keys
  oder E2E-Keys, kein Rück-Stempel ([ADR-0120](../../adr/0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md)
  Festlegung 4; [ADR-0111](../../adr/0111-ci-stempel-eingecheckt-committed-je-check-keys.md)
  Festlegung 5, [ADR-0116](../../adr/0116-mutations-rot-stempel-je-fall.md)
  Festlegung 3). Bestand trägt bewusst (Klasse 2).
- **Keine Änderung an den Fall-Anlagen des Bestands (`test/mutations/*.sh`)** —
  Zug 2 und Zug 3 berühren Selektor und Nachzugs-Weg, nicht die 856 Anlagen;
  [`MR-071`](../../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand)/[`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit)
  binden je geändertem/neuem Fall, den die drei Züge selbst einführen (Klasse
  4 — andere Schicht desselben Baums).
- **Kein env-Auszug-Rückbau** an jedem inneren `make`-Zug —
  [ADR-0114](../../adr/0114-mutations-gruen-vorlauf-je-driftfaecher.md)
  Festlegung 2 in Kraft je
  [ADR-0119](../../adr/0119-der-gruen-vorlauf-leack-slice-ist-geliefert-nicht-gegenstandslos.md)
  Festlegung 1 (Klasse 2).
- **Keine Treiber-Migration nach Go** — abgewählt als
  [Alternative D](../../adr/0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md);
  kein Hebel auf dem gemessenen Kurs (Klasse 3 — anderer Vorgang).
- **Keine Form der Mutations-Züge im emittierten Baum** — eigener
  Re-Evaluierungs-Trigger 4 von
  [ADR-0120](../../adr/0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md);
  hier nur der Dogfood-Treiber (Klasse 4).

## 2. Definition of Done

- [x] **LP1 (Treiber):** der Basis-Zug fährt einmal je Vollauf/Teillauf
      (beide Stufen, kein Fall-Urteil) und bricht einen roten Baum vor der
      ersten Mutation fail-closed ab; je Fall fährt der Fall-Zug das
      `# expect:`-Target (Bats `-f` je Form / Go `-run` je Namen) vor der
      Mutation grün und nach ihr rot, Form-Matched am selben Text; ein Fall
      ohne Narrow-Target (full-smoke-Klasse) fährt den Check wie heute. Nachweis
      über `test/mutate-driver.bats` je
      [ADR-0120](../../adr/0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md)
      Fitness-Funktion (Happy/Negative/Boundary); Negative: der Basis-Zug
      fällt still weg → rot, der Wächter-Vorlauf-Zug fällt still weg → rot —
      je eine rote Probe am realen Treiber, nicht an einer Fixture-Fassung
      (`AGENTS.md` §3.6).
- [x] **LP2 (Auswahl):** `make mutate-auswahl` urteilt in diff-geleiteter
      Form mit unveränderter Ausgabe — Fallmenge, CI-Branch-Urteil
      (Exit 0 lokal / Push `mutate/<kennung>-<sha8>`, über `make` Exit 2),
      lokale Fall-Zeile; die Bestands-Anlagen-Form der `# files:`-Muster bleibt
      am Urteil (muster_zu_regex, `*` über `/` hinweg). Nachweis über
      `test/mutate-auswahl.bats`; Wache: dieselbe Fallmenge wie die
      Einlese-Form an einem Pfad-Satz der Größe des Vorgang-Bestands
      (99 geänderte Pfade) — rote Probe je §3.6 an der Auswahl selbst.
- [x] **LP3 (Nachzug):** der Push je geändertem Fall-Satz nutzt je neuem
      Ref-Namen mit erhaltenen fail-closed Form-Namen-Kontrolle, und der
      CI-Konsum liest `mutate-ergebnis.txt` statt einer Abfrage-Schleife.
      Nachweis über `test/mutate-keys.bats` /
      `test/mutate-auswahl.bats`; je geändertem Fall trägt
      [`MR-071`](../../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand)/[`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit).
- [x] `make gates` grün.
- [x] Review durchgeführt, Report unter `docs/reviews/` liegt vor
      (volle Slice-Kennung im Dateinamen) — Rollenwechsel nach Schritt 8
      des Minimal Agent Workflow (`AGENTS.md` §6), kein Self-Review.
- [x] Doku-Update: [`harness/sensors/mutate.md`](../../../../harness/sensors/mutate.md)
      — die zwei Vorlauf-Züge (Zug 1), die diff-geleitete Auswahl-Form (Zug 2)
      und der Nachzugs-Zug ohne Warteschleife (Zug 3) in der §CI-Branch- und
      Treiber-Prosa; `make docs-check-host` grün.
- [x] Closure-Notiz mit Steering-Loop-Lerneintrag.
- [x] Beobachtungs-Register (`../observations/`) fortgeschrieben —
      neues Verzeichnis oder weitere Evidence-Datei; keine Beobachtung
      angefallen ist ebenfalls eine Antwort und wird in §7 notiert.
- [x] Jedes Risiko aus §6 trägt einen Ausgang
      (eingetreten / entfallen / weiter offen).
- [x] Die drei Paarungen (Anker · Folge-Slice · Register) — geprüft von der
      nächsten Welle-Closure (Repo mit Wellen; dieser Slice wellenlos —
      Träger der Prüfung ist hier die eigene Closure, je Modul 6 *Träger im
      Repo ohne Wellen*; Ergebnis je §7).

## 3. Plan (vor Code)

| Datei / Komponente | Änderungs-Art | Begründung |
|---|---|---|
| [`harness/tools/mutate.sh`](../../../../harness/tools/mutate.sh) — Treiber | update | Zug 1/LP1 — Basis-Zug einmal je Lauf (beide Stufen an Kopie 1, vor dem Fork, fail-closed je [`MR-017`](../../../../harness/conventions.md#mr-017--default-regel-für-emittierte-prüfbereiche-fail-closed)), Fall-Zug Narrow am `# expect:`-Target (Bats `-f` / Go `-run`) vor grün/nach rot, Entfall der faulen je-Worker-je-Modus-Vorläufe, env-Auszug je innerem Zug bleibt, kein Schreiber am Mutations-Zug |
| [`harness/tools/mutate-auswahl.sh`](../../../../harness/tools/mutate-auswahl.sh) | refactor | Zug 2/LP2 — diff-geleitete Fall-Auswahl: geänderte `test/mutations/`-Pfade nach Anlagen-Form direkt auf Fall-Namen; Ausgabe-Form (Fallmenge, CI-Branch-Urteil, lokale Fall-Zeile) und Exit-Klassen unverändert |
| [`harness/tools/mutate.sh`](../../../../harness/tools/mutate.sh) — Nachzugs-Zug | update | Zug 3/LP3 — Push je neuem Ref-Namen je geändertem Fall-Satz, Form-Namen-Kontrolle fail-closed; CI-Konsum liest `mutate-ergebnis.txt` (kein Warten in Abfrage-Schleife) |
| [`test/mutate-driver.bats`](../../../../test/mutate-driver.bats) | update | Happy: Basis-Zug einmal je Lauf ohne Fall-Urteil; je Fall das Target vor grün/nach rot, Form am selben `# expect:`-Text. Negative: Basis-Zug fällt still weg → rot; Wächter-Vorlauf fällt still weg → rot; je Fall die Suite statt des Targets → rot. Boundary: env-Auszug je innerem Zug; Fall ohne Narrow-Target fährt den Check wie heute — je [ADR-0120](../../adr/0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md) Fitness-Funktion |
| [`test/mutate-auswahl.bats`](../../../../test/mutate-auswahl.bats) | update | Happy: Fallmenge + CI-Branch-Urteil + lokale Fall-Zeile in diff-geleiteter Form je Bestands-Anlagen-Form. Boundary: leere/geänderte `test/mutations/`-Menge, fehlender Claim-Basis (fail-closed), Fall-Namen je [`MR-059`](../../../../harness/conventions.md#mr-059--jede-kennungs-erkennung-trägt-die-zugelassenen-formen-die-fundliste-steht-im-vorgang) — Wache über der Ausgabe-Gleichheit gegen die Einlese-Form |
| [`test/mutate-keys.bats`](../../../../test/mutate-keys.bats) | update | Boundary: je-Fall-Rot-Stempel-Konsum liest `mutate-ergebnis.txt` ohne Warteschleife; Push je geändertem Fall-Satz je Ref-Namen mit Form-Namen-Kontrolle — je [ADR-0116](../../adr/0116-mutations-rot-stempel-je-fall.md) Festlegung 4 |
| [`harness/sensors/mutate.md`](../../../../harness/sensors/mutate.md) | update | Doku-Update: die drei Züge (Vorlauf-Split, Auswahl-Form, Nachzug) in Treiber- und §CI-Branch-Prosa — kein Gate-Zeile, kein Target |

## 4. Trigger

**Start** (`next` → `in-progress`): sofort — Claim, Arbeitsbaum und Verantwortlich
sind am Übergang gesetzt; kein fremder Auslöser steht aus.

**Rückführungen:**

- `in-progress` → `next` (zu groß, zurück zur Zerlegung): ein Zug wächst über
  die Harness-Mechanik hinaus (CI-Workflow-Zelle emittiert oder Fall-Anlagen
  des Bestands berührt) oder der LP1-Diff ist in einer Review-Sitzung nicht
  mehr prüfbar — dann Zerlegung je Konsum-Skizze
  ([ADR-0120](../../adr/0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md)
  Festlegung 5).
- `in-progress` → `open` (blockiert — Carveout?): ein Treiber- oder
  Auswahl-Zug fährt am Host nicht (nicht-Linux-Nacht,
  [`AGENTS.md`](../../../../AGENTS.md) §3.9), oder der rot-Beleg am realen
  Treiber lässt sich vor dem Zug-1-Landing nicht führen — dann Carveout-Prüfung
  (Modul 7) statt stiller Schwellen-Senkung.

## 5. Closure-Trigger

DoD (LP1–LP3) belegt mit den genannten Wachen (inklusive je roter Probe am
realen Treiber bzw. an der Auswahl selbst), Review-Report unter `docs/reviews/`
mit voller Kennung, `make gates` grün mit frischem
`record-gates`-Stempel — Lerneintrag in §7, Risiko-Ausgänge je §6, Doku-Update
gefahren. Übergang nach `done/` erst mit gefüllter §7.

## 6. Risiken und offene Punkte

- Die je-Fall-Suite-Beweise schrumpfen auf Basis-Ebene — ein Fall, der an
  einem Umfeld-Zug des Treibers scheitert, hat keinen je-Fall-Suite-Beweis
  ([ADR-0120](../../adr/0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md)
  Festlegung 3, akzeptiertes Negativ) — **Ausgang:** entfallen — die Grenze
  trägt Festlegung 3 als benanntes Negativ; auf einen Wächter für
  die je-Fall-Suite wird nicht beharrt. Beleg: Verifier-Bericht
  `docs/reviews/2026-11-30-slice-mutations-vorlauf-split-v1-verify.md`
  (LP1) — der je-Fall-Zug misst das Target vor der Mutation, der Basis-Zug
  trägt den Baum.
- Die diff-geleitete Auswahl divergiert von der Einlese-Form (zu breit oder
  zu eng gelesen) — **Ausgang:** eingetreten → Folge-Slice
  (Anlagen-Form-Namen je [`MR-071`](../../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand)/[`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit)
  auf die diff-geleitete Menge); entfallen bei tragender Ausgabe-Gleich-Wache
  über beide Züge — **Ausgang:** entfallen — die Ausgabe-Gleich-Wache trägt
  (99-Pfad-Gleichheit in `test/mutate-auswahl.bats` gegen die Einlese-Form)
  und der CI-Nachzug liest aus derselben Auswahl die Fallmenge 61
  (Slice: 61); die Anlagen 849/871/872 halten die Formen je
  [`MR-071`](../../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand)/[`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit)
  am diff-geleiteten Bestand. Beleg: Verifier-Bericht (LP2) und der Nachzug
  `gepruefter Commit: 28c1141e` (Ergebnis-Commit `2ee37a8b`).
- Der Konsum-Kennung `slice-mutate-vorlauf-je-driftfaecher-v1` von
  [ADR-0120](../../adr/0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md)
  Festlegung 5 fehlt die Slice-Datei — der Wächter-Fälle-Nehmer ist noch keine
  Adresse im Planning-Baum — **Ausgang:** weiter offen →
  `BEO-ALL/konsum-skizze-traegt-adresse-ohne-slice-datei` im Beobachtungs-
  Register (Erst-Anlage, beleglos benannt). Die Slice-Datei ist bei der
  Closure nicht eröffnet (`grep -rl 'mutate-vorlauf-je-driftfaecher-v1'
  docs/plan/planning/` → 1 Treffer, der Verweis des Plans selbst).
- Der Nachzugs-Push liest der Konsum, bevor der Push liegt, oder ein Ref-Name
  kollidiert — **Ausgang:** entfallen — die fail-closed
  Form-Namen-Kontrolle bleibt, und der Konsum liest die Datei erst nach dem
  Push-Zug. Beleg: der Nachzug lief je neuem Ref-Namen
  (`gepruefter Commit: 28c1141e`), die sechs Refs je 8-Hex-Suffix-Form waren
  kollisionsfrei und sind nach dem Beleg gelöscht (`git ls-remote` danach
  leer; Verifier-Bericht, LP3).

## 7. Closure-Notiz

*(Reihenfolge: vor dem `git mv` nach `done/` füllen; die letzte DoD-Zeile —
die drei Paarungen — prüft die nächste Welle-Closure.)*

- **Was hat funktioniert:** alle drei Züge je eigenem Diff — der Basis-Zug
  fährt einmal je Lauf an Kopie 1 fail-closed vor dem Fork (`green_prerun`),
  der Fall-Zug fährt je Fall nur das `# expect:`-Target; die Auswahl liest
  diff-geleitet (Wanduhr 8,74 s gegen über 400 s Exit 124 je Wache der
  Einlese-Form, gemessen im Verifier-Bericht
  `docs/reviews/2026-11-30-slice-mutations-vorlauf-split-v1-verify.md`) mit
  byte-gleicher Fallmenge; der CI-Nachzug schreibt `mutate-ergebnis.txt`, das
  der Konsum liest statt in einer Abfrage-Schleife zu warten —
  `Urteil: gruen` über 61 Fälle, `gepruefter Commit: 28c1141e`.
- **Was ging anders als geplant:** drei Befund-Klassen unter dem Lauf — (a)
  Review F-1: der Basis-Zug fuhr im Einzeltoken-Mix (`test-bats` und `test-go`
  je Einzeltoken, der übliche Vollsweep) nur eine Stufe; der Fächer folgt je
  vorkommendem Einzeltoken (Commit `7c1519aa`, Anlage `871`). (b) Der
  env-Auszug entzog dem inneren Zug nur die Umgebungs-Variante —
  Kommandozeilen-Variablen wandern via `MAKEFLAGS` in jedes Sub-`make`;
  die Auszug-Zeile trägt dies (`66f6b9a0`, Fall `849` auf die erweiterte
  Zeile gezielt). (c) drei CI-Infrastruktur-Befunde am Runner traten vor dem
  je-Fall-Satz auf (a-check-Carrier am Shard `79407680`, bats-Fassungs-Zug
  `29ac4186`/`fcddb9c1`), keiner trug Treiber-Logik. Offen übergeben an die
  zwei Folge-Läufer (sprach-gates, mutate-rot-stempel): die Anlagen-Fläche
  `871`/`872` — deren `# files:`-Zuschnitte kollidieren mit den
  branch-gebundenen Zuschnitten der Sprach-Skripte, die dieselben zwei Fälle
  führen — und die Kommentar-Fläche an `harness/tools/mutate.sh` (env-Auszug-
  Zeile nach dem `MAKEFLAGS`-Zusatz); beide sind beim nächsten Anfassen der
  Anlagen zu ziehen.
- **Steering-Loop-Eintrag:** gezählt, nicht verkörpert — keine geschärfte
  Regel, kein neuer Sensor, keine Spec-Lücke. Der Verifier-Übergabe-Rest
  (Wächter `worker-zug-kann-sigint-fangen` in `test/mutate-driver.bats`
  ohne Fall in `test/mutations/`, Rot-Beleg nur die Commit-Aussage
  `367b62bf`) zählt als Auftreten der Klasse
  `BEO-ALL/neuer-waechter-ohne-mutations-fall`; der bestehende Folge-Slice
  `slice-der-mutations-treiber-sieht-bindung-und-abdeckung` (in `open/`)
  trägt den Sensor der Klasse, Zielort `AGENTS.md` §3.6.
- **Beobachtungs-Register (`../observations/`):** ein weiteres Auftreten —
  Beleg `evidence/slice-mutations-vorlauf-split-v1.md` unter
  `BEO-ALL/neuer-waechter-ohne-mutations-fall` (Zählerstand am Datei-Zug:
  `ls docs/plan/planning/observations/BEO-ALL/neuer-waechter-ohne-mutations-fall/evidence/*.md | wc -l` → 21); eine
  Erst-Anlage — `BEO-ALL/konsum-skizze-traegt-adresse-ohne-slice-datei`,
  beleglos benannt (der Vorgang der Anlage trifft die Klasse nicht); sonst
  keine Beobachtung der Sub-Area angefallen.
- **Folge-Slices:** die Konsum-Eröffnung der Wächter-Fälle (b-1)/(b-2) samt
  README-Zelle je
  [ADR-0120](../../adr/0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md)
  Festlegung 5 (Kennung `slice-mutate-vorlauf-je-driftfaecher-v1`) ist nicht
  eröffnet — die Adresse liegt benannt im Register, die Eröffnung ist
  Folgepflicht des Konsum-Zugs. Für den `set -m`-Wächter trägt der
  bestehende
  Folge-Slice
  `slice-der-mutations-treiber-sieht-bindung-und-abdeckung` den Sensor.
- **Risiken aus §6:** jedes mit einem Ausgang — entfallen (je-Fall-Suite,
  mit Beleg), entfallen (Auswahl-Divergenz, mit Beleg), weiter offen
  (Konsum-Adresse → Register), entfallen (Nachzugs-Push, mit Beleg).
- **Drei Paarungen:** geprüft von der nächsten Welle-Closure — Anker: keine
  Regel trägt einen `seit slice-mutations-vorlauf-split-v1`-Anker; 
  Folge-Slice: die zwei Kennungen oben; Register: die zwei Einträge oben.

## 8. Sub-Area-Prüfungen und Modus-Begründung

**Vorgelagert — Sub-Area-Wahl prüfen:** eine berührte Sub-Area — *Mutations-
Treiber und Fall-Anlagen* (`harness/tools/mutate.sh`, `harness/tools/
mutate-auswahl.sh`, `test/mutations/`, deren Wachen). Drei Achsen, Schwelle 3
von 3 erfüllt: eigene Datei-Menge mit eigenem Urteilstyp (Treiber-Formen,
Case-Anlagen), eigene Konventionen-Menge
([`MR-071`](../../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand),
[`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit),
[`MR-017`](../../../../harness/conventions.md#mr-017--default-regel-für-emittierte-prüfbereiche-fail-closed),
[`MR-059`](../../../../harness/conventions.md#mr-059--jede-kennungs-erkennung-trägt-die-zugelassenen-formen-die-fundliste-steht-im-vorgang)),
eigener Sensor (`make mutate`, kein Gate). Keine zu grobe Fassung — der
Konsum-Zug (CI-Workflow) ist ausdifferenziert ausgeschlossen (§1).

**Vorgelagert — offene Beobachtungen sichten:** Register durchgegangen.
Treffer dieser Sub-Area: `BEO-ALL/mutate-cases-leakt-in-den-bats-gruen-vorlauf`
— **verkörpert** (Herkunfts-Anker `· seit
slice-mutate-cases-leakt-nicht-am-teillauf`, Zähler 4, kein offener Fall);
dieser Slice ist dessen Nachbarschaft, aber kein Auftreten derselben
Beobachtung (der env-Auszug bleibt je Zug bestehen). Keine weiteren Treffer
der Sub-Area im Register.

### Sub-Area: Mutations-Treiber und Fall-Anlagen

- **Modus:** BF — bestehende, betriebene Sub-Area; Code führt, die
  Sensor-Doku folgt je Zug.
- **Konventionen-Dichte:** hoch —
  [`MR-071`](../../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand)
  (sed-Muster gegen den Quell-Bestand),
  [`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit)
  (Fall-Anker je Commit),
  [`MR-017`](../../../../harness/conventions.md#mr-017--default-regel-für-emittierte-prüfbereiche-fail-closed)
  (fail-closed-Richtung),
  [`MR-059`](../../../../harness/conventions.md#mr-059--jede-kennungs-erkennung-trägt-die-zugelassenen-formen-die-fundliste-steht-im-vorgang)
  (Kennungs-Formen je Fall und Push-Ref); Treiber-Vertrag in
  [`harness/sensors/mutate.md`](../../../../harness/sensors/mutate.md).
- **Phase-Reife:** Phase 4 — der Treiber ist betrieben (Nacht-Vollsweep im
  CI, gemessen 49m54s), seine Regeln sind verkörpert
  (Anker `· seit slice-mutate-cases-leakt-nicht-am-teillauf`); Wahlen der
  Form stehen in
  [ADR-0114](../../adr/0114-mutations-gruen-vorlauf-je-driftfaecher.md),
  [ADR-0116](../../adr/0116-mutations-rot-stempel-je-fall.md),
  [ADR-0119](../../adr/0119-der-gruen-vorlauf-leack-slice-ist-geliefert-nicht-gegenstandslos.md),
  [ADR-0120](../../adr/0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md).
- **Evidenz-/Diskrepanz-Risiko:** moderate — der verkörperte Zähler der
  Sub-Area steht bei 4 und ist geschlossen; neu anfallen kann die
  diff-geleitete Auswahl als zweite Quelle derselben Fallmenge-Zusage —
  deshalb trägt LP2 die Ausgabe-Gleich-Wache über beide Züge, statt ein
  stilles Neben-Gerüst zuzulassen.
- **Reconciliation-Aufwand:** gering — Zelle je Zug in
  [`harness/sensors/mutate.md`](../../../../harness/sensors/mutate.md);
  Folge-Slice ist die Konsum-Eröffnung der Wächter-Fälle (b-1)/(b-2) samt
  README-Zelle ([ADR-0120](../../adr/0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md)
  Festlegung 5); kein Graduation-Trigger.
