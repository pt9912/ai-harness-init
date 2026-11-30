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
  [`slice-mutations-full-smoke-faerbe-lauf`](../in-progress/slice-mutations-full-smoke-faerbe-lauf.md)
  (liegt in `next/`, zurückgeführt am Befund). Hier entsteht nur die
  Auswahl-Form, kein Färbungs-Lauf und kein Konsum-Zug.

## 2. Definition of Done

- [x] **Liefer-Punkt 1:** die Klassen-Auswahl steht: `faelle_ueber`/`faelle_fuer`
  wählen je benannter `# verify:`-Klasse alle Fälle dieser Stufe,
  diff-unabhängig; ein unbekannter Klassen-Wert und eine leere Ergebnis-Menge
  brechen laut ab (fail-closed, Exit ≠ 0 — nicht „kein Lauf noetig"),
  [`MR-017`](../../../../harness/conventions.md#mr-017--default-regel-für-emittierte-prüfbereiche-fail-closed).
  Wächter: [`test/mutate-auswahl.bats`](../../../../test/mutate-auswahl.bats) —
  je Klasse ein Fall, der ohne die Form grün bliebe
  ([`AGENTS.md`](../../../../AGENTS.md) §3.6).
- [x] **Liefer-Punkt 2:** der Durchgriff steht: die `mutate-branch`-Schritte
  (`lauf`, `shard`) lösen den Klassen-Anteil der Push-Adresse auf
  (`adresse_lesen` liest `--klasse-<stufe>` im Ref); die Stufe reist im
  Push-Ref, eine `KLASSE=`-Umgebung reist über die CI-Grenze nicht — ein
  CI-Branch-Lauf über die Klasse fährt denselben Fall-Satz, den die lokale
  Urteils-Form nennt — je
  [`harness/sensors/mutate.md`](../../../../harness/sensors/mutate.md) §CI-Branch.
  (Plan-Text je Review F-3 nachgezogen; ursprünglich „tragen die
  `KLASSE=`-Eingabe".)
- [x] Der Konsum bleibt unberührt: kein Zug an
  [`harness/tools/mutate.sh`](../../../../harness/tools/mutate.sh) Konsumpfad —
  die je-Fall-Rot-Stempel laufen je
  [`ADR-0116`](../../adr/0116-mutations-rot-stempel-je-fall.md) Festlegung 4
  weiter über den Bestand.
- [x] Doku-Update: die Form und ihre Grenze (was die Klasse wählt und was der
  Diff-Anker [`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit)
  daneben weiter trägt) stehen in
  [`harness/sensors/mutate.md`](../../../../harness/sensors/mutate.md).
- [x] `make gates` grün.
- [x] Review durchgeführt, Report unter `docs/reviews/` liegt vor
      (`.harness/skills/reviewer.md`) — kein Self-Review (Modul 8).
- [x] Closure-Notiz mit Steering-Loop-Lerneintrag.
- [x] Beobachtungs-Register (`../observations/`) fortgeschrieben — eine neue
      Beobachtung ist auch eine Antwort („keine angefallen" wird notiert).
- [x] Jedes Risiko aus §6 trägt einen Ausgang.
- [x] Die drei Paarungen (Anker · Folge-Slice · Register) sind getragen —
      hier geprüft (Repo ohne Wellen-Betrieb), nach dem `git mv`.

## 3. Plan (vor Code)

| Datei / Komponente | Änderungs-Art | Begründung |
|---|---|---|
| [`harness/tools/mutate-auswahl.sh`](../../../../harness/tools/mutate-auswahl.sh) — `faelle_ueber`/`faelle_fuer` | update | Klassen-Form: Eingabe `KLASSE=<stufe>` wählt je `# verify:`-Stufe alle Anlagen der Datei-Menge, diff-unabhängig; unbekannter Wert → laut Abbruch (fail-closed, [`MR-017`](../../../../harness/conventions.md#mr-017--default-regel-für-emittierte-prüfbereiche-fail-closed)); die Diff-Form bleibt und bleibt voreingestellt |
| [`harness/tools/mutate-auswahl.sh`](../../../../harness/tools/mutate-auswahl.sh) — `lauf`/`shard-lauf` | update | Durchgriff: die `mutate-branch`-Schritte lösen den Klassen-Anteil der Push-Adresse auf (`--klasse-<stufe>` im Ref, `adresse_lesen`); der Adress-Kanal reist über die CI-Grenze, eine `KLASSE=`-Umgebung reist nicht — je Review F-3 nachgezogen |
| [`test/mutate-auswahl.bats`](../../../../test/mutate-auswahl.bats) | update | Wächter je neue Form (Happy · Negative/unbekannter Wert · Grenze: leere Ergebnis-Menge bricht) — je [`MR-071`](../../../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md) misst die Anlage den Quell-Bestand, nicht einen Nachbau |
| [`harness/sensors/mutate.md`](../../../../harness/sensors/mutate.md) | update | die Form, ihre Grenze und ihre Stellung neben dem Diff-Anker je [`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit) — §CI-Branch/§Greift-Modus |

## 4. Trigger

**Start** (`next` → `in-progress`): Implementer-Lauf übernimmt;
`Verantwortlich:` wird am Übergang gesetzt. Keine Abhängigkeit zu
[`slice-mutations-full-smoke-faerbe-lauf`](../in-progress/slice-mutations-full-smoke-faerbe-lauf.md)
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
  **Ausgang (2026-11-30):** entfallen — der Sensor-Text nennt die Grenze
  (`harness/sensors/mutate.md` §Die Klassen-Auswahl, trägt
  `seit slice-mutations-auswahl-verify-klasse`); der Rest ins Register:
  [`BEO-ALL/anspruchs-kontext-klausel-tragt-kein-waechter`](../observations/BEO-ALL/anspruchs-kontext-klausel-tragt-kein-waechter/observation.md)
  (kein Wächter liest die Anspruchs-Kontext-Klausel).
- Ein Fall der gewählten Klasse färbt nicht, weil sein Wächter keinen
  Fall-Zug trägt (Erstlauf-Klasse,
  [`BEO-ALL/full-smoke-fall-erstlauf-befund-ohne-ursache`](../observations/BEO-ALL/full-smoke-fall-erstlauf-befund-ohne-ursache/state.md))
  — **Ausgang bei Closure:** die Auswahl-Form ist schuldfrei an der Färbung;
  ein Befund der Klasse geht an
  [`slice-mutations-full-smoke-faerbe-lauf`](../in-progress/slice-mutations-full-smoke-faerbe-lauf.md),
  nicht still verworfen.
  **Ausgang (2026-11-30):** eingetreten — die Auswahl-Form ist schuldfrei an
  der Färbung je Verifikation; die Adresse ist
  [`slice-mutations-full-smoke-faerbe-lauf`](../in-progress/slice-mutations-full-smoke-faerbe-lauf.md)
  (liegt in `next/`): dessen Bedingung „Klassen-Auswahl im Bestand" ist mit
  diesem Slice erfüllt — der Slice kann übernommen werden.
- Die CI-Konsum-Seite liest die leere Ergebnis-Menge als grün und schreibt
  vakuum-true — **Ausgang bei Closure:** eingetreten-Form liegt vor und ist
  hier der Anlass (Befund der Rückführung); die fail-closed-Abbruch-Stufe
  (§2, LP1) trägt sie, der Rest geht je Fall an
  [`slice-mutations-full-smoke-faerbe-lauf`](../in-progress/slice-mutations-full-smoke-faerbe-lauf.md).
  **Ausgang (2026-11-30):** entfallen — die fail-closed-Abbruch-Stufe (LP1)
  hält die leere Klasse laut ab (Exit ≠ 0, kein vakuum-`gruen`, je
  Verifikation); der Rest ins Register:
  [`BEO-ALL/leere-ergebnis-menge-haengt-nur-an-der-anlage`](../observations/BEO-ALL/leere-ergebnis-menge-haengt-nur-an-der-anlage/observation.md)
  (die Wache rotiert über die Fall-Anlage; der Bestand trägt heute keine
  leere Stufe).

## 7. Closure-Notiz

- **Was hat funktioniert:** Die Klassen-Auswahl trägt den Fall-Satz der
  full-smoke-Klasse diff-unabhängig und fail-closed je unbekannter Klasse und
  leerer Menge (LP1, je Verifikation real gemessen — 65 `# verify:
  full-smoke`-Fälle, Exit 10 mit Push-Ref
  `mutate/slice-mutations-auswahl-verify-klasse--klasse-full-smoke-4eed611f`).
  Der Review hat F-1 über die bereits verkörperte HIGH-Zeile des
  Reviewer-Skills gefangen — die Kommentar-Qualität trägt der Review, kein
  Gate.
- **Was ging anders als geplant:** (1) LP2/§3 nannten den anderen
  Durchgriffs-Kanal („`mutate-branch`-Schritte tragen die `KLASSE=`-Eingabe");
  geliefert ist der Adress-Kanal — die Stufe reist im Push-Ref und
  `adresse_lesen` löst sie, die Umgebung reist über die CI-Grenze nicht (F-3,
  LOW) — der Plan-Text ist in diesem Zug nachgezogen. (2) Der echte
  CI-Branch-Lauf über die Klasse ist der künftige Beleg; die Verifizierung hat
  nichts remote geleert. (3) Die leere-Menge-Wache rotiert über die
  Fall-Anlage; der Bestand trägt heute keine leere Stufe — Vermerk, kein
  Mangel der Lieferung.
- **Steering-Loop-Eintrag:** *geschärfte Regel* — die Klassen-Menge hat
  keinen Anspruchs-Anker
  ([`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit)
  hält den Anker am diff-getriebenen Pfad); die Klassen-Form ist nur im
  Anspruchs-Kontext zu nennen
  — liegt in `harness/sensors/mutate.md §Die Klassen-Auswahl (KLASSE=) — die
  Menge ohne Diff-Anker` (trägt `seit slice-mutations-auswahl-verify-klasse`).
  Auslöser: Risiko 1 von §6 (Abhilfe: der Sensor-Text nennt die Grenze). Die
  Klasse aus F-1 ist bereits verkörpert (Reviewer-Skill, HIGH-Liste) — ihr
  Gehalt ist gezählt, nicht neu verkörpert. **Lese-Schritt:** kein Eintrag des
  Registers erreicht mit diesem Vorgang die Schwelle; die Bestands-Klassen
  über der Schwelle warten auf den Ausgang der Welle-Closure — das Register
  führt zwei beleglose Verzeichnisse, unberührt.
- **Beobachtungs-Register
  ([`../observations/`](../observations)):** fünf neue Verzeichnisse — drei
  Finding-Klassen des Review (F-1 bis F-3) und je ein Rest der Risiko-Ausgänge
  1 und 3; der Grenze-Eintrag
  `BEO-TOOLS/mutate-auswahl-sieht-anlagen-vor-dem-claim-commit-nie` bekommt
  keinen neuen Beleg (kein Auftreten je Verifikation):

  ```sh
  for S in teilersetzung-laesst-den-satzanfang-weg \
           grenz-zusage-einer-adress-regel-nennt-keine-ausnahme \
           plan-zusage-nennt-anderen-kanal-als-die-lieferung \
           anspruchs-kontext-klausel-tragt-kein-waechter \
           leere-ergebnis-menge-haengt-nur-an-der-anlage; do
    printf '%-57s %s\n' "$S" "$(ls docs/plan/planning/observations/BEO-ALL/$S/evidence/*.md | wc -l)"
  done
  # teilersetzung-laesst-den-satzanfang-weg                1
  # grenz-zusage-einer-adress-regel-nennt-keine-ausnahme   1
  # plan-zusage-nennt-anderen-kanal-als-die-lieferung      1
  # anspruchs-kontext-klausel-tragt-kein-waechter          1
  # leere-ergebnis-menge-haengt-nur-an-der-anlage          1
  ```
- **Folge-Slices:** **keiner aus diesem Vorgang geschnitten.** Übernahme-Hinweis:
  [`slice-mutations-full-smoke-faerbe-lauf`](../in-progress/slice-mutations-full-smoke-faerbe-lauf.md)
  (liegt in `next/`) — seine Bedingung „Klassen-Auswahl im Bestand" ist mit
  diesem Slice erfüllt; der Slice kann übernommen werden (Risiko 2 aus §6
  trägt denselben Ausgang).
- **Risiken aus §6:** drei Ausgänge — 1 *entfallen* (Rest ins Register), 2
  *eingetreten* auf
  [`slice-mutations-full-smoke-faerbe-lauf`](../in-progress/slice-mutations-full-smoke-faerbe-lauf.md),
  3 *entfallen* (Rest ins Register) — je mit Begründung in §6.
- **Drei Paarungen:** geprüft am 2026-11-30, nach dem `git mv` — (a) der
  Zielort `harness/sensors/mutate.md` trägt den Anker je `sed -n 467,468p`
  (`(seit slice-mutations-auswahl-verify-klasse)` am Abschnitt §Die
  Klassen-Auswahl); (b) jeder genannte Folge-Slice existiert als Datei unter
  `docs/plan/planning/next/`
  (`slice-mutations-full-smoke-faerbe-lauf`, `slice-mutations-e2e-stufe-narrow-je-fall`,
  `slice-mutations-einlad-je-fall`, `slice-mutations-shard-last-balancing` —
  je `ja` je `[ -f … ]`); (c) jede genannte
  `BEO-ALL/<slug>` existiert mit nicht leerem `evidence/` (je 1 Beleg); die
  zweite Hälfte über das ganze Register: 2 beleglose Verzeichnisse,
  namentlich `BEO-ALL/einstiegs-datei-weicht-von-der-pflichtgliederung-ab/` und
  `BEO-ALL/konsum-skizze-traegt-adresse-ohne-slice-datei/` — benannt, nicht
  als getragen behauptet ([`ADR-0069`](../../adr/0069-beleglose-register-verzeichnisse-sind-ein-befund-der-paarung-keine-ausnahme.md)
  Festlegung 2).
- **`make gates` grün:** je Stempel `4eed611f` und frisch wiederholt an der
  Closure (Lauf nach dem `git mv`; je-Check-Keys committet je
  [`ADR-0111`](../../adr/0111-ci-stempel-eingecheckt-committed-je-check-keys.md)
  auf dem Tip).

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
[`slice-mutations-full-smoke-faerbe-lauf.md`](../in-progress/slice-mutations-full-smoke-faerbe-lauf.md)
§8, Stand 2026-11-30): Treffer nur an der Sub-Area `ALL`, die dieser Slice
trifft — [`BEO-ALL/full-smoke-fall-erstlauf-befund-ohne-ursache`](../observations/BEO-ALL/full-smoke-fall-erstlauf-befund-ohne-ursache/state.md)
(1×) und
[`BEO-ALL/full-smoke-fall-expect-pinnt-nicht-die-ursache`](../observations/BEO-ALL/full-smoke-fall-expect-pinnt-nicht-die-ursache/state.md)
(2×) — keine Treffer an `TOOLS`. Ein dritter Treffer der expect-Klasse wäre
eine Lücke und bräuchte einen eigenen Folge-Slice.

**Modus-Begründungsblock — Umfang:** alle berührten Sub-Areas GF — der
Modus-Begründungsblock entfällt.
