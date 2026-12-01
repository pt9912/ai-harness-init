#!/usr/bin/env bash
# carveout: ausnahme22
# files: internal/gen/java.go
# expect: full-smoke: FEHLER — make gates nach add-lang java ohne Beleg fuer
# verify: full-smoke
#
# Die lint-Stage des Java-Dockerfiles fuehrt keinen Checkstyle-Schritt mehr (`RUN true`):
# make gates bleibt gruen, das Gate lief aber nicht. Die Go-Tests koppeln nur Stage-NAMEN an
# das Fragment; der Beleg-Marker der Stufe "add-lang java apps/java" in
# harness/tools/full-smoke.sh liest den checkstyle-Schritt im BuildKit-Protokoll (LH-QA-01).
#
# BRAUCHT NETZ, wie jeder full-smoke-Lauf.
set -euo pipefail
# Der Anker liegt an der HOST-Rezept-Zeile des Lint (Root-Fassung, genau einmal): nach
# dem Zug fehlt der Beleg-Marker "gradle --no-daemon checkstyleMain checkstyleTest" am
# make-Echo (Stufe misst den gelaufenen Rezept-Zweig, nicht die Quell-Form).
sed -i 's/^\tgradle --no-daemon checkstyleMain checkstyleTest$/\tgradle --no-daemon checkstyleMain/' internal/gen/java.go
