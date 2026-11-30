**Vorgang:** slice-mutate-isolation-traeger
**Fund:** die Isolations-Ausschluss-Menge `ISOLATION_EXCLUDES=(./.harness/state)`
(`harness/tools/mutate.sh`) entzahnte die Kopie-Ebene des Mutations-Treibers
selbst: die 65 `# verify: full-smoke`-Fälle fielen je Kopie am Gates-Zug
(„Kotlin-Gate kaputt“, Verdikt „AUSGANG BAUM“ statt der Ursache „Kopie ohne
Carrier“), während derselbe Baum direkt (`make full-smoke`,
`make full-smoke-host`) am Stand `09b408d3` zweimal Exit 0 fuhr — Ursache
kopie-seitig, das Fall-Grün am Baum trug die Differenz nicht. Erstlauf:
862 Fälle, 10 Worker, 0 gefärbt, 0 Stempel — die Kopie-Ebene stand still,
und kein Sensor am Treiber hielt das. **Grenze der Zuordnung:** hier
entzahnte die Isolation nicht einen bestehenden Mutations-Wächter, sondern
den Carrier-Leser der Stufen selbst, die die Wächter tragen — gezählt als
Klasse (die Isolations-Ebene macht eine gemessene Stelle unter ihr stumm,
bevor die Prüfung urteilt), Wirkung und Gegenmaßnahme (Wächter der
betroffenen Stelle nach jedem Isolations-Umbau gegen ihre Fälle neu fahren)
wie im Eintrag; wer die Klasse enger liest, zählt diesen Beleg nicht.
**Stand der Mechanik:** behoben am Abgeber-Slice (Carrier je Kopie, drei
Wachen in `test/mutate-driver.bats`, Fälle 890/891); die Klassen-Regel
selbst ist damit nicht verkörpert — Ausgang „geplant“ je
`slice-isolations-umbau-faehrt-waechter-neu-und-nennt-die-ursache` in
`state.md` dieses Eintrags.
