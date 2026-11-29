**Stand:** verkörpert

Zähler 3 (`ls evidence | wc -l`), an der Schwelle: ein Teillauf mit
`verify: test-bats` kann seinen Grün-Vorlauf nicht abschließen, solange die
`MUTATE_CASES`-Umgebungsvariable in die hermetische bats-Suite wirkt
(`teillauf_fake`/`greift_main`-Fixtures in `test/mutate-driver.bats` lesen
dieselbe Variable) — der Fall selbst trägt seine Rot-Form am direkten
`BATS_TARGET`-Lauf, der Treiber liest „ohne Ergebnis“. Zweites Auftreten im
Vorgang `slice-stamp-records-konsum-v1` (Verify-Befund B-1): der
dokumentierte Teillauf-Aufruf `MUTATE_CASES='<fälle>'` selbst bricht im
Grün-Vorlauf an demselben Wrapper-Fall; Beleg und Folge-Slice
`slice-mutate-cases-leakt-nicht-am-teillauf` stehen in der Evidence-Datei.

Zielort: [`harness/sensors/mutate.md`](../../../../../../harness/sensors/mutate.md) — Absatz
„Die Auswahl erreicht nur die Fall-Wahl“ (env-Auszug an jedem inneren make-Zug je
[`ADR-0114`](../../../../../../docs/plan/adr/0114-mutations-gruen-vorlauf-je-driftfaecher.md)
Festlegung 2). Herkunfts-Anker: `· seit slice-mutate-cases-leakt-nicht-am-teillauf`
(Paarung (a) je §7 des Slices in `done/`). Zähler 4 (`ls evidence | wc -l`), der
vierte Beleg ist der Vorgang selbst.
