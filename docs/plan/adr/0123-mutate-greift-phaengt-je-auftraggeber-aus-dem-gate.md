# ADR-0123: mutate-greift paengt je Auftraggeber-Beschluss aus dem Gate

**Status:** Proposed
**Datum:** 2026-12-02
**Supersedes:** — (Teil-Supersede: [`ADR-0108`](0108-stempel-synthese-je-check-pruefgegenstand.md) Festlegungen insofern, als die Kante `record-gates:` den Check `mutate-greift` ab dem Beschluss nicht mehr führt; die je-Check-Synthese selbst bleibt.)
**Bezug:** [`LH-QA-01`](../../../spec/lastenheft.md#lh-qa-01--keine-halluzinierten-gates-f4-f5-f6), [`ADR-0116`](0116-mutations-rot-stempel-je-fall.md), [`ADR-0122`](0122-die-22-befund-faelle-der-mutations-kasse-ruhen-je-anlagen-kopf.md)

## Kontext

Der Auftraggeber ordnete am 2026-12-01 und erneut am 2026-12-02 an, die Mutations-Maschine aus dem laufenden Gate zu nehmen („bitte mutate aus dem gate nehmen"); Begründung je Meldung: der Pflegeaufwand der Mutations-Kasse hat den Fortschritt des Repos tagelang überstiegen, und die CI-`mutate`-Nacht-Läufe sowie der Gate-Check `mutate-greift` erscheinen ihm als rote Dauerkante ohne produktiven Ertrag.

Die Kante ([`ADR-0108`](0108-stempel-synthese-je-check-pruefgegenstand.md)) liest ihre Prüfsätze je `record-gates:`-Prerequisites-Zeile des `Makefile`; `mutate-greift` steht dort als einer der 13 Checks. `make mutate` (Night-Workflow) ist kein Gate.

## Entscheidung

1. `mutate-greift` verlässt die Gate-Kante (`record-gates:`) — je Kante 12 Checks. Der Check selbst bleibt als Werkzeug-Ziel (`make mutate-greift`) je Bestand.
2. `make mutate` (Night-Workflow, kein Gate) bleibt je Bestand; der Carveout je [`ADR-0122`](0122-die-22-befund-faelle-der-mutations-kasse-ruhen-je-anlagen-kopf.md) bleibt unverändert.
3. Die Fall-Anlagen (`test/mutations/`) und der Treiber bleiben je Bestand; nichts wird gelöscht. Der Anker [`MR-071`](../../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md) wird nicht berührt — die Anlage-Messung verliert ihren Gates-Laufort, nicht ihre Form.

## Konsequenzen

- Der Mutations-Sensor verliert seinen Gate-Laufort: `make gates` meldet 12 Checks statt 13; die je-check-key-Fassung erzeugt keinen `gates-passed-mutate-greift.key` mehr.
- `mutate-greift` ist kein regelmäßig gefahrener Sensor mehr — seine Zähne veralten still je Quellbestand-Änderung, bis ihn ein Lauf anstößt. Das ist der akzeptierte Preis des Beschlusses: die Wache „jeder sed-Anker greift" schweigt, bis jemand das Werkzeug fährt.
- Die 35 Befund-Fälle-Kasse ruht je [`ADR-0122`](0122-die-22-befund-faelle-der-mutations-kasse-ruhen-je-anlagen-kopf.md); die Kasse der nicht-geDeckten Restfälle je Night-Konsum bleibt je Bestand (fail-closed — je Nacht fährt, was nicht gedeckt ist).

## Alternativen

- **mutate-greift je Kasse, mutate.yml gestrichen** — abgelehnt: der Auftraggeber nannte die Maschine, nicht nur den Night-Job.
- **Alles löschen (Fall-Anlagen, Treiber)** — abgelehnt: verlöre je Fall den Rot-Beleg (§3.6) und [`MR-071`](../../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md).

## Trigger

Der Gate-Wiedereinstieg ist fällig, wenn die Heilungs-Kasse je [`ADR-0122`](0122-die-22-befund-faelle-der-mutations-kasse-ruhen-je-anlagen-kopf.md) ihren Folge-Slice geschlossen hat (`slice-narrow-erstlauf-waechter-zug-und-e2e-ziel-zug-klassen-heilung`) und die Fall-Kasse wieder Stempel trägt — dann zieht ein Folge-ADR `mutate-greift` zurück je Kante.

## Fitness

Kein automatischer Wächter hält die Nicht-Zugehörigkeit: `make gates` liest je kante() die Prerequisites dynamisch; der Bestand trägt die Senkung als ADR und die Zeilenform der Kante (12 Checks). Träger ist diese ADR.
