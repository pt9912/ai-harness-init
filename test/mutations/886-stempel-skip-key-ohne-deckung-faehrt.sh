#!/usr/bin/env bash
# files: harness/tools/mutate.sh
# expect: Stempel ohne gedeckten je-Check-Key faehrt
# verify: test-bats
#
# Die Deckungs-Anfrage antwortet stumm: `konsum "$faelle"` liest zu
# `konsum ""` — die Lesung fragt keine Faelle, die Ausgabe ist leer, der Lauf
# liest jeden Fall als gedeckt. Der Waechter "driver: SKIP-Lesung — ein Stempel
# ohne gedeckten je-Check-Key faehrt" in test/mutate-driver.bats faerbt an der
# Abwesenheit der ok-Zeile rot (Form 2: fehlt der je-Check-Key, faehrt der
# Fall — fail-closed). Anlage misst den sed-Anker gegen den Quell-Bestand
# (MR-071: die Form steht genau einmal); Anker am Commit (MR-090).
set -euo pipefail
sed -i "s,konsum \"\$faelle\",konsum \"\"," harness/tools/mutate.sh
