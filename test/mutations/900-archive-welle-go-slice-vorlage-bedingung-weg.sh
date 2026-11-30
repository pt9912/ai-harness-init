#!/usr/bin/env bash
# files: internal/archive/anwenden.go
# expect: TestVorschauLiestDieSliceVorlageNurMitUmzug
# verify: test-go
#
# ENTHEMMT DIE LESENS-BEDINGUNG DER SLICE-VORLAGE: traegtSliceVorlage kehrt
# immer true zurueck, und ein Lauf ohne Umzug (kein eingesammelter Slice, kein
# Welle-Plan) sperrt an einer fehlenden Vorlage, die schreibeStubs nie liest.
# Der Wächter haelt beide Richtungen am Lauf: der umzugslose Lauf (mit seiner
# kein-slice-Sperre) bleibt ohne [vorlage], ein Lauf mit Umzug sperrt.
# Grenze: der Fall misst die Slice-Bedingung, nicht die Welle-Bedingung
# (die traegt 899).
# · seit slice-report-stub-adopter-abweichung.
set -euo pipefail
sed -i 's~^func traegtSliceVorlage(b Bestand) bool { return len(Umzuege(b)) > 0 }$~func traegtSliceVorlage(b Bestand) bool { return true }~' internal/archive/anwenden.go
