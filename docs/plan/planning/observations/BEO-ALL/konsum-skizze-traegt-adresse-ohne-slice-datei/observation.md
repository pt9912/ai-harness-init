# Konsum-Skizze trägt eine Adresse ohne Slice-Datei

**Sub-Area:** Mutations-Treiber und Fall-Anlagen

[EADR-0120](../../../../adr/0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md)
Festlegung 5 nennt als Konsum-Adresse der Wächter-Fälle (b-1)/(b-2) samt
README-Zelle die Kennung `slice-mutate-vorlauf-je-driftfaecher-v1`; im
Planning-Baum tritt keine solche Slice-Datei auf
(`grep -rl 'mutate-vorlauf-je-driftfaecher-v1' docs/plan/planning/` →
nur der Verweis im eigenen Slice-Plan, keine Datei unter `open/` oder
`next/`). Der Nehmer ist damit keine Adresse im Planning-Baum
(Modul 5 §Ein Slice, dessen Gegenstand ein anderer übernimmt,
Bedingung 1): die Klasse aus der Konsum-Skizze ist adressiert, kann aber
nicht übernommen werden, bis die Datei eröffnet.

## Benannt, nicht gezählt

Erst-Anlage an der Risik-Stelle (`Risiko 3` des Slice-Plans
`slice-mutations-vorlauf-split-v1`, Kennung, liegt in
`docs/plan/planning/done/`); das Auftreten war kein Teil eines
abgeschlossenen Vorgangs, der die Klasse traf — gezählt wird mit einem
eigenen Vorgang erst ein Auftreten über einen geschlossenen Slice oder
eine Welle. Eine Beleg-Datei unter `evidence/` fehlt, bis ein
abgeschlossener Vorgang das Vorkommen trifft.
