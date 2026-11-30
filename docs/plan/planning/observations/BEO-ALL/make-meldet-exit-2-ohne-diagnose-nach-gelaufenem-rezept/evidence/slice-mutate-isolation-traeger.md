**Vorgang:** slice-mutate-isolation-traeger
**Fund:** ein GNU-make-Zug nach gelaufenem Rezept endete mit Exit 2 **ohne**
Diagnose — im Suite-Kontext des ersten Wache-2-Laufs mehrfach beobachtet
(Commit-Protokoll `0747b4db`), unmittelbar danach im selben Kontext nicht
mehr; Ursache offen. **Wirkung am Bestand:** die Negative-Seite der Wache 2
(`test/mutate-driver.bats`) hängt an der Diagnose-Ausgabe („not found“ /
„No such file“) — bliebe die Emission unter dieser Anomalie aus, würde die
Wache flackern statt laut rot zu begründen; die Wache misst deshalb Exec +
Output und leugnet die Exit-Klasse ausdrücklich, und der Sensor-Text nennt
die Exit-Klasse je Aufruf-Stelle (Review-Nachzug `1e08f3f0`, LOW F2).
**Kein gestrichen:** die Auslöser-Bedingung ist unbenannt, ein erneutes
Auftreten ist nicht ausgeschlossen — 1 Beleg, Stand offen.
