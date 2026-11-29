#!/usr/bin/env bash
# files: internal/gen/golang.go
# expect: TestInventoryRows_NichtGoTraegtAnwesenheit
# verify: test-go
#
# TAUSCHT DAS SOLL DER CPP-ZEILE GEGEN EINE ABGELEITETE VERSIONS-FORM: der
# Anwesenheits-Waechter haelt die Nicht-Go-Zeilen in der Anwesenheits-Form — eine
# abgeleitete Form haengt die Fassung der Host-Toolchain an eine zweite Soll-Stelle,
# die der Pin (CXX_VERSION, opt-in Image-Form) nicht traegt (MR-071/MR-090: der
# sed-Anker steht im Quell-Bestand, grep -c -> 1).
set -euo pipefail
sed -i 's/manifest:anwesend|C++-Gates am Host/abgeleitet:26.04|C++-Gates am Host/' internal/gen/golang.go
