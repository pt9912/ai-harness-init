#!/usr/bin/env bash
# carveout: ausnahme22
# files: harness/tools/full-smoke.sh
# expect: kennungs-guard: die spec-straten-Form traegt die Baseline-Fassung wave nicht
#
# Entzieht der spec-straten-Form samt Schwaechung die Baseline-Fassung wave- (die
# verbotene Regel liest welle statt wave). Rot faerbt
# test/kennungs-guard-welle.bats; der Anker misst gegen den Quell-Bestand
# (MR-071), der Waechter haelt den Anker am Commit (MR-090). Die Wirkung im
# gebootstrappten Ziel traegt der E2E-Lauf selbst.
set -euo pipefail
sed -i 's/spec-straten, to: wave, allow: false/spec-straten, to: welle, allow: false/' harness/tools/full-smoke.sh
