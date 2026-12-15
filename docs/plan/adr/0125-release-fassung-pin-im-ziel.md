# ADR-0125: Die Release-Fassung bestimmt den Träger-Pin im Ziel

**Status:** Accepted

**Datum:** 2026-12-15

**Autor:** Codex (Architect)

**Bezug:** [ADR-0058](0058-traeger-per-fetch-aus-dem-gepinnten-release.md), [ADR-0059](0059-sha256sums-reisen-als-release-asset-der-emit-pin-traegt-nur-den-tag.md), [ADR-0063](0063-das-werkzeug-sagt-seine-fassung.md), [`LH-QA-02`](../../../spec/lastenheft.md#lh-qa-02--reproduzierbarkeit)

**Schärft:** —

**Supersedes:** [ADR-0063](0063-das-werkzeug-sagt-seine-fassung.md), Festlegung 1 zur Herkunft des übergebenen Tags sowie Festlegung 3 und Folgepflicht 5 zum Entkoppeln der Emission von der Fassungs-Injektion. Bei [ADR-0058](0058-traeger-per-fetch-aus-dem-gepinnten-release.md) Festlegung 2 ändert sich der Zeitpunkt der Kopplung für Dogfood-Pin und Vorlagen-Default: Der Release-Tag bestimmt den emittierten Pin beim Bau. Default und Dogfood-Pin folgen der Publikation in einem eigenen Commit. Die Text-Kopplung aus [ADR-0059](0059-sha256sums-reisen-als-release-asset-der-emit-pin-traegt-nur-den-tag.md) Folgepflicht 2 bindet den Vorlagen-Default an den veröffentlichten Dogfood-Pin.

**Regeln:** Baseline-Regelwerk `modul-04-adrs.md` §Ziel-Form: ADR (MADR).

## Kontext

Vor dem Schnitt von v0.12.0 stand der künftige Tag in der Zielvorlage. Das Repository pinnte den schon veröffentlichten Träger v0.11.0 samt dessen sechs Prüfsummen. `make traeger-pins-check TAG=v0.11.0` bestätigt diese Prüfsummen. Der Textvergleich schlug in diesem Zwischenstand fehl. Der Bootstrap ohne Release-Fassung verwies auf v0.12.0, dessen Tag und Release noch fehlten.

## Entscheidung

Der Release-Workflow übergibt den Git-Tag als `TRAEGER_VERSION`. Die injizierte Fassung bestimmt sowohl die Ausgabe von `--version` als auch den `TRAEGER_TAG` im erzeugten Träger-Fragment. Vor der Emission wird die Form eines v-Tags geprüft. Ein Build ohne Release-Fassung verwendet für den Träger im Ziel den gepinnten veröffentlichten Vorlagen-Default.

Makefile und Vorlagen-Default tragen denselben veröffentlichten Träger. Der Nachzug beider Tags und der sechs Dogfood-Prüfsummen folgt der Publikation. Die Prüfsummen stammen aus der veröffentlichten `SHA256SUMS`. Der Netzabruf im Ziel verifiziert das Asset gegen die `SHA256SUMS` des gepinnten Releases. [ADR-0059](0059-sha256sums-reisen-als-release-asset-der-emit-pin-traegt-nur-den-tag.md)

## Verglichene Alternativen

| Option | Pro | Contra |
|---|---|---|
| A — Tag der Vorlage von Hand vorziehen | Der Release-Build erhält die beabsichtigte Fassung. | Zwischen den Schnitten verweist ein Quell-Build auf ein fehlendes Asset. |
| B — In allen Builds den letzten veröffentlichten Tag verwenden | Der Tag ist sofort abrufbar. | Ein Ziel mit neuem Werkzeug kann auf einen Träger ohne dessen neue Unterkommandos zurückfallen. |
| **C — Release-Fassung für Release-Builds verwenden** | Der Release-Schnitt legt den Tag einmal fest. Quell-Builds nutzen den vorhandenen Träger. | Die Emission verarbeitet die schon injizierte Fassungsvariable. |

## Konsequenzen

- Der Release-Schnitt baut mit dem künftigen Tag und kann die Gates mit den gültigen Pins des Vorgängers fahren.
- Die Veröffentlichung enthält `SHA256SUMS` und ist der Bindepunkt für den nachfolgenden Pin-Commit.
- Ein Re-Lauf schreibt das tool-eigene Träger-Fragment aus der Fassung des verwendeten Werkzeugs neu.

## Fitness Function (falls maschinell prüfbar)

| Prüfung | Kriterium |
|---|---|
| `make test-go` | `TestBootstrapPinntDieInjizierteReleaseFassung` prüft das erzeugte Fragment für einen injizierten Tag und den Default ohne Injektion. Vor der Korrektur fiel der Fall mit injiziertem Tag rot. |
| `make test-bats BATS_TARGET=test/traeger-fetch.bats` | Der veröffentlichte Tag im Makefile und der Vorlagen-Default stimmen überein. Das Fragment führt allein den Tag als Release-Pin. |
| `make traeger-pins-check` | Alle sechs Dogfood-Pins stimmen mit dem veröffentlichten Manifest für ihren Tag überein. |

## Re-Evaluierungs-Trigger

Neu prüfen, sobald ein Veröffentlichungsweg Release-Binaries ohne injizierten Git-Tag ausliefert oder der veröffentlichte Träger für Quell-Builds auf anderem Weg bestimmt wird.

## Acceptance-Trigger

Ein unabhängiger Reviewer bestätigt die Kopplung der Release-Fassung und den Zeitpunkt des Pin-Nachzugs. Die Annahmezeile nennt den Bericht.

## Geschichte

| Datum | Ereignis | Verweis |
|---|---|---|
| 2026-12-15 | Proposed | Träger-Pin nach der Publikation von v0.12.0 |
| 2026-12-15 | Accepted | [Review-Bericht](../../reviews/2026-12-15-release-fassung-pin-adr-0125-review.md) |
