# Review-Report: slice-mutations-auswahl-verify-klasse — 2026-11-30

**Review-Art:** Code — gegen Plan (`slice-mutations-auswahl-verify-klasse`, liegt
unter `in-progress/` am Prüfstand) + Konventionen + Hard Rules.

**Gegenstand:** Range `981e039b..21646ac0` (ein Liefer-Zug LP1+LP2+LP3 mit zwei
Amends zu Doku-Link-Berichtigungen je docs-check-Befund), Arbeitsbaum
`ai-harness-init-verifyklasse`, Zweig `slice-mutations-auswahl-verify-klasse`.

**Skill:** `.harness/skills/reviewer.md` @ 2.3.0 · **Modell:** GLM (Claude Agent
SDK, Typ `reviewer`) · **Datum:** 2026-11-30

**Eingangs-Kontext:**

- `slice-mutations-auswahl-verify-klasse` (Slice-Plan, `in-progress/`, Claim
  `7e55e8ea`/`03881189`/`981e039b`)
- ADR-0116 (je-Fall-Rot-Stempel), ADR-0109, MR-014, MR-017, MR-090, MR-071
- LH-QA-01, LH-QA-02
- `AGENTS.md` §3 (Hard Rules), Reviewer-Skill 2.3.0

## Findings

| ID | Kategorie | Befund | Quelle | Pfad | Verifizierbar | Klasse |
|---|---|---|---|---|---|---|
| F-1 | HIGH | Ein Teilaustausch im Kopf-Kommentar hat den Satzanfang der BASIS-Definition weggenommen: die Zeile liest `ohne `KLASSE=` bleibt die Diff-Form voreingestellt.: der Commit, der docs/plan/planning/in-progress/<kennung>.md` — „BASIS ist der Claim-Commit“ fehlt, das Junk-Pünktchen `voreingestellt.:` fügt den Rest der alten Zeile an den neuen Satz. Kein Gate fängt den Kommentar-Text. | Hard Rule `AGENTS.md` §3.7 (Kommentar-Klassen) | harness/tools/mutate-auswahl.sh · „voreingestellt.: der Commit, der“ (Nr. 24) | nein — kein Sensor liest den Satzbau (docs-check prüft Verweise, nicht Prosa) | Teilersetzung lässt Satzanfang weg — Kommentar bricht mitten im Satz |
| F-2 | INFO | Die Grenz-Zusage der `adresse_lesen`-Prosa gilt ohne Ausnahme („eine Kennung, die zufällig `--klasse-` enthält, liest weiter als Kennung“); die Formen-Sonde kippt das Urteil, wenn der Suffix-Anteil eine *bekannte* Stufe ist: `urteil slice-x--klasse-full-smoke` liest Klassen-Form (Exit 0, Klassen-Menge), nicht Kennung. Bestand trägt keine Doppelbindestrich-Kennung; die Namens-Form schließt `--` nicht aus. | Maintainability (Skill: Zugehörigkeit statt Grenze — Grenz-Sonde) | harness/tools/mutate-auswahl.sh · „liest weiter als Kennung“ (Nr. 126) | nein — kein Sensor fährt die Formen-Sonde; Träger ist dieser Review | Grenz-Zusage einer Adress-Regel über breit ohne Ausnahme |
| F-3 | LOW | Plan LP2/§3 sagt, die `mutate-branch`-Schritte „reichen `KLASSE=` an die Auswahl durch“; geliefert ist der Adress-Kanal (die Stufe reist im Push-Ref, `adresse_lesen` löst ihn auf) — die `KLASSE=`-Umgebung reist über die CI-Grenze nicht. Commit und Sensor-Text dokumentieren den gelieferten Kanal; der Plan-Text benennt einen anderen Mechanismus für denselben Vertrag. | Maintainability (Plan-Text gegen Lieferung) | Slice-Plan LP2/§3 gegenüber harness/tools/mutate-auswahl.sh `adresse_lesen` | ja — Plan-Text gegen den Diff | Plan-Zusage nennt anderen Durchgriffs-Kanal als die Lieferung |

## Negativbefunde

| Bereich | Ergebnis |
|---|---|
| §1-Ausschluss der Geschwister-Züge (Konsum unangetastet) | geprüft, ohne Befund — `git diff --stat 981e039b..21646ac0` zeigt genau 3 Dateien (mutate-auswahl.sh, mutate.md-Sensor, mutate-auswahl.bats); `harness/tools/mutate.sh` unberührt, `faelle_ueber`/`zuteilen` ohne Änderung, je-Fall-Rot-Stempelpfad nicht berührt |
| MR-014 (kein Workflow-Edit) | geprüft, ohne Befund — keine Workflow-Datei im Diff; der Ref ist der Kanal, der Konsum liest das Header-Feld (Test 6 hält die schlichte Kennung) |
| MR-090-Grenze in der Doku | geprüft, ohne Befund — `harness/sensors/mutate.md` §CI-Branch trägt die Grenze ausdrücklich („hat **keinen Anspruchs-Anker** über der Menge“, „nur im Anspruchs-Kontext zu nennen“); keine Prosa liest die Klassen-Form als Anspruchs-Anker und keine schildert die leere-Menge-Behandlung als Lauf-Erlaubnis |
| Rot-Quellen-Gleichheit | geprüft, ohne Befund — alle sechs Wachen an der committed Quelle der Range (Kopie des Prüfstands 21646ac0) je einmal rot geführt unter eigener Mutations-Probe: Selektion entfernt (Wachen 1+4), Stufen-Gate neutralisiert (Wache 2, 2b: nur Wache 2), leere-Menge-Abbruch neutralisiert (Wache 3), Klassen-Zweig der Adresse neutralisiert (Wache 4), zweifache-Bestimmung-Abbruch neutralisiert (Wache 5), Header mit Klassen-Anhang (Wache 6); Basis ohne Mutation 6/6 grün, Suite 32/32 grün; keine uncommitteten Tool-Edits im Prüfstand (nur die vier Gate-Stempel-Keys) |
| Fail-closed (MR-017) | geprüft, ohne Befund — unbekannte Stufe Exit 2, leere Ergebnis-Menge Exit 2, zweifache Bestimmung Exit 2; kein „kein Lauf noetig“ und kein vakuum-gruen über einer Klasse (Wachen 2, 3, 5) |

## Lauf-Belege (Kommandos)

- `bats test/mutate-auswahl.bats` am Prüfstand 21646ac0 → 32/32 ok.
- `git diff 981e039b..21646ac0` (voller Diff gelesen); `git diff 981e039b..21646ac0 --stat -- harness/tools/mutate.sh` → leer.
- Sechs Mutations-Proben in Kopie `/tmp/review-vk/kopie` (je Probe `git checkout --` zurück, Basis-Lauf 6/6 ok): alle sechs Wachen rot; m2b präzisiert, dass nur Wache 2 am Stufen-Gate hängt.
- Formen-Sonde für F-2: `urteil slice-x--klasse-full-smoke` ohne und mit `KLASSE=full-smoke` → Klassen-Lesart beidseitig.
- Bestand-Check: keine Slice-Kennung mit Doppelbindestrich in `open/` `next/` `in-progress/`.

## Summary

| Kategorie | Anzahl |
|---|---|
| HIGH | 1 |
| MEDIUM | 0 |
| LOW | 1 |
| INFO | 1 |

**Finding-Klassen dieses Laufs:** Teilersetzung lässt Satzanfang weg — Kommentar bricht mitten im Satz · Grenz-Zusage einer Adress-Regel über breit ohne Ausnahme · Plan-Zusage nennt anderen Durchgriffs-Kanal als die Lieferung

## Verdikt

**Merge-blockierend:** ja — F-1 (HIGH: Kommentar-Bruch durch Teilersetzung im
Script-Kopf, `harness/tools/mutate-auswahl.sh:24`). Der Liefer-Zug selbst ist
fachlich belastbar: alle sechs Wachen binden an der realen Quelle, der Konsum
bleibt unberührt, die MR-090-Grenze trägt der Sensor-Text.

**Übergabe:** Findings gehen an den Implementer; die Finding-Klassen gehen
zusätzlich in die Slice-Closure §7 und von dort in den Zähler. F-3 liegt in
Plan-Prosa — Rückkante Review → Plan. DoD-/Spec-Konformität prüft der Verifier
separat.
