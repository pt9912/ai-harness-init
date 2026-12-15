# Review-Report zu bedingten Report-Stubs — 2026-12-15

**Review-Art:** Design · **Gegenstand:** ADR-0126 im Status `Proposed` und Arbeitsbaum über `07125513`

**Skill:** [`.harness/skills/reviewer.md`](../../.harness/skills/reviewer.md) 2.3.0 · **Modell:** GPT-6 (Codex) · **Datum:** 2026-12-15

> **Zitier-Form.** Die Kennung bezeichnet Artefakte des Planning-Lifecycle. Baseline-Stellen stehen als Tag, Pfad und Abschnitt im Bericht.

**Eingangs-Kontext**

- [ADR-0126](../plan/adr/0126-report-stubs-nach-kursregel.md), [ADR-0061](../plan/adr/0061-review-report-bekommt-beim-archivieren-einen-stub.md), [ADR-0033](../plan/adr/0033-wellen-archivierung-als-unterkommando.md) und [ADR-0040](../plan/adr/0040-accept-uebergang-nennt-den-beleg-seines-triggers.md)
- [`LH-FA-09`](../../spec/lastenheft.md#lh-fa-09--regelwerk-emittieren), [`AGENTS.md`](../../AGENTS.md) §3.3, §3.4 und §3.6
- `v7.2.0` · `regelwerk/modul-06-roadmap.md` §Wellen-Closure-Prozedur Schritt 4 sowie die dort verlinkte Kursvorlage unter `templates/docs/reviews/archive-stub-report.template.md`

## Findings

Keine offenen Befunde.

| Geprüfter Befund | Ausgang |
|---|---|
| Ignorierte Reports sind außerhalb des Git-Index. Die ursprüngliche Fassung konnte einen solchen Volltext beim Archivieren aus dem Arbeitsbaum entfernen. Der Git-Rückweg erfasst ihn dabei nicht. | Behoben. Die Auswahl verlangt vor dem Move für jeden eingesammelten Report einen Index-Eintrag. Der nachgefahrene Prozessfall mit einem ignorierten Report liefert die Index-Diagnose, belässt den Volltext bytegleich und erzeugt weder einen Commit noch einen Archivordner. |
| Der eingebundene CommonMark-Parser trägt einen eigenen Lizenzhinweis. | Behoben. Die Host-Binary-Ausgabe von `--licenses` enthält den vollständigen [Goldmark-Lizenztext](../../cmd/ai-harness-init/goldmark.LICENSE), bytegleich mit der Lizenz im gepinnten Go-Modul. |

## Negativbefunde

| Bereich | Ergebnis |
|---|---|
| Auswahl und Vorlagen-Herkunft | Geprüft, ohne offenen Befund. In einem isolierten Git-Repo mit dem echten Baseline-Baum v7.2.0 erhält ein über Markdown-Referenzsyntax verlinkter Report einen Stub. Ein Codebeispiel lässt den anderen Report allein im Archiv. Vorschau und Vollzug zählen jeweils zwei Reports und einen Stub. |
| Sicherung und Staging | Geprüft, ohne offenen Befund. Beide ZIP-Einträge stimmen bytegenau mit den ursprünglichen Volltexten überein. Die Kürzung und Löschung werden im zweiten Commit erfasst. Der Git-Arbeitsbaum ist anschließend sauber. Der Stub enthält Slice-Kennung und Slice-Abschlussdatum aus dem archivierten Bestand. |
| Rückwärtskompatibilität | Geprüft, ohne offenen Befund. Der Prozesslauf mit Baseline v7.1.0 und der aus v0.12.0 gelesenen lokalen Vorlage erzeugt beide bisherigen Stubs. |
| Standardlieferung | Geprüft, ohne offenen Befund. Ein frischer Go-Bootstrap holt die veröffentlichte Baseline v7.2.0. Das Ziel bestätigt 58 Dateien mit `make baseline-verify`. Die Kursvorlage liegt nur im Baseline-Baum. Die eigene Report-Stub-Vorlage und der Adaptions-Eintrag fehlen im frischen Ziel. |
| ADR und Nachzug | Geprüft, ohne offenen Befund. [ADR-0126](../plan/adr/0126-report-stubs-nach-kursregel.md) löst die Stub-Auswahl und Vorlagen-Herkunft für v7.2.0 ab. Der Baseline-Move und das Einspielen des neuen Bundle-Inhalts liegen in getrennten Commits. Die zusätzliche Zeile der Slice-Stub-Vorlage betrifft die neue Report-Regel. Die in [ADR-0061](../plan/adr/0061-review-report-bekommt-beim-archivieren-einen-stub.md) zitierte Slice-Stub-Form ist unverändert. |

## Summary

| Kategorie | Offene Befunde |
|---|---|
| HIGH | 0 |
| MEDIUM | 0 |
| LOW | 0 |
| INFO | 0 |

## Verdikt

**Merge-blockierend:** nein. Die Nachprüfung bestätigt Kursregel, Auswahl, Vorlagenauflösung und Standardemission. Der Acceptance-Trigger von [ADR-0126](../plan/adr/0126-report-stubs-nach-kursregel.md) ist erfüllt.
