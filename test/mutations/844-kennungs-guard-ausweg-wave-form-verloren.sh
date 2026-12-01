#!/usr/bin/env bash
# carveout: ausnahme22
# files: harness/tools/full-smoke.sh
# expect: kennungs-guard: der Ausweg-Marker traegt die wave-Fassung nicht
#
# Entzieht dem Ausweg-Marker die wave-Fassung (die ausgenommene ADR-Zeile nennt
# welle- statt wave-). Rot faerbt test/kennungs-guard-welle.bats; der Anker misst
# gegen den Quell-Bestand (MR-071), der Waechter haelt den Anker am Commit
# (MR-090). Die Wirkung im gebootstrappten Ziel traegt der E2E-Lauf selbst.
set -euo pipefail
sed -i 's/wave-cache-warmup\. <!-- d-check:status-provenance -->/welle-cache-warmup. <!-- d-check:status-provenance -->/' harness/tools/full-smoke.sh
