#!/usr/bin/env bash
# files: harness/tools/mutate-auswahl.sh
# expect: auswahl: ein unberuehrter Fall ist nicht gewaehlt
#
# Die Auswahl waehlt jeden Fall, ob seine files-Angabe eine geaenderte Datei trifft oder
# nicht — der Lauf wuerde breiter und verloere die Schwelle (MR-014). Anker ist die
# Muster-Paarung des diff-geleiteten Index (seit slice-mutations-vorlauf-split-v1);
# sie auf „immer wahr“ gestellt, waehlt jeder geaenderte Pfad jeden Fall. Der Anker
# greift NUR die Bedingung und laesst das fi-Zeile der einzeiligen Form stehen — ein
# Anker bis zum Zeilenende bricht das Zielskript am Parse, und das Rot traege dann
# diese Ursache, nicht die hier behauptete.
set -euo pipefail
sed -i 's/if \[\[ "[$]f" =~ [$]{muster\[[$]i\]} \]\]/if true/' harness/tools/mutate-auswahl.sh
