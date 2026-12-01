#!/usr/bin/env bats
# ci-runner-ohne-docker.bats — Wächter an der Workflow-Form der CI-Jobs ohne
# Docker-Daemon (slice-ci-runner-ohne-docker; ADR-0109, MR-014).
#
# HERMETISCH: kein Docker, kein Netz. Gelesen wird der Workflow-Text der realen
# Dateien (kein Fixture-Doppel); die Job-Blöcke löst awk über die 2-Spalten-Einrückung
# der Jobköpfe auf. Die CI-Form-Doku ist im
# slice-doku-nachzug-ohne-docker (Sensors-Tabellen); dieser Wächter trägt die Form.
#
# ROT-GEGENPROBEN (AGENTS.md §3.6), je Form der benannte Grund — je Fall wurde der
# Griff an der REALEN Quelle gefahren und der rot gesehene Lauf über den Bestand
# gefahren (Protokoll im Bericht des Slices):
#   - Fällt die Vorlauf-Kette in ci.yml/mutate.yml/mutate-branch.yml (der
#     ci-runner-setup-Step entfernt der hinter das make-Gang geschoben), färbt der
#     Fall "vorlaufskette" rot.
#   - Fällt die Carrier-Preposition (dcheck-fetch), färbt der Fall "carrier" rot.
#   - Fällt die Daemon-Freiheit (ein docker run/build-Step in einem der drei
#     Workflows), färbt der Fall "daemonfrei" rot.
#   - Fällt "eine Quelle" (ein Soll-Wert literal im Workflow oder Skript), färbt
#     der Fall "einequelle" rot.
#   - Fällt der bats-Fassungs-Zug im Skript (die Fassungs-Stelle BATS_CORE_VER
#     verliert sich oder der brew-Zug kehrt für bats zurück — er schweigt bei
#     Fehlschlag und trägt die Fassung nicht), färbt der Fall "bats-fassungszug"
#     rot · seit slice-mutations-vorlauf-split-v1.
#   - Fällt die Umstellung des Tag-Workflows am Host-Bau (release.yml verliert
#     seinen release-artifacts-host-Aufruf oder sein ci-runner-setup), färbt der
#     Fall "releasegrenze" rot (ADR-0115 Festlegung 1).
#   - Fällt die JVM-Mindestform im java-Zug (default-jdk-headless statt
#     openjdk-21-jdk-headless, das 21-bin-Verzeichnis verliert den Vor-Zug am
#     PATH oder die fail-closed-Prüfform), färbt der Fall "jvm21" rot.
#
# GRENZE jvm21: die Fälle lesen den Skript-Text (das Skript kennt keinen
# hermetischen Ausführ-Zug über apt und sudo). Die Wirkung am Runner — der PATH
# trägt JDK 21 vor dem JDK-17-Vorbestand, `java -version` liest die Mindestform —
# trägt der reale CI-Lauf (full-smoke, die Java-Stufen), nicht dieser Fall.
#
# GRENZE: die Prüfung liest die Form (Zeilenpositionen der make-Aufrufe in den
# Job-Körpern), nicht die YAML-Semantik — ein Job-Kopf, der die 2-Spalten-Einrückung
# verlässt, verliert hier seine Zuordnung; ein verlorenes make-Gang färbt die
# "vorlaufskette"-Fälle rot, der bloße Einrückungs-Wechsel selbst nicht. Das Skript
# ci-runner-setup.sh prüft der Fall "einequelle-skript" textuell, nicht seine
# Install-Zweige (Netz/Sudo — Grenze im Skriptkopf).

setup() {
	bats_require_minimum_version 1.5.0
	REPO="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
	WF="$REPO/.github/workflows"
}

# _job_reihenfolge <datei> <muster> [<job>] — für jeden (bzw. den benannten) Job,
# der den make-Aufruf des Musters trägt: 1) er trägt `make ci-runner-setup` VOR dem
# Aufruf, 2) er trägt `make dcheck-fetch` VOR dem Aufruf. Der Muster-Match trägt die
# Wort-Grenze und die make-Flags (mutate-branch SCHRITT=shard ist
# `make --no-print-directory mutate-branch …`); Kommentarzeilen sind abgestreift —
# sie nennen make-Aufrufe, ohne sie zu fahren.
_job_reihenfolge() {
	local datei="$1" muster="$2" filter="${3:-}" fehler=""
	fehler="$(awk -v re="make[ \t](-{1,2}[^ \t]+[ \t]+)*$muster([^A-Za-z0-9_-]|$)" -v filter="$filter" '
		{
			sub(/#.*/, "")
			if ($0 ~ /^[a-zA-Z_][a-zA-Z0-9_-]*$/) next
			if ($0 ~ /^[ \t][ \t][a-z][a-zA-Z0-9_-]*:[ \t]*$/) { job = $1; sub(/:.*/, "", job) }
			if ($0 ~ /make[ \t]ci-runner-setup/ && !(job in setup)) setup[job] = NR
			if ($0 ~ /make[ \t]dcheck-fetch/ && !(job in carrier)) carrier[job] = NR
			if ($0 ~ re && !(job in gang)) gang[job] = NR
		}
		END {
			fehl = 0
			for (j in gang) {
				if (filter != "" && j != filter) continue
				if (!(j in setup)) { print "Job " j ": kein ci-runner-setup"; fehl = 1 }
				else if (setup[j] > gang[j]) { print "Job " j ": ci-runner-setup (Zeile " setup[j] ") nach dem Gang (Zeile " gang[j] ")"; fehl = 1 }
				if (!(j in carrier)) { print "Job " j ": kein dcheck-fetch"; fehl = 1 }
				else if (carrier[j] > gang[j]) { print "Job " j ": dcheck-fetch (Zeile " carrier[j] ") nach dem Gang (Zeile " gang[j] ")"; fehl = 1 }
			}
			gelaufen = 0
			for (j in gang) {
				if (filter != "" && j != filter) continue
				gelaufen++
			}
			if (gelaufen < 1) { print "kein Job trägt den Gang — das Muster verliert sich"; fehl = 1 }
			exit fehl
		}' "$datei")"
	[ -z "$fehler" ]
}

# _kein_docker <datei> — der kommentar-bereinigte Workflowtext trägt keinen
# docker-Verwaltungsauf (run/build/create/commit/pull/push) in einem run-Körper.
_kein_docker() {
	local datei="$1" treffer=""
	treffer="$(sed 's/#.*//' "$datei" | grep -nE '[ \t]docker (run|build|create|commit|pull|push)\b' || true)"
	[ -z "$treffer" ] || { echo "$treffer" >&2; return 1; }
}

@test "ci.yml: gates-, smoke- und full-smoke-Jobs tragen die Vorlauf-Kette vor dem Gang" {
	_job_reihenfolge "$WF/ci.yml" gates gates
	_job_reihenfolge "$WF/ci.yml" smoke smoke
	_job_reihenfolge "$WF/ci.yml" full-smoke "full-smoke"
}

@test "mutate.yml: der Job trägt die Vorlauf-Kette vor dem Lauf" {
	_job_reihenfolge "$WF/mutate.yml" mutate mutate
}

@test "mutate-branch.yml: der shard-Job trägt die Vorlauf-Kette vor dem Fall-Lauf" {
	_job_reihenfolge "$WF/mutate-branch.yml" mutate-branch shard
}

@test "die drei Workflows tragen keinen Docker-Aufruf in einem run-Körper" {
	_kein_docker "$WF/ci.yml"
	_kein_docker "$WF/mutate.yml"
	_kein_docker "$WF/mutate-branch.yml"
}

@test "mutate-branch.yml: der shard-Step trägt den Carrier-Pfad aus der Umgebung" {
	grep -q 'DCHECK_CARRIER' "$WF/mutate-branch.yml"
	grep -q '/.harness/state/bin/d-check' "$WF/mutate-branch.yml"
}

# _kein_soll_literal <datei…> — die Eigenschaft hinter der "eine Quelle"-Zusage:
# die Soll-Spalte kommt AUS DEM INVENTAR, also trägt der Funktions-Text der Ziele
# keine Versions-Nennung der exakt-Werkzeuge — je Zeile der realen Inventar-Datei
# gelesen (Werkzeug-Menge kommt aus ihr), nicht die heutigen Pin-Werte literal im
# Wächter (F-1: auch ein künftiger Pin-Wert fällt unter dieselbe Bindung).
# Gelesen wird der kommentar-bereinigte Text: ein Kommentar nennt einen Wert,
# ohne ihn zu fahren (die Action-Pin-Zeilen `# v5.1.0` sind Nennungen, kein Soll).
_kein_soll_literal() {
	local datei werkzeug pruef rest treffer muster
	for datei in "$@"; do
		while IFS='|' read -r werkzeug pruef _ _ rest; do
			case "$werkzeug" in '#'*) continue ;; esac
			[ "$pruef" = "exakt" ] || continue
			muster="$(soll_anker "$werkzeug")"
			treffer="$(sed 's/#.*//' "$datei" | grep -nE -- "$muster" || true)"
			[ -z "$treffer" ] || { echo "$datei: $werkzeug (Soll aus Inventar) — $treffer" >&2; return 1; }
		done < "$REPO/harness/tools/environment-inventory.txt"
	done
}

# soll_anker <werkzeug> — die Musterform, an der eine Soll-Nennung des Werkzeugs im
# Funktions-Text erkennbar ist: die Versions-Stelle an dessen Namen (env-Form,
# Setup-Step-Form, Download-URL-Form). Ein noch unbekanntes exakt-Werkzeug fällt
# unter die generische Namens-Anker-Form — die Werkzeug-MENGE kommt aus dem
# Inventar, der Anker aus dem Werkzeug-Namen, kein Literal eines Pin-Werts.
soll_anker() {
	case "$1" in
		go) printf '%s' 'go-version[ \t]*:[ \t]*[0-9]|GO_VERSION[ \t]*[=:][ \t]*["'"'"']?[Vv]?[0-9]|go[0-9]+(\.[0-9]+)+|go\.dev/dl/go[0-9]|go[ \t]+version[ \t]*["'"'"']?[0-9]' ;;
		golangci-lint | golangci) printf '%s' 'GOLANGCI_LINT_VERSION[ \t]*[=:][ \t]*["'"'"']?[Vv]?[0-9]|golangci.*[Vv]?[0-9]+\.[0-9]+' ;;
		*) printf '%s' "$1"'.*["'"'"']?[Vv]?[0-9]+\.[0-9]+' ;;
	esac
}

@test "kein Inventar-Soll-Wert steht literal in den drei Workflows" {
	_kein_soll_literal "$WF/ci.yml" "$WF/mutate.yml" "$WF/mutate-branch.yml"
}

# _bats_fassungszug — drei Anker, je grep -c an der Zielzahl gelesen:
# die Fassungs-Stelle trägt den Skript einmal (drei-Teil-Form), der
# install.sh-Tarball-Zug trägt ihn einmal, und keine brew-Zeile trägt bats
# mehr (der brew-Zug schweigt bei Fehlschlag — die Meldungs-Ablage der alten
# Form). Gelesen wird der kommentar-bereinigte Text: ein Kommentar nennt die
# Fassungs-Stelle, ohne sie zu fahren.
_bats_fassungszug() {
	local skript treffer
	skript="$REPO/harness/tools/ci-runner-setup.sh"
	treffer="$(sed 's/#.*//' "$skript" | grep -cE '^BATS_CORE_VER=[0-9]+\.[0-9]+\.[0-9]+$' || true)"
	[ "$treffer" = "1" ] || { echo "die Fassungs-Stelle BATS_CORE_VER (einmal, drei-Teil-Form) — $treffer" >&2; return 1; }
	treffer="$(sed 's/#.*//' "$skript" | grep -cE 'install\.sh' || true)"
	[ "$treffer" = "1" ] || { echo "der install.sh-Tarball-Zug — $treffer" >&2; return 1; }
	treffer="$(sed 's/#.*//' "$skript" | grep -cE 'brew[^b]*bats|bats[^b]*brew' || true)"
	[ "$treffer" = "0" ] || { echo "brew trägt bats wieder — $treffer" >&2; return 1; }
}

@test "das Setup-Skript liest das Inventar und trägt kein Inventar-Soll-Wert literal" {
	grep -q 'environment-inventory.txt' "$REPO/harness/tools/ci-runner-setup.sh" \
		|| { echo "Skript liest das Inventar nicht" >&2; return 1; }
	_kein_soll_literal "$REPO/harness/tools/ci-runner-setup.sh"
}

@test "der Tag-Workflow baut host-nativ am Runner-Setup (ADR-0115 Festlegung 1)" {
	sed 's/#.*//' "$WF/release.yml" | grep -q 'make release-artifacts-host' \
		|| { echo "release.yml verliert den release-artifacts-host-Aufruf" >&2; return 1; }
	treffer="$(sed 's/#.*//' "$WF/release.yml" | grep -c 'ci-runner-setup' || true)"
	[ "$treffer" -ge 1 ] || { echo "release.yml faehrt kein ci-runner-setup" >&2; return 1; }
}

@test "das Setup-Skript trägt den bats-Fassungs-Zug (Tarball nach BATS_CORE_VER, brew schweigt nicht) · slice-mutations-vorlauf-split-v1" {
	_bats_fassungszug
}

@test "ci-runner-setup.sh: der java-Zug trägt die JVM-Mindestform 21 und nennt openjdk-21-jdk-headless (Form jvm21)" {
	local skript="$REPO/harness/tools/ci-runner-setup.sh" code
	code="$(sed 's/#.*//' "$skript")"
	grep -q 'JVM_SOLL=21' <<<"$code" \
		|| { echo "keine JVM-Mindestform 21" >&2; return 1; }
	grep -q '"openjdk-\${JVM_SOLL}-jdk-headless"' <<<"$code" \
		|| { echo "der Install nennt nicht openjdk-21-jdk-headless" >&2; return 1; }
	if grep -nq 'default-jdk-headless' <<<"$code"; then
		grep -n 'default-jdk-headless' <<<"$code" >&2
		echo "der Install trägt default-jdk-headless (folgt dem JDK-17-Vorbestand, statt ihn zu heben)" >&2
		return 1
	fi
}

@test "ci-runner-setup.sh: das 21-bin-Verzeichnis setzt sich vorn am PATH, die Prüfform fällt fail-closed (Form jvm21)" {
	local skript="$REPO/harness/tools/ci-runner-setup.sh" code
	code="$(sed 's/#.*//' "$skript")"
	grep -q '"\$jvm21_bin" >> "\$GITHUB_PATH"' <<<"$code" \
		|| { echo "das 21-bin-Verzeichnis reist nicht an \$GITHUB_PATH" >&2; return 1; }
	grep -q 'PATH="\$jvm21_bin:\$PATH"' <<<"$code" \
		|| { echo "das 21-bin-Verzeichnis trägt den Vor-Zug nicht an den PATH dieses Laufs" >&2; return 1; }
	grep -q 'java -version' <<<"$code" \
		|| { echo "die Prüfform liest kein java -version" >&2; return 1; }
	grep -q -- '-lt "\$JVM_SOLL"' <<<"$code" \
		|| { echo "die Prüfform misst nicht gegen die Mindestform" >&2; return 1; }
	grep -q 'traegt nach dem Install keine JVM' <<<"$code" \
		|| { echo "kein fail-closed-Abbruch, wenn der Install kein JVM der Mindestform trägt" >&2; return 1; }
}

@test "mutate.yml: die Zuteilung liest je bestellten Fall seinen Anlagen-Kopf und schliesst den Carveout laut aus" {
  # Carveout ausnahme22 (Carveout-ADR je Auftraggeber-Beschluss 2026-12-01,
  # Festlegung 1): die Night-Zuteilung filtert je bestellten Fall seine
  # Anlagen-Kopf-Zeile `# carveout: ausnahme22` laut aus; ein fremder
  # Carveout-Wert bricht je Form (MR-017 — verkleinert je benannter Ausnahme,
  # nie still). Die Wache liest die Zeilenformen am realen Workflow-Text:
  # die Lesung-Stelle (Kopf-Pfad), die laut-Meldung je Ausschluss, die
  # ABBRUCH-Klasse je fremdem Wert und den Treibel-freien Träger (je Anlage,
  # nicht je Treibel-Code).
  grep -qF 'CARVEOUT_AUSNAHME' .github/workflows/mutate.yml
  grep -qF 's/^# carveout: //p' .github/workflows/mutate.yml
  grep -qF 'unbekannter Carveout-Wert' .github/workflows/mutate.yml
  grep -qF 'je Night-Kasse ausgeschlossen' .github/workflows/mutate.yml
  grep -qF '"$CARVEOUT_AUSNAHME") removed=$((removed+1))' .github/workflows/mutate.yml
}
