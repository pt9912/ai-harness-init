**Vorgang:** slice-traeger-tag-nachzug-untergrenze-v1
**Fund:** Der Release-Schnitt `v0.11.0` (Tag `79eebb75`) fuhr die Klasse erneut — als
Zwei-Züge-Fluss: der Tag-Commit ging der Publikation voraus, der Pin-Commit (`c7cdbae5`)
folgte ihr; der `ci`-Lauf am Pin-Stand fetchte die bereits publizierte Fassung, kein 404.
Der Bruch der Klasse trat vorgelagert als Konsum-Folge der zurückliegenden Pin-Fassung auf:
die CI-Lauf-Messung am Stand `f6dd26c9` (Nehmer-Diagnose) brach am gepinnten `v0.10.0`-Träger
laut an der `[untergrenze]`-Sperre der `done/*/archive.zip`-Abgabe; die Konsum-Probe des
Verifier wiederholte dieselbe Kante am Nachzugs-Stand (`v0.11.0` fährt, `v0.10.0` bricht
laut). Die Konsum-Folge des einen Schnitt zurückliegenden Fragment-Defaults (Review F-2) hält
strukturell fort: der `v0.11.0`-Träger emittiert den `v0.10.0`-Tag-Pin
(`git show 79eebb75:internal/emit/templates/enforce/traeger.mk`, Zeile 25) — gehoben erst vom
nächsten Schnitt; ein Ziel, das er emittiert, fetcht die zurückliegende Fassung.
