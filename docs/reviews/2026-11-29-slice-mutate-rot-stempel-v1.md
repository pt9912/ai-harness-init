# Review-Report: slice-mutate-rot-stempel-v1 — 2026-11-29

**Review-Art:** Code-Review — geprüft gegen Plan (`slice-mutate-rot-stempel-v1`
§1–§8) und ADR-0116 (Festlegungen 1–5), daneben ADR-0119 (Teil-Supersede an
ADR-0114), ADR-0103, ADR-0035 (Festlegung 5), ADR-0083, `MR-014`, `MR-017`,
`MR-059`, `MR-071`, `MR-090`, `AGENTS.md` §3.

**Gegenstand:** die Merge-Züge 783138ce (LP a), 8ec8f424 (LP b), 799bf914
(LP c), 8c262c35 → 24336b99 (Fall-Umbenennung 848→853, 849→854, README-Zelle),
b07870ca (ADR-0119, Architect-Naht), d7897fb6 (SC2016-Unterpfanne, Fälle
850/851/854) — dieselben Züge tragen auf dem mutate-Branch (`mutate/
slice-mutate-rot-stempel-v1-31cbdf66`) die Hashes f2bf6116 / 41ab069a /
5decdb6a / 3e9dd6a3 / 31cbdf66 / 678ca124 (`mutate-ergebnis`).

**Skill:** `.harness/skills/reviewer.md` @ 2.3.0 ·
**Modell:** claude (Typ `reviewer`), GLM 4.6-Agent-Kontext · **Datum:** 2026-11-29

**Eingangs-Kontext:**

- `slice-mutate-rot-stempel-v1` (in-progress, §1–§8)
- ADR-0114, ADR-0116, ADR-0119, ADR-0103, ADR-0035, ADR-0083
- `.harness/skills/reviewer.md` 2.3.0, `AGENTS.md` §3 (Hard Rules)
- Nachmessen im Arbeitsbaum auf main @ dd47fd3d: `make -s mutate-konsum
  FALLLISTE=…` (Ausgabe-Form je Zeile), `shellcheck` über `test/mutations/*.sh`
  (pre-fix 678ca124 → Exit 1, main → Exit 0), sed-Anker-Zähler je Fall
  850–854, Erstbestand-Abfrage unter `.harness/state/`

---

## Findings

| ID | Kategorie | Befund | Quelle | Pfad | Verifizierbar | Klasse |
|---|---|---|---|---|---|---|
| F-1 | HIGH | Der Konsum-Schritt schreibt die mehrzeilige Konsum-Ausgabe per einfachem `echo "cases=$fahrend"` in `GITHUB_OUTPUT` — nur die erste Fahrenden-Zeile registriert; die übrigen fahrenden Fälle des Shards werden still gelassen, und der Nacht-Lauf meldet grün über einem Ausschnitt. Nachmessen: `make -s mutate-konsum FALLLISTE=…` auf main gibt je Fall eine Zeile (Konsum-Form „Ausgabe: die fahrenden Fälle, je Zeile ein Stamm") — bei leerem Erstbestand fährt die volle Zuteilung, danach übernimmt `MUTATE_CASES` je Shard genau einen Fall, der Schritt läuft trotzdem. | ADR-0116 Festlegung 4 | `.github/workflows/mutate.yml:84` — `echo "cases=$fahrend" >> "$GITHUB_OUTPUT"` | ja — der erste Nacht-Lauf auf main nach diesem Merge: Erstbestand leer → die volle Zuteilung fährt laut `mutate-konsum`; je Shard fährt aber nur der erste Fall, Exit 0 | Mehrzeilige Konsum-Ausgabe bricht bei der `GITHUB_OUTPUT`-Durchreichung |
| F-2 | MEDIUM | Die zwei Enden des `waechter`-Feldes streben auseinander: der Konsum liest bei fehlender `# verify:`-Zeile das Literal `narrow_sensor`, der Schreiber (`--stamp-keys`) schreibt die narrow_sensor-Derivation (`narrow_sensor "$expect"` → `test-bats`/`test-go`). Damit trägt der Stempel der 470 verify-losen Fälle des Bestands ein Feld, das ADR-0116 Festlegung 1 („sonst `narrow_sensor`") widerspricht, und der Stempel deckt nie (`stempel_deckt` liest Unstimmigkeit → fährt); der Fall fährt über die falsche Mechanik statt über die narrow_sensor-Klasse — fail-closed, aber das Feld lügt auf einem Bestand aus committeten Dateien. | ADR-0116 Festlegungen 1 und 4 | `harness/tools/mutate-keys.sh:162` (`WAECHTER='narrow_sensor'`) · `harness/tools/mutate.sh:1309` (`verify="$(narrow_sensor "$expect")"`) | ja — Konsum-Lauf über einem verify-losen Fall mit `--stamp-keys`-Fassung: der Stempel deckt nie, unabhängig vom je-Check-Key; `test/mutate-keys.bats` baut den Stempel von Hand (nicht aus dem Schreiber), darum färbt kein gelisteter Fall an dieser Stelle | Schreiber- und Konsum-Ende des narrow_sensor-Feldes driften |
| F-3 | MEDIUM | Plan DoD (a) und ADR-0116 Festlegung 2 setzen den Bruch des Satzerzeugers an einer Anlage ohne lesbares `# files:`/`# verify:`-Paar; realisiert ist er nur an der `# files:`-Hälfte — eine fehlende `# verify:`-Zeile liest als `narrow_sensor` statt zu brechen. Der Konsum trägt die Fahr-Richtung (fail-closed), aber die zugesagte Bruch-Meldung existiert für die `verify:`-Hälfte nicht, und der Plan-Text trifft den Code nicht. | ADR-0116 Festlegung 2 · Slice-Plan DoD (a) | `harness/tools/mutate-keys.sh:162` · Script-Kopf („`# verify:` liest … die Zeile, sonst leer") | ja — `test/mutate-keys.bats` baut die narrow_sensor-Anlage bewusst als gültigen Fall („leere verify liest als kein `# verify:`"); ein Fall, der die zugesagte Bruch-Meldung an dieser Hälfte erwartet, kann nicht bestehen | Fail-closed-Zusage an einem Paar nur für eine Hälfte realisiert |
| F-4 | MEDIUM | Die Prüf-Klassen-Bindungen des Konsums tragen keinen Fall im Wächter: alle Konsum-Stufen in `test/mutate-keys.bats` binden nur den `test`-Key; die `ci-lint`-/`shell-lint`-Key-Bindung, die Skip-Richtung des `full-smoke`-Griffs (deckender Stempel-Satz → Skip) und die fail-closed-Kante der `initialisiere_klassen` (fehlt eines der zwei Klassenskripte → jede Klasse fährt) sind nicht über einen gelisteten Fall gebunden — die full-smoke-Stufe misst nur die Fahr-Richtung (12-voll ohne Stempel-Satz). Eine Mutation in diesen Branchen färbt keinen gelisteten Fall. | ADR-0116 Festlegung 4 · `AGENTS.md` §3.6 | `test/mutate-keys.bats` (Konsum-Sektion) | ja — Mutations-Probe: der `full-smoke`-Ast von `klasse_frisch` → `return 0` färbt keinen Fall in `make mutate`; `ci-lint`/`shell-lint`-Ast dito | Konsum-Bindungen ohne Fall im Wächter |
| F-5 | INFO | Die drei sed-Anker der Fälle 850/851/854 standen in Einzel-Quote und trafen die shell-lint-Schwelle (SC2016, 4 Treffer — `shellcheck` über `test/mutations/*.sh` am Commit 678ca124 nachgemessen, Exit 1); der Nacht-Lauf auf 31cbdf66 brach vollständig (alle 10 Shards Exit 2, Urteil BEFUND, „kein Ergebnis im Log" je Fall — die `mutate-ergebnis.txt` am mutate-Branch). Der Nachzug d7897fb6 stellt sie auf die Doppel-Quote-Fassung; der shellcheck-Anteil von `make shell-lint` auf main @ dd47fd3d Exit 0 (nachgemessen). Bis dorthin war main mit rotem shell-lint an den LP-Zügen. | Maintainability (LH-QA-01 eine Ebene tiefer) | `test/mutations/850-…sh`, `851-…sh`, `854-…sh`; `mutate-ergebnis.txt` @ 678ca124 | ja — `shellcheck test/mutations/*.sh` an 783138ce/24336b99 Exit 1, an main @ dd47fd3d Exit 0 | sed-Anker in Einzel-Quote über die shell-lint-Schwelle |
| F-6 | INFO | Erstbestand hält: unter `.harness/state/` liegt keine `mutate-rot-*.key` (nachgemessen, 0 Treffer) — Festlegung 5 „Erstbestand: leer" und der Verzicht auf den Retro-Stempel werden gehalten; der Schreiber ist der einzige Zugang. | ADR-0116 Festlegung 5 | `.harness/state/` | nein — die Abwesenheit ist Zustand, kein Gate-Lauf bestätigt sie über den Zeitabstand hinaus | Erstbestand-Verzicht gehalten |

## Negativbefunde

| Bereich | Ergebnis |
|---|---|
| Satzerzeuger `harness/tools/mutate-keys.sh`, Formen je Plan §3 (`menge`/`hash`/`alle`/`konsum`, Hermetik `--wurzel`, C-sortierte Einigung, Mengen-Ausschluss, Ausgabe-Formen) | geprüft, ohne Befund |
| `MENGE_AUSSCHLUESS` (ADR-0111-F1-Form, drei Klassen am `case`) und `HASH_AUSNAHMEN`-Eintrag samt Kopf-Kommentar in `working-tree-hash.sh` am selben Glob; gitignore-Ausnahme-Zeile am state-Block (drei committete Key-Klassen nebeneinander) | geprüft, ohne Befund |
| MR-071-Anker: je Fall 850/851/852/853/854 genau ein Treffer gegen den Quell-Bestand auf main (nachgezählt, auch nach dem Nachzug d7897fb6) | geprüft, ohne Befund |
| MR-059-Formen in `kennung_benennen` (volle Kennung, Slug hinter dem Anker-Präfix, reine Nummer; Mehrdeutigkeit → Bruch mit Fundliste; unlesbare Konsum-Kennung → fährt laut) | geprüft, ohne Befund |
| Schreiber-Grenzen am Treiber: Vollauf-only-Form (MUTATE_FORCE=1, MUTATE_CASES ungesetzt als Bruch-Vorbedingung, je ADR-0035 Festlegung 5), eine Vorlesung vor dem ersten Zug, Doppel-Bestimmung, Vollständigkeits-/Baum-Zeilen ohne Zug, kein Bestandszugriff bei Bruch (bats-Belege stehen) | geprüft, ohne Befund |
| Kein Rück-Stempel aus der CI und kein `make`-Target committiert keinen Zug: der Konsum-Schritt in `mutate.yml` ruft kein `git commit` und kein `--stamp-keys`, nur `mutate-konsum` (Festlegung 3, „die CI stempelt nicht zurück") | geprüft, ohne Befund |
| ADR-0119 Teil-Supersede: Form (eigener Architektur-Commit, nur ADR-Artefakte, ADR-Index nachgezogen), Inhalt: Schluss-Satz der Festlegung 2 und Position (c) der Festlegung 6 von ADR-0114 auf die gelieferte Fassung gesetzt, env-Auszug-Satz ausdrücklich in Kraft; der rot-stempel-Satz von Festlegung 4 bleibt unberührt | geprüft, ohne Befund |
| Fall-Umbenennung 848→853 / 849→854: reine Moves — Anlage, `# expect:`-Kopf und Wächter-Verweise unverändert, Nummern gegen den main-Bestand gemessen (853/854 mit 850–852 frei) | geprüft, ohne Befund |
| README: Werkzeuge-Zeile `make mutate-konsum` (nach der Kürzung 24336b99) samt Grenze-Absatz in `harness/sensors/mutate.md` §CI-Branch („kein Wächter hält die Form-Zeilen") — die Zusage nennt die Grenze selbst | geprüft, ohne Befund |
| Registrierung: `.d-check.yml` exempt-targets führt `mutate-konsum`, Makefile-Rezept ruft das Werkzeug, `make gates`-Stempel trägt (record-gates je Endlauf) | geprüft, ohne Befund |

## Summary

| Kategorie | Anzahl |
|---|---|
| HIGH | 1 |
| MEDIUM | 3 |
| LOW | 0 |
| INFO | 2 |

**Finding-Klassen dieses Laufs:** Mehrzeilige Konsum-Ausgabe bricht bei der
`GITHUB_OUTPUT`-Durchreichung · Schreiber- und Konsum-Ende des
narrow_sensor-Feldes driften · Fail-closed-Zusage an einem Paar nur für eine
Hälfte realisiert · Konsum-Bindungen ohne Fall im Wächter · sed-Anker in
Einzel-Quote über die shell-lint-Schwelle · Erstbestand-Verzicht gehalten

## Verdikt

**Merge-blockierend:** ja — F-1 (die Nacht-Verdrahtung fährt still weniger,
als Festlegung 4 fährt); F-2/F-3/F-4 blockieren typischerweise. Der
Stempel-Bestand selbst ist leer und der Retro-Verzicht hält — die Klasse ist
korrekt angelegt; die Mängel liegen an der Fall-Selektions-Verdrahtung und am
`waechter`-Feld. F-1 ist die einzige fail-offene Richtung — genau die, die
Festlegung 4 ausschließt.

**Übergabe:** Findings an den Implementer; F-1 → Verdrahtungs-Zug vor dem
ersten Nacht-Lauf; F-2/F-3 → die Zwei-Fassungen des `waechter`-Feldes und die
Paar-Lesart sind erst vor dem ersten Stempel-Bestand zu zeigen (Form des
ADR-0116-Re-Evaluierungs-Trigger 2); F-4 → Fächer-Fälle am selben Wächter. Die
**Finding-Klassen** gehen zusätzlich in die Slice-Closure §7. Dieser Report
ist ein **Lauf-Beleg** — DoD-/Spec-Konformität prüft der Verifier separat
(Modul 11).
