#!/usr/bin/env bash
# files: harness/tools/mutate.sh
# expect: driver: kein Daemon-Modus ist vorbedingt — ein docker, der nicht traegt, haelt full-smoke nicht vor der Isolationskopie an
# verify: test-bats
#
# FUeLLT DIE LISTE DAEMON_GEBUNDENE_MODI WIEDER: der Fall-Arm der Daemonklasse ist seit
# der Entlassung (smoke und full-smoke fahren ihre Stufen host-native, ADR-0109) inert;
# gefuellt schaltet die Vorbedingung wieder an — der Fall mit dem full-smoke-Modus bricht
# als Umgebungs-Befund VOR der Isolationskopie (Exit 4), und der Waechter "driver: kein
# Daemon-Modus ist vorbedingt …" in test/mutate-driver.bats faellt an der Status- und der
# Meldungs-Assertion (MR-071/MR-090: der sed-Anker steht im Quell-Bestand,
# `local daemon_gebundene_modi=""` genau einmal).
set -euo pipefail
sed -i 's@local daemon_gebundene_modi=""@local daemon_gebundene_modi="full-smoke "@' harness/tools/mutate.sh
