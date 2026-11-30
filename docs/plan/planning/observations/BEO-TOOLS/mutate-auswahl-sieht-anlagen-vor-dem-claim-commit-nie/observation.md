# `make mutate-auswahl` sieht Fall-Anlagen vor dem Claim-Commit nie

**Sub-Area:** `harness/tools/` (TOOLS)

Der Fall-Katalog von `make mutate-auswahl` liest die Fall-Anlagen über der
Diff-Range `Claim..HEAD`. Anlagen, die in einem Commit liegen, dem der
Claim-Commit vorausging (derselbe Arbeitsbaum, Anspruch nachträglich oder im
Nachzug gesetzt), sind dieser Range unsichtbar: `faelle` bleibt leer, der
Aufruf endet Exit 0 — der automatisierte Teillauf-Rot-Zug
([`ADR-0116`](../../../../adr/0116-mutations-rot-stempel-je-fall.md)
Festlegung 3) läuft für sie nicht, und der Rot-Beleg trägt über die
handgefahrenen Einzellauf-Züge und die Nacht-Vollaufsweeps. Kein Sensor hält
die Sichtbarkeits-Grenze.

## Benannt, nicht gezählt

— (keine)
