# Das /proc-Fenster der Konkurrenz-Attribution ist ungemessen

**Sub-Area:** `harness/tools/`

Ein Konkurrenz-Fingerprint liest `/proc/<pid>/cmdline` einmal je Lauf-Start: ein
Nachbar-Treiber, der zwischen dieser Lesung und dem Fall-Start endet, wird
gemeldet, ohne dass er den Fall noch traf; ein zwischenzeitlich startender wird
nicht gemeldet, obwohl er den Fall trägt. Die Meldungs-Form behauptet keine
laufzeitnahe Präsenz — die Grenze trägt [`harness/sensors/mutate.md`](../../../../../../harness/sensors/mutate.md)
§Attribution („Grenze — das /proc-Fenster") am selben Ort.
