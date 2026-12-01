#!/usr/bin/env bash
# carveout: ausnahme22
# files: harness/tools/full-smoke.sh
# expect: kennungs-guard: die adr-Form traegt die Baseline-Fassung wave nicht
#
# Entzieht der adr-Form des Kennungs-Guards die Baseline-Fassung wave- (die
# Gegenbeispiel-Nennung liest welle- statt wave-). Rot faerbt
# test/kennungs-guard-welle.bats; der Anker misst gegen den Quell-Bestand
# (MR-071), der Waechter haelt den Anker am Commit (MR-090). Die Wirkung im
# gebootstrappten Ziel traegt der E2E-Lauf selbst.
set -euo pipefail
sed -i 's/Eingeplant in wave-cache-warmup\./Eingeplant in welle-cache-warmup./' harness/tools/full-smoke.sh
