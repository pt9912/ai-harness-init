#!/usr/bin/env bash
# files: internal/archive/anwenden.go
# expect: TestVorschauLiestDieSliceVorlageNurMitUmzug
# verify: test-go
#
# ENZIEHT DIE LESENS-BEDINGUNG DER SLICE-VORLAGE: traegtSliceVorlage kehrt
# immer true zurueck, und die zwei Zustaende, in denen schreibeStubs die
# Vorlage nicht liest, sperren an ihrer Abwesenheit — der Lauf ohne eigenen
# Slice (kein eigener Slice, kein Welle-Plan) und der Lauf, der allein den
# Welle-Plan umzieht (0 Slices). Der benannte Wächter haelt die erste Richtung
# am Lauf; der Fall 901 traegt die zweite.
#
# Mitfaerben-Satz, geprueft: die immer-true-Form dieses Falls faerbt auch den
# Waechter TestVorschauLiestDieSliceVorlageNurAmEigenenSlice (Fall 901) mit;
# der eigene Zahn dieses Falls ist die erste Richtung am ohne-eigenem-Slice-
# Zustand — die Umzugs-Rueckkehr (die Form von 901, len(Umzuege(b)) > 0)
# faerbt nur den Waechter 901s, waehrend der hier benannte Waechter dabei
# gruen bleibt.
# Grenze: der Fall misst das Enziehen der Bedingung, nicht die Welle-Bedingung
# (899) und nicht die Verdrahtung (896).
# MR-071: der sed-Anker steht im Quell-Bestand.
# · seit slice-report-stub-adopter-abweichung.
set -euo pipefail
sed -i 's~^func traegtSliceVorlage(b Bestand) bool { return len(b\.Slices()) > 0 }$~func traegtSliceVorlage(b Bestand) bool { return true }~' internal/archive/anwenden.go
