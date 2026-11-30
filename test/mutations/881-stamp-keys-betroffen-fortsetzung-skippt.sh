#!/usr/bin/env bash
# files: harness/tools/mutate.sh
# expect: stamp-keys: die Betroffen-Fortsetzung des Host-Baum-Abbruchs skippt — kein Fall-Urteil
# verify: test-bats
#
# Nimmt den Betroffen-Zweig der Konsum-Lesung: die zweispacige Fortsetzung der
# Host-Baum-Abbruch-Meldung ('  Betroffen: <dateien>', im Log mit 2>&1) faellt
# ohne den Zweig durch alle Lesungen in den else-Zweig und bricht an der
# unlesbaren Zeile laut. Der Waechter "stamp-keys: die Betroffen-Fortsetzung
# des Host-Baum-Abbruchs skippt — kein Fall-Urteil" in test/mutate-keys.bats
# faerbt am laut-Befund rot. Anlage misst den sed-Anker gegen den Quell-Bestand
# (MR-071: die Form steht genau einmal); Anker am Commit (MR-090).
set -euo pipefail
sed -i "s,elif \[\[ \"\$line\" =~ \$re_betroffen \]\]; then,elif false; then," harness/tools/mutate.sh
