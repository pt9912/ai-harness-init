# Rot-Stempel-Zug hält keinen eigenen Wächter

**Sub-Area:** `harness/tools/` (TOOLS)

Der Schreiber der je-Fall-Rot-Stempel-Klasse (`harness/tools/mutate.sh
--stamp-keys`,
[`ADR-0116`](../../../../adr/0116-mutations-rot-stempel-je-fall.md)
Festlegungen 1 und 3) schreibt und entzieht nur aus einem echten Vollsweep:
Ein Host-Vollauf, der ohne diesen Zug fährt, lässt einen veralteten
Rot-Stempel-Satz stehen, und ein `BEFUND`, dessen Entzug übersehen wird,
hält kein Wächter — die Aktualität des Bestands trägt allein der
Schreiber-Zug. Die Konsum-Lesung fährt fail-closed (veralteter Satz → die
Nacht fährt die gedrifteten Fälle, kein Befund wird geschluckt), aber kein
Sensor hält die Schreiber-Pflicht selbst.
