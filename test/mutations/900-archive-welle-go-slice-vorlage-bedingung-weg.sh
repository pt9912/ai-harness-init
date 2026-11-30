#!/usr/bin/env bash
# files: internal/archive/anwenden.go
# expect: TestVorschauLiestDieSliceVorlageNurMitUmzug
# verify: test-go
#
# ENZIEHT DIE LESENS-BEDINGUNG DER SLICE-VORLAGE: traegtSliceVorlage kehrt
# immer true zurueck, und die zwei Zustaende, in denen schreibeStubs die
# Vorlage nicht liest, sperren an ihrer Abwesenheit — der Lauf ohne Umzug
# (kein eigener Slice, kein Welle-Plan) und der Lauf, der allein den
# Welle-Plan umzieht (0 Slices). Der benannte Wächter haelt die erste Richtung
# am Lauf; der Fall 901 traegt die zweite (die Rueckkehr zum Umzugs-Satz) und
# mitfaerbt an derselbe Zustand. Vor der Bedingung len(b.Slices()) > 0 trug
# diese Anlage die Form len(Umzuege(b)) > 0 (seit dem Folgeschlag-Fix steht
# die Bedingung am eigenen Slice).
# Grenze: der Fall misst das Enziehen der Bedingung beider Richtungen, nicht
# die Welle-Bedingung (899) und nicht die Verdrahtung (896).
# MR-071: der sed-Anker steht im Quell-Bestand.
# · seit slice-report-stub-adopter-abweichung.
set -euo pipefail
sed -i 's~^func traegtSliceVorlage(b Bestand) bool { return len(b\.Slices()) > 0 }$~func traegtSliceVorlage(b Bestand) bool { return true }~' internal/archive/anwenden.go
