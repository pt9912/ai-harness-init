#!/usr/bin/env bash
# files: harness/tools/mutate.sh
# expect: stamp-keys: die Zeit-Tabelle des Lauf-Endes skippt — je Sensor, je Fall und die Gruen-Vorlauf-Zeilen
# verify: test-bats
#
# Nimmt den Zeit-Tabelle-Zweig der Konsum-Lesung: die report_times-Zeilen des
# echten Host-Laufs (je Sensor mit 'n=… summe=…', je Fall mit Dauer und die
# Gruen-Vorlauf-Bilanz) fallen ohne den Zweig durch alle Lesungen in den
# else-Zweig und brechen an der unlesbaren Zeile laut — der Konsum haette die
# zugesagte Host-Eingabe-Form je echtem Lauf verweigert. Der Waechter
# "stamp-keys: die Zeit-Tabelle des Lauf-Endes skippt — je Sensor, je Fall und
# die Gruen-Vorlauf-Zeilen" in test/mutate-keys.bats faerbt am laut-Befund rot.
# Anlage misst den sed-Anker gegen den Quell-Bestand (MR-071: die OR-Kette steht
# genau einmal); Anker am Commit (MR-090).
set -euo pipefail
sed -i "s,elif \[\[ \"\$line\" =~ \$re_zeit_sensor \]\] || \[\[ \"\$line\" =~ \$re_zeit_fall \]\] || \[\[ \"\$line\" =~ \$re_zeit_vorlauf \]\]; then,elif false; then," harness/tools/mutate.sh
