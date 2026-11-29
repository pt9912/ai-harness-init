#!/usr/bin/env bash
# files: harness/tools/mutate-auswahl.sh
# expect: auswahl: ein unberuehrter Fall ist nicht gewaehlt
#
# Die Auswahl waehlt jeden Fall, ob seine files-Angabe eine geaenderte Datei trifft oder
# nicht — der Lauf wuerde breiter und verloere die Schwelle (MR-014). Anker ist die
# Muster-Paarung des diff-geleiteten Index (seit slice-mutations-vorlauf-split-v1);
# sie auf „immer wahr“ gestellt, waehlt jeder geaenderte Pfad jeden Fall.
set -euo pipefail
sed -i 's/if \[\[ ".f" =~ ..muster.*/if true; then/' harness/tools/mutate-auswahl.sh
