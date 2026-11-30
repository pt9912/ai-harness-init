# Review-Report: slice-mutate-lauf-stempel-skip — 2026-11-30

**Review-Art:** Code — geprüft gegen den Slice-Plan (`slice-mutate-lauf-stempel-skip` §1–§8) plus MR-071/MR-090-MR-017-Anlagen-Form.

**Gegenstand:** Range `ff6a67e5..fb741871` (Zweig `slice-mutate-lauf-stempel-skip`, Arbeitsbaum `/Development/ai-harness-init-stempelskip`); Branch-Commits `d609f497` (Skip-Lesung), `87df7998` (Wachen + Anlagen 885–889), `e9650762` (Verweis-Nachzug), `5d7d0c43` (Doku-Zitat), `25252bee` (SC2016-Form), `fb741871` (je-Check-Keys). Claim-Moves `fb3d2c44`/`14057a8b`/`6216b18f` liegen je main.

**Skill:** `.harness/skills/reviewer.md` @ Version 2.3.0 ·
**Modell:** glm-5.3-flash · **Datum:** 2026-11-30

**Eingangs-Kontext:**

- Slice-Plan `slice-mutate-lauf-stempel-skip` (in `in-progress/`, Stand fb741871)
- ADR-0116 (Festlegungen 1, 3, 4, 5 — Stempel-Form, Schreiber, Konsum-Lesung, Erstbestand),
  ADR-0111 (je-Check-Keys, Lesart „ein Stempel deckt sich nicht selbst“),
  ADR-0035 (Beleg statt Lauf — Teilläufer berührt den Slot nie),
  ADR-0108 (Gates-Fastpfad je gedecktem je-Check-Satz)
- LH-QA-01 (keine halluzinierten Gates — Scope: der Skip darf keine gemessene Aussage schrumpfen)
- `AGENTS.md` §3 (Hard Rules, insbesondere §3.6, §3.7)
- MR-071, MR-090 (Anlagen-Form, Anker), MR-017 (fail-closed), MR-059 (Kennungs-Formen), MR-025 (Zahl neben dem Kommando)
- Baseline `v7.0.0` · `regelwerk/modul-10-review-harness.md` §Reviewer berichtet auch, was er nicht gefunden hat

---

## Findings

| ID | Kategorie | Befund | Quelle | Pfad | Verifizierbar | Klasse |
|---|---|---|---|---|---|---|
| F-1 | LOW | Die Gate-Index-Zeile `make mutate` sagt noch „`MUTATE_CASES` fährt nur die genannten Fälle“ — seit der Skip-Lesung skippen deckende genannte Fälle (ohne `MUTATE_FORCE`) statt zu fahren; die Zeile liest am neuen Treiber-Vertrag vorbei. Der Plan (§2 DoD 3) setzte den Eintrag bewusst auf „bleibt bei seinem Zeiger“ und trägt den Drift damit selbst. | Maintainability — Zeiger-Setzung des Plans, DoD 3 | harness/README.md:82 · „`MUTATE_CASES` fährt nur die genannten Fälle, ohne den Beleg-Slot zu berühren“ | nein — kein Sensor liest die README-Zeile gegen den Treiber (`grep -n '^modules:' .d-check.yml` nennt kein Modul, das die Gate-Index-Prosa hält) | Gate-Index-Zeile liest am Treiber-Skip vorbei |
| F-2 | INFO | Die Skip-Lesung ist auf der Vollauf-Strecke unerreichbar: der Beleg-Ausgang („Beleg … liegt vor … Kein Fall-Lauf.“) und die Vollauf-Sperre („ohne MUTATE_CASES fährt hier kein Vollauf.“) liegen vor dem Skip-Block, und `MUTATE_FORCE` umgeht ihn. Der wiederholte Vollauf bedient sich weiter am Beleg (ADR-0035); die Skip-Lesung trägt Teilläufe und CI-Shards. `harness/sensors/mutate.md` §Skip-Lesung schreibt diesen Reach nicht aus („Ohne `MUTATE_FORCE` liest die Fall-Auswahl …“ liest generisch; „die Vollauf-Sperre behält ihren Rand“ sagt ihn nur indirekt). | Maintainability | harness/tools/mutate.sh · Skip-Block hinter den Beleg-/Sperre-`exit`-Zweigen (alt ≈ 2457/2462, Skip-Insert alt ≈ 2521) | ja — kein Gate misst den Reach; Lesung nachvollziehbar mit dem Treiber-Log der LP1-Proben (SPERRE-Zug unten, negativ vermerkt) | Skip-Reach (nur Teilläufe) nicht ausgeschrieben |
| F-3 | INFO | Naht zu den zwei parallelen Zweigen: `slice-stamp-keys-konsum-formen` (Anlagen 880–882) und `slice-mutate-isolation-traeger` (Anlage `880-mutate-kopie-traegt-carrier`) beanspruchen beide die Anlagen-Nummer 880 — verschiedene Dateinamen, dieselbe Zahl. In einer Union der beiden bricht `kennung_benennen` an der mehrdeutigen Eingabe-Kennung „880“ laut (die Lesung antwortet fahrend). Dieser Branch ist nicht betroffen (885–889 einmalig belegt; beobachtet an keinem der drei Bäume eine doppelte `88x`-Nummer je Baum — die Doppelung liegt nur zwischen den zwei Nachbar-Zweigen). | Maintainability | test/mutations/ (Bestand je Zweig, gemessen mit `git ls-tree`) | ja — in der Union der zwei Zweige bricht `bash harness/tools/mutate-keys.sh --wurzel . konsum '880'` an der Mehrdeutigkeit | Anlagen-Nummer auf zwei parallelen Zweigen zweifach vergeben |

## Negativbefunde

| Bereich | Ergebnis |
|---|---|
| Geteilte Lesung (Plan §4-Rückführungs-Bedingung „keine Refaktur der Konsum-Lesung“) | geprüft, ohne Befund — die Treiber-Lesung ruft `konsum` am Treiber genau einmal (`grep -n 'mutate-keys.sh' harness/tools/mutate.sh` → Aufruf-Zug nur in `skip_fahrende`, Zeile 801; die übrigen Treffer sind Schreiber- und Kommentar-Einheiten), und das `mutate-keys.sh`-Delta dieser Range ist ohne Kommentarzeilen leer (`git diff | grep -cE '^[+-][^#]'` → 2, die Diff-Header). Keine zweite Deckungs-Implementierung, die Lesung wurde nicht umformuliert. |
| Naht-Form (Zeilen-Überlappung in `harness/tools/mutate.sh`) | geprüft, ohne Befund — Hunk-Orte disjoint: konsumfix-Fassung alt 1461/1481 (`stamp_keys_main`), isolationtraeger alt 392 (`prepare_isolation`) und alt 2604 (`isolation_kopien`-Zug, ersetzt den Worker-Kopier-Block), dieser Zug insertiert alt 2499–2521. Kein Zug berührt die Zeilen eines anderen (Hunk-Köpfe gelesen). |
| Kollisions-Form (Anlagen-Nummern im Branch und gegen die Parallel-Zweige) | geprüft, ohne Befund — 885–889 je Zweig einmalig (`ls-tree`-Sätze der drei Bäume gegeneinander gehalten); Fallnamen tragen keine Glob-Metazeichen (`ls test/mutations | grep -cE '\*|\?|\[|\]'` → 0); die Doppelung 880 betrifft nur die zwei Nachbar-Zweige (F-3). |
| LP1 — reale Deckungs-Probe am Treiber (ohne FORCE) | geprüft, ohne Befund — am Tip-Bestand (0 Stempel) liest die geteilte Lesung alle fünf Fälle fahrend (`bash harness/tools/mutate-keys.sh --wurzel . konsum '<885…889>'` → alle Stämme, Exit 0), und der reale Teillaufer meldet keine SKIP-Zeile (5 ok / 0 Befund — LP2-Eintrag unten) — die Lesung liest „alles fährt“, wie der Plan je Erstbestand zusagt. |
| LP1 — Lesungs-Bruch-Zug | geprüft, ohne Befund — Stub-Lesung (Exit 1) bei **vorhandener** Deckung der Fälle: der Lauf meldet laut `mutate: Deckungs-Lesung brach — alle genannten Faelle fahren (fail-closed, MR-017).` und fährt beide Fälle (Basis-Zug und Fork starten; kein SKIP). Die Ausnahme-Überschrift des Bruchs (Datei fehlt) wurde am Wache-Treiber gelesen: `teillauf_fake` ohne kopierte Lesung, Bruchform Exit 127 — dieselbe Bruch-Klasse. |
| LP1 — Alle-decken-Zug | geprüft, ohne Befund — Probe in Kopie (`/tmp/revskip`): Stempel + gedeckter `test`-je-Check-Key für die fünf Fälle ⇒ `mutate: SKIP 5 von 5 … kein Fall-Lauf.`, **Exit 0**, der Basis-Zug startet gar nicht, `.harness/state/mutate-passed.key` weder angelegt noch verändert — der Beleg-Slot blieb unberührt. Stempel-Hinweis: der Wache-Form-Feld-Wert ist die `# verify:`-Form (`waechter test-bats`), nicht die Klasse — ein erst mit `waechter test` gebauter Stempel las die Lesung korrekt fremd→fahrend (fail-closed-Form, an keinem Wache gebunden). |
| LP2 — Teillaufer-Rot-Zug je Anlage, frisch je Tip-Hashes | geprüft, ohne Befund — `make mutate MUTATE_CASES='<885…889>'` am Arbeitsbaum: `mutate: 5 ok, 0 Befund(e)`, je Fall ein OK am benannten Wache (`885 … OK (17.60 s)` … `889 … OK (13.72 s)`, Klassen-Zeile `test-bats` je Fall), Beleg-Slot unberührt (`TEILLAUF 5 von 870 — kein Beleg`), Baum exakt (`git status --porcelain` → 0). Die fünf Anlagen am Tip tragen die Hashes `22f6b522` (885), `117aabff` (886), `581f8583` (887), `45644d46` (888), `904044bb` (889) — `sha256sum test/mutations/<fall>.sh`; die im Übergabe-Bericht genannten Hashes (885, 889) sind genau diese, kein Drift zwischen Bericht und Baum. |
| LP2 — MR-071/MR-090-Anker der Anlagen | geprüft, ohne Befund — je Anlage ein `sed`-Anker gegen den heutigen Quell-Bestand, greift-Fahrt im LP2-Lauf bestätigt 5/5 (ein verfehlt-Anker bricht im Teillaufer laut); `# files: harness/tools/mutate.sh` je Fall, Anker-Referenz am Commit je MR-090 (`make mutate-greift` läuft je gedecktem Satz im Gates-Stempel). |
| LP2 — SC2016-Form-Änderung (25252bee) | geprüft, ohne Befund — die Fassung wechselte von einzeiligen `sed 's/…'` zu Doppelquote-Form `sed "s,…,…,"`; die Mutations-Muster (nach Shell-Unescape) sind unverändert (Diff der zehn sed-Zeilen je Fall einzeln gelesen), und greift 5/5 frisch. |
| LP3 — Sensor-Doku je §3.7 | geprüft, ohne Befund — der Deckungs-Satz steht einmal: `harness/sensors/mutate.md` §Skip-Lesung trägt die Koherenz-Klausel am Ort („der Deckungs-Satz steht einmal — in `ADR-0116` Festlegung 4; dieser Abschnitt trägt die Lauf-Auswertung, keine zweite Form-Definition“); die SKIP-Meldung ist wörtlich (mit Auslassungs-Doku-Form) deckungsgleich mit dem Treiber-Satz („Die geskippeten Faelle misst dieser Lauf NICHT …“), die Grenze „Was kein Wächter hält“ (kein Sensor hält CI-konsum und Treiber-Lesung gegen denselben Commit) ist als Grenze-Klasse aufgeschrieben mit ihrer Folge („jeder fail-closed“) — nicht still hängend. |
| Kennungs-Zuordnung per Token-Grenze (Zugehörigkeit per Teilzeichenkette) | geprüft, ohne Befund — die neue `frisch_seen`-Zuordnung liest mit Token-Begrenzung beidseitig (`case "$frisch_seen" in *" $n "*` mit führendem Leerzeichen initial und nach jedem Append) — ein fremder Wert, der einen genannten enthält, kann als Token nicht kippen. Gefahren: Lesungs-Eingabe „`skippt`“ (Suffix-Kennung) bricht laut an Mehrdeutigkeit (878/879/885) und fährt — kein stiller Zerfall; Fallnamen ohne Glob-Zeichen, die Token-Form des `case`-Musters liest Stämme exakt. |
| Gates frisch je Tip (Prüfpunkt 6) | geprüft, ohne Befund — `make gates` am Arbeitsbaum (fb741871): `gates: SKIP — der je-Check-Stempel deckt den vollstaendigen Satz: environment-check baseline-verify docs-check-host lint build test shell-lint ci-lint comment-claims register-ausgang mutate-greift host-bin span-check (ADR-0108 Festlegung 3).` — voller je-Check-Stempel-Satz, keine Teildrift; Stempel-Bindung `gates-passed.head = fb741871d950b137b2bc0d33addc3baf9b6052d5`. |

## Summary

| Kategorie | Anzahl |
|---|---|
| HIGH | 0 |
| MEDIUM | 0 |
| LOW | 1 |
| INFO | 2 |

**Finding-Klassen dieses Laufs:** Gate-Index-Zeile liest am Treiber-Skip vorbei · Skip-Reach (nur Teilläufe) nicht ausgeschrieben · Anlagen-Nummer auf zwei parallelen Zweigen zweifach vergeben

## Verdikt

**Merge-blockierend:** nein — kein HIGH/MEDIUM; die drei Findings sind Doku-/Naht-Niveau.

**Übergabe:** Findings an den Implementer (F-1 kostet eine Zeile; F-2 ist eine Doku-Ergänzung am `mutate.md`-Abschnitt; F-3 ist eine Union-Notiz für die zwei Nachbar-Zweige, nicht für diesen Slice). Die Klassen gehen in die Slice-Closure §7. Die LP2-Rot-Fahrten (5 ok / 0 Befund, je Fall am benannten Wache) stehen als Übergabe-Beleg neben dem des Implementers; der reale Teillaufer lief Exit 0.
