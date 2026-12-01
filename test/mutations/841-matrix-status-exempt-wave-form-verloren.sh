#!/usr/bin/env bash
# carveout: ausnahme22
# files: .d-check.yml
# expect: matrix: die status-Ausnahme traegt die Baseline-Fassung wave-*.md nicht
#
# Entzieht der status-Ausnahme-Zelle der matrix den Eintrag der Baseline-Fassung
# wave-*.md: der Eintrag der Bestands-Fassung welle-*.md bleibt, die zweite Fassung
# faellt wieder unter die Status-Pruefung der class aussen. Rot faerbt der
# Wächter-Nachzug test/waves-modul-wiring.bats (@test "matrix: status-Ausnahme
# traegt die Welle-Dateien je Fassung als eigenen Eintrag"); der Anker misst gegen
# den Quell-Bestand (MR-071), der Wächter hält den Anker am Commit (MR-090).
set -euo pipefail
sed -i 's/, "docs\/plan\/planning\/done\/wave-\*\.md"//' .d-check.yml
