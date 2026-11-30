#!/usr/bin/env bash
# files: harness/tools/mutate.sh
# expect: ein fehlender Stempel faehrt
# verify: test-bats
#
# Die Konsum-Antwort verfaellt auf dem Weg in den Deckungs-Verdikt: die
# frisch_seen-Akkumulation liest zur Leerform, kein Name steht im verdict, der
# Lauf liest jeden Fall als gedeckt. Der Waechter "driver: SKIP-Lesung — ein
# fehlender Stempel faehrt" in test/mutate-driver.bats faerbt an der
# Abwesenheit der ok-Zeile rot (Form 3: fehlt der Stempel, faehrt der Fall —
# fail-closed). Anlage misst den sed-Anker gegen den Quell-Bestand (MR-071:
# die Form steht genau einmal); Anker am Commit (MR-090).
set -euo pipefail
sed -i "s,frisch_seen=\"\$frisch_seen\$fahrend_f \",frisch_seen=\" \"," harness/tools/mutate.sh
