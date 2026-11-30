#!/usr/bin/env bats
# mutate-keys.bats — Wächter des Satzerzeugers der je-Fall-Rot-Stempel-Schlüssel
# (harness/tools/mutate-keys.sh, ADR-0116 Festlegungen 2/4), des Schreiber-Zugs
# (harness/tools/mutate.sh --stamp-keys, Festlegung 3) und der Selektions-Eingabe
# des Nacht-Konsums (Festlegung 4) samt gitignore-Ausnahme (Festlegung 5).
#
# HERMETISCH: Satzerzeuger und Konsum lösen die Wurzel über `--wurzel` auf; die
# Fixtures tragen die Fall-Anlagen, die Mengen-Dateien und (für --stamp-keys und
# `konsum`) die kopierten Werkzeuge unter demselben Wurzelpfad. Ein Konsum-Fixture
# braucht eine Makefile-Stelle mit einer `record-gates:`-Zeile — gates-keys.sh
# liest die Kante dort — und die je-Check-Keys unter `.harness/state/`; ihr
# Frisch-Wert rechnet dasselbe gates-keys.sh über dem Fixture (dieselbe Lesung
# wie der Konsum selbst, kein zweiter Maßstab).
#
# GITIGNORE-FORM (ADR-0116 Festlegung 5): gemessen `git check-ignore` in einem
# tmp-Repo über der REAL committeten .gitignore (ci-stempel-committed.bats-Form —
# die reale Quelle; das tmp-Repo trägt nur die Verdrahtung dazu). Der opt-in
# Lauf im gepinnten bats-Image führt kein git und deckt diesen Fall nicht —
# Grenze des opt-in Wegs.
#
# ROT FARBENDE MUTATIONEN (AGENTS.md §3.6, die Anlage je Fall misst die sed-Muster
# gegen den Quell-Bestand, MR-071; Anker am Commit, MR-090):
#   - der Satzerzeuger rechnet die Key-Klasse in die eigene Menge →
#     test/mutations/853-mutate-keys-menge-stempelausschluss.sh (Anlagen-Ausschluss);
#   - der Schreiber entzieht aus BEFUND nicht → 854-stamp-keys-befund-entzug;
#   - der Konsum liest eine falsche fall-Zeile und skippt →
#     850-mutate-konsum-unformal-stempel-still-weg;
#   - der Konsum skippt narrow_sensor → 851-mutate-konsum-narrow-sensor-skip;
#   - die gitignore-Ausnahme fällt still weg → 852-mutate-rot-key-gitignore-ausnahme;
#   - der Schreiber schreibt die narrow_sensor-Derivation statt des Literals →
#     858-stamp-keys-narrow-feld-literal;
#   - die Prüf-Klassen-Bindung liest fest den test-Key →
#     859-mutate-keys-klasse-je-check-key;
#   - die full-smoke-Klasse liest fest fahrend → 860-mutate-keys-full-smoke-griff-skip;
#   - die fail-closed-Kante der zwei Klassen-Skripte schweigt →
#     861-mutate-keys-klassen-fail-closed;
#   - der Paar-Bruch an der verify-Hälfte fällt still weg → 862-mutate-keys-verify-paar-bruch;
#   - die Kopf-, Fortschritts- und Summen-Zeile bricht an der unlesbaren Zeile laut,
#     statt zu skippen → 877-stamp-keys-kopf-zeilen-skippen;
#   - die Worker-Exzert-Zeile bricht an der unlesbaren Zeile laut, statt zu skippen →
#     878-stamp-keys-exzert-zeile-skippt;
#   - die Treiber-BEFUND-Zeile liest als Fall-Urteil → 879-stamp-keys-treiber-befund-skippt;
#   - die Zeit-Tabelle des Lauf-Endes bricht an der unlesbaren Zeile laut →
#     880-stamp-keys-zeit-tabelle-skippt;
#   - die Betroffen-Fortsetzung des Host-Baum-Abbruchs bricht laut →
#     881-stamp-keys-betroffen-fortsetzung-skippt;
#   - die Vorabzug-Fortsetzung des Carrier-Befunds bricht laut →
#     882-stamp-keys-vorabzug-fortsetzung-skippt.

setup() {
	REPO="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
	SATZ="$REPO/harness/tools/mutate-keys.sh"
	MUT="$REPO/harness/tools/mutate.sh"
	GATEKEYS="$REPO/harness/tools/gates-keys.sh"
}

# fall_anlegen <root> <stamm> <files> <expect> <verify> — leere verify liest als
# kein `# verify:` (die narrow_sensor-Anlage).
fall_anlegen() {
	local root="$1" stamm="$2" files="$3" expect="$4" verify="$5"
	{
		printf '#!/usr/bin/env bash\n'
		printf '# files: %s\n' "$files"
		printf '# expect: %s\n' "$expect"
		[ -n "$verify" ] && printf '# verify: %s\n' "$verify"
		printf 'set -euo pipefail\nexit 0\n'
	} >"$root/test/mutations/$stamm.sh"
}

# fall_fixture — ein Fall 7-ziel (verify test-bats) und seine zwei Mengen-Dateien
fall_fixture() {
	FIXTUR="$(mktemp -d)"
	mkdir -p "$FIXTUR/test/mutations" "$FIXTUR/internal" "$FIXTUR/harness/tools"
	cp "$SATZ" "$FIXTUR/harness/tools/mutate-keys.sh"
	printf 'quell eins\n' >"$FIXTUR/internal/quell.go"
	printf 'quell zwei\n' >"$FIXTUR/internal/zwei.go"
	fall_anlegen "$FIXTUR" 7-ziel 'internal/quell.go internal/zwei.go' 'ziel_erwartet' 'test-bats'
}

# konsum_fixture — Stempel- und je-Check-Key-Klasse samt Makefile-Stelle
konsum_fixture() {
	local stamm files expect verify
	FIXTUR="$(mktemp -d)"
	mkdir -p "$FIXTUR/test/mutations" "$FIXTUR/internal" "$FIXTUR/harness/tools" "$FIXTUR/.harness/state"
	cp "$SATZ" "$GATEKEYS" "$REPO/harness/tools/full-smoke-skip.sh" "$REPO/harness/tools/full-smoke-varianten.sh" "$FIXTUR/harness/tools/"
	printf 'record-gates: test ci-lint shell-lint\n' >"$FIXTUR/Makefile"
	printf 'quell\n' >"$FIXTUR/internal/quell.go"
}

# frisch_key <root> <check> — die Frisch-Rechnung des je-Check-Keys (dieselbe
# Lesung wie der Konsum) und die Ablage desselben Werts
checkkey_legen() {
	local frisch
	frisch="$(bash "$GATEKEYS" --wurzel "$1" key "$2")"
	printf '%s\n' "$frisch" >"$1/.harness/state/gates-passed-$2.key"
}

# stempel_legen <root> <stamm> <waechter> [drift] — ein formaler Stempel, mit
# drift ein gedrifteter pruefgegenstand
stempel_legen() {
	local frisch
	mkdir -p "$1/.harness/state"
	frisch="$(bash "$SATZ" --wurzel "$1" hash "$2")"
	if [ "${4:-}" = "drift" ]; then
		frisch="${frisch:0:40}"000000000000000000000000
	fi
	printf 'fall %s\nwaechter %s\npruefgegenstand %s\n' "$2" "$3" "$frisch" >"$1/.harness/state/mutate-rot-$2.key"
}

# --- Satzerzeuger (ADR-0116 Festlegung 2) -----------------------------------

@test "menge: die Fall-Menge ist die '# files:'-Anlage samt der Fall-Datei selbst, C-sortiert" {
	local root out
	root="$(mktemp -d)"
	mkdir -p "$root/test/mutations" "$root/internal" "$root/harness/tools"
	cp "$SATZ" "$root/harness/tools/mutate-keys.sh"
	printf 'q\n' >"$root/internal/zwei.go"
	printf 'q\n' >"$root/internal/quell_v1.go"
	fall_anlegen "$root" 7-ziel 'internal/zwei.go internal/quell_v1.go' 'e' 'test-bats'
	run bash "$SATZ" --wurzel "$root" menge 7-ziel
	[ "$status" -eq 0 ]
	# die Fall-Datei selbst liest unter ihrem Pfad, die Anlagen-Eintraege je Pfad
	out="$(printf '%s\n' "$output")"
	# drei Zeilen: test/mutations/7-ziel.sh, internal/quell_v1.go, internal/zwei.go
	[ "$(grep -c . <<<"$out")" -eq 3 ]
	grep -qF 'test/mutations/7-ziel.sh' <<<"$out"
	grep -qF 'internal/zwei.go' <<<"$out"
	rm -rf "$root"
}

@test "hash: 64 hex, deterministisch über zwei Läufe" {
	fall_fixture
	local h1 h2
	h1="$(bash "$SATZ" --wurzel "$FIXTUR" hash 7-ziel)"
	h2="$(bash "$SATZ" --wurzel "$FIXTUR" hash 7-ziel)"
	[ "$(wc -c <<<"$h1")" -eq 65 ]
	[ "$h1" = "$h2" ]
	rm -rf "$FIXTUR"
}

@test "hash: ein Inhalt-Edit innerhalb der Menge dreht ihn, einer außerhalb nicht" {
	fall_fixture
	local vorher
	vorher="$(bash "$SATZ" --wurzel "$FIXTUR" hash 7-ziel)"
	printf 'quell eins geaendert\n' >"$FIXTUR/internal/quell.go"
	[ "$(bash "$SATZ" --wurzel "$FIXTUR" hash 7-ziel)" != "$vorher" ]
	local nachher
	nachher="$(bash "$SATZ" --wurzel "$FIXTUR" hash 7-ziel)"
	printf 'ausserhalb\n' >"$FIXTUR/internal/sonst.go"
	printf 'ausserhalb geaendert\n' >"$FIXTUR/internal/sonst.go"
	[ "$(bash "$SATZ" --wurzel "$FIXTUR" hash 7-ziel)" = "$nachher" ]
	rm -rf "$FIXTUR"
}

@test "hash: ein Fall-Edit dreht den eigenen Hash — die Selbst-Bindung liegt in der Menge" {
	fall_fixture
	local vorher
	vorher="$(bash "$SATZ" --wurzel "$FIXTUR" hash 7-ziel)"
	printf '# ein Kommentar\n' >>"$FIXTUR/test/mutations/7-ziel.sh"
	[ "$(bash "$SATZ" --wurzel "$FIXTUR" hash 7-ziel)" != "$vorher" ]
	rm -rf "$FIXTUR"
}

@test "Boundary: die Key-Klasse steht in keiner Fall-Menge — MENGE_AUSSCHLUESS" {
	fall_fixture
	mkdir -p "$FIXTUR/.harness/state"
	: >"$FIXTUR/.harness/state/mutate-rot-8-anlage.key"
	fall_anlegen "$FIXTUR" 8-anlage '.harness/state/mutate-rot-8-anlage.key' 'e' 'test-bats'
	run bash "$SATZ" --wurzel "$FIXTUR" menge 8-anlage
	[ "$status" -eq 0 ]
	# die if-Behauptung statt der `!`-Pipeline: die schaltet set -e im Test
	# selbst ab (bash-Errexit-Ausnahme) und liet als stille Gruen-Fassung
	if grep -qF '.harness/state/mutate-rot-8-anlage.key' <<<"$output"; then
		return 1
	fi
	grep -qF 'test/mutations/8-anlage.sh' <<<"$output"
	rm -rf "$FIXTUR"
}

@test "Anlage ohne '# files:' bricht fail-closed" {
	fall_fixture
	fall_anlegen "$FIXTUR" 9-leer '' 'e' 'test-bats'
	run bash "$SATZ" --wurzel "$FIXTUR" hash 9-leer
	[ "$status" -ne 0 ]
	grep -qF "traegt kein '# files:'" <<<"$output"
	[ ! -e "$FIXTUR/.harness/state" ]
	rm -rf "$FIXTUR"
}

@test "ein '# files:'-Eintrag, der keine reale Datei löst, bricht fail-closed" {
	fall_fixture
	fall_anlegen "$FIXTUR" 9-fehlt 'internal/nicht_da.go' 'e' 'test-bats'
	run bash "$SATZ" --wurzel "$FIXTUR" hash 9-fehlt
	[ "$status" -ne 0 ]
	grep -qF 'loest gegen die Wurzel nicht auf' <<<"$output"
	rm -rf "$FIXTUR"
}

@test "unbekannte oder mehrdeutige Fall-Kennung bricht mit der Fundliste" {
	fall_fixture
	fall_anlegen "$FIXTUR" 100-vier 'internal/quell.go' 'e' 'test-bats'
	fall_anlegen "$FIXTUR" 200-vier 'internal/quell.go' 'e' 'test-bats'
	run bash "$SATZ" --wurzel "$FIXTUR" hash 999-nix
	[ "$status" -ne 0 ]
	grep -qF 'kein Treffer (unbekannt)' <<<"$output"
	run bash "$SATZ" --wurzel "$FIXTUR" hash vier
	[ "$status" -ne 0 ]
	grep -qF 'mehrd' <<<"$output"
	grep -qF '100-vier' <<<"$output"
	grep -qF '200-vier' <<<"$output"
	rm -rf "$FIXTUR"
}

# --- Schreiber-Zug (harness/tools/mutate.sh --stamp-keys, ADR-0116 Festlegung 3)

stamp_fixture() {
	fall_fixture
	printf 'mutate: ok      %-42s -> test-bats rot\n' '7-ziel' >"$FIXTUR/result.txt"
}

stamp_run() {
	run env -u MUTATE_CASES MUTATE_FORCE=1 bash "$MUT" --stamp-keys "$1/result.txt" --wurzel "$1"
}

@test "stamp-keys: aus ok schreibt es den Key, aus BEFUND entzieht er ihn" {
	stamp_fixture
	stamp_run "$FIXTUR"
	[ "$status" -eq 0 ]
	local key="$FIXTUR/.harness/state/mutate-rot-7-ziel.key"
	[ -f "$key" ]
	grep -qF 'fall 7-ziel' "$key"
	grep -qF 'waechter test-bats' "$key"
	local frisch
	frisch="$(bash "$SATZ" --wurzel "$FIXTUR" hash 7-ziel)"
	grep -qF "pruefgegenstand $frisch" "$key"
	# Entziehen: derselbe Fall als BEFUND traegt den Zug
	printf 'mutate: BEFUND  %-42s rot, aber falscher Grund\n' '7-ziel' >"$FIXTUR/result.txt"
	stamp_run "$FIXTUR"
	[ "$status" -eq 0 ]
	[ ! -f "$key" ]
	rm -rf "$FIXTUR"
}

@test "stamp-keys: der Teillauf (MUTATE_CASES) schreibt und entzieht nie" {
	stamp_fixture
	stempel_legen "$FIXTUR" 7-ziel test-bats	# Bestand, der stehen bleiben muss
	run env MUTATE_CASES=7-ziel MUTATE_FORCE=1 bash "$MUT" --stamp-keys "$FIXTUR/result.txt" --wurzel "$FIXTUR"
	[ "$status" -ne 0 ]
	grep -qF 'Teillauf schreibt und entzieht nie' <<<"$output"
	[ -f "$FIXTUR/.harness/state/mutate-rot-7-ziel.key" ]
	rm -rf "$FIXTUR"
}

@test "stamp-keys: ohne MUTATE_FORCE bricht er" {
	stamp_fixture
	run env -u MUTATE_CASES -u MUTATE_FORCE bash "$MUT" --stamp-keys "$FIXTUR/result.txt" --wurzel "$FIXTUR"
	[ "$status" -ne 0 ]
	grep -qF 'nur der Vollauf' <<<"$output"
	[ ! -e "$FIXTUR/.harness/state" ]
	rm -rf "$FIXTUR"
}

@test "stamp-keys: fehlendes, leeres oder unlesbares Result-File bricht ohne den Bestand anzutasten" {
	stamp_fixture
	stempel_legen "$FIXTUR" 7-ziel test-bats
	run env -u MUTATE_CASES MUTATE_FORCE=1 bash "$MUT" --stamp-keys "$FIXTUR/nicht_da.txt" --wurzel "$FIXTUR"
	[ "$status" -ne 0 ]
	[ -f "$FIXTUR/.harness/state/mutate-rot-7-ziel.key" ]
	: >"$FIXTUR/result.txt"
	run env -u MUTATE_CASES MUTATE_FORCE=1 bash "$MUT" --stamp-keys "$FIXTUR/result.txt" --wurzel "$FIXTUR"
	[ "$status" -ne 0 ]
	grep -qF 'Result-File ist leer' <<<"$output"
	[ -f "$FIXTUR/.harness/state/mutate-rot-7-ziel.key" ]
	printf 'eine Zeile von keiner bekannten Form\n' >"$FIXTUR/result.txt"
	run env -u MUTATE_CASES MUTATE_FORCE=1 bash "$MUT" --stamp-keys "$FIXTUR/result.txt" --wurzel "$FIXTUR"
	[ "$status" -ne 0 ]
	grep -qF 'unlesbare Result-File-Zeile' <<<"$output"
	[ -f "$FIXTUR/.harness/state/mutate-rot-7-ziel.key" ]
	rm -rf "$FIXTUR"
}

@test "stamp-keys: eine BEFUND-Zeile, die keinen Fall loest, bricht — unvollstaendiger Lauf stempelt nicht" {
	stamp_fixture
	printf 'mutate: BEFUND  %-42s ohne Ergebnis geblieben: 7-ziel\n' 'vollstaendigkeit' >"$FIXTUR/result.txt"
	run env -u MUTATE_CASES MUTATE_FORCE=1 bash "$MUT" --stamp-keys "$FIXTUR/result.txt" --wurzel "$FIXTUR"
	[ "$status" -ne 0 ]
	grep -qF 'traegt keine Fall-Urteil-Zeile' <<<"$output"
	[ ! -e "$FIXTUR/.harness/state" ]
	rm -rf "$FIXTUR"
}

@test "stamp-keys: Kopf-, Fortschritts- und Summen-Zeilen des Vollaufs skippen — der Parser liest nur Fall-Urteil-Zeilen" {
	stamp_fixture
	fall_anlegen "$FIXTUR" 8-mehr 'internal/quell.go' 'e' 'test-bats'
	# die Formen des echten Host-Vollaufs: Fortschritt, serielle Spur, Summen und die
	# CI-Kopf-Zeilen zwischen den Fall-Urteil-Zeilen — keine liest als Fall-Urteil,
	# alle faellen ohne den Kopf-Zweig in den else-Zweig und brechen dort laut
	# ('unlesbare Result-File-Zeile: mutate: …')
	printf 'mutate: serielle Spur fuer: test-go test-bats — ihr Plan besteht nicht nur aus docker-Aufrufen.\nmutate: 2 isolierte Kopie(n) — der Host-Baum wird NICHT veraendert.\nmutate: Basis-Zug einmal vor dem Fork (Kopie 1) — test-go test-bats, keine Mutation.\nmutate: Gruen-Vorlauf make test-bats (muss VOR der ersten Mutation gruen sein)\nmutate: 2 Faelle auf 4 Worker, dynamisch aus einer gemeinsamen Warteschlange.\nmutate-ergebnis: Fall-Urteil-Zeilen je Shard\ngepruefter Commit: 0e558f80\nmutate: ok      %-42s -> test-bats rot\nmutate-ergebnis: Zwischen-Kopf je Shard\nmutate: ok      %-42s -> test-bats rot\nmutate: 2 ok, 0 Befund(e)\nmutate: Pruefgegenstand 8858f4f3dedc59c3a326fc34d0af7d921b7fea4d2a3bfb30c759a8160a72ad6d\nmutate: TEILLAUF 2 von 861 — kein Beleg.\nmutate: ok-Faelle: 7-ziel 8-mehr\n' '7-ziel' '8-mehr' >"$FIXTUR/result.txt"
	stamp_run "$FIXTUR"
	[ "$status" -eq 0 ]
	[ -f "$FIXTUR/.harness/state/mutate-rot-7-ziel.key" ]
	[ -f "$FIXTUR/.harness/state/mutate-rot-8-mehr.key" ]
	rm -rf "$FIXTUR"
}

@test "stamp-keys: die eingerueckte Worker-Exzert-Zeile skippt — sie traegt ihr Urteil nur im Protokoll" {
	stamp_fixture
	# die Exzert-Form des echten Vollaufs (sed -e 's/^/    | /' ueber dem
	# Worker-Protokoll): dieselbe Urteil-Zeile EINGERUECKT — die eingerueckte Form
	# liest als Fall-Urteil nicht (${re_host} ist an '^' verankert); ohne den
	# Exzert-Zweig bricht der Zug an der unlesbaren Zeile laut
	printf 'mutate: --- Worker 1 ---\n    | mutate: ABBRUCH — make test-bats ist in der isolierten Kopie ohne Mutation rot.\n    | mutate: ok      %-42s -> test-bats rot\nmutate: ok      %-42s -> test-bats rot\n' '7-ziel' '7-ziel' >"$FIXTUR/result.txt"
	stamp_run "$FIXTUR"
	[ "$status" -eq 0 ]
	[ -f "$FIXTUR/.harness/state/mutate-rot-7-ziel.key" ]
	rm -rf "$FIXTUR"
}

@test "stamp-keys: eine Treiber-BEFUND-Zeile mit einem Namen des Treibers skippt — kein Zug und kein Bruch" {
	stamp_fixture
	# die Treiber-Befund-Zeilen des echten Vollaufs tragen die aeussere Form
	# 'mutate: BEFUND <name> ...' mit Namen, die kein Fall traegt — gelesen waeren
	# sie Fall-Urteile ohne loesbaren Namen
	printf 'mutate: BEFUND  %-42s Worker kehrte mit Status 1 zurueck — sein Anteil an der Fall-Menge ist unvollstaendig\nmutate: BEFUND  %-42s seit 900 s hat kein Worker einen Fall gezogen — der Lauf steht.\nmutate: BEFUND  %-42s eine Mutations-Zieldatei im HOST-Baum hat sich geaendert.\nmutate: BEFUND  %-42s 1 von 2 Fall-Dateien haben ein Ergebnis — der Lauf ist unvollstaendig\nmutate: BEFUND  %-42s 1 von 2 Fall-Dateien tragen eine Dauer — eine Bilanz ueber einer Teilmenge\nmutate: ok      %-42s -> test-bats rot\n' 'worker-1' 'zeitschranke' 'host-baum' 'vollstaendigkeit' 'zeit-bilanz' '7-ziel' >"$FIXTUR/result.txt"
	stamp_run "$FIXTUR"
	[ "$status" -eq 0 ]
	[ -f "$FIXTUR/.harness/state/mutate-rot-7-ziel.key" ]
	# die fail-closed-Grenze DARUNTER bleibt: eine Urteils-Zeile mit einem
	# Fall-Namen, den test/mutations/ nicht kennt, bricht laut — unlesbar
	printf 'mutate: BEFUND  %-42s rot, aber falscher Grund\n' '999-fremd' >"$FIXTUR/result.txt"
	run env -u MUTATE_CASES MUTATE_FORCE=1 bash "$MUT" --stamp-keys "$FIXTUR/result.txt" --wurzel "$FIXTUR"
	[ "$status" -ne 0 ]
	grep -qF "loest nicht gegen test/mutations/ auf" <<<"$output"
	[ -f "$FIXTUR/.harness/state/mutate-rot-7-ziel.key" ]
	rm -rf "$FIXTUR"
}

@test "stamp-keys: die Zeit-Tabelle des Lauf-Endes skippt — je Sensor, je Fall und die Gruen-Vorlauf-Zeilen" {
	stamp_fixture
	# die report_times-Formen des echten Host-Laufs: die Sensor-Zeilen ('  test-bats '
	# … n=1 … summe=…'), die je-Fall-Zeilen mit Dauer ('  10.59 s  7-ziel …') und die
	# Gruen-Vorlauf-Bilanz ('  1 <modus> <s>', tab-getrennt) — ohne den
	# Zeit-Tabelle-Zweig bricht der Zug an der unlesbaren Zeile laut
	printf 'mutate: Zeit je Sensor ueber 1 von 1 Fall-Dateien (Summe / Anteil / Mittel / laengster Fall, Sekunden):\n  test-bats    n=1    summe=     10.6 anteil=100.0%% mittel= 10.59 max=  10.59 (7-ziel)\nmutate: Zeit je Fall, absteigend (alle 1):\n     10.59 s  %-42s test-bats\n  1\ttest-bats\t3.5\nmutate: ok      %-42s -> test-bats rot\n' '7-ziel' '7-ziel' >"$FIXTUR/result.txt"
	stamp_run "$FIXTUR"
	[ "$status" -eq 0 ]
	[ -f "$FIXTUR/.harness/state/mutate-rot-7-ziel.key" ]
	rm -rf "$FIXTUR"
}

@test "stamp-keys: die Betroffen-Fortsetzung des Host-Baum-Abbruchs skippt — kein Fall-Urteil" {
	stamp_fixture
	# die zweispacige Fortsetzung der Host-Baum-Abbruch-Meldung im Log mit 2>&1
	# ('  Betroffen: <dateien>') — kein Fall-Urteil; ohne ihren Zweig bricht der
	# Zug an der unlesbaren Zeile laut
	printf 'mutate: ABBRUCH — der Host-Baum ist betroffen; Folgefaelle wuerden ihn weiter mutieren.\n  Betroffen: internal/quell.go\nmutate: ok      %-42s -> test-bats rot\n' '7-ziel' >"$FIXTUR/result.txt"
	stamp_run "$FIXTUR"
	[ "$status" -eq 0 ]
	[ -f "$FIXTUR/.harness/state/mutate-rot-7-ziel.key" ]
	rm -rf "$FIXTUR"
}

@test "stamp-keys: die Vorabzug-Fortsetzung des Carrier-Befunds skippt — kein Fall-Urteil" {
	stamp_fixture
	# die zweispacige Fortsetzung des Carrier-Vorabzugs im Log mit 2>&1 ('  Der
	# Vorabzug bricht vor …') — kein Fall-Urteil; ohne ihren Zweig bricht der Zug
	# an der unlesbaren Zeile laut
	printf 'mutate: ABBRUCH — Umgebungs-Befund: Carrier d-check fehlt.\n  Der Vorabzug bricht vor Beleg-Lesung, Beleg-Entwertung, Isolationskopie und Basis-Vorlauf.\nmutate: ok      %-42s -> test-bats rot\n' '7-ziel' >"$FIXTUR/result.txt"
	stamp_run "$FIXTUR"
	[ "$status" -eq 0 ]
	[ -f "$FIXTUR/.harness/state/mutate-rot-7-ziel.key" ]
	rm -rf "$FIXTUR"
}

@test "stamp-keys: ein Fall ohne '# verify:' traegt waechter narrow_sensor (ADR-0116 Festlegung 1)" {
	stamp_fixture
	fall_anlegen "$FIXTUR" 8-narrow 'internal/quell.go' 'narrow_erwartet' ''
	printf 'mutate: ok      %-42s -> test-bats rot\nmutate: ok      %-42s -> test-bats rot\n' '7-ziel' '8-narrow' >"$FIXTUR/result.txt"
	stamp_run "$FIXTUR"
	[ "$status" -eq 0 ]
	# das Feld des Schreibers liest dasselbe wie das Feld des Konsums (mutate-keys.sh
	# menge_fall): '# verify:'-Wert, sonst das Literal narrow_sensor
	grep -qF 'waechter narrow_sensor' "$FIXTUR/.harness/state/mutate-rot-8-narrow.key"
	# ein Fall mit '# verify:' traegt seinen Modus unverändert
	grep -qF 'waechter test-bats' "$FIXTUR/.harness/state/mutate-rot-7-ziel.key"
	rm -rf "$FIXTUR"
}

@test "stamp-keys: doppelte Bestimmung und ein Satzerzeuger-Bruch faellen ohne den Bestand anzutasten" {
	stamp_fixture
	printf 'mutate: ok      %-42s -> test-bats rot\nmutate: ok      %-42s -> test-bats rot\n' '7-ziel' '7-ziel' >"$FIXTUR/result.txt"
	run env -u MUTATE_CASES MUTATE_FORCE=1 bash "$MUT" --stamp-keys "$FIXTUR/result.txt" --wurzel "$FIXTUR"
	[ "$status" -ne 0 ]
	grep -qF 'doppelte Bestimmung' <<<"$output"
	[ ! -e "$FIXTUR/.harness/state" ]
	fall_anlegen "$FIXTUR" 10-bruch 'internal/nicht_da.go' 'e' 'test-bats'
	printf 'mutate: ok      %-42s -> test-bats rot\n' '10-bruch' >"$FIXTUR/result.txt"
	run env -u MUTATE_CASES MUTATE_FORCE=1 bash "$MUT" --stamp-keys "$FIXTUR/result.txt" --wurzel "$FIXTUR"
	[ "$status" -ne 0 ]
	[ ! -e "$FIXTUR/.harness/state" ]
	rm -rf "$FIXTUR"
}

# --- Konsum (harness/tools/mutate-keys.sh konsum, ADR-0116 Festlegung 4) -----

konsum_faelle_legen() {
	# 7-ziel (test-bats), 8-anders (falscher Stamm), 9-narrow (kein verify),
	# 11-brauch (smoke-Klasse), 12-voll (full-smoke-Klasse)
	fall_anlegen "$FIXTUR" 7-ziel 'internal/quell.go' 'ziel_erwartet' 'test-bats'
	fall_anlegen "$FIXTUR" 8-anders 'internal/quell.go' 'anders_erwartet' 'test-bats'
	fall_anlegen "$FIXTUR" 9-narrow 'internal/quell.go' 'narrow_erwartet' ''
	fall_anlegen "$FIXTUR" 11-brauch 'internal/quell.go' 'brauch_erwartet' 'smoke'
	fall_anlegen "$FIXTUR" 12-voll 'internal/quell.go' 'voll_erwartet' 'full-smoke'
}

@test "konsum: ein gedeckter Fall skippt — Stempel-Form und je-Check-Key decken" {
	konsum_fixture
	konsum_faelle_legen
	checkkey_legen "$FIXTUR" test
	stempel_legen "$FIXTUR" 7-ziel test-bats
	run bash "$SATZ" --wurzel "$FIXTUR" konsum "7-ziel"
	[ "$status" -eq 0 ]
	[ -z "$output" ]
	# derselbe Fall mit gedriftetem Pruefgegenstand faehrt
	stempel_legen "$FIXTUR" 7-ziel test-bats drift
	run bash "$SATZ" --wurzel "$FIXTUR" konsum "7-ziel"
	[ "$status" -eq 0 ]
	[ "$output" = "7-ziel" ]
	rm -rf "$FIXTUR"
}

@test "konsum: ein fehlender, unformaler oder fremder Stempel faehrt (c-1)" {
	konsum_fixture
	konsum_faelle_legen
	checkkey_legen "$FIXTUR" test
	# fehlend
	run bash "$SATZ" --wurzel "$FIXTUR" konsum "7-ziel"
	[ "$output" = "7-ziel" ]
	# fremdes Feld zwischen den Form-Zeilen
	stempel_legen "$FIXTUR" 7-ziel test-bats
	sed -i '2a variante go' "$FIXTUR/.harness/state/mutate-rot-7-ziel.key"
	run bash "$SATZ" --wurzel "$FIXTUR" konsum "7-ziel"
	[ "$output" = "7-ziel" ]
	# falsche fall-Zeile: die Selbst-Bindung liest den Stamm gegen die Zeile
	stempel_legen "$FIXTUR" 7-ziel test-bats
	sed -i 's/^fall 7-ziel$/fall 8-anders/' "$FIXTUR/.harness/state/mutate-rot-7-ziel.key"
	run bash "$SATZ" --wurzel "$FIXTUR" konsum "7-ziel"
	[ "$output" = "7-ziel" ]
	# falscher waechter-Wert gegen den Modus der Anlage
	stempel_legen "$FIXTUR" 7-ziel test-bats
	sed -i 's/^waechter test-bats$/waechter ci-lint/' "$FIXTUR/.harness/state/mutate-rot-7-ziel.key"
	run bash "$SATZ" --wurzel "$FIXTUR" konsum "7-ziel"
	[ "$output" = "7-ziel" ]
	rm -rf "$FIXTUR"
}

@test "konsum: ein je-Check-Key, der fehlt oder driftet, faehrt den Fall" {
	konsum_fixture
	konsum_faelle_legen
	stempel_legen "$FIXTUR" 7-ziel test-bats
	# der je-Check-Key fehlt — Stempel und Menge sind frisch, die Bindung fehlt
	run bash "$SATZ" --wurzel "$FIXTUR" konsum "7-ziel"
	[ "$output" = "7-ziel" ]
	# er deckt einen anderen Baum: erst rechnen, dann Baum, dann Stempel frisch
	# ueber dem neuen Baum — die Ablage bleibt beim alten, die Bindung faehrt
	checkkey_legen "$FIXTUR" test
	printf 'quell neuer\n' >"$FIXTUR/internal/quell.go"
	stempel_legen "$FIXTUR" 7-ziel test-bats
	run bash "$SATZ" --wurzel "$FIXTUR" konsum "7-ziel"
	[ "$output" = "7-ziel" ]
	rm -rf "$FIXTUR"
}

@test "konsum: ein narrow_sensor-Fall faehrt auch bei deckendem Stempel (c-2)" {
	konsum_fixture
	konsum_faelle_legen
	checkkey_legen "$FIXTUR" test
	stempel_legen "$FIXTUR" 9-narrow narrow_sensor
	run bash "$SATZ" --wurzel "$FIXTUR" konsum "9-narrow"
	[ "$status" -eq 0 ]
	[ "$output" = "9-narrow" ]
	rm -rf "$FIXTUR"
}

@test "konsum: ein Modus ohne baum-abgeleiteten Schlüssel und die full-smoke-Klasse fahren" {
	konsum_fixture
	konsum_faelle_legen
	checkkey_legen "$FIXTUR" test
	# smoke: keine Klasse in der WAECHTER-STUFE
	stempel_legen "$FIXTUR" 11-brauch smoke
	run bash "$SATZ" --wurzel "$FIXTUR" konsum "11-brauch"
	[ "$output" = "11-brauch" ]
	# full-smoke: der je-Variante-Griff entscheidet; ohne Stempel-Satz faehrt er
	stempel_legen "$FIXTUR" 12-voll full-smoke
	run bash "$SATZ" --wurzel "$FIXTUR" konsum "12-voll"
	[ "$output" = "12-voll" ]
	rm -rf "$FIXTUR"
}

@test "konsum: leere Eingabe liest leer, eine unloesbare Kennung faehrt — Exit 0" {
	konsum_fixture
	konsum_faelle_legen
	run bash "$SATZ" --wurzel "$FIXTUR" konsum ""
	[ "$status" -eq 0 ]
	[ -z "$output" ]
	run bash "$SATZ" --wurzel "$FIXTUR" konsum "999-nix"
	[ "$status" -eq 0 ]
	# die Fundliste liest auf stderr mit — der Fall selbst faehrt
	grep -qF '999-nix' <<<"$output"
	rm -rf "$FIXTUR"
}

@test "konsum: die ci-lint- und shell-lint-Klassen skippen über ihren eigenen je-Check-Key" {
	konsum_fixture
	fall_anlegen "$FIXTUR" 13-cilint 'internal/quell.go' 'cilint_erwartet' 'ci-lint'
	fall_anlegen "$FIXTUR" 14-shelint 'internal/quell.go' 'shelint_erwartet' 'shell-lint'
	checkkey_legen "$FIXTUR" ci-lint
	checkkey_legen "$FIXTUR" shell-lint
	stempel_legen "$FIXTUR" 13-cilint ci-lint
	stempel_legen "$FIXTUR" 14-shelint shell-lint
	run bash "$SATZ" --wurzel "$FIXTUR" konsum "13-cilint 14-shelint"
	[ "$status" -eq 0 ]
	[ -z "$output" ]
	# der eigene Key fehlt — die Klasse faehrt, nicht der test-Key der Anlage
	rm "$FIXTUR/.harness/state/gates-passed-ci-lint.key"
	run bash "$SATZ" --wurzel "$FIXTUR" konsum "13-cilint"
	[ "$output" = "13-cilint" ]
	rm -rf "$FIXTUR"
}

# full_smoke_fixture — die sieben Varianten des Griffs samt Vorlagen-Baum und
# committeten mengen-hash-Stempeln: der Griff (full-smoke-skip.sh --entscheide
# über full-smoke-varianten.sh alle) liest SKIP genau über diesem Satz
full_smoke_fixture() {
	local f v h
	konsum_fixture
	mkdir -p "$FIXTUR/cmd" "$FIXTUR/internal/gen" "$FIXTUR/.harness/baseline/v0/kurs"
	printf 'quell\n' >"$FIXTUR/cmd/main.go"
	printf 'quell\n' >"$FIXTUR/internal/x.go"
	for f in gen.go arch.go golang.go cpp.go kotlin.go jvm.go java.go \
		java_hexslice.go python.go python_hexslice.go csharp.go csharp_hexslice.go; do
		printf 'quell %s\n' "$f" >"$FIXTUR/internal/gen/$f"
	done
	for v in sprachlos go cpp kotlin java python csharp; do
		h="$(bash "$FIXTUR/harness/tools/full-smoke-varianten.sh" --wurzel "$FIXTUR" hash "$v")"
		printf 'variante %s\nmengen-hash %s\n' "$v" "$h" >"$FIXTUR/.harness/state/full-smoke-passed-$v.key"
	done
}

@test "konsum: die full-smoke-Klasse skippt über dem deckenden je-Variante-Satz" {
	full_smoke_fixture
	fall_anlegen "$FIXTUR" 12-voll 'internal/quell.go' 'voll_erwartet' 'full-smoke'
	stempel_legen "$FIXTUR" 12-voll full-smoke
	run bash "$SATZ" --wurzel "$FIXTUR" konsum "12-voll"
	[ "$status" -eq 0 ]
	[ -z "$output" ]
	# ein fehlender mengen-hash-Stempel faellt auf den vollen Lauf zurueck
	rm "$FIXTUR/.harness/state/full-smoke-passed-go.key"
	run bash "$SATZ" --wurzel "$FIXTUR" konsum "12-voll"
	[ "$output" = "12-voll" ]
	rm -rf "$FIXTUR"
}

@test "konsum: fehlt eines der zwei Klassen-Skripte, faehrt jede Klasse (fail-closed, MR-017)" {
	konsum_fixture
	konsum_faelle_legen
	checkkey_legen "$FIXTUR" test
	stempel_legen "$FIXTUR" 7-ziel test-bats
	rm "$FIXTUR/harness/tools/gates-keys.sh"
	run bash "$SATZ" --wurzel "$FIXTUR" konsum "7-ziel"
	[ "$status" -eq 0 ]
	grep -qxF '7-ziel' <<<"$output"
	# die Kante liest laut: die Meldung der fehlenden Klasse steht mit
	grep -qF 'jede Klasse faehrt' <<<"$output"
	rm -rf "$FIXTUR"
}

@test "die zweite '# verify:'-Zeile bricht den Satzerzeuger — konsum faehrt den Fall (fail-closed)" {
	fall_fixture
	fall_anlegen "$FIXTUR" 9-doppel 'internal/quell.go' 'e' 'test-bats'
	printf '# verify: test-go\n' >>"$FIXTUR/test/mutations/9-doppel.sh"
	run bash "$SATZ" --wurzel "$FIXTUR" hash 9-doppel
	[ "$status" -ne 0 ]
	grep -qF "mehrfacher '# verify:'" <<<"$output"
	run bash "$SATZ" --wurzel "$FIXTUR" konsum "9-doppel"
	[ "$status" -eq 0 ]
	# fahrend, und der Bruch-Meldung des Satzerzeugers liest der Schritt mit
	grep -qxF '9-doppel' <<<"$output"
	rm -rf "$FIXTUR"
}

# --- gitignore-Ausnahme (ADR-0116 Festlegung 5, c-3) -------------------------

@test "gitignore: die je-Fall-Rot-Stempel-Klasse ist nicht ignoriert, die übrigen state-Klassen sind es (c-3)" {
	local root f
	root="$(mktemp -d)"
	git init -q "$root"
	mkdir -p "$root/.harness/state/bin"
	cp "$REPO/.gitignore" "$root/.gitignore"
	for f in \
		.harness/state/mutate-rot-7-ziel.key \
		.harness/state/gates-passed-lint.key \
		.harness/state/full-smoke-passed-kotlin.key \
		; do
		: >"$root/$f"
		run git -C "$root" check-ignore -q "$f"
		[ "$status" -eq 1 ]
	done
	for f in \
		.harness/state/gates-passed.diffsha \
		.harness/state/gates-passed.head \
		.harness/state/bin/ai-harness-init \
		; do
		: >"$root/$f"
		run git -C "$root" check-ignore -q "$f"
		[ "$status" -eq 0 ]
	done
	rm -rf "$root"
}
