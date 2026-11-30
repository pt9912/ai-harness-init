#!/usr/bin/env bash
# files: harness/tools/mutate.sh
# expect: stamp-keys: eine Treiber-BEFUND-Zeile mit einem Namen des Treibers skippt — kein Zug und kein Bruch
# verify: test-bats
#
# Entfernt den Treiber-Zug: die Treiber-BEFUND-Zeilen (worker-<N>,
# vollstaendigkeit, zeitschranke, host-baum, zeit-bilanz) werden als Fall-Urteil
# gelesen und brechen an der Aufloesung laut — ein Befund des Treibers bricht den
# Stempel-Zug, statt die Zeile zu skippen. Der Waechter "stamp-keys: eine
# Treiber-BEFUND-Zeile mit einem Namen des Treibers skippt — kein Zug und kein
# Bruch" in test/mutate-keys.bats faerbt am laut-Befund rot. Anlage misst den
# sed-Anker gegen den Quell-Bestand (MR-071: die Form steht genau einmal);
# Anker am Commit (MR-090).
set -euo pipefail
sed -i "s,if \[\[ \"\$fall\" =~ \$re_treiber \]\]; then,if false; then," harness/tools/mutate.sh
