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

- [ ] **LP1 (Treiber):** der Basis-Zug fährt einmal je Vollauf/Teillauf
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
- [ ] **LP2 (Auswahl):** `make mutate-auswahl` urteilt in diff-geleiteter
      Form mit unveränderter Ausgabe — Fallmenge, CI-Branch-Urteil
      (Exit 0 lokal / Push `mutate/<kennung>-<sha8>`, über `make` Exit 2),
      lokale Fall-Zeile; die Bestands-Anlagen-Form der `# files:`-Muster bleibt
      am Urteil (muster_zu_regex, `*` über `/` hinweg). Nachweis über
      `test/mutate-auswahl.bats`; Wache: dieselbe Fallmenge wie die
      Einlese-Form an einem Pfad-Satz der Größe des Vorgang-Bestands
      (99 geänderte Pfade) — rote Probe je §3.6 an der Auswahl selbst.
- [ ] **LP3 (Nachzug):** der Push je geändertem Fall-Satz nutzt je neuem
      Ref-Namen mit erhaltenen fail-closed Form-Namen-Kontrolle, und der
      CI-Konsum liest `mutate-ergebnis.txt` statt einer Abfrage-Schleife.
      Nachweis über `test/mutate-keys.bats` /
      `test/mutate-auswahl.bats`; je geändertem Fall trägt
      [`MR-071`](../../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand)/[`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit).
- [ ] `make gates` grün.
- [ ] Review durchgeführt, Report unter `docs/reviews/` liegt vor
      (volle Slice-Kennung im Dateinamen) — Rollenwechsel nach Schritt 8
      des Minimal Agent Workflow (`AGENTS.md` §6), kein Self-Review.
- [ ] Doku-Update: [`harness/sensors/mutate.md`](../../../../harness/sensors/mutate.md)
      — die zwei Vorlauf-Züge (Zug 1), die diff-geleitete Auswahl-Form (Zug 2)
      und der Nachzugs-Zug ohne Warteschleife (Zug 3) in der §CI-Branch- und
      Treiber-Prosa; `make docs-check-host` grün.
- [ ] Closure-Notiz mit Steering-Loop-Lerneintrag.
- [ ] Beobachtungs-Register (`../observations/`) fortgeschrieben —
      neues Verzeichnis oder weitere Evidence-Datei; keine Beobachtung
      angefallen ist ebenfalls eine Antwort und wird in §7 notiert.
- [ ] Jedes Risiko aus §6 trägt einen Ausgang
      (eingetreten / entfallen / weiter offen).
- [ ] Die drei Paarungen (Anker · Folge-Slice · Register) — geprüft von der
      nächsten Welle-Closure (Repo mit Wellen; dieser Slice wellenlos).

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
  Festlegung 3, akzeptiertes Negativ) — **Ausgang:** (geplant) entfallen —
  die Grenze trägt Festlegung 3 als benanntes Negativ; auf einen Wächter für
  die je-Fall-Suite wird nicht beharrt. *(Ausgang wird bei der Closure
  gezogen.)*
- Die diff-geleitete Auswahl divergiert von der Einlese-Form (zu breit oder
  zu eng gelesen) — **Ausgang:** (geplant) eingetreten → Folge-Slice
  (Anlagen-Form-Namen je [`MR-071`](../../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand)/[`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit)
  auf die diff-geleitete Menge); entfallen bei tragender Ausgabe-Gleich-Wache
  über beide Züge. *(Ausgang wird bei der Closure gezogen.)*
- Der Konsum-Kennung `slice-mutate-vorlauf-je-driftfaecher-v1` von
  [ADR-0120](../../adr/0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md)
  Festlegung 5 fehlt die Slice-Datei — der Wächter-Fälle-Nehmer ist noch keine
  Adresse im Planning-Baum — **Ausgang:** (geplant) weiter offen →
  `BEO-ALL/konsum-skizze-traegt-adresse-ohne-slice-datei` im Register, sofern
  bei der Closure keine Eröffnung vorliegt. *(Ausgang wird bei der Closure
  gezogen.)*
- Der Nachzugs-Push liest der Konsum, bevor der Push liegt, oder ein Ref-Name
  kollidiert — **Ausgang:** (geplant) entfallen — die fail-closed
  Form-Namen-Kontrolle bleibt, und der Konsum liest die Datei erst nach dem
  Push-Zug. *(Ausgang wird bei der Closure gezogen.)*

## 7. Closure-Notiz

*(Reihenfolge: vor dem `git mv` nach `done/` füllen; die letzte DoD-Zeile —
die drei Paarungen — prüft die nächste Welle-Closure.)*

- **Was hat funktioniert:** <…>
- **Was ging anders als geplant:** <…>
- **Steering-Loop-Eintrag:** <Guide oder Sensor geschärft/ergänzt: was —
  oder gezählt, nicht verkörpert, wenn nichts verkörpert wurde>
- **Beobachtungs-Register (`../observations/`):** <Beleg / keine Beobachtung
  angefallen>
- **Folge-Slices:** <Konsum-Eröffnung der Wächter-Fälle (b-1)/(b-2) samt
  README-Zelle je
  [ADR-0120](../../adr/0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md)
  Festlegung 5, falls offen>
- **Risiken aus §6:** <jedes mit genau einem Ausgang>
- **Drei Paarungen:** <geprüft von der nächsten Welle-Closure>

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
