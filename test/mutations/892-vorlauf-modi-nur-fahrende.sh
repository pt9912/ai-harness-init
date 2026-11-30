#!/usr/bin/env bash
# files: harness/tools/mutate.sh
# expect: der Vorlauf nennt nur die Stufen der fahrenden Faelle
# verify: test-bats
#
# Filter-Entzug am Skip-Block: `cases=("${verbleib[@]}")` wird zu `true` — der
# Fall-Satz bleibt die gewaehlte Menge, die deckenden Faelle bleiben in
# used_modes, und die Basis-Zug-Meldung traegt deren Stufen mit. Der Waechter
# "driver: SKIP-Lesung — der Vorlauf nennt nur die Stufen der fahrenden Faelle"
# in test/mutate-driver.bats faerbt an der Meldung rot (Reihenfolge-Kopplung:
# Skip-Lesung vor used_modes/Basis-Zug; Form 1: Filter entnommen, Form 2
# — Block hinter die used_modes-Ableitung versetzt — haelt der Mess-Fall am
# Fixture-Treiber, test/mutate-driver.bats). Anlage misst den sed-Anker gegen
# den Quell-Bestand (MR-071: die Form steht genau einmal); Anker am Commit (MR-090).
set -euo pipefail
sed -i "s,cases=(\"\${verbleib\[@\]}\"),true," harness/tools/mutate.sh
