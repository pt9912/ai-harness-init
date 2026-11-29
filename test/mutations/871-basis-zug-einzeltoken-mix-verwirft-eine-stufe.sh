#!/usr/bin/env bash
# files: harness/tools/mutate.sh
# expect: driver: der Basis-Zug faehrt im Einzeltoken-Mix JEDE vorkommende Stufe (test-go neben test-bats)
#
# Der Basis-Zug faechert JEDEM vorkommenden Einzeltoken — ein Mix (test-go neben
# test-bats) faehrt beide Stufen je ADR-0120 Festlegung 1. Anker ist die Token-Schleife
# des Faechers in main (seit slice-mutations-vorlauf-split-v1); auf einen festen Token
# gestellt, zieht der Faecher die Stufe des anderen Tokens nie, und der Basis-Zug bricht
# an ihr erst am faulen Stufen-Vorlauf statt vor der ersten Mutation.
set -euo pipefail
sed -i 's/for mode_b in \$used_modes; do/for mode_b in "test-bats"; do/' harness/tools/mutate.sh
