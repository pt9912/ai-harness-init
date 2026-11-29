#!/usr/bin/env bash
# files: harness/tools/mutate-keys.sh
# expect: konsum: ein fehlender, unformaler oder fremder Stempel faehrt (c-1)
# verify: test-bats
#
# Entfernt die Selbst-Bindung der fall-Zeile im Konsum: die Zeile liest als
# keine Pruefung, ein Stempel mit einer falschen fall-Zeile liet formal und wird
# geskippt statt gefahren — der Konsum liest ein Stempel-Detail, das seine Form
# verletzt, als gedeckt (ADR-0116 Festlegung 1/Festlegung 4, fail-closed, MR-017).
# Der Wächter `konsum: ein fehlender, unformaler oder fremder Stempel faehrt
# (c-1)` in test/mutate-keys.bats färht an der Fahr-Phase über der falschen
# fall-Zeile rot. Anlage misst den sed-Anker gegen den Quell-Bestand (MR-071:
# die Zeile steht genau einmal); Anker am Commit (MR-090).
set -euo pipefail
sed -i "s,\[ \"\$f_name\" = \"\$FALL_STAMM\" \] || return 1,: ," harness/tools/mutate-keys.sh
