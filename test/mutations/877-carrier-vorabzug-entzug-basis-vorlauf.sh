#!/usr/bin/env bash
# files: harness/tools/mutate.sh
# expect: driver: der Carrier-Vorabzug bricht ab, BEVOR der Basis-Vorlauf make ruft
# verify: test-bats
#
# ENTZIEHT DEN CARRIER-VORABZUG: der Aufruf-Zug von main() faellt still weg, und der
# Lauf erreicht den Basis-Vorlauf ueber einer unbelegten Carrier-Schaltung — genau die
# Verdeckungs-Form, gegen die der Vorabzug antritt: der Ausfall faerbt erst am
# Basis-Vorlauf oder am Fall-Zug, nicht als benannter Schaltungs-Befund (fehlend ·
# nicht ausfuehrbar · Probe schweigt) mit Pfad und Probe-Ausgang. Rot faerbt den
# Ordnungs-Zug der Block-Gruppe „Carrier-Vorabzug“ in test/mutate-driver.bats (der
# Basis-Vorlauf darf bei totem Carrier kein make mehr sehen). MR-071: der sed-Anker
# steht im Quell-Bestand. Der Lauf im ZIEL — beide Carrier abgelegt, Treiber-Lauf
# unveraendert — traegt der reale Mutations-Lauf (naechtlich), nicht dieser Fall.
# · seit slice-mutations-vorabzug-carrier-30s.
set -euo pipefail
sed -i 's/^  carrier_vorabzug$/  : # Vorabzug-Zug entzogen/' harness/tools/mutate.sh
