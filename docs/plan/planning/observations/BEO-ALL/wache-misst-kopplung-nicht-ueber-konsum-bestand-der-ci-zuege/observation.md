# Wache misst die Kopplung nicht über dem Konsum-Bestand der CI-Züge

**Sub-Area:** `harness/tools/` (TOOLS)

Die Reihenfolge-Kopplung des Grün-Vorlaufs — der Vorlauf-Modus-Satz leitet
sich je Skip-Lesung der Fall-Auswahl ab, vor der `used_modes`-Ableitung
([`harness/sensors/mutate.md`](../../../../../../harness/sensors/mutate.md)
§Skip-Lesung) — ist über dem Stempel-Bestand des Treiber-Zugs belegt: die
Wache (`test/mutate-driver.bats`, Blöcke „SKIP-Lesung“) und die Fall-Anlage
`894-vorlauf-modi-nur-fahrende.sh` halten die `Basis-Zug`-Meldung an dem
Stand, den der Treiber-Zug selbst liest. Der Konsum-Schritt der CI
(`harness/tools/mutate-keys.sh konsum`, `make mutate-konsum`) liest je Shard
einen eigenen Stempel-Stand; die zwei make-Züge laufen über denselben
Bestand ohne einen Sensor, der beide gegen denselben Commit hält — die
Grenze steht benannt in der Sensoren-Doku (`harness/sensors/mutate.md`
§Skip-Lesung, *Was kein Wächter hält*). Die Wache spannt den Konsum-Zug
nicht: ein Fall, dessen Anlage zwischen den beiden Zügen wechselt, liest
jeder Zug je für sich, jeder fail-closed.
