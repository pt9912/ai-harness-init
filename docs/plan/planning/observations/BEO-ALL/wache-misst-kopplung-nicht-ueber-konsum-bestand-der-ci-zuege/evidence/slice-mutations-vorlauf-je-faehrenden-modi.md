**Vorgang:** slice-mutations-vorlauf-je-faehrenden-modi

**Fund:** Risiko 2 des Plans (§6, Punkt 2): die Wache hält die
Reihenfolge-Kopplung von Skip-Lesung und Basis-Zug an der `Basis-Zug`-Meldung
des Treiber-Zugs; der Konsum-Schritt der CI
([`harness/tools/mutate-keys.sh`](../../../../../../../harness/tools/mutate-keys.sh)
`konsum`) liest je Shard einen eigenen Stempel-Stand — kein Wächter hält die
zwei make-Züge gegen denselben Commit. Die Grenze steht benannt in
[`harness/sensors/mutate.md`](../../../../../../../harness/sensors/mutate.md)
§Skip-Lesung (*Was kein Wächter hält*) — dieselbe zwei-Züge-Lage. Ausgang
*weiter offen* je Closure.
