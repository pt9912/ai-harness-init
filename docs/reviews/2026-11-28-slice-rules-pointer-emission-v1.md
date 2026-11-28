# Review-Report: slice-rules-pointer-emission-v1 — 2026-11-28

**Review-Art:** Code — gegen Slice-Plan + Konventionen

**Gegenstand:** Diff-Range `c301d761..0d2e670a` (5 Commits: 1b716c48 Emission/Verdrahtung/Wächter/Mutations-Fälle · f05b2beb full-smoke-Stufe + e2e-abdeckung · 40d30413 Plan-Ist-Korrektur · bceb1bc9 Kommentar-Fix · 0d2e670a Je-Check-Keys je ADR-0111). HEAD liegt darüber auf `6b9f206b` (Naht-Slice, ADR-0080 — außerhalb dieses Diff).

**Skill:** `.harness/skills/reviewer.md` @ Version 2.3.0 (2026-09-27) · <!-- d-check:ignore (Adopter-spezifischer Skill-Pfad) -->
**Modell:** GLM `glm-5.3-flash` (Claude-Agent-SDK, Agent-Typ `reviewer`) · **Datum:** 2026-11-28

**Eingangs-Kontext:**

- Slice-Plan `slice-rules-pointer-emission-v1` (in-progress)
- `AGENTS.md` §3 (Hard Rules) · Konventionen MR-035, MR-071, MR-090, MR-017
- [`LH-FA-01`](../../spec/lastenheft.md#lh-fa-01--repo-bootstrappen) · ADR-0109
- Volltext von `internal/emit/rules.go`, `internal/emit/rules_test.go`, `internal/emit/export_test.go`, `cmd/ai-harness-init/main.go:545–590`, bothMutations-Fälle, full-smoke-Stufe, e2e-abdeckung-Zeile; Commit-Messages der fünf Commits

**Sensoren des Laufs:** `MUTATE_CASES='839-rules-pointer-fehlt 840-rules-pointer-regular-file' make mutate` → 2 ok, beide Fälle färben `TestRules_PointerJeZiel` rot an der realen Quelle. Gegenproben auf einer /tmp-Kopie (worktree, nach dem Lauf entfernt): 839/840-Sed angewandt, `TestRules_PointerJeZiel` deaktiviert → Suite bleibt rot über `TestRules_TagKommtAusDemAufruf` (beide), `TestRules_AndererPointerZielWirdUmsetzung` (840) und `TestRun_BootstrapMeldetNeueTargets` (cmd, 839) — kein stilles Grün; kein Exklusivitäts-Anspruch in den Fall-Köpfen, das Mitfärben ist struktureller Nebeneffekt gemeinsamer Stellen. `make gates` → SKIP je gedecktem Je-Check-Satz (ADR-0108 Festlegung 3); die Stempel stammen vom 0d2e670a-Endlauf.

## Findings

| ID | Kategorie | Befund | Quelle | Pfad | Verifizierbar | Klasse |
|---|---|---|---|---|---|---|
| F-1 | HIGH | Der Kommentar über `erwarteteZielpfade` begründet das Literal mit Konjunktiv über die verworfene Alternative („hätte der Wächter seine Erwartung aus derselben Quelle …, bliebe … still grün") und nennt als Herkunft „gemessen … in der Rot-Belegung, Bericht des Laufs" — das Protokoll eines Laufs ohne auflösbares Feld. | Hard Rule `AGENTS.md` §3.7 | `internal/emit/rules_test.go:13–17` | nein — kein Gate liest Kommentar-Semantik | „Kommentar trägt verworfene Alternative und Lauf-Protokoll statt Zustand" |
| F-2 | HIGH | Der Bridge-Kommentar behauptet „der Wächter liest seine Erwartung aus derselben Quelle wie die Emission" — die Zielpfad-Erwartung des Wächters ist aber bewusst als Literal geführt (Testkopf nennt das Gegenteil), und die Ziel-Hälfte der Bridge (`PointerZiele`-Werte) wird nie verglichen. Der Kommentar beschreibt den Nicht-Zustand und verdeckt genau die §3.6-Lücke, die der Literal-Formwechsel geschlossen hat. | Hard Rule `AGENTS.md` §3.7 (Lesart §3.6) | `internal/emit/export_test.go:26–28` | nein — kein Gate liest Kommentar-Semantik | „Bridge-Kommentar behauptet Quell-Kopplung, die der Test bewusst nicht trägt" |
| F-3 | LOW | Stufe und OK-Zeile sagen „je auf ihre Quelle aufgelöst"; gemessen ist der `readlink`-Wert gegen die erwartete Zeichenkette — ein ins Leere lösender Eintrag (etwa fehlendes `harness/README.md` im Ziel) bleibt grün. Nur der Baseline-Zweig ist existenziell gedekt (Tag wird aus der tatsächlichen Ablage gelesen). | Maintainability | `harness/tools/full-smoke.sh` (OK-Zeile „QUELLEN-POINTER … byte-gleich auf ihre Quelle aufgeloest"; Stufen-Deklaration „Existenz und Auflösung") | ja — ein Ziel-Baum ohne `harness/README.md` macht die Stufe grün über einem toten Pointer | „Auflösungs-Zusage misst die Zielzeichenkette, nicht die Erreichbarkeit der Quelle" |
| F-4 | LOW | `RulesPaths` ist exportiert („fuer Tests/Inspektion, dieselbe Rolle wie AgentPaths") und hat keinen Konsumenten — `AgentPaths` speist `internal/emit/baumaussage.go` und einen Test, `RulesPaths` keinen einzigen. Ein Pfad-Lieferant, den nichts liest, kann nicht rot werden. | Maintainability | `internal/emit/rules.go:40–50` | nein — kein Gate misst Konsumentenlosigkeit | „Exportierter Pfad-Lieferant ohne Konsumenten" |
| F-5 | INFO | Die Bestands-Behandlung ist um einen vierten Fall erweitert, den der Plan nicht trägt: Eintrag weder Datei noch Symlink → laut abbrechen (Plan §1 nennt ihn nicht, Plan §3 enumeriert drei Fälle). Werkzeug-Setzung über einem Zustand, den der Plan nicht betrachtet — dokumentiert je Commit-Message 1b716c48 und Code-Kommentar; Anschluss an MR-017 („laut falsch schlägt leise falsch"). Entscheidung: dokumentierte Plan-Abweichung je Übergabe-Artefakt (§3.10) — kein Plan-nachzug nötig, §1-Ziel und §2-DoD sind unberührt; ein Nachzug in §3 wäre die zweite Fassung derselben Setzung neben dem Code-Kommentar. | MR-017 · `AGENTS.md` §3.10 | `internal/emit/rules.go:87–88` | ja — ein Ziel mit einem Verzeichnis am exakten Namen bricht den Bootstrap-Lauf laut ab | „Bestands-Behandlung um Plan-fremden fail-closed-Fall erweitert (dokumentierte Werkzeug-Setzung)" |

## Negativbefunde

| Bereich | Ergebnis |
|---|---|
| Emission + Verdrahtung (`internal/emit/rules.go`, `cmd/ai-harness-init/main.go`) | geprüft, ohne Befund — Bestands-Behandlung je exaktem Name in der Plan-Form; der Aufruf liegt in `emitAll` hinter `fetch.Baseline` (Phase 2, main.go:556 vor emitAll:569), der Tag läuft aus dem Aufruf (`fetch.DefaultTag`) |
| Wächter-Literal-Form (`internal/emit/rules_test.go`, §3.6-Substanz bezüglich der Erwartung) | geprüft, ohne Befund — Zielpfad-Erwartung ist ein Literal, nicht die Emission selbst; der Tag-Fluss ist separat an `TestRules_TagKommtAusDemAufruf` gebunden (Aufruf mit fremdem Tag färbt dort rot — Beweis im Counterprobe-Verhalten von 839/840); die Mengen-Erwartung ist beidseitig gegen das Literal gehalten |
| Mutations-Fälle 839/840 (MR-071/MR-090-Anlage-Form) | geprüft, ohne Befund — beide sed-Anker treffen genau eine Quelle-Stelle dieses Commits (`anlegenPointer(dst, f.ziel, rel)` bzw. `os.Symlink(ziel, dst)`, je 1 Fund); `# files:`/`# expect:`/`# verify:`-Köpfe vollständig; rot gefärbt je `make mutate` (2 ok) |
| full-smoke-Stufe + e2e-abdeckung (Teilmessung-Form) | geprüft, ohne Befund — Deklaration nennt gemessen und NICHT gemessen (Existenz/Auflösung, nicht Sitzungsstart-Ladung, nicht Bestands-Behandlung); die Mehrdeutigkeit von `.harness/baseline/*/regelwerk` bricht laut ab; Datei neu erzeugt (49 Stufen, neue Zeile LH-FA-01, Stufe 4). Der volle run läuft hier nicht — der Beleg liegt beim push-main-`make full-smoke` in CI, die Deklaration trägt die Teilmessung am selben Ort |
| Plan-Drift / Ist-Korrektur (40d30413) | geprüft, ohne Befund — Plan-Tabelle je Vorlage-Form berichtigt (Aufruf-Datei); keine Berührung von DoD, Trigger, Closure; eigener Commit je Zuschnitt |
| §3.8 Commit-Zuschnitt der fünf Commits | geprüft, ohne Befund — je Commit Implementation bzw. Stempel-Transport; 0d2e670a ist record-gates-Transport je ADR-0111 Festlegung 2 |
| MR-017-Anschluss (fail-closed je fremdem Eintrag) | geprüft, ohne Befund — die Setzung folgt der Fehlerbild-Logik des Eintrags; Geltungsbereich (emittierte Gate-Config) gilt hier als Anwendung, nicht als Regeltext |
| Kommentar-Klassen außer F-1/F-2 (rules.go, Stufen-Kommentar, Fall-Köpfe, bceb1bc9-Fix) | geprüft, ohne Befund — tragen Zustand/Kopplung/Abgrenzung im Indikativ |

## Summary

| Kategorie | Anzahl |
|---|---|
| HIGH | 2 |
| MEDIUM | 0 |
| LOW | 2 |
| INFO | 1 |

**Finding-Klassen dieses Laufs:** „Kommentar trägt verworfene Alternative und Lauf-Protokoll statt Zustand" · „Bridge-Kommentar behauptet Quell-Kopplung, die der Test bewusst nicht trägt" · „Auflösungs-Zusage misst die Zielzeichenkette, nicht die Erreichbarkeit der Quelle" · „Exportierter Pfad-Lieferant ohne Konsumenten" · „Bestands-Behandlung um Plan-fremden fail-closed-Fall erweitert (dokumentierte Werkzeug-Setzung)"

## Verdikt

**Merge-blockierend:** ja — F-1 und F-2 sind Verstoße gegen `AGENTS.md` §3.7 (Hard Rule) in demselben Kommentar-Umfeld: Die F-2-Behauptung liest der nächste Lauf als Entlastung („Die Bridge deckt die Erwartung"), während sie exakt die Lücke offen lässt, über die der Testkopf die Warnung trägt. Beide sind Kommentar-Korrekturen in derselben Form wie bceb1bc9; der Rest des Diffs ist inhaltlich unausgesetzt getragen (Wächter-Substanz, Mutations-Anlage, Verdrahtung, Teilmessungs-Deklaration je Befund frei).

**Übergabe:** Findings an den Implementer (F-1/F-2 Kommentar-Nachzug im laufenden Slice, F-3/F-4 im Ermessen des Implementers); die fünf Finding-Klassen gehen zusätzlich in die Slice-Closure §7. Dieser Report ist Lauf-Beleg; DoD-/Spec-Konformität prüft der Verifier getrennt — insbesondere bleibt die Aussage des DoD-Punkts 1 (full-smoke-Stufe im gebootstrappten Baum) erst mit dem push-main-E2E belegt.
