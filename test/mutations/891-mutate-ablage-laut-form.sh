#!/usr/bin/env bash
# files: harness/tools/mutate.sh
# expect: driver: die Carrier-Ablage bricht laut ab, wenn der Host die Quelle nicht traegt
# verify: test-bats
#
# ENTZIEHT DIE LAUT-FORM DER CARRIER-ABLAGE: die Meldung, die den fehlenden Host-Carrier
# am Ablage-Schritt benennt, faellt still weg. Im Treiber-Zug haelt der Carrier-Vorabzug
# die Fail-Closed-Klasse an seiner Station davor (Fall 877 haelt ihn); der Ablage-Schritt
# selbst haelt die laut-Form an seinem Ort — genau die entzieht dieser Fall, und der
# Wächter oben faerbt rot (der Zug endet mit Exit 1, ohne die benannte Meldung).
# Grenze: der Fall misst die Meldungs-Form am Ablage-Ort, nicht den Vorabzug.
# MR-071: der sed-Anker steht im Quell-Bestand.
# · seit slice-mutate-isolation-traeger.
set -euo pipefail
sed -i 's~^    echo .mutate: ABBRUCH — die Carrier-Ablage je Kopie hat keine Quelle.*$~    : # laut-Form entzogen~' harness/tools/mutate.sh
