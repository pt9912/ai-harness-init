#!/usr/bin/env bash
# files: harness/tools/mutate.sh
# expect: stamp-keys: die eingerueckte Worker-Exzert-Zeile skippt — sie traegt ihr Urteil nur im Protokoll
# verify: test-bats
#
# Kehrt die Exzert-Form um: die eingerueckte Worker-Protokoll-Zeile (sed -e
# 's/^/    | /') trifft den Exzert-Zweig nicht mehr und faellt in den else-Zweig —
# die Lesung bricht an der ersten Exzert-Zeile laut, statt das eingerueckte
# Urteil zu skippen. Der Waechter "stamp-keys: die eingerueckte
# Worker-Exzert-Zeile skippt — sie traegt ihr Urteil nur im Protokoll" in
# test/mutate-keys.bats faerbt am laut-Befund rot. Anlage misst den sed-Anker
# gegen den Quell-Bestand (MR-071: die Form steht genau einmal); Anker am
# Commit (MR-090).
set -euo pipefail
sed -i 's/== "    | "\* \]/!= "    | "\* \]/' harness/tools/mutate.sh
