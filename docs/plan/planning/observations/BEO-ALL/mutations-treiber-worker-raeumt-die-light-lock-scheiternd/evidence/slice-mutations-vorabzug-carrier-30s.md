**Vorgang:** [slice-mutations-vorabzug-carrier-30s](../../../../done/slice-mutations-vorabzug-carrier-30s.md)
**Fund:** Realer Fall-877-Lauf des Treibers am Prüfstand `361ac4de`
(2026-11-30): nach dem Grün-Ausgang meldete der Worker
`rmdir: failed to remove '…/run/light.lock'` — der Aufräum-Zug an der Lock
der Isolationskopie scheiterte laut. Exit-Stufen und Bericht blieben
unverändert (kein Verdikt-Effekt); die Stelle liegt an der Worker-Ebene des
Treibers, außerhalb der `# files:` des Slices.
