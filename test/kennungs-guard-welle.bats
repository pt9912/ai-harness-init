#!/usr/bin/env bats
# kennungs-guard-welle.bats — haelt die drei Gegenbeispielformen der Welle-Klasse
# am Kennungs-Guard des E2E-Laeufers (harness/tools/full-smoke.sh,
# kennungs_form_im_ziel) an der Baseline-Fassung wave- gebunden: die ADR-Form, die
# spec-straten-Form samt ihrer Schwaechung und der Ausweg-Marker (ADR-0117
# Festlegung 5/6). Guard und Forms tragen der in-flight-Stand; dieser Waechter
# haelt die Form-Zeilen gegen ein stilles Entziehen je Fassung. Was die Guard
# WIRKUNG im gebootstrappten Ziel misst, traegt der E2E-Lauf selbst (make
# full-smoke, CI auf frischem Klon) — dieser Text-Waechter haelt die Form-Zeilen,
# nicht die Ziel-Wirkung.

setup() {
  REPO="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
  E2E="$REPO/harness/tools/full-smoke.sh"
}

@test "kennungs-guard: die adr-Form traegt die Baseline-Fassung wave" {
  grep -F 'Eingeplant in wave-cache-warmup.' "$E2E" > /dev/null || {
    echo "kennungs-guard: die adr-Form traegt die Baseline-Fassung wave nicht" >&2
    false
  }
}

@test "kennungs-guard: die spec-straten-Form samt Schwaechung traegt die Baseline-Fassung wave" {
  grep -F '{from: spec-straten, to: wave, allow: false}/d' "$E2E" > /dev/null || {
    echo "kennungs-guard: die spec-straten-Form traegt die Baseline-Fassung wave nicht" >&2
    false
  }
}

@test "kennungs-guard: der Ausweg-Marker nimmt die ADR-Zeile mit der wave-Fassung aus" {
  grep -F 'eingeplant in wave-cache-warmup. <!-- d-check:status-provenance -->' "$E2E" > /dev/null || {
    echo "kennungs-guard: der Ausweg-Marker traegt die wave-Fassung nicht" >&2
    false
  }
}
