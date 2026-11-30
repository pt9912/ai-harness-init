# Slice mutate-rot-stempel-v1: Die Mutations-Rot-Stempel je Fall — Satzerzeuger, Schreiber-Zug, Nacht-Konsum

**Lifecycle:** Der Zustand dieses Slice ist das Verzeichnis, in dem diese
Datei liegt — eines von `open/`, `next/`, `in-progress/`, `done/`. Er
wechselt nur durch `git mv`, siehe
Baseline-Regelwerk `modul-05-planning-harness.md` §Lifecycle als State Machine.
Übernimmt ein anderer Slice den Gegenstand oder entfällt er, geht diese Datei
aus `open/` oder `next/` nach `done/` — §7 nennt in der Zeile `Gegenstand:`
Kennung oder Grund, die Liefer-Punkte der DoD bleiben leer
(§Ein Slice, dessen Gegenstand ein anderer übernimmt).

**Welle:** ohne Welle — keine Closure-Bedingung, die von der DoD dieses
Slice verschieden ist.

**Bezug:** [`LH-QA-01`](../../../../spec/lastenheft.md#lh-qa-01--keine-halluzinierten-gates-f4-f5-f6),
[`LH-QA-02`](../../../../spec/lastenheft.md#lh-qa-02--reproduzierbarkeit) (Scope),
[ADR-0116](../../adr/0116-mutations-rot-stempel-je-fall.md) Festlegungen 1–5 (die
Schreiber-Verkabelung, Supersedes-Naht: [ADR-0116](../../adr/0116-mutations-rot-stempel-je-fall.md) revidiert in zwei Sätzen die
Festlegung 4 von
[ADR-0114](../../adr/0114-mutations-gruen-vorlauf-je-driftfaecher.md) — davon
hängen der Schreiber-Zug und der Konsum-Satz dieses Slices ab), Festlegung 6
(implementierter Gegenstand), [ADR-0111](../../adr/0111-ci-stempel-eingecheckt-committed-je-check-keys.md),
[ADR-0113](../../adr/0113-der-e2e-stempel-wird-je-variante-gestempelt.md),
[ADR-0107](../../adr/0107-die-mutations-record-granularitaet-ist-je-fall.md),
[ADR-0103](../../adr/0103-mutations-records-nach-harness-stamp-mutate-und-die-hash-ausnahme.md),
[ADR-0108](../../adr/0108-stempel-synthese-je-check-pruefgegenstand.md),
[ADR-0035](../../adr/0035-beleg-statt-lauf-und-die-bezugsmenge-des-schluessels.md),
[ADR-0083](../../adr/0083-handoff-gate-bindet-an-den-commit-nicht-an-jedes-turn-ende.md) (Abgrenzung der Key-Klasse),
[`MR-017`](../../../../harness/conventions.md#mr-017--default-regel-für-emittierte-prüfbereiche-fail-closed),
[`MR-059`](../../../../harness/conventions.md#mr-059--jede-kennungs-erkennung-trägt-die-zugelassenen-formen-die-fundliste-steht-im-vorgang),
[`MR-071`](../../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand),
[`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit).

**Berührte Spec-Stellen:** `—` — die Stempel-Klasse ist Prozess-Form ohne
Spec-Stratum; [ADR-0116](../../adr/0116-mutations-rot-stempel-je-fall.md)
schärft keine Spec-Stelle (*„Schärft: —"*), und
[`spec/spezifikation.md`](../../../../spec/spezifikation.md) nennt den
Mutations-Treiber nur in der Codepath-Tafel des Doc-Gates — dort steht kein
Stempel-Vertrag. Dieselbe Lesart wie
[ADR-0114](../../adr/0114-mutations-gruen-vorlauf-je-driftfaecher.md).

**Verantwortlich:** pt9912 (Zweig slice-mutate-rot-stempel-v1)

**Autor:** pt9912 (Rolle Planner). **Datum:** 2026-11-29.

---

## 1. Ziel und Abgrenzung

**Ziel:** Die Mutations-Fälle bekommen eine committete Rot-Stempel-Klasse je
Fall (`.harness/state/mutate-rot-<fall>.key`, drei Zeilen, gebunden an einen
Prüfgegenstand-Hash aus der Fall-Anlage selbst) samt Satzerzeuger,
Schreiber-Zug am Treiber und konsultierender Fall-Selektion des
Nacht-Vollsweeps — die drei Liefer-Punkte der Festlegung 6 von
[ADR-0116](../../adr/0116-mutations-rot-stempel-je-fall.md), deren Bindungen in
den Festlegungen 1–5 desselben ADR liegen.

**Ausdrücklich NICHT in diesem Slice** — je Punkt mit Begründung:

- Der **Leakt-Zug** — übernommen von
  [`slice-mutate-cases-leakt-nicht-am-teillauf`](slice-mutate-cases-leakt-nicht-am-teillauf.md)
  (liegt in `done/`): Er fährt in seinem eigenen Arbeitsbaum
  `../ai-harness-init-leakt` <!-- d-check:ignore (Pfad außerhalb dieses Baums: Arbeitsbaum-Nachbar des Leakt-Zugs, entsteht bei dessen Start) --> und berührt allein die env-Zug-Zeilen des
  Treibers; hier gelesen als Grenze, damit zwei Läufe nicht auf dieselben
  Zeilen legen — sein Fall-Grund (der `MUTATE_CASES`-Leak in den
  bats-Grün-Vorlauf) gehört seiner DoD, nicht dieser Stempel-Form.
- Der **[ADR-0117](../../adr/0117-die-wellen-kennungs-fassung-kehrt-zur-baseline-fassung-wave-zurueck.md)-Impl-Zug** — es wäre ein anderer Vorgang: Die Glob-Zeilen je
  Fassungs-Klasse (`.d-check.yml` je Fassung) hängen am Umbenennungs-Auftrag
  von [ADR-0117](../../adr/0117-die-wellen-kennungs-fassung-kehrt-zur-baseline-fassung-wave-zurueck.md)
  (Festlegungen 2, 3 und 6) und bekommen dort ihren eigenen Schnitt; das hier
  neue Stempel-Glob `!.harness/state/mutate-rot-*.key` entsteht in der
  committeten (slice-)Fassung, die [ADR-0117](../../adr/0117-die-wellen-kennungs-fassung-kehrt-zur-baseline-fassung-wave-zurueck.md) nicht berührt.
- **Kein Retro-Stempel des Bestands** — Bestand bleibt bewusst leer
  ([ADR-0116](../../adr/0116-mutations-rot-stempel-je-fall.md) Festlegung 5,
  „Erstbestand: leer"): Eine Key-Datei ohne gelaufene Rot-Fahrt wäre eine
  gefälschte Rot-Aussage (`AGENTS.md` §3.6-Form); der Schreiber der
  Festlegung 3 ist der einzige Zugang.
- **Kein Rück-Stempel aus der CI** — [ADR-0116](../../adr/0116-mutations-rot-stempel-je-fall.md)
  Festlegung 3: kein `make`-Target committiert, der Nacht-Workflow hat keinen
  Commit-Kontext; der Commit gehört dem aufrufenden Host-Zug, und der Konsum
  trägt die fail-closed-Richtung (veralteter Satz → die Nacht fährt
  die gedrifteten Fälle, kein Befund wird geschluckt).

## 2. Definition of Done

Regeln dieser Sektion: Baseline-Regelwerk `modul-05-planning-harness.md`
§Ziel-Form: Slice — **≤ 3 Liefer-Punkte** ([ADR-0116](../../adr/0116-mutations-rot-stempel-je-fall.md)
Festlegung 6 nennt genau drei).

- [x] **(a) Satzerzeuger + Ausnahmen-Nachzug erfüllt:** `harness/tools/mutate-keys.sh` <!-- d-check:ignore (geplante Datei: entsteht im Implementer-Zug) -->
      steht in der Festlegung-2-Form (`menge <fall>` samt der Fall-Datei selbst,
      `hash <fall>` 64 hex, `alle`, Hermetik `--wurzel`; fail-closed je Fall-Anlage
      ohne lesbares `# files:`/`# verify:`-Paar — Lesart: eine fehlende, mehrfache
      oder unaufloesbare `# files:`-Angabe **und** eine zweite `# verify:`-Zeile
      brechen laut (`frage_lesen`); eine fehlende `# verify:`-Zeile liest als
      `narrow_sensor` ([ADR-0116](../../adr/0116-mutations-rot-stempel-je-fall.md)
      Festlegung 1) und bricht nicht, oder bräche jeder `narrow_sensor`-Fall des
      Bestands; `MENGE_AUSSCHLUESS`), der
      gitignore-/Hash-Nachzug liegt am selben Glob
      (`!.harness/state/mutate-rot-*.key`, `HASH_AUSNAHMEN`-Eintrag, Festlegung 5) —
      Wächter `test/mutate-keys.bats` hermetisch am Host (Happy: deterministischer
      Hash, Inhalt-Edit innerhalb/außerhalb der Menge, Fall-Edit dreht den eigenen
      Hash; Negative: Anlage ohne Paar, unbekannte/mehrdeutige Fall-Kennung;
      Boundary: Key-Klasse nie in einer eigenen Menge), Fall-Anlage-Form je
      [`MR-071`](../../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand)
      / [`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit).
- [x] **(b) Schreiber-Zug erfüllt:** `mutate.sh --stamp-keys <result-file>` schreibt
      aus `ok` und entzieht aus `BEFUND` (Datei löschen), nur der Vollauf
      (`MUTATE_FORCE=1`) schreibt und entzieht, der Teillauf (`MUTATE_CASES`) nie
      (Festlegung 3; Beleg-Slot-Form je [ADR-0035](../../adr/0035-beleg-statt-lauf-und-die-bezugsmenge-des-schluessels.md)
      Festlegung 5); das `waechter`-Feld des Stempels trägt den `# verify:`-Wert
      der Anlage, sonst das Literal `narrow_sensor` (Festlegung 1 — dieselbe
      Lesung wie der Konsum `menge_fall`, nicht die `# expect:`-Derivation des
      Laufs); jede Grenze bricht mit Meldung ohne den Bestand anzutasten.
      Die fünf Rot-Belege stehen: (a-1) Key-Klasse in eigener Menge, (b-1)
      `BEFUND` schreibt statt entzieht bzw. entzieht nicht, (c-1) fremdes Feld/
      falsche `fall`-Zeile, (c-2) `narrow_sensor` geskippt, (c-3) Ausnahme still
      weg — jeder greift über `make mutate MUTATE_CASES=…`; Messung dokumentiert.
- [x] **(c) Nacht-Konsum erfüllt:** die Fall-Selektion des Nacht-Workflows
      (`.github/workflows/mutate.yml`) konsultiert je Fall — ein Skip braucht die
      Stempel-Form **und** die Prüf-Klasse-Bindung je je-Check-Key des
      `waechter`-Modus (Festlegung 4); `narrow_sensor` fährt immer, fehlend/
      unformal/fremd/bricht der Satzerzeuger → fahren (fail-closed) — samt
      hermetischem Wächter über der Selektions-Eingabe; die Konsum-Ausgabe ist
      mehrzeilig und der Konsum-Schritt übergibt sie über die begrenzte
      `GITHUB_OUTPUT`-Form (`cases<<…`), nie über die einzeilige `echo`-Form
      (die registriert nur die erste Fahrenden-Zeile — der Shard liefe still über
      einem Ausschnitt); die README-Zelle
      [`harness/sensors/mutate.md`](../../../../harness/sensors/mutate.md) §CI-Branch
      nennt Stempel-Klasse, Unterkommando und Konsum ([ADR-0116](../../adr/0116-mutations-rot-stempel-je-fall.md) Folgepflicht).
- [x] `make gates` grün — Verifier: Gesamtverdikt je LP a/b/c, Gates-Exit 0 am
      Merge 8b9d147b je je-Check-Keys 0edebfc8; Nachlauf `make record-gates` je Closure.
- [x] Review durchgeführt, Report unter `docs/reviews/` liegt vor
      (`.harness/skills/reviewer.md`) — Rollenwechsel nach Schritt 8 des
      Minimal Agent Workflow (`AGENTS.md` §6), kein Self-Review (Modul 8).
- [x] Closure-Notiz mit Steering-Loop-Lerneintrag.
- [x] Beobachtungs-Register (`../observations/`) fortgeschrieben — neues
      Verzeichnis `BEO-<KUERZEL>/<slug>/` oder eine weitere Datei in dessen
      `evidence/`; **kein Zähler wird gesetzt**, er folgt aus den Dateien. Keine
      Beobachtung angefallen ist ebenfalls eine Antwort und wird in §7 notiert.
- [x] Jedes Risiko aus §6 trägt einen Ausgang (eingetreten / entfallen /
      weiter offen).
- [x] Die drei Paarungen (Anker · Folge-Slice · Register) sind getragen — im
      Repo **ohne** Wellen-Betrieb hier geprüft, im Repo **mit** Wellen von der
      nächsten Welle-Closure (auch für Slices ohne Wellen-Zugehörigkeit).

## 3. Plan (vor Code)

| Datei / Komponente | Änderungs-Art | Begründung |
|---|---|---|
| `harness/tools/mutate-keys.sh` <!-- d-check:ignore (geplante Datei: entsteht im Implementer-Zug) --> | neu | Satzerzeuger der Festlegung 2: `menge <fall>` aus der `# files:`-Anlage samt Fall-Datei, `hash <fall>`, `alle`, `--wurzel`; fail-closed ([`MR-017`](../../../../harness/conventions.md#mr-017--default-regel-für-emittierte-prüfbereiche-fail-closed)-Form) je Anlage ohne Paar; `MENGE_AUSSCHLUESS` nach [ADR-0111](../../adr/0111-ci-stempel-eingecheckt-committed-je-check-keys.md) Festlegung 1 |
| `.gitignore` | update | Ausnahme-Zeile `!.harness/state/mutate-rot-*.key` am state-Block — Festlegung 5 |
| `harness/tools/working-tree-hash.sh` | update | `HASH_AUSNAHMEN`-Eintrag am selben Glob samt Kopf-Kommentar ([ADR-0103](../../adr/0103-mutations-records-nach-harness-stamp-mutate-und-die-hash-ausnahme.md)-Festlegung-2-Fassung, fail-closed-Klausel unberührt) — Festlegung 5 |
| `harness/tools/mutate.sh` | update | Unterkommando `--stamp-keys <result-file>` als verb-Schalter vor `main` (Form je [ADR-0107](../../adr/0107-die-mutations-record-granularitaet-ist-je-fall.md) Festlegung 3: schreiben aus `ok`, entziehen aus `BEFUND`, nur Vollauf, Grenzen brechen ohne den Bestand anzutasten) — Festlegung 3 |
| `.github/workflows/mutate.yml` | update | die Shard-Selektion konsultiert je Fall Stempel-Form + Prüf-Klasse-Bindung (Festlegung 4) — [`MR-014`](../../../../harness/conventions.md#mr-014--ci-auf-frischem-klon-github-actions)-Form: die CI ruft nur make-Targets, die Selektion liegt im Nacht-Workflow |
| `harness/sensors/mutate.md` | update | README-Zelle §CI-Branch nennt Klasse, Unterkommando, Konsum — Form der Folgepflicht je [ADR-0107](../../adr/0107-die-mutations-record-granularitaet-ist-je-fall.md); Grenze: kein Wächter hält die Form-Zeile |
| `test/mutate-keys.bats` | neu | Wächter des Satzerzeugers und der Selektions-Eingabe — hermetisch über `--wurzel`-Fixtures und Fall-Anlagen; Happy/Negative/Boundary nach [ADR-0116](../../adr/0116-mutations-rot-stempel-je-fall.md) §Fitness Function ([`LH-QA-01`](../../../../spec/lastenheft.md#lh-qa-01--keine-halluzinierten-gates-f4-f5-f6)) |
| `test/mutations/…` (fünf neue Fälle) | neu | Rot-Belege (a-1, b-1, c-1, c-2, c-3) — Fall-Anlage je [`MR-071`](../../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand)/[`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit), je Fall `# files:`/`# verify:` samt Fall-Datei in der Menge; greifen über `make mutate MUTATE_CASES` (`AGENTS.md` §3.6). Review-Nachzug (F-2/F-3/F-4) erweitert um fünf weitere Fälle 858–862: das narrow_sensor-Feld des Schreibers, die `ci-lint`/`shell-lint`-Key-Bindung, die Skip-Richtung des full-smoke-Griffs, die fail-closed-Kante der zwei Klassen-Skripte und der Paar-Bruch an der `# verify:`-Hälfte |

**Ansatz als Liste, weil der Konsum-Satz über mehrere Dateien liegt:**

- Die Selektion des Nacht-Vollsweep-Schritts liest je `mengen-hash`-Vergleich
  (Satzerzeuger gegen Stempel) plus je-Check-Key des `waechter`-Modus
  (`test`-Key für die `test`-Nähe, `ci-lint`/`shell-lint` ihr Key,
  `full-smoke` der je-Variante-Satz) und räumt die fahrenden Fälle in
  `MUTATE_CASES` — überfahrende Richtung: ein Drift fährt mehr, nie weniger
  (Festlegung 4, fail-closed).
- Die Case-Verteilung des Nacht-Workflows (`steps.shard` → `MUTATE_CASES`)
  bleibt die Zuteilungs-Stelle; die Konsultation sitzt **vor** ihr, nicht im
  Shard-Job danach.

## 4. Trigger

**Start** (`next` → `in-progress`): [ADR-0116](../../adr/0116-mutations-rot-stempel-je-fall.md)
ist Accepted (getan am 2026-11-28) und der Implementer-Lauf übernimmt mit
Claim und eigenem Arbeitsbaum; Abhängigkeiten (Festlegungen 1–5) trägt der
ADR, nichts blockiert.

**Rückführungen — vorab benennen, nicht erst im Nachhinein begründen:**

- `in-progress` → `next` (zu groß, zurück zur Zerlegung): Der Konsum-Zug
  verlangt eine zweite Tafel neben der Fall-Anlage (etwa einen Index über
  Stellvertreter-Hashes) oder ein zweites Unterkommen des Satzerzeugers —
  die Fall-Anlage als einzige Tafel ist der Kern der Festlegung 2; wächst
  sie hinaus, ist der LP gespalten und der Slice zerlegt.
- `in-progress` → `open` (blockiert — Carveout?): Der Einweihungs-Vollauf
  (`MUTATE_FORCE=1`) ist auf dem Host nicht fahrbar, oder der Fall-Sensor
  bleibt über der Selektions-Eingabe rot mit Grund außerhalb der fünf
  Fall-Klassen — dann fehlt die Rot-Fahrt der Festlegung 3 und der
  Erstbestand darf nicht entstehen (Abgrenzung „Kein Retro-Stempel").

## 5. Closure-Trigger

DoD vollständig (§2) und Review-Schluss, **und**: die zehn Mutations-Fälle
(850–854, 858–862) greifen am realen Treiber und Satzerzeuger (§3.6-Einweihung; die
Nacht-Verdrahtung belegt der reale Nacht-Lauf, kein lokaler Wächter —
[ADR-0116](../../adr/0116-mutations-rot-stempel-je-fall.md) §Fitness Function
„Was hier nicht behauptet wird") — **und** ein Lerneintrag, der den
Schreiber-Rest (Festlegung 3) im Steering Loop benannt hält; ohne den ist
der Slice nur abgelegt. Die drei Paarungen laufen nach dem `git mv` (Repo
ohne Wellen-Betrieb).

## 6. Risiken und offene Punkte

- **Schreiber-Rest der Festlegung 3** — ein Host-Vollauf, der ohne den
  `--stamp-keys`-Zug fährt, lässt einen veralteten Satz stehen; ein `BEFUND`,
  dessen Entzug vergessen wird, hält kein Wächter — **Ausgang:** weiter
  offen → `BEO-ALL/rot-stempel-zug-haelt-keinen-eigenen-waechter`
  im Register (Erst-Anlage, 1×, unter der Schwelle); der Ziel-Eintrag der
  Planung (`mutate-beleg-verfaellt-mit-jedem-commit-und-jedem-nachsehen-lauf`)
  trägt `Stand: gestrichen` (Grund: der Beleg-Slot von `make mutate`), die
  Klasse zieht auf die neue Anlage
- **Einweihung ohne gelaufene Rot-Fahrt** — der Erstbestand entsteht nur aus
  dem echten Vollauf; gerät die Fahrt aus dem Slice (Rückführung oben), liegt
  kein echter Stempel vor — **Ausgang:** eingetreten → geplanter Nachzug: der
  erste Konsum-Lauf über dem Bestand (auftraggeberseitig, 2026-11-30) stempelt
  den Erstbestand aus echten Rot-Fahrten; bis dahin bleibt der Stempel-Baum
  leer, nichts wird nachgestempelt (Festlegung 5)
- **Ein falsches Namensmuster unter `.harness/state/`** — deckt der neue Glob
  mehr als die Stempel-Klasse, rutscht ein fremder Key durch die
  Baum-Hash-Ausnahme — **Ausgang:** entfallen: Grund — die Fail-closed-Klausel
  im Kopf von `working-tree-hash.sh` hält den Bestand außerhalb der
  deklarierten Klassen, und der Boundary-Fall von `test/mutate-keys.bats`
  hält den Glob gegen die Key-Klasse (Festlegung 5)

## 7. Closure-Notiz

- **Was hat funktioniert:** die drei Liefer-Punkte von
  [ADR-0116](../../adr/0116-mutations-rot-stempel-je-fall.md) Festlegung 6 je eigenem Zug —
  Satzerzeuger `harness/tools/mutate-keys.sh` samt Ausnahmen-Nachzug am selben
  Glob (LP a), Schreiber-Zug `mutate.sh --stamp-keys` samt den fünf
  Rot-Belegen (LP b), Nacht-Konsum in `.github/workflows/mutate.yml` samt
  mehrzeiliger `GITHUB_OUTPUT`-Form (LP c) — gemerged als 8b9d147b,
  je-Check-Keys je 0edebfc8. Die vier merge-blockierenden Review-Findings
  sind je Beleg aufgelöst (F-1 Verdrahtungs-Zug, F-2/F-3 Lesart je Wächter,
  F-4 Fächer-Fälle 858–862); der Review-Nachzug dd8095b8 zieht den Leack-Form-Zug
  nach. Der Stempel-Bestand bleibt bewusst leer (Festlegung 5, kein
  Retro-Stempel) — der Schreiber ist der einzige Zugang.
- **Was ging anders als geplant:** (a) die F-3-Lesart — eine fehlende
  `# verify:`-Zeile liest als `narrow_sensor` statt zu brechen, dokumentiert
  je Plan DoD (a) (sonst bräche jeder `narrow_sensor`-Fall des Bestands, der
  Schreiber-Derivation des `waechter`-Feldes zum Trotz); die Lesart liegt an
  der wörtlichen Festlegung-1/-2-Fassung von
  [ADR-0116](../../adr/0116-mutations-rot-stempel-je-fall.md) vorbei — sie ist im
  Wächter (`test/mutate-keys.bats`) gezeigt, und der Re-Evaluierungs-Trigger 2
  desselben ADR trägt die Pflicht, die Träger-Tafel **vor dem ersten
  gestempelten Bestand** zu zeigen — der erste Konsum-Lauf
  (2026-11-30, auftraggeberseitig) erfüllt ihn. (b) Der Verifier-Bericht vom
  2026-11-30 liegt in keinem Arbeitsbaum als Datei (geprüft über alle vier
  Bäume nach `2026-11-3*`, 0 Treffer) — seine Verdikte reisen in der
  Übergabe, der Lauf-Beleg übersteht ohne Artefakt unter `docs/reviews/`.
  (c) Der Leakt-Pointer in §1 nannte `next/`, der Slice liegt in `done/` —
  Zeiger je Nachzug gezogen. (d) Die Fall-Nummern-Fläche an die
  Merge-Kette: dieser Baum trägt 858–862 (Stempel-Zug) neben 863
  (Digest-Zug), der sprach-gates-Arbeitsbaum 875/876 — je Merge die
  Zuteilung sauber gegen den Bestand ziehen.
- **Steering-Loop-Eintrag** — gezählt, nicht verkörpert: keine geschärfte
  Regel, kein neuer Sensor, keine Spec-Lücke; die Lerneintrag-Form benennt
  die Grenze: Kein Wächter hält, dass ein Host-Vollauf den
  `--stamp-keys`-Zug fährt bzw. dass ein verpasster Entzug aus dem Bestand
  verschwinde — die Aktualität des Stempels trägt allein der Schreiber-Zug,
  fail-closed die Konsum-Lesung (veralteter Satz → die Nacht fährt die
  gedrifteten Fälle, kein Befund wird geschluckt, Festlegung 3).
- **Beobachtungs-Register (`../observations/`):** Erst-Anlage
  `BEO-ALL/rot-stempel-zug-haelt-keinen-eigenen-waechter` (Beleg
  `evidence/slice-mutate-rot-stempel-v1.md`, 1×); Beleg-Ergänzung
  `evidence/slice-mutate-rot-stempel-v1.md` unter
  `BEO-ALL/baum-hash-deckt-nicht-jeden-pruefgegenstand` (5×, Stand-Zeile
  nachgezogen); der Plan §6 nannte als Register-Ziel
  `BEO-ALL/mutate-beleg-verfaellt-mit-jedem-commit-und-jedem-nachsehen-lauf`
  — der Eintrag trägt `Stand: gestrichen` (Grund: der Beleg-Slot von
  `make mutate`), die Klasse zieht auf die Erst-Anlage. Keine weitere
  Beobachtung angefallen — `stamp-abbruch-hinterlaesst-teilbestand` (1×)
  bekam keinen Beleg, die Antizipation des Plans §8 traf nicht ein.
- **Folge-Slices:** keine — die zwei Zukunftsläufe tragen sich je Ausgang
  aus §6: der erste Konsum-Lauf über dem Bestand (Erstbestand je
  Festlegung 5) und der erste `MUTATE_FORCE=1`-Vollauf mit `--stamp-keys`,
  beide dem auftraggeberseitigen Konsum-Zug zugeordnet; die
  Fall-Nummern-Fläche der Merge-Kette steht oben.
- **Risiken aus §6:** weiter offen → Register (Schreiber-Rest, Erst-Anlage
  oben); eingetreten → geplanter Nachzug (erster Konsum-Lauf oben); entfallen
  — die Fail-closed-Klausel im Kopf von `working-tree-hash.sh` hält den
  Bestand außerhalb der deklarierten Klassen, und der Boundary-Fall von
  `test/mutate-keys.bats` hält den Glob gegen die Key-Klasse (Festlegung 5).
- **Drei Paarungen:** Anker — entfällt, keine Regel trägt einen
  `seit slice-mutate-rot-stempel-v1`-Anker (gezählt, nicht verkörpert);
  Folge-Slice — entfällt, keine Datei in `open/` oder `next/` nennt diesen
  Slice als Nehmer; Register — die zwei Einträge oberhalb, Zählerstand je
  `ls docs/plan/planning/observations/<Eintrag>/evidence/*.md`.

## 8. Sub-Area-Prüfungen und Modus-Begründung

**Vorgelagert — Sub-Area-Wahl prüfen:** drei berührte Sub-Areas, je zwei von
drei Achsen: (1) **Mutations-Treiber + Satzerzeuger** (`harness/tools/mutate.sh`,
`harness/tools/mutate-keys.sh` <!-- d-check:ignore (geplante Datei: entsteht im Implementer-Zug) -->, `test/mutate-keys.bats`, `test/mutations/`) —
Inhalt und Wandel tragen [ADR-0103](../../adr/0103-mutations-records-nach-harness-stamp-mutate-und-die-hash-ausnahme.md)/0107/0111/0113/0116 und
[`MR-071`](../../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand)
/ [`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit);
(2) **Stempel-Bestand-Verkabelung** (`.gitignore`, `working-tree-hash.sh`) —
die zwei Nachbar-Klassen der Festlegung 5 sind dieselbe Form am selben Block
([ADR-0111](../../adr/0111-ci-stempel-eingecheckt-committed-je-check-keys.md) Festlegung 1, [ADR-0113](../../adr/0113-der-e2e-stempel-wird-je-variante-gestempelt.md) Festlegung 5); (3) **CI-Nacht-Konsum**
(`.github/workflows/mutate.yml`) — die Shard-Selektion ist bestehende
Mechanik, der Konsum-Satz fügt eine Vorstufe hinzu (Festlegung 4,
[`MR-014`](../../../../harness/conventions.md#mr-014--ci-auf-frischem-klon-github-actions)-Form).
Keine der drei ist zu grob (*„Backend"-Form); der Treiber und der CI-Zug
sind getrennt, weil ihre Zähler-Klassen verschieden sind.

**Vorgelagert — offene Beobachtungen sichten** (Register-Verzeichnis,
gemergte Zähler je `evidence/`-Datei):

- `BEO-ALL/mutate-beleg-verfaellt-mit-jedem-commit-und-jedem-nachsehen-lauf`
  — **4×** — trägt genau den Zustand, dessen Adresse [ADR-0116](../../adr/0116-mutations-rot-stempel-je-fall.md) setzt (Beleg
  verfällt mit jedem Commit); der Schreiber-Zug dieses Slices liefert den
  Beleg dazu bei der Closure — der Eintrag ist längst über der Schwelle,
  kein neuer Folge-Slice aus dieser Ansicht.
- `BEO-ALL/mutate-cases-leakt-in-den-bats-gruen-vorlauf` — **3×** — gehört
  dem Leakt-Zug
  ([`slice-mutate-cases-leakt-nicht-am-teillauf`](slice-mutate-cases-leakt-nicht-am-teillauf.md)),
  nicht diesem; hier **keine Treffer** — die env-Zug-Zeilen werden
  ausdrücklich nicht berührt.
- `BEO-ALL/baum-hash-deckt-nicht-jeden-pruefgegenstand` — **4×** — trifft
  die `HASH_AUSNAHMEN`-Hälfte der Festlegung 5 (der Baum-Hash deckt die
  Stempel-Menge nie); Belege bei der Closure, Eintrag bleibt über der
  Schwelle.
- `BEO-ALL/stamp-abbruch-hinterlaesst-teilbestand` — **1×** — berührt den
  Schreiber-Zug (Abbruch zwischen zwei Zeilen des Result-Files; die
  Grenzen des Unterkommandos brechen hier ohne den Bestand anzutasten);
  1× + dieser Slice bleibt unter der Schwelle.
- Übrige `mutate-*`-Träger im Register (Fork-Erschöpfung, Shard-Kosten,
  Zeitschranke, Runner-Last …) treffen keinen Pfad dieses Splits; siehe
  die Sub-Area-Wahl oben.

**Modus:** alle berührten Sub-Areas **GF** — Doc führt, Code folgt: die
Festlegungen 1–5 von [ADR-0116](../../adr/0116-mutations-rot-stempel-je-fall.md) tragen jede Form (Key-Klasse, Satzerzeuger,
Schreiber-Kette, Konsum, Glob); der Implementierer rendert, und die
Inventur-Richtung trifft nur Code-Konformität gegen die ADR.
