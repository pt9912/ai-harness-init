# ADR-0121: Der Voll-Vorlauf der `full-smoke`-Stufe fährt je Fall — der rote Vorlauf liest als Treiber-Befund dieses Falls (Teil-Supersede von [ADR-0120](0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md) Festlegung 2, Stufen-Satz)

**Status:** Proposed

**Datum:** 2026-12-01

**Autor:** Architect (ai-harness-init-Team, pt9912)

**Revidiert (Teil-Supersede):** den **Stufen-Satz** der Festlegung 2 von
[ADR-0120](0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md) —
*„Einem Fall, dessen Modus kein Narrow-Target trägt (`full-smoke`-Klasse), fährt der
Zug den Check wie heute — die Stufen-Vorläufe des Bestands tragen (LP2 bleibt
daemongebunden)."* Die Vorlauf-Attribution der `full-smoke`-Klasse trägt danach nicht
der faule je-Worker-Stufen-Vorlauf, sondern der je-Fall-Voll-Vorlauf dieser ADR. Die
übrigen Festlegungen von
[ADR-0120](0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md)
bleiben **Accepted** und unberührt — insbesondere der Basis-Zug (Festlegung 1), der
Narrow-Wächter-Zug (Festlegung 2, Hauptsatz: die `# expect:`-Ziel-Stelle vor grün, nach
rot — er stapelt mit dem je-Fall-Vorlauf, keiner ersetzt den anderen), die
Reichweiten-Grenze (Festlegung 3), der Schreiber-Ausschluss (Festlegung 4) und die
Zwei-Hebel-Abwägung (Festlegung 5). Unberührt bleiben: die fail-closed-Abbruch-Züge des
faulen Zweigs der übrigen Stufen (`smoke`, `ci-lint`, `shell-lint` —
[ADR-0114](0114-mutations-gruen-vorlauf-je-driftfaecher.md) Festlegung 1, Wächter Fall
192, Modus `test-go`) und alle Setzungen von
[ADR-0103](0103-mutations-records-nach-harness-stamp-mutate-und-die-hash-ausnahme.md)/[ADR-0107](0107-die-mutations-record-granularitaet-ist-je-fall.md)/[ADR-0111](0111-ci-stempel-eingecheckt-committed-je-check-keys.md)/[ADR-0116](0116-mutations-rot-stempel-je-fall.md).
**Zur §3.5-Bindung** ([`AGENTS.md`](../../../AGENTS.md)):
[ADR-0120](0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md)
band die Senkung („fährt **weniger** je Fall"); diese ADR **breitet** die Messung aus —
keine Schwelle senkt sich, §3.5 bindet sie darum nicht als Senkungs-ADR. Als
**Architektur-Entscheidung** (Modul 4) gebunden ist sie trotzdem: sie ändert die
Reichweite einer Accepted-Festlegung und die Fehler-Lesart an einer Vorlauf-Kante, und
beides ist Festlegung des Architect, kein Skript-Kommentar.

**Bezug:**
[`LH-QA-02`](../../../spec/lastenheft.md#lh-qa-02--reproduzierbarkeit)
(die Attributions-Zusage je Fall bleibt derselbe Wächter am selben Target — der
Voll-Vorlauf beweist den Vorbestand am Basis-Baum, der Narrow-Zug die Ziel-Stelle),
[ADR-0120](0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md)
(die revidierte ADR),
[ADR-0116](0116-mutations-rot-stempel-je-fall.md)
(Festlegung 4 — der Nacht-Vollsweep skippt je je-Fall-Rot-Stempel **und** je-Check-Key;
Festlegung 3 — der Befund entzieht: die Selbst-Bindung der Fall-Anlage, die den
Amortisations-Preis dieser ADR trägt),
[ADR-0114](0114-mutations-gruen-vorlauf-je-driftfaecher.md)
(Festlegung 1 — Abbruch-Züge der faulen Zweige der übrigen Stufen, unverändert),
[ADR-0107](0107-die-mutations-record-granularitaet-ist-je-fall.md)
(der Treiber-Befund liest am je-Fall-Record als `befund`-Form — Grund-Trennung
`--qualifikator infra`, Grenze am
[`harness/sensors/mutate.md`](../../../harness/sensors/mutate.md) §CI-Branch),
[ADR-0113](0113-der-e2e-stempel-wird-je-variante-gestempelt.md) Festlegung 3
(der je-Variante-Satz deckt die `full-smoke`-Prüf-Klasse),
[MR-091](../../../harness/conventions/MR-091-mutations-faelle-eines-slice-ab-neun-ueber-einen-ci-branch.md)
(Konsum-Form je CI-Branch),
[`MR-017`](../../../harness/conventions.md#mr-017--default-regel-für-emittierte-prüfbereiche-fail-closed)
(fail-closed bleibt: am Konsum bei unlesbaren Formen, über den Nacht-Zyklus beim Entzug),
[`MR-071`](../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand)/[`MR-090`](../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit)
(Anlagen-Form der zwei Wächter),
[`AGENTS.md`](../../../AGENTS.md) §3.6 (der rot-Beleg am echten Treiber),
[`harness/sensors/mutate.md`](../../../harness/sensors/mutate.md) §CI-Branch
(der Sensor-Text trägt die Verkörperung mit `· seit`-Anker)

**Schärft:** — Prozess-ADR ohne Spec-Stratum, dieselbe Lesart wie
[ADR-0120](0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md):
der Mutations-Treiber trägt keinen Gate-Vertrag
([`harness/sensors/mutate.md`](../../../harness/sensors/mutate.md); kein Gate); die
Ordnungskante `record-gates: <checks>` bleibt unberührt, keine Gate-Schwelle senkt
sich — die Vorlauf-Reichweite der Stufe ist eine Messgrenze des Sensors, ihre
Neuschneidung ist diese ADR.

---

## Kontext

Der Konsum je Shard-Job brach an der einmaligen Vorlauf-Form: Der je-Worker-Voll-Vorlauf
`make full-smoke` steht beim ersten Fall des Modus, und bricht er an einem späteren
Abschnitt des Kotlin/Gradle-Zugs unter Runner-Konflikt, ließ er den Fall-Satz des Shards
ohne Urteil zurück — **54 von 85 Fällen** lasen „BEFUND (kein Ergebnis im Log)" (Konsum
Runs `46511830430`/`46518597768`, Branches `mutate/slice-report-stub-adopter-abweichung-*`;
Übergabe je
[`docs/plan/planning/done/slice-mutate-shard-vorlauf-serie-fuer-full-smoke-verifizierte.md`](../planning/done/slice-mutate-shard-vorlauf-serie-fuer-full-smoke-verifizierte.md)
§6 — gemessen an den Konsum-Branchen der Klasse, nicht hier wiederholbar). Der
Treiber-Heal des Slices
`slice-mutate-shard-vorlauf-serie-fuer-full-smoke-verifizierte` (gemergt, `8650398f`)
trägt die Form dieses ADR bereits: je `verify: full-smoke`-Fall fährt der Konsum-Lauf
seinen Voll-Vorlauf in der seriellen Spur, unmittelbar vor der Fall-Färbe, ohne
Narrow-Ausschluss — gemessen **455,24 s je Fall** (Verifier-Lauf, Fall 305 am echten
Treiber, `/tmp`-Kopie; Bericht
[`docs/reviews/2026-12-01-slice-mutate-shard-vorlauf-serie-fuer-full-smoke-verifizierte-verify.md`](../../reviews/2026-12-01-slice-mutate-shard-vorlauf-serie-fuer-full-smoke-verifizierte-verify.md)),
der geheilte Konsum trug **66/66 grün** (Shards 0–9 Exit 0, längster Shard 635 s,
`mutate-ergebnis.txt` auf `mutate/slice-mutate-shard-vorlauf-serie-fuer-full-smoke-verifizierte-de3d3e5d`).
Die Stufe trägt im Bestand 65 `verify: full-smoke`-Fälle
(`grep -l 'verify: full-smoke' test/mutations/*.sh | wc -l` → 65; kein Erwartungswert —
die Zahl wandert mit dem Fall-Bestand) — eine **Verbreiterung** über die Narrow-Form von
[ADR-0120](0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md)
Festlegung 2 hinaus, die die Mehrheit der Stufe (Fall 305 trägt ein einzelnes
`# expect:`-Namen) unter dem Narrow-Zug ohne je-Fall-Stufen-Kontext gelassen hätte. Der
Schnitt wurde am Treiber-Heal je Review INFO-2 als Architect-Übergabe deklariert, nicht
still; diese ADR trägt die Antwort.

## Entscheidung

Wir wählen: **Der Voll-Vorlauf der Stufe `full-smoke` fährt je Fall — im selben
Konsum-Lauf, seriell, unmittelbar vor der Fall-Färbe, ohne Narrow-Ausschluss; ein roter
je-Fall-Vorlauf liest als benannter Treiber-Befund dieses Falls statt den Lauf zu
brechen.** Vier Festlegungen:

**1. Der je-Fall-Zug — Stufe, nicht Narrow-Target.** Der Treiber entscheidet an der
`# verify:`-Stufe `full-smoke` (`mutate.sh`, Zweig `[ "$mode" = "full-smoke" ]`, ohne
Narrow-Bedingung): jeder Fall der Stufe fährt vor seiner Fall-Färbe seinen eigenen
Voll-Vorlauf in der Kopie. Der Narrow-Wächter-Zug von
[ADR-0120](0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md)
Festlegung 2 läuft unverändert daneben — zwei Züge, zwei Attributions-Ebenen: der
Voll-Vorlauf beweist den Vorbestand am Basis-Baum je Fall, der Narrow-Zug beweist die
Ziel-Stelle vor grün, nach rot (Fall 305: Narrow-Zug am benannten Wächter, 2,47 s).
Der Stufen-Satz von [ADR-0120](0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md)
— die Stufen-Vorläufe des Bestands tragen die Klasse — entfällt mit dem Wechsel; der
faule Zweig trägt nur noch die Stufen ohne den je-Fall-Zug (`smoke`, `ci-lint`,
`shell-lint`, `test-bats`, `test-go`) mit ihren Abbruch-Zügen aus
[ADR-0114](0114-mutations-gruen-vorlauf-je-driftfaecher.md) Festlegung 1 unverändert.

**2. Der rote je-Fall-Vorlauf liest als Treiber-Befund dieses Falls, nicht als Abbruch.**
Ein roter Voll-Vorlauf vor der Fall-Färbe schreibt der Fall-Zeile ein Urteil —
`BEFUND — Treiber: der Voll-Vorlauf 'make full-smoke' ist in der Kopie rot; der Fall ist
gegen seine Mutation NICHT gemessen` — und der Lauf fährt mit dem nächsten Fall weiter.
Der Abbruch-Zahn des faulen Zweigs („ein Worker bricht ab, wenn sein Vorlauf in SEINER
Kopie rot ist", Fall 192, Modus `test-go`) bleibt für die übrigen Stufen; die Stufe
`full-smoke` liest ihn um, weil genau die Satzlösung „ohne Urteil" der gemessene
Befund-Kontext der Klasse war. **Die fail-closed-Richtung trägt die Gegenstelle in
derselben Lieferung:** am Konsum bricht eine unlesbare Form fail-closed
([`MR-017`](../../../harness/conventions.md#mr-017--default-regel-für-emittierte-prüfbereiche-fail-closed)),
am Record liest der Treiber-Befund als `befund`-Form
([ADR-0107](0107-die-mutations-record-granularitaet-ist-je-fall.md); die Grund-Trennung
trägt der Konsum-Aufruf `--qualifikator infra`, Grenze am Sensor-Text), und über den
Nacht-Zyklus entzieht ein `BEFUND` den je-Fall-Rot-Stempel
([ADR-0116](0116-mutations-rot-stempel-je-fall.md) Festlegung 3) — die nächste Nacht
fährt den Fall wieder. Kein Weg liest still.

**3. Die Kosten und ihre Amortisation — gemessen, nicht behauptet.** Der je-Fall-Vorlauf
kostet **455,24 s je `full-smoke`-Fall** je Konsum-Lauf (Verifier-Messung, Fall 305).
Je Nacht-Vollsweep heißt die Serial-Rechnung 65 × 455,24 s ≈ **8,3 h**; die Wanduhr je
Shard-Spur hängt an der Shard-Zuteilung (Übergabe-Schätzung: +8–10 h je Spur; was der
Kurs wirklich trägt, misst `report_times`/`prerun.times` — die Zahlen dastehen als
Rechnung). Der Preis amortisiert über den Konsum der
[ADR-0116](0116-mutations-rot-stempel-je-fall.md) Festlegung 4: die Fall-Selektion
skippt je je-Fall-Rot-Stempel **und** je-Check-Key
(`mutate.yml`, Schritt „Fall-Selektion konsultieren") — die Stufe fährt je Nacht nur je
gedrifteter Prüfgegenstand, der Voll-Vorlauf reist mit dem Fall, nicht je Nacht über die
ganze Stufe. **Der Treiber-Burst ist der fail-closed-Rest:** entzieht ein Konsum-Lauf je
Befund den Stempel der betreffenden Tafeln, dreht jede betroffene Tafel einmal und die
nächste Nacht fährt die Stufe zur Gänze wieder — die fail-closed-Richtung
([`LH-QA-02`](../../../spec/lastenheft.md#lh-qa-02--reproduzierbarkeit)) fährt mehr, nie
weniger; wiederkehrende Burst-Klassen (die Runner-Last-Klasse bleibt am
Beobachtungs-Register `BEO-ALL/gruen-vorlauf-eines-mutate-workers-faellt-unter-runner-last`
geführt) sind der Re-Evaluierungs-Trigger 1.

**4. Die Reichweiten-Setzung steht nach dem Vollzug — der Anker trägt sie.** Der Code
trägt die Form gemergt (`8650398f`); der Kommentar-Block des Treibers
([`harness/tools/mutate.sh`](../../../harness/tools/mutate.sh), je-Fall-Zweig) und der
Sensor-Text
([`harness/sensors/mutate.md`](../../../harness/sensors/mutate.md) §CI-Branch) nennen
den Herkunfts-Anker `· seit slice-mutate-shard-vorlauf-serie-fuer-full-smoke-verifizierte`
(Herkunfts-Form je Baseline-Regelwerk `grundlagen-traceability.md` §Sensor 1 —
Anker-Paarung). Norm-Quelle dieser Reichweite ist **diese ADR**, nicht der
Code-Kommentar: die ADR legt der nachgelieferten Form die Festlegung gegen den
gemessenen Befund vor, der `seit`-Anker löst in einem Hop auf die Treiber-Fassung und
den Sensor-Text. Die Konsum-Kopplung (Vorläufe im selben `make mutate`-Aufruf statt
getrennter Job-Anordnung, Review INFO-1) steht je Sensor-Text §CI-Branch — sie ist
Verdrahtung der Festlegung 1, keine eigene.

## Verglichene Alternativen

| Option | Pro | Contra |
|---|---|---|
| A — nichts tun (Stufen-Satz der [ADR-0120](0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md) Festlegung 2: faule Stufen-Vorläufe tragen die Klasse) | kein Treiber-Zug, kleinste Laufzeit | gemessen: 54 von 85 Fällen „kein Ergebnis im Log" je Konsum-Runs `46511830430`/`46518597768` — der Vorlauf steht beim ersten Fall, ein Befund an einem späteren Abschnitt lässt den Satz ohne Urteil; jede Konsum-Nachlese liest Satz-frei statt je Fall |
| B — Vorlauf-Wiederholung je Shard-Job als getrennter Workflow-Schritt | Vorläufe außerhalb des Treibers, kein Treiber-Edit | die Konsum-Läufe tragen nicht ihre Vorläufe — die Attribution trennt von dem Lauf, der sie konsumiert; der Kotlin/Gradle-Konflikt liest an der Job-Anordnung statt am Fall, und der Treiber weiß nicht, dass sein Vorlauf wiederholt wurde |
| C — Narrow-Ausschluss über den Code (nur der Narrow-Zug am benannten Wächter, Fassung des Review MEDIUM-1) | kleinste je-Fall-Kosten, exakt die [ADR-0120](0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md) Reichweite | die Mehrheit der Stufe trägt ein `# expect:`-Namen und fährt ohne je-Fall-Stufen-Kontext — der Kotlin/Gradle-Abschnitt ist keine Ziel-Stelle eines Narrow-Zugs; die Satzlösung kehrt über die zurück, die Narrow tragen |
| D — je-Worker-Voll-Vorlauf je Shard-Job wiederholen (Stufe einmal je Worker) | Vorlauf-Preis je Shard statt je Fall | derselbe Befund wie A — ein Befund an einem späteren Abschnitt ließ den Rest des Worker-Satzes ohne Urteil; der Kotlin/Gradle-Konflikt trifft gerade den parallelen Worker |
| **E — je-Fall-Voll-Vorlauf im Konsum-Lauf, Treiber-Befund je Fall (gewählt)** | gemessen 455,24 s je Fall, Konsum 66/66 grün; je Fall sein Urteil am selben Lauf, der ihn konsumiert (Review INFO-1); der Befund liest namentlich, nicht satzweise | der Preis je Nacht-Spur (+8–10 h Serial-Rechnung ≈ 8,3 h); der Abbruch-Zahn liest an der Stufe um — die Gegenrichtung trägt Konsum-Bruch und Stempel-Entzug (Festlegung 2) |

## Konsequenzen

- Positiv: Die „BEFUND (kein Ergebnis im Log)"-Satz-Klasse entfällt am Treiber —
  gelesen je geheiltem Konsum 66/66 grün (`mutate-ergebnis.txt` auf
  `mutate/slice-mutate-shard-vorlauf-serie-fuer-full-smoke-verifizierte-de3d3e5d`,
  Shards 0–9 Exit 0); die Meldung liest danach nur, wenn ein Worker ohne Fall-Urteil
  endete (`missing_n`).
- Positiv: Die Attributions-Kette bleibt je Fall benennbar — der Voll-Vorlauf beweist
  den Vorbestand am Basis-Baum je Fall, der Narrow-Zug die Ziel-Stelle; ein
  Fall-Urteil liest von dem Lauf, der es trug.
- Negativ: Die Kosten je Nacht-Spur — 455,24 s je Fall, Serial-Rechnung ≈ 8,3 h über
  die Stufe; amortisiert über den je-Fall-Rot-Stempel-Konsum, fail-closed je
  Treiber-Burst (Festlegung 3). **Ein Wächter existiert nicht** für die Wanduhr-Klasse:
  der Fall-Kopf der Wächter 902/903 prüft den je-Fall-Zug, nicht den Konsum-Lauf-Kontext
  am CI; Träger ist der reale Konsum-Lauf und sein `mutate-ergebnis.txt` — dieselbe
  Grenze, die der Fall-Kopf benennt.
- Negativ: Der Abbruch-Zahn liest an der Stufe um (Festlegung 2); die übrigen Stufen
  tragen ihn unverändert (Fall 192 grün im 121er-Zug je Verify).
- Setzung nach dem Vollzug: der gemergte Stand (`8650398f`) trägt die Form; diese ADR
  ist die Nachgelieferte Reichweiten-Setzung — der `· seit`-Anker der Treiber-Fassung
  und des Sensor-Texts löst auf sie als Norm-Quelle (Festlegung 4).
- **Kein Eintrag im Adaptions-Block**, dieselbe Lesart wie
  [ADR-0120](0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md)
  (die Baseline kennt keinen Mutations-Treiber —
  `grep -rl 'make mutate' .harness/baseline/v7.0.0/regelwerk/ | wc -l` → 0;
  [`MR-000`](../../../harness/conventions.md#mr-000--baseline-aussage)).

## Fitness Function

| Tooling | Regel | Make-Target |
|---|---|---|
| bats, `test/mutate-driver.bats` | **Happy:** der Voll-Vorlauf der `full-smoke`-Stufe fährt JE FALL vor der Fall-Färbe (4 `make`-Züge über 2 Fälle, `prerun.times` je Fall) — der Fall trägt ein Narrow-`# expect:`-Namen und fährt trotzdem; **Negative:** ein roter je-Fall-Vorlauf liest als Treiber-Befund dieses Falls, ohne den Lauf zu brechen (der Fall trägt `BEFUND` statt ohne Ergebnis); der Abbruch-Zahn der übrigen Stufen bleibt — ein Worker BRICHT AB, wenn sein Vorlauf in SEINER Kopie rot ist (Fall 192, Modus `test-go`). **Boundary:** der Zweig entscheidet an der Stufe, nicht am Narrow-Target; der rot-Beleg steht am echten Treiber ([`AGENTS.md`](../../../AGENTS.md) §3.6) | `make test` (nicht in `make gates`) |
| Mutations-Fälle, `test/mutations/902-vorlauf-je-fall-stufe-inert.sh`, `test/mutations/903-treiber-befund-bricht-den-lauf.sh` | je-Fall-Form entzogen → rot; Treiber-Befund-Zweig bricht den Lauf statt je-Fall-Urteil → rot; Anlagen je [`MR-071`](../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand)/[`MR-090`](../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit) | [`make mutate`](../../../harness/sensors/mutate.md) (`MUTATE_CASES`) |
| Lücke — der Konsum-Lauf-Kontext am CI (das je-Fall-Urteil je Shard) | kein Wächter; Träger ist der reale Konsum-Lauf, belegt je `mutate-ergebnis.txt` des Konsum-Branch — Grenze im Fall-Kopf der Wächter benannt, kein stiller Grün-Pfad | — |

## Re-Evaluierungs-Trigger

Nicht permanent. Vier beobachtbare Bedingungen, jede einzeln auslösend:

1. **Die Runner-Last-Klasse kehrt über den je-Fall-Zug wieder** — ein roter je-Fall-Vorlauf
   aus Runner-Kontext (nicht aus dem Basis-Baum) liest als Fall-BEFUND und entzieht je
   Stempel; wiederkehrende Burst-Klassen (Register-Eintrag
   `BEO-ALL/gruen-vorlauf-eines-mutate-workers-faellt-unter-runner-last`) machen den
   je-Fall-Vorlauf zur Dauerlast der Nacht — dann ist die Attributions-Kette neu zu
   schneiden, im Extremfall per Folge-ADR mit `Supersedes ADR-0121`.
2. **Der je-Fall-Vorlauf dominiert den Konsum-Lauf der gezogenen Fälle**
   (`report_times`/`prerun.times` misst den Vorlauf-Anteil über der Fall-Arbeit) — dann
   ist der Vorlauf auf die Stufen-Modi zu wägen, Form des Trigger-3 von
   [ADR-0120](0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md).
3. **Die Konsum-Mechanik ändert sich** (Fall-Selektion, je-Variante-Satz der
   Prüf-Klasse `full-smoke` — [ADR-0113](0113-der-e2e-stempel-wird-je-variante-gestempelt.md)
   Festlegung 3, Stempel-Entzug) — dann ist die Amortisations-Form der Festlegung 3 neu
   zu zeigen, bevor der Treiber weiter fährt.
4. **Der emittierte Baum oder ein Adopter-Target bekommt die Mutations-Treiber-Form** —
   eigene Entscheidung einzeln entschieden
   ([ADR-0021](0021-verbrauchs-achse-je-rolle-ohne-quelle.md) Festlegung 5-Form).

## Offene Entscheidungen des Auftraggebers

- **Annahme dieser ADR** (Übergabe je Plan §6, offene Zeile — Review INFO-2): die
  Verbreiterung ist gemergt, die ADR trägt die Reichweiten-Setzung nach dem Vollzug.
  Empfehlung: annehmen — die Form ist messbar belegt (455,24 s je Fall, Konsum 66/66
  grün, Wächter je Richtung rot).
- Von der Annahme abhängig: die Stufen-Zuständigkeit des Abbruch-Zahns steht dann
  unveränderlich (§3.4) — eine Rückkehr zur Satz-Lesart trägt nur noch ein Teil-Supersede
  über Trigger 1.

## Geschichte

| Datum | Ereignis | Verweis |
|---|---|---|
| 2026-12-01 | Proposed | Übergabe-Artefakt des Architect-Zugs je
[`docs/plan/planning/done/slice-mutate-shard-vorlauf-serie-fuer-full-smoke-verifizierte.md`](../planning/done/slice-mutate-shard-vorlauf-serie-fuer-full-smoke-verifizierte.md)
§6 (offene Zeile, Review INFO-2); die Form trägt der gemergte Treiber-Heal seit
`8650398f`, diese ADR ist die Reichweiten-Setzung nach dem Vollzug — Teil-Supersede
nur des Stufen-Satzes, die Naht steht am Kopf |

Nach `Accepted` wird diese Datei **nicht mehr inhaltlich überschrieben**.
Spätere Korrekturen oder Schärfungen entstehen als neue ADR mit
`Supersedes ADR-0121` (Baseline-Regelwerk `modul-04-adrs.md`
§Hard Rule für Accepted-ADRs).
