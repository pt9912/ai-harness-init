#!/usr/bin/env bats
# acheck-fetch.bats — Zaehne am docker-losen a-check-Zugang (anonymer OCI-Pull
# nach A_CHECK_DIGEST, harness/tools/acheck-fetch.sh). Dieselbe Fixture-Form wie
# test/dcheck-fetch.bats: der Registry-Zug steht als curl-Stub vor PATH, ALLES
# DAHINTER laeuft real — die Digest-Kette Index(=Pin) ↔ Plattform-Manifest ↔
# Layer-Blob wird je Blob byte-verifiziert, das tar-Member wird aus dem geprueften
# Layer extrahiert und an die Ablage gelegt (ausfuehrbar).
#
# HERMETISCH: kein Docker, kein Netz.
#
# ROT-GEGENPROBEN (AGENTS.md 3.6), je Fall der benannte Grund:
#   - Geht der Lauf ohne Digest-Pin an (fehlende Pruefsumme, falsche Pruefform),
#     faerbt der Vorab-Fall rot — die Ablage duerfte ohne Pin entstehen.
#   - Serviert der Blob-Stub abweichende Bytes an derselben Stelle der Kette,
#     faerbt der Mismatch-Fall rot — der Lauf bricht, ohne abzulegen.
#   - Traegt kein gepruefter Layer das Member a-check, faerbt der Zuordnungs-Fall
#     rot — sonst legen gepruefte Blobs still nichts ab.

setup() {
  bats_require_minimum_version 1.5.0
  REPO="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
  SKRIPT="$REPO/harness/tools/acheck-fetch.sh"
  TMP="$BATS_TEST_TMPDIR"
  SHIM="$TMP/bin"
  mkdir -p "$SHIM"

  # Blob-Fixture: tar.gz mit dem Member a-check — der Happy-Fall misst, dass der
  # abgelegte Binary STARTET, nicht nur liegt.
  printf '#!/usr/bin/env sh\necho acheck-echo-ok\n' >"$TMP/a-check"
  (cd "$TMP" && tar -czf "$TMP/blob.bin" a-check)
  blob_sha="$(sha256sum "$TMP/blob.bin" | awk '{print $1}')"

  # Blob ohne das Member (fuer den Zuordnungs-Fall).
  printf 'kein member\n' >"$TMP/leer"
  (cd "$TMP" && tar -czf "$TMP/blob2.bin" leer)
  blob2_sha="$(sha256sum "$TMP/blob2.bin" | awk '{print $1}')"

  build_manifest() {
    local blob_digest="$1" out="$2"
    printf '{"schemaVersion":2,"mediaType":"application/vnd.oci.image.manifest.v1+json","config":{"mediaType":"application/vnd.oci.image.config.v1+json","digest":"sha256:%064d","size":100},"layers":[{"mediaType":"application/vnd.oci.image.layer.v1.tar+gzip","digest":"%s","size":100}]}' \
      1 "$blob_digest" >"$out"
  }
  build_manifest "sha256:$blob_sha" "$TMP/manifest-amd64.json"
  manifest_sha="$(sha256sum "$TMP/manifest-amd64.json" | awk '{print $1}')"
  build_manifest "sha256:$blob2_sha" "$TMP/manifest-leer.json"
  manifest_leer_sha="$(sha256sum "$TMP/manifest-leer.json" | awk '{print $1}')"

  build_index() {
    local manifest_digest="$1" out="$2"
    printf '{"schemaVersion":2,"mediaType":"application/vnd.oci.image.index.v1+json","manifests":[{"mediaType":"application/vnd.oci.image.manifest.v1+json","digest":"%s","size":100,"platform":{"architecture":"amd64","os":"linux"}},{"mediaType":"application/vnd.oci.image.manifest.v1+json","digest":"%s","size":100,"platform":{"architecture":"arm64","os":"linux"}}]}' \
      "$manifest_digest" "$manifest_digest" >"$out"
  }
  build_index "sha256:$manifest_sha" "$TMP/index.json"
  index_sha="$(sha256sum "$TMP/index.json" | awk '{print $1}')"
  build_index "sha256:$manifest_leer_sha" "$TMP/index-leer.json"
  index_leer_sha="$(sha256sum "$TMP/index-leer.json" | awk '{print $1}')"

  cat >"$SHIM/curl" <<'ENDE'
#!/usr/bin/env bash
set -eu
dest=""
url=""
while [ $# -gt 0 ]; do
  case "$1" in
    -o) dest="$2"; shift 2 ;;
    -*) shift ;;
    *) url="$1"; shift ;;
  esac
done
printf '%s\n' "$url" >>"$ACK_SHIM_LOG"
digest=""
case "$url" in
  */token?*) printf '{"token":"stub-token"}'; exit 0 ;;
  */manifests/*) digest="${url##*/manifests/}" ;;
  */blobs/*) digest="${url##*/blobs/}" ;;
  *) printf 'unknown URL' >&2; exit 1 ;;
esac
[ -n "$dest" ] || exit 1
quelle="$(awk -F'\t' -v key="$digest" '$1 == key { print $2; exit }' "$ACK_SHIM_MAP")"
[ -n "$quelle" ] || {
  printf '404' >&2
  exit 22
}
if [ "${ACK_SHIM_VERFAELSCHT_BLOB:-}" = "1" ] && case "$url" in */blobs/*) true ;; *) false ;; esac; then
  printf 'andere-bytes' >"$dest"
else
  cp "$quelle" "$dest"
fi
ENDE
  chmod 0755 "$SHIM/curl"
  export PATH="$SHIM:$PATH"
  export ACK_SHIM_LOG="$TMP/shim.log"
  : >"$ACK_SHIM_LOG"
  {
    printf 'sha256:%s\t%s\n' "$blob_sha" "$TMP/blob.bin"
    printf 'sha256:%s\t%s\n' "$blob2_sha" "$TMP/blob2.bin"
    printf 'sha256:%s\t%s\n' "$manifest_sha" "$TMP/manifest-amd64.json"
    printf 'sha256:%s\t%s\n' "$manifest_leer_sha" "$TMP/manifest-leer.json"
    printf 'sha256:%s\t%s\n' "$index_leer_sha" "$TMP/index-leer.json"
    printf 'sha256:%s\t%s\n' "$index_sha" "$TMP/index.json"
  } >"$TMP/map"
  export ACK_SHIM_MAP="$TMP/map"
}

@test "fail-closed vor dem Registry-Zug: fehlende Pruefsumme und falsche Pruefform brechen, ohne abzulegen" {
  run env A_CHECK_IMAGE='ghcr.io/pt9912/a-check:v0.99.0' \
    A_CHECK_CARRIER="$TMP/ablage/a-check" \
    bash "$SKRIPT"
  [ "$status" -eq 2 ]
  printf '%s' "$output" | grep -qF 'fehlende Prüfsumme an gepinntem Tag'
  [ ! -d "$TMP/ablage" ]
  run env A_CHECK_IMAGE='ghcr.io/pt9912/a-check:v0.99.0' A_CHECK_DIGEST='nur-ein-wort' \
    A_CHECK_CARRIER="$TMP/ablage/a-check" \
    bash "$SKRIPT"
  [ "$status" -eq 2 ]
  printf '%s' "$output" | grep -qF 'Pruefform sha256'
  printf '%s' "$output" | grep -qF 'acheck-fetch:'
}

@test "happy: die Kette Pin↔Index↔Manifest↔Blob traegt, das Member wird gelegt und startet, docker-los" {
  run env A_CHECK_IMAGE='ghcr.io/pt9912/a-check:v0.99.0' \
    A_CHECK_DIGEST="sha256:$index_sha" \
    ACHECK_ARCH=amd64 \
    A_CHECK_CARRIER="$TMP/ablage/a-check" \
    bash "$SKRIPT"
  [ "$status" -eq 0 ]
  [ -x "$TMP/ablage/a-check" ]
  PATH="$TMP/ablage:$PATH" "$TMP/ablage/a-check" | grep -qF 'acheck-echo-ok'
  printf '%s' "$output" | grep -qF '1 Layer geprueft'
}

@test "rot: verfaelschte Blob-Bytes an derselben Stelle der Kette brechen, ohne abzulegen" {
  run env ACK_SHIM_VERFAELSCHT_BLOB=1 \
    A_CHECK_IMAGE='ghcr.io/pt9912/a-check:v0.99.0' \
    A_CHECK_DIGEST="sha256:$index_sha" \
    ACHECK_ARCH=amd64 \
    A_CHECK_CARRIER="$TMP/ablage/a-check" \
    bash "$SKRIPT"
  [ "$status" -eq 1 ]
  printf '%s' "$output" | grep -qF 'Abweichung bei'
  [ ! -d "$TMP/ablage" ]
}

@test "rot: kein gepruefter Layer traegt das Member a-check — nichts abgelegt" {
  run env A_CHECK_IMAGE='ghcr.io/pt9912/a-check:v0.99.0' \
    A_CHECK_DIGEST="sha256:$index_leer_sha" \
    ACHECK_ARCH=amd64 \
    A_CHECK_CARRIER="$TMP/ablage/a-check" \
    bash "$SKRIPT"
  [ "$status" -eq 1 ]
  printf '%s' "$output" | grep -qF 'kein gepruefter Layer traegt ein Member a-check'
  [ ! -d "$TMP/ablage" ]
}
