#!/usr/bin/env bash
# files: .gitignore
# expect: gitignore: die je-Fall-Rot-Stempel-Klasse ist nicht ignoriert, die übrigen state-Klassen sind es (c-3)
# verify: test-bats
#
# Entfernt die Ausnahme-Zeile: unter /.harness/state/* liest die Stempel-Klasse
# wieder als ignoriert, die committeten je-Fall-Rot-Stempel reisen mit dem Klon
# nicht mehr (ADR-0116 Festlegung 5). Der Wächter `gitignore: die
# je-Fall-Rot-Stempel-Klasse ist nicht ignoriert, die übrigen state-Klassen sind
# es (c-3)` in test/mutate-keys.bats faerbt an der check-ignore-Messung rot.
# Anlage misst den sed-Anker gegen den Quell-Bestand (MR-071: die Zeile steht
# genau einmal); Anker am Commit (MR-090).
set -euo pipefail
sed -i '\|^!\.harness/state/mutate-rot-\*\.key$|d' .gitignore
