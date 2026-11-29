#!/usr/bin/env bats
# java-freshness.bats — Tests fuer die gradle-Image-Tag-Freshness-Achse des
# Java-Skeletts (harness/tools/java-freshness.sh, LH-FA-04, LH-QA-02, ADR-0094
# Festlegung 2). Docker-only im gepinnten bats-Image (make test).
#
# Gemessen wird netzlos: das Lesen des Pins aus internal/gen/java.go (`--pinned`),
# der Kandidaten-Filter ueber Fixture-Tags (`--latest`), das Urteil, das der volle Lauf
# nach dem Fetch ruft (`--judge`), der Vergleich (`--compare`) und der Abbruch des vollen Laufs bei einem Pin ausserhalb der Form X.Y.Z-jdk<NN>,
# der vor dem Fetch endet. Den Fetch gegen Docker Hub ruft keiner dieser Tests.

setup() {
  REPO="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
  JA_FRESH="$REPO/harness/tools/java-freshness.sh"
  # Ausschnitt einer Docker-Hub-Tag-Antwort: 9.9.2-jdk21 ist der hoechste Kandidat
  # der JDK-Achse 21; die uebrigen Tags sind Varianten, Kurz-Tags oder andere JDKs.
  FIX_NEUER='{"name":"9.9.2-jdk21"},{"name":"9.9.0-jdk21"},{"name": "9.8.0-jdk21"},{"name":"9.9-jdk21"},{"name":"jdk21"}'
  # Nur Tags ausserhalb der Achse: hoeheres Gradle hinter einem Varianten-Suffix
  # (9.10.1 liefe als 9.10.1-jdk21 ein, traege der Filter das schliessende
  # Anfuehrungszeichen nicht), anderem JDK oder Kurzform. Kandidat ist allein der Pin.
  FIX_FREMD='{"name":"9.9.2-jdk21"},{"name":"9.10.1-jdk21-alpine"},{"name":"9.9.2-jdk25"},{"name":"10.0-jdk21"}'
}

@test "java-freshness: --pinned liest DefaultJavaVersion aus internal/gen/java.go in der Form X.Y.Z-jdkNN" {
  run bash "$JA_FRESH" --pinned
  [ "$status" -eq 0 ]
  expected="$(sed -n 's/^const DefaultJavaVersion = "\(.*\)"$/\1/p' "$REPO/internal/gen/java.go")"
  [ -n "$expected" ]
  [ "$output" = "$expected" ]
  [[ "$output" =~ ^[0-9]+\.[0-9]+\.[0-9]+-jdk[0-9]+$ ]]
}

@test "java-freshness: veralteter Pin meldet VERALTET mit beiden Tags (Exit 1)" {
  latest="$(bash "$JA_FRESH" --latest "9.9.0-jdk21" "$FIX_NEUER")"
  [ "$latest" = "9.9.2-jdk21" ]
  run bash "$JA_FRESH" --compare "9.9.0-jdk21" "$latest"
  [ "$status" -eq 1 ]
  grep -q 'java-gradle: VERALTET' <<<"$output"
  grep -q 'gepinnt: 9.9.0-jdk21' <<<"$output"
  grep -q 'latest:  9.9.2-jdk21' <<<"$output"
}

@test "java-freshness: aktueller Pin meldet keinen Drift (Exit 0, kein VERALTET)" {
  latest="$(bash "$JA_FRESH" --latest "9.9.2-jdk21" "$FIX_NEUER")"
  run bash "$JA_FRESH" --compare "9.9.2-jdk21" "$latest"
  [ "$status" -eq 0 ]
  grep -q 'java-gradle: aktuell' <<<"$output"
  ! grep -q 'VERALTET' <<<"$output"
}

@test "java-freshness: Varianten-Suffix, anderes JDK und Kurz-Tag zaehlen nicht als neuerer Tag" {
  run bash "$JA_FRESH" --latest "9.9.2-jdk21" "$FIX_FREMD"
  [ "$status" -eq 0 ]
  [ "$output" = "9.9.2-jdk21" ]
}

@test "java-freshness: latest kommt allein aus den gelieferten Tags, der Pin ist kein Kandidat" {
  run bash "$JA_FRESH" --latest "9.10.0-jdk21" "$FIX_NEUER"
  [ "$status" -eq 0 ]
  [ "$output" = "9.9.2-jdk21" ]
}

@test "java-freshness: Pin ueber jedem gelieferten Kandidaten gibt kein Urteil (Exit 2)" {
  run bash "$JA_FRESH" --judge "9.10.0-jdk21" "$FIX_NEUER"
  [ "$status" -eq 2 ]
  grep -qF 'java-gradle: KEIN URTEIL: gepinnt 9.10.0-jdk21 steht nicht unter den gelieferten Tags, und keiner liegt darueber (hoechster gelieferter: 9.9.2-jdk21)' <<<"$output"
  ! grep -q 'aktuell' <<<"$output"
  ! grep -q 'VERALTET' <<<"$output"
}

@test "java-freshness: Pin nicht geliefert, ein hoeherer Tag schon, meldet VERALTET (Exit 1)" {
  run bash "$JA_FRESH" --judge "9.7.0-jdk21" "$FIX_NEUER"
  [ "$status" -eq 1 ]
  grep -q 'java-gradle: VERALTET' <<<"$output"
  grep -q 'latest:  9.9.2-jdk21' <<<"$output"
}

@test "java-freshness: --judge mit geliefertem Pin als hoechstem Tag meldet aktuell (Exit 0)" {
  run bash "$JA_FRESH" --judge "9.9.2-jdk21" "$FIX_NEUER"
  [ "$status" -eq 0 ]
  grep -q 'java-gradle: aktuell' <<<"$output"
}

@test "java-freshness: ohne Kandidaten kein latest, der Vergleich urteilt nicht (Exit 2)" {
  latest="$(bash "$JA_FRESH" --latest "9.9.0-jdk21" '{"name":"9.9.2-jdk25"}')"
  [ "$latest" = "" ]
  run bash "$JA_FRESH" --compare "9.9.0-jdk21" "$latest"
  [ "$status" -eq 2 ]
  grep -q 'FETCH-FEHLER' <<<"$output"
  ! grep -q 'VERALTET' <<<"$output"
}

@test "java-freshness: Pin ausserhalb der Form X.Y.Z-jdkNN bricht vor dem Fetch mit Exit 2 ab" {
  run env JAVA_PINNED="9.9-jdk21" bash "$JA_FRESH" </dev/null
  [ "$status" -eq 2 ]
  grep -q "KEIN URTEIL: kein gepinnter Wert in der Form X.Y.Z-jdk<NN> — gelesen: '9.9-jdk21'" <<<"$output"
  ! grep -q 'VERALTET' <<<"$output"
}
