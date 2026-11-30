#!/usr/bin/env bash
# files: harness/tools/ci-runner-setup.sh
# expect: ci-runner-setup.sh: der java-Zug trägt die JVM-Mindestform 21 und nennt openjdk-21-jdk-headless (Form jvm21)
# verify: test-bats
#
# INSTALLIERT DEN JDK-VORBESTAND STATT DER MINDESTFORM: der Install liest
# default-jdk-headless, eine Distribution folgt damit dem JDK-17-Vorbestand
# des Runners, statt ihn zu heben — der Java-Code-Gate-Stack bricht unter der
# Fassungs-Schwelle (Checkstyle-Pin im Gerüst, ADR-0094 Festlegung 2). Der
# Wächter hält die Mindestform-Zeile gegen den Skript-Quellbestand (JVM_SOLL=21,
# openjdk-Nennung, kein default-jdk-headless) und färbt beide Fehler-Nennungen
# rot (test/ci-runner-ohne-docker.bats, Fall jvm21-Install). Die Wirkung am
# Runner — der PATH trägt JVM 21 vor dem Vorbestand — trägt der reale CI-Lauf,
# nicht dieser Fall (Grenze im Kopf der Bats-Datei).
set -euo pipefail
sed -i "s/\"openjdk-\${JVM_SOLL}-jdk-headless\"/default-jdk-headless/" harness/tools/ci-runner-setup.sh
