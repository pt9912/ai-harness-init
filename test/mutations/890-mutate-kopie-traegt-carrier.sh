#!/usr/bin/env bash
# files: harness/tools/mutate.sh
# expect: driver: die isolierte Kopie traegt die Carrier nach der Ablage und sonst nichts aus .harness/state
# verify: test-bats
#
# ENTZIEHT DIE CARRIER-ABLAGE JE KOPIE: der Fork-Punkt-Zug von isolation_kopien faellt
# still weg, und je Kopie fehlt das .harness/state/bin, an dem ihre Basis-Zug- und
# Stufen-Zuege ihren Carrier lesen — dieselbe Kopie-seitige Luecke, die der Erstlauf
# des Claims slice-mutations-full-smoke-faerbe-lauf an der ganzen .harness/state
# gemessen hat. Rot faerbt der Ablage-Waechter in test/mutate-driver.bats (die Kopie
# traegt nach der Ablage die Carrier und sonst nichts aus .harness/state).
# Grenze: dieser Fall misst die Ablage-Schaltung am realen Treiber, nicht den voll-
# staendigen full-smoke-Zug je Kopie — der Nachweis der 65 full-smoke-Faelle am
# erwarteten Grund kommt mit
# slice-mutations-faelle-ueber-full-smoke-faerben-am-erwarteten-grund.
# MR-071: der sed-Anker steht im Quell-Bestand (isolation_kopien, Fork-Punkt-Zug).
# · seit slice-mutate-isolation-traeger.
set -euo pipefail
sed -i 's/^    kopie_carrier ..WORK. .. exit 1$/    : # Ablage je Kopie entzogen/' harness/tools/mutate.sh
