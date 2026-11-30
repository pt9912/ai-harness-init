# Der Worker des Mutations-Treibers räumt die Lock der Isolationskopie scheiternd — laut ohne Verdikt-Wirkung

**Sub-Area:** `*` (gesamtes Repo)

Beim Fall-877-Lauf des Mutations-Treibers meldete der Worker
`rmdir: failed to remove '…/run/light.lock'`: ein Aufräum-Zug an der Lock
der Isolationskopie scheitert laut, während Exit-Stufen und Bericht des
Laufs unberührt bleiben — keine Verdikt-Wirkung. Die Stelle liegt an der
Worker-Ebene des Treibers, außerhalb der `# files:` des auslösenden Vorgangs
(kein Befund gegen den Fall). Ein lauter Meldungs-Rest ohne Verdikt-Wirkung
an einer Schicht, deren Zweck die benannte Fehllage ist: ein künftiger
Debuggings-Lauf kann ihn als Befund lesen, ähnlich der Klasse
[`BEO-ALL/docker-aussetzer-im-vorlauf-wird-als-falscher-grund-gemeldet`](../docker-aussetzer-im-vorlauf-wird-als-falscher-grund-gemeldet/observation.md)
(Umgebungs-Rest statt Fall-Ausgang).
