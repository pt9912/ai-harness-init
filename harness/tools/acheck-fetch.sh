#!/usr/bin/env bash
# acheck-fetch.sh — die a-check-Binary docker-los ziehen: anonymer OCI-Pull nach
# dem digest-gepinnten Manifest (ADR-0109, docker-los Pflicht-Weg, Image-Weg opt-in).
#
# WEG: anonyme OCI-Pull nach dem gesetzten A_CHECK_DIGEST über ghcr.io —
# Registry und Repo stehen an derselben A_CHECK_IMAGE-Stelle wie beim Image-Weg; der
# Token-Handshake dieses Zugangs ist gegen ghcr.io gepragt, andere Registrys
# traegt er nicht (hartes Pruefen unten, fail-closed). Dieselbe Mechanik wie der
# d-check-Zug (dcheck-fetch.sh) — ein eigenes Skript, weil die zwei Werkzeuge zwei
# Binary und zwei Pins sind: d-check und a-check sind zwei Tore, nicht zwei Namen
# desselben Zugs.
# Pin-Form Tag + Prüfsumme je ADR-0059 (LH-QA-02), fail-closed vor der Ablage.

# VERTRAG: harness/sensors/acheck-fetch.md — Weg-Wahl, Abwägung, Zuordnung
# Digest↔Binary (Kette Index↔Manifest↔Layer je Blob-Digest samt tar-Member-Grenze).
# Diese Stelle ist ihr Rang-Zeiger, keine zweite Fassung.
#
# FAIL-CLOSED: fehlt der Digest-Pin, haftet die Pruefform sha256:<64-hex> nicht,
# weicht Index, Manifest oder ein Blob von seiner Summe ab, nennt der Index kein
# linux-Manifest der Host-Architektur, traegt ein Layer eine nicht gepinnte
# Medienform, nennt kein gepruefter Layer das Member a-check — der Lauf bricht,
# ohne den Ablagepfad anzulegen. Ohne curl/sha256sum/tar bricht er laut am Aufruf:
# dieser Zug braucht die Werkzeuge an genau diesem Aufruf.
#
# NETZ an genau diesem Aufruf; kein Gate, keine Prerequisite-Kette.
set -euo pipefail

A_CHECK_IMAGE="${A_CHECK_IMAGE:-}"
A_CHECK_DIGEST="${A_CHECK_DIGEST:-}"
ablage="${A_CHECK_CARRIER:-.harness/state/bin/a-check}"

brauch() {
	command -v "$1" >/dev/null 2>&1 || {
		echo "acheck-fetch: $1 fehlt am Host — der docker-lose Zug braucht es an diesem Aufruf." >&2
		exit 2
	}
}
brauch curl
brauch sha256sum
brauch tar

[ -n "$A_CHECK_IMAGE" ] || {
	echo "acheck-fetch: A_CHECK_IMAGE ist nicht gesetzt — kein Tag-Pin." >&2
	exit 2
}
[ -n "$A_CHECK_DIGEST" ] || {
	echo "acheck-fetch: A_CHECK_DIGEST ist nicht gesetzt — fehlende Prüfsumme an gepinntem Tag (a-check.mk der Emission); fail-closed." >&2
	exit 2
}
# Pruefform exakt sha256:<64-hex> — 63- oder 65-hex tragen sie nicht (fail-closed).
if ! [[ "$A_CHECK_DIGEST" =~ ^sha256:[0-9a-f]{64}$ ]]; then
	echo "acheck-fetch: A_CHECK_DIGEST trägt nicht die Pruefform sha256:<64-hex> ($A_CHECK_DIGEST) — fail-closed." >&2
	exit 2
fi

# Ref-Zerlegung aus dem Tag-Pin: ghcr.io/pt9912/a-check:v0.23.2 -> Registry ghcr.io,
# Repo pt9912/a-check. Die Registry wird HARD gegen die gepragte Quelle gehalten:
# Image-Weg und dieser Zug ziehen dieselbe Summe, und ein A_CHECK_IMAGE mit
# fremdem Registry-Praefix liesse die zwei Wege denselben Pin aus verschiedenen
# Urspruengen lesen — der Lauf bricht, statt das Praefix still durchzulassen.
ref="${A_CHECK_IMAGE%:*}"
registry="${ref%%/*}"
repo="${ref#*/}"
if [ "$registry" != "ghcr.io" ]; then
	echo "acheck-fetch: Registry '$registry' aus A_CHECK_IMAGE ist nicht die gepraegte Quelle (ghcr.io) — der Zug zieht keine Summe aus einem anderen Ursprung; fail-closed." >&2
	exit 2
fi
case "$A_CHECK_IMAGE" in
*:* | */*) ;;
*)
	echo "acheck-fetch: A_CHECK_IMAGE traegt keine Registry/Repo-Form ($A_CHECK_IMAGE)." >&2
	exit 2
	;;
esac

# Host-Plattform: der docker-lose Weg laeuft am Linux-Host (AGENTS.md 3.9); die
# Image-Index-Plattform-Menge des Pins ist linux/amd64 + linux/arm64 (ADR-0088-Klasse
# der a-check-Index-Kette).
os="$(uname -s)"
if [ "$os" != "Linux" ]; then
	echo "acheck-fetch: Host-OS ist $os — der docker-lose Zug fuer a-check traegt linux (Index-Plattform-Menge); der Image-Weg bleibt Weg fuer die uebrige Plattform." >&2
	exit 2
fi
arch="${ACHECK_ARCH:-$(uname -m)}"
case "$arch" in
x86_64 | amd64) a="amd64" ;;
aarch64 | arm64) a="arm64" ;;
*)
	echo "acheck-fetch: unbekannte Architektur (uname -m: $arch) — der Index des Pins fuehrt amd64, arm64." >&2
	exit 2
	;;
esac

tmp="$(mktemp -d "${TMPDIR:-/tmp}/acheck-fetch.XXXXXXXX")"
trap 'rm -rf "$tmp"' EXIT

verifiziere() {
	# verifiziere <datei> <erwartet-hex> <gegenstand> — eine Abweichung bricht
	# fail-closed, ohne abzulegen.
	local ist
	ist="$(sha256sum "$1")" && ist="${ist%% *}"
	if [ "$ist" != "$2" ]; then
		echo "acheck-fetch: Abweichung bei $3 — ist $ist, erwartet $2 (Pin $A_CHECK_DIGEST). Nichts abgelegt." >&2
		exit 1
	fi
}

token="$(curl -fsS --max-time 60 "https://$registry/token?scope=repository:$repo:pull" \
	| sed -n 's/.*"token":"\([^"]*\)".*/\1/p')"
[ -n "$token" ] || {
	echo "acheck-fetch: kein Pull-Token vom Token-Handshake — anonym gegen $registry nicht durchkommen." >&2
	exit 2
}

index_media='application/vnd.oci.image.manifest.v1+json, application/vnd.oci.image.index.v1+json, application/vnd.docker.distribution.manifest.v2+json, application/vnd.docker.distribution.manifest.list.v2+json'
curl -fsS --max-time 60 -H "Authorization: Bearer $token" -H "Accept: $index_media" \
	-o "$tmp/index.json" "https://$registry/v2/$repo/manifests/$A_CHECK_DIGEST"
verifiziere "$tmp/index.json" "${A_CHECK_DIGEST#sha256:}" "Index-Bytes gegen den Digest-Pin"

# Plattform-Manifest SUCHEN AM INDEX-EINTRAG (das Manifest selbst traegt keine
# architecture — nur sein Eintrag im Index); die Manifest-Bytes werden danach
# IMMER gegen ihren Index-Digest geprueft.
index_flat="$(tr -d '[:space:]' <"$tmp/index.json")"
manifest_digest="$(printf '%s' "$index_flat" \
	| grep -oE '"mediaType":"(application/vnd\.oci\.image\.manifest\.v1\+json|application/vnd\.docker\.distribution\.manifest\.v2\+json)","digest":"sha256:[a-f0-9]{64}","size":[0-9]+,"platform":\{"architecture":"'"$a"'","os":"linux"\}' \
	| grep -oE 'sha256:[a-f0-9]{64}' | head -n1 || true)"
[ -n "$manifest_digest" ] || {
	echo "acheck-fetch: der Index des Pins traegt kein linux/$a-Plattform-Manifest." >&2
	exit 2
}
curl -fsS --max-time 60 -H "Authorization: Bearer $token" -H "Accept: $index_media" \
	-o "$tmp/platform.json" "https://$registry/v2/$repo/manifests/$manifest_digest"
verifiziere "$tmp/platform.json" "${manifest_digest#sha256:}" "Plattform-Manifest-Bytes gegen den Index-Eintrag"

# Layer-Zuordnung: die Medienform steht JE LAYER im Manifest (an den Content
# gebunden, dessen Digest der Manifest-Eintrag traegt) und entscheidet gzip
# oder plain — ein plain-Layer faehrt denselben Weg ohne das z-Glied.
platform_flat="$(tr -d '[:space:]' <"$tmp/platform.json")"
geladen=0
layereintraege="$(printf '%s' "$platform_flat" \
	| grep -oE '"mediaType":"[^"]*image\.layer[^"]*","digest":"sha256:[a-f0-9]{64}"' || true)"
[ -n "$layereintraege" ] || {
	echo "acheck-fetch: das Plattform-Manifest nennt keinen tar-Layer — Medienform nicht getragen." >&2
	exit 2
}
gefunden=""
for eintrag in $layereintraege; do
	media="$(printf '%s' "$eintrag" | sed -n 's/.*"mediaType":"\([^"]*\)".*/\1/p')"
	d="$(printf '%s' "$eintrag" | sed -n 's/.*"digest":"\(sha256:[a-f0-9]*\)".*/\1/p')"
	case "$media" in
	*+gzip) zflag="z" ;;
	*v1.tar) zflag="" ;;
	*)
		echo "acheck-fetch: Layer-Medienform '$media' ist nicht getragen (tar oder tar+gzip) — fail-closed, nichts abgelegt." >&2
		exit 2
		;;
	esac
	blob="$tmp/layer.tar"
	curl -fsSL --max-time 120 -H "Authorization: Bearer $token" -o "$blob" \
		"https://$registry/v2/$repo/blobs/$d"
	verifiziere "$blob" "${d#sha256:}" "Layer-Blob-Bytes gegen den Manifest-Eintrag"
	member="$(tar -t${zflag}f "$blob" | grep -E '(^|/)a-check$' | head -n1 || true)"
	if [ -n "$member" ]; then
		extract="$tmp/extract"
		mkdir -p "$extract"
		tar -x${zflag}f "$blob" -C "$extract" "$member"
		gefunden="$extract/$member"
		geladen=$((geladen + 1))
		break
	fi
	geladen=$((geladen + 1))
done
if [ -z "$gefunden" ]; then
	echo "acheck-fetch: kein gepruefter Layer traegt ein Member a-check — die Zuordnung Pin zu Binary ist entfallen; nichts abgelegt." >&2
	exit 1
fi

mkdir -p "$(dirname "$ablage")"
cp "$gefunden" "$ablage"
chmod 0755 "$ablage"

echo "acheck-fetch: a-check abgelegt ($(cd "$(dirname "$ablage")" && pwd)/$(basename "$ablage")) — Pull nach $A_CHECK_DIGEST, $geladen Layer geprueft (anonymer OCI-Zug, docker-los)."
