# Eine Teilersetzung lässt den Satzanfang weg — der Rest hängt als Junk am neuen Satz

**Sub-Area:** `BEO-ALL` (gesamtes Repo)

Ein Suche/Ersetzen über einem Teil eines Satzes nimmt den Satzanfang mit und lässt den Rest stehen;
im Ergebnis liest der Kommentar `Neuer Satz.: der Rest des alten Satzes`. Das Junk-Pünktchen und der
anhangende Rest sind Lesetext im Code-Kopf, und kein Sensor liest den Satzbau — docs-check prüft
Verweise, nicht Prosa. Die Fehlerrichtung ist *eine Teilersetzung hinterlässt einen bruchstückhaften
Satz an der Stelle, die sie berührt*.

## Benannt, nicht gezählt

[`kommentar-nennt-den-vorgang-seiner-entstehung-statt-der-stelle`](../kommentar-nennt-den-vorgang-seiner-entstehung-statt-der-stelle/observation.md)
trifft den Kommentar über seinen Inhalt (Herkunft statt Stelle); hier bricht der Kommentar über
seinen Satzbau. Die Klasse ist im Reviewer-Skill verkörpert (HIGH-Liste: „Kommentar trägt keine der
Kommentar-Klassen … bricht mitten im Satz ab, weil eine Teilersetzung den Rest stehen ließ") — der
Gehalt ist gezählt, nicht neu verkörpert.
