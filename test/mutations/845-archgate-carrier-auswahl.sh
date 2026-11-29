#!/usr/bin/env bash
# files: internal/emit/archgate.go
# expect: TestArchGateMk_ModuleTargetTraegtCarrierAuswahl
#         TestArchGate_GoalWaehltAblageOderRueffall
# verify: test-go
#
# ENTZIEHT DIE WILDCARD-LESE an der Rezept-Auswahl: die Auswahl liest statt
# A_CHECK_CARRIER ihre nie gesetzte Schwester — das wildcarden trifft immer das
# Nichts, der Ziel-Zug faehrt IMMER den docker-Rueffall, wo er mit liegender
# Ablage (make acheck-fetch) die a-check-Binary am Host haette fahren koennen
# (der hexslice-Trakt des full-smoke; dieselbe Daemon-Bindung, die d-check-Seite
# haelt die Auswahl in derselben Form). Der Waechter
# TestArchGateMk_ModuleTargetTraegtCarrierAuswahl faellt am fehlenden
# Carrier-Form-Absatz, TestArchGate_GoalWaehltAblageOderRueffall am Ziel-Zug,
# der trotz Ablage die docker-Form waehlt.
#
# MR-071: das Muster trifft die wildcard-Zeile der Auswahl an der realen Quelle
# dieses Commits.
set -euo pipefail
sed -i 's@\$(wildcard \$(A_CHECK_CARRIER))@\$(wildcard \$(A_CHECK_DROPPED))@' internal/emit/archgate.go
