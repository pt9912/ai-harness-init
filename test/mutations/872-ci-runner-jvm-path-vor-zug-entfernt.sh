#!/usr/bin/env bash
# files: harness/tools/ci-runner-setup.sh
# expect: ci-runner-setup.sh: das 21-bin-Verzeichnis setzt sich vorn am PATH, die Prüfform fällt fail-closed (Form jvm21)
# verify: test-bats
#
# SCHREIBT DEN BIN-ZUG IN EINE ANDERE LEITUNG: das bin-Verzeichnis des JDK 21
# landet statt an $GITHUB_PATH an /dev/null — die Folgerschritte des Workflows
# hängen keine Zeile VORN an ihren PATH mehr, der JDK-17-Vorbestand bleibt am
# PATH vorn. Der Wächter hält den Vor-Zug gegen den Skript-Quellbestand
# (GITHUB_PATH-Zeile, PATH-Vor-Zug dieses Laufs, fail-closed-Prüfform) und
# färbt an der entzogenen Vor-Zug-Zeile rot (test/ci-runner-ohne-docker.bats,
# Fall jvm21-Vor-Zug). Die Wirkung am Runner trägt der reale CI-Lauf, nicht
# dieser Fall (Grenze im Kopf der Bats-Datei).
set -euo pipefail
sed -i "s|>> \"\$GITHUB_PATH\"|>> /dev/null|" harness/tools/ci-runner-setup.sh
