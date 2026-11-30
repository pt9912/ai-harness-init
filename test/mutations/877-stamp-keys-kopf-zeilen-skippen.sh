#!/usr/bin/env bash
# files: harness/tools/mutate.sh
# expect: stamp-keys: Kopf-, Fortschritts- und Summen-Zeilen des Vollaufs skippen — der Parser liest nur Fall-Urteil-Zeilen
# verify: test-bats
#
# Stellt die Kopf-, Fortschritts- und Summen-Zeile unlesbar: die ^mutate:-Form
# trifft den Kopf-Zweig nicht mehr, die Zeile faellt in den else-Zweig — die Lesung
# bricht an der ersten Fortschritts-Zeile eines echten Host-Vollaufs, das
# Result-File stempelt nichts. Der Waechter "stamp-keys: Kopf-, Fortschritts- und
# Summen-Zeilen des Vollaufs skippen — der Parser liest nur Fall-Urteil-Zeilen" in
# test/mutate-keys.bats faerbt an der Key-Abwesenheit rot. Anlage misst den
# sed-Anker gegen den Quell-Bestand (MR-071: die Form steht genau einmal);
# Anker am Commit (MR-090).
set -euo pipefail
sed -i 's/\^mutate: \]/^mutate-never: \]/' harness/tools/mutate.sh
