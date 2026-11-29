#!/usr/bin/env bash
# files: harness/tools/mutate-keys.sh
# expect: Boundary: die Key-Klasse steht in keiner Fall-Menge — MENGE_AUSSCHLUESS
# verify: test-bats
#
# Entfernt die Anlagen-Ausschluss-Zeile im Satzerzeuger: der case-Zweig von
# menge_ausschluss liest leer, jede Ausschluss-Klasse (./.harness/stamp/**,
# ./.harness/state/**, ./.tmp/**) landet in der Fall-Menge — die Key-Klasse
# rechnet sich selbst in ihre Menge hinein ("ein Stempel deckt sich nicht
# selbst", ADR-0111 Festlegung 1). Der Wächter
# `Boundary: die Key-Klasse steht in keiner Fall-Menge — MENGE_AUSSCHLUESS` in
# test/mutate-keys.bats färht an der Menge-Zusage rot. Anlage misst den
# sed-Anker gegen den Quell-Bestand (MR-071: die Zeile steht genau einmal);
# Anker am Commit (MR-090).
set -euo pipefail
sed -i '\|\./\.harness/stamp/.*return 0|d' harness/tools/mutate-keys.sh
