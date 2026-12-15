# Review-Report: Re-Baseline v7.1.0 und ADR-0124 — 2026-12-15

**Review-Art:** Design · **Gegenstand:** ADR-0124 im Status `Proposed` und `eb38da3e..b0e6bce1`

**Skill:** [`.harness/skills/reviewer.md`](../../.harness/skills/reviewer.md) @ `b0e6bce1` mit Baseline-Verweis auf v7.1.0 · **Modell:** GPT-6 (Codex) · **Datum:** 2026-12-15

> **Zitier-Form.** Die Kennung bezeichnet Artefakte des Planning-Lifecycle. Baseline-Stellen stehen als Tag, Pfad und Abschnitt im Bericht. Die Commit-Range hält den geprüften Stand fest.

**Eingangs-Kontext**

- [ADR-0124](../plan/adr/0124-reine-linknachzuege-in-accepted-adrs.md), [ADR-0042](../plan/adr/0042-verweis-nachzug-im-eingefrorenen-artefakt.md) und [ADR-0040](../plan/adr/0040-accept-uebergang-nennt-den-beleg-seines-triggers.md)
- [ADR-0061](../plan/adr/0061-review-report-bekommt-beim-archivieren-einen-stub.md), [`LH-QA-01`](../../spec/lastenheft.md#lh-qa-01--keine-halluzinierten-gates-f4-f5-f6) und [`AGENTS.md`](../../AGENTS.md) §3.3–3.6
- `v7.1.0` · `regelwerk/modul-04-adrs.md` §Nachzug ist keine Überschreibung

## Findings

Keine Befunde.

## Negativbefunde

| Bereich | Ergebnis |
|---|---|
| Abgrenzung zur Lifecycle-Regel | Geprüft, ohne Befund. ADR-0124 erlaubt den manuell geprüften Linknachzug. Die Pfadausschlüsse der Lifecycle-Werkzeuge und die Vorabprüfung nach Festlegung 5 von ADR-0042 gelten weiter. |
| Linkziel und ADR-Index | Geprüft, ohne Befund. `cmp` bestätigt die Bitgleichheit der verlinkten Vorlage in beiden Endständen. Der Index nennt ADR-0061 als `Accepted`. `make docs-check-host` meldet null Befunde. |
| Commit-Range | Geprüft, ohne Befund. `make adr-immutable RANGE=eb38da3e..b0e6bce1` meldet mit dem gepinnten Host-Binary für `doc-immutable` null Befunde. Die Range enthält den bytegleichen Move `eee89655` und den Linknachzug `b0e6bce1`. |
| Grenzen des Wächters | Geprüft, ohne Befund. Im separaten Klon meldet der Wächter `core-drift-vcs` für ADR-0061, wenn die Range nach dem Move beginnt, `follow-renames` ausgeschaltet ist, der normalisierte Kern geändert wird oder der Link einen anderen Anker erhält. |

## Summary

| Kategorie | Anzahl |
|---|---|
| HIGH | 0 |
| MEDIUM | 0 |
| LOW | 0 |
| INFO | 0 |

**Finding-Klassen dieses Laufs:** keine

## Verdikt

**Merge-blockierend:** nein. Die erneute Review-Runde bestätigt die Abgrenzung zur Lifecycle-Regel und den Nachweis über beide Commits. Der Acceptance-Trigger von ADR-0124 ist erfüllt.
