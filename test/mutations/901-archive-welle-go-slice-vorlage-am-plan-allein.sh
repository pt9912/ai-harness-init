#!/usr/bin/env bash
# files: internal/archive/anwenden.go
# expect: TestVorschauLiestDieSliceVorlageNurAmEigenenSlice
# verify: test-go
#
# KEHRT DIE LESENS-BEDINGUNG DER SLICE-VORLAGE ZURUECK: traegtSliceVorlage
# leitet statt vom eigenen Slice vom Umzugs-Satz ab (len(Umzuege(b)) > 0) —
# ein Lauf, der allein den Welle-Plan umzieht (0 Slices), liest die
# Slice-Vorlage nicht, sperrt dann aber an ihrer Abwesenheit (falscher Grund
# am Welle-Plan-Zustand). Mitfaerben-Satz, geprueft: die immer-true-Form von
# 900 faerbt diesen Waechter mit; der eigene Zahn dieses Falls ist die
# Umzugs-Rueckkehr, die 900 nicht traegt — unter ihr bleibt
# TestVorschauLiestDieSliceVorlageNurMitUmzug gruen und faerbt nur dieser
# Waechter. Grenze: der Fall misst die Slice-Bedingung am Plan-allein-Zustand,
# nicht die Welle-Bedingung (899) und nicht die Verdrahtung (896).
# · seit slice-report-stub-adopter-abweichung.
set -euo pipefail
sed -i 's~^func traegtSliceVorlage(b Bestand) bool { return len(b\.Slices()) > 0 }$~func traegtSliceVorlage(b Bestand) bool { return len(Umzuege(b)) > 0 }~' internal/archive/anwenden.go
