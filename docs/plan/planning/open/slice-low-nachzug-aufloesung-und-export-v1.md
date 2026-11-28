# Slice low-nachzug-aufloesung-und-export-v1: Zwei LOW-Befunde des Reviews zu rules-pointer-emission-v1

**Lifecycle:** Der Zustand dieses Slice ist das Verzeichnis, in dem diese
Datei liegt — eines von `open/`, `next/`, `in-progress/`, `done/`. Er
wechselt nur durch `git mv`, siehe
Baseline-Regelwerk `modul-05-planning-harness.md` §Lifecycle als State Machine.

**Welle:** ohne Welle — die Closure-Bedingung (DoD + Lerneintrag) ist keine weitere Bedingung, die eine Welle trüge.

**Bezug:** [`LH-QA-01`](../../../../spec/lastenheft.md#lh-qa-01--keine-halluzinierten-gates-f4-f5-f6) (eine Zusage misst, was sie sagt), [`ADR-0109`](../../adr/0109-gates-lauefer-docker-los-image-weg-opt-in.md) (Gates docker-los, Stufe am Host), [`MR-035`](../../../../harness/conventions.md#mr-035--der-automatische-claude-kontext-trägt-eine-benannte-geschlossene-modul-auswahl) (Ursprung des emittierten Kontext-Baums).

**Berührte Spec-Stellen:** `—` — die `.claude/rules/`-Pointer-Emission ist Werkzeug-Ebene ([MR-035](../../../../harness/conventions.md#mr-035--der-automatische-claude-kontext-trägt-eine-benannte-geschlossene-modul-auswahl), Geltungsbereich); der Slice berichtigt die Form Zusage↔Messung einer Stufe und einen Export-Schnitt, kein Spec-Zielelement.

**Verantwortlich:** —

**Autor:** pt9912 (Rolle Planner). **Datum:** 2026-11-28.

---

## 1. Ziel und Abgrenzung

**Ziel:** Die zwei LOW-Befunde des Reviews zu `slice-rules-pointer-emission-v1` (`docs/reviews/2026-11-28-slice-rules-pointer-emission-v1.md`, F-3/F-4 — im Ermessen des Implementers offen geblieben) lösen. F-3: die full-smoke-Stufe sagt „je auf ihre Quelle aufgeloest" und misst nur den `readlink`-Wert gegen die erwartete Zeichenkette — der Slice bringt Zusage und Messung an derselben Stelle in Einklang, je Ist beim Antritt: entweder die Erreichbarkeit der drei Quellen im Ziel messen oder die OK-Zeile/Stufen-Deklaration auf eine Form-Zusage berichtigen, die nichts zusagt, was der Lauf nicht misst. F-4: `RulesPaths` (`internal/emit/rules.go`, „fuer Tests/Inspektion") ist exportiert ohne Konsumenten — der Slice gibt ihm einen Konsumenten oder zieht den Export zurück.

**Ausdrücklich NICHT in diesem Slice** — je Punkt mit Begründung:

- **Kein Umfang am Emit-Verhalten** (Anlage, Zielpfad-Formen, Bestands-Behandlung je exaktem Namen): Schicht-Abgrenzung — die Emission ist abgenommen und je realer Probe bestätigt; der Slice rührt nur den Export-Schnitt (F-4) und die Stufen-Messform (F-3).
- **Keine Erweiterung der Stufe über die drei Pointer hinaus** (weitere Prüfgegenstände, zusätzliche Stufen): der Befund gilt der Form Zusage↔Messung an derselben Stelle, nicht der Stufen-Menge.

**ADR-Bedarf:** keiner vorgesehen — beide Befunde sind Korrekturen an bestehender Form, keine Schwellen-Senkung und keine neue Gate-Setzung.

## 2. Definition of Done

- [ ] F-3 behoben: Zusage und Messung der Pointer-Stufe sagen dasselbe. Ist „Erreichbarkeit gemessen": ein Ziel-Baum mit fehlender Quelle (`harness/README.md` im Ziel) fällt die Stufe rot an der benannten Ursache — Rot-Beleg je Handprobe an einer Kopie. Ist „Form berichtigt": die OK-Zeile/Stufen-Deklaration zusagt nichts, was der Lauf nicht misst (Zielpfad-Form statt Auflösung).
- [ ] F-4 behoben: `RulesPaths` trägt einen Konsumenten (Produkt oder Test) oder der Export ist entfallen; der Kommentar über der Stelle beschreibt den Zustand, nicht einen absenten Verbraucher ([`AGENTS.md`](../../../../AGENTS.md) §3.7).
- [ ] `make gates` grün.

## 3. Plan (vor Code)

| Datei / Komponente | Änderungs-Art | Begründung |
|---|---|---|
| `harness/tools/full-smoke.sh` | update | F-3: Erreichbarkeits-Prüfung der drei Quelldateien je Ziel oder berichtigte Zusage-Form derselben Stelle |
| `internal/emit/rules.go` | update | F-4: Export entfallen oder Konsument benannt |
| `internal/emit/rules_test.go` | update | je Ansatz: Happy/Negative-Fälle für den neuen Messzustand — Rot-Beleg je Mutations-Hinweis (§3.6) |

## 4. Trigger

**Start** (`next` → `in-progress`): Planner plant ein; kein Blocker — beide Stellen sind Bestand und lösen netzlos.

**Rückführungen — vorab benennen:**

- `in-progress` → `next` (zu groß, zurück zur Zerlegung): der Umfang wächst über die zwei Befunde hinaus — etwa weitere Stufen-Formberichtigungen oder ein zweiter Export-Schnitt.
- `in-progress` → `open` (blockiert, Carveout?): die Erreichbarkeits-Prüfung braucht eine Mess-Stelle, die der Stufen-Mechanismus nicht trägt (etwa ein zweiter Emit-Lauf im Ziel) — dann zurück zum Schnitt mit Carveout-Frage.

## 5. Closure-Trigger

Beide DoD-Punkte je Rot-Beleg bestätigt, Review-Report unter `docs/reviews/`, Closure-Notiz §7 mit Lerneintrag, je Risiko aus §6 ein Ausgang, drei Paarungen — Repo ohne Wellen-Betrieb: die Slice-Closure trägt sie selbst.

## 6. Risiken und offene Punkte

- **Die Erreichbarkeits-Prüfung macht die Stufe abhängig von Ziel-Inhalt, den der Lauf nicht anlegt** (`harness/README.md` im Ziel). — **Ausgang:** entfallen: alle drei Zielorte sind je gebootstrapptem Ziel Emissions-Pflicht (AGENTS-Template, `harness/README.md`-Emission, Baseline-Fetch je `internal/fetch/baseline.go`); ein Ziel ohne sie bricht ohnehin.
- **Ein Export-Rückzug (F-4) bricht einen unbekannten Verbraucher.** — **Ausgang:** entfallen: `RulesPaths` hat zum Planungsstand keinen Konsumenten im Baum (Bestand beim Antritt an `grep` nachgemessen und in der Closure nachgetragen).

## 7. Closure-Notiz

*(leer — fällt bei Closure.)*

## 8. Sub-Area-Prüfungen und Modus-Begründung

**Vorgelagert — Sub-Area-Wahl prüfen:**

- `internal/emit` — Konventionen-Dichte hoch (Generator-Klasse je [`ADR-0005`](../../adr/0005-ziel-repo-distribution.md) in Code-Kommentaren, Träger-Tests je `*_test.go`); Phase-Reife 4; Evidenz-/Diskrepanz-Risiko gering. ✓
- `test/` (Stufen-Mechanik `harness/tools/full-smoke.sh`) — Konventionen-Dichte hoch (Stufen-Deklarationen als Muster, Teilmessung-Form je §3.6); Phase-Reife 4; Evidenz-Risiko gering. ✓

**Vorgelagert — offene Beobachtungen sichten:** keine Treffer — die zwei Befund-Klassen des Reviews („Auflösungs-Zusage misst die Zielzeichenkette, nicht die Erreichbarkeit der Quelle"; „Exportierter Pfad-Lieferant ohne Konsumenten") stehen in keinem [`BEO-`](../observations/) Eintrag (Sichtung `docs/plan/planning/observations/`, gemergter Stand); sie tragen hier mit der Slice-Kennung eine Adresse statt einer Register-Zeile. [`BEO-ALL/tag-tragende-adresse-ueberlebt-den-baseline-tausch-nicht`](../observations/BEO-ALL/tag-tragende-adresse-ueberlebt-den-baseline-tausch-nicht/) (geplant) berührt den Tag-Kontext der Stufe weiter — zitiert statt neu benannt.

**Modus-Begründungsblock:** alle berührten Sub-Areas GF — Emission und Stufen-Mechanik sind Bestand mit hoher Konventionen-Dichte; keine BF- oder Hybrid-Sub-Area berührt.
