**Vorgang:** slice-mutations-auswahl-verify-klassse
**Fund:** Review F-1 (HIGH,
`docs/reviews/2026-11-30-slice-mutations-auswahl-verify-klasse.md`, Prüfstand
`21646ac0`): die KLASSEN-FORM-Erweiterung ließ den Kopf-Kommentar der
`BASIS`-Definition ohne Satzanfang zurück — die Zeile liest `ohne `KLASSE=`
bleibt die Diff-Form voreingestellt.: der Commit, der …`, das Junk-Pünktchen
hängt den Rest der alten Zeile an den neuen Satz. Kein Sensor liest den
Satzbau; der Review hat ihn über die bereits verkörperte HIGH-Zeile des
Reviewer-Skills gefangen und der Nachzug `2a4cc32c` hat den Satz voll
wiederhergestellt.
