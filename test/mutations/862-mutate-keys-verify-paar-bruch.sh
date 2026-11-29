#!/usr/bin/env bash
# files: harness/tools/mutate-keys.sh
# expect: die zweite '# verify:'-Zeile bricht den Satzerzeuger — konsum faehrt den Fall (fail-closed)
# verify: test-bats
#
# Nimmt den Paar-Bruch an der verify-Hälfte weg: die zweite '# verify:'-Zeile
# liest dann als Lesung — sed sammelt beide Zeilen, WAECHTER ist mehrzeilig und
# liest in konsum fahrend (klasse_check traegt keinen multiplen Modus, MR-017),
# aber der Modus hash bricht nicht und die Bruch-Meldung fehlt (ADR-0116
# Festlegung 2: eine Anlage ohne lesbares '# files:'/'# verify:'-Paar bricht den
# Satzerzeuger, laut). Der Wächter "die zweite '# verify:'-Zeile bricht den
# Satzerzeuger — konsum faehrt den Fall (fail-closed)" in test/mutate-keys.bats
# fällt an der Rot-Phase. Anlage misst den sed-Anker gegen den Quell-Bestand
# (MR-071: die Zeile steht genau einmal); Anker am Commit (MR-090).
set -euo pipefail
sed -i "s,if \[ \"\$n\" -gt 1 \]; then,if false; then," harness/tools/mutate-keys.sh
