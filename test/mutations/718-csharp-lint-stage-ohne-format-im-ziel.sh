#!/usr/bin/env bash
# files: internal/gen/csharp.go
# expect: full-smoke: FEHLER — make gates nach add-lang csharp ohne Beleg fuer
# verify: full-smoke
#
# Die lint-Stage des C#-Dockerfiles fuehrt kein `dotnet format` mehr (`RUN true`): make gates
# bleibt gruen, das Gate lief aber nicht. Die Go-Tests koppeln nur Stage-NAMEN an das Fragment;
# der Beleg-Marker der Stufe "add-lang csharp apps/csharp" in harness/tools/full-smoke.sh liest
# den Lint-Aufruf im BuildKit-Protokoll (LH-QA-01).
#
# BRAUCHT NETZ, wie jeder full-smoke-Lauf.
set -euo pipefail
# Der Anker liegt an der HOST-Rezept-Zeile des Lint (Root-Fassung, genau einmal): nach
# dem Zug fehlt der Beleg-Marker "dotnet format --verify-no-changes" am make-Echo
# (Stufe misst den gelaufenen Rezept-Zweig, nicht die Quell-Form).
sed -i 's/^\tdotnet format --verify-no-changes$/\tdotnet format/' internal/gen/csharp.go
