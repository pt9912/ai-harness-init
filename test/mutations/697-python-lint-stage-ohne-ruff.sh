#!/usr/bin/env bash
# carveout: ausnahme22
# files: internal/gen/python.go
# expect: full-smoke: FEHLER — make gates nach add-lang python ohne Beleg fuer
# verify: full-smoke
#
# Die lint-Stage des Python-Dockerfiles fuehrt keinen ruff-/mypy-Schritt mehr (`RUN true`):
# make gates bleibt gruen, das Gate lief aber nicht. Die Go-Tests koppeln nur Stage-NAMEN an
# das Fragment; der Beleg-Marker der Stufe "add-lang python apps/python" in
# harness/tools/full-smoke.sh liest den Lint-Aufruf im BuildKit-Protokoll (LH-QA-01).
#
# BRAUCHT NETZ, wie jeder full-smoke-Lauf.
set -euo pipefail
# Der Anker liegt an der HOST-Rezept-Zeile des Lint (Root-Fassung, Tab-Einrueckung,
# genau einmal — die -image-Fassungen tragen dieselbe Zeile mit dem cd-Praefix): nach
# dem Zug fehlt der Beleg-Marker "ruff check …" am make-Echo, die Stufe misst den
# gelaufenen Rezept-Zweig, nicht die Quell-Form.
sed -i 's/^	ruff check \. && ruff format --check \. \&\& mypy$/	ruff format --check . \&\& mypy/' internal/gen/python.go
