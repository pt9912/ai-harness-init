# Review-Report: slice-wave-kennungs-mechanik-v1 — 2026-11-29

**Review-Art:** Code-Review — gegen Plan + ADR-0117/ADR-0118 + MR-057/MR-059/MR-071/MR-090 + `AGENTS.md` §3 (Modul 10 §Drei Review-Arten).

**Gegenstand:** `475fc295` (Claim) · Zug (a) `ea037b1a` · Zug (b) `c8f96480` · Zug (c) `2364857d`, nebst den Roadmap-Nachzügen (`e84a9ee7`/`b2ba29d3`) und der Keys-/Merge-Naht (`8ff5376f`, `9afc5950`, `2765718f`).

**Skill:** `.harness/skills/reviewer.md` @ 2.3.0
**Modell:** claude (glm 5.3) · **Datum:** 2026-11-29

> **Zitier-Form:** dieser Report friert ein. Kennung statt Lifecycle-Pfad (`slice-dcheck-waves-glob-liste`), `make <target>` statt Sensor-Link, Baseline-Stellen als Tag + Pfad in Inline-Code (`v7.0.0` · `regelwerk/modul-10-review-harness.md` §Ziel-Form: Reviewer-Skill). Pfad-Felder auf den geprüften Gegenstand zitieren den Stand des Laufs.

**Eingangs-Kontext** (die Verträge, gegen die geprüft wurde):

- `docs/plan/planning/in-progress/slice-wave-kennungs-mechanik-v1.md`
- ADR-0117 `0117-die-wellen-kennungs-fassung-kehrt-zur-baseline-fassung-wave-zurueck.md` (Festlegungen 1–6) · ADR-0118 `0118-die-waves-glob-faehigkeit-baut-je-d-check-pin.md` (Accepted, Weg a)
- MR-057 · MR-059 · MR-071 · MR-090 · MR-025
- `AGENTS.md` §3 (Hard Rules); LH-QA-01 als berührte ID des ADRs
- `v7.0.0` · `regelwerk/modul-08-agentenrollen.md` (Konflikt-Pfad)

---

## Findings

| ID | Kategorie | Befund | Quelle | Pfad | Verifizierbar | Klasse |
|---|---|---|---|---|---|---|
| F-1 | MEDIUM | Die Rot-Beleg-Zusage des Zug (b) („Rot je reale Quelle: der Zug am Kennungs-Ausdruck, Fassung entzogen, färbt die neuen Fälle rot") deckt den Fall `TestArchiveWelleNimmtDieBestandsFassungAn` nicht: gemessen greift er grün unter der entzogenen Fassung und grün am Parent — er ist ein Bestands-Wächter ohne je rot gesehenen Gegenbeispiel an der realen Quelle. | `AGENTS.md` §3.6 | `cmd/ai-harness-init/archive_welle_test.go:477` — `func TestArchiveWelleNimmtDieBestandsFassungAn` | ja — `sed 's/slice\|welle\|wave/slice\|wave/' internal/archive/stub.go` auf dem Stand `c8f96480`, `make test-go` → `internal/archive` `FAIL` (TitelVon), `cmd/ai-harness-init` `ok`; derselbe Test am Parent `ea037b1a` (Test nachgetragen) → `ok` | Rot-Beleg-Zusage deckt den genannten Fall nicht |
| F-2 | INFO | Die Roadmap-Naht dieses Slices steht doppelt in der Historie: `e84a9ee7`/`b2ba29d3` (Züge-Linie) neben `9afc5950`/`e208a477` (Keys-/Merge-Linie) — identischer Subject, gegenläufige Blob-Paare (`a021b417↔6ba98a06`), netto null. Endzustand am HEAD korrekt (ein einziges aktives Ruhe-Marker-Format, `roadmap.md:30`); der Doppelzug ist ein Rebase-/Merge-Artefakt der Parallel-Arbeitsbäume und stille Lektüre-Historie. | Maintainability | `docs/plan/planning/in-progress/roadmap.md:30` über `git log --all --oneline \| grep -F 'Roadmap nennt die Arbeit'` — 3 Zeilen für 2 Inhalte | ja — dasselbe Kommando | Doppel-Linie einer Naht-Berichtigung (Rebase/Merge-Artefakt) |

### Messungen hinter den Findings (Beleg-Züge je Kommando)

F-1, am Stand `c8f96480` in `git archive`-Kopie, Fassung der `kennungRE` entzogen (`internal/archive/stub.go` auf `^(?:slice|wave)-…`), `make test-go`:

```sh
# --- FAIL: TestTitelVonStreiftDenNamen (0.00s)
# FAIL    github.com/pt9912/ai-harness-init/internal/archive      0.083s
# ok      github.com/pt9912/ai-harness-init/cmd/ai-harness-init   3.491s
```

Derselbe neue Case am Parent `ea037b1a`, Testdatei nachgetragen (Stand Zug (b)), `make test-go`:

```sh
# ok      github.com/pt9912/ai-harness-init/cmd/ai-harness-init   3.598s   (TestArchiveWelleNimmtDieBestandsFassungAn grün, ohne Zug (b))
```

Der TitelVon-Anteil des Zug (b) trägt dagegen: dieselbe Sondierung färbt `TestTitelVonStreiftDenNamen` rot — die drei neuen Fälle `# Welle welle-87:`, `# welle-09-modul-15-konformitaet —`, Gegenprobe `# Welle wellenlos-geblieben:` binden den Regex-Zug (`grep -c 'welle-87\|welle-09-modul-15' internal/archive/stub_test.go` → 2).

## Negativbefunde

| Bereich | Ergebnis |
|---|---|
| Zug (a) — Festlegung 3 am `exempt-paths`-Eintrag (`.d-check.yml:569`), Kommentarzellen, Wächter `test/waves-modul-wiring.bats`, Fall `841-matrix-status-exempt-wave-form-verloren.sh` | geprüft, ohne Befund — je Fassung ein eigener Eintrag, keine Alternation; Zellen-Selektion eindeutig (5 inline `exempt-paths:`-Zeilen, der `planning/done/welle-`-Filter trifft genau 1) |
| Zug (a) — die zwei `waves`-Glob-Zeilen bei Bestandsform (Blocker) | geprüft, kein stilles Grün: Blocker je Stelle dokumentiert (`.d-check.yml`-GRENZE (Träger-Form), ADR-0118 Accepted, Folgeslice `slice-dcheck-waves-glob-liste` in `next/`), keine still alternierende Emittierung; Skalar-Grenze vom Review selbst am realen Binary gefahren (Formen-Probe unten) |
| Zug (b) — TitelVon-Anteil (`kennungRE` + neue Testfälle + Gegenprobe, `stub_test.go:228–232`) | geprüft, ohne Befund — je Fall mit Gegenprobe; rot am realen Quell-Zug gefahren (`make test-go` nach dem Entzug der Fassung) |
| Zug (c) — Wächter `test/kennungs-guard-welle.bats` + Fälle 842–844 | geprüft, ohne Befund — alle drei Anker je genau einmal vorhanden (`full-smoke.sh:4544/4548/4563`); Polarität je Fall gemessen: nur der benannte Test färbt, die zwei übrigen bleiben grün; Grenze „Text-Wächter hält die Form-Zeilen, nicht die Ziel-Wirkung" im Kopf benannt |
| Fall-Nummern-Bestand `841–847` | geprüft, ohne Befund — `ls test/mutations/ \| sed -n 's/^\([0-9]*\)-.*/\1/p' \| sort -n \| uniq -d` nennt für die Range keinen Doppelten; die F-3-Doppelnummern des Vorgänger-Reviews ee8b3ae7 geräumt (`a3dd333a` Rest-Fälle auf 845/846, `ad306c3a`/`390bff5d` ergänzen 845/847 am freien Platz). Alt-Doppelte (47–50, 187, 363, 810, 811, 825) sind Bestand, nicht von diesem Diff |
| §3.7 — Kommentar-Klassen der neuen und der in-flight geänderten Kommentare (`.d-check.yml` GRENZE-Blöcke, `stub.go` kennungRE- und TitelVon-Formzeilen, beide `.bats`-Köpfe, die vier Fall-Anlagen) | geprüft, ohne Befund — Indikativ über den Zustand, Klasse Grenze/Zusage/Abgrenzung, Herkunft nur als auflösbare Felder (Fundliste je `slice-c2-…` §3, `Gedeckt von TestTitelVonStreiftDenNamen`) |
| §3.8 — Commit-Zuschnitt | geprüft, ohne Befund — Implementer-Züge berühren nur Implementations-Artefakte; `2765718f` Architect-ADR (nur ADR + ADR-Index, Rolle in der Message); `9a03c9d9` Planner-Folgeslice (nur der `next/`-Plan) |
| MR-071/MR-090 — je Anlage der vier Fälle | geprüft, ohne Befund — `# files:` am realen Quell-Bestand, sed-Anker je gegen den Quell-Bestand gemessen (je genau eine geänderte Zeile; diff-Zähler 2 = 1 `<` + 1 `>`), `# expect:`-Meldung je benanntem Wächter am Commit (`make mutate-greift` misst Trifft/nicht-Trägt; die Rot-Polarität hat der Review je Fall selbst gefahren) |
| MR-059 — `kennungRE` je Form (Nummern-, Slug- und Anker-Präfix-Fassung samt Welle-Fassung) | geprüft, ohne Befund — Fundliste im Vorgang (Kommentar), keine Zahl daneben (MR-025); `grenze.go` `ergebnisMuster` trägt beide Fassungen bereits |
| Doku-Update-DoD (Sensor-Zelle `docs-check`, planning-Modulliste) | geprüft, ohne Befund — `harness/sensors/docs-check.md:85` nennt die Glob-Form `welle-*` unverändert (Form nicht gewachsen), die `exempt-paths`-Prosa nennt keine konkrete Fassung — keine Nachzugspflicht ausgelöst |
| Formen-Probe der GRENZE (Träger-Form) — vom Review gefahren, nicht nur gelesen | Mehr-Entry-Liste an `glob`/`results-glob` → realer Lauf (Kopie unter dem Scratchpad, `d-check --config … --enable planning`): `d-check: error: … yaml: unmarshal errors: line 95: cannot unmarshal !!seq into string` je Zeile, Exit-Klasse 2 je Meldung — die bestandsform-getrennte Zeile der Aussage bestätigt; gelesen: `d-check --manual planning` §W1/W2 |

## Summary

| Kategorie | Anzahl |
|---|---|
| HIGH | 0 |
| MEDIUM | 1 |
| LOW | 0 |
| INFO | 1 |

**Finding-Klassen dieses Laufs:** Rot-Beleg-Zusage deckt den genannten Fall nicht · Doppel-Linie einer Naht-Berichtigung (Rebase/Merge-Artefakt)

## Verdikt

**Merge-blockierend:** nein — Abweichung vom MEDIUM-Default begründet: F-1 liegt an der Rot-Beleg-Zusage (Commit-Message/DoD-Evidence), nicht an gebautem Code, nicht an einem Gate und nicht an der Fall-Anlage (die trägt MR-071/MR-090-treu und ist Polarität-geprüft). Der Verifier zeichnet die Rot-Beleg-Behauptung je LP (b) ohnehin gegen den DoD; geboten ist, die Zusage auf die bindenden Fälle (`TestTitelVonStreiftDenNamen`) zu ziehen oder der Bestands-Wächter-Ablage den echten Rot-Zug zu liefern.

**Sensors dieses Laufs:** Bruchproben in Kopien unter `/tmp` (bats-Suiten je Mutation, `git archive`-Stände + `make test-go`, `d-check`-Sondierung der Listen-Form); kein `make gates`-Lauf hier — der Hauptkontext fährt ihn parallel über denselben HEAD, und dieser Lauf berührt außer dem Report und dessen Commit nichts im Baum.

**Übergabe:** F-1 an den Implementer (Zusage präzisieren oder Rot-Zug ergänzen); die **Finding-Klassen** gehen in die Slice-Closure §7 und von dort in den Beobachtungs-Register-Zähler. Der Report ersetzt keine Verifikation: DoD-/Spec-Konformität prüft der Verifier separat (Modul 11 — dort liegt je LP (a) auch die Stundungs-Belegung an ADR-0118 und den Folgeslice an).
