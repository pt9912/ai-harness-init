#!/usr/bin/env bash
# files: harness/tools/mutate.sh
# expect: ein gedeckter Fall skippt
# verify: test-bats
#
# Der Skip-Zug traegt kein Ergebnis mehr: `skip_liste+=` liest zu `verbleib+=`,
# jeder case-Ast reiht in die Fahrenden ein, kein Fall skippt — der Waechter
# "driver: SKIP-Lesung — ein gedeckter Fall skippt, der ungedeckte faehrt" in
# test/mutate-driver.bats faerbt an der SKIP-Zeile-Abwesenheit rot (Form 1:
# deckend skippt). Anlage misst den sed-Anker gegen den Quell-Bestand (MR-071:
# die Form steht genau einmal); Anker am Commit (MR-090).
set -euo pipefail
sed -i "s,skip_liste+=(\"\$n\"),verbleib+=(\"\$n\")," harness/tools/mutate.sh
