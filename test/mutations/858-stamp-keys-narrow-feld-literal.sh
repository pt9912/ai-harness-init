#!/usr/bin/env bash
# files: harness/tools/mutate.sh
# expect: stamp-keys: ein Fall ohne '# verify:' traegt waechter narrow_sensor (ADR-0116 Festlegung 1)
# verify: test-bats
#
# Stellt die narrow_sensor-Derivation des Schreibers wieder her: das waechter-Feld
# liest dann test-bats/test-go aus '# expect:', nicht das Literal narrow_sensor
# (ADR-0116 Festlegung 1: der '# verify:'-Wert der Anlage, sonst narrow_sensor) —
# die zwei Enden des Feldes driften, weil der Konsum (harness/tools/mutate-keys.sh
# menge_fall) bei fehlender '# verify:'-Zeile das Literal liest. Der Wächter
# "stamp-keys: ein Fall ohne '# verify:' traegt waechter narrow_sensor
# (ADR-0116 Festlegung 1)" in test/mutate-keys.bats fällt an der Rot-Phase.
# Anlage misst den sed-Anker gegen den Quell-Bestand (MR-071: die Zeile steht
# genau einmal); Anker am Commit (MR-090).
set -euo pipefail
sed -i "s,\[ -n \"\$verify\" \] || verify='narrow_sensor',verify=\"\$(narrow_sensor \"\$(sed -n 's/^# expect: //p' \"\$fall_file\")\")\"," harness/tools/mutate.sh
