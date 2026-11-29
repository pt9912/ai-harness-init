#!/usr/bin/env bash
# files: internal/emit/archgate.go
# expect: TestAdaptArchMK_RootZieleTragenCarrierAuswahl
# verify: test-go
#
# STREICHT DEN CARRIER-ZUG DER ROOT-EMISSION: die graph-Zeile der archCarrierBlock-
# Auswahl liest fuer den graph-target-Zug den Docker-Form-Zweig statt den Carrier-Zug,
# und der Root-waechter haelt die Carrier-Form der Auswahl gegen den Quellbestand
# (AdaptArchMK haengt dem tool-generierten a-check.mk dieselbe Ablage-Auswahl an, wie
# die d-check-Adaption sie an das Root-Fragment haengt). Rot faerbt
# TestAdaptArchMK_RootZieleTragenCarrierAuswahl (MR-071/MR-090: der sed-Anker steht im
# Quell-Bestand). Der Lauf im Ziel — der Carrier-Zug des emittierten a-check-Tors am
# Root — traegt der reale CI/full-smoke-Lauf, nicht dieser Fall.
set -euo pipefail
sed -i 's/A_CHECK_RUN_GRAPH = \\"[$](A_CHECK_CARRIER)\\" --print-graph \\"[$](CURDIR)\\"/MISS/' internal/emit/archgate.go
