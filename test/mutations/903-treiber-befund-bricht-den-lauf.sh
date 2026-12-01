#!/usr/bin/env bash
# files: harness/tools/mutate.sh
# expect: driver: ein roter je-Fall-Vorlauf liest als Treiber-Befund dieses Falls, ohne den Lauf zu brechen
#
# STELLT DIE ABBRUCH-FORM DES EINMAL-GEFUERTEN VORLAUFS WIEDER HER: der
# rote je-Fall-Vorlauf bricht den Lauf ab, statt als Treiber-Befund DIESES
# Falls zu lesen — der Fall-Satz des Shards endet wieder ohne Ergebnis, und
# der Waechter misst das an der fehlenden Abschluss-Marke und der
# ABBRUCH-Flagge. Grenze: der Fall misst den Fortlauf des Laufes beim roten
# Vorlauf, nicht den Wortlaut der Fall-Zeile — den haelt der Waechter-Text
# ueber der BEFUND-Zeile, und der Konsum liest sie als Fall-Urteil.
# MR-071: der sed-Anker steht im Quell-Bestand.
# · seit slice-mutate-shard-vorlauf-serie-fuer-full-smoke-verifizierte.
set -euo pipefail
sed -i 's/^          continue$/          abort_run; worker_done 1; return 1/' harness/tools/mutate.sh
