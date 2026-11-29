#!/usr/bin/env bash
# files: harness/tools/mutate.sh
# expect: driver: ein Narrow-Filter, der NULL Tests faehrt, bricht laut statt vakuumgruen
#
# Ein `# expect:`-Filter ohne jeden Treffer faehrt NULL Tests und bricht am Fall laut
# (narrow_leer); ohne diese Messung steht der Vorlauf ueber der leeren Treffermenge
# vakuumgruen (LH-QA-01). Anker ist die narrow_leer-Schranke am Wacht-Zug von run_case
# (seit slice-mutations-vorlauf-split-v1); sie auf „immer offen“ gestellt, laeuft der
# leere Treffer-Set gruen durch, und der einzige Befund entsteht erst am anderen Zug
# („blieb GRUEN“), statt an der Treffermenge.
set -euo pipefail
sed -i 's/if ! narrow_leer "\$narrow_sensor_name" "\$pre_out"; then/if false; then/' harness/tools/mutate.sh
