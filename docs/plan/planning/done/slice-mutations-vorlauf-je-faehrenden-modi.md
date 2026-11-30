# Slice mutations-vorlauf-je-faehrenden-modi: Der lange Vorlauf — die Reihenfolge-Kopplung der Vorlauf-Einengung am Mutations-Treiber

**Lifecycle:** Der Zustand dieses Slice ist das Verzeichnis, in dem diese
Datei liegt — eines von `open/`, `next/`, `in-progress/`, `done/`. Er
wechselt nur durch `git mv`, siehe
Baseline-Regelwerk `modul-05-planning-harness.md` §Lifecycle als State Machine.

**Welle:** ohne Welle.

**Bezug:** [`ADR-0120`](../../adr/0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md),
[`ADR-0116`](../../adr/0116-mutations-rot-stempel-je-fall.md),
[`AGENTS.md`](../../../../AGENTS.md) §3.6,
[harness/conventions/MR-071](../../../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md),
[harness/conventions/MR-090](../../../../harness/conventions/MR-090-ein-sensor-haelt-den-anker-am-commit.md).

**Berührte Spec-Stellen:** —

**Verantwortlich:** Coordinator-Planner (Zweig vorlauf-rest)

**Autor:** Planner. **Datum:** 2026-11-30.

---

## 1. Ziel und Abgrenzung

**Ziel:** Die Einengung des Grün-Vorlaufs auf die Modi der fahrenden Fälle — der Treiber leitet
sie je Skip-Lesung vor der `used_modes`-Ableitung ab, gelesen je `main` `d2b9dd3d`
(`harness/tools/mutate.sh`: Skip-Block vor `total`/`used_modes`, Basis-Zug je `used_modes`,
All-decken endet je Exit 0 vor Fingerabdruck, Isolation und Basis-Zug) — bekommt einen Träger:
ein Wache-Block in `test/mutate-driver.bats`, der die Reihenfolge-Kopplung hält, eine Anlage in
`test/mutations/`, die sie entzieht und den Block rot färbt, und die Doku-Form in
`harness/sensors/mutate.md`, die sagt, dass der Vorlauf-Modus-Satz je Fall-Menge abgeleitet
wird — Rand-Formen FORCE und All-decken je Form benannt.

**Ausdrücklich NICHT in diesem Slice** — je Punkt mit Begründung:

- Kein Implementation-Zug am Treiber-Verhalten: die Einengung trägt im Bestand
  (`d2b9dd3d`, Anlauf-5-Claim `ec05229f` führt sie je Arbeitsbaum unberührt); ein Neubau wäre ein
  zweiter Träger derselben Regel. Der Slice sichert den Bestand und beschreibt ihn. *(Bestand
  bewusst stehen.)*
- Der je-Fall Stempel-Schreiber (`--stamp-keys`) bleibt wie er steht — das ist ein anderer
  Vorgang; sein Konsum-Vertrag trägt [`ADR-0116`](../../adr/0116-mutations-rot-stempel-je-fall.md)
  Festlegungen 1–5 unverändert. *(Anderer Vorgang.)*
- Die geteilte Konsum-Lesung (`harness/tools/mutate-keys.sh konsum`, `make mutate-konsum`) wird
  nicht geändert — der Slice liest sie als seine Voraussetzung, er schärft sie nicht.
  *(Anderer Vorgang.)*
- Der FORCE-Sinn (`MUTATE_FORCE=1` überspringt den Skip und fährt die vollen Auswahl-Modi) wird
  weder erweitert noch verengt — die Randform trägt je `slice-mutate-lauf-stempel-skip`
  (`f41ed596`); die Wache misst die Kopplung ohne FORCE. *(Anderer Vorgang.)*
- Die Gate-Index-Zelle je [`harness/README.md`](../../../../harness/README.md) bleibt im Wortlaut —
  sie trägt die Fall-Auswahl-Zusage des Sensors; die Vorlauf-Form trägt die Sensor-Datei (LP2).
  *(Schicht-Abgrenzung.)*

## 2. Definition of Done

- [x] **LP1** — `test/mutate-driver.bats` trägt den Wache-Block, der die Reihenfolge-Kopplung hält
      (Skip-Lesung vor `used_modes`/Basis-Zug): über einer Selektion mit einem fahrenden
      `test-bats`-Fall und einem deckenden Fall eines zweiten Modi nennt die `Basis-Zug`-Meldung
      nur die Stufe des fahrenden Falls; `test/mutations/894-vorlauf-modi-nur-fahrende.sh` entzieht den Zug
      (Filter-Entzug am Skip-Block) und färbt den Block rot am echten Treiber — Anlage-Form je
      [`MR-071`](../../../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md)/[`MR-090`](../../../../harness/conventions/MR-090-ein-sensor-haelt-den-anker-am-commit.md)
      (sed-Anker im Quell-Bestand, `# files:` nennt
      `harness/tools/mutate.sh`), Rot-Beleg je [`AGENTS.md`](../../../../AGENTS.md) §3.6, Anlage
      unter neun Fällen je [`MR-091`](../../../../harness/conventions/MR-091-mutations-faelle-eines-slice-ab-neun-ueber-einen-ci-branch.md)
      lokal am Treiber.
- [x] **LP2** — `harness/sensors/mutate.md` nennt die Kopplung je Form: der Vorlauf-Modus-Satz
      leitet sich je Skip-Lesung der Fall-Auswahl ab (nur die Modi der fahrenden Fälle); die
      Rand-Formen stehen am selben Ort — FORCE fährt die vollen Auswahl-Modi, decken alle Fälle
      endet der Lauf je Exit 0 ohne Vorlauf. Die Doku beschreibt den Bestand; wo die Wache (LP1)
      die Kopplung hält und wo nicht, steht als Grenze am selben Ort.
- [x] `make gates` grün.
- [x] Review durchgeführt, Report unter `docs/reviews/` liegt vor
      (`.harness/skills/reviewer.md`) — Rollenwechsel nach Schritt 8 des
      Minimal Agent Workflow (`AGENTS.md` §6), kein Self-Review (Modul 8).
- [x] Doku-Update: LP2 trägt die berührte Sensor-Doku; ein öffentlicher Vertrag darüber hinaus
      wird nicht berührt.
- [x] Closure-Notiz mit Steering-Loop-Lerneintrag.
- [x] Beobachtungs-Register (`../observations/`) fortgeschritten — weiteres Verzeichnis
      `BEO-<KUERZEL>/<slug>/` oder eine weitere Datei in dessen `evidence/`; **kein Zähler wird
      gesetzt**, er folgt aus den Dateien. Keine Beobachtung angefallen ist ebenfalls eine
      Antwort und wird in §7 notiert.
- [x] Jedes Risiko aus §6 trägt einen Ausgang (eingetreten / entfallen / weiter offen).
- [x] Die drei Paarungen (Anker · Folge-Slice · Register) sind getragen — im Repo **mit**
      Wellen von der nächsten Welle-Closure (auch für Slices ohne Wellen-Zugehörigkeit;
      dieses Slice ist ohne Welle).

## 3. Plan (vor Code)

| Datei / Komponente | Änderungs-Art | Begründung |
|---|---|---|
| `test/mutate-driver.bats` | update | Wache-Block in der Block-Gruppe „SKIP-Lesung": Selektion mit einem fahrenden `test-bats`-Fall und einem deckenden Fall eines zweiten Modus → die `Basis-Zug`-Meldung trägt nur `test-bats`; je Entzug-Form (Filter entnommen, Block hinter die `used_modes`-Ableitung versetzt) ein Mess-Fall — Happy und Entzug nach [`AGENTS.md`](../../../../AGENTS.md) §3.6 |
| `test/mutations/894-vorlauf-modi-nur-fahrende.sh` | neu | Anlage je [`MR-071`](../../../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md)/[`MR-090`](../../../../harness/conventions/MR-090-ein-sensor-haelt-den-anker-am-commit.md): `# files: harness/tools/mutate.sh`, `# expect: <der neue Wache-Block>`, `# verify: test-bats`; der Entzug löst den Filter-Zug aus der Reihenfolge, sed-Anker im Quell-Bestand |
| `harness/sensors/mutate.md` | update | §Skip-Lesung: Kopplungs-Satz je Form — der Vorlauf-Modus-Satz leitet sich je fahrenden Fällen ab (FORCE je volle Auswahl, All-decken je kein Vorlauf), Messstelle ist die `Basis-Zug`-Meldung |

Ansatz: Der Messpunkt ist die `Basis-Zug`-Meldung (`mutate: Basis-Zug einmal vor dem Fork
(Kopie 1) — <Stufen>, keine Mutation …`) — sie nennt die gefahrenen Stufen und ist die einzige
Stelle, an der die Modus-Menge des Vorlaufs berichtbar wird. Die Wache hält die Kopplung dieser
Meldung an der Skip-Lesung; die Richtigkeit der Lesung selbst tragen die vorhandenen SKIP-Blöcke
(deckend · Key ohne Deckung · Stempel fehlt · leerer Bestand · alle decken), die sie nicht
verdoppeln.

## 4. Trigger

**Start** (`next` → `in-progress`): der Implementer übernimmt in Merge-Reihenfolge **hinter**
Anlauf 5 — der Färbungslauf läuft je Arbeitsbaum `faerbelauf` auf Basis `d2b9dd3d`
(Claim `ec05229f`); der eigene Arbeitsbaum dieses Slices entsteht je `d2b9dd3d`-Nachfolger, der
Claim landet erst nach dem Abschluss von Anlauf 5, kein zweiter Lauf am Lauf-Lock.

**Rückführungen — vorab benennen, nicht erst im Nachhinein begründen:**

- `in-progress` → `next` (zu groß, zurück zur Zerlegung): die `Basis-Zug`-Meldung trägt die
  Modus-Menge nicht als Messstelle — etwa wenn der Rot-Beweis einen Treiber-Ausgang oder eine
  Berichts-Änderung braucht, um die gefahrenen Vorlauf-Stufen sichtbar zu machen; dann fährt der
  Slice aus dem Rot-Beweis-Korridor und wird neu geschnitten.
- `in-progress` → `open` (blockiert — Carveout?): der Treiber-Zug der Wache ist am Zweig nicht
  fahrbar — Anlauf-5-Kollision am Lauf-Lock oder ein Carrier-/Umgebungs-Befund, der nicht am Fall
  liegt; Carveout-Prüfung je Baseline-Regelwerk `modul-07-carveouts.md`.

## 5. Closure-Trigger

LP1 belegt (Rot je Anlage am echten Treiber, §3.6-Form) und LP2 je Form geschrieben,
`make gates` grün, Review-Report unter `docs/reviews/` — dann Closure je Baseline-Regelwerk
`modul-05-planning-harness.md` (wellenlos: die Slice-Closure trägt den Lese-Schritt des
Beobachtungs-Registers und die Paarungs-Sicht selbst, nicht die nächste Welle).

## 6. Risiken und offene Punkte

- Die Anlage trägt ihren Rot nicht durch den echten Treiber — der sed-Anker trifft die
  Reihenfolge-Stelle nicht (die [`MR-071`](../../../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md)-Form
  bricht: die Anlage misst ihr Muster gegen den Quell-Bestand) oder der Entzug färbt einen anderen
  Block als den behaupteten — **Ausgang:** entfallen — Rot-Beleg je
  Anlage `894-vorlauf-modi-nur-fahrende` am echten Treiber, eigener Verifier-Lauf; beide
  Entzug-Formen (Filter-Entzug, Versetz) färben den Happy-Fall am selben `Basis-Zug`-Meldungs-Anker
  rot (Beleg:
  [../../../reviews/2026-11-30-slice-mutations-vorlauf-je-faehrenden-modi-verify.md](../../../reviews/2026-11-30-slice-mutations-vorlauf-je-faehrenden-modi-verify.md)
  §2, LP1).
- Die Wache hält die Kopplung nur über dem Stempel-Bestand ihrer Wurzel, nicht über den
  Konsum-Bestand der CI-Läufe (`mutate-keys.sh konsum` liest je Shard einen Stand, die
  Treiber-Lesung einen späteren — dieselbe zwei-Züge-Lage, die §Skip-Lesung von
  `harness/sensors/mutate.md` bereits als Grenze trägt) — die Zusage der Wache benennt am selben
  Ort, was sie hält; ob ein zweiter Träger über dem CI-Konsum nötig ist, urteilt die Closure gegen
  die Vorlauf-/Konsum-Lage — **Ausgang:** weiter offen — Register-Eintrag, Form wie erwartet
  ([`../observations/BEO-ALL/wache-misst-kopplung-nicht-ueber-konsum-bestand-der-ci-zuege/observation.md`](../observations/BEO-ALL/wache-misst-kopplung-nicht-ueber-konsum-bestand-der-ci-zuege/observation.md),
  1 Beleg unter `evidence/`, Stand offen); die Grenz-Doku des Sensors trägt die zwei-Züge-Lage am
  Ort der Zusage, die Wache spannt den Konsum-Zug nicht (Beleg: Verifier-Bericht §5, Punkt 2).

## 7. Closure-Notiz

- **Was hat funktioniert:** Der Messpunkt — die `Basis-Zug`-Meldung — trug die Modus-Menge des
  Vorlaufs an genau einer Stelle, und Wache (`test/mutate-driver.bats`, Blöcke „SKIP-Lesung“) und
  Fall-Anlage `894-vorlauf-modi-nur-fahrende.sh` messen über dieselbe Meldung: der sed-Anker
  (`cases=("${verbleib[@]}")`) greift einmalig am Quell-Bestand, und der Rot-Beweis läuft am
  echten Treiber je eigener Verifier-Läufe — beide Entzug-Formen färben den Happy-Fall an
  derselben Bindung rot (Beleg:
  [../../../reviews/2026-11-30-slice-mutations-vorlauf-je-faehrenden-modi-verify.md](../../../reviews/2026-11-30-slice-mutations-vorlauf-je-faehrenden-modi-verify.md)
  §2).
- **Was ging anders als geplant:** Die Fall-Nummer. Der Plan trug `892-<slug>`, vergeben ist
  `894-vorlauf-modi-nur-fahrende` (Kollision mit Parallel-Slice
  `slice-stub-umbruch-kennungen-und-zeilenlaenge`, Nummern 892/893); die Zuweisung liegt am
  Coordinator, der Plan-Kandidat trägt den Namen nur bis zur Vergabe — der Kandidatname war da
  überholt. Umbenennung als reiner Move `bf5a6962`, Verweis-Nachzug `340ea9bd` §3.3 geteilt; die
  Korrektur der Plan-Stellen §§2/3 ist der vorige Übergabe-Commit.
- **Steering-Loop-Eintrag** (Form: geschärfte Regel · stabile Bezeichnung
  `BEO-ALL/wache-misst-kopplung-nicht-ueber-konsum-bestand-der-ci-zuege`): Die Reihenfolge-Kopplung
  des Grün-Vorlaufs — der Vorlauf-Modus-Satz leitet sich je Skip-Lesung der Fall-Auswahl ab,
  vor der `used_modes`-Ableitung — ist Bestand-Zusage mit eigener Wache und Anlage, und ihre
  Grenze steht am selben Ort wie die Zusage selbst: die Kopplung misst am Stempel-Bestand des
  Treiber-Zugs; der Konsum-Schritt der CI liest je Shard einen eigenen Stand, und kein Wächter
  hält die zwei make-Züge gegen denselben Commit. **Beobachtung** (Treffer 1, Beleg: Register
  unten): die Wache spannt den Konsum-Zug der CI nicht; ein Fall, dessen Anlage zwischen den
  beiden Zügen wechselt, liest jeder Zug je für sich, jeder fail-closed. **liegt in**
  `harness/sensors/mutate.md` — der Zielort ist die Sensoren-Doku, nicht der Treiber: der
  Regel-Genstand ist die Kopplungs-Zusage samt Grenze, die dort in §Skip-Lesung ihr Zuhause
  trägt (Anker `· seit slice-mutations-vorlauf-je-faehrenden-modi` steht am Eintrags-Text);
  `harness/tools/mutate.sh` änderte der Slice nicht, ein Code-Anker am Treiber wäre ein eigener
  Zug ohne Regel-Genstand gewesen, und die Wache ist Messstelle, keine Regel-Ablage.
- **Beobachtungs-Register (`../observations/`):** neu
  [`../observations/BEO-ALL/wache-misst-kopplung-nicht-ueber-konsum-bestand-der-ci-zuege/observation.md`](../observations/BEO-ALL/wache-misst-kopplung-nicht-ueber-konsum-bestand-der-ci-zuege/observation.md)
  — Risiko-2-Ausgang, 1 Beleg unter `evidence/`, Stand offen, Zähler unter der Schwelle. Die in
  §8 gesichteten Einträge brauchen keine Belege: kein Eintrag wurde durch diesen Slice getroffen
  (die Anlage 894 steht je [MR-090](../../../../harness/conventions/MR-090-ein-sensor-haelt-den-anker-am-commit.md) im Anker-Zweig des Commit und läuft lokal am Treiber, nicht
  über `mutate-auswahl`; die vier Vorlauf-Einträge tragen Runner-Last- und
  Docker-Aussetzer-Klassen) — das ist die notierte Antwort, kein Eintrag überschreitet die
  Schwelle.
- **Folge-Slices:** keine — kein Risiko-Ausgang der Form *eingetreten*; das weiter offene
  Risiko 2 hängt am Register (dritter Ausgang), nicht an einem Slice. Die Grenzen aus der
  Doku-Form (Stufen ohne Vorlauf-Anteil, Versetz-Form nur am Fixture-Fall, Meldungs-Bindung an
  die Stufen-Zuordnung) sind am selben Ort benannt und brauchen keinen Folge-Slice.
- **Risiken aus §6:** Risiko 1 **entfallen** — der Rot-Beleg läuft am echten Treiber
  (§3.6-Form), die Anlage färbt den Wache-Block am echten Quell-Bestand; Risiko 2 **weiter
  offen** → Register-Eintrag oben.
- **Drei Paarungen:** Anker — steht in `harness/sensors/mutate.md` §Skip-Lesung
  (`· seit slice-mutations-vorlauf-je-faehrenden-modi`), `liegt in` oben löst dort ab
  Repo-Wurzel. Folge-Slice — keiner; diese Zeile trägt das. Register — Eintrag oben, Beleg-Datei
  `evidence/slice-mutations-vorlauf-je-faehrenden-modi.md` gelegt; die Paarungen prüfen die
  eben entstandenen Einträge (wellenlos: die Slice-Closure trägt den Lese-Schritt).

## 8. Sub-Area-Prüfungen und Modus-Begründung

**Vorgelagert — Sub-Area-Wahl prüfen:** `test/mutations/` (Anlage-Form verankert je
[`MR-057`](../../../../harness/conventions.md#mr-057)/[`MR-059`](../../../../harness/conventions/MR-059-kennungs-erkennung-traegt-die-zugelassenen-formen.md)/[`MR-071`](../../../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md)/[`MR-090`](../../../../harness/conventions/MR-090-ein-sensor-haelt-den-anker-am-commit.md)
im Adaptions-Block plus Rot-Pflicht je [`AGENTS.md`](../../../../AGENTS.md) §3.6 —
Konventionen-Dichte erfüllt, Schwelle ≥ 2 von 3 Achsen geschnitten); `test/mutate-driver.bats`
(Wache-Block-Form verankert je den Treiber-Sensor-Absätzen in `harness/sensors/mutate.md`, je
Behauptung ein Rot am realen Treiber — erfüllt); `harness/sensors/mutate.md` (Sensor-Doku-Form je
Kommentar-Klassen [`AGENTS.md`](../../../../AGENTS.md) §3.7, d-check-Scan des Baums — erfüllt).
Zu grob ist keine: jede trägt ihre eigene Regel-Ablage, keine fasst „Test-Baum" oder „Doku"
zusammen.

**Vorgelagert — offene Beobachtungen sichten:** Register gemergt gelesen. Treffer je berührter
Sub-Area, Zähler-Stand = Zahl der Dateien unter `evidence/`:
`BEO-ALL/mutate-auswahl-sieht-anlagen-vor-dem-claim-commit-nie` (`test/mutations/` — 3 Belege,
Stand: geplant `slice-mutations-range-deckung-hat-einen-waechter`; die Anlage dieses Slices steht
je [`MR-090`](../../../../harness/conventions/MR-090-ein-sensor-haelt-den-anker-am-commit.md),
nicht im Gegenstand dieses Eintrags — kein neuer Treffer);
`BEO-ALL/mutate-cases-leakt-in-den-bats-gruen-vorlauf` (4 Belege, verkörpert);
`BEO-ALL/docker-aussetzer-im-vorlauf-wird-als-falscher-grund-gemeldet` (4 Belege, verkörpert);
`BEO-ALL/gruen-vorlauf-eines-mutate-workers-faellt-unter-runner-last` (2 Belege, offen);
`BEO-ALL/mutations-ci-gruenvorlauf-bricht-unter-last` (2 Belege, offen) — die vier Vorlauf-Einträge
tragen Runner-Last- und Docker-Aussetzer-Klassen, die diese Kopplung nicht berührt; kein Eintrag
erreicht mit diesem Slice die 3×-Schwelle. Keine weitere Berührung unter
`test/mutate-driver.bats` und `harness/sensors/mutate.md`.

**Modus-Begründung:** alle berührten Sub-Areas GF — die Deklaration je
[`harness/conventions.md`](../../../../harness/conventions.md) `*` (ALL) und `harness/tools/` (TOOLS)
ist Greenfield; die Test- und Sensor-Sub-Areas liegen unter der ALL-Deklaration, ihre Regeln sind
im Adaptions-Block verkörpert, und kein Inventur-Delta steht vor dem Slice
(`harness/tools/mutate.sh` wird selbst nicht geändert — der Slice liest es nur als Anker-Ziel der
Anlage).
