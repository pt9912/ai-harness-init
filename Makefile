# ai-harness-init — Gates. Doc-Gate via d-check-Fragment (d-check.mk, aus
# `d-check --print-mk`, MR-010); test (bats
# Command-Guard) und shell-lint (shellcheck) sind da; Go-lint/build
# (golangci-lint/go build) kommen mit dem Go-Code (keine halluzinierten Gates).
include d-check.mk

# Tool-Images digest-gepinnt (Reproduzierbarkeit, LH-QA-02). ADR-0109: diese
# Pins tragen den OPT-IN Image-Weg (`test-bats-image`, `shell-lint-image`, …);
# der Pflicht-Weg der Gates fährt docker-los am Host, sein Werkzeug-Soll steht
# im Inventar (harness/tools/environment-inventory.txt) — Pin legt fest, Check
# belegt; die Image-Pins bleiben Andressierung für den Weg, der den
# Image-Vertrag prüfen will (MR-098: adressiert, nicht verglichen).
BATS_IMAGE ?= bats/bats@sha256:e8f18e0acd4ea933bf019130b85033be75e8ce081db299e93578de83d7874e33
SHELLCHECK_IMAGE ?= koalaman/shellcheck@sha256:bb596a0d169b85ddd81d8b6d3a2ff6d5baf5fca10b97f575ebc647c3dff62b3d
ACTIONLINT_IMAGE ?= rhysd/actionlint@sha256:b1934ee5f1c509618f2508e6eb47ee0d3520686341fec936f3b79331f9315667
# Go-Toolchain-Version (Dockerfile-Stages, a-check gespiegelt); der Base-Digest
# steht digest-gepinnt im Dockerfile (LH-QA-02). ADR-0109: am docker-los
# Pflicht-Weg trägt NICHT das Rezept diesen Pin — der Inventar-Check (exakt,
# abgeleitet) hält den Wert gegen diese Stelle und belegt am Host, dass
# `go` exakt diese Fassung trägt. Die Dockerfile-Stages (opt-in) lesen ihn als
# --build-arg; die Go-Gates leben im Makefile (NICHT d-check.mk).
GO_VERSION ?= 1.27.4
GOLANGCI_LINT_VERSION ?= v2.15.0

# Vendored Baseline (MR-007): Regelwerk UND Templates liegen committet unter
# .harness/baseline/$(BASELINE_TAG)/{regelwerk,templates}/ + SHA256SUMS —
# netzlos auf jedem Checkout präsent, kein Fetch pro Lauf.
#
# BASELINE_TAG ist die EINZIGE Quelle des Tag-Strings in der Mechanik: der
# Injektor und baseline-verify ENTDECKEN das Verzeichnis (Setzung: ein Tag zur
# Zeit), .d-check.yml nutzt einen Glob. Ein Tag-Bump ändert damit diese Zeile,
# BASELINE_ZIP_SHA256 und den Baum — keinen repo-weiten Grep (LH-QA-02).
BASELINE_TAG ?= v7.0.0
# Kein BASELINE_DIR: baseline-verify und der Injektor ENTDECKEN das <tag>-
# Verzeichnis per Glob (Setzung "ein Tag zur Zeit"), lesen es also nicht aus
# einer Variablen — ein solcher Pfad-Override wäre stiller No-op.
# Upstream-PROVENIENZ (nicht lokale Integrität — die trägt SHA256SUMS im Baum):
# sha256 des Release-Assets, aus dem der Baum stammt. SHA256SUMS ist selbst
# erzeugt und beweist die Herkunft NICHT; diese Kette hängt allein hier.
# regelwerk-check vergleicht Upstream gegen diesen Pin (MR-007).
BASELINE_URL ?= https://github.com/pt9912/ai-harness-course/releases/download/$(BASELINE_TAG)/lab-regelwerk.zip
BASELINE_ZIP_SHA256 ?= 34a7866d2b8fc6e95f526c4a2e936bbf9596a9304e82c397a3fddb8956eb6e0e

# Traeger-Fetch-Pins (ADR-0058 Festlegung 1, Dogfood-Haelfte; ADR-0059 Festlegung 3,
# LH-QA-02): Release-Tag und sha256 der sechs Assets der Plattform-Matrix (LH-QA-04).
# Diese Stelle ist NICHT embedded — die Werte sind zur Schnitt-Zeit schreibbar, ohne
# die Binary zu bewegen; der Dogfood-Fetch verifiziert gegen sie (zwei Kanaele: Makefile
# in git, Asset ueber den Release-Kanal). Das emittierte Fragment des Ziels fuehrt nur
# den Tag; sein Fetch verifiziert gegen die SHA256SUMS desselben Releases
# (ADR-0059 Festlegung 1), und die Kopplung Makefile-Digests↔SHA256SUMS haelt der
# Release-Schnitt (Folgepflicht 2 — wo ein Lauf das Release erreicht; im netzlosen Gate
# unpruefbar, benannt). Netz nur am Target traeger-fetch (kein Gate, nicht in gates).
TRAEGER_TAG ?= v0.11.0
TRAEGER_SHA256_LINUX_AMD64 ?= 2f4aeda0e21565da1c997329a077ce8e6525b0c8c9eb3b09da6b1943e4031766
TRAEGER_SHA256_LINUX_ARM64 ?= d759c6be8a33b9390922a099a76964d9ecd4b9d80e4959bfe9aca3f1945f49f8
TRAEGER_SHA256_DARWIN_AMD64 ?= e747438363642dc30c45672e88e99d396e4da9e0e16b1eb18e322e5909900980
TRAEGER_SHA256_DARWIN_ARM64 ?= 8fa281fc6ce92d42958c6dccac1d8ae767ef81d9e0e3d28f7f848f0111bf5e8a
TRAEGER_SHA256_WINDOWS_AMD64 ?= 024737a5b59f01b408c632a1c549dc5a9d5fb7d4166ab3842859050e28577ada
TRAEGER_SHA256_WINDOWS_ARM64 ?= 3e89339d0f29a034592189035f5798cdde0e529aeeb98b62d7c402cd06f65f24
TRAEGER_CARRIER ?= .harness/state/bin/ai-harness-init
export TRAEGER_TAG TRAEGER_SHA256_LINUX_AMD64 TRAEGER_SHA256_LINUX_ARM64 TRAEGER_SHA256_DARWIN_AMD64 TRAEGER_SHA256_DARWIN_ARM64 TRAEGER_SHA256_WINDOWS_AMD64 TRAEGER_SHA256_WINDOWS_ARM64 TRAEGER_CARRIER

# Ablage-Pfad des docker-los d-check-Zugangs (ADR-0109): `make dcheck-fetch`
# (OCI-Digest-Pin, slice-binraire-ziehen-ohne-docker). Die Anwesenheits-Lesung
# der d-check-Inventar-Zeile sieht ihn als benannte Erweiterung; die übrigen
# Werkzeuge (bats, shellcheck, actionlint, golangci-lint, go) leitet der Check
# aus dem PATH — `pin legt fest, Check belegt`; die Besorgung trägt die
# Umgebung (Baseline-Regelwerk modul-14 §Der zweite Träger), der Check belegt
# sie. Ein Override, wie bei TRAEGER_CARRIER.
DCHECK_CARRIER ?= .harness/state/bin/d-check

# a-check-Pins (ADR-0109, slice-full-smoke-gates-echt-gruen, LH-QA-02): dieselbe
# Pin-Stelle in zwei Formen — die Emission (internal/emit/archgate.go) traegt dieselben
# Werte als Defaults; ein Pin-Bump nur in einer Haelfte fuhr den acheck-fetch an einen
# anderen Ursprung als den Bootstrap, und die Kopplung haelt der Go-Test
# TestArchPrintMK_PinKoppeltMakefile. Der Dogfood traegt kein a-check (flach, LH-QA-01:
# kein Gate ohne Pruefbereich) — der Pin ist die Carrier-Ablage des full-smoke.
A_CHECK_IMAGE ?= ghcr.io/pt9912/a-check:v0.23.2
A_CHECK_DIGEST ?= sha256:2368f7b3a84f1dc5d075edccfe2201e19947d12fcbc8eaf4df84ef162d94f422
A_CHECK_CARRIER ?= .harness/state/bin/a-check

.PHONY: help gates record-gates environment-check test test-bats test-bats-image test-go test-go-image test-go-pids-guard lint lint-image build build-image compile artifact artifact-host release-artifacts smoke smoke-host full-smoke full-smoke-host shell-lint shell-lint-image ci-lint ci-lint-image docs-check-host ci-runner-setup comment-claims register-ausgang history-range-guard adr-immutable commit-msg-check hooks-install host-bin host-bin-image release-artifacts-host span-check span-clean span-report hook-overhead agent-watch baseline-verify regelwerk-check baseline-freshness freshness-golangci freshness-dcheck freshness-go freshness-cpp freshness-kotlin freshness-java freshness-digest mutate mutate-greift slice-mv archive-welle traeger-fetch traeger-fetch-image dcheck-fetch acheck-fetch release-warten traeger-pins-check tap-check tap-nachzug vendor-baseline

# d-check-Tag aus DCHECK_IMAGE (d-check.mk) fuer die Freshness-Achse: der Tag
# steht rechts vom LETZTEN ':' (ghcr.io/pt9912/d-check:v0.74.1 -> v0.74.1). Aus
# DCHECK_IMAGE, NICHT DCHECK_REF — letzteres traegt bei gesetztem Digest keinen Tag.
DCHECK_TAG := $(lastword $(subst :, ,$(DCHECK_IMAGE)))
# -h unterdrueckt den Dateinamen-Praefix: MAKEFILE_LIST traegt mehrere Dateien,
# und ohne -h trennt awk am Doppelpunkt des Praefixes statt am Zielnamen.
help: ## Targets anzeigen
	@grep -hE '^[a-zA-Z0-9_-]+:.*?## ' $(MAKEFILE_LIST) | LC_ALL=C sort -t: -k1,1 | \
		awk 'BEGIN {FS = ":.*?## "}; {printf "  %-18s %s\n", $$1, $$2}'

test: test-bats test-go ## Harness-Tests (bats) + Go-Unit-Tests — docker-los am Host (ADR-0109); die gepinnten Image-Wege bleiben opt-in (*-image)

# Die zwei Stufen sind einzeln aufrufbar, damit `make mutate` je Fall nur die
# Stufe faehrt, deren Rot er erwartet. `test` bleibt die Summe beider, in
# derselben Reihenfolge.
# `BATS_TARGET` (Pfad relativ zur Repo-Wurzel) engt den Lauf auf eine Datei ein; der
# Standard `test/` ist der Lauf von `make test` und `make gates`.
BATS_TARGET ?= test/
test-bats: ## Nur die Harness-Tests (bats am Host) — docker-los (ADR-0109); BATS_TARGET=test/<datei>.bats engt auf eine Datei ein
	bats "$(BATS_TARGET)"

# OPT-IN (ADR-0109): derselbe Lauf im digest-gepinnten bats-Image — mit
# demselben BATS_TARGET-Vertrag; die Umgebung ist der gepinnte Digest (Pin
# legt fest), der Inventar-Check trägt sie NICHT (MR-098: adressiert, nicht
# verglichen).
test-bats-image: ## Nur die Harness-Tests (bats im gepinnten Image) — opt-in (ADR-0109); BATS_TARGET wie test-bats
	docker run --rm --network none -v "$(CURDIR)":/code:ro -w /code $(BATS_IMAGE) "$(BATS_TARGET)"

# Ressourcen-Deckel des IMAGE-Testlaufs unten: NUR `docker run --pids-limit`/`--memory` setzen ihn
# durch — `docker build --resource`/`--ulimit` nehmen dieselben Werte an, ohne sie
# durchzusetzen. Der reale Bedarf der vollen Suite (alle Pakete, kompiliert und
# getestet, auf einem 20-Kern-Host) liegt bei rund 190 MB und rund 230 gleichzeitigen
# Prozessen/Threads; beide Werte hier tragen deutlichen Sicherheitsabstand darueber,
# damit Compiler, Testbinaries und der re-exec'ende Kind-Prozess aus
# cmd/ai-harness-init/span_emit_test.go Platz haben, ohne den Deckel wirkungslos weit
# zu setzen. internal/resourcecap/resourcecap_test.go (make test-go-pids-guard) prueft
# die Wirkung des pids-Deckels selbst — der Deckel ist eine Eigenschaft des
# gepinnten Image-Wegs: er kommt aus den docker-Flags, die der Container-Kontext
# durchsetzt. Der docker-los Pflicht-Weg (`test-go` oben) traegt denselben
# -count=1-Vertrag und KEINEN solchen Deckel — am Host gibt es beide Kappen
# nicht; dieser Deckel-Unterschied ist die benannte Grenze des Host-Wegs, kein
# stiller (harness/README.md §Sensors-Zeile test; ADR-0109).
TEST_PIDS_LIMIT ?= 512
TEST_MEMORY ?= 1024m

# Kein `-v`: der Quellcode kommt per COPY ins Image (Dockerfile, Stufe test), der
# Container bekommt kein Host-Mount. `docker run` wird nie gecacht — jeder Lauf misst
# wirklich neu; -count=1 verhindert zusaetzlich, dass go test selbst unveraenderte
# Pakete unter warmem Kompilat-Cache "(cached)" ueberspringt (Dockerfile-Stufe warm). `make mutate` erbt
# dieses Ziel strukturell: seine Faelle mit `# verify: test-go` (und der volle
# `make test`) rufen es je nach Weg (`test-go` am Host, `test-go-image` hier).
#
# `--iidfile` statt eines gelesenen `-t`-Namens: `make mutate` faehrt mehrere Worker mit
# je einer eigenen Baumkopie parallel (MUTATE_JOBS), jeder ruft dieses Ziel fuer sich,
# alle gegen denselben Docker-Daemon. Der `-t`-Name bleibt fuer Menschen (docker images),
# traegt aber KEIN Urteil mehr — `docker build` und `docker run` je Zeile bleiben so
# bauartbedingt eigenstaendig lesbar (harness/tools/mutate.sh, plan_self_contained: jede
# Zeile muss fuer sich mit `docker build`/`docker run` beginnen, sonst faellt der Modus in
# die serielle Spur). Ohne `--iidfile` laese `docker run` den zuletzt geschriebenen
# `-t`-Namen — den eines FREMDEN Workers, wenn dessen Build dazwischen fertig wurde: der
# Container liefe dann gegen eine andere Mutation als die, die diese Zeile pruefen soll,
# und das Urteil waere falsch, nicht nur verzoegert. Der Ablagepfad liegt bewusst NICHT
# unter `.harness/state/` — der Ordner ist von der Isolationskopie ausgeschlossen
# (ISOLATION_EXCLUDES, harness/tools/mutate.sh) und existierte in einer Worker-Kopie darum
# nicht, eine zusaetzliche `mkdir`-Zeile bräche wiederum plan_self_contained. `/tmp`
# existiert immer; `$(subst /,_,$(CURDIR))` macht den Namen ohne Verzeichnis-Anlage
# eindeutig je Worker-Baumkopie (`$(CURDIR)` ist deren Pfad).
# Der Testlauf am HOST: das Toolchain-Soll trägt der Inventar-Check (exakt,
# abgeleitet von GO_VERSION — ein fehlendes oder abweichendes go faerbt
# environment-check rot, bevor dieses Ziel an die Reihe kommt), das Rezept
# schreibt keine zweite Pin-Stelle. -count=1 trägt dieselbe Zusage wie im
# Image-Weg: jeder Lauf misst wirklich neu — host go teilt seinen Kompilat-Cache
# über Läufe, -count=1 verhindert das "(cached)"-Überspringen. Die
# Ressourcen-Decken trägt NICHT dieser Weg (Grenze, siehe Kommentar bei
# TEST_PIDS_LIMIT); der Build-Tag `resourcecap` hält die Deckel-Wache aus
# diesem Lauf heraus wie zuvor.
test-go: ## Nur die Go-Unit-Tests (go test am Host, -count=1) — docker-los (ADR-0109); KEIN Ressourcen-Deckel (benannte Grenze, Kommentar bei TEST_PIDS_LIMIT)
	go test -count=1 ./...

# OPT-IN (ADR-0109): derselbe Testlauf im gepinnten Image — der Weg, der die
# Ressourcen-Decken (pids/memory, docker-Flags oben) durchsetzt. Kein `-v`: der
# Quellcode kommt per COPY ins Image (Dockerfile, Stufe test), der Container
# bekommt kein Host-Mount. `--iidfile` aus demselben Grund wie oben beschrieben
# (kein gelesener `-t`-Name bei parallelen mutate-Workern, Ablage `/tmp`,
# `$(subst /,_,$(CURDIR))` je Baumkopie) — der Kommentar bei den Deckels steht.
test-go-image: ## Nur die Go-Unit-Tests (docker run im gepinnten Image, Ressourcen-Deckel, kein Mount) — opt-in (ADR-0109)
	docker build --build-arg GO_VERSION=$(GO_VERSION) --iidfile=/tmp/.ai-harness-test-go-$(subst /,_,$(CURDIR)).iid --target test -t ai-harness-init:test .
	docker run --rm --network none --pids-limit $(TEST_PIDS_LIMIT) --memory $(TEST_MEMORY) "$$(cat /tmp/.ai-harness-test-go-$(subst /,_,$(CURDIR)).iid)" go test -count=1 ./...

# Wirkungs-Waechter des pids-Deckels: internal/resourcecap/resourcecap_test.go startet
# eine feste Zahl (700) gleichzeitiger Prozesse und erwartet, dass mindestens einer am
# TEST_PIDS_LIMIT scheitert. Der Build-Tag `resourcecap` haelt die Datei aus
# `go test ./...` (test-go) heraus — die Last, die sie erzeugt, traefe sonst andere
# Pakete, die selbst Prozesse starten (echte Interferenz, nicht nur Zeitverlust).
# Isolierter, eigener Aufruf desselben Deckels — NICHT in gates: er prueft eine
# Umgebungs-Eigenschaft (haelt der Deckel?), kein Verhalten des Codes. `--iidfile` aus
# demselben Grund wie bei test-go (kein gelesener `-t`-Name, `/tmp` statt
# `.harness/state/` — dieselbe Begruendung dort) — eigener Dateiname, falls beide Ziele
# je Baumkopie nacheinander liefen, waere ein gemeinsamer Name trotzdem eine unnoetige
# Kopplung.
test-go-pids-guard: ## Wirkungs-Waechter fuer den pids-Deckel (DoD 2) — Docker-only, NICHT in gates
	docker build --build-arg GO_VERSION=$(GO_VERSION) --iidfile=/tmp/.ai-harness-test-go-pids-guard-$(subst /,_,$(CURDIR)).iid --target test -t ai-harness-init:test .
	docker run --rm --network none --pids-limit $(TEST_PIDS_LIMIT) --memory $(TEST_MEMORY) "$$(cat /tmp/.ai-harness-test-go-pids-guard-$(subst /,_,$(CURDIR)).iid)" go test -tags resourcecap -run TestFesteLastUeberschreitetPidsDeckel -count=1 ./internal/resourcecap/...

# Go-Lint am HOST: das Rezept ruft das PATH-Binary — wie bats/shellcheck/
# actionlint leitet der Inventar-Check die Anwesenheit aus dem PATH ab. Die
# Version-Soll trägt der Inventar-Check (exakt, abgeleitet von
# GOLANGCI_LINT_VERSION; pinsync haelt die Ableitung byte-genau gegen die
# Pin-Stelle Makefile/Dockerfile) — das Rezept schreibt keine zweite
# Pin-Stelle und keinen Ablage-Fallback: die Besorgung des Werkzeugs trägt die
# Umgebung (Baseline-Regelwerk modul-14 §Der zweite Träger), der Check belegt
# sie. Ein Binär fehlt am PATH, faerbt environment-check als Umgebungs-Befund —
# beabsichtigt: der Befund an der Kante statt eines falschen Test-Rots in
# diesem Rezept.
lint: ## Go-Lint (golangci-lint run ./... am Host über den PATH, Fassung über Inventar abgeleitet) — docker-los (ADR-0109)
	golangci-lint run ./...

# OPT-IN (ADR-0109): dieselbe Prüfung im gepinnten lint-Image; die Fassung ist
# dort durch den Image-Digest adressiert (MR-098: adressiert, nicht verglichen).
lint-image: ## Go-Lint (golangci-lint, Dockerfile lint-Stage, gepinntes Image) — opt-in (ADR-0109)
	docker build --no-cache-filter lint --build-arg GO_VERSION=$(GO_VERSION) --build-arg GOLANGCI_LINT_VERSION=$(GOLANGCI_LINT_VERSION) --target lint -t ai-harness-init:lint .

# Fassungs-Injektion (ADR-0063 Festlegung 1): TRAEGER_VERSION traegt den Tag,
# unter dem der Bau laeuft; der Release-Workflow uebergibt denselben Wert wie den
# Pin-Zug (github.ref_name am Tag-Ref). KEIN Default an dieser Stelle: der
# Pin-Stand des Makefiles ist der des letzten Schnitts, nicht der des Bau-Moments
# — ihn zu injizieren waere die erfundene Zahl. Leere Variable heisst: keine
# Injektion; das Binary meldet auf --version den Fehlt-Fall laut (ADR-0063
# Festlegung 2). Die Rezepte unten reichen die Variable an die build-Stage durch;
# der Default-Pfad (leer) bleibt byte-identisch, denn der ldflags-Operand fehlt
# dann im Bau, statt einen leeren Wert zu setzen.

# Go-Binary kompilieren am HOST (ADR-0109: docker-los Pflicht-Weg der Gates):
# dieselbe Bau-Form wie die build-Stage (CGO_ENABLED=0, -trimpath, ldflags
# "-s -w", TRAEGER_VERSION-Injektion als fehlender Operand wenn leer — der
# Default-Pfad bleibt byte-identisch), TARGET_OS/TARGET_ARCH leer = Plattform
# des Hosts, dieselbe Semantik wie die leeren Stage-ARGs. Ausgabe in den
# gitignorierten Zustands-Bereich (MR-003): ein Gate-Lauf verschiebt keinen
# Working-Tree-Hash. KEIN Cross-Compile der Plattform-Matrix hier: der
# Release-Bau bleibt docker-getrieben (ADR-0003/ADR-0109, Release-Schnitt im
# gepinnten Image — Welle §6); dieses Ziel kompiliert einmal und belegt damit
# die kompilerende Fassung des Baums.
build: ## Go-Binary kompilieren (go build am Host, Bau-Form der build-Stage) — docker-los (ADR-0109); Release-Bau bleibt docker-getrieben
	@mkdir -p .harness/state/bin
	CGO_ENABLED=0 go build -trimpath \
		-ldflags="-s -w$(if $(TRAEGER_VERSION), -X main.fassung=$(TRAEGER_VERSION))" \
		-o .harness/state/bin/ai-harness-init.build ./cmd/ai-harness-init

# OPT-IN (ADR-0109): derselbe Bau in der build-Stage (gepinntes Image), der
# bisherige Zugang der Smokes (`artifact` haengt daran) und des Release-Schnitts.
build-image: ## Go-Binary cross-compilieren (Dockerfile build-Stage, gepinntes Image) — opt-in (ADR-0109)
	docker build --build-arg GO_VERSION=$(GO_VERSION) --build-arg TRAEGER_VERSION="$(TRAEGER_VERSION)" --target build -t ai-harness-init:build .

# Natives Release-Binary auf den Host ziehen (DEST=<dir>). Baut EINMAL (Prereq build-image,
# taggt ai-harness-init:build) und KOPIERT dann GETRENNT aus einem Wegwerf-Container —
# Build und Copy entkoppelt (kein --output-Fusion). Kein OCI-Image als Vertriebsmittel
# (ADR-0003); die Smokes lassen die Binary auf dem Host laufen (sie ruft selbst docker).
# Der Container wird immer aufgeraeumt (trap), auch wenn `docker cp` scheitert.
#
# BYTE-IDENTISCH, ABSICHTLICH (slice-048, LH-QA-04): kein TARGET_OS/TARGET_ARCH hier —
# die build-Stage kompiliert dann fuer die Plattform des Build-Images (heute: Linux),
# nicht fuer den Host. Auf einem Linux-Host faellt das zusammen; der Host der
# Host-Laeufer ist Linux (AGENTS.md §3.9). `artifact-host` + `make smoke-host`/`full-smoke-host` bauen und
# fahren fuer die Plattform des Hosts — Hilfe ohne Anspruch, ein Lauf darueber ist kein
# Beleg (additiv, ruehrt dieses Ziel nicht an).
artifact: build-image ## Natives Release-Binary auf den Host ziehen (DEST=<dir>) — für die Smokes, Docker-only (opt-in Weg)
	@test -n "$(DEST)" || { echo "artifact: DEST=<dir> ist Pflicht (Zielverzeichnis)"; exit 2; }
	@bash harness/tools/artifact-copy.sh ai-harness-init:build "$(DEST)" ai-harness-init

# WIE `artifact`, aber fuer den HOST cross-kompiliert (wie `host-bin`) statt den
# byte-identischen Default-Pfad zu nehmen (LH-QA-04, s. o.) — additiv. Hilfe ohne
# Anspruch: ein Lauf darueber ist kein Beleg (AGENTS.md §3.9); kein Sensor haelt diesen
# Text. Rührt `artifact`/`build` nicht an.
artifact-host: ## Wie artifact, aber fuer den HOST cross-kompiliert (DEST=<dir>) — Hilfe ohne Anspruch, AGENTS.md §3.9
	@test -n "$(DEST)" || { echo "artifact-host: DEST=<dir> ist Pflicht (Zielverzeichnis)"; exit 2; }
	docker build --build-arg GO_VERSION=$(GO_VERSION) \
		--build-arg TARGET_OS=$(HOST_OS) --build-arg TARGET_ARCH=$(HOST_ARCH) \
		--build-arg TRAEGER_VERSION="$(TRAEGER_VERSION)" \
		--target build -t ai-harness-init:artifact-host .
	@bash harness/tools/artifact-copy.sh ai-harness-init:artifact-host "$(DEST)" ai-harness-init

# Plattform-Matrix (LH-QA-04): ein natives Binary je GOOS/GOARCH, cross-kompiliert
# im GEPINNTEN Image (kein Host-Toolchain, ADR-0003). Die Liste ist eine Variable,
# damit ein Teil-Lauf (z. B. nur linux) ohne Recipe-Aenderung moeglich ist; der
# Default ist die vollstaendige Matrix aus dem Lastenheft.
#
# Namensschema: ai-harness-init-<os>-<arch>, windows zusaetzlich mit .exe — der
# Dateiname traegt die Plattform, weil alle sechs im selben DEST landen.
#
# --no-cache-filter build: die build-Stage wird JEDES MAL neu uebersetzt. Sonst
# liefert ein zweiter Lauf denselben Layer zurueck, und ein Vergleich zweier
# Laeufe belegte den Cache statt der Reproduzierbarkeit (LH-QA-02). Dieselbe
# Begruendung wie beim `--no-cache-filter test` des test-Targets: ein
# Cache-Treffer darf ein Ergebnis nicht ersetzen.
RELEASE_PLATFORMS ?= linux/amd64 linux/arm64 darwin/amd64 darwin/arm64 windows/amd64 windows/arm64

release-artifacts: ## Alle Release-Binaries der Plattform-Matrix nach DEST=<dir> (LH-QA-04) — Docker-only
	@test -n "$(DEST)" || { echo "release-artifacts: DEST=<dir> ist Pflicht (Zielverzeichnis)"; exit 2; }
	@set -e; for p in $(RELEASE_PLATFORMS); do \
		os="$${p%%/*}"; arch="$${p##*/}"; ext=""; \
		[ "$$os" = "windows" ] && ext=".exe"; \
		tag="ai-harness-init:build-$$os-$$arch"; \
		echo "release-artifacts: $$os/$$arch ..."; \
			docker build --no-cache-filter build --build-arg GO_VERSION=$(GO_VERSION) \
			--build-arg TARGET_OS="$$os" --build-arg TARGET_ARCH="$$arch" \
			--build-arg TRAEGER_VERSION="$(TRAEGER_VERSION)" \
			--target build -t "$$tag" . ; \
		bash harness/tools/artifact-copy.sh "$$tag" "$(DEST)" "ai-harness-init-$$os-$$arch$$ext"; \
	done
# Die SHA256SUMS entsteht am selben Ort wie die Assets, die sie beschreibt
# (ADR-0059 Folgepflicht 1): das Rezept legt sie ins DEST, und sie reist mit den
# Binaries — in den publish-Job hinein und von dort als siebtes Asset heraus.
	@bash harness/tools/release-sums.sh generate "$(DEST)"
	@echo "release-artifacts: OK — $(words $(RELEASE_PLATFORMS)) Binaries + SHA256SUMS in $(DEST)"

compile: ## Schnelles Compile-Feedback (Dockerfile compile-Stage, ohne Tests/Lint) — Docker-only; NICHT in gates
	docker build --build-arg GO_VERSION=$(GO_VERSION) --target compile -t ai-harness-init:compile .

# Emittiert die Doc-Gate-Baseline in ein tmp-Repo und laesst dort das emittierte
# docs-check real laufen. Braucht Host-Docker und ggf. einen Netz-Pull, deshalb
# NICHT in gates (die bleiben offline-schlank, LH-QA-01). Die Logik liegt in
# harness/tools/, damit shell-lint sie deckt — der Rezeptkoerper hier liegt
# ausserhalb von dessen Pruefbereich.
# Docker-los (ADR-0109): der Traeger kommt aus `host-bin` (go am Host, je Lauf frisch
# gebaut); das d-check-Binary fuert print-mk und docs-check-host am Host und kommt aus
# der Umgebung (DCHECK_CARRIER oder die fetched Ablage, make dcheck-fetch) — die
# Docker-Formen (`artifact`, `artifact-host`, `docs-check`) bleiben der opt-in Weg.
smoke: ## Emit-Smoke: Doc-Gate in tmp-Repo emittieren + emittiertes docs-check real gruen (docker-los Träger, ADR-0109) — NICHT in gates
	@GO_VERSION='$(GO_VERSION)' bash harness/tools/smoke.sh

# Der Träger kommt fuer den HOST gebaut aus `host-bin` — dasselbe wie `smoke`; die
# Docker-Form `artifact-host` bleibt im Skript waehlbar (SMOKE_ARTIFACT_TARGET), fuer
# Hosts, deren Kernel/Architektur vom Docker-Build-Image abweicht. macOS bleibt
# ungetragen (AGENTS.md §3.9).
smoke-host: ## Wie smoke — Träger fuer die HOST-Plattform (host-bin, docker-los, ADR-0109)
	@GO_VERSION='$(GO_VERSION)' bash harness/tools/smoke.sh

# Bootstrappt ein tmp-Repo und faehrt dort den zusammengefuehrten `make gates`
# (emittierte Gates in einem Lauf, MR-010) — der Happy-Path aus Nutzersicht
# (LH-FA-01). Eingang docker-los (Traeger aus `host-bin`); die doc-only/go-Stufen
# des Laufs fahren am Carrier (d-check, ADR-0109); die Stufen ueber dem
# emittierten d-check.mk fahren ueber dessen Rezept-Auswahl $(DCHECK_RUN), und
# die Archiv-Leseprobe liest am Host durch das Traeger-Unterkommando
# archive-lesen. Daemon-gebundene Rest-Stufen, am daemon-losen Host die
# Abbruch-Punkte: die Docker-Builds der Code-Gates des Mono-Repos und das
# tool-generierte a-check.mk des Modul-Roots (die Inventar-Ableitung der Emission
# liefert je Sprach-Skelett nil); der hexslice-Trakt (Bootstraps, Arch-Gate-Zaehne)
# faehrt am a-check-Carrier (`make acheck-fetch`, A_CHECK_CARRIER). Die weiter
# gates-Laeufe des Mono-Repos sind CARRIER-gebunden (docs-check-host, fail-closed
# ohne Ablage), nicht daemon-gebunden. Netz-Pull ggf., deshalb NICHT in gates (LH-QA-01).
full-smoke: ## Voll-E2E: Bootstrap in tmp-Repo -> dort make gates out-of-the-box gruen (Träger docker-los, Rest am Daemon, ADR-0109) — NICHT in gates
	@GO_VERSION='$(GO_VERSION)' bash harness/tools/full-smoke.sh

# Der Träger kommt fuer den HOST gebaut aus `host-bin` — dasselbe wie `full-smoke`; die
# Docker-Form `artifact-host` bleibt im Skript waehlbar (SMOKE_ARTIFACT_TARGET). macOS
# bleibt ungetragen (AGENTS.md §3.9).
full-smoke-host: ## Wie full-smoke — Träger fuer die HOST-Plattform (host-bin, docker-los, ADR-0109)
	@GO_VERSION='$(GO_VERSION)' bash harness/tools/full-smoke.sh

# Die Abdeckungs-Tabelle liest den TEXT von harness/tools/full-smoke.sh — kein Docker,
# kein E2E-Lauf, deshalb auch hostlaeufig. KEIN GATE (LH-QA-01): die Tabelle aendert
# sich mit den DEKLARATIONEN, nicht mit dem Zustand des Baums; ein Gate darueber
# urteilte ueber den Quelltext eines Skripts. Sie tritt darum neben smoke/full-smoke.
e2e-abdeckung: ## E2E-Abdeckungs-Tabelle aus den Stufen-Deklarationen erzeugen (kein Docker) — NICHT in gates
	@bash harness/tools/e2e-abdeckung.sh harness/tools/full-smoke.sh docs/user/e2e-abdeckung.md

# MUTATE_JOBS ist die Worker-Zahl des Treibers und eine ZEIT-Stellschraube, keine
# Verdikt-Stellschraube: dieselbe Fall-Menge liefert dasselbe Ergebnis, ueber wie viele
# Worker sie auch lief (LH-QA-02) — der Treiber belegt das je Lauf mit seiner
# Vollstaendigkeits-Zeile, statt es zuzusagen. Der DEFAULT steht im Skript, nicht hier:
# eine zweite Vorgabe waere eine zweite Quelle, und die CI ruft `make mutate` bar
# (MR-014, .github/workflows/ci.yml) — sie faehrt damit genau dieselbe Aufteilung wie
# ein lokaler Lauf ohne Vorgabe.
mutate: ## Mutations-Sensor fuer AGENTS 3.6: faerbt jede Mutation ihren Waechter rot? — NICHT in gates
	@MUTATE_JOBS='$(MUTATE_JOBS)' bash harness/tools/mutate.sh

# Greift-Modus des Mutations-Treibers: je Fall nur Bedingung 2 (die Mutation aendert jede
# Datei aus `# files:` auf einer Kopie) — kein Gruen-Vorlauf, kein Sensor-Lauf, kein
# Docker. Wie comment-claims laeuft es ohne Container auf dem Host; anders als dort fahren die
# Fall-Skripte GNU-Formen (`sed -i` ohne Suffix, `\t` im Muster) und der Treiber `mktemp -d -p`
# — Grenze in harness/sensors/mutate.md §Greift-Modus. Das Rezept nimmt MUTATE_CASES aus der
# Umgebung heraus: im Gate laeuft jeder Fall. Sensor: test/mutate-driver.bats „greift: das
# Rezept von make mutate-greift …". MR-071 · seit slice-mutations-anker-greift-in-den-gates.
# Fallauswahl und Shard-Zuteilung der Mutations-Faelle eines Slice (harness/tools/mutate-auswahl.sh).
# Ohne SHARDS: das Urteil ueber die Fallmenge seit dem Claim-Commit von SLICE — Exit 0 mit der
# Zeile fuer den lokalen Lauf, Exit 10 mit dem Push auf mutate/<SLICE>-<sha8> (durch make als
# Fehler 10 gemeldet). Mit SHARDS und SHARD: die Faelle dieses Shards; SLICE=--alle nimmt alle Faelle.
# Die Werte liest das Rezept als Umgebungsvariable ("$$SLICE"), nie als Make-Literal im Shelltext:
# ein Wert mit `'` bleibt ein Argument. Sensor: test/mutate-auswahl.bats. MR-014, LH-QA-03.
mutate-auswahl: ## Mutations-Faelle eines Slice waehlen: lokal (SLICE=) oder je Shard (SHARDS= SHARD=) — NICHT in gates
	@if [ -n "$$SHARDS" ]; then bash harness/tools/mutate-auswahl.sh shard "$$SLICE" "$$SHARDS" "$$SHARD"; \
	else bash harness/tools/mutate-auswahl.sh urteil "$$SLICE"; fi

# Fall-Selektion des Nacht-Vollsweeps konsultieren (ADR-0116 Festlegung 4,
# harness/tools/mutate-keys.sh konsum): FALLLISTE ist die Zuteilung des Shards
# (Form mutate-auswahl.sh shard, leerzeichengetrennt), die Ausgabe die Faelle,
# die FAHREN — ein Fall skippt nur, wenn sein committeter Rot-Stempel Form deckt
# und der je-Check-Key seiner Pruef-Klasse (test, test-go und test-bats lesen den
# test-Key, ci-lint/shell-lint ihren, full-smoke den je-Variante-Griff
# full-smoke-skip.sh). Fail-closed: Stempel fehlt, unformal, fremd,
# Pruefgegenstand oder je-Check-Key driftet, Satzerzeuger bricht, narrow_sensor —
# der Fall faehrt; leere Ausgabe heisst: kein Fall des Shards faehrt (Erstbestand
# leer, ADR-0116 Festlegung 5 — bis zum ersten Host-Vollauf faehrt jeder).
# MR-014 (die CI ruft nur make-Targets), MR-017.
mutate-konsum: ## fahrende Mutations-Faelle je Shard (FALLLISTE=) unter dem je-Fall-Rot-Stempel waehlen — NICHT in gates
	@bash harness/tools/mutate-keys.sh konsum '$(FALLLISTE)'

# Die Schritte des Workflows .github/workflows/mutate-branch.yml (harness/tools/mutate-auswahl.sh):
# SCHRITT=lauf REF=<ref> (Kennung, ob ein Lauf noetig ist), SCHRITT=shard SLICE= SHARDS= SHARD=
# ERGEBNIS_DIR= (Fall-Lauf eines Shards samt Beleg), SCHRITT=ergebnis REF= SHARDS= ERGEBNIS_DIR=
# (Ergebnisdatei schreiben, committen, ohne --force nach refs/heads/<REF> pushen). MR-014.
# Die Werte kommen aus der Umgebung ("$$REF" usw.), nie als Make-Literal in den Shelltext: ein
# Branch-Name darf `'` und `$` tragen. Der Workflow setzt sie ueber `env:`; das Skript prueft
# den Ref gegen KENNUNG_KLASSE, bevor er etwas anderes erreicht. Sensor: test/mutate-auswahl.bats.
mutate-branch: ## Schritte des CI-Branch-Laufs der Mutations-Faelle (SCHRITT=lauf|shard|ergebnis) — NICHT in gates
	@case "$$SCHRITT" in \
	  lauf) bash harness/tools/mutate-auswahl.sh lauf "$$REF" ;; \
	  shard) bash harness/tools/mutate-auswahl.sh shard-lauf "$$SLICE" "$$SHARDS" "$$SHARD" "$$ERGEBNIS_DIR" ;; \
	  ergebnis) bash harness/tools/mutate-auswahl.sh ergebnis "$$REF" "$$SHARDS" "$$ERGEBNIS_DIR" ;; \
	  *) echo "mutate-branch: SCHRITT=lauf|shard|ergebnis fehlt" >&2; exit 2 ;; \
	esac

mutate-greift: ## Greift jeder sed-Anker der Mutations-Faelle im Quellbestand? — ohne Container, jeder Fall, in gates (MR-071)
	@unset MUTATE_CASES; bash harness/tools/mutate.sh --greift

# shellcheck über die harness-eigenen Shell-Hooks/-Helfer (erster Aufruf, volle Schwelle)
# und über die Rümpfe aller test/*.bats (zweiter Aufruf: harness/tools/bats-lint.sh, das
# bats-preprocess und shellcheck verkettet — am Host über bats-lint.sh im
# BATS_HOST-Modus, beide Pins liegen im PATH; die zwei Ausnahmen — SC2016 und der
# SC2154-Fuss — stehen mit ihrem Gegenstand im Skript und gelten nur dort). .awk ist kein Shell.
# .githooks/commit-msg und .githooks/pre-commit tragen keine .sh-Endung — git
# verlangt den nackten Hook-Namen —, werden darum einzeln genannt statt ueber
# einen Glob.
shell-lint: ## Shell-Hooks/-Helfer und bats-Rümpfe linten (shellcheck am Host) — docker-los (ADR-0109)
	shellcheck \
		.claude/hooks/*.sh harness/tools/*.sh internal/emit/templates/*.sh internal/emit/templates/enforce/*.sh test/mutations/*.sh .githooks/commit-msg .githooks/pre-commit
	BATS_HOST=1 bash harness/tools/bats-lint.sh

# OPT-IN (ADR-0109): dieselbe Prüfung in den gepinnten Images (gleiche
# Argument-Liste; BATS_IMAGE/SHELLCHECK_IMAGE aus dem Makefile-Pin-Block).
shell-lint-image: ## Shell-Hooks/-Helfer und bats-Rümpfe linten (shellcheck) im gepinnten Image — opt-in (ADR-0109)
	docker run --rm -v "$(CURDIR)":/mnt:ro -w /mnt $(SHELLCHECK_IMAGE) \
		.claude/hooks/*.sh harness/tools/*.sh internal/emit/templates/*.sh internal/emit/templates/enforce/*.sh test/mutations/*.sh .githooks/commit-msg .githooks/pre-commit
	BATS_IMAGE='$(BATS_IMAGE)' SHELLCHECK_IMAGE='$(SHELLCHECK_IMAGE)' bash harness/tools/bats-lint.sh

# Haelt Kommentar-Behauptungen gegen ihre Sensoren (AGENTS.md 3.6). Hermetisch —
# reines bash+awk auf dem Arbeitsbaum, kein Docker, kein Netz —, deshalb IN gates.
# Geprueft werden echte Kommentare; Roh-String-Literale (emittierter Inhalt) nicht.
comment-claims: ## Kommentar-Behauptungen nennen ihren Sensor (AGENTS.md 3.6) — hermetisch
	@bash harness/tools/comment-claims.sh $$(git ls-files 'internal/*.go' 'internal/**/*.go' 'cmd/**/*.go' | grep -v '_test[.]go') $$(git ls-files 'harness/tools/*.sh' '.claude/hooks/*.sh' '.githooks/*')

# Haelt das Beobachtungs-Register gegen seine Ausgangs-Regel: ein Eintrag ueber der 3x-Schwelle
# traegt einen der drei Ausgaenge — Regel ADR-0049, Zeitpunkt ADR-0085, Zaehlung
# ADR-0069. Hermetisch — reines bash auf dem Arbeitsbaum. Haengt an record-gates und laeuft damit
# in gates; eine Ausnahmeliste fuehrt der Waechter nicht; Zusage und Grenze im Kopf von
# harness/tools/register-ausgang.sh.
register-ausgang: ## Register-Eintraege ueber der 3x-Schwelle tragen einen Ausgang (ADR-0049, ADR-0085, Zaehlung ADR-0069) — hermetisch
	@bash harness/tools/register-ausgang.sh

# Prueft die GitHub-Actions-Workflows syntaktisch. IN gates: .github/workflows/
# ist ein reales committetes Artefakt (kein leerer Pruefbereich, LH-QA-01), und
# ein Syntaxfehler ist so lokal vor dem Push fangbar statt erst im Actions-Lauf.
# Ohne -color: die Ausgabe wird geloggt und gegrept, ANSI-Escapes zerstueckeln
# das `file:line:col:`-Praefix.
ci-lint: ## GitHub-Actions-Workflows linten (actionlint am Host) — docker-los, IN gates (ADR-0109)
	actionlint

# OPT-IN (ADR-0109): derselbe Lauf im gepinnten actionlint-Image.
ci-lint-image: ## GitHub-Actions-Workflows linten (actionlint) im gepinnten Image — opt-in (ADR-0109)
	docker run --rm -v "$(CURDIR)":/repo:ro -w /repo $(ACTIONLINT_IMAGE)

# Vorlauf-Waechter fuer history-lesende d-check-Module (`vcs`/`commits`, Targets
# `doc-immutable`/`doc-commits` in d-check.mk): prueft VOR dem Modul-Lauf, dass
# RANGE git-seitig aufloesbar UND NICHT LEER ist — sonst meldet das Modul
# `commits` ueber einer leeren Range "0 Befund(e)", Exit 0, obwohl nichts
# geprueft wurde (MR-007 Setzung 3: "blind und gruen"); das Modul `vcs` des
# gepinnten d-check bricht dort selbst ab ("Range-Leerfall", Exit 2).
# Hermetisch, kein Docker, kein Netz. NICHT in gates: RANGE variiert pro Lauf
# und ist damit kein hermetischer Pruefbereich (LH-QA-01) — wie beim Ziel
# `adr-immutable` unten, das diesen Waechter vorschaltet. Aufrufer ist der Job
# `adr-immutable` in .github/workflows/ci.yml, der dieses Ziel vor
# `make doc-immutable` ruft; STAGED=1 reicht `--staged` durch (Vergleich gegen
# den Index braucht keine Tiefe > 1). Die Logik liegt in harness/tools/, damit
# shell-lint sie deckt und test/history-range-guard.bats den reinen
# `decide()`-Teil ohne git pruefen kann (das gepinnte bats-Image fuehrt kein
# `git`, s. harness/tools/slice-mv.sh Kopf).
history-range-guard: ## Historie-Vorlauf-Waechter: RANGE muss aufloesbar UND nicht leer sein — NICHT in gates
	@bash harness/tools/history-range-guard.sh "$(if $(STAGED),--staged,$(RANGE))"

# ADR-Immutabilitaet (AGENTS.md 3.4, DC-FA-VCS-001): kettet den Vorlauf-Waechter
# vor den eigentlichen d-check-`vcs`-Lauf (d-check.mk, Target `doc-immutable`).
# Eine aufloesbare, aber leere RANGE faengt `vcs` des gepinnten d-check selbst
# ab ("Range-Leerfall", Exit 2); der Waechter bricht dort schon vor dem
# Bild-Lauf ab, und unter STAGED=1 mit leerem Index meldet nur er, dass nichts
# geprueft wurde — `doc-immutable` meldet dort "0 Befund(e)", Exit 0
# (MR-079, MR-007 Setzung 3). Beide Ziele lesen dieselben Variablen RANGE/STAGED
# vom Aufruf; `make`s Prerequisite-Reihenfolge reicht sie unveraendert durch
# beide Stufen. NICHT in gates: RANGE variiert pro Lauf und ist damit kein
# hermetischer Pruefbereich (LH-QA-01) — Aufrufer ist der Job `adr-immutable`
# in .github/workflows/ci.yml.
adr-immutable: history-range-guard doc-immutable ## ADR-Kern ueber RANGE=<base>..<head> (oder STAGED=1) unveraendert seit Accepted — NICHT in gates

# Commit-Message-Traceability VOR dem Commit (AGENTS.md 5, harness/README.md
# §Traceability, AGENTS.md 3.6): prueft eine Message-DATEI (MSG=<datei>) gegen
# das commits:-Modul aus .d-check.yml via --commit-msg — dieselben
# id-patterns/exempt-pattern, die eine Range-Pruefung laesen wuerde, kein
# zweiter Regelsatz. Traeger ist der PreToolUse-Hook
# .claude/hooks/pretooluse-commit-msg-guard.sh, der jeden `git commit -F
# <datei>`-Aufruf hierher spiegelt, bevor der Commit steht (Repo-Konvention
# "Commit via Message-Datei"). Daneben fuehrt der git-eigene Hook
# .githooks/commit-msg dieselbe Regel als bash-Fassung im Commit-Pfad
# (harness/tools/commit-msg-traceability.sh, dort ohne Docker) — die zwei
# Fassungen haelt test/commit-msg-hook.bats gegen dieselbe Liste, ihre
# Reichweiten stehen in harness/README.md §Traceability. Geprueft wird NUR
# die ANWESENHEIT einer Kennung (ADR-/LH-/MR-/slice-), nicht ihre Wahrheit
# (harness/README.md). NICHT in gates: MSG variiert pro Aufruf und ist damit
# kein hermetischer Pruefbereich (LH-QA-01).
# KOPPLUNG: die --disable-Liste unten nennt dieselben Namen wie das Rezept
# `doc-commits` des Fragments d-check.mk; das Kommando gibt dann nichts aus (Exit 0);
# sonst (Exit 1) nennt diff jeden abweichenden Namen in einer `<`- oder `>`-Zeile,
# dazu Hunk-Koepfe und Trenner:
#   diff <(sed -n '/^doc-commits:/{n;p}' d-check.mk | grep -oE -- '--disable [a-z-]+' | sort) <(sed -n '/^commit-msg-check:/,/^$/p' Makefile | grep -oE -- '--disable [a-z-]+' | sort)
commit-msg-check: ## Commit-Message-Datei gegen Traceability-Kennung pruefen (MSG=<datei>) — NICHT in gates
	@test -n "$(MSG)" || { echo "commit-msg-check: MSG=<datei> fehlt" >&2; exit 2; }
	@test -f "$(MSG)" || { echo "commit-msg-check: MSG=$(MSG) ist keine Datei" >&2; exit 2; }
	docker run --rm --network none -v "$(CURDIR):/repo:ro" -v "$(abspath $(MSG)):/commit-msg.txt:ro" $(DCHECK_REF) --enable commits --disable links --disable anchors --disable ids --disable matrix --disable external --disable codepaths --disable spans --disable hostpaths --disable diagrams --disable versions --disable pins --disable immutable --disable vcs --disable planning --disable tracked --disable targets --disable citations --disable sources --disable structure --disable workflows --disable reviews --disable mentions --commit-msg /commit-msg.txt

# Aktiviert die git-eigenen Traeger .githooks/commit-msg UND .githooks/pre-commit
# in DIESEM Klon: `core.hooksPath` ist lokale Konfiguration und reist nicht mit
# (Reproduzierbarkeit, LH-QA-02), der Aufruf stellt sie her. Host-Abhaengigkeit
# ist git (LH-QA-03) — beide Skripte laufen im Commit-Pfad und rufen kein
# Docker. Die x-Bit-Probe faengt einen Klon, in dem eine der Dateien ihr
# Ausfuehrrecht verloren hat: git verwirft einen nicht ausfuehrbaren Hook
# still — je Datei eine eigene Probe, sonst deckt sie nur die zuerst genannte.
# NICHT in gates: der Aufruf schreibt lokale Konfiguration, und ein
# hermetischer Gate-Lauf schreibt nichts.
hooks-install: ## die git-eigenen Traeger commit-msg + pre-commit im Klon aktivieren (core.hooksPath) — NICHT in gates
	@test -x .githooks/commit-msg || chmod +x .githooks/commit-msg
	@test -x .githooks/pre-commit || chmod +x .githooks/pre-commit
	@git config core.hooksPath .githooks
	@printf '%s\n' "hooks-install: core.hooksPath=$$(git config --get core.hooksPath) — .githooks/commit-msg und .githooks/pre-commit laufen ab dem naechsten Commit (Umgehung: git commit --no-verify)."

# Verifiziert die vendored Baseline netzlos, in zwei Schritten: `sha256sum -c`
# über SHA256SUMS fängt geänderte und gelöschte Dateien, ein Vollständigkeits-
# Check zusätzlich eingelegte — für die ist `sha256sum -c` blind, es prüft nur
# Gelistetes. Kein curl, kein Netz, deshalb IN gates (MR-007). Die Logik liegt in
# harness/tools/, damit shell-lint sie deckt — dieses Ziel laeuft in gates, sein
# Skript darf also nicht ungeprueft sein.
baseline-verify: ## Vendored Baseline netzlos verifizieren (Integrität + Vollständigkeit) — IN gates
	@bash harness/tools/baseline-verify.sh

# Meldet Content-Drift des gepinnten Baseline-ZIP: d-check holt das per sha256
# gepinnte Asset, hasht die Roh-Bytes und meldet Abweichung (source-drift, mit
# Ist-Hash zum Re-Pinnen) oder Netzfehler (source-unreachable). Der Pin lebt
# kanonisch als BASELINE_ZIP_SHA256 und dupliziert in .d-check.yml; beide koppelt
# test/sources-pin.bats fail-closed. Braucht Netz, deshalb NICHT in gates
# (LH-QA-01). Prueft NUR das Asset des gepinnten Tags — die Tag-Achse prueft
# baseline-freshness. Exit: 0 = kein Drift, !=0 = Alarm. Die --disable-Flags
# isolieren den Lauf auf `sources`: sie nennen genau die Module, die .d-check.yml
# fuer docs-check aktiviert — dort laufen sie netzlos und in gates. Ein Modul, das
# dort hinzukommt, braucht hier sein --disable, sonst prueft dieser Netz-Lauf es mit.
# Gleich sein muessen die NAMEN, nicht nur ihre Zahl; das Kommando gibt dann nichts
# aus (Exit 0); sonst (Exit 1) nennt diff jeden abweichenden Namen in einer `<`- oder
# `>`-Zeile, dazu Hunk-Koepfe und Trenner:
#   diff <(grep -m1 '^modules:' .d-check.yml | sed 's/^modules:[[:space:]]*//; s/[][]//g' | tr ',' '\n' | tr -d ' ' | sort) <(sed -n '/^regelwerk-check:/{n;p}' Makefile | grep -oE -- '--disable [a-z-]+' | awk '{print $2}' | sort)
regelwerk-check: ## Upstream-Content-Drift des Baseline-ZIP (d-check sources, Netz) — Maintenance/CI, NICHT in gates
	docker run --rm -v "$(CURDIR):/repo:ro" $(DCHECK_REF) --enable sources --disable links --disable anchors --disable ids --disable matrix --disable codepaths --disable spans --disable planning --disable targets --disable structure
	@echo "Hinweis: prueft NUR das Asset von $(BASELINE_TAG). Ein NEUER Tag upstream bleibt hier unsichtbar — 'make baseline-freshness' prueft die Release-Liste (slice-018, MR-007)."

# Meldet einen neueren Upstream-Tag als BASELINE_TAG: folgt dem
# releases/latest-Redirect und vergleicht die Release-LISTE — die Achse, die
# regelwerk-check (Asset-Hash) nicht sieht. Read-only, mutiert nichts. Braucht
# Netz, deshalb NICHT in gates (LH-QA-01). Skript-Exit: 0 = aktuell, 1 =
# veraltet, 2 = Fetch-Fehler; `make` kollabiert jeden Nonzero auf sein Exit 2 —
# welcher Fall vorliegt, sagt die Meldung. Die Logik liegt in harness/tools/
# (shell-lint deckt sie), Fetch und Vergleich sind getrennt — der Vergleicher ist
# damit ohne Netz testbar.
baseline-freshness: ## Neueren Upstream-Tag als BASELINE_TAG melden (read-only) — Maintenance/CI, NICHT in gates
	@BASELINE_TAG='$(BASELINE_TAG)' RELEASES_LATEST_URL='https://github.com/pt9912/ai-harness-course/releases/latest' bash harness/tools/baseline-freshness.sh

# Die freshness-*-Ziele nutzen denselben generischen Sensor, je Achse mit einer
# kanonischen Pin-Quelle gegen Upstream-releases/latest. Read-only, Netz, NICHT
# in gates (LH-QA-01).
#
# Pin-Quelle hier: GOLANGCI_LINT_VERSION — derselbe Var, den `make lint` als
# Build-Arg reicht. Verglichen wird nur gegen Upstream, nie Pin gegen Pin, sonst
# entstuende Falsch-Drift. Weitere golangci-lint-Pins (Dockerfile-ARG, Skelett)
# nennt die Advice-Zeile; TestGoProfile_PinsMatchRepo koppelt Skelett und ARG.
freshness-golangci: ## Neueren golangci-lint-Release als GOLANGCI_LINT_VERSION melden (read-only) — Maintenance/CI, NICHT in gates
	@COMPONENT_NAME='golangci-lint' COMPONENT_PINNED='$(GOLANGCI_LINT_VERSION)' \
	  COMPONENT_ADVICE='GOLANGCI_LINT_VERSION (Makefile) bumpen; Dockerfile-lint-Digest + gen-Skelett-Pin ziehen mit (TestGoProfile_PinsMatchRepo).' \
	  RELEASES_LATEST_URL='https://github.com/golangci/golangci-lint/releases/latest' \
	  bash harness/tools/component-freshness.sh

# Pin-Quelle: der Tag in DCHECK_IMAGE, via DCHECK_TAG extrahiert. Ein neuer
# Release verlangt `d-check --print-mk` neu zu erzeugen und DCHECK_DIGEST neu zu
# pinnen (MR-010/MR-012) — das nennt die Advice-Zeile.
freshness-dcheck: ## Neueren d-check-Release als DCHECK_IMAGE-Tag melden (read-only) — Maintenance/CI, NICHT in gates
	@COMPONENT_NAME='d-check' COMPONENT_PINNED='$(DCHECK_TAG)' \
	  COMPONENT_ADVICE='d-check --print-mk neu erzeugen + DCHECK_IMAGE/DCHECK_DIGEST in d-check.mk neu pinnen (MR-010/MR-012).' \
	  RELEASES_LATEST_URL='https://github.com/pt9912/d-check/releases/latest' \
	  bash harness/tools/component-freshness.sh

# Go-Achse mit Sonderquelle go.dev — golang/go hat kein GitHub-releases/latest,
# deshalb ein eigener Wrapper (Fetch + Normalisierung go1.x.y -> 1.x.y), der den
# Vergleicher wiederverwendet. Pin-Quelle: GO_VERSION, derselbe Build-Arg wie in
# make build/test; das Skelett-Pin koppelt TestGoProfile_PinsMatchRepo.
freshness-go: ## Neuere stabile Go-Version als GO_VERSION melden (read-only, Quelle go.dev) — Maintenance/CI, NICHT in gates
	@GO_VERSION='$(GO_VERSION)' bash harness/tools/go-freshness.sh

# C++/ubuntu-Achse mit Sonderquelle Docker Hub; „latest" ist hier das hoechste
# LTS (gerades NN.04). Pin-Quelle: DefaultCppVersion in internal/gen/cpp.go — der
# emittierte Skelett-Tag. Dies Repo baut kein C++, es gibt also keinen
# Makefile-Var dafuer; der Wert wird per sed gelesen.
freshness-cpp: ## Neueres ubuntu-LTS als DefaultCppVersion melden (read-only, Quelle Docker Hub) — Maintenance/CI, NICHT in gates
	@pinned=$$(sed -n 's/.*DefaultCppVersion = "\([0-9.]*\)".*/\1/p' internal/gen/cpp.go); \
	  CPP_PINNED="$$pinned" bash harness/tools/cpp-freshness.sh

# Kotlin/gradle-Achse mit Sonderquelle Docker Hub, Gradle-Achse bei fester JDK-Achse
# des Pins. Pin-Quelle: DefaultKotlinVersion in internal/gen/kotlin.go — das Skript
# liest sie selbst, KOTLIN_PINNED ersetzt sie (ADR-0088 Festlegung 2).
freshness-kotlin: ## Neueren gradle-Image-Tag als DefaultKotlinVersion melden (read-only, Quelle Docker Hub) — Maintenance/CI, NICHT in gates
	@bash harness/tools/kotlin-freshness.sh

# Java/gradle-Achse: dieselbe Tag-Liste wie die Kotlin-Achse, verankert am Java-Pin.
# Pin-Quelle: DefaultJavaVersion in internal/gen/java.go — das Skript liest sie selbst,
# JAVA_PINNED ersetzt sie (ADR-0094 Festlegung 2); der Hebe-Hinweis nennt den
# Runner-Nachzug (GRADLE_DIST in ci-runner-setup.sh).
freshness-java: ## Neueren gradle-Image-Tag als DefaultJavaVersion melden (read-only, Quelle Docker Hub) — Maintenance/CI, NICHT in gates
	@bash harness/tools/java-freshness.sh

# Digest-Achse: haelt den `@sha256`-Digest jedes tag-tragenden Image-Pins gegen seinen Tag
# (Dockerfile, d-check.mk, die zwei emittierten Default-Pins). Netz, read-only, NICHT in
# gates (LH-QA-01) · seit slice-doppelt-gefuehrte-werte-bekommen-ihren-kopplungs-sensor.
freshness-digest: ## Digest jedes Image-Pins gegen seinen Tag halten (read-only, Netz) — Maintenance/CI, NICHT in gates
	@bash harness/tools/digest-freshness.sh

# Der Traeger ist ein HOST-Binary: der Hook ruft ihn je Tool-Call, ein Container-Start
# je Aufruf waere um zwei Groessenordnungen teurer als der Schreiber selbst. Gebaut
# wird er am HOST im docker-los Pflicht-Weg (ADR-0109 Festlegung 1: die Gates
# fahren docker-los — ein Gate-Kante-Glied, das einen Daemon braucht, waere der
# restlichen docker-losen Kante entgegengesetzt); dieselbe Bau-Form wie die
# build-Stage (CGO_ENABLED=0, -trimpath, ldflags "-s -w", TARGET_OS/TARGET_ARCH
# auf die HOST-Plattform). Grenze, benannt: der Release-Bau laeuft am HOST
# (`release-artifacts-host`, docker-los, ADR-0115 Festlegung 1) — dies hier ist
# die Gate-seitige Träger-Bau-Form, nicht der Release-Bau; der opt-in
# Image-Weg bleibt unter host-bin-image bestehen.
# Er liegt im gitignorierten Zustands-Bereich, damit er den
# working-tree-hash nicht verschiebt (MR-003).
#
# Es ist das PRODUKT-Binary, nicht ein zweites daneben (ADR-0022 Festlegung 2):
# Schreiber und Auswertung sind seine Unterkommandos, und der Hook dieses Repos ruft
# damit denselben Einstiegspunkt, den ein Zielrepo bekommt.
HOST_BIN := .harness/state/bin/ai-harness-init

# Plattform des Aufrufers, abgeleitet fuer den Bau des Traegers: er laeuft auf dem
# HOST und wird fuer genau diese Plattform gebaut. Ohne diese Ableitung entstuende
# immer ein Linux-ELF, und `make gates` waere auf einem macOS-Host rot ohne
# inhaltlichen Defekt. Dieselben Schalter wie die Plattform-Matrix (LH-QA-04), nur
# auf genau eine Plattform gerichtet.
HOST_OS   := $(shell uname -s | tr 'A-Z' 'a-z')
HOST_ARCH := $(shell uname -m | sed -e 's/^x86_64$$/amd64/' -e 's/^aarch64$$/arm64/')

# OHNE DEST landet der Traeger im gitignoerierten Zustands-Bereich (span-check,
# span-report, hook-overhead). MIT DEST=<dir> baut dieselbe Rezeptform ihn DORTHIN —
# die Träger-Ablage, aus der die Smokes ihr Prüf-Binary holen (smoke.sh, full-smoke.sh):
# EIN Bau-Rezept statt eines zweiten daneben, und je Lauf ein frischer Bau aus dem
# Baum-Stand, nicht ein wiederverwendeter Ablage-Stand.
host-bin: ## Traeger (Produkt-Binary) fuer die HOST-Plattform bauen (go am Host, docker-los — ADR-0109); ohne DEST in den Zustands-Bereich, mit DEST=<dir> dahin — der Release-Bau laeuft separat ueber release-artifacts-host (ADR-0115)
	@mkdir -p "$(if $(DEST),$(DEST),$(dir $(HOST_BIN)))"
	CGO_ENABLED=0 GOOS=$(HOST_OS) GOARCH=$(HOST_ARCH) go build -trimpath \
		-ldflags="-s -w$(if $(TRAEGER_VERSION), -X main.fassung=$(TRAEGER_VERSION))" \
		-o "$(if $(DEST),$(DEST)/$(notdir $(HOST_BIN)),$(HOST_BIN))" ./cmd/ai-harness-init

# OPT-IN (ADR-0109): derselbe Traeger-Bau im gepinnten build-Image (die vormals
# einzige Fassung; Transport-Antwort an ADR-0022 bleibt dieselbe Ablage).
host-bin-image: ## Traeger fuer die HOST-Plattform bauen (gepinntes Image) und herausziehen — opt-in (ADR-0109)
	docker build --build-arg GO_VERSION=$(GO_VERSION) \
		--build-arg TARGET_OS=$(HOST_OS) --build-arg TARGET_ARCH=$(HOST_ARCH) \
		--build-arg TRAEGER_VERSION="$(TRAEGER_VERSION)" \
		--target build -t ai-harness-init:host .
	@bash harness/tools/artifact-copy.sh ai-harness-init:host "$(dir $(HOST_BIN))" "$(notdir $(HOST_BIN))"

# Release-Bau am HOST (ADR-0115 Festlegung 1): dieselbe Bau-Form wie `host-bin`,
# generalisiert auf die Plattform-Matrix (LH-QA-04). Je RELEASE_PLATFORMS-Eintrag
# ein Cross-Compile mit CGO_ENABLED=0, GOOS/GOARCH, -trimpath und der
# Fassungs-Injektion aus TRAEGER_VERSION (ADR-0063 Festlegung 1): gesetzt reist der
# Tag als Injektions-Operand ins Binary, leer faellt der Operand aus und das
# Binary meldet auf `--version` den Fehlt-Fall (ADR-0063 Festlegung 2).
# Danach die SHA256SUMS am selben Ort wie die Assets (ADR-0059 Folgepflicht 1)
# und, bei gesetztem TRAEGER_VERSION, die Homebrew-Formel daneben — ohne Tag
# entsteht keine Formel, denn das Skeleton traegt den Tag.
# Die Matrix-Zusagen (genau die LH-QA-04-Menge, sechs Kombinationen, Windows-.exe)
# haelt test/release-matrix.bats an derselben Tafel; die Lauf-Zusagen dieses Ziels
# (byte-identischer Zweitlauf, Fehlt-Fall, Ziel-Menge) haelt
# test/release-host-bau.bats. Der gepinnte Image-Weg (`release-artifacts`) bleibt
# daneben als opt-in Weg gepinnt und ungestrichen (ADR-0115 Festlegung 2) — kein
# Pflicht-Pfad ruft ihn mehr.
# Grenze: die Ziel-Mengen-Zeile haelt nur die Menge gegen die Tafel DES LAUFS; die
# Tafel selbst gegen das Lastenheft haelt der release-matrix-Waechter.
release-artifacts-host: ## Release-Binaries der Plattform-Matrix am HOST cross-kompilieren (DEST=<dir>; docker-los — ADR-0115); SHA256SUMS + Homebrew-Formel am selben Ort (ADR-0059)
	@test -n "$(DEST)" || { echo "release-artifacts-host: DEST=<dir> ist Pflicht (Zielverzeichnis)"; exit 2; }
	@mkdir -p $(DEST)
	@set -e; for p in $(RELEASE_PLATFORMS); do \
		os="$${p%%/*}"; arch="$${p##*/}"; ext=""; \
		[ "$$os" = "windows" ] && ext=".exe"; \
		echo "release-artifacts-host: $$os/$$arch ..."; \
		CGO_ENABLED=0 GOOS="$$os" GOARCH="$$arch" go build -trimpath \
			-ldflags="-s -w$(if $(TRAEGER_VERSION), -X main.fassung=$(TRAEGER_VERSION))" \
			-o "$(DEST)/ai-harness-init-$$os-$$arch$$ext" ./cmd/ai-harness-init; \
	done
	@bash harness/tools/release-sums.sh generate "$(DEST)"
	@ist=$$(ls "$(DEST)"/ai-harness-init-* | wc -l); \
	soll=$(words $(RELEASE_PLATFORMS)); \
	if [ "$$ist" -ne "$$soll" ]; then \
		echo "release-artifacts-host: $$ist Binaries in $(DEST), die Tafel traegt $$soll — die Menge der Binaries ist nicht die Menge der Matrix (LH-QA-04)" >&2; \
		exit 2; \
	fi
	@if [ -z "$(TRAEGER_VERSION)" ]; then \
		echo "release-artifacts-host: ohne TRAEGER_VERSION keine Formel — das Skeleton traegt den Tag (ADR-0063 Festlegung 2)"; \
	elif [ "$$(grep -cE '  ai-harness-init-(darwin|linux)-(amd64|arm64)$$' "$(DEST)/SHA256SUMS" || true)" -eq 4 ]; then \
		bash harness/tools/homebrew-formula-fill.sh "$(TRAEGER_VERSION)" "$(DEST)/SHA256SUMS" harness/tools/homebrew-formula.rb.tmpl "$(DEST)/ai-harness-init.rb"; \
	else \
		echo "release-artifacts-host: Teillauf ohne die vier brew-Plattformen (darwin/linux je amd64/arm64) in der SHA256SUMS — die Formel entfaellt im DEST" >&2; \
	fi
	@echo "release-artifacts-host: OK — $(words $(RELEASE_PLATFORMS)) Binaries + SHA256SUMS in $(DEST)"

# OHNE Prerequisite auf host-bin, und das ist tragend: mit ihm koennte das Ziel den
# Fehlt-Fall, den es prueft, nie melden — der Bau liefe unmittelbar davor. Einzeln
# gefahren misst es wirklich, ob der Traeger da ist. In `gates` steht der Bau als
# eigenes Glied davor, dort gilt also beides: vorhanden UND funktionsfaehig.
span-check: ## `span-emit` vorhanden UND funktionsfaehig (der Fehlt-Fall) — IN gates
	@bash harness/tools/span-check.sh "$(HOST_BIN)"

# Aufgeraeumt wird ausdruecklich, nie nebenbei (ADR-0011 Festlegung 3): ob eine
# andere Sitzung noch laeuft, ist nicht entscheidbar — also raeumt niemand fremden
# Bestand automatisch weg.
span-clean: ## Span-Bestaende entfernen (ausdruecklich, kein Automatismus)
	@rm -rf .harness/state/spans && echo "span-clean: .harness/state/spans entfernt"

# Rechnet die Token-Bilanz je Rolle aus dem Span-Bestand. Bericht, kein Gate.
#
# Der Bericht selbst laeuft auf dem HOST als Unterkommando des Traegers (ADR-0022
# Festlegung 2), nicht mehr im Container ueber einem gemounteten Bestand: es gibt keine
# Bau-Stufe mehr, aus der er laufen koennte. Netzlos ist er dadurch nicht weniger — er
# liest nur den Bestand.
#
# DER PREREQUISITE STARTET EINEN CONTAINER, und zwar immer: `host-bin` baut den Traeger
# im gepinnten Image (ADR-0003 laesst keinen Host-Bau zu). Wer den Bericht ohne
# Container-Start will, ruft `$(HOST_BIN) span-report` direkt — dann gilt der Traeger,
# der liegt, statt eines frisch gebauten. Ohne Bestand nennt der Bericht seinen leeren
# Nenner.
span-report: host-bin ## Token-Bilanz je Rolle aus dem Span-Bestand — NICHT in gates (Bericht, kein Sensor)
	@$(HOST_BIN) span-report

# Misst den Aufschlag je Tool-Call: die Wanduhr-Zeit EINES Traeger-Aufrufs, gegen die
# Schwelle aus ADR-0011 (50 ms im Median). Die Schuld steht als ADR-0022 Folgepflicht 9.
#
# MESSUNG, KEIN GATE — deshalb NICHT in `gates` und in keiner Prerequisite-Kette. Ein
# Latenz-Gate misst auf einem geteilten Runner die Auslastung des Nachbarn mit; es waere
# rot ohne Befund und gruen ohne Deckung.
#
# OHNE Prerequisite auf host-bin, aus demselben Grund wie bei span-check: gemessen wird
# der Traeger, DER LIEGT — der, den der Hook je Tool-Call wirklich ruft —, nicht einer,
# den die Messung sich unmittelbar davor selbst baut. Dazu kommt, dass der
# Vergleichspunkt ein FREMDES Binary ist (der getrennte Emitter, der vor dem
# Zusammenlegen auf einen Einstiegspunkt lief): HOOK_OVERHEAD_CMD traegt deshalb die
# ganze Aufrufzeile, statt sie im Rezept festzuschreiben.
HOOK_OVERHEAD_CMD ?= $(HOST_BIN) span-emit

hook-overhead: ## Aufschlag je Tool-Call messen (Median, ADR-0011-Schwelle) — NICHT in gates (Messung, kein Sensor)
	@bash harness/tools/hook-overhead.sh $(HOOK_OVERHEAD_CMD)

# Beobachtet von aussen und meldet, waehrend Subagenten laufen. NICHT in gates:
# es laeuft als Dauerschleife ohne Exit-Code-Urteil ueber einen Repo-Zustand,
# sondern als Melder fuer den Menschen bzw. Agenten, der Subagenten startet. Es
# kann nichts abbrechen — Grenze und Ausgabeform stehen im Skriptkopf.
agent-watch: ## Speicher-Melder waehrend Subagenten laufen (WARN=<GB> ABORT=<GB> INTERVAL=<s>, Default 10/16/5) — NICHT in gates
	@bash harness/tools/agent-watch.sh $(WARN) $(ABORT) $(INTERVAL)

# Bewegt einen Slice-Plan zwischen den Lifecycle-Verzeichnissen und zieht seine
# Verweise nach — Antwort auf BEO-003 · seit slice-144. NICHT in gates: es
# bewegt, es prueft nicht (LH-QA-01); der Beleg ist `make docs-check` VOR und
# NACH demselben Move. Die Logik liegt in harness/tools/, damit shell-lint sie
# deckt und test/slice-mv.bats sie ohne ein Repo zu bewegen pruefen kann.
slice-mv: ## Lifecycle-Wechsel eines Slice inkl. Verweise (SLICE=<slice-NNN> TO=<open|next|in-progress|done>) — NICHT in gates
	@bash harness/tools/slice-mv.sh "$(SLICE)" "$(TO)"

# Schritt 4 der Wellen-Closure: die Zeitdokumente einer geschlossenen Welle
# wandern ins Archiv, an ihrer Stelle bleiben Stubs. NICHT in gates: es
# archiviert, es prueft nicht (LH-QA-01); der Beleg ist `make docs-check` VOR
# und NACH demselben Lauf.
#
# Der Traeger ist das Produkt-Binaer, die Operation sein Unterkommando
# (ADR-0033 Festlegung 1); die Logik liegt in internal/archive und ist damit von
# `make test` und `make lint` gedeckt. Das Zip kommt aus der Standardbibliothek —
# ein eigenes gepinntes Bild braucht dieses Ziel nicht.
#
# MIT Prerequisite auf host-bin, anders als span-check und hook-overhead: die
# zwei MESSEN den Traeger, der liegt; dieses Ziel BENUTZT ihn. Ein Aufruf gegen
# ein veraltetes Bild archivierte nach einer Regel, die der Baum nicht mehr
# fuehrt.
#
# KOPPLUNG an .gitignore: host-bin legt den Traeger unter .harness/state/ ab, und
# das Unterkommando zaehlt untrackte Eintraege als "Baum nicht sauber". Beides
# vertraegt sich nur, solange der Ablageort ignoriert ist —
# `git check-ignore -v .harness/state/bin/ai-harness-init` nennt die Zeile, die das
# traegt. Verengt jemand sie, bricht jeder Lauf hier an der eigenen
# Sauberkeits-Sperre ab, und kein Gate zeigt den Zusammenhang.
# KENNUNG=<K> haengt eine Kennung an beide Commits (ADR-0090 Festlegung 1); fuer
# WAVE=altbestand ist ADR-0041 voreingestellt, die hier aufloest und der Grund des
# Laufs ist (ADR-0090 Festlegung 2). Das emittierte Fragment traegt keine Voreinstellung.
ARCHIV_KENNUNG = $(or $(KENNUNG),$(if $(filter altbestand,$(WAVE)),ADR-0041))
archive-welle: host-bin ## Zeitdokumente einer geschlossenen Welle archivieren (WAVE=<wave-id> [KENNUNG=<K>]) — NICHT in gates
	@$(HOST_BIN) archive-welle $(if $(ARCHIV_KENNUNG),--kennung "$(ARCHIV_KENNUNG)") "$(WAVE)"

# Holt den Traeger per Fetch aus dem gepinnten Release (ADR-0058):
# sha256 je Asset VOR der Ablage verifiziert, Abweichung bricht ab, ohne den Traeger
# zu legen. SEIT slice-binraire-ziehen-ohne-docker docker-los am Host (ADR-0109: die
# Dogfood-Laeufer fahren host-native): curl + HTTPS + sha256sum am Host, dieselbe
# Pin-Kopplung (Tag-Pin + sechs Digest-Pins vs SHA256SUMS) und derselbe Ablageort.
# KEIN Gate und KEIN Prerequisite — der Fehlt-Fall der Konsumenten ("Exit 0, nennt
# das Fehlende, schreibt nichts") wird nicht angetastet; der Fetch ist der
# ausdrueckliche Weg aus dem Zustand, den sie benennen (ADR-0058 Festlegung 3 und 5).
# Braucht Netz an genau diesem Aufruf. DER PIN-ZUGANG ist docker-los Pflichtweg;
# der Transport im gepinnten Bild bleibt opt-in (traeger-fetch-image).
traeger-fetch: ## Träger aus dem gepinnten Release nachholen (docker-los per Host-curl, braucht Netz) — NICHT in gates
	@bash harness/tools/traeger-fetch-host.sh

# OPT-IN-Fassung des Traeger-Fetch (ADR-0109: der Weg bleibt, nicht gestrichen
# — er prueft den Image-Vertrag statt der Inventar-Umgebung), mit dem gepinnten
# Transport-Bild und derselben Pin-Kopplung (Transport: harness/tools/traeger-fetch.sh).
traeger-fetch-image: ## Träger aus dem gepinnten Release nachholen (opt-in, Transport im gepinnten Bild, braucht Netz) — NICHT in gates
	@bash harness/tools/traeger-fetch.sh

# Zieht das d-check-Binary docker-los aus dem digest-gepinnten OCI-Image
# (slice-binraire-ziehen-ohne-docker, LH-QA-02/LH-QA-03): anonymer OCI-Pull nach
# dem DCHECK_DIGEST-Pin aus d-check.mk — SELBE Pin-Stelle wie der Image-Weg
# (`docker run …@sha256:` referenziert dieselbe Summe); Kette Index↔Manifest↔Layer
# je Blob-Digest geprueft, fail-closed vor der Ablage, Zuordnung und Grenze im
# Skriptkopf von harness/tools/dcheck-fetch.sh. Ablageort: gitignoriertes
# .harness/state/bin/d-check (die d-check-Zeile des Inventars sieht den PATH UND
# diese Ablage). Der gepinnte Image-Weg der Rezepte bleibt opt-in (d-check.mk).
# Braucht Netz an genau diesem Aufruf. KEIN Gate, KEIN Prerequisite.
dcheck-fetch: ## d-check-Binary nach .harness/state/bin/ ziehen (docker-los per OCI-Digest, braucht Netz) — NICHT in gates
	@DCHECK_IMAGE="$(DCHECK_IMAGE)" DCHECK_DIGEST="$(DCHECK_DIGEST)" bash harness/tools/dcheck-fetch.sh

# Zieht die a-check-Binary docker-los aus dem digest-gepinnten OCI-Image
# (slice-full-smoke-gates-echt-gruen, ADR-0109/LH-QA-02): anonymer OCI-Pull nach dem
# A_CHECK_DIGEST-Pin oben — SELBE Pin-Stelle wie der Image-Weg der Arch-Gate-Rezepte
# (A_CHECK_IMAGE); Kette Index↔Manifest↔Layer je Blob-Digest geprueft, fail-closed
# vor der Ablage; Skriptkopf (harness/tools/acheck-fetch.sh) traegt Zuordnung und
# Grenze. Ablageort: gitignoriertes .harness/state/bin/a-check — die Carrier-Ablage
# der modul-scoped Arch-Gate-Rezepte (emittiert) und der hexslice-Bootstraps
# (full-smoke, A_CHECK_CARRIER). Der gepinnte Image-Weg bleibt der Rueffall der
# Rezept-Auswahl. Braucht Netz an genau diesem Aufruf. KEIN Gate, KEIN Prerequisite.
acheck-fetch: ## a-check-Binary nach .harness/state/bin/ ziehen (docker-los per OCI-Digest, braucht Netz) — NICHT in gates
	@A_CHECK_IMAGE="$(A_CHECK_IMAGE)" A_CHECK_DIGEST="$(A_CHECK_DIGEST)" bash harness/tools/acheck-fetch.sh

# Runner-Setup der CI-Jobs (ci.yml, mutate.yml, mutate-branch.yml; ADR-0109, MR-014):
# die Pflicht-Werkzeuge des Inventars an deren Soll stellen — exakt-Werkzeuge (go,
# golangci-lint) nach ${RUNNER_TEMP:-/tmp}/ai-harness-ci/bin (der Step im Workflow haengt den PREFIX an
# $GITHUB_PATH), Anwesenheits-Werkzeuge je Besorgung: bats/shellcheck über apt,
# actionlint über brew (das Ubuntu-Repo trägt das Paket nicht). Das
# Skript liest den Soll-Wert je Werkzeug aus dem Inventar (EINE Quelle; pinsync hält
# die abgeleitete Zeile gegen die Pin-Stellen) — kein Soll-Wert steht im Workflow oder
# im Skript literal. Der d-check-Carrier trägt make dcheck-fetch, nicht dieses Rezept.
# Braucht Netz an den Install-Zweigen und Runner-Sudo; zu dem lokal gemessenen Bestand-Zweig
# sagt der Skriptkopf. KEIN Gate und KEIN Prerequisite. Sensor: test/ci-runner-ohne-docker.bats.
ci-runner-setup: ## Runner-Werkzeuge je Inventar-Soll installieren (braucht Netz an den Install-Zweigen, Runner-Sudo) — CI-Setup, NICHT in gates
	@bash harness/tools/ci-runner-setup.sh

# Wartet begrenzt, bis das gepinnte Release (TRAEGER_TAG) SHA256SUMS und das
# Linux-amd64-Asset fuehrt; der ci-Job full-smoke faehrt es vor make full-smoke.
# KEIN Gate und KEIN Prerequisite: ueber die Abrufbarkeit endet es immer mit Exit 0,
# das Urteil faellt in full-smoke (ADR-0058 Festlegung 2). Grenze und Abstand per
# TRAEGER_WARTEN_GRENZE / TRAEGER_WARTEN_INTERVALL (Sekunden, Default 900/30).
# Braucht Netz an genau diesem Aufruf; Transport im Bild von traeger-fetch.
release-warten: ## Begrenzt warten, bis das gepinnte Release abrufbar ist (braucht Netz, urteilt nicht) — NICHT in gates
	@bash harness/tools/release-warten.sh

# Haelt die sechs TRAEGER_SHA256_*-Pins dieses Makefile gegen die SHA256SUMS des
# veroeffentlichten Releases (LH-QA-02, ADR-0058, ADR-0059): Pin gegen Publikation, nicht
# Bau gegen Bau. Exit des Skripts: 0 gleich, 1 ein Pin weicht ab (die Meldung nennt die
# Plattform), 2 nicht ausfuehrbar (Asset nicht abrufbar, Eintrag oder Pin fehlt); make
# selbst endet bei jedem Fehlschlag mit 2. Die Klasse des Skripts steht in der letzten
# stderr-Zeile DES SKRIPTS "traeger-pins-check: Exit <N>" (bei Exit 0 fehlt sie; bei
# make <ziel> aus dem Wurzelverzeichnis ist sie die vorletzte Zeile der Ausgabe, GNU Make
# schreibt danach seine eigene Meldung). Nicht zugesagt ist sie bei einem Signal und bei
# nicht beschreibbarer stderr. Braucht Netz an genau diesem Aufruf, Transport im Bild
# von traeger-fetch. KEIN Gate und in keiner Prerequisite-Kette. Tag und die sechs Pins
# reisen als exportierte Variablen; TAG=<tag> waehlt einen anderen Tag als TRAEGER_TAG.
traeger-pins-check: ## Traeger-Pins gegen die SHA256SUMS des Tags halten (TAG=<tag>, Default TRAEGER_TAG, braucht Netz, Transport im gepinnten Bild) — NICHT in gates
	@bash harness/tools/traeger-pins-check.sh

# Haelt die Formel am Kopf des Default-Branch des Tap byte-genau gegen das Asset des
# Tags (ADR-0064 Festlegung 1 und 2): Exit 0 gleich oder Vorab-Tag, 1 Formel-Unterschied,
# 2 nicht ausfuehrbar — der Exit des Skripts; make selbst endet bei jedem Fehlschlag
# mit 2. Die Klasse des Skripts steht in der letzten stderr-Zeile DES SKRIPTS
# "tap-check: Exit <N>" (bei Exit 0 fehlt sie) und ist der Vertrag; die Meldung von make
# nennt sie ebenfalls als Ziffer, ihr Wortlaut haengt an der Locale und sie ist keiner.
# Bei make <ziel> aus dem Wurzelverzeichnis ist die Zeile des Skripts die vorletzte der
# Ausgabe, unter make -C und unter einem umschliessenden make folgen weitere Zeilen.
# Nicht zugesagt ist die Zeile bei einem Signal, bei nicht beschreibbarer stderr und bei
# fehlendem oder unbekanntem Modus (ADR-0066); bei einem Signal fehlt auch die Klasse: der
# Prozess-Exit ist 128 plus die Signalnummer, wenn das Signal das Skript im Direktaufruf oder
# make selbst trifft, und 2, wenn es das Skript unter make trifft; keine der drei Klassen.
# Bei nicht beschreibbarer stderr ist auch die Klasse nicht zugesagt: ein Formel-Unterschied
# kann als Klasse 2 enden. Lesend, Transport im gepinnten Bild;
# braucht Netz an genau diesem Aufruf. KEIN Gate und in keiner Prerequisite-Kette.
# Der Tag reist als Umgebungsvariable TAG (make exportiert Kommandozeilen-Variablen),
# das Rezept nennt ihn nicht.
tap-check: ## Tap-Formel gegen das Asset des Tags halten (TAG=<tag>, braucht Netz, Transport im gepinnten Bild) — NICHT in gates
	@bash harness/tools/tap-nachzug.sh check

# Zieht die Formel des Tags ins Tap nach (ADR-0064 Festlegung 1 und 3): schreibt die Bytes
# des veroeffentlichten Assets, nur vorwaerts und idempotent, und kontrolliert danach.
# SCHREIBEND: braucht TAP_TOKEN in der Umgebung des Aufrufers; ohne ihn endet der Lauf mit
# Exit 2 vor jedem Netz-Zugriff. Exit des Skripts: 0 gleich oder nachgezogen (oder
# Vorab-Tag), 1 Formel-Unterschied in der Nachkontrolle, 2 nicht ausfuehrbar (Vorwaerts-Schutz,
# Ablehnung und "Ausgang ungewiss" eingeschlossen); make selbst endet bei jedem Fehlschlag
# mit 2 (ADR-0066 Festlegung 1). Die Klasse des Skripts steht in der letzten stderr-Zeile
# DES SKRIPTS "tap-sync: Exit <N>" (bei Exit 0 fehlt sie); bei make <ziel> aus dem
# Wurzelverzeichnis ist sie die vorletzte Zeile der Ausgabe. Nicht zugesagt ist die Zeile bei
# einem Signal (dort fehlt auch die Klasse), bei nicht beschreibbarer stderr und bei
# fehlendem oder unbekanntem Modus (ADR-0066). Braucht Netz an genau diesem Aufruf,
# Transport im gepinnten Bild. KEIN Gate und in keiner Prerequisite-Kette.
# Tag und Token reisen als Umgebungsvariablen (make exportiert Kommandozeilen-Variablen);
# das Rezept nennt keines von beiden.
tap-nachzug: ## Formel des Tags ins Tap nachziehen (TAG=<tag>, TAP_TOKEN in der Umgebung, braucht Netz, Transport im gepinnten Bild) — NICHT in gates
	@bash harness/tools/tap-nachzug.sh sync

# Legt den vendored Baum DIESES Repos (.harness/baseline/$(BASELINE_TAG)/) aus
# dem VERIFIZIERTEN Release-Asset an, statt ihn von Hand aus einem fremden
# Arbeitsbaum zu kopieren — der Traeger fuer harness/conventions.md §Adoptierte
# Konventions-Quellen: „Asset -> vendored Baum haelt nichts". NICHT in gates:
# es stellt her, es prueft nicht (LH-QA-01); der Beleg ist `make baseline-verify`
# NACH demselben Lauf.
#
# Die Faehigkeit liegt vollstaendig in internal/fetch.Baseline (LH-FA-09) und
# hat ausserhalb der Tests zwei Aufrufer: den Init-Pfad fuer Zielrepos und
# dieses Ziel, fuer den eigenen Baum; die Logik ist von `make test` und
# `make lint` gedeckt. KONVERGENT (ADR-0007): ein vorhandenes <tag>-Verzeichnis,
# das GENAU dem uebergebenen Tag entspricht, wird ersetzt, kein zweites legt
# sich daneben (MR-007 Setzung 4). Liegt statt dessen ein ANDERER Tag da (ein
# Tag-Bump), bricht der Lauf VOR jedem Zugriff ab, statt das zweite
# Verzeichnis zu erzeugen — dieses Ziel vendort nur den uebergebenen Tag neu,
# einen Tag-Wechsel zieht es nicht nach.
#
# Tag und sha256 kommen als ARGUMENTE aus den KANONISCHEN Makefile-Variablen
# BASELINE_TAG/BASELINE_ZIP_SHA256 — kein zweiter, eingebetteter Wert. Weicht
# der aus dem Asset berechnete sha256 vom uebergebenen ab, bricht der Lauf VOR
# jedem Schreibzugriff ab (SHA256Mismatch in internal/fetch), ein bestehender
# Baum bleibt unveraendert.
#
# MIT Prerequisite auf host-bin, aus demselben Grund wie bei archive-welle:
# dieses Ziel BENUTZT den Traeger, es misst ihn nicht.
vendor-baseline: host-bin ## Eigenen vendored Baum aus dem verifizierten Release-Asset anlegen — NICHT in gates
	@$(HOST_BIN) vendor-baseline "$(BASELINE_TAG)" "$(BASELINE_ZIP_SHA256)"

# Tool-/Versions-Check der Umgebungs-Zusage (MR-098, ADR-0109): feststellend an
# harness/tools/environment-inventory.txt, docker-los am Host (LH-QA-02/LH-QA-03).
# Erster Check der Kante: ein Rot hier ist ein Umgebungs-Befund und endet dem Lauf,
# bevor ein Gate gegen fehlendes Werkzeug falsch faerbt. Der je-Check-Key (ADR-0108)
# entsteht nicht für ihn: der Satzerzeuger traegt seine Tafel-Menge nicht — ein Kanten-
# Check ohne zeigbare Tafel-Zeile faehrt voll (ADR-0108 Festlegung 1, fail-closed).
# Vertrag: spec/spezifikation.md SPEC-099 · seit slice-environment-check-fuehrt-die-gates
environment-check: ## Umgebungs-Befund je Werkzeug: Inventar-Soll docker-los feststellen — IN gates (LH-QA-02, LH-QA-03)
	@bash harness/tools/environment-check.sh

# Doku-Gate docker-los (ADR-0109): das fetched d-check-Binary (make
# dcheck-fetch — seine Digest-Kette gegen den DCHECK_DIGEST-Pin aus d-check.mk
# traegt die Zuordnung Binary↔Pin) an derselben .d-check.yml. KEINE zweite
# Flags-Definition hier: das Befund-Gate traegt im Fragment keine --enable/
# --disable-Flags, der Lauf liest die Konfiguration wie der Image-Weg; der
# Transport ist der einzige Wechsel (gepinntes Image → fetched Binary), die
# Module-Menge ist dieselbe. Der Fragment-Weg `docs-check` (d-check.mk,
# tool-generiert, MR-010) bleibt als opt-in stehen — nicht umbenannt und nicht
# abgeleitet, damit keine zweite Fassung des tool-generierten Fragments
# entsteht.
docs-check-host: ## Doku-Referenzen pruefen docker-los (fetched d-check, make dcheck-fetch) — IN gates; Image-Weg `docs-check` bleibt opt-in (d-check.mk)
	"$(DCHECK_CARRIER)"

# ORDNUNGSKANTE: die Checks hängen AN record-gates, sie stehen nicht daneben. `make`
# baut ein Ziel, dessen Voraussetzung gefallen ist, auch unter `-k` nicht — über einem
# roten Check entsteht damit kein Nachweis, während `-k` weiterhin JEDES rote Ziel
# meldet. Wächter: test/gate-nachweis-kante.bats.
#
# Die Reihenfolge der Voraussetzungen ist tragend: environment-check als ERSTER — die
# Umgebungs-Zusage ist die Bedingung des Laufs (MR-098, siehe Target-Kommentar oben) —
# und baseline-verify als ZWEITER: steht die vendored Baseline nicht, ist jede Aussage
# der Folge-Gates ueber sie wertlos — warum der zweite Platz sie traegt, sagt Zusage 5
# im Kopf des Wächters. Serielles `make` baut sie in dieser Reihenfolge
# ab; `-j` tut es nicht. Bewacht sind beide Hälften dieser Liste — ihr Bestand und ihr
# erster Eintrag — in derselben bats-Datei: wer hier einen Check einträgt oder streicht,
# trägt ihn dort mit.
#
# GRENZE — was die Kante nicht nimmt, in zwei Klassen: ein gefallener Check gilt make
# als GELUNGEN — `make -i`, `MAKEFLAGS=i` aus der Umgebung, eine `.IGNORE:`-Zeile, ein
# `-` im Rezept-Präfix eines Checks — oder der Check läuft GAR NICHT: `make -o <check>`,
# `make -W <check>`. Nicht in diesen zwei Klassen, sondern an der Reihenfolgen-Zusage
# oben: `make -j`. Jeder dieser Wege ist einzeln an einem synthetischen Makefile
# derselben Kantenform gemessen; Kommando und Ausgabe stehen im Kopf des Wächters —
# Hälfte (a) die Wege über den Aufruf, Hälfte (b) die zwei, die ohne Flag auskommen.
# Dass es keinen weiteren Weg gibt, steht hier NICHT: die Menge ist nicht gemessen, und
# `make` kennt mehr Schalter als diese Liste.
# Hälfte (b) misst vier Schreibweisen; ob eine von ihnen in den unten genannten Dateien
# steht, messen diese zwei Kommandos. Welche Dateien `make` liest, messen sie nicht —
# in einer eingebundenen Datei wirken beide Wege gleich. Auf genau jene vier sind ihre
# Muster eingestellt — über jede weitere Schreibweise desselben Weges sagen sie nichts:
#   `sed -n '/^ *\.IGNORE/p' Makefile d-check.mk | wc -l` -> 0
#   `sed -n '/^\t[@+-]*-/p' Makefile d-check.mk | wc -l` -> 0
# FORM SEIT ADR-0099. Bis zum Fast-Pfad war `make record-gates` mit `make gates`
# deckungsgleich (`diff <(make -n gates) <(make -n record-gates)` war leer). Seither ist
# `gates` der Einsprung mit Skip (Wrapper harness/tools/gates-fast.sh) und nicht mehr
# deckungsgleich mit `record-gates`; gemessen:
#   make -n gates | tail -1          # -> bash harness/tools/gates-fast.sh
#   make -n record-gates | tail -1   # -> bash harness/tools/record-gates.sh
# SEIT ADR-0108 (Tier 2): dieses Rezept schreibt NEBEN den zwei Gesamt-Dateien je Check
# der Kante seinen je-Check-Key (harness/tools/gates-keys.sh, EINE Definition je
# Tafel-Menge des Plans, drei Leser — Schreiber, Fast-Pfad, Stop-Hook); der Fast-Pfad
# SKIPpt über dem vollständig gedeckten je-Check-Satz und fährt bei Teildrift genau die
# gedrifteten Checks, deren Stempel der Wrapper je Check nach dem grünen Exit schreibt.
# Die zwei Gesamt-Dateien bleiben Schreiber, Format und Leser unverändert
# (ADR-0083 Festlegung 3); ein Record-only-Commit (allein .harness/stamp/mutate/)
# rotiert keinen Key und keine der zwei. Was der SKIP über den je-Check-Deckungen
# hinaus nicht deckt, nennt jede SKIP-Meldung (benannter Rest: Docker-Cache-Zustand,
# Host-Werkzeuge); `GATES_FORCE=1` erzwingt den vollen Lauf. Wächter:
# test/gate-nachweis-kante.bats (die Verdrahtungs-Zusagen an der Wrapper-Form gezogen),
# test/gates-fastpfad.bats und test/gates-keys.bats.
record-gates: environment-check baseline-verify docs-check-host lint build test shell-lint ci-lint comment-claims register-ausgang mutate-greift host-bin span-check ## Checks + Gate-Nachweis (Working-Tree-Hash für den Stop-Hook)
	@bash harness/tools/record-gates.sh

gates: ## alle aktuell lauffähigen Gates + Nachweis — Fast-Pfad Tier 2 (ADR-0108): SKIP über dem vollständig gedeckten je-Check-Satz, bei Teildrift genau die gedrifteten Checks, sonst voller Lauf
	@bash harness/tools/gates-fast.sh
