# Slice mutations-auswahl-verify-klasse: Die Mutations-Auswahl trägt die `# verify:`-Klasse — Fall-Menge diff-unabhängig, fail-closed je unbekannter Klasse

**Lifecycle:** Der Zustand dieses Slice ist das Verzeichnis, in dem diese
Datei liegt — eines von `open/`, `next/`, `in-progress/`, `done/`. Er
wechselt nur durch `git mv`, siehe
Baseline-Regelwerk `modul-05-planning-harness.md` §Lifecycle als State Machine.

**Welle:** ohne Welle — die Closure-Bedingung fällt mit der DoD zusammen; ein
Beleg, der über sie hinausgeht, fehlt (Baseline-Regelwerk
`modul-06-roadmap.md` §Wann Arbeit eine Welle braucht).

**Bezug:**
[`LH-QA-01`](../../../../spec/lastenheft.md#lh-qa-01--keine-halluzinierten-gates-f4-f5-f6),
[`LH-QA-02`](../../../../spec/lastenheft.md#lh-qa-02--reproduzierbarkeit),
[`ADR-0116`](../../adr/0116-mutations-rot-stempel-je-fall.md),
[`ADR-0109`](../../adr/0109-gates-lauefer-docker-los-image-weg-opt-in.md),
[`MR-014`](../../../../harness/conventions.md#mr-014--ci-auf-frischem-klon-github-actions),
[`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit),
[`MR-071`](../../../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md),
[`MR-017`](../../../../harness/conventions.md#mr-017--default-regel-für-emittierte-prüfbereiche-fail-closed)

**Berührte Spec-Stellen:**
[`LH-QA-01`](../../../../spec/lastenheft.md#lh-qa-01--keine-halluzinierten-gates-f4-f5-f6) —
die Klassen-Form hält die Fall-Ebene der Mutations-Prüfmethode
„je Fall rot am benannten Wächter"; über die Klasse wird der Fall-Menge eine
Adresse gegeben, die kein diff-Anchor tragen muss. Die Spec nennt die
Auswahl-Form nicht. Der Verweis zeigt **aufwärts**.

**Verantwortlich:** Implementer-Lauf (Rolle Implementation, Zweig
`slice-mutations-auswahl-verify-klasse`, Arbeitsbaum
`/Development/ai-harness-init-verifyklasse`)

**Autor:** Planner (Rolle Planner, Rückführungs-Lauf
slice-mutations-full-smoke-faerbe-lauf). **Datum:** 2026-11-30.

---

## 1. Ziel und Abgrenzung

<!-- BEDIENHINWEIS: Ziel = ein Satz, Liefer-Fokus, kein "wir machen
aufraeumen". Abgrenzung = je Punkt eine Begruendung, nicht nur eine Nennung:
ein Ausschluss ohne Grund ist eine Behauptung. Keine Mindestzahl — ein echter
Ausschluss ist besser als vier erfundene. -->

## 1. Ziel und Abgrenzung

**Ziel:** die Fall-Mengen-Wahl des Mutations-Sensors trägt eine zweite Form
neben der Diff-Auswahl — `mutate-auswahl` wählt je benannter `# verify:`-Klasse
alle Anlagen dieser Stufe, diff-unabhängig (`faelle_ueber`/`faelle_fuer` in
[`harness/tools/mutate-auswahl.sh`](../../../../harness/tools/mutate-auswahl.sh),
Durchgriff je `mutate-branch`-Schritt, `KLASSE=`-Eingabe); ein unbekannter oder
leer klassifizierbarer Wert bricht den Lauf laut ab (fail-closed,
[`MR-017`](../../../../harness/conventions.md#mr-017--default-regel-für-emittierte-prüfbereiche-fail-closed)).
Basis der Lage: die 65 `# verify: full-smoke`-Fälle tragen Produkt- und
Doku-Pfade in `# files:`; die Diff-Auswahl über einen Anspruchs-Diff ohne
Berührung fällt auf 0 Fall (verifiziert: `mutate-auswahl urteil` Exit 0 über
`a81e947c..HEAD`) — eine Klasse-Basis ist die einzige wohlgegründete
Adressierbarkeit der Menge ohne Bestands-Änderung.

**Ausdrücklich NICHT in diesem Slice** — je Punkt mit Begründung:

- **Die Nur-Stufe-Form je `# verify:`-Anlage** (der Treiber liest den
  Stufen-Bezug und fährt die gezielte Stufe statt des vollen E2E) — übernimmt
  [`slice-mutations-e2e-stufe-narrow-je-fall`](../next/slice-mutations-e2e-stufe-narrow-je-fall.md)
  (liegt in `next/`); der Zug hier wählt Fälle, er fährt keine Stufe anders.
- **Die je-Fall-Start-Form** (Träger-Datei-Map, Filter je Wächter) — übernimmt
  [`slice-mutations-einlad-je-fall`](../next/slice-mutations-einlad-je-fall.md)
  (liegt in `next/`); der Zug hier ändert nicht, wie ein Lauf startet.
- **Die Shard-Zuteilung und die Gewichte** — übernimmt
  [`slice-mutations-shard-last-balancing`](../next/slice-mutations-shard-last-balancing.md)
  (liegt in `next/`); die Verteilung bleibt je Bestand (`zuteilen` unangetastet).
- **Die Färbung der 65 Fälle selbst** *(ein anderer Vorgang)* — der Lauf, der
  die Klasse fährt, trägt
  [`slice-mutations-full-smoke-faerbe-lauf`](../next/slice-mutations-full-smoke-faerbe-lauf.md)
  (liegt in `next/`, zurückgeführt am Befund). Hier entsteht nur die
  Auswahl-Form, kein Färbungs-Lauf und kein Konsum-Zug.

## 2. Definition of Done

- [ ] **Liefer-Punkt 1:** die Klassen-Auswahl steht: `faelle_ueber`/`faelle_fuer`
  wählen je benannter `# verify:`-Klasse alle Fälle dieser Stufe,
  diff-unabhängig; ein unbekannter Klassen-Wert und eine leere Ergebnis-Menge
  brechen laut ab (fail-closed, Exit ≠ 0 — nicht „kein Lauf noetig"),
  [`MR-017`](../../../../harness/conventions.md#mr-017--default-regel-für-emittierte-prüfbereiche-fail-closed).
  Wächter: [`test/mutate-auswahl.bats`](../../../../test/mutate-auswahl.bats) —
  je Klasse ein Fall, der ohne die Form grün bliebe
  ([`AGENTS.md`](../../../../AGENTS.md) §3.6).
- [ ] **Liefer-Punkt 2:** der Durchgriff steht: die `mutate-branch`-Schritte
  (`lauf`, `shard`) tragen die `KLASSE=`-Eingabe; ein CI-Branch-Lauf über die
  Klasse fährt denselben Fall-Satz, den die lokale Urteils-Form nennt — je
  [`harness/sensors/mutate.md`](../../../../harness/sensors/mutate.md) §CI-Branch.
- [ ] Der Konsum bleibt unberührt: kein Zug an
  [`harness/tools/mutate.sh`](../../../../harness/tools/mutate.sh) Konsumpfad —
  die je-Fall-Rot-Stempel laufen je
  [`ADR-0116`](../../adr/0116-mutations-rot-stempel-je-fall.md) Festlegung 4
  weiter über den Bestand.
- [ ] Doku-Update: die Form und ihre Grenze (was die Klasse wählt und was der
  Diff-Anker [`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit)
  daneben weiter trägt) stehen in
  [`harness/sensors/mutate.md`](../../../../harness/sensors/mutate.md).
- [ ] `make gates` grün.
- [ ] Review durchgeführt, Report unter `docs/reviews/` liegt vor
      (`.harness/skills/reviewer.md`) — kein Self-Review (Modul 8).
- [ ] Closure-Notiz mit Steering-Loop-Lerneintrag.
- [ ] Beobachtungs-Register (`../observations/`) fortgeschrieben — eine neue
      Beobachtung ist auch eine Antwort („keine angefallen" wird notiert).
- [ ] Jedes Risiko aus §6 trägt einen Ausgang.
- [ ] Die drei Paarungen (Anker · Folge-Slice · Register) sind getragen —
      hier geprüft (Repo ohne Wellen-Betrieb), nach dem `git mv`.

## 3. Plan (vor Code)

| Datei / Komponente | Änderungs-Art | Begründung |
|---|---|---|
| [`harness/tools/mutate-auswahl.sh`](../../../../harness/tools/mutate-auswahl.sh) — `faelle_ueber`/`faelle_fuer` | update | Klassen-Form: Eingabe `KLASSE=<stufe>` wählt je `# verify:`-Stufe alle Anlagen der Datei-Menge, diff-unabhängig; unbekannter Wert → laut Abbruch (fail-closed, [`MR-017`](../../../../harness/conventions.md#mr-017--default-regel-für-emittierte-prüfbereiche-fail-closed)); die Diff-Form bleibt und bleibt voreingestellt |
| [`harness/tools/mutate-auswahl.sh`](../../../../harness/tools/mutate-auswahl.sh) — `lauf`/`shard-lauf` | update | Durchgriff: die `mutate-branch`-Schritte reichen `KLASSE=` an die Auswahl durch, damit der CI-Branch denselben Fall-Satz fährt |
| [`test/mutate-auswahl.bats`](../../../../test/mutate-auswahl.bats) | update | Wächter je neue Form (Happy · Negative/unbekannter Wert · Grenze: leere Ergebnis-Menge bricht) — je [`MR-071`](../../../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md) misst die Anlage den Quell-Bestand, nicht einen Nachbau |
| [`harness/sensors/mutate.md`](../../../../harness/sensors/mutate.md) | update | die Form, ihre Grenze und ihre Stellung neben dem Diff-Anker je [`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit) — §CI-Branch/§Greift-Modus |

## 4. Trigger

**Start** (`next` → `in-progress`): Implementer-Lauf übernimmt;
`Verantwortlich:` wird am Übergang gesetzt. Keine Abhängigkeit zu
[`slice-mutations-full-smoke-faerbe-lauf`](../next/slice-mutations-full-smoke-faerbe-lauf.md)
— der Zug ist einzeln lieferbar; jener Slice startet danach erneut.

**Rückführungen — vorab benennen:**

- `in-progress` → `next` (zu groß): braucht der Zug Änderungen an der
  je-Fall-Start-Form, an der Zuteilung oder an der Nur-Stufe-Form → die
  Geschwister §1, nicht dieser Slice.
- `in-progress` → `open` (blockiert): die Klassen-Form fällt an der
  Carrier-/CI-Infrastruktur-Fallklasse eines echten Branch-Laufs —
  Carveout-Klärung an der Vorabzug-Kette; kein stiller Stempel.

## 5. Closure-Trigger

DoD (§2) vollständig — Klassen-Form und Durchgriff je Wächter belegt, Konsum
unangetastet — + Review-Schluss + Lerneintrag in §7.

## 6. Risiken und offene Punkte

- Die Klassen-Form kann den Diff-Anker umgehen: Fälle ohne Anspruch-Nähe
  würden je Lauf gefahren, [`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit)
  hält den Anker nur am diff-getriebenen Pfad — **Ausgang bei Closure:**
  der Sensor-Text (§2, Doku-Update) nennt die Grenze und die Pflicht, die
  Klassen-Form nur im Anspruchs-Kontext zu nennen; ein bleibender Rest geht
  ins Register, nicht still.
- Ein Fall der gewählten Klasse färbt nicht, weil sein Wächter keinen
  Fall-Zug trägt (Erstlauf-Klasse,
  [`BEO-ALL/full-smoke-fall-erstlauf-befund-ohne-ursache`](../observations/BEO-ALL/full-smoke-fall-erstlauf-befund-ohne-ursache/state.md))
  — **Ausgang bei Closure:** die Auswahl-Form ist schuldfrei an der Färbung;
  ein Befund der Klasse geht an
  [`slice-mutations-full-smoke-faerbe-lauf`](../next/slice-mutations-full-smoke-faerbe-lauf.md),
  nicht still verworfen.
- Die CI-Konsum-Seite liest die leere Ergebnis-Menge als grün und schreibt
  vakuum-true — **Ausgang bei Closure:** eingetreten-Form liegt vor und ist
  hier der Anlass (Befund der Rückführung); die fail-closed-Abbruch-Stufe
  (§2, LP1) trägt sie, der Rest geht je Fall an
  [`slice-mutations-full-smoke-faerbe-lauf`](../next/slice-mutations-full-smoke-faerbe-lauf.md).

## 7. Closure-Notiz

- *(wird bei dessen Closure gefüllt)*

## 8. Sub-Area-Prüfungen und Modus-Begründung

**Vorgelagert — Sub-Area-Wahl prüfen:** berührt ist der Mutations-Treiber
(`harness/tools/`, Kürzel `TOOLS`) — Konventionen je
[`MR-071`](../../../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md)/
[`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit),
eigene Meldungs-Formen, Sensor-Text je
[`harness/sensors/mutate.md`](../../../../harness/sensors/mutate.md) —
Schwelle ≥ 2 von 3 Achsen erfüllt. Die Fall-Anlage (`test/mutations/`,
Kürzel `ALL`) wird nur gelesen, nicht geändert — sie ist Abgrenzung, nicht
Berührung.

**Vorgelagert — offene Beobachtungen sichten:** Register gemergt gelesen
(durchgegangen anhand der Zitate im Plan
[`slice-mutations-full-smoke-faerbe-lauf.md`](../next/slice-mutations-full-smoke-faerbe-lauf.md)
§8, Stand 2026-11-30): Treffer nur an der Sub-Area `ALL`, die dieser Slice
trifft — [`BEO-ALL/full-smoke-fall-erstlauf-befund-ohne-ursache`](../observations/BEO-ALL/full-smoke-fall-erstlauf-befund-ohne-ursache/state.md)
(1×) und
[`BEO-ALL/full-smoke-fall-expect-pinnt-nicht-die-ursache`](../observations/BEO-ALL/full-smoke-fall-expect-pinnt-nicht-die-ursache/state.md)
(2×) — keine Treffer an `TOOLS`. Ein dritter Treffer der expect-Klasse wäre
eine Lücke und bräuchte einen eigenen Folge-Slice.

**Modus-Begründungsblock — Umfang:** alle berührten Sub-Areas GF — der
Modus-Begründungsblock entfällt.
