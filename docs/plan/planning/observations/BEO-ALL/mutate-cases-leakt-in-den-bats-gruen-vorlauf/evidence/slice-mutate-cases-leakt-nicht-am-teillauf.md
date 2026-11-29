**Vorgang:** slice-mutate-cases-leakt-nicht-am-teillauf
**Fund:** dieselbe Klasse am realen Treiber im Vorgang selbst: der dokumentierte Teillauf
`make mutate MUTATE_CASES='810-stamp-records-konsum-bricht-mit-meldung'` fiel vor der Lieferung
am Grün-Vorlauf (Wrapper-Fall `greift: ein Pfad, der Praefix …`, `not ok 1` — „nennt einen
unbekannten Fall“); nach dem Suite-Einstieg (`test/mutate-driver.bats`, Zug `cf64d5ce`) fährt
dieselbe Zeile `ok 1` je Richtung — Rot-Beleg je Richtung (Ist-Stand `not ok` / ohne Variable
`ok` / nach der Behebung `ok`), nachgelesen im Negativbefund-Block des Review-Reports
`docs/reviews/2026-11-29-slice-mutate-cases-leakt-nicht-am-teillauf.md` (LP1 ohne Befund).
**Ausgang der Klasse:** `verkörpert` — env-Auszug an jedem inneren make-Zug je
[`ADR-0114`](../../../../../../../docs/plan/adr/0114-mutations-gruen-vorlauf-je-driftfaecher.md)
Festlegung 2, Suite-Einstieg und Wächter-Fall
`849-teillauf-selektor-erreicht-den-inneren-make-zug-nicht` (je
[`MR-071`](../../../../../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand)/[`MR-090`](../../../../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit));
Anker `· seit slice-mutate-cases-leakt-nicht-am-teillauf` am Zielort `harness/sensors/mutate.md`
(Paarung (a), Nachzug nach dem `git mv` des Slices).
