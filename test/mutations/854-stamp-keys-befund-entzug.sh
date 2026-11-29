#!/usr/bin/env bash
# files: harness/tools/mutate.sh
# expect: stamp-keys: aus ok schreibt es den Key, aus BEFUND entzieht er ihn
# verify: test-bats
#
# Entfernt den Entzugs-Zug im Schreiber-Zug: die Zeile rm -f liest als keine
# Wirkung, der BEFUND-Zug loescht den bestehenden Key nicht mehr — der
# transportierte Satz behauptet eine Rot-Fahrt weiter, die ein frischer Befund
# widersprochen hat (die fail-closed-Richtung von ADR-0116 Festlegung 3 leert).
# Der Wächter `stamp-keys: aus ok schreibt es den Key, aus BEFUND entzieht er
# ihn` in test/mutate-keys.bats färht an der Key-Abwesenheit nach dem BEFUND-Zug
# rot. Anlage misst den sed-Anker gegen den Quell-Bestand (MR-071: die Zeile
# rm -f "$out" steht genau einmal); Anker am Commit (MR-090).
set -euo pipefail
sed -i "s,rm -f \"\$out\",: ," harness/tools/mutate.sh
