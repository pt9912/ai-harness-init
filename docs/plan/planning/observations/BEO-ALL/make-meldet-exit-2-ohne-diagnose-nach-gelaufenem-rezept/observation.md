# Make meldet Exit 2 ohne Diagnose nach gelaufenem Rezept

**Sub-Area:** `harness/tools` (Mutations-Treiber, make-basierte Rezept-Züge)

Ein GNU-make-Aufruf nach gelaufenem Rezept kann mit Exit 2 enden, ohne eine
Diagnose zu tragen (Error-Zeile, Rezept-Ziel) — im gemessenen Fall im
Suite-Kontext mehrfach, unmittelbar danach im selben Kontext nicht mehr.
`make` ist der Träger der Gates- und Werkzeug-Rezepte: Ein Exit ohne
Grundtext ist für jeden Leser (Wache, Sensor, Bericht) ein Befund ohne
Ursache, und wer eine Exit-Klassen-Aussage über `make` behauptet, hat sie
unter der Anomalie nicht. Reaktion je Auftritt: die betreffende Wache misst
den Output (Exec + Diagnose-Ausgabe) statt des make-Exits und leugnet die
Exit-Klasse ausdrücklich; eine Exit-Angabe in Doku nennt den Aufruf.
