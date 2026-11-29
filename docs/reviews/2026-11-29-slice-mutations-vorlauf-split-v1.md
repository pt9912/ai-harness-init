# Review-Report: slice-mutations-vorlauf-split-v1 — 2026-11-29

**Review-Art:** Code — geprüft gegen den Slice-Plan (LP1–LP3) und
ADR-0120 (Accepted) nach `.harness/skills/reviewer.md` @ 2.3.0; NICHT gegen
die DoD-Abhakung (Verifier, Modul 11).

**Gegenstand:** `96c22aeb` (Zug 1 + Zug 2) und `39e03a0f` (Anlagen-Nachzug
653/654) auf dem Zweig `slice-mutations-vorlauf-split-v1`;
Range `e0d0216d..39e03a0f`. Arbeitsbaum `/Development/ai-harness-init-vorlauf`.

**Modell:** GLM-5.3-Flash · **Datum:** 2026-11-29

**Eingangs-Kontext:**

- Slice-Plan `slice-mutations-vorlauf-split-v1` (in-progress)
- ADR-0120 (Accepted; Teil-Supersede von ADR-0114 Festlegung 1 samt
  Festlegung-5-Prämisse), ADR-0114 Festlegung 2 (env-Auszug, in Kraft),
  ADR-0116 Festlegungen 3–4, ADR-0111 Festlegung 5
- `LH-QA-01`, `LH-QA-02`, `MR-017`, `MR-071`, `MR-090`, `MR-059`
- `AGENTS.md` §3 (Hard Rules)

## Findings

| ID | Kategorie | Befund | Quelle | Pfad | Verifizierbar | Klasse |
|---|---|---|---|---|---|---|
| F-1 | HIGH | Der Basis-Zug deckt in einem Lauf, dessen `used_modes` `test-bats` und `test-go` als **Einzeltoken** trägt (der Bestand führt 166 Fälle mit `# verify: test-go` und 143 mit `# verify: test-bats` — exactly der Normal-Vollsweep), nur **eine** Stufe: das `case`-Konstrukt weist genau einen Zweig zu, `*" test-bats "*` schlägt zuerst, `test-go` wird nie angehängt — die Zug-Zusage „ein roter Baum bricht hier vor der ersten Mutation" (ADR-0120 Festlegung 1, `make test-bats` und `make test-go` ganz) trägt für test-go im Standardlauf nicht. Mitigation bleibt wirksam und ist hier benannt: der Fall-Zug misst die Ziel-Stelle je Fall vor der Mutation, und Fallback-Fälle ziehen den faulen Stufen-Vorlauf je Kopie; der ADR-Festlegung-1-Schnitt (Basis-Baum-Beleg je Lauf, fail-closed vor der ersten Mutation) fällt für test-go trotzdem still aus. Der eigene Kommentar („die Einzelmodes je ihre") widerspricht dem Code ebenfalls. | ADR-0120 Festlegung 1 · ADR-0114 Festlegung 1 (Teil-Supersede-Form) | `harness/tools/mutate.sh` — `case "$used_modes" in *" test "*)…; *" test-bats "*) basis_zuege=(test-bats); …` (Commit 96c22aeb) | ja — ein Boundary-Test über `used_modes=" test-go test-bats "` (bzw. ein echtes Teilläufe mit je einem go- und einem bats-Fall) würde die Meldung `Basis-Zug einmal vor dem Fork (Kopie 1) — test-bats` mit fehlendem test-go zeigen; kein Test fährt diese Kombination, der ADR-Fitness-Test nutzt nur den kombinierten Modus `test` | „Basis-Zug deckt im Einzeltoken-Mix nur eine Stufe" |
| F-2 | MEDIUM | Die neu eingespeiste Anlage des Falls 653 bricht das Ziel-Skript am Parse-Abbruch, nicht in der behaupteten Ursache: das `.*` ihres sed konsumiert die einzeilige Form `if [[ … ]]; then printf …; fi` samt `fi`, das Skript trägt danach `if true; then` ohne `fi` — Bruchprobe `bash -n` über einer Kopie: Exit 2, `syntax error near unexpected token 'done'` (Zeile 110). Das Rot des Falls trägt damit nicht die behauptete Ursache („sie auf immer wahr gestellt, wählt jeder geänderte Pfad jeden Fall"); jede Ursache, die das Skript unbrauchbar macht, färbt gleichlautend. Die Schwester-Anlage 654 ist in derselben Probe sauber (Exit 0, Bedingung → `if false; then`, Körper und `fi` bleiben). | `AGENTS.md` §3.6 (das Rot trägt die behauptete Ursache) · `MR-071` | `test/mutations/653-mutate-auswahl-waehlt-alles.sh` — `s/if \[\[ ".f" =~ ..muster.*/if true; then/` | ja — `make mutate MUTATE_CASES=653` färbe rot, aber aus dem Parse-Abbruch; eine Probe über `bash -n` einer Zielskript-Kopie mit angewandter Mutation zeigt es ohne Lauf | „Mutations-Anlage bricht die Quelle statt die Zusicherung (Rot ohne behauptete Ursache)" |
| F-3 | MEDIUM | Der Fall der „kein Treffer"-Filters bleibt ungewollt auf der Treiber-Ebene: `narrow_case` kennt die Treffermenge nicht, ein `# expect:`-Text, der kein bats-Test-/Go-Test-Namen trifft, fährt im Wächter-Vorlauf **still grün** (`bats -f`/`go test -run` über leerer Treffermenge → Exit 0); laut wird es nur post mutationem am `report_fail` („blieb GRUEN"). Kein Test fährt diesen Grenzwert, und der Kopf-Kommentar von `narrow_case` nennt gerade diesen Fall als fail-closed-gerichtet („ein Filter, der NICHTS trifft, würde im Wächter-Vorlauf still grün stehen …") — an dieser Stelle steht er tatsächlich vakuumgrün; die Loudness entsteht erst an der anderen Stelle im Zug. | `AGENTS.md` §3.6, §3.7 · `LH-QA-01` | `harness/tools/mutate.sh` — Kommentar von `narrow_case` („FAIL-CLOSED in beide Richtungen …") und `sensor_lauf` | ja — ein Bats-Test über eine Fallanzeige mit garantiert nicht-schneidendem Filter, vor dem rote Post-Form und die vakuumige VOR-Grün-Messung benannt (Positiv-Sonde: ein zweiter Fall über einem nicht-leeren Treffer im selben Test) | „Zusicherung über einer Menge, die leer sein kann — kein Wächter" |
| F-4 | LOW | Die 99-Pfad-Gleich-Wache hält dieselbe Fallmenge gegen eine **nachgebaute** Referenz der alten Einlese-Form im Test (`ref_einlese`), nicht gegen den realen Vorgänger-Stand — der läge am realen Pin unter `git show e0d0216d:harness/tools/mutate-auswahl.sh` vor; die Referenzkopie im Test kann drift, ohne dass ein Sensor sie am git-Stand hält. Die Messung selbst (Byte-Gleichheit der Fallmenge, 99 Pfade, Direkt-/Muster-/Nicht-Treffer gemischt) ist deckend. | `AGENTS.md` §3.6 (Wächter über einem nachgebauten Pin) | `test/mutate-auswahl.bats` — `ref_einlese` in der Heredoc-Referenz | ja — ein Mutations-Fall gegen die Referenz-Heredoc im Test würde die Wache rot zeigen, keiner existiert; am realen Pin gezogen würde die Differenz sichtbar | „Gleich-Wache hält gegen ein nachgebautes Zitat statt den realen Vorgänger-Stand" |
| F-5 | INFO | Zug 3 (Nachzug) kam ohne Diff: der Plan führt zwei update-Zeilen (`harness/tools/mutate.sh` — Nachzugs-Zug, `test/mutate-keys.bats`), der Commit-Bestand ändert beide nicht; die Commit-Nachricht nennt es als „bestätigt". Die Form-Zusagen (Konsum liest `mutate-ergebnis.txt`, Push je Ref-Namen mit Form-Namen-Kontrolle) stehen unverändert im Bestand — Plan-vs-Code-Diff für den Verifier: Zug 3 wurde nicht geändert, nur bestätigt. | Maintainability | `harness/tools/mutate-auswahl.sh` (Konsum/Form-Namen unverändert) | nein — kein eigener Sensor; Träger ist der Plan-vs-Code-Vergleich des Verifiers | „Plan-Zeile ohne Diff-Deliverable (bestätigt statt geändert)" |
| F-6 | INFO | Die Wanduhr-Kante der Auswahl (drei hängende Läufe über 400 s, Exit 124 je Wache, 99 geänderte Pfade) steht als Befund-Geschichte im Anlagenkopf und in der Sensor-Doku; die Gleich-Wache misst ausdrücklich die Menge, nicht die Wanduhr („Gemessen wird die Menge, nicht die Wanduhr") — die Grenze ist am Ort benannt, kein stilles Grün; kein Wächter hält eine Laufzeit-Obergrenze der Auswahl. | Maintainability | `harness/tools/mutate-auswahl.sh` — Kopf von `faelle_ueber`; `test/mutate-auswahl.bats` | nein — dokumentierte Annahme; ein Laufzeit-Wächter existiert nicht und wird hier nicht behauptet | „Leistungs-Zusage ohne messenden Wächter, Grenze am Ort benannt" |

## Negativbefunde

| Bereich | Ergebnis |
|---|---|
| LP1 — fail-closed bei leerer/mehrzeiliger `# expect:`-Zeile | geprüft, ohne Befund — `narrow_case` fällt auf den Stufen-Zug zurück (Test 88 „faellt … zurueck (kein Target)", Exit 1 je Form); der Befund der leer-Treffer-Filters steht separat als F-3 |
| LP1 — env-Auszug an jedem neuen inneren Zug (ADR-0114 Festlegung 2) | geprüft, ohne Befund — `sensor_lauf` trägt denselben `env -u MUTATE_*`-Satz samt Carrier-Pfad wie der make-Zug (Test 85 „haelt den env-Auszug ein und den Carrier"); der Basis-Zug läuft über `green_prerun`, dessen make-Zug den env-Auszug unverändert trägt |
| LP1 — Fall-Zug am benannten Wächter, vor grün, nach rot am selben Text | geprüft, ohne Befund — Tests 83/84 (Rot vor der Mutation meldet laut mit Logs-Tail), 82 (kein `make`-Aufruf, Target-Tiefe), 90 (Fallback fährt den Stufen-Zug über `make`); Form-Matched über `form_matched` am selben `# expect:`-Text (Bestand unverändert) |
| LP1 — Basis-Zug einmal je Vollauf fail-closed | geprüft mit Befund — die Kanten-Hälfte „beide Stufen" trägt im Einzeltoken-Mix nicht (F-1); die kombinierte Form (Modus `test`) ist gehalten (Test 91, Meldungs-Form deckungsgleich mit `green_prerun`) |
| LP2 — Fallmenge byte-gleich zur Einlese-Form | geprüft, ohne Befund — Test 25 (99 Pfade, 40 Fall-Fixtures, Direkt-Treffer `test/mutations/faell-3.sh`, Nicht-Treffer `test/mutations/fehlt.sh`, Muster-Treffer, Nicht-Treffer `src/nichts-trifft.sh`); die Quelle der Referenz ist der Befund F-4 |
| LP2 — Wanduhr-Kante | geprüft — Befund F-6 (Grenze benannt, kein messender Wächter) |
| Anlagen-Naht `39e03a0f` (653/654) | geprüft mit Befund — Anker je genau einmal (`# expect: auswahl: …` ↔ derselbe `@test`-Name, jede Form 1 Treffer); 654-Zahn sauber in der Bruchprobe; 653-Zahn cause-blind (F-2) |
| Kommentarform §3.7 je neuen Block | geprüft, mit einer Ausnahme — `narrow_case`/`sensor_lauf`/Anlagenköpfe tragen Indikativ, Zielort- und `· seit slice-mutations-vorlauf-split-v1`-Form; die `mutate.md`-Zellen („Der Grün-Vorlauf in zwei Zügen", diff-geleitete Auswahl) decken den Code einschließlich der Abbruch-Meldungs-Form von `green_prerun` wörtlich; der fail-closed-Satz im `narrow_case`-Kommentar ist die Ausnahme (F-3) |
| `make comment-claims` | geprüft, ohne Befund — 114 Dateien, 0 Befund(e) |
| `make shell-lint` | geprüft, ohne Befund — OK (auch `bats-lint: 68 test/*.bats`) |
| `make test-bats BATS_TARGET=test/mutate-driver.bats` | geprüft, ohne Befund — 91 ok, 0 not ok |
| `make test-bats BATS_TARGET=test/mutate-auswahl.bats` | geprüft, ohne Befund — Exit 0 |
| Arbeitsbaum-Rest der Bruchproben | geprüft, ohne Befund — die Proben dieses Laufs liefen unter `/tmp/rev653/` (Ziel-Skript-Kopien), kein Rest im Baum; der Baum trug Vor-Bestand des Implementers:vier geänderte Gate-Stempel-Keys und ein uncommittetes Modusbit (`100644→100755`) an `harness/tools/mutate-auswahl.sh` — Bestand führt die Datei seit dem Vor-Diff als 644, der Aufruf läuft über `bash` je `Makefile` (Target `mutate-auswahl`), das Bit ist ohne Wirkung |

## Summary

| Kategorie | Anzahl |
|---|---|
| HIGH | 1 |
| MEDIUM | 2 |
| LOW | 1 |
| INFO | 2 |

**Finding-Klassen dieses Laufs:**
„Basis-Zug deckt im Einzeltoken-Mix nur eine Stufe" ·
„Mutations-Anlage bricht die Quelle statt die Zusicherung (Rot ohne behauptete Ursache)" ·
„Zusicherung über einer Menge, die leer sein kann — kein Wächter" ·
„Gleich-Wache hält gegen ein nachgebautes Zitat statt den realen Vorgänger-Stand" ·
„Plan-Zeile ohne Diff-Deliverable (bestätigt statt geändert)" ·
„Leistungs-Zusage ohne messenden Wächter, Grenze am Ort benannt"

## Verdikt

**Merge-blockierend:** ja — F-1 (Verstoß gegen ADR-0120 Festlegung 1 im
Standard-Vollsweep) blockiert; F-2/F-3 sind vor Merge zu klären (F-2: Anlage
so einspeisen, dass `fi` bleibt, oder den Kopf auf die tatsächliche Ursache
umschreiben; F-3: Grenzwert-Test oder Kopftext korrigieren). F-4/F-5/F-6 sind
Übergabe, kein Block.

**Gefahrene Sensoren:** `make test-bats` je BATS_TARGET (mutate-driver,
mutate-auswahl), `make shell-lint`, `make comment-claims`, Bruchproben am
Ziel-Skript über Kopien (`bash -n` je Anlage 653/654), `make gates` am Ende
dieses Laufs — Exit 0 als SKIP über dem je-check-Stempel-Satz
(ADR-0108 Festlegung 3: environment-check baseline-verify docs-check-host
lint build test shell-lint ci-lint comment-claims register-ausgang
mutate-greift host-bin span-check).
