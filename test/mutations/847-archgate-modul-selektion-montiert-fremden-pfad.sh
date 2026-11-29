#!/usr/bin/env bash
# files: internal/emit/archgate.go
# expect: TestArchGateMk_MonoRepoKompositionTraegtJeModulPfad
# verify: test-go
#
# GIBT DIE GEMEINSAME AUSWAHL-Variable ZURUECK: statt je Modul-Namen
# (<MODUL>_A_CHECK_RUN) setzen beide Arch-Gate-Fragmente eines Mono-Repos
# denselben Namen A_CHECK_RUN — an der klebt der gebackene Modul-Pfad des
# ZULETZT eingebundenen Fragmentes, und das Target des FRUEHER eingebundenen
# fuehrt den FREMDEN Pfad aus (die Lage, die der `make -n gates`-Nachzug im
# Ziel zweimal mit dem Pfad des ersten Moduls gezeigt hat). Der Waechter
# TestArchGateMk_MonoRepoKompositionTraegtJeModulPfad faellt am fremden Mount
# der frueher eingebundenen Emission.
#
# MR-071: das Muster trifft den Variablen-Namen an der realen Quelle dieses
# Commits.
set -euo pipefail
sed -i 's@+ "_A_CHECK_RUN"@+ "A_CHECK_RUN"@' internal/emit/archgate.go
