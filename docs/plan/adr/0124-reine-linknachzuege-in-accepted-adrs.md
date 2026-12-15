# ADR-0124: Reine Linknachzüge in Accepted-ADRs sind zulässig

**Status:** Accepted

**Datum:** 2026-12-15

**Autor:** Codex (Architect)

**Bezug:** [ADR-0042](0042-verweis-nachzug-im-eingefrorenen-artefakt.md), [ADR-0061](0061-review-report-bekommt-beim-archivieren-einen-stub.md), [ADR-0101](0101-die-baseline-verweis-form-in-adrs.md), [`LH-QA-01`](../../../spec/lastenheft.md#lh-qa-01--keine-halluzinierten-gates-f4-f5-f6)

**Schärft:** —

**Supersedes:** [ADR-0042](0042-verweis-nachzug-im-eingefrorenen-artefakt.md) Festlegung 2 und die darauf bezogene Aussage in Festlegung 1, soweit sie einen reinen Nachzug der Referenzadresse in angenommenen ADRs ausschließen. Die dateibezogenen Bestandsentscheidungen aus [ADR-0027](0027-tote-adresse-in-eingefrorener-adr.md) und [ADR-0030](0030-eingefrorene-adresse-auf-den-planning-lifecycle.md) gelten für die dort bezeichneten Referenzen bis zu deren gesonderter Prüfung.

**Regeln:** Baseline-Regelwerk `modul-04-adrs.md` §Nachzug ist keine Überschreibung.

## Kontext

Festlegung 2 der [ADR-0042](0042-verweis-nachzug-im-eingefrorenen-artefakt.md) schützt in angenommenen ADRs auch die Linkadresse. Beim probeweisen Tausch der Baseline auf v7.1.0 meldet das Doku-Gate nach dem Nachzug der übrigen beanstandeten Verweise noch den Link in [ADR-0061](0061-review-report-bekommt-beim-archivieren-einen-stub.md) Festlegung 2. Die referenzierte Slice-Stub-Vorlage ist zwischen v7.0.0 und v7.1.0 bytegleich, gemessen mit `cmp` über den vendorten Stand und das gegen die veröffentlichte Prüfsumme verifizierte Release-ZIP. In einer temporären Kopie meldet der `vcs`-Lauf des gepinnten d-check für die Änderung allein dieser Linkadresse `core-drift-vcs`. Der Auftraggeber hat die repo-eigene Sonderregel für reine Linknachzüge zur Ablösung gestellt.

## Entscheidung

Bei einer `Accepted`-ADR darf das Ziel eines vorhandenen Markdown-Links nachgezogen werden, wenn der neue Verweis dasselbe Artefakt und gegebenenfalls denselben Abschnitt bezeichnet. Der sichtbare Linktext, der übrige Kern und die Entscheidung bleiben gleich. Eine andere Quelle, eine andere Passage oder eine inhaltliche Korrektur erfordert eine Folge-ADR mit `Supersedes`. Historische Messstand-Zitate behalten ihren Bezug zum zitierten Stand. Neue lebende Baseline-Verweise verwenden weiterhin die Kennungsform aus [ADR-0101](0101-die-baseline-verweis-form-in-adrs.md).

Der `vcs`-Block in [`.d-check.yml`](../../../.d-check.yml) setzt `follow-renames: true`. Das gepinnte d-check setzt damit die Ziele einer eindeutig erkannten Umbenennung mit identischem Git-Blob gleich. Der Anker bleibt Teil des Vergleichs. Der Baseline-Wechsel verwendet für die Referenz aus [ADR-0061](0061-review-report-bekommt-beim-archivieren-einen-stub.md) den Bytevergleich der Zieldatei als Identitätsbeleg. Die Linkprüfung bleibt für diese Stelle aktiv. Bestehende Referenzausnahmen werden einzeln geprüft, wenn ihre jeweilige Adresse nachgezogen wird.

Diese Entscheidung trägt den manuell geprüften Linknachzug. Die automatisierten Lifecycle-Moves und ihre ADR-Ausschlüsse folgen weiter [ADR-0042](0042-verweis-nachzug-im-eingefrorenen-artefakt.md) Festlegungen 2 und 5. Der Wächter erkennt den bytegleichen Umbenennungsschritt und kann dessen Zuordnung bei einer späteren Inhaltsänderung am Zielpfad weiterführen. Ob die referenzierte Aussage in der Endfassung gleich bleibt, prüft der Lauf, der den Link nachzieht. Beim Übergang auf v7.1.0 trägt der Vergleich der Zielvorlage in beiden Endständen diesen Nachweis.

## Verglichene Alternativen

| Option | Pro | Contra |
|---|---|---|
| A — Bisherige Regel beibehalten | Der vorhandene Wächter schützt den Kern bytegenau. | Jede neue tote Adresse benötigt eine Einzelfalllösung. |
| B — Ein neues `ignore-refs`-Paar für ADR-0061 | Der Baseline-Wechsel benötigt keine Erweiterung der Kernprüfung. | Der Link bleibt tot und fällt aus der Linkprüfung. |
| **C — Nachgewiesen reine Linkänderung zulassen** | Der Link bleibt benutzbar. Inhaltliche Änderungen bleiben am Kern prüfbar. | Der Kernwächter muss die zulässige Änderung präzise erkennen. |

## Konsequenzen

- Der Architect zieht nach Annahme die Formulierung in `AGENTS.md` §3.4 nach.
- Die Implementierung aktiviert die Umbenennungserkennung vor dem ersten Linknachzug. Die Baseline wird zuerst bytegleich verschoben und in einem Folgecommit aktualisiert.
- Die Commit-Range für `make adr-immutable` beginnt vor dem Move und endet beim Linknachzug oder danach. `STAGED=1` sieht nur den Schritt vom aktuellen `HEAD` zum Index. Sobald der Move ein eigener Commit ist, verlangt die Prüfung des Linknachzugs die gesamte Range.

## Fitness Function (falls maschinell prüfbar)

| Prüfung | Abnahmekriterium |
|---|---|
| `make adr-immutable` | Die Range über Move und Linknachzug in ADR-0061 wird zugelassen. Geänderter Linktext, Drift im normalisierten ADR-Kern und ein Linkwechsel auf eine gleichzeitig verschobene und inhaltlich veränderte Datei ergeben jeweils einen Befund. Statuszeile und Geschichte folgen ihren bestehenden Regeln. |
| `make docs-check-host` | Der nachgezogene Link löst im neuen Baum auf. Fehlt sein Ziel erneut, meldet der Lauf den Link. |

Die Gegenprobe in einer temporären Kopie nutzt den echten Link aus [ADR-0061](0061-review-report-bekommt-beim-archivieren-einen-stub.md). Mit `follow-renames` ist der bytegleiche Nachzug im Index und über eine Commit-Range grün. Ohne den Schalter, mit geändertem Linktext und mit einer beim Move veränderten Zieldatei meldet der Wächter jeweils `core-drift-vcs`. Die Probe nutzt für `doc-immutable` das gepinnte d-check-Binary am Host.

## Acceptance-Trigger

Ein unabhängiger Reviewer bestätigt die Abgrenzung zur bestehenden Lifecycle-Regel und den Nachweis über die tatsächliche Commit-Range. Die Annahmezeile verweist auf seinen Bericht.

## Re-Evaluierungs-Trigger

Neu prüfen, sobald der erste Fall auftritt, in dem dieselbe Zielstelle nach einem Ortswechsel inhaltlich fortgeschrieben wurde und die Identität daher mit dem vereinbarten Nachweis offenbleibt.

## Geschichte

| Datum | Ereignis | Verweis |
|---|---|---|
| 2026-12-15 | Proposed | Auftraggeber-Entscheidung zur Ablösung der Sonderregel beim Wechsel auf v7.1.0 |
| 2026-12-15 | Accepted | Auftraggeber-Entscheidung. Der Acceptance-Trigger ist durch den [unabhängigen Review-Bericht](../../reviews/2026-12-15-rebaseline-v7-1-0-adr-0124-review.md) erfüllt. |
