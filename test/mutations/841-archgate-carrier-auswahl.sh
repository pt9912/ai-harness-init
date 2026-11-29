#!/usr/bin/env bash
# files: internal/emit/archgate.go
# expect: TestArchGateMk_ModuleTargetTraegtCarrierAuswahl
# verify: test-go
#
# NIMMT DIE CARRIER-AUSWAHL WEG: das modul-scoped Arch-Gate-Rezept faellt auf die
# reine docker-Form zurueck. Das Fragment ist dann Daemon-gebunden, wo es den
# a-check-Carrier (A_CHECK_CARRIER, `make acheck-fetch`) haette fahren koennen — der
# hexslice-Trakt des full-smoke brach an genau dieser Form (Arch-Gate-Zahn und
# a-check --print-mk ohne Host-Carrier). Der Waechter
# TestArchGateMk_ModuleTargetTraegtCarrierAuswahl faellt am fehlenden
# Auswahl-Teil.
#
# MR-071: das Muster trifft die `$(if $(A_CHECK_CARRIER),…`-Auswahl der Rezept-Zeile
# an der realen Quelle dieses Commits.
set -euo pipefail
sed -i "s@\$(if \$(A_CHECK_CARRIER),@\$(if \$(A_CHECK_DROPPED),@" internal/emit/archgate.go
