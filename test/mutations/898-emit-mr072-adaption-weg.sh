#!/usr/bin/env bash
# files: internal/emit/templates.go
# expect: TestTemplates_MinimalQuelle
# verify: test-go
set -euo pipefail
sed -i '/out\[umzugStubVorlageTarget\] = bytes.Clone(umzugStubVorlage)/a\	out["harness/conventions/MR-072-review-report-bekommt-beim-archivieren-einen-stub.md"] = []byte("# MR-072")' internal/emit/templates.go
