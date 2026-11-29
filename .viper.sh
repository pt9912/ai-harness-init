brew install -y bats-core shellcheck actionlint bats go
go install github.com/golangci/golangci-lint/v2/cmd/golangci-lint@v2.15.0
ln -sf "$HOME/go/bin/golangci-lint" "$HOME/.local/bin/golangci-lint"
make -C "$(dirname "$0")" dcheck-fetch

# Die Sprach-Toolchains je host-nativ Slice-sprach-gates-host-wege-v1 — Host-Gegenspiel
# je ci-runner-setup.sh je CI-Form (ADR-0109): je PATH je Form, je Gates je Sprach-Stufe.
# Je brew-first je Formen (llvm trägt clang-tidy; openjdk je default-jdk-Gegenspiel),
# je apt-Fallback je nicht-brew Formen je Host je Form.
if command -v brew >/dev/null; then
	brew install -y cmake llvm openjdk unzip python3 gradle 2>/dev/null || sudo brew install -y cmake llvm openjdk unzip python3 gradle
fi
if command -v apt-get >/dev/null && ! command -v cmake >/dev/null; then
	apt-get install -y cmake clang-tidy default-jdk-headless unzip 2>/dev/null || sudo apt-get install -y unzip cmake clang-tidy default-jdk-headless
fi
if command -v brew >/dev/null; then
	brew install -y ruff mypy pytest 2>/dev/null || sudo brew install -y ruff mypy pytest
fi
# Die Python-Gate-Module (pytest, mypy, ruff) tragen der gleiche Interpreter, den das
# Gate liest — `python3 -m pytest` am PATH, kein zweiter Soll-Stand (Import-Probe je
# Modulmenge, --break-system-packages je extern-verwalteter Fassung wie brew python).
if ! python3 -c "import pytest, mypy, ruff" >/dev/null 2>&1; then
	python3 -m pip install --break-system-packages ruff mypy pytest 2>/dev/null \
		|| python3 -m pip install ruff mypy pytest
	python3 -c "import pytest, mypy, ruff" || { echo "viper: python3 trägt die Gate-Module nicht (import-Probe rot)" >&2; false; }
fi
command -v dotnet >/dev/null || { curl -sSL https://dot.net/v1/dotnet-install.sh -o /tmp/dotnet-install.sh && bash /tmp/dotnet-install.sh --channel 8.0 --install-dir "$HOME/.dotnet" && ln -sf "$HOME/.dotnet/dotnet" "$HOME/.local/bin/dotnet"; }
# Das csharp-Skelett pinnt die TFM auf Major.Minor des SDK-Tags (TAG-Pin, ADR-0096);
# der SDK-Zug trägt die Fassung in denselben muxer, falls der Vorbestand unter der
# Pin-Schwelle liegen bleibt (dotnet --list-sdks liest je Instanz, muxer nimmt den
# neuesten SDK-Ablage an — kein Zweite-Ablage-Zug).
sdk_pin="$(grep -oE '"[0-9]+\.[0-9]+\.[0-9]+"' internal/gen/csharp.go | head -1 | tr -d '"')"
sdk_pin_major="${sdk_pin%%.*}"
if ! dotnet --list-sdks 2>/dev/null | grep -q "^${sdk_pin_major}\." ; then
	curl -sSL https://dot.net/v1/dotnet-install.sh -o /tmp/dotnet-install.sh \
		&& bash /tmp/dotnet-install.sh --channel "${sdk_pin_major}.0" --install-dir "$HOME/.dotnet"
fi

# Gradle je Distributions-Zip je Fallback (brew trägt je Formula; je nicht-brew Host je
# ci-runner-setup-Form) — je bin je $HOME/.local/bin gelinkt (je PATH-stabler Fassung je
# Wegwerf-Shell je Form je Form je Original-Zeile je golangci-lint):
mkdir -p "$HOME/.local/bin"
gradle_dist="$(sed -n "s/^GRADLE_DIST=\"\([0-9.]\+\)\".*/\1/p" harness/tools/ci-runner-setup.sh | head -1)"
[ -n "$gradle_dist" ] || gradle_dist="9.9.2"
if ! [ -e "$HOME/.local/bin/gradle" ] || ! /home/builder/.local/bin/gradle --version 2>/dev/null | grep -q "Gradle ${gradle_dist}"; then
	curl -sSL -o /tmp/gradle-dist.zip "https://services.gradle.org/distributions/gradle-${gradle_dist}-bin.zip" && unzip -qo /tmp/gradle-dist.zip -d /tmp/gradle-dist
fi
# Der brew-gradle-Schim schreibt JAVA_HOME auf das openjdk des Formula-Vorbestands,
# ehe er exec't (JAVA_HOME="${JAVA_HOME:-…opt/openjdk/libexec}") — der Distributions-
# gradle liest java vom PATH und trägt damit die Fenster-Fassung über den java-bin-link.
if [ -e /tmp/gradle-dist/gradle-${gradle_dist}/bin/gradle ]; then
	ln -sf "/tmp/gradle-dist/gradle-${gradle_dist}/bin/gradle" "$HOME/.local/bin/gradle"
fi

# JVM im Gate-Fenster je bin-link (kein PATH-Zug, kein export im ausgeführten
# Ruf — $HOME/.local/bin liegt vorn an der PATH-Angabe und trägt ohnehin die
# bin-links von dotnet/golangci-lint): der detekt-Gate des kotlin-Skeletts nimmt
# jvmTarget vom JVM des java-Werkzeugs und verweigert Werte über 22; ein
# brew-openjdk-27-Zustand bricht den Kotlin-Gate, obgleich die Mindestform der
# ci-runner-Form trägt. Keg-Form je Plattform: linuxbrew unter
# opt/openjdk@21, macOS brew unter libexec/openjdk.jdk.
if command -v brew >/dev/null && ! brew list --formula openjdk@21 >/dev/null 2>&1; then
	brew install -y openjdk@21 2>/dev/null || sudo brew install -y openjdk@21
fi
jdk21_home=""
jdk21_prefix="$(brew --prefix openjdk@21 2>/dev/null)"
for jdk21_candidate in "$jdk21_prefix/libexec/openjdk.jdk/Contents/Home" "$jdk21_prefix"; do
	if [ -n "$jdk21_prefix" ] && [ -e "$jdk21_candidate/bin/java" ]; then
		jdk21_home="$jdk21_candidate"
		break
	fi
done
if [ -n "$jdk21_home" ]; then
	ln -sf "$jdk21_home/bin/java" "$HOME/.local/bin/java"
fi
