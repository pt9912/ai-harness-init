#!/usr/bin/env bash
# files: harness/tools/java-freshness.sh
# expect: java-freshness: Varianten-Suffix, anderes JDK und Kurz-Tag zaehlen nicht als neuerer Tag
#
# Der Kandidaten-Filter verliert das schliessende Anfuehrungszeichen hinter dem
# JDK-Suffix: ein Varianten-Tag wie 9.10.1-jdk21-alpine zaehlt dann als 9.10.1-jdk21 und
# meldet einen neueren Tag, den es fuer den Pin nicht gibt. Rot wird allein der genannte
# Fall in test/java-freshness.bats; die uebrigen Fixtures tragen keinen abweichenden
# jdk21-Kandidaten hinter einem Suffix (LH-QA-02, ADR-0094 Festlegung 2).
set -euo pipefail
sed -i 's/suffix}\\"" \\/suffix}" \\/' harness/tools/java-freshness.sh
