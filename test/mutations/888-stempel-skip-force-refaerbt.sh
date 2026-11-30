#!/usr/bin/env bash
# files: harness/tools/mutate.sh
# expect: MUTATE_FORCE=1 re-faerbt alles
# verify: test-bats
#
# Der FORCE-Sinn kippt: die Skip-Stelle liest die Bedingung um — sie skippt nur
# nur mit MUTATE_FORCE und laesst ohne ihn keinen Fall zum Skip zu, der deckende
# Fall springt unter FORCE. Der Waechter "driver: MUTATE_FORCE=1 re-faerbt alles —
# der deckende Fall faehrt" in test/mutate-driver.bats faerbt an der
# Abwesenheit der ok-Zeile rot (Form 4: FORCE re-faerbt alles). Anlage misst den
# sed-Anker gegen den Quell-Bestand (MR-071: die Form steht genau einmal);
# Anker am Commit (MR-090).
set -euo pipefail
sed -i "s,if \[ -z \"\${MUTATE_FORCE:-}\" \]; then,if [ -n \"\${MUTATE_FORCE:-}\" ]; then," harness/tools/mutate.sh
