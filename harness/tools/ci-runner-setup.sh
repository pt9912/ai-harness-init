#!/usr/bin/env bash
# ci-runner-setup.sh — Runner-Setup der CI-Jobs: die Pflicht-Werkzeuge des Inventars
# an deren Soll stellen (harness/tools/environment-inventory.txt, Spalte 4).
#
# WARUM DIESES SKRIPT STATT ZWEITER DEFINITION IM WORKFLOW. Die CI-Jobs (ci.yml,
# mutate.yml, mutate-branch.yml) rufen nur make-Ziele (MR-014 Setzung 1), und der
# docker-lose Pflicht-Weg (ADR-0109) adressiert das Werkzeug über den PATH des
# Runners — `make environment-check` (erster Check der gates-Kette) belegt ihn.
# Ohne Setup färbt jeder frische Runner am environment-check rot: `go` und
# `golangci-lint` tragen die Prüfform exakt (Soll abgeleitet von GO_VERSION bzw.
# GOLANGCI_LINT_VERSION), `bats`/`shellcheck`/`actionlint` die Prüfform Anwesenheit.
#
# EINE QUELLE. Kein Soll-Wert der Inventar-Werkzeuge steht in diesem Skript literal: der
# Soll je Werkzeug ist die Spalte 4 seiner Inventar-Zeile; der Stellen-Abgleich der Doku-Gate-
# Konfiguration (.d-check.yml, pinsync) hält die abgeleitete Inventar-Zeile
# byte-genau gegen die Pin-Stellen. Weicht ein Pin ab, färbt pinsync das Doku-Gate
# rot, bevor dieser Setup still ein altes Soll trägt; passt das Werkzeug am Runner
# nicht zum Inventar, bricht der Lauf an environment-check (Umgebungs-Befund).
#
# WAS ES TUT. Ein exakt-Werkzeug (go, golangci-lint), dessen PATH-Fassung nicht das
# Soll trägt, wird nach $HARNESS_CI_DIR/bin installiert — die Install-Ablage liegt
# AUSSERHALB des Repo-Baums (RUNNER_TEMP-Form am Runner, /tmp-Fallback am Host-Lauf);
# im Baum lag sie unter .harness-ci/ und der Doku-Scan las die Go-Doku im
# Toolchain-Baum mit (Go verteilt doc/*.md) · seit slice-ci-runner-ohne-docker.
# Anwesenheits-Werkzeuge, die am
# PATH fehlen, tragen ihre Besorgung je Werkzeug: bats über den gefassten
# Tarball-Zug nach dem exakt-Werkzeug-Bild (Fassungs-Stelle BATS_CORE_VER,
# siehe unten), shellcheck/cmake/clang-tidy über apt (Runner-Sudo), actionlint
# über brew — das Ubuntu-Repo trägt die beiden erstgenannten apt-Pakete, der
# homebrew-core die actionlint-Form, und die gepinnten GitHub-Runner tragen
# Linuxbrew voreinstalliert am PATH.
#
# GRENZE JVM. Die Fassungs-Schwelle steht hier, nicht im Inventar:
# die Inventar-Zeilen der gebootstrappten Ziele sind Anwesenheits-Form, die
# Fassung trägt der Runner — aber der Java-Code-Gate-Stack bricht unter der
# Schwelle, Checkstyle toolVersion 14.3.0 im Gerüst (internal/gen
# javaBuildGradle, ADR-0094 Festlegung 2) verweigert JVM 17. Der Runner trägt
# JDK 17 im Vorbestand; default-jdk-headless folgt in einer Distribution dem
# Vorbestand, statt ihn zu heben. Der Install nennt darum openjdk-21-jdk-headless
# explizit, und das 21-bin-Verzeichnis setzt sich VORN am PATH — über
# $GITHUB_PATH (der Runner hängt jede Zeile vorn an den PATH der Folgerschritte,
# Formzug des brew-Zugs) und über den PATH dieses Laufs. Die Prüfform liest
# `java -version` gegen die Mindestform; trägt der PATH nach dem Install kein
# JVM der Mindestform, endet der Lauf fail-closed.
# Der d-check-Carrier ist hier nicht: der Transport trägt `make dcheck-fetch`
# (dcheck-fetch.sh — OCI-Digest-Kette, abgelegter Carrier-Pfad der Inventar-Zeile).
# Idempotent: ein Lauf meldet je Werkzeug Soll · Ist · Entscheidung.
#
# GRENZE. Die Install-Zweige brauchen Netz und Runner-Sudo; der reale Runner-Lauf
# trägt sie (DoD welle-ohne-docker, slice-ci-runner-ohne-docker). Der PLAN-Modus
# (CI_RUNNER_SETUP_PLAN=1) ist der hermetische Vorlauf: er stellt an jedem Werkzeug
# Soll · Ist fest und ruft KEINEN Install auf — kein Netz, kein Sudo, Exit 0 auch mit
# fehlender Installation (er stellt fest, er erlegt nicht an). Der Job-Step hängt das
# PREFIX an $GITHUB_PATH, weil der PATH-Umzug zwischen zwei Steps nicht durch eine
# Shell-Variable reist.
#
# GRENZE brew. Der brew-Zug trägt die gepinnten GitHub-Runner (Linuxbrew
# voreinstalliert, aber NICHT im PATH — der brew-bin-Verzeichniszug reist
# deshalb an $GITHUB_PATH, sobald brew anwesend ist; der Runner-Form des
# Environment-Checks belegt das Folgerschritt-PATH). Ein self-hosted Runner
# ohne brew bricht an der Aufform (Exit 2, fail-closed — die Anwesenheit von
# actionlint ist Vorab-Form seiner Gates). Die actionlint-Version trägt der
# homebrew-core-Stand der Besorgung; eine Abweichung vom gepinnten
# Image-Digest (ACTIONLINT_IMAGE, opt-in Weg) ist Umgebungs-Befund,
# `make environment-check` belegt die Anwesenheit.

set -euo pipefail

REPO="$(cd "$(dirname "$0")/../.." && pwd)"
BREW_BIN="/home/linuxbrew/.linuxbrew/bin"
PLAN_MODE=""
if [ "${CI_RUNNER_SETUP_PLAN:-}" = "1" ]; then PLAN_MODE=1; fi
INVENTAR="$REPO/harness/tools/environment-inventory.txt"
HARNESS_CI_DIR="${RUNNER_TEMP:-/tmp}/ai-harness-ci"
PREFIX="$HARNESS_CI_DIR/bin"

[ -r "$INVENTAR" ] || { echo "ci-runner-setup: Inventar unlesbar: $INVENTAR" >&2; exit 2; }
mkdir -p "$PREFIX"

# soll <werkzeug> — Spalte 4 der Inventar-Zeile ohne Soll-Herkunfts-Praefix
# (abgeleitet:|manifest:); fehlt die Zeile, ist die Inventar-Aufform das rot.
soll() {
	local wert
	wert="$(awk -F'|' -v w="$1" '$1==w { print $4; exit }' "$INVENTAR")"
	wert="${wert#abgeleitet:}"
	wert="${wert#manifest:}"
	case "$wert" in
		'' | probe:* | anwesend)
			echo "ci-runner-setup: Inventar-Zeile für '$1' trägt kein Versions-Soll (Ist: '$wert')" >&2
			exit 2
			;;
		*)
			printf '%s\n' "$wert"
			;;
	esac
}

# version_ist <werkzeug> — dieselbe Probe wie environment-check im exakt-Zweig
# ($(werkzeug) version | erste Zahlen-Fassung): eine zweite Probe-Form wäre eine
# zweite Soll-Auslegung desselben Umgebungs-Befundes. Leer = fehlt oder unlesbar.
version_ist() {
	"$1" version 2>/dev/null | grep -oE '[0-9]+(\.[0-9]+)*' | head -n 1 || true
}

meldung() {
	printf 'ci-runner-setup: %s · Soll %s · Ist %s — %s\n' "$1" "$2" "$3" "$4"
}

go_soll="$(soll go)"
golangci_soll="$(soll golangci-lint)"

# go: das Soll ist exakt — erst der PATH (Runner-Vorbestand), dann der PREFIX
# (Install eines früheren Laufs), sonst der Install nach PREFIX.
go_ist="$(version_ist go)"
if [ "$go_ist" = "$go_soll" ]; then
	meldung go "$go_soll" "$go_ist" "am PATH — OK"
else
	if [ -x "$PREFIX/go" ] \
		&& [ "$("$PREFIX/go" version 2>/dev/null | grep -oE '[0-9]+(\.[0-9]+)*' | head -n 1)" = "$go_soll" ]; then
		meldung go "$go_soll" "$go_soll" "im PREFIX — OK"
	elif [ -n "$PLAN_MODE" ]; then
		meldung go "$go_soll" "${go_ist:-fehlt}" "Install ausgesetzt (PLAN)"
	else
		case "$(uname -m)" in
			x86_64) go_arch=amd64 ;;
			aarch64) go_arch=arm64 ;;
			*) echo "ci-runner-setup: uname '$(uname -m)' trägt keine go-Archiv-Form" >&2; exit 2 ;;
		esac
		# Volle Toolchain-Ablage (GOROOT-vollständig) unter $HARNESS_CI_DIR/go-<Soll>,
		# das Binary als Symlink an $PREFIX/go — gleiche Zielform wie der
		# golangci-lint-Zweig ($PREFIX/golangci-lint): $PREFIX ist der PATH-Zusatz
		# des Job-Steps, ein Binary unter $PREFIX/bin wäre nicht am PATH. go liest
		# GOROOT über den aufgelösten Binary-Pfad (/proc/self/exe löst den Symlink
		# auf das Archiv-Baum-Layout); die GOROOT-Auflösung trägt der reale
		# Runner-Lauf (LP2), die Stub-Layout-Probe die Ablage-/Prüfform.
		# .harness/state/ ist gitignored — ein frischer CI-Klon trägt es nicht
		# (der lokale Host schon); mktemp -p bricht daran. Install-Zweig allein:
		# der PLAN-Modus verzweigt vorher ab und erreicht kein mktemp.
		mkdir -p "$REPO/.harness/state"
		tmp="$(mktemp -d -p "$REPO/.harness/state")"
		zug="$HARNESS_CI_DIR/go-$go_soll"
		curl -fsSL "https://go.dev/dl/go${go_soll}.linux-${go_arch}.tar.gz" -o "$tmp/go.tgz"
		tar -xzf "$tmp/go.tgz" -C "$tmp"
		rm -rf "$zug"
		mv "$tmp/go" "$zug"
		ln -sf "$zug/bin/go" "$PREFIX/go"
		rm -rf "$tmp"
		meldung go "$go_soll" "${go_ist:-fehlt}" "installiert nach $PREFIX"
	fi
fi

# golangci-lint: exakt — die Release-Form trägt das v-Praefix (Meldung), das
# Inventar-Soll die bloße Nummern-Form der Pin-Stelle GOLANGCI_LINT_VERSION;
# der Install ist die go install-Form der Host-Erprobung (.viper.sh). GOBIN
# setzt die Ablage auf denselben PREFIX — eine Zielform, keine zweite Ablage.
# install.sh aus raw.githubusercontent trägt der Install nicht mehr: seine
# Tag-Auflösung läuft über api.github.com und fiel dort dauerhaft als 504 aus
# · seit slice-ci-runner-ohne-docker. proxy.golang.org trägt die CDN-Form der
# Abholung, sum.golang.org die Modul-Verifikation am Lauf — die Checksum-Form
# kommt mit dem Weg, kein Traeger-Musterzug hier. go selbst trägt der
# go-Zweig davor (am PATH oder im PREFIX); die Übergabe des PREFIX an den
# PATH des Install-Aufrufs verdrahtet die PREFIX-Ablage des go-Zweigs nach.
# Grenze: ein im Runner-Umfeld gesetztes GOFLAGS trägt die Umgebungs-Form —
# ihr Ort ist der reale Runner-Lauf; das Toolchain-Nachziehen (GOTOOLCHAIN)
# bleibt unverändert.
golangci_ist="$(version_ist golangci-lint)"
if [ "$golangci_ist" = "$golangci_soll" ]; then
	meldung golangci-lint "v$golangci_soll" "$golangci_ist" "am PATH — OK"
else
	if [ -x "$PREFIX/golangci-lint" ]; then
		prefix_ist="$("$PREFIX/golangci-lint" version 2>/dev/null | grep -oE '[0-9]+(\.[0-9]+)*' | head -n 1 || true)"
	else
		prefix_ist=""
	fi
	if [ "$prefix_ist" = "$golangci_soll" ]; then
		meldung golangci-lint "v$golangci_soll" "$prefix_ist" "im PREFIX — OK"
	elif [ -n "$PLAN_MODE" ]; then
		meldung golangci-lint "v$golangci_soll" "${golangci_ist:-fehlt}" "Install ausgesetzt (PLAN)"
	else
		golangci_go="$(command -v go || true)"
		[ -n "$golangci_go" ] || golangci_go="$PREFIX/go"
		[ -x "$golangci_go" ] || {
			echo "ci-runner-setup: go trägt nicht für die golangci-Install (weder PATH noch $PREFIX/go)" >&2
			exit 2
		}
		GOBIN="$PREFIX" PATH="$PREFIX:$PATH" "$golangci_go" install "github.com/golangci/golangci-lint/v2/cmd/golangci-lint@v$golangci_soll"
		meldung golangci-lint "v$golangci_soll" "${golangci_ist:-fehlt}" "installiert nach $PREFIX"
	fi
fi

# bats: Tarball-Zug nach dem exakt-Werkzeug-Bild — BATS_CORE_VER nennt eine
# Fassung: ihr Träger ist die Suite (die Basis-Vorlauf-Schale der shards lädt
# das leack.bats-Fixture unter 1.10.0 nicht und läuft ohne je-Fall-Satz leer;
# 1.14.0 läuft am lokalen Bestand grün); kein Inventar-Soll — die
# Inventar-Zeile bats ist Anwesenheits-Form, die Fassungs-Stelle trägt dieser
# Manifest-Teil hier (MR-098). Der apt-Deb-Zug trägt 1.10.0 und der brew-Zug
# schweigt bei Fehlschlag (2>/dev/null) — der Tarball-Zug bricht laut an jedem
# Download-Bruch (curl -f unter set -e) und an jedem Fassungs-Bruch (die
# Versions-Probe an PATH und PREFIX gegen BATS_CORE_VER). Der Install ist die
# install.sh-Form der Entpackung nach $HARNESS_CI_DIR: install.sh <P> legt
# bin/bats an <P>/bin/bats — $PREFIX ist $HARNESS_CI_DIR/bin, das Binary landet
# darum direkt an $PREFIX ohne Symlink (bats löst seine lib-Ablage über seinen
# eigenen Ort auf, ein Symlink verzöge sie). apt bleibt im fehlen-Zug darunter
# der dokumentierte Fallback (shellcheck/cmake/clang-tidy), er ist vom
# Tarball-Erfolg verdeckt und trägt die bats-Fassung nicht ·
# seit slice-mutations-vorlauf-split-v1.
BATS_CORE_VER=1.14.0
bats_ist="$(bats --version 2>/dev/null | grep -oE '[0-9]+(\.[0-9]+)*' | head -n 1 || true)"
if [ "$bats_ist" = "$BATS_CORE_VER" ]; then
	meldung bats "$BATS_CORE_VER" "$bats_ist" "am PATH — OK"
elif [ -n "$PLAN_MODE" ]; then
	meldung bats "$BATS_CORE_VER" "${bats_ist:-fehlte}" "Install ausgesetzt (PLAN)"
elif command -v bats >/dev/null 2>&1; then
	echo "ci-runner-setup: bats am PATH trägt '$bats_ist', das Soll '$BATS_CORE_VER' trägt der Tarball-Zug — der Vorbestand geht am PREFIX nicht vor, der Lauf bricht an der Fassung" >&2
	exit 2
elif [ -x "$PREFIX/bats" ] \
	&& [ "$("$PREFIX/bats" --version 2>/dev/null | grep -oE '[0-9]+(\.[0-9]+)*' | head -n 1)" = "$BATS_CORE_VER" ]; then
	meldung bats "$BATS_CORE_VER" "$BATS_CORE_VER" "im PREFIX — OK"
else
	# Volle Ablage unter $HARNESS_CI_DIR (bin/bats, libexec/bats-core, lib/bats-core),
	# das Binary an $PREFIX/bats — gleiche Zielform wie der go-Zweig. Reste einer
	# früheren Fassung räumt der rm -rf am Zweig ab (install.sh überschreibt kein
	# lib/bats-core-Verzeichnis vollständig), der Install-Zweig allein erreicht
	# $HARNESS_CI_DIR (PLAN verzweigt vorher ab).
	tmp="$(mktemp -d)"
	curl -fsSL "https://github.com/bats-core/bats-core/archive/refs/tags/v${BATS_CORE_VER}.tar.gz" -o "$tmp/bats.tgz"
	tar -xzf "$tmp/bats.tgz" -C "$tmp"
	rm -rf "$HARNESS_CI_DIR/libexec/bats-core" "$HARNESS_CI_DIR/lib/bats-core" "$PREFIX/bats"
	(cd "$tmp/bats-core-$BATS_CORE_VER" && ./install.sh "$HARNESS_CI_DIR")
	rm -rf "$tmp"
	meldung bats "$BATS_CORE_VER" "${bats_ist:-fehlte}" "installiert nach $PREFIX"
fi
fehlen=()
for werkzeug in shellcheck cmake clang-tidy; do
	if command -v "$werkzeug" >/dev/null 2>&1; then
		meldung "$werkzeug" "anwesend" "anwesend" "am PATH — OK"
	elif [ -n "$PLAN_MODE" ]; then
		meldung "$werkzeug" "anwesend" "fehlt am PATH" "Install ausgesetzt (PLAN)"
	else
		fehlen+=("$werkzeug")
	fi
done
if [ "${#fehlen[@]}" -gt 0 ]; then
	sudo_aufruf=()
	if [ "$(id -u)" -ne 0 ] && command -v sudo >/dev/null 2>&1; then
		sudo_aufruf=(sudo -n)
	fi
	"${sudo_aufruf[@]}" apt-get update -qq
	"${sudo_aufruf[@]}" apt-get install -y -qq "${fehlen[@]}"
	for werkzeug in "${fehlen[@]}"; do
		meldung "$werkzeug" "anwesend" "fehlte" "über apt installiert"
	done
fi

# Sprach-Toolchains der E2E-Stiefel (das full-smoke bootstrapt Ziele fuer go, cpp, kotlin,
# java, python, csharp; die Code-Gate-Rezepte der Sprach-Fragmente fahren am Host,
# ADR-0109): die Anwesenheit am PATH je Werkzeug, die Fassung traegt die Runner-Umgebung —
# die Inventar-Zeilen der gebootstrappten Ziele sind Anwesenheits-Form, hier steht keine
# zweite Soll-Stelle. cmake/clang-tidy sind oben im apt-Zug. Gradle aus dem apt-Repo ist
# zu alt fuer die emittierten Build-Skripte: der Install laeuft ueber die Distributions-Zip
# nach $HARNESS_CI_DIR, das Binary als Symlink an $PREFIX (gleiche Zielform wie der go-Zweig).
# GRADLE_DIST nennt eine Fassung: ihr Traeger ist der Skelett-Pin (internal/gen,
# DefaultJavaVersion/DefaultKotlinVersion, Tag 9.9.2-jdk21 — Major.Minor), kein
# Inventar-Soll; ein Pin-Sprung zieht die Fassung hier nach (Freshness-Anlage). JVM
# traegt der Runner ueber den GRENZE JVM-Zug im Skriptkopf (Mindestform, je
# Checkstyle-Pin im Geruest), ruff/mypy/pytest ueber pip, dotnet vom
# Runner-Vorbestand (GitHub-Runner) — fehlt es, bricht der Lauf fail-closed
# wie actionlint unten.

# java: apt-Zug mit dem sudo_aufruf-Formzug oben (GRENZE JVM im Skriptkopf).
# JAVA_HOME traegt die Daemon-JVM des Gradle-Zugs, nicht den PATH: der gradle-Launcher
# waehlt $JAVA_HOME/bin/java und liest den PATH-Vor-Zug nur, wenn JAVA_HOME fehlt. Der
# Runner-Vorbestand trägt JAVA_HOME auf einer JVM unter der Fassungs-Schwelle, wahrend
# der PATH nach diesem Skript das Mindestform-Werkzeug vorn traegt — die checkstyle-Gates
# der Sprach-Fragmente brauchen die Daemon-JVM, darum hebt der Zug unten JAVA_HOME auf
# das Werkzeug des PATH-Vor-Zugs (fail-closed dort). Der Nachbau-Konsum am Host traegt
# den Stale-Fall ueber die JVM_SOLL-Variable-Form (der Host hat keine JVM unterhalb der
# Mindestform); die Schwelle des Nachbaus liest sie aus der Umgebung, der Pin unten
# bleibt 21. MELDUNG hier, Abbruch unten: ein Runner mit stale JAVA_HOME wird unten
# gehoben, nicht oben abgebrochen.
JVM_SOLL_PRUEF="${JVM_SOLL:-21}"
JVM_SOLL=21
jvm_ist="$(grep -m1 -oE '[0-9]+(\.[0-9]+)+' < <(java -version 2>&1) || true)"
jvm_ist_major="${jvm_ist%%.*}"
if [ "${jvm_ist_major:-0}" -ge "$JVM_SOLL" ]; then
	meldung java "$JVM_SOLL (Mindestform)" "$jvm_ist" "am PATH — OK"
elif [ -n "$PLAN_MODE" ]; then
	meldung java "$JVM_SOLL (Mindestform)" "${jvm_ist:-fehlt}" "Install ausgesetzt (PLAN)"
else
	if [ "$(id -u)" -ne 0 ] && command -v sudo >/dev/null 2>&1; then
		sudo_aufruf=(sudo -n)
	fi
	"${sudo_aufruf[@]}" apt-get update -qq
	"${sudo_aufruf[@]}" apt-get install -y -qq "openjdk-${JVM_SOLL}-jdk-headless"
	jvm21_bin=""
	for bin_zug in /usr/lib/jvm/java-"${JVM_SOLL}"-openjdk-*/bin; do
		if [ -x "$bin_zug/java" ]; then jvm21_bin="$bin_zug"; break; fi
	done
	[ -n "$jvm21_bin" ] || {
		echo "ci-runner-setup: openjdk-${JVM_SOLL}-jdk-headless installiert, aber kein bin-Verzeichnis der Fassung unter /usr/lib/jvm" >&2
		exit 2
	}
	# Der Verzeichniszug vor dem JDK-17-Vorbestand: der Runner haengt jede
	# $GITHUB_PATH-Zeile VORN an den PATH der Folgerschritte, der Export traegt
	# diesen Lauf (Formzug des brew-Zugs; ohne $GITHUB_PATH bleibt er am Host-Lauf).
	if [ -n "${GITHUB_PATH:-}" ]; then
		printf '%s\n' "$jvm21_bin" >> "$GITHUB_PATH"
	fi
	PATH="$jvm21_bin:$PATH"
	export PATH
	jvm_ist="$(grep -m1 -oE '[0-9]+(\.[0-9]+)+' < <(java -version 2>&1) || true)"
	if [ -z "$jvm_ist" ] || [ "${jvm_ist%%.*}" -lt "$JVM_SOLL" ]; then
		echo "ci-runner-setup: java traegt nach dem Install keine JVM $JVM_SOLL (Ist: ${jvm_ist:-fehlt})" >&2
		exit 2
	fi
	meldung java "$JVM_SOLL (Mindestform)" "$jvm_ist" "openjdk-${JVM_SOLL}-jdk-headless, $jvm21_bin am PATH vorn — OK"
fi

# JAVA_HOME auf das Mindestform-Werkzeug des PATH-Vor-Zugs (beide java-Zweige oben):
# der Gradle-Launcher waehlt die Daemon-JVM ueber $JAVA_HOME/bin/java und liest den
# PATH-Vor-Zug nur, wenn JAVA_HOME fehlt — der checkstyle-Zug der Sprach-Fragmente
# bricht unter der Mindestform, wenn die Daemon-JVM die Schwelle verfehlt. GITHUB_ENV
# reist die Variable an die Folgerschritte des Jobs (Formzug des $GITHUB_PATH-Zugs);
# PLAN stellt fest und schreibt nichts. Fail-closed: das gehobene JAVA_HOME traegt die
# Mindestform (die Schwelle des Nachbaus liest JVM_SOLL_PRUEF aus der Umgebung).
if [ -z "$PLAN_MODE" ] && command -v java >/dev/null 2>&1; then
	JAVA_HOME="$(cd "$(dirname "$(readlink -f "$(command -v java)")")/.." && pwd)"
	JAVA_HOME_IST="$(grep -m1 -oE '[0-9]+(\.[0-9]+)+' < <("$JAVA_HOME/bin/java" -version 2>&1) || true)"
	if [ -z "$JAVA_HOME_IST" ] || [ "${JAVA_HOME_IST%%.*}" -lt "$JVM_SOLL_PRUEF" ]; then
		echo "ci-runner-setup: JAVA_HOME=$JAVA_HOME traegt keine JVM der Mindestform $JVM_SOLL_PRUEF (Ist: ${JAVA_HOME_IST:-fehlt}) — der Gradle-Launcher waehlt die Daemon-JVM ueber JAVA_HOME, nicht ueber den PATH" >&2
		exit 2
	fi
	export JAVA_HOME
	if [ -n "${GITHUB_ENV:-}" ]; then
		printf 'JAVA_HOME=%s\n' "$JAVA_HOME" >> "$GITHUB_ENV"
	fi
	meldung java "$JVM_SOLL (Mindestform)" "$JAVA_HOME_IST" "JAVA_HOME=$JAVA_HOME reist an die Daemon-JVM des Gradle-Zugs — OK"
fi

# gradle: Distributions-Zip nach $HARNESS_CI_DIR; die Pruefform ist die Gradle-Meldung.
GRADLE_DIST=9.9.2
gradle_ist="$(grep -m1 -oE '[0-9]+(\.[0-9]+)+' < <(gradle --version 2>/dev/null) || true)"
if [ "$gradle_ist" = "$GRADLE_DIST" ]; then
	meldung gradle "$GRADLE_DIST" "$gradle_ist" "am PATH — OK"
elif [ -x "$PREFIX/gradle" ] && gradle_prefix_ist="$("$PREFIX/gradle" --version 2>/dev/null)" && grep -q "(Gradle $GRADLE_DIST)" <<<"$gradle_prefix_ist"; then
	meldung gradle "$GRADLE_DIST" "$GRADLE_DIST" "im PREFIX — OK"
elif [ -n "$PLAN_MODE" ]; then
	meldung gradle "$GRADLE_DIST" "${gradle_ist:-fehlt}" "Install ausgesetzt (PLAN)"
else
	curl -fsSL "https://services.gradle.org/distributions/gradle-${GRADLE_DIST}-bin.zip" -o "$HARNESS_CI_DIR/gradle-bin.zip"
	python3 -m zipfile -e "$HARNESS_CI_DIR/gradle-bin.zip" "$HARNESS_CI_DIR/gradle-unpack"
	ln -sf "$HARNESS_CI_DIR/gradle-unpack/gradle-${GRADLE_DIST}/bin/gradle" "$PREFIX/gradle"
	rm -rf "$HARNESS_CI_DIR/gradle-bin.zip" "$HARNESS_CI_DIR/gradle-unpack"
	meldung gradle "$GRADLE_DIST" "${gradle_ist:-fehlt}" "installiert nach $PREFIX"
fi

# ruff/mypy/pytest: pip-Zug (der Runner-Vorbestand traegt pip3; PEP-668-Umgebungen
# nehmen den --break-system-packages-Formzug).
for werkzeug in ruff mypy pytest; do
	if command -v "$werkzeug" >/dev/null 2>&1; then
		meldung "$werkzeug" anwesend anwesend "am PATH — OK"
	elif [ -n "$PLAN_MODE" ]; then
		meldung "$werkzeug" anwesend "fehlt am PATH" "Install ausgesetzt (PLAN)"
	else
		pip3 install --break-system-packages -q "$werkzeug" 2>/dev/null || pip3 install -q "$werkzeug"
		meldung "$werkzeug" anwesend "fehlte" "über pip installiert"
	fi
done

# dotnet: Runner-Vorbestand; fehlt er, ist der Befund fail-closed (die Besorgung ist
# Einweihung des Hosts, kein Pin hier).
if command -v dotnet >/dev/null 2>&1; then
	meldung dotnet anwesend anwesend "am PATH — OK"
elif [ -n "$PLAN_MODE" ]; then
	meldung dotnet anwesend "fehlt am PATH" "Install ausgesetzt (PLAN)"
else
	echo "ci-runner-setup: dotnet fehlt am PATH — der Runner-Vorbestand trägt das SDK nicht (Besorgung ist Einweihung des Hosts)" >&2
	exit 2
fi

# actionlint: brew-Zug statt apt — das Ubuntu-Repo trägt das Paket nicht (apt bricht
# an der Zeile), der homebrew-core schon; die Form ist die Host-erprobte Zusage aus
# .viper.sh (brew install ... actionlint, ohne Flag-Form apt-parallel). Trägt der PATH
# keinen brew, tritt der Pflicht-Lager-Pfad ($BREW_BIN) ein — und sofern der Lauf ein
# Runner-Job ist ($GITHUB_PATH gesetzt), reist das brew-bin-Verzeichnis an
# $GITHUB_PATH: der Runner trägt Linuxbrew voreinstalliert, aber NICHT im PATH, ohne
# den Eintrag sieht der Folgerschritt (environment-check) die installierte Binary
# nicht. Der Host-Lauf ohne $GITHUB_PATH trägt seinen PATH selbst (.viper.sh-Form) —
# Grenze hier. Version je homebrew-core-Stand (Prüfform bleibt Anwesenheit, siehe
# Grenze brew oben); brew fehlt → Exit 2, fail-closed.
brewform="$(command -v brew || true)"
if [ -z "$brewform" ] && [ -x "$BREW_BIN/brew" ]; then
	brewform="$BREW_BIN/brew"
fi
if [ -n "$brewform" ] && [ -n "${GITHUB_PATH:-}" ]; then
	printf '%s\n' "$(dirname "$brewform")" >> "$GITHUB_PATH"
fi
if command -v actionlint >/dev/null 2>&1; then
	meldung actionlint anwesend anwesend "am PATH — OK"
elif [ -n "$PLAN_MODE" ]; then
	meldung actionlint anwesend "fehlt am PATH" "Install ausgesetzt (PLAN)"
elif [ -n "$brewform" ]; then
	"$brewform" install actionlint
	meldung actionlint anwesend "fehlt am PATH" "über brew installiert"
else
	echo "ci-runner-setup: actionlint fehlt am PATH und brew trägt nicht am Runner" >&2
	exit 2
fi
