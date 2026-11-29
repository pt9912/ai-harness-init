# ADR-0120: Der Mutations-Grün-Vorlauf fährt die Basis-Suite einmal je Lauf — der Fall-Fächer ist der benannte Wächter (Teil-Supersede von [ADR-0114](0114-mutations-gruen-vorlauf-je-driftfaecher.md) Festlegung 1 und der Festlegung-5-Prämisse)

**Status:** Accepted

**Datum:** 2026-11-29

**Autor:** Architect (ai-harness-init-Team, pt9912)

**Revidiert (Teil-Supersede):** die Festlegung 1 von
[ADR-0114](0114-mutations-gruen-vorlauf-je-driftfaecher.md) — der Grün-Vorlauf
an den Drift-Fächern der Tafel, Vorzug über der unmutierten Kopie je Check der
Kante und Fall-Fächer post mutationem über dieselben Check-Züge — und den
ersten Satz der Festlegung 5 (die verengte Zusage in Tafel-Form) sowie die
erste Zeile ihrer Fitness-Function, die denselben Zustand misst. Die übrigen
Festlegungen von
[ADR-0114](0114-mutations-gruen-vorlauf-je-driftfaecher.md) bleiben
**Accepted** und unberührt — insbesondere der env-Auszug-Satz der Festlegung 2
(in Kraft und realisiert, [ADR-0119](0119-der-gruen-vorlauf-leack-slice-ist-geliefert-nicht-gegenstandslos.md)
Festlegung 1), der Fall-Sensor-Satz der Festlegung 3 und die
Anlagen-Lücke (Rest der Festlegung 5, Träger
[`MR-071`](../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand)/[`MR-090`](../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit))
und, teilsuperseded durch
[ADR-0116](0116-mutations-rot-stempel-je-fall.md), deren Stempel-Züge. Unberührt
bleiben die Festlegungen von
[ADR-0116](0116-mutations-rot-stempel-je-fall.md) (Schreiber-Kette,
Konsum-Selektion) und Setzungen von
[ADR-0111](0111-ci-stempel-eingecheckt-committed-je-check-keys.md)/[ADR-0035](0035-beleg-statt-lauf-und-die-bezugsmenge-des-schluessels.md).
§3.5 bindet die Revision: der Mutations-Treiber fährt nach diesem ADR
**weniger** je Fall — jede Grenz-Senkung ist diese ADR, kein Skript-Kommentar.

**Bezug:**
[`LH-QA-02`](../../../spec/lastenheft.md#lh-qa-02--reproduzierbarkeit)
(der Fall-Zug bleibt derselbe Wächter am selben Target — Attributions-Kraft
aus der Trägermenge je Fall, kein zweiter Maßstab),
[`LH-QA-01`](../../../spec/lastenheft.md#lh-qa-01--keine-halluzinierten-gates-f4-f5-f6)
(die Reichweite der Vorbestand-Zusage ist die Trägermenge, die sie misst —
Festlegung 3 nennt die Grenze als Lücke, nicht als Grün),
[ADR-0114](0114-mutations-gruen-vorlauf-je-driftfaecher.md) (die revidierte
ADR; Festlegung 3 trägt die Fall-Sensor-Form, aus der der Fall-Zug bleibt),
[ADR-0116](0116-mutations-rot-stempel-je-fall.md) (Festlegung 3 — kein
Stempel-Schreiber am Mutations-Zug; Festlegung 4 — der Fall-Sensor läuft
unbedingt, der Vorlauf bleibt kein Stempel-Konsument),
[ADR-0111](0111-ci-stempel-eingecheckt-committed-je-check-keys.md) Festlegung 5
(die Schreiber-Kette trägt weiter allein — kein Treiber-Zug schreibt Keys),
[ADR-0103](0103-mutations-records-nach-harness-stamp-mutate-und-die-hash-ausnahme.md)/[ADR-0107](0107-die-mutations-record-granularitaet-ist-je-fall.md)
(Beleg-Formen und Fall-Records — Chronik-Klassen, unverändert),
[`MR-017`](../../../harness/conventions.md#mr-017--default-regel-für-emittierte-prüfbereiche-fail-closed)
(rot im Basis-Zug bricht den Lauf vor der ersten Mutation),
[`AGENTS.md`](../../../AGENTS.md) §3.6 (die gemessene CI-Zahl — der Preis des
heutigen Vorlauf-Form-Zugs)

**Schärft:** — Prozess-ADR ohne Spec-Stratum, dieselbe Lesart wie
[ADR-0114](0114-mutations-gruen-vorlauf-je-driftfaecher.md): der
Mutations-Treiber trägt keinen Gate-Vertrag
([`harness/sensors/mutate.md`](../../../harness/sensors/mutate.md): kein
Gate); die Ordnungskante `record-gates: <checks>` bleibt unberührt, keine
Gate-Schwelle senkt sich — die Vorlauf-Zusicherung ist eine Messgrenze des
Sensors, ihre Neuschneidung ist diese ADR.

---

## Kontext

Der Treiber
([harness/tools/mutate.sh](../../../harness/tools/mutate.sh)) fährt heute den
Grün-Vorlauf faul je Worker und Modus in dessen Isolationskopie
(`worker_main`, Zeile 1776 ff.) und hebt den Go-Zug einmal vor dem Fork an
Kopie 1 (Zeile 2371 ff.) — je Zug die volle Suite (`make test-bats`, `make
test-go`), gemessen an zwei Probe-Läufen mit je einem Fall: 351 s und 352 s
je Fall (`report_times`, Fall 871/872; Fall-Arbeit gesamt 703 s für 2 Fälle),
der Nacht-Vollsweep 49m54s Wanduhr am 10-Shard-CI
([`AGENTS.md`](../../../AGENTS.md) §3.6). Der Vorlauf beweist je Fall: der
Baum war vor der Mutation grün — damit ist die Rot-Färbung nach der Mutation
der Fall-Mutation zurechenbar, nicht dem Vorbestand. Diese Attributions-Eigenschaft
ist aber eine Eigenschaft des **Basis-Baums**, aus dem alle Kopien isolieren —
die volle Suite je Worker und Modus neu zu fahren, wiederholt denselben Beweis
am selben Baum, je Worker bis zur Fall-Menge.

**Die Accepted-Form der [ADR-0114](0114-mutations-gruen-vorlauf-je-driftfaecher.md)
hält ihr Kostenversprechen an der Tafel-Granularität nicht.** Ihre Fall-Fächer
fahren post mutationem die Check-Züge, deren Tafel-Mengen die `# files:`-Ziele
des Falls tragen. Die Tafel des Checks `test`
([harness/tools/gates-keys.sh](../../../harness/tools/gates-keys.sh), `case
test`: internal/*.go, cmd/*.go, test/*, Makefile und die Vorlagen-Mengen) ist aber
gerade die Fläche, auf der die Fall-Ziele liegen — die Fall-Anlagen sind die
Wächter der Treib- und Emit-Quellen, das heißt Go-Quellen, Vorlagen-Dateien
und Makefile-Zeilen. Gemessen am Präfix-Abgleich der `# files:`-Zeilen gegen
die Tafel-Präfixe des Checks `test`:

```sh
total=0; hit=0; for f in test/mutations/*.sh; do total=$((total+1)); fl=$(sed -n 's/^# files: //p' "$f"); if printf '%s\n' "$fl" | grep -qE '^(Makefile|Dockerfile|go\.mod|internal/|cmd/|test/)'; then hit=$((hit+1)); fi; done; echo "Faelle=$total; treffen-die-test-Tafel=$hit"
# Faelle=856; treffen-die-test-Tafel=590
```

590 von 856 Fällen drehten den `test`-Tafel-Schlüssel — je Fall würde der
Fall-Fächer der [ADR-0114](0114-mutations-gruen-vorlauf-je-driftfaecher.md)
post mutationem volle `make test`-Züge fahren: dieselbe Fall-Tiefe wie heute,
nur ein Zug breiter benannt. Die versprochene Senkung („Fall-Läufe sinken von
Stunden auf Minuten") trägt an der Check-Granularität nicht für die dominante
Fall-Klasse. Die Konsum-Kennung `slice-mutate-vorlauf-je-driftfaecher-v1`
([ADR-0114](0114-mutations-gruen-vorlauf-je-driftfaecher.md) Festlegung 6) ist
nicht geplant — die Fächer-Ablösung der Festlegung 1 liegt nicht vor
([ADR-0119](0119-der-gruen-vorlauf-leack-slice-ist-geliefert-nicht-gegenstandslos.md)
Festlegung 1: „offen an ihr bleibt die Fächer-Ablösung der Festlegung 1"); der
Konsum-Zug kann darum die Form dieser ADR statt die der revidierten Festlegung
tragen.

**Vorlauf-Bedingung, nicht Umfang:** ein Wächter der Treiber-Suite steht rot
(`not ok 445` — `MUTATE_CASES` liest am inneren `greift_main`-Zug; CI auf
`main` seit der Einführung rot). Das ist dieselbe Befund-Klasse, die der
env-Auszug der ADR-0114-Festlegung 2 trug, an einem neuen Ort — seine Rücknahme
ist ein **vorgelagerter Zug** und Vorlauf-Bedingung der Implementierung dieser
Form, nicht ihr Gegenstand; die Messung an demselben Wächter trägt sie je
[`MR-090`](../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit).

## Entscheidung

Wir wählen: **Der Grün-Vorlauf spaltet in zwei Züge — ① die Basis-Suite einmal
je Vollauf/Teillauf an der ersten Isolationskopie (beide Stufen, fail-closed),
② der Fall-Fächer ist der benannte Wächter: die `# expect:`-Zeile des Falls,
vor der Mutation grün, nach ihr rot.** Fünf Festlegungen:

**1. Der Basis-Zug — einmal je Lauf, fail-closed.** Nach der
Umgebungs-Vorbedingung und den Isolationskopien, vor der ersten Mutation,
fährt der Treiber an der Kopie 1 die Basis-Suite — `make test-bats` und `make
test-go` ganz (Form des heutigen Go-Hochzugs vor dem Fork, generalisiert auf
beide Stufen). Rot dort bricht den Lauf **vor der ersten Mutation** — dieselbe
fail-closed-Richtung, die heute der je-Worker-Vorlauf trägt
([`MR-017`](../../../harness/conventions.md#mr-017--default-regel-für-emittierte-prüfbereiche-fail-closed)).
Der Beweis gilt über dem Basis-Baum, aus dem alle Kopien isolieren — die
Attribution an die einzelnen Fälle läuft transitiv, nicht je Fall gemessen.
Die faulen je-Worker je-Modus-Vorläufe entfallen mit dem Wechsel; der
Basis-Zug schreibt nichts (Festlegung 3).

**2. Der Fall-Zug — der benannte Wächter, vor grün, nach rot.** Je Fall fährt
der Zug den Wächter-Zug aus der `# expect:`-Zeile — das Narrow-Target (Bats
`-f` je Wächter-Namen bzw. je Datei, Go `-run`), nicht die Suite — über der
Fall-Kopie vor der Mutation (grün ist Zusage; rot dort bricht den Fall laut,
statt ihn der Mutation zuzurechnen) und nach der Mutation (rot erwartet;
Bedingungen 3–4 und Meldungs-Form von `run_case` unverändert, Form-Matched am
selben `# expect:`-Text). Einem Fall, dessen Modus kein Narrow-Target trägt
(`full-smoke`-Klasse), fährt der Zug den Check wie heute — die Stufen-Nahmen
des Bestands tragen (LP2 bleibt daemongebunden). Der Fall-Sensor bleibt
derselbe Test, den der Fall-Kopf benennt — die Attributions-Kraft der
je-Fall-Rot-Färbung trägt der Vorlauf-Grün-Zug an der Ziel-Stelle.

**3. Die Reichweite der Attributions-Zusage — benannte Grenze.** Der
Basis-Zug deckt den Vorbestand **je Lauf** (Baum-Ebene), der Wächter-Vorlauf
die Ziel-Stelle **je Fall**. Was zwischen beiden liegt — ein Fall, das an
einem *anderen* Zug des Treibers scheitert (Fixtur, Träger-Ablage der Kopie,
Umfeld-Befund) — misst kein Vorlauf mehr je Fall; der je-Fall-Beweis des
Heute-Zustands, der die volle Suite gegen alle diese Züge schloss, schrumpft
auf die Basis-Ebene. Das ist ein **akzeptiertes Negativ mit seinem Grund**:
dieselben Züge trägt der Treiber-Abbruch (Basis-Zug) und die
Fehlschlag-Formen der `run_case`-Bedingungen, und die je-Fall-Wiederholung
desselben Baum-Beweises war ihre teuerste Form. Die Anlagen-Lücke von
[ADR-0114](0114-mutations-gruen-vorlauf-je-driftfaecher.md) Festlegung 5
(Rest) — ein Fall-Skript, das außer seinen `# files:`-Zeilen schreibt — trägt
unverändert
[`MR-071`](../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand)/[`MR-090`](../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit),
kein Wächter hält sie.

**4. Kein Schreiber am Mutations-Zug; kein Umbau der Stempel-Kette.** Kein
Treiber-Zug schreibt je-Check-Keys oder E2E-Keys
([ADR-0111](0111-ci-stempel-eingecheckt-committed-je-check-keys.md)
Festlegung 5), kein Rück-Stempel
([ADR-0116](0116-mutations-rot-stempel-je-fall.md) Festlegung 3); der
Beleg-Slot
([ADR-0035](0035-beleg-statt-lauf-und-die-bezugsmenge-des-schluessels.md))
trägt wie er ist. Der env-Auszug an jedem inneren `make`-Zug — heute auch am
Wächter-Zug der Zeile `run_case` — bleibt Festlegung-2-Zusage der
[ADR-0114](0114-mutations-gruen-vorlauf-je-driftfaecher.md), in Kraft, die
Leack-Rücknahme (Kontext) ist ihre Vorlauf-Bedingung.

**5. Keine Dopplung mit dem ADR-0116-Konsum — zwei Hebel, keine Deckung.** Der
Konsum-Selektor des Nacht-Vollsweeps
([ADR-0116](0116-mutations-rot-stempel-je-fall.md) Festlegung 4) lässt den
Beweis bei Unchanged-Inhalt **ganz weg** — die Fahrt entfällt; der
Vorlauf-Formzug senkt den Beweis-Preis der Fälle, die **fahren**. Keiner
ersetzt den anderen, keiner braucht den anderen: der Konsum braucht denselben
Vorlauf an den Fällen, die er fährt, und der Fall-Sensor läuft weiter
unbedingt am Lauf selbst. Der Basis-Zug amortisiert über beide Hebel — er
kostet einmal je gezogenem Lauf, nicht je Fall.

**Konsum-Skizze, Kennung `slice-mutate-vorlauf-je-driftfaecher-v1`** (die
Kennung von ADR-0114 Festlegung 6 bleibt — eine Kennung ist Adresse, nicht
Beschreibung; kein `seit`-Anker hängt an ihr, ein Umbau wäre frei und trägt
nichts). Drei Liefer-Punkte, eine Schicht (Harness-Mechanik): (a) der
Treiber-Zug — Basis-Zug einmal je Lauf (beide Stufen, vor dem Fork), Fall-Zug
Narrow (Wächter-Paar), lazy Vorläufe entfallen, env-Auszug je Zug; (b) die
Wächter — Mutations-Fälle je
[`MR-071`](../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand)/[`MR-090`](../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit):
der Basis-Zug fällt still weg (kein Abbruch vor der ersten Mutation) → rot;
der Wächter-Vorlauf-Zug fällt still weg → rot (eine Rothe aus dem Vorbestand
würde der Fall-Mutation zugeschrieben); (c) die README-Zelle
[`make mutate`](../../../harness/sensors/mutate.md) nennt die zwei Züge und
den Wächter-Granularität-Zug — die gemessenen Kurse trägt `report_times`.

## Verglichene Alternativen

| Option | Pro | Contra |
|---|---|---|
| A — nichts tun (Vorlauf voll, faul je Worker und Modus) | der je-Worker-Beweis über die ganze Suite, keine Zusatz-Form | gemessen 351/352 s je Fall (Probe-Läufe, Fälle 871/872), 49m54s Nacht-Vollsweep ([`AGENTS.md`](../../../AGENTS.md) §3.6); der Beweis wiederholt denselben Baum-Beweis je Worker |
| B — die Accepted-ADR-0114-Fächer-Form fahren (Konsum wie gesetzt) | derselbe Satzerzeuger wie der Fast-Pfad, kein neuer Mechanismus | gemessen 590/856 Fälle drehen die `test`-Tafel — der Fall-Fächer fährt je Fall volle Check-Züge post mutationem, dieselbe Fall-Tiefe wie heute (Kontext); das Kostenversprechen der Festlegung 1 trägt an der Tafel-Granularität nicht |
| C — mehr Shards | Wanduhr am 10-Shard-CI | keine Totalarbeit-Ersparnis — je Shard dieselbe Fall-Tiefe, die CI-Ressource wächst je Shard; der Fall-Zug am Host bleibt |
| D — Treiber-Migration nach Go (Treiber-Subprozess-Arbeit identisch) | einheitliche Sprache, besser testbar | die Subprozess-Arbeit (Suite, Kopien, Warteschlange) ist identisch — kein Hebel auf dem gemessenen Kurs; Migrations-Risiko an 856 Fall-Anlagen und der Meldungs-Form |
| **E — Basis-Suite einmal je Lauf, Fall-Fächer am benannten Wächter (gewählt)** | der Fall-Zug misst das `# expect:`-Target — Sekunden; der Vorbestand wird einmal je Lauf gemessen statt je Worker je Modus widerholt; die Attributions-Kraft trägt am selben Wächter | ein Fall am Umfeld-Zug außerhalb Basis + Wächter hat keinen je-Fall-Suite-Beweis (Festlegung 3); der Basis-Zug kostet einmal je gezogenem Lauf (~6 min kalt) |

## Konsequenzen

- Positiv: Der Fall-Zug sinkt von Suite-Tiefe auf Target-Tiefe — Rechnung:
  351/352 s je Fall → Sekunden je Fall (Kopie ~0,2 s + Wächter-Zug), kalt
  ~50 min → ~6–8 min Wanduhr je Vollsweep-Lauf (Basis-Suite dominiert). Was
  der Kurs wirklich trägt, misst `report_times` — die Zahlen dastehen als
  Rechnung, nicht als Zusage.
- Positiv: Die Attributions-Kraft bleibt — derselbe Wächter-Zug, der nach der
  Mutation rot fährt, war vor ihr grün gesehen (Fall-Zug), und der Baum, aus
  dem die Kopie isoliert, war grün gesehen (Basis-Zug, einmal je Lauf).
- Negativ: Die je-Fall-Suite-Beweise schrumpfen auf Basis-Ebene; der Rest
  steht in Festlegung 3 mit seinem Träger — akzeptiertes Negativ, kein stilles
  Grün.
- Negativ: Der Basis-Zug kostet einmal je gezogenem Lauf — bei Einzel-Fall
  Selektionen (Teilläufe mit einem Fall) ist er die Dominante; der Preis bezahlt
  den Beweis, den heute der je-Worker-Vorlauf trägt, einmal statt wiederholt.
- Folgepflicht (Festlegung 5 = Konsum-Skizze): die Wächter-Fälle (b-1), (b-2)
  und die README-Zelle — im Konsum-Zug, nicht hier.
- **Kein Eintrag im Adaptions-Block**, dieselbe Lesart wie
  [ADR-0114](0114-mutations-gruen-vorlauf-je-driftfaecher.md) (die Baseline
  kennt keinen Mutations-Treiber — `grep -rl 'make mutate'
  .harness/baseline/v7.0.0/regelwerk/ | wc -l` → 0;
  [`MR-000`](../../../harness/conventions.md#mr-000--baseline-aussage)).

## Fitness Function

| Tooling | Regel | Make-Target |
|---|---|---|
| bats, `test/mutate-driver.bats` (hermetisch über `--wurzel`-Fixture) | **Happy:** der Basis-Zug fährt einmal je Lauf — ein roter Baum bricht vor der ersten Mutation (kein Fall-Urteil); je Fall fährt der Wächter-Zug das `# expect:`-Target — vor grün, nach rot, Meldungs-Form am selben Text. **Negative:** der Basis-Zug fällt still weg (kein Abbruch, Fälle fahren) → rot; der Wächter-Vorlauf-Zug fällt still weg → rot (Form-Zeile 844-Fassung); je Fall fährt der Zug die Suite statt des Targets → rot (der Fall-Zug bleibt an Target-Tiefe gebunden). **Boundary:** der env-Auszug an jedem inneren Zug (Fall-849-Klasse, [`MR-090`](../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit)); ein Fall ohne Narrow-Target fährt den Check wie heute. Der **rot-Beleg** steht am Konsum-Zug (b) — am realen Treiber gebrochen, nicht an einer Fixture-Fassung ([`AGENTS.md`](../../../AGENTS.md) §3.6) | `make test` (nicht in `make gates`) |
| Mutations-Fälle, `test/mutations/` (zwei, (b-1)/(b-2)) | der Basis-Zug fällt still → rot; der Wächter-Vorlauf fällt still → rot; Anlagen je [`MR-071`](../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand)/[`MR-090`](../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit) | [`make mutate`](../../../harness/sensors/mutate.md) (`MUTATE_CASES`) |

## Re-Evaluierungs-Trigger

Nicht permanent. Vier beobachtbare Bedingungen, jede einzeln auslösend:

1. **Die Tafel-Mengen des Satzerzeugers verfeinern sich** (feinere Schlüssel
   je Bats-Datei je Go-Paket — Form der ADR-0108-Tafeln) — dann ist die
   Fächer-Form der [ADR-0114](0114-mutations-gruen-vorlauf-je-driftfaecher.md)
   an der feineren Granularität neu zu wägen (im Extremfall Teil-Supersede
   zurück über diese ADR; Form je
   [ADR-0116](0116-mutations-rot-stempel-je-fall.md)).
2. **Ein Fall-Befund lässt sich keinem der beiden Träger zurechnen** (Basis-Zug
   oder Fall-Wächter — beobachtbar am `report_times`-Kurs und der
   Meldungs-Form) — dann ist die Reichweite der Festlegung 3 neu zu schneiden,
   im Extremfall per Folge-ADR mit `Supersedes ADR-0120`.
3. **Der Basis-Zug dominiert den Konsum-Lauf des
   ADR-0116-Selektors** (`report_times` misst den Basis-Anteil über der
   Fall-Arbeit der gezogenen Fälle) — dann ist der Basis-Zug auf die Stufen
   der gezogenen Fälle zu wägen (Vorauswahl je Modus, der
   [`MR-017`](../../../harness/conventions.md#mr-017--default-regel-für-emittierte-prüfbereiche-fail-closed)-Richtung
   folgend).
4. **Der emittierte Baum oder ein Adopter-Target bekommt die
   Mutations-Treiber-Form** — eigene Entscheidung einzeln entschieden
   ([ADR-0021](0021-verbrauchs-achse-je-rolle-ohne-quelle.md) Festlegung 5-Form).

## Geschichte

| Datum | Ereignis | Verweis |
|---|---|---|
| 2026-11-29 | Proposed | Übergabe-Artefakt des Architect-Zugs zum Auftraggeber-Entwurf (*„Vorlauf-Split — Basis-Suite einmal je Vollauf/Teillauf, je Fall nur der genannte Wächter"*); die Rechnung bestätigt, die Form trägt als Teil-Supersede der ADR-0114-Festlegung 1 — der Auftragsentwurf sprach die Accepted-ADR-0114 nicht; der Umfang dieser Revidiert-Form ist die Naht |

Nach `Accepted` wird diese Datei **nicht mehr inhaltlich überschrieben**.
Spätere Korrekturen oder Schärfungen entstehen als neue ADR mit
`Supersedes ADR-0120` (Baseline-Regelwerk `modul-04-adrs.md`
§Hard Rule für Accepted-ADRs).
