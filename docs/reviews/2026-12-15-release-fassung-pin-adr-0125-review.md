# Review-Report: Release-Fassung und Träger-Pin im Ziel — 2026-12-15

**Review-Art:** Design · **Gegenstand:** ADR-0125 im Status `Proposed` und Arbeitsbaum über `67970cde`

**Skill:** [`.harness/skills/reviewer.md`](../../.harness/skills/reviewer.md) 2.3.0 · **Modell:** GPT-6 (Codex) · **Datum:** 2026-12-15

> **Zitier-Form.** Die Kennung bezeichnet Artefakte des Planning-Lifecycle. Baseline-Stellen stehen als Tag, Pfad und Abschnitt im Bericht.

**Eingangs-Kontext**

- [ADR-0125](../plan/adr/0125-release-fassung-pin-im-ziel.md), [ADR-0063](../plan/adr/0063-das-werkzeug-sagt-seine-fassung.md), [ADR-0058](../plan/adr/0058-traeger-per-fetch-aus-dem-gepinnten-release.md) und [ADR-0059](../plan/adr/0059-sha256sums-reisen-als-release-asset-der-emit-pin-traegt-nur-den-tag.md)
- [Release-Prozedur](../user/releasing.md), [`LH-QA-02`](../../spec/lastenheft.md#lh-qa-02--reproduzierbarkeit) und [`AGENTS.md`](../../AGENTS.md) §3.4 und §3.6
- `v7.1.0` · `regelwerk/modul-04-adrs.md` §Hard Rule für Accepted-ADRs

## Findings

Keine offenen Befunde.

## Negativbefunde

| Bereich | Ergebnis |
|---|---|
| Ablösung der bisherigen Kopplung | Geprüft, ohne Befund. ADR-0125 benennt die berührten Teile aus ADR-0063 und begrenzt die Änderung in ADR-0058 auf den Zeitpunkt für Dogfood-Pin und Vorlagen-Default. Der ADR-Index führt die Entscheidung als `Proposed`. |
| Release-Bau und Emission | Geprüft, ohne Befund. Git-Tag, `--version` und emittierter Tag verwenden dieselbe Fassungsvariable. Der Bau ohne Release-Fassung emittiert den veröffentlichten Vorlagen-Default. Die Abnahme des real gebauten Release-Assets bleibt ein eigener Prüfschritt vor der Veröffentlichung. |
| Zeitpunkt und Prüfsummen | Geprüft, ohne Befund. Die Release-Prozedur zieht den Dogfood-Tag, die sechs Prüfsummen und den Vorlagen-Default nach der Veröffentlichung gemeinsam nach. Das Ziel prüft sein Asset gegen das Manifest desselben Releases. Alle elf Fälle von `make test-bats BATS_TARGET=test/traeger-fetch.bats` sind grün. |

## Summary

| Kategorie | Anzahl |
|---|---|
| HIGH | 0 |
| MEDIUM | 0 |
| LOW | 0 |
| INFO | 0 |

**Finding-Klassen dieses Laufs:** keine

## Verdikt

**Merge-blockierend:** nein. Die erneute Review-Runde bestätigt die Kopplung der Release-Fassung und den Zeitpunkt des Pin-Nachzugs. Der Acceptance-Trigger von ADR-0125 ist erfüllt.
