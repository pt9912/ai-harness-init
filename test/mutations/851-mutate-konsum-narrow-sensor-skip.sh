#!/usr/bin/env bash
# files: harness/tools/mutate-keys.sh
# expect: konsum: ein narrow_sensor-Fall faehrt auch bei deckendem Stempel (c-2)
# verify: test-bats
#
# Entfernt die Fahr-Pflicht der narrow_sensor-Klasse im Konsum in zwei Zuegen:
# die Waechter-Grenze liest als true und die Klasse liest fest als test — ein
# Fall ohne eigenen '# verify:'-Modus liest in einer Klasse mit
# baum-abgeleitetem Schluessel und skippt aus einem deckenden Stempel, obwohl er
# keinen baum-abgeleiteten Schluessel seiner Pruef-Klasse traegt (ADR-0116
# Festlegung 4; dieselbe Fahr-Pflicht wie ADR-0113 Festlegung 4: was keinen
# Schluessel traegt, skippt nichts). Der Wächter `konsum: ein narrow_sensor-Fall
# faehrt auch bei deckendem Stempel (c-2)` in test/mutate-keys.bats faerbt an
# der Fahr-Phase rot. Anlage misst jeden sed-Anker gegen den Quell-Bestand
# (MR-071: jede der beiden Zeilen steht genau einmal); Anker am Commit (MR-090).
set -euo pipefail
sed -i "s,\[ \"\$WAECHTER\" != \"narrow_sensor\" \] \&\&,true \&\&," harness/tools/mutate-keys.sh
sed -i "s,klasse=\"\$(klasse_check \"\$WAECHTER\")\",klasse=\"test\"," harness/tools/mutate-keys.sh
