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
elif pip install ruff mypy pytest 2>/dev/null || python3 -m pip install ruff mypy pytest 2>/dev/null; then : ; else { apt-get install -y python3-pip 2>/dev/null || sudo apt-get install -y python3-pip; python3 -m pip install ruff mypy pytest; } fi
command -v dotnet >/dev/null || { curl -sSL https://dot.net/v1/dotnet-install.sh -o /tmp/dotnet-install.sh && bash /tmp/dotnet-install.sh --channel 8.0 --install-dir "$HOME/.dotnet" && ln -sf "$HOME/.dotnet/dotnet" "$HOME/.local/bin/dotnet"; }

# Gradle je Distributions-Zip je Fallback (brew trägt je Formula; je nicht-brew Host je
# ci-runner-setup-Form) — je bin je $HOME/.local/bin gelinkt (je PATH-stabler Fassung je
# Wegwerf-Shell je Form je Form je Original-Zeile je golangci-lint):
mkdir -p "$HOME/.local/bin"
if ! command -v gradle >/dev/null && [ ! -e "$HOME/.local/bin/gradle" ]; then
	gradle_dist="$(sed -n "s/^GRADLE_DIST=\"\([0-9.]\+\)\".*/\1/p" harness/tools/ci-runner-setup.sh | head -1)"
	[ -n "$gradle_dist" ] || gradle_dist="9.8.1"
	curl -sSL -o /tmp/gradle-dist.zip "https://services.gradle.org/distributions/gradle-${gradle_dist}-bin.zip" && unzip -qo /tmp/gradle-dist.zip -d /tmp/gradle-dist && ln -sf "/tmp/gradle-dist/gradle-${gradle_dist}/bin/gradle" "$HOME/.local/bin/gradle"
fi
