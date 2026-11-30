# Review-Report: slice-stub-umbruch-kennungen-und-zeilenlaenge — 2026-11-30

**Review-Art:** Code-Review — *wogegen* geprüft wird: Plan + ADR + Hard Rules
(`AGENTS.md` §3); DoD-/Spec-Konformität bleibt dem Verifier (Modul 11).

**Gegenstand:** `git diff main..stub-umbruch -- '!*.key'`; Arbeitszug `21c2f763`
(`internal/archive/stub.go`, `stub_test.go`, `anwenden_test.go`,
`test/mutations/892-stub-lesung-folgezeilen-weg.sh`,
`test/mutations/893-stub-umbruch-grenze-hoch.sh`) · Ablagezug `ae4d5ef0`
(je-Check-Keys — als Ablage nicht Prüfgegenstand).

**Skill:** `.harness/skills/reviewer.md` @ Version 2.3.0 ·
**Modell:** glm-5.3-flash (Claude Agent SDK, Reviewer-Lauf) · **Datum:** 2026-11-30

> **Zitier-Form.** Dieser Report friert ein; was er zitiert, bewegt sich weiter.
> Kennung, nicht Adresse: `slice-stub-umbruch-kennungen-und-zeilenlaenge`,
> `ADR-0033`/`ADR-0061`/`MR-071`/`MR-090`/`MR-057`,
> `make gates`/`make test-go`/`make mutate-greift`.

**Eingangs-Kontext** (die Verträge, gegen die geprüft wurde):

- `docs/plan/planning/in-progress/slice-stub-umbruch-kennungen-und-zeilenlaenge.md` (Plan)
- `ADR-0033` (Festlegung 3 — Stub-Form aus der Vorlage, Träger),
  `ADR-0061` (Grenze), `MR-057`, `MR-071` + `MR-090` (Fall-Anlagen),
  `LH-FA-02` (Grenze „Fix am Träger, nicht an der Ablage")
- `AGENTS.md` §3 (Hard Rules: §3.2, §3.5, §3.6, §3.7)
- `.harness/skills/reviewer.md` v2.3.0 (HIGH-Liste, Kat.-Regeln, Negativbefund-Pflicht)

---

## Findings

| ID | Kategorie | Befund | Quelle | Pfad | Verifizierbar | Klasse |
|---|---|---|---|---|---|---|
| F-1 | MEDIUM | Die harte Token-Teilung des Umbruchs fällt in der emittierten Kennungs-Kette in das **Ziel** eines Markdown-Links: der Slice-Stub einer realistischen Kette (BEO-Link-Token 136 Zeichen, gemessen) trägt `](…kennu⏎  ng/observation.md)` — ein Link-Ziel mit Rohtext-Zeilenumbruch ist keine CommonMark-Destination, und der Link im emittierten Stub bleibt tot. Der Test hält genau diese Bruch-Form byte-exakt als „die benannte Grenze der Form" fest; die Grenze am Trägerkopf nennt nur „ein Token wie ein Pfad" (`stub.go` Zeile 138) — die Link-Konsequenz steht nur im Slice-Plan §6 (Zeitdokument) und am Test-Kommentar, nicht am Träger. Der Plan sah §6 Risiko 3 als Ausgang „weiter offen → Register, falls der Test die Form nicht vollständig über die Kennungs-Kette misst" — der Test misst die Konsequenz byte-exakt am echten Emit-Pfad, die weiter-offen-Kondition liegt demnach nicht vor: das Risiko ist **eingetreten**, und ein Register-Vermerk deckt einen toten Link im emittierten Artefakt nicht — der Doku-Gate-Konsum des Stubs im Ziel bleibt rot, dieselbe Ziel-Klasse („ein Ziel steht nach dem Lauf nicht mehr rot"), die der Ziel-Satz des Plans über das Zeilen-Gate abstellen will. | `AGENTS.md` §3.6 | `internal/archive/anwenden_test.go`:270–274 („…und wird darum hart geteilt — die benannte Grenze der Form") · `internal/archive/stub.go`:136–139 („Reicht bis dahin kein Leerzeichen (ein Token wie ein Pfad…)") | ja — deterministisch reproduzierbar über den echten Emit-Pfad (`Anwenden`, byte-exakt im bestehenden `TestAnwendenSchreibtBeideStubArtenAusDerVorlage` sichtbar); kein Gate misst die Link-Auflösung des emittierten Stubs | „Harte Token-Teilung zerfällt in das Link-Ziel des emittierten Stubs (toter Link, Konsequenz nur am Zeitdokument benannt)" |
| F-2 | LOW | Die Trägerkopf-Zusage zum Messmaß („Umlaute zählen als ein Zeichen, die Messung liest Runen, nicht Bytes", `stub.go` Zeile 125–126) trägt keinen bindenden Fall: die drei umgebrochenen Zeilen des Umzugs-Stubs liegen bei 116/118, 119/120 und 118/119 Runen/Bytes (gemessen) — unter Byte-Zählung fallen die Bruch-Fenster an dieselben Leerzeichen; kein Test und keine Mutation unterscheidet Runen- von Byte-Zählung. Umlaut oder Gedankenstrich im Umbruch-Fenster sind real erreichbar; die Teil-Grenze der mehrteiligen Fortsetzungs-Form-Zusage ist ungebunden (Eskalations-Linie des Skills: Sonderzeichen praktisch erreichbar → LOW). | `AGENTS.md` §3.6 | `internal/archive/stub.go`:125–126 („Umlaute zählen als ein Zeichen, die Messung liest Runen, nicht Bytes") | ja — ein Fall, dessen erwarteter Umbruch unter Byte-Zählung an einen anderen Bruch-Punkt fällt, würde sie binden; existiert nicht | „Runen-gegen-Bytes-Zusage des Umbruchs ohne bindenden Fall" |

## Negativbefunde

| Bereich | Ergebnis |
|---|---|
| Stub-Vorlagen (`.harness/baseline/v7.0.0/templates/`, Plan-Grenze „die Vorlagen bleiben unverändert") | geprüft, ohne Befund — der Diff berührt keine Vorlage; die Form bleibt am Träger (ADR-0033 Festlegung 3: Inhalt kommt weiterhin aus der Vorlage, Umbruch ist Träger-Eigenschaft) |
| Spec-/Nutzer-Doku (Out-of-Scope „kein Spec-/Nutzer-Doku-Update") | geprüft, ohne Befund — der Diff berührt `spec/` und `docs/user/` nicht |
| §3.2 / §3.5 (Inline-Suppression, Gate-Lockerung) | geprüft, ohne Befund — kein `nolint`/`shellcheck disable` im Diff, keine Schwellen- oder Modul-Änderung; `ae4d5ef0` berührt allein je-Check-Keys (Ablage) |
| MR-071/MR-090 der zwei neuen Fall-Anlagen | geprüft, ohne Befund — beide `sed`-Anker messen gegen den heutigen Quell-Bestand: `stub.go:127` `const stubZeilenGrenze = 120` und `stub.go:512` `case offen >= 0 && istFolgezeile(z):` decken die Muster je fall-scharf (beide greift- und rot-bestätigt, s. Gegenproben); `# files:` nennt die einzige gesedete Datei, `# verify: test-go` ist Bestands-Form (169 Fälle), `# expect:` nennt den Wächter, der den Defekt des Falls trägt; kein Fall-Kopf behauptet Exklusivität |
| §3.6-Gegenproben zu den zwei neuen Mutations-Fällen (Skill: „Mutations-Fall nennt einen Test, die Mutation färbt mehrere") | gefahren, ohne Befund — Fall 892 mit mutierter `stub.go` und `t.Skip()` ausschließlich im genannten Test: die Suite rot an `TestHervorgegangenUmbruchLiestWieDieEinzeiligeFassung` (zweiter Bindung); der benannte Test bindet byte-exakt den vollen Feld-Inhalt, den der Gleichheits-Test nicht allein bindet — kein Mitfärben-Befund. Fall 893 mit mutierter `stub.go` und Skip im genannten Test: rot an `TestStubZeilenFortsetzungsFormBrichtDeterministisch`, `TestAnwendenSchreibtBeideStubArtenAusDerVorlage`, `TestAnwendenSchreibtDenUmzugsStubAnDerFlachenAdresse` — der benannte Test bindet die Grenze über den längsten Fall je Stub-Art am echten Lauf, was die byte-exakten Fixtures nicht tragen; strukturelles Mitfärben einer gemeinsamen Quelle, kein Redundanz-Befund (beide Proben in abgetrennten Kopien unter `/tmp`, Baum rückstandslos geräumt) |
| Plan §3-Ansatz (Zeilen-Gruppe statt zwei Fassungen der Lesung) | geprüft, ohne Befund — `ausgangsZeilen` liefert Gruppen, die zwei Klassen tragen dieselbe Lesung, wie der Plan als Ansatz festgelegt hat |
| Roadmap-/In-Arbeit-Zeile der Branch-Diffs | geprüft, ohne Befund aus der Branch-Sicht — die scheinbare roadmap.md-Delta in `main..stub-umbruch` ist der Merge-Abstand (`merge-base` = `cb9454c5`; main trägt den Nachzug `a3e66412`/`8d3df9f5` voraus), der Branch ändert die Zeile nicht |

## Summary

| Kategorie | Anzahl |
|---|---|
| HIGH | 0 |
| MEDIUM | 1 |
| LOW | 1 |
| INFO | 0 |

**Finding-Klassen dieses Laufs:** „Harte Token-Teilung zerfällt in das Link-Ziel des emittierten Stubs (toter Link, Konsequenz nur am Zeitdokument benannt)" · „Runen-gegen-Bytes-Zusage des Umbruchs ohne bindenden Fall"

## Verdikt

**Merge-blockierend:** ja — ein MEDIUM (F-1) blockiert typischerweise; es ist über den echten
Emit-Pfad deterministisch reproduzierbar und berührt das Ziel-Klasse des Slices. Die Schwellen-
Frage des Plans (§6 Risiko 3, Ausgang „weiter offen → Register") ist nach dem Plan-Wortlaut
nicht als weiter-offen zu führen: der Test misst die Konsequenz — der Ausgang trägt
*eingetreten* (Carveout oder Folge-Slice), nicht allein einen Register-Vermerk.

**Übergabe:** Findings an den Implementer; finding-Klassen in die Slice-Closure §7.
F-1 zielt auf die Abwägung — die Implementation hat die harte Teilung als „benannte Grenze"
akzeptiert; der Reviewer kategorisiert den Befund, die Entscheidung über die Ausgangs-Form
bleibt bei Plan/Closure (Modul 5 §Offene Risiken).
