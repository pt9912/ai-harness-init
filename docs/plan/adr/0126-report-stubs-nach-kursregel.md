# ADR-0126: Report-Stubs folgen der Kursregel für bleibende Verweise

**Status:** Accepted

**Datum:** 2026-12-15

**Autor:** Codex (Architect)

**Bezug:** [ADR-0033](0033-wellen-archivierung-als-unterkommando.md), [ADR-0061](0061-review-report-bekommt-beim-archivieren-einen-stub.md), [`LH-FA-09`](../../../spec/lastenheft.md#lh-fa-09--regelwerk-emittieren)

**Supersedes:** [ADR-0061](0061-review-report-bekommt-beim-archivieren-einen-stub.md) hinsichtlich Stub-Auswahl und Vorlagen-Herkunft für Baselines ab v7.2.0.

**Regeln:** Baseline-Regelwerk v7.2.0 · `regelwerk/modul-06-roadmap.md` §Wellen-Closure-Prozedur, Schritt 4.

## Kontext

Seit Kurs v7.2.0 schreibt die Kursregel einen Report-Stub bei einem nach der Archivierung verbleibenden Dateiverweis vor. Die Kursvorlage steht im Baseline-Bundle unter `templates/docs/reviews/archive-stub-report.template.md`. Die bisherige Lieferung erzeugt Stubs für sämtliche archivierten Reports und legt im Ziel die eigene Vorlage und [MR-072](../../../harness/conventions.md#mr-072) ab.

## Entscheidung

1. Bei Baselines ab v7.2.0 entscheidet ein Markdown-Link aus einer verbleibenden, versionierten Datei über den Stub. Die Archivmenge der Welle ist als Verweisquelle ausgeschlossen. Links müssen auf den Report-Pfad im selben Repository auflösen. Die Auswahl schützt den Dateipfad. Die Vorlage trägt keine Abschnittsüberschriften.
2. Jeder Report liegt mit seinem Volltext im ZIP. Der Lauf prüft das ZIP vor der Kürzung oder Löschung. Ein Report mit verbleibendem Link bekommt den Stub am bisherigen Pfad. Die übrigen Reports werden aus dem Arbeitsbaum entfernt. Die Inhaltsänderungen landen gemeinsam im zweiten Commit. Ein Report außerhalb des Git-Index sperrt vor dem ersten Move.
3. Vorschau und Schreibpfad verwenden dieselbe Auswahl und die Report-Stub-Vorlage aus der adoptierten Baseline. Die Vorlage ist bei einem ausgewählten Stub Voraussetzung vor dem Schreibzugriff. Repositories mit Baselines vor v7.2.0 behalten ihre bestehende Adopter-Vorlage und Stub-Auswahl.
4. Ein frischer Bootstrap ab v7.2.0 bezieht die Report-Stub-Vorlage aus dem Baseline-Bundle. Die eigene Vorlage und [MR-072](../../../harness/conventions.md#mr-072) entfallen aus der Standardemission.

## Verglichene Alternativen

| Option | Folge |
|---|---|
| Pauschale Stubs weiterführen | Die Standardlieferung bräuchte weiterhin eine Abweichung zur Kursregel. |
| Bedingte Auswahl mit Kursvorlage | Die Standardlieferung folgt Modul 6. Externe Links auf die Report-Dateien bleiben erreichbar. |

## Fitness Function

| Prüfung | Kriterium |
|---|---|
| `make test-go` | `TestArchiveWelleEchtBehaeltNurReportsMitBleibendemLink` misst die Dateien im Arbeitsbaum und im ZIP nach einem echten Git-Lauf. |
| `make test-bats BATS_TARGET=test/archiv-stub-vorlagen.bats` | Die Kursvorlage liegt im vendorten Satz. |

## Acceptance-Trigger

Ein unabhängiger Reviewer bestätigt die Übereinstimmung von Kursregel, Auswahl, Vorlagenauflösung und Standardemission. Die Annahmezeile nennt den Bericht.

## Geschichte

| Datum | Ereignis | Verweis |
|---|---|---|
| 2026-12-15 | Proposed | Kurs-Release v7.2.0 |
| 2026-12-15 | Accepted | [Review-Bericht](../../reviews/2026-12-15-report-stubs-adr-0126-review.md) |
