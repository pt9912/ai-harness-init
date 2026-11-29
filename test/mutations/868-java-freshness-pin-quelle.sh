#!/usr/bin/env bash
# files: harness/tools/java-freshness.sh
# expect: java-freshness: --pinned liest DefaultJavaVersion aus internal/gen/java.go
#
# Das Skript sucht den Pin unter einem Konstanten-Namen, den internal/gen/java.go
# nicht fuehrt: `--pinned` liefert leer, und der volle Lauf urteilte ueber keinen Pin.
# Rot wird allein der genannte Fall in test/java-freshness.bats; die uebrigen Faelle
# reichen den Pin als Argument oder ueber JAVA_PINNED (LH-QA-02, ADR-0094 Festlegung 2).
set -euo pipefail
sed -i 's/const DefaultJavaVersion = /const DefaultJavaVer = /' harness/tools/java-freshness.sh
