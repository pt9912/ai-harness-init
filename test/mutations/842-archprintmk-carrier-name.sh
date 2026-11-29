#!/usr/bin/env bash
# files: internal/emit/emit.go
# expect: TestArchPrintMK_TraegtDenEigenenCarrier
# verify: test-go
#
# VERTAUT DEN ARCH-TOR CARRIER: ArchPrintMK liest DCHECK_CARRIER statt
# A_CHECK_CARRIER — am a-check-Tor laeufe dann die d-check-Binary, deren Ausgabe an
# der A_CHECK_IMAGE-Anker-Zeile mit "unerwartete --print-mk-ausgabe" bricht
# (d-check- und a-check-Binary sind zwei Teile; dieselbe Teilung traegt der
# full-smoke mit den zwei Umgebungen an denselben Stufen). Der Waechter
# TestArchPrintMK_TraegtDenEigenenCarrier faellt, weil der Lauf dann nicht den
# a-check-Carrier-Stab sondern den (nicht existierenden) d-check-Stab exec'd.
#
# MR-071: das Muster trifft den Carrier-Umgebungs-Namen im Aufruf-Ausdruck
# `return printMK(ctx, ref, "A_CHECK_CARRIER")` an der realen Quelle dieses Commits.
set -euo pipefail
sed -i 's@return printMK(ctx, ref, "A_CHECK_CARRIER")@return printMK(ctx, ref, "DCHECK_CARRIER")@' internal/emit/emit.go
