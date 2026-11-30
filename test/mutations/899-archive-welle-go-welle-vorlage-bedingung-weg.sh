#!/usr/bin/env bash
# files: internal/archive/anwenden.go
# expect: TestVorschauLiestDieWelleVorlageNurMitPlan
# verify: test-go
#
# ENTHEMMT DIE LESENS-BEDINGUNG DER WELLE-VORLAGE: traegtWelleVorlage kehrt
# immer true zurueck, und die Vorlagen-Sperre trifft einen Lauf, der die
# Welle-Vorlage nicht liest — der Altbestand-Lauf (kein Welle-Plan) sperrt
# dann mit falschem Grund an einer fehlenden Vorlage, statt still zu bleiben.
# Der Wächter haelt beide Richtungen am Lauf: der Altbestand bleibt ohne
# [vorlage], ein Wella-Lauf mit Plan sperrt namentlich.
# Grenze: der Fall misst die Welle-Bedingung, nicht die Slice-Bedingung
# (die traegt 900) und nicht die Verdrahtung (die traegt 896).
# · seit slice-report-stub-adopter-abweichung.
set -euo pipefail
sed -i 's~^func traegtWelleVorlage(b Bestand) bool { return len(b\.Plaene) > 0 }$~func traegtWelleVorlage(b Bestand) bool { return true }~' internal/archive/anwenden.go
