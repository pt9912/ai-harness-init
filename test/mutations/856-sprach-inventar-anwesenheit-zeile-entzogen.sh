#!/usr/bin/env bash
# files: internal/gen/golang.go
# expect: TestInventoryRows_NichtGoTraegtAnwesenheit
# verify: test-go
#
# BENENNT EINE SPRACH-ZEILE UM: die python3-Zeile des Umgebungs-Inventars liest der
# Check unter anderem Werkzeugnamen, und die erwartete python3-Zeile fehlt — der
# Anwesenheits-Waechter haelt den Soll-Satz der Nicht-Go-Skeletts (je Toolchain-Weg
# cmake/clang-tidy, java/gradle, python3/ruff/mypy/pytest, dotnet) gegen die Zeilenliste
# und faellt (MR-071/MR-090: der sed-Anker steht im Quell-Bestand, grep -c -> 1).
set -euo pipefail
sed -i 's/"python3|Anwesenheit|pflicht/"pythontres|Anwesenheit|pflicht/' internal/gen/golang.go
