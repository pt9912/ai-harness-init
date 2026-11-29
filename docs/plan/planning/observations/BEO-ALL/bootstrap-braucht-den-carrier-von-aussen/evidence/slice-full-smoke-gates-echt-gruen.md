**Vorgang:** slice-full-smoke-gates-echt-gruen
**Fund:** Review 2026-11-29 (F-1, HIGH) — die emittierte modul-scoped
Rezept-Auswahl machte den a-check-Carrier zum unbedingten Default: hinter
`A_CHECK_CARRIER ?= .harness/state/bin/a-check` (`internal/emit/archgate.go:93`)
ist `$(if $(A_CHECK_CARRIER),…)` immer truthy — docker ist nur über eine
explizit leere Umgebungsvariable erreichbar, und eine fehlende Ablage am
Default-Pfad bricht mit sh-Exit 127 („…/a-check: not found"), statt auf die
Bild-Form zurückzufallen. Bruchprobe an einer Rezept-Kopie unter `/tmp`
(make 4.4.1): ohne env Exit 127, mit leer env der docker-Zweig, mit echtem
Carrier Exit 0 — derselbe Bruch trägt die Besorgungs-Lücke dieser Klasse
auf dem Carrier-Weg: das Rezept fragt die Variable, nicht die Ablage.
Behoben in derselben Review-Runde (Nachzug je `390bff5d`/`ad306c3a` — die
Arch-Gate-Selektion trägt je Modul-Pfad in je Fragment, Fall 847).
