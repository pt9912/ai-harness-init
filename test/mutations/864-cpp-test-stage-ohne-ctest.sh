#!/usr/bin/env bash
# files: internal/gen/cpp.go
# expect: make gates nach add-lang cpp ohne Beleg fuer: [apps-engine:test|ctest --test-dir build]
# verify: full-smoke
#
# Die Host-Rezept-Zeile des Test-Ziels des cpp-Mono-Repo-Fragments ruft kein ctest mehr auf:
# make gates bleibt gruen, der Test lief aber nicht. Die Go-Tests koppeln nur Target- und
# Stage-NAMEN an das Fragment; der Beleg-Marker der Stufe "add-lang cpp apps/engine" in
# harness/tools/full-smoke.sh liest das Echo des gelaufenen Rezept-Zweigs (LH-QA-01).
#
# BRAUCHT NETZ, wie jeder full-smoke-Lauf.
set -euo pipefail
# Der Anker liegt an der HOST-Rezept-Zeile des Test (heutiger Quell-Bestand: beide
# Modul-Fassungen — Mono-Repo-Submodul und gemischter Root — tragen dieselbe Zeile,
# je einmal): nach dem Zug fehlt der Beleg-Marker "ctest --test-dir build" am
# make-Echo (Stufe misst den gelaufenen Rezept-Zweig, nicht die Quell-Form).
sed -i 's/^\tcd {{CONTEXT}} && ctest --test-dir build --output-on-failure$/\ttrue/' internal/gen/cpp.go
