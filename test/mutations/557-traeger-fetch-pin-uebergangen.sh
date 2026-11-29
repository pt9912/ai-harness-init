#!/usr/bin/env bash
# files: internal/emit/templates/enforce/traeger-fetch.sh
# expect: der verdrehte sha256-Pin endete mit 0
# verify: full-smoke
#
# UEBERGEHT DIE DIGEST-VERIFIZIERUNG IM EMITTIERTEN TRANSPORT-SKRIPT: der
# Byte-Vergleich gegen den geladenen Digest entfaellt. Fall (c) der Stufe
# "make traeger-fetch im frischen Klon" in harness/tools/full-smoke.sh setzt allein
# den Pin der Host-Plattform, verdreht; uebergangen, verifiziert der Fetch nichts,
# legt ab und endet mit 0, und (c) wird rot. Der Fall bindet den Vorrang des Pins
# in der emittierten Spiegel-Fassung (LH-QA-02).
#
# BRAUCHT NETZ, wie jeder full-smoke-Lauf.
# Der Lauf bricht an der Traeger-Stufe ab, lange vor dem Ende von harness/tools/full-smoke.sh.
set -euo pipefail
sed -i 's|if \[ "[$]ist" != "[$]sha" \]; then|if false; then|' internal/emit/templates/enforce/traeger-fetch.sh
