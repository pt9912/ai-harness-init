#!/usr/bin/env bash
# files: harness/tools/mutate-keys.sh
# expect: konsum: fehlt eines der zwei Klassen-Skripte, faehrt jede Klasse (fail-closed, MR-017)
# verify: test-bats
#
# Stellt die Kante der initialisiere_klassen still: das fehlende Klassen-Skript
# liest dann als vorhanden (KLASSEN_LEHRE 0) und die Meldung "jede Klasse faehrt"
# fehlt auf stderr — die fail-closed-Kante (MR-017: laut) läuft ohne Meldung, und
# je Klasse liest klasse_frisch über fehlenden Werkzeugen allein (ADR-0116
# Festlegung 4, fail-closed je Grenze). Der Wächter "konsum: fehlt eines der zwei
# Klassen-Skripte, faehrt jede Klasse (fail-closed, MR-017)" in
# test/mutate-keys.bats fällt an der Rot-Phase. Anlage misst den sed-Anker gegen
# den Quell-Bestand (MR-071: die Zeile steht genau einmal); Anker am Commit
# (MR-090).
set -euo pipefail
sed -i "s,    KLASSEN_LEHRE=1,    KLASSEN_LEHRE=0," harness/tools/mutate-keys.sh
