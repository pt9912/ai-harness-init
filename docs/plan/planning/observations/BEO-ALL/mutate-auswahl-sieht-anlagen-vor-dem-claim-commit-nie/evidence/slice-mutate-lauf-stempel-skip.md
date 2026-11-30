**Vorgang:** slice-mutate-lauf-stempel-skip
**Fund:** Die Fall-Anlagen 885–889 dieses Laufs liegen je Commits des
Arbeitsbaum-Zweigs (`87df7998`, `25252bee`) ohne Nähe zum Claim-Commit
(`fb3d2c44` je main) — die Range-Deckung war darum je Verifikation
hand-messend zu begleiten: `make mutate-auswahl` über der Frisch-Rotation
laut `TEILLAUF 5 von 870`, „5 ok, 0 Befund" (Beleg-Slot unberührt) —
geprüft am realen Treiber, kein Sensor hält die Range selbst. Die
Rot-Belege der Anlagen sind je Frisch-Rotation am realen Treiber gefahren;
der automatisierte Teillauf-Zug
([`ADR-0116`](../../../../../adr/0116-mutations-rot-stempel-je-fall.md)
Festlegung 3, über
`harness/tools/mutate-auswahl.sh`) sah die Anlagen diesmal, weil die Range
sie einschloss — kein Sensor hält die Range selbst; die Klasse „Anlage
außerhalb der erreichbaren Range" tritt damit zum dritten Mal nahe an die
Naht und bleibt ungewacht.
Grenze je `harness/sensors/mutate.md` §CI-Branch — „Range-Deckung eines
rekonstruktiven Nachzugs", `seit slice-mutate-lauf-stempel-skip`.
