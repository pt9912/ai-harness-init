#!/usr/bin/env bash
# files: harness/tools/mutate.sh
# expect: liest bei aktiver Konkurrenz die Konkurrenz-Klasse
# verify: test-bats
#
# entzieht den Attributions-Zug des Treibers: der Aufruf von konkurrenz_attribution
# im falscher-Grund-Zweig von run_case greift nie mehr, der Befund eines
# smoke/full-smoke-Falls faellt trotz Konkurrenz-Markierung zur Baum-Verdikt-Form
# zurueck. Die Block-Gruppe "Konkurrenz-Fingerprint und -Attribution" in
# test/mutate-driver.bats faerbt an der fehlenden Klasse im Befund-Grund rot —
# "driver: der Befund eines full-smoke-Falls liest bei aktiver Konkurrenz die
# Konkurrenz-Klasse statt dem Baum-Verdikt" und die smoke-Haelfte (der Filter der
# expect-Zeile trifft den full-smoke-Waechter am Namen). Anlage misst den sed-Anker
# gegen den Quell-Bestand (MR-071: die Zeile steht genau einmal); Anker am Commit
# (MR-090).
set -euo pipefail
sed -i "s,if konkurrenz_attribution \"\$verify\"; then,if false; then," harness/tools/mutate.sh
