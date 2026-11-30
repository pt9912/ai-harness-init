# Verifikations-Bericht: slice-mutations-vorlauf-je-faehrenden-modi

**Rolle:** Verifier (Modul 11) · **Stand:** Arbeitsbaum `/Development/ai-harness-init-vorlauf-rest`, Zweig `vorlauf-rest`, HEAD `340ea9bd`, Diff `caf65fae..340ea9bd` · **Datum:** 2026-11-30

*(Wörtliche Übernahme des Verifier-Berichts der Übergabe; Ablage je Ablage-Regel unter der vollen Slice-Kennung.)*

## 1. Sensor-Lage

Die Mutations-Fall-Anlage läuft lokal am echten Treiber (1 neuer Fall, unter der Neun-Grenze je MR-091) — kein CI-Branch `mutate/…`, kein `mutate-ergebnis.txt` zu lesen, kein Mutate-Branch zu löschen; deckt mit MR-091.

## 2. Verdikte je DoD-Punkt (Plan §2)

**LP1 — Wache-Block hält die Reihenfolge-Kopplung: bestätigt.**

- Bestand geprüft: Ablauf in `harness/tools/mutate.sh` — Skip-Lesung (2605–2634, Ende mit `cases=("${verbleib[@]}")`) vor der `used_modes`-Ableitung (2668) und vor der `Basis-Zug`-Meldung (2789, `— ${basis_zuege[*]}, keine Mutation`); All-decken endet Exit 0 an 2632 vor Fingerabdruck (2638) und Isolation (2643). Die Wache (`test/mutate-driver.bats`, drei Fälle im `SKIP-Lesung`-Block) bindet genau diese Meldung.
- Happy-Fall grün als eigener Lauf (`bats -f 'driver: SKIP-Lesung — der Vorlauf nennt nur die Stufen der fahrenden Faelle' test/mutate-driver.bats` in der `/tmp`-Kopie `/tmp/vorlauf-verify/tree`, Klon bei `340ea9bd`, Carrier nach kopiert, Tree pristin) → Exit 0. Der Fixture-Test bestätigt an der exakten Meldung; der echte Treiber-Lauf nannte `— test-bats, keine Mutation`.
- **Rot-Beleg Anlage 894 am echten Treiber, eigener Lauf:** `make mutate MUTATE_CASES='894-vorlauf-modi-nur-fahrende'` in der `/tmp`-Kopie → `894-vorlauf-modi-nur-fahrende → der Vorlauf nennt nur die Stufen der fahrenden Faelle rot`, 16,6 s, `1 ok, 0 Befund(e)`, Exit 0, echte `Basis-Zug`-Meldung des Laufs `— test-bats, keine Mutation`.
- **Rot je Entzug-Form (eigene Läufe):** Form 1 (Anlage-sed `cases=("${verbleib[@]}")`→`true` am Treiber der Kopie) → Happy-Fall `not ok`, fehlend an Zeile 1702, genau der `grep -qF '… (Kopie 1) — test-bats, keine Mutation'`-Anker. Form 2 (Versetz-awk wie der dritte Wache-Fall) → Happy-Fall rot am selben Anker; der Versetz-Selbst-Mess-Fall bleibt unter dem Versetz-Entzug grün. Treiber-Suite in der Kopie davor: 112 ok (`grep -c '^@test'` → 112).
- Anlage-Form MR-071/MR-090: `grep -c 'cases=("${verbleib\[@\]}")' harness/tools/mutate.sh` → **1**; `# files:` eindeutig, `# expect:` nennt den Wache-Titel als Wortlaut-Filter, keinen Test als allein färbend.

**LP2 — Doku je `harness/sensors/mutate.md` §Skip-Lesung: bestätigt.** Kopplungs-Satz (Vorlauf-Modus je Skip-Lesung, nur Modi der fahrenden Fälle), Messstelle (`Basis-Zug`-Meldung), Rand-Formen am selben Ort (FORCE = volle Auswahl-Modi — deckt mit `if [ -z "${MUTATE_FORCE:-}" ]`; alle decken = Exit 0 ohne Vorlauf — deckt mit 2628–2632), Grenze am selben Ort. Modus-Aufzählung selbst gegen den Fächer abgeglichen: `test→test-bats test-go`, `test-bats`, `test-go`, übrige leere Stufen (mutate.sh 2761–2778); real vorkommende `# verify:`-Werte im Fall-Bestand: full-smoke 65, test-bats 160, test-go 167, shell-lint 3, smoke 2, ci-lint 1 — die Aufzählung deckt die Modusmenge, die Zusage ist nicht breiter als ihr Sensor. Herkunfts-Anker `· seit slice-mutations-vorlauf-je-faehrenden-modi` steht; `grep -rn '894-vorlauf'` nennt die Anlage an `harness/sensors/mutate.md:335` und `test/mutate-driver.bats:1556/1690`.

**`make gates` grün: bedingt (geerbter planning-drift, kein Slice-Defekt).** Der Zweig endet rot an genau einem Befund (`docs-check-host`: planning-drift — Roadmap „Nichts in Arbeit" bei drei Slices in `in-progress`); Basis `caf65fae` liegt vor dem Planner-Roadmap-Nachzug `8d3df9f5`, der die healende Zeile trägt; der Diff des Slices berührt die Roadmap nicht. Vollsweep nicht wiederholt (Nachbeleg eines Laufs, den der Review-Report am selben HEAD mit demselben Ein-Befund führt); die drei übrigen Checks einzeln, eigene Läufe im Arbeitsbaum:

- `make test` → Exit 0 (bats-Suite inkl. Treiber, `go test -count=1 ./...` alle Pakete ok)
- `make shell-lint` → Exit 0 (`bats-lint: OK — 68 test/*.bats`)
- `make mutate-greift` → Exit 0, `876 Fall/Faelle, 876 greifen, 0 Befund(e)`

**Review-Report unter `docs/reviews/` (volle Kennung im Dateinamen): bestätigt** (`docs/reviews/2026-11-30-slice-mutations-vorlauf-je-faehrenden-modi.md`, 0 HIGH / 0 MEDIUM / 0 LOW / 1 INFO, nicht blockierend).

**Doku-Update (LP2 berührt): bestätigt** — kein weiterer öffentlicher Vertrag im Diff (`git diff --name-only` → genau die drei Plan-Artefakte; `harness/README.md` unberührt).

**Closure-Notiz / Register / Risiko-Ausgänge / Paarungen: offen** — Plan §7 trägt Platzhalter; Planner-Closure, kein Defekt.

## 3. Plan-vs-Code (beide Richtungen)

- Code ohne Plan: keiner — `git diff --stat` nennt genau die drei Plan-Artefakte (`test/mutate-driver.bats`, `test/mutations/894-…`, `harness/sensors/mutate.md`); `harness/tools/mutate.sh` ist **nicht** im Diff (Plan-Zusage „kein Treiber-Zug" gehalten).
- Benannte Abweichung: Fall-Nummer 892 → 894 (Kollision mit Parallel-Slice `slice-stub-umbruch-kennungen-und-zeilenlaenge`, 892/893). Umbenennung als reiner Move `bf5a6962` (0 Zeilen, Rename-Detection greift — §3.3 geteilt), Verweis-Nachzug `340ea9bd`. Sonst keine Abweichung.

## 4. Wache-Block-Erwartungsgehalt

Happy-Fall bindet die exakte Meldung `mutate: Basis-Zug einmal vor dem Fork (Kopie 1) — test-bats, keine Mutation` (grep -qF) — und beide Entzug-Formen färben genau diese Bindung rot; die Meldung wächst unter Entzug auf `— test-bats test-go, keine Mutation`. Die Kopplung ist damit unter dem Versetz-Entzug rot — der Erwartungsgehalt trägt. Der Anker der Anlage greift am heutigen Quell-Bestand des Zweigs einmalig (grep → 1) und ist an `harness/sensors/mutate.md` und am Wache-Block-Kommentar verankert.

## 5. Offene Punkte für die Planner-Closure

1. **Risiko §6 Punkt 1 (Anlage trägt Rot nicht): entfallen** — mit dem Rot-Beleg am echten Treiber (eigener Lauf, §3.6-Form).
2. **Risiko §6 Punkt 2 (Wache misst Stempel-, nicht Konsum-Bestand der CI-Züge): weiter offen → Register** — die Zusage benennt am selben Ort ihre Grenze (`harness/sensors/mutate.md` §Skip-Lesung trägt die zwei-Züge-Lage), ein Register-Zug ist nicht geschehen; die Closure trägt ihn.
3. **Plan-Korrektur Fall-Nummer 892 → 894** in §§2/3 vor der Closure (Übergabe-Artefakt, kein Finding).
4. **F-1 (INFO, planning-drift am Branch):** nicht dem Slice zurechenbar; der Merge auf main tip bringt die healende Roadmap-Zeile mit.

*(Temporäre Prüf-Bäume geräumt; Arbeitsbaum unverändert — keine Commits, kein Register-Zug, kein Push der Verifier-Rolle.)*
