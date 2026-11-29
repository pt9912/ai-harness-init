#!/usr/bin/env bash
# files: harness/tools/mutate-keys.sh
# expect: konsum: fehlt eines der zwei Klassen-Skripte, faehrt jede Klasse (fail-closed, MR-017)
# verify: test-bats
#
# Stellt die laut-Hälfte der fail-closed-Kante der initialisiere_klassen still:
# das fehlende Klassen-Skript liest dann ohne Meldung auf stderr — die
# fahrt-Richtung der Kante liest klasse_frisch je `|| return 1` (der Fall fährt
# weiter), aber die Kante schweigt, wo sie laut lesen soll (MR-017: fail-closed
# mit Meldung; ADR-0116 Festlegung 4). Der Wächter "konsum: fehlt eines der zwei
# Klassen-Skripte, faehrt jede Klasse (fail-closed, MR-017)" in
# test/mutate-keys.bats fällt an der Rot-Phase. Anlage misst den sed-Anker gegen
# den Quell-Bestand (MR-071: die Zeile steht genau einmal); Anker am Commit
# (MR-090).
set -euo pipefail
sed -i "s,^    echo 'mutate-keys: konsum,    : 'mutate-keys: konsum," harness/tools/mutate-keys.sh
