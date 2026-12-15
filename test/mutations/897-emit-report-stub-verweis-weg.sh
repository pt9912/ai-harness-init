#!/usr/bin/env bash
# files: internal/emit/templates.go
# expect: fixture: emit.isRecurring fuehrt genau die Vorlagen mit Platzhalter im Ziel-Pfad
# verify: test-bats
set -euo pipefail
sed -i 's/, "archive-stub-report.template.md"//' internal/emit/templates.go
