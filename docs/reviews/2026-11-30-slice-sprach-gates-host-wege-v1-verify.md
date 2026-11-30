# Verifikations-Bericht: slice-sprach-gates-host-wege-v1 — 2026-11-30 (Rolle Verifier)

Zweig-Tip `0878fd4f` (Arbeitsbaum `/Development/ai-harness-init-sprach-gates`),
gemergter Stand `26d35f34`/main, je-Check-Keys `0e558f80`. Fassung je
Closure-Auftrag; die tragenden Messungen stammen aus dem Verifikations-Lauf,
der Voll-Lauf des `full-smoke` wurde je Stempel gelesen und nicht wiederholt.

## Verdikt je DoD-Punkt (§2 des Plans)

- **LP1 (full-smoke ohne Daemon vollgrün) — bestätigt.** Stempel-gebunden:
  sieben `full-smoke-passed`-Keys (je Variante je Sprache) stehen auf main,
  je [`ADR-0113`](../../docs/plan/adr/0113-der-e2e-stempel-wird-je-variante-gestempelt.md)
  Festlegung 4. Kein eigener Voll-Lauf wiederholt (Stunden-Kosten) — Grenze
  benannt, nicht verdeckt.
- **LP2 (Entlassung der `full-smoke`-Spur aus der Daemon-Vorbedingung) —
  Mechanismus bestätigt, Färbungs-Lauf ohne gültiges Ergebnis.**
  - Mechanismus: die Liste `daemon_gebundene_modi` ist leer
    (`harness/tools/mutate.sh:2539`); die Daemon-Wache läuft frisch ok (1/1).
    Rot-Beleg selbst gefahren: die Liste auf `full-smoke` zurückgesetzt → die
    Wache färbt rot; exakt zurückgesetzt, Baum clean.
  - Färbung: alle **vier CI-Mutations-Zweige des Slices** fielen an der
    **Infrastruktur-Fallklasse** — kein Fall der Menge färbte je in einem
    gültigen Lauf. Das LP2-Häkchen wird **nicht** gesetzt; der Ausgang trägt
    den Folge-Slice `slice-mutations-full-smoke-faerbe-lauf` (je Plan §6).
  - Zahl-Drift: der Plan sagt **63** `full-smoke`-Fälle, der Bestand trägt
    **65** (`grep -rl 'verify: full-smoke' test/mutations | wc -l` → 65) —
    im Plan-Wortlaut korrigiert (Closure-Commit).
- **LP3 (Beleg-Marker misst den ausgeführten Rezept-Zweig) — bestätigt am
  Code:** `harness/tools/full-smoke.sh:3597–3616` und `:3646–3653` — die
  Marker messen das Echo des gelaufenen Rezept-Zweigs; ein Rezept, das
  nicht läuft, echo'd nicht. Der Rot-Beleg der Fall-Anlagen (Fall 622 et al.)
  hängt am selben ungültigen Treiber-Lauf wie LP2 — benannt, nicht verdeckt.
- **Gates — bestätigt je Stempel** `0878fd4f` (Gates-Keys je Verifikation:
  Exit 0, Teildrift comment-claims/shell-lint/test/docs-check-host/
  mutate-greift frisch, Rest gedeckt je
  [`ADR-0108`](../../docs/plan/adr/0108-stempel-synthese-je-check-pruefgegenstand.md)
  Festlegung 3) und `0e558f80` (je-Check-Keys des Gates-Endlaufs).
- **Review — bestätigt.**
  [docs/reviews/2026-11-29-slice-sprach-gates-host-wege-v1.md](2026-11-29-slice-sprach-gates-host-wege-v1.md):
  0 HIGH, 1 MEDIUM (F-1 — je Verifikation nachgezogen; Verdikt nicht
  merge-blockierend), 4 LOW, 1 INFO (F-6 → Register je Closure).
- **Doku-Update — bestätigt** je drei Stellen des F-1-Nachzugs
  (`Makefile:327–334`, `harness/sensors/mutate.md` §Umgebungs-Vorbedingung,
  `harness/sensors/full-smoke.md`); die Rest-Mention `harness/sensors/mutate.md:76`
  ist als korrekt geurteilt — die Sperre ist mechanisch angedrahtet, der
  Zustand trägt die Vorbedingungs-Sektion einen Hop daneben.
- **Closure-Punkte (§7, Register, Risiko-Ausgänge, drei Paarungen,
  `git mv` done/) — ausstehend zustandsrichtig:** der Abschluss ist
  Planner-Arbeit ([`AGENTS.md`](../../AGENTS.md) §3.10), kein
  Verifier-Gegenstand.

## Plan-vs-Code

| Plan-Stelle | Code-/Bestand-Zugehörigkeit | Abweichung |
|---|---|---|
| LP2 „63 `full-smoke`-Fälle" | Bestand 65 Fälle (`# verify: full-smoke`) | Zahl-Drift, im Closure-Commit korrigiert (63→65) |
| §1 Ausschluss „tool-generiertes `a-check.mk` des Modul-Roots" | in den Lieferstand gezogen (Entscheidung je Auftraggeber, 2026-11-29); Plan §1 folgt je `0b2f5105` | geplante Grenze geändert — Plan vor Code, kein stiller Wegfall |
| §3 `daemon_gebundene_modi` | `harness/tools/mutate.sh:2539` leer je LP2 | keine |

## Offene Punkte für Planner

- **LP2-Färbung** →
  [`slice-mutations-full-smoke-faerbe-lauf`](../../docs/plan/planning/in-progress/slice-mutations-full-smoke-faerbe-lauf.md)
  (in `next/`, Übernimmt je §1): die CI-Mutations-Zweige des Nachzugs laufen
  über den Carrier-Vorabzug aus
  [`slice-mutations-vorabzug-carrier-30s`](../../docs/plan/planning/done/slice-mutations-vorabzug-carrier-30s.md)
  (`53a125c4`) und tragen damit gültige je-Fall-Rot-Stempel. Ein lokaler
  Vollauf (`MUTATE_FORCE=1`) und eine CI-Push-Aktion sind kein Teil der
  Closure.
- Die vier CI-Mutations-Zweige des Slices sind nach der Ablage-Regel von
  [`harness/sensors/mutate.md`](../../harness/sensors/mutate.md) §CI-Branch
  geräumt; die Closure führt keine Fern-Aktion.

## Gesamtverdikt

**LP1, LP3, Gates, Review, Doku-Update bestätigt; LP2 offen mit Adresse**
(Mechanismus bestätigt, Färbung aus gültigen Läufen ausstehend). Kein
Verifikations-Befund bleibt unbenannt; die Infrastruktur-Fallklasse trägt
den Lerneintrag der Closure (§7).
