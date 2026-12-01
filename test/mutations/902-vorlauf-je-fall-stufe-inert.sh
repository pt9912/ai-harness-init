#!/usr/bin/env bash
# files: harness/tools/mutate.sh
# expect: driver: der Voll-Vorlauf der full-smoke-Stufe faehrt JE FALL vor der Fall-Faerbe
#
# ENZIEHT DIE VORLAUF-SPUR JE FALL: der Branch-Ausdruck der full-smoke-Stufe
# liest auf einen Namen, den kein Fall traegt, und der Lauf faellt auf die
# einmal-je-Worker-Form zurueck — der zweite full-smoke-Fall des Shards faehrt
# dann OHNE eigenen Voll-Vorlauf an, und der Waechter misst dafuer drei statt
# vier make-Zuege. Grenze: geprueft ist der je-Fall-Zug, nicht der
# Konsum-Lauf-Kontext am CI — den belegt der Shard-Konsum am realen Lauf.
# MR-071: der sed-Anker steht im Quell-Bestand.
# · seit slice-mutate-shard-vorlauf-serie-fuer-full-smoke-verifizierte.
set -euo pipefail
sed -i 's/= "full-smoke" \]/= "full-smoke-entzogen" ]/' harness/tools/mutate.sh
