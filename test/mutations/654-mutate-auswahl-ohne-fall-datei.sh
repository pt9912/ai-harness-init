#!/usr/bin/env bash
# files: harness/tools/mutate-auswahl.sh
# expect: auswahl: eine geaenderte Fall-Datei ist gewaehlt
#
# Ein geaenderter oder neuer Fall faellt aus der Menge, wenn seine files-Angabe keine
# geaenderte Datei nennt — der neue Zahn liefe nie (AGENTS.md 3.6). Anker ist die
# direkte Fall-Datei-Paarung des diff-geleiteten Index (seit
# slice-mutations-vorlauf-split-v1); sie auf „immer unwahr“ gestellt, faellt ein
# geaenderter Fall aus der Menge.
set -euo pipefail
sed -i 's|^ *if \[\[ ".base" == ..sh .*|if false; then|' harness/tools/mutate-auswahl.sh
