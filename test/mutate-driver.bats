#!/usr/bin/env bats
# mutate-driver.bats — Waechter fuer den Mutations-Treiber selbst.
#
# Warum: `make mutate` bewacht jeden gelisteten Waechter, aber bis slice-026
# NICHT sich selbst — harness/tools/mutate.sh stand in keinem `# files:`-Kopf
# (Review-Befund N-2). Ein Treiber ohne Waechter kann still seine Zaehne
# verlieren, und dann meldet der zweite Quadrant zu AGENTS 3.6 nur noch gruen.
#
# Selbst-Mutation waere der falsche Weg (das Skript liefe waehrend seiner eigenen
# Aenderung). Stattdessen: seine Einheiten hermetisch pruefen — und diese Datei
# ist dann per test/mutations/09 mutierbar wie jeder andere Waechter.

setup() {
  REPO="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
  DRIVER="$REPO/harness/tools/mutate.sh"
  # Die treiber-eigenen Anfrage-Variablen treten in dieser Suite nur, wo ein Fall
  # sie ausdruecklich setzt (run env …, Fall "greift: dieselben Faelle im Bestand
  # greifen"). Ohne diesen Auszug liest greift_main die Umgebungs-Auswahl still ein
  # und die Wrapper-Faelle brechen an ihrer eigenen Fixtur ("MUTATE_CASES nennt
  # einen unbekannten Fall") statt an ihrem Gegenstand — dieselbe Leack-Klasse,
  # deren ADR-0114 Festlegung 2-Form (env-Auszug an jedem inneren make-Zug) die
  # Treiber-Zuege traegt. Grenze: dieser Auszug traegt die Wrapper-Faelle dieser
  # Datei (direkte bats-Aufruf-Klasse); dass die Treiber-Zuege selbst sauber
  # stehen, haelt der Fall ueber dem env-Auszug in test/mutations/, nicht diese
  # Zeile.
  unset MUTATE_CASES MUTATE_FORCE MUTATE_JOBS MUTATE_STALL_SECONDS
}

# failure_form ist die EINZIGE Quelle der erlaubten `# verify:`-Modi. Ein leeres
# Muster waere fatal: `grep -E ''` matcht jede Zeile, Bedingung 4 faellt damit in
# den F-1-Zustand zurueck (rot aus falschem Grund wird als Beleg akzeptiert).
@test "driver: failure_form liefert fuer jeden erlaubten Modus ein NICHT-leeres Muster" {
  local m
  for m in test smoke shell-lint; do
    run bash -c "source '$DRIVER' 2>/dev/null || true; failure_form $m"
    [ -n "$output" ]
  done
}

@test "driver: failure_form lehnt einen unbekannten Modus AB (statt leer zu liefern)" {
  run bash -c "source '$DRIVER' 2>/dev/null || true; failure_form voellig-unbekannt"
  [ "$status" -ne 0 ]
  [ -z "$output" ]
}

# Die Muster duerfen ausschliesslich bei FEHLSCHLAG greifen — sonst ist
# Bedingung 4 wirkungslos. Genau das war F-1: bats druckt Testnamen auch beim
# Bestehen, und das damalige Muster war der blosse Name.
@test "driver: das test-Muster trifft Fehlschlag-Zeilen, NICHT Erfolgs-Zeilen" {
  local form
  form="$(bash -c "source '$DRIVER' 2>/dev/null || true; failure_form test")"
  printf 'ok 21 emittiert: eingelegter SYMLINK\n'      | grep -Eq -- "$form" && return 1
  printf 'not ok 21 emittiert: eingelegter SYMLINK\n'  | grep -Eq -- "$form"
  printf -- '--- FAIL: TestIrgendwas (0.00s)\n'        | grep -Eq -- "$form"
}

# EPIPE-Regression (Bedingung 4): `grep -E | grep -qF` bricht unter pipefail,
# sobald `grep -qF` beim ERSTEN Treffer aussteigt, waehrend `grep -E` noch
# weitere zur Form passende Zeilen schreiben will — SIGPIPE liefert dann den
# Nicht-Null-Exit der Pipe, obwohl der Treffer real da war. Das Log hier traegt
# absichtlich genug Fehlschlag-Zeilen, um die Pipe-Kapazitaet zu ueberschreiten
# (sonst schreibt `grep -E` fertig, bevor `grep -qF` schliesst, und die Rennlage
# bleibt aus).
@test "driver: form_matched findet den Treffer, auch wenn das Log VIELE passende Zeilen traegt" {
  local form='--- FAIL:' expect='TestCommandProgramSkipsNavigationSegments' out
  out="$(mktemp)"
  {
    printf -- '--- FAIL: TestCommandProgramSkipsNavigationSegments/erster (0.00s)\n'
    printf -- '--- FAIL: TestAndererFall/subtest (0.00s)\n%.0s' {1..20000}
  } >"$out"
  run bash -c "source '$DRIVER' 2>/dev/null || true; form_matched '$form' '$out' '$expect'"
  rm -f "$out"
  [ "$status" -eq 0 ]
}

# Semantik-Erhalt: ein Log OHNE Treffer der Fehlschlag-Form bleibt "faellt
# nicht" — die Haertung darf das nicht in ein falsches Gruen kippen.
@test "driver: form_matched meldet KEINEN Treffer bei einem Log OHNE Fehlschlag-Form" {
  local form='--- FAIL:' expect='TestIrgendwas' out
  out="$(mktemp)"
  printf 'ok 1 alles gut\n' >"$out"
  run bash -c "source '$DRIVER' 2>/dev/null || true; form_matched '$form' '$out' '$expect'"
  rm -f "$out"
  [ "$status" -ne 0 ]
}

# --- Isolation (slice-047) ----------------------------------------------------
# Die Kern-Zusage des Treibers ist seit slice-047: "ein Lauf veraendert den
# Host-Baum nicht". Sie haengt an zwei Eigenschaften, die hier hermetisch (ohne
# Docker, ohne echten Mutations-Lauf) geprueft werden.

# Die Isolation MUSS ausserhalb des Repos liegen. Ein Verzeichnis UNTER dem Repo
# laege ungetrackt im Working Tree und verschoebe den MR-003-Stop-Hook-Hash — der
# Hook feuerte dann bei jedem Lauf (die slice-044-Worktree-Falle, real erlebt).
@test "driver: die isolierte Kopie liegt AUSSERHALB des Repos" {
  # Gegen die REINE Pfad-Funktion: sie traegt die Ortsregel, und der Test kostet so
  # kein 8-MB-Kopieren (Review F-7 — die Tests laufen in JEDEM make test, also ~70x
  # je mutate-Lauf).
  local root dest
  root="$(mktemp -d)"
  dest="$(bash -c "source '$DRIVER' 2>/dev/null || true; isolation_path '$root'")"
  rm -rf "$root"
  [ -n "$dest" ]
  case "$dest" in
    "$REPO" | "$REPO"/*) return 1 ;;   # unter dem Repo -> Befund
  esac
}

# Die Verweigerung selbst: ein Ziel UNTER dem Repo muss fallen, nicht nur „nicht
# gewaehlt werden". Das ist der Zweig, den Mutation 72 rot faerbt (Review F-5: vorher
# traf sie nur die Nicht-Leer-Assertion, nicht die Ortsregel).
@test "driver: isolation_path VERWEIGERT ein Ziel unter dem Repo" {
  run bash -c "source '$DRIVER' 2>/dev/null || true; isolation_path '$REPO/.mutate-iso'"
  [ "$status" -ne 0 ]
}

# require_isolated ist die Schranke vor jedem $WORK-Zugriff. `cd ""` ist in bash Exit 0
# OHNE Wirkung — ein leeres WORK liesse die Seds im cwd des Treibers laufen, und das ist
# unter `make mutate` das Repo (Review F-1).
@test "driver: require_isolated FAELLT bei leerem oder repo-internem WORK" {
  run bash -c "source '$DRIVER' 2>/dev/null || true; WORK=''; require_isolated"
  [ "$status" -ne 0 ]
  run bash -c "source '$DRIVER' 2>/dev/null || true; WORK='$REPO'; require_isolated"
  [ "$status" -ne 0 ]
  run bash -c "source '$DRIVER' 2>/dev/null || true; WORK='$REPO/test'; require_isolated"
  [ "$status" -ne 0 ]
}

# Die Kopie muss tragen, was ein Sensor-Lauf braucht — einschliesslich `.git`: der
# `# verify: ci-lint`-Modus faehrt actionlint, und das verlangt eine git-Projektwurzel
# („no project was found in any parent directories"). Ein zu sparsamer Ausschnitt
# laesst den Gruen-Vorlauf scheitern, und zwar aus einem Grund, der nichts mit einer
# Mutation zu tun hat. Nur der Laufzustand (.harness/state, gitignored) bleibt drausen.
@test "driver: die Kopie traegt den Sensor-Bedarf inklusive .git" {
  # Der EINZIGE Test, der wirklich kopiert (Review F-7).
  local root dest
  root="$(mktemp -d)"
  dest="$(bash -c "source '$DRIVER' 2>/dev/null || true; prepare_isolation '$root'")"
  [ -f "$dest/Makefile" ]
  [ -f "$dest/Dockerfile" ]
  [ -d "$dest/test" ]
  [ -d "$dest/harness/tools" ]
  [ -d "$dest/.harness/baseline" ]
  [ -e "$dest/.git" ]
  [ ! -e "$dest/.harness/state" ]
  rm -rf "$root"
}

# Der Fingerabdruck ist der Messwert, mit dem der Treiber seine Host-Unversehrtheit
# BELEGT statt sie zuzusagen. Taugt er nichts (z. B. konstant), waere die fuenfte
# Bedingung ein stilles Gruen — also: gleiche Inhalte gleicher Wert, geaenderter
# Inhalt anderer Wert. Geprueft wird die RECHNUNG (fingerprint_of_list), weil die
# Listen-Beschaffung git braucht und der bats-Container keines traegt.
@test "driver: der Fingerabdruck ist stabil und reagiert auf eine Aenderung" {
  local dir a b c
  dir="$(mktemp -d)"
  printf 'eins\n' >"$dir/datei.txt"
  a="$(printf 'datei.txt\0' | bash -c "source '$DRIVER' 2>/dev/null || true; fingerprint_of_list '$dir'")"
  b="$(printf 'datei.txt\0' | bash -c "source '$DRIVER' 2>/dev/null || true; fingerprint_of_list '$dir'")"
  [ -n "$a" ]
  [ "$a" = "$b" ]
  printf 'zwei\n' >"$dir/datei.txt"
  c="$(printf 'datei.txt\0' | bash -c "source '$DRIVER' 2>/dev/null || true; fingerprint_of_list '$dir'")"
  [ "$a" != "$c" ]
  rm -rf "$dir"
}

# FAIL-CLOSED: ohne Mutations-Ziele darf target_fingerprint NICHT einen Hash ueber die
# leere Menge liefern — zwei leere Hashes waeren gleich, und die fuenfte Bedingung
# meldete „Host unveraendert", ohne je gemessen zu haben. Genau dieser stille Weg war
# beim Bau des Waechters offen; der Test haelt ihn zu.
@test "driver: target_fingerprint FAELLT bei leerer Ziel-Liste (kein leeres Gruen)" {
  local leer
  leer="$(mktemp -d)"
  # Ein Fall-Verzeichnis mit einer Datei OHNE `# files:`-Kopf: mutation_targets
  # LAEUFT erfolgreich durch und liefert eine LEERE Liste — nur so wird die Schranke
  # `[ -n "$targets" ]` ueberhaupt erreicht. Ein leeres Verzeichnis taugt nicht: dort
  # scheitert schon das Glob, die Funktion faellt aus einem anderen Grund, und die
  # Zusage im Testnamen waere ungeprueft (von make mutate zweimal so gemeldet).
  printf '#!/usr/bin/env bash\n# expect: irgendwas\n' >"$leer/00-ohne-files-kopf.sh"
  run bash -c "source '$DRIVER' 2>/dev/null || true; target_fingerprint '$REPO' '$leer'"
  rm -rf "$leer"
  [ "$status" -ne 0 ]
}

# Der Fingerabdruck deckt GENAU die `# files:`-Ziele ab — nicht mehr (sonst roetet
# parallele Arbeit am Repo den Lauf) und nicht weniger (sonst bliebe ein
# Isolations-Bruch an einer Zieldatei unsichtbar).
@test "driver: der Fingerabdruck deckt die Mutations-Ziele, nicht den ganzen Baum" {
  local ziele
  ziele="$(bash -c "source '$DRIVER' 2>/dev/null || true; mutation_targets '$REPO/test/mutations' '$REPO'")"
  [ -n "$ziele" ]
  grep -q '^harness/tools/mutate.sh$' <<<"$ziele"
  # NICHT `grep -qv` fuer die ABWESENHEIT: `-q` und `-v` kombinieren sich je nach
  # grep-Implementierung verschieden (auf dem Entwickler-Host liefert ugrep 7.5.0
  # Status 1, wo dieselbe Zeile ohne `-q` Status 0 gibt; der bats-Container bringt
  # wieder ein anderes grep mit). Negiertes `grep -q` ist in beiden eindeutig.
  ! grep -q '^AGENTS.md$' <<<"$ziele"
}

# Die Mitten-im-Lauf-Pruefung ist der Sensor der Kern-Zusage dieses Slice, und der
# ABBRUCH ist ihre Wirkung. Beides braucht Deckung (Runde 2 F-1, Runde 3 F-1).
#
# Die Fixture trennt Kopie ($WORK) und Baum ($REPO) und laesst den Fall den BAUM per
# absolutem Pfad treffen — die Kopie bleibt unveraendert. Das ist der reale Bruch, und
# es deckt zugleich die REIHENFOLGE: waere die Pruefung hinter Bedingung 2, meldete der
# Treiber „Mutation hat nicht gegriffen" statt des Isolations-Bruchs (Runde 3 F-2, die
# vorherige Fixture liess beide zusammenfallen und konnte das nicht unterscheiden).
#
# Geprueft wird BEIDES: die Meldung UND der Exit-Status. Ohne die Status-Assertion
# bliebe ein `exit 1` -> `return` unsichtbar, und die Schleife liefe nach erkanntem
# Bruch weiter gegen den Host — der Zustand, den der Abbruch gerade beseitigt hat.
@test "driver: run_case meldet einen HOST-Treffer und BRICHT AB" {
  local iso cases
  iso="$(mktemp -d)"; cases="$iso/cases"
  mkdir -p "$iso/kopie" "$iso/baum" "$cases"
  printf 'alt\n' >"$iso/kopie/ziel.txt"
  printf 'alt\n' >"$iso/baum/ziel.txt"
  # Der Fall trifft den BAUM (absoluter Pfad), nicht die Kopie: genau der Bruch.
  # `# verify: full-smoke` haelt den Fall unter den Stufen-Zug: der Narrow-Zug liefe
  # VOR der Mutation, noch faelschlich gruen — der Bruch waere von der falschen Stelle
  # gemessen. (full-smoke haengt hier an nichts: der Abbruch liegt vor dem Sensor-Zug.)
  printf '#!/usr/bin/env bash\n# files: ziel.txt\n# expect: egal\n# verify: full-smoke\nsed -i s/alt/neu/ %s/ziel.txt\n' \
    "$iso/baum" >"$cases/01-fall.sh"
  run bash -c "source '$DRIVER' 2>/dev/null || true
    WORK='$iso/kopie'; REPO='$iso/baum'; CASES_DIR='$cases'
    run_case '$cases/01-fall.sh'"
  rm -rf "$iso"
  [[ "$output" == *"Isolation gebrochen"* ]]
  [ "$status" -ne 0 ]
}

# --- Aufloesung der `# files:`-Angabe ---
# resolve_file_spec traegt LH-QA-01: eine Angabe, die nicht auf genau eine
# Datei trifft, ist ein Befund mit dem Namen des Falls — an BEIDEN Stellen,
# die sie lesen (mutation_targets fuer target_fingerprint, run_case fuer
# file_list).

@test "driver: run_case meldet eine '# files:'-Angabe OHNE Treffer mit dem Namen des Falls" {
  local iso cases
  iso="$(mktemp -d)"; cases="$iso/cases"
  mkdir -p "$iso/kopie" "$cases"
  printf '#!/usr/bin/env bash\n# files: nicht-vorhanden.txt\n# expect: egal\ntrue\n' \
    >"$cases/01-kein-treffer.sh"
  run bash -c "source '$DRIVER' 2>/dev/null || true
    WORK='$iso/kopie'; REPO='$iso/kopie'; CASES_DIR='$cases'
    run_case '$cases/01-kein-treffer.sh'"
  rm -rf "$iso"
  [[ "$output" == *"01-kein-treffer"* ]]
  [[ "$output" == *"nicht-vorhanden.txt"* ]]
}

@test "driver: run_case meldet eine '# files:'-Angabe mit MEHR ALS EINEM Treffer mit dem Namen des Falls" {
  local iso cases
  iso="$(mktemp -d)"; cases="$iso/cases"
  mkdir -p "$iso/kopie/a" "$iso/kopie/b" "$cases"
  printf 'x\n' >"$iso/kopie/a/ziel.txt"
  printf 'x\n' >"$iso/kopie/b/ziel.txt"
  printf '#!/usr/bin/env bash\n# files: */ziel.txt\n# expect: egal\ntrue\n' \
    >"$cases/02-zwei-treffer.sh"
  run bash -c "source '$DRIVER' 2>/dev/null || true
    WORK='$iso/kopie'; REPO='$iso/kopie'; CASES_DIR='$cases'
    run_case '$cases/02-zwei-treffer.sh'"
  rm -rf "$iso"
  [[ "$output" == *"02-zwei-treffer"* ]]
  [[ "$output" == *"ziel.txt"* ]]
}

# Derselbe Befund am ANDEREN Leser der `# files:`-Zeile: mutation_targets laeuft
# VOR jeder Isolations-Kopie ueber ALLEN Faellen und muss darum ABBRECHEN
# (nicht nur einen Fall als Befund zaehlen), mit einer Meldung, die den Fall
# nennt — nicht nur "Fingerabdruck der Mutations-Ziele nicht berechenbar".
@test "driver: mutation_targets BRICHT bei einer nicht aufloesenden Angabe MIT Fall-Namen ab" {
  local cases
  cases="$(mktemp -d)"
  printf '#!/usr/bin/env bash\n# files: nicht-vorhanden.txt\n# expect: egal\n' \
    >"$cases/03-fehlt.sh"
  run bash -c "source '$DRIVER' 2>/dev/null || true; mutation_targets '$cases' '$REPO'"
  rm -rf "$cases"
  [ "$status" -ne 0 ]
  [[ "$output" == *"03-fehlt"* ]]
}

# --- Gruen-Vorlauf (slice-100) ------------------------------------------------
# Bricht der Vorlauf ab, ist seine Meldung die vollstaendige Evidenz des Laufs: das Log
# des Sensors ist danach weg, und ein zweiter Lauf stellt den Zustand nicht her, der ihn
# rot gemacht hat. Sie traegt darum die letzten Zeilen des roten Modus.
#
# Geprueft werden BEIDE Stroeme, weil `>/dev/null 2>&1` zwei Umleitungen sind: ein
# Gegenbeispiel fuer eine von beiden liesse offen, ob der andere Strom weiter
# verschwindet. Bei `make full-smoke` steht die tragende Zeile auf stderr, der Kontext
# davor auf stdout — wer nur einen faengt, faengt die halbe Diagnose.
@test "driver: der abgebrochene Gruen-Vorlauf zeigt stdout UND stderr des roten Modus" {
  local iso stub
  iso="$(mktemp -d)"; stub="$iso/bin"
  mkdir -p "$iso/kopie" "$stub"
  # Ein make-Stub statt eines echten Sensor-Laufs: er druckt je eine unterscheidbare
  # Marke in jeden Strom und faellt. So kostet der Fall keinen Docker-Lauf und trennt
  # die zwei Stroeme sauber.
  cat >"$stub/make" <<'STUB'
#!/usr/bin/env bash
printf '%s\n' 'VORLAUF-MARKE-STDOUT'
printf '%s\n' 'VORLAUF-MARKE-STDERR' >&2
exit 1
STUB
  chmod +x "$stub/make"
  run env "PATH=$stub:$PATH" bash -c "source '$DRIVER' 2>/dev/null || true
    WORK='$iso/kopie'
    green_prerun test"
  rm -rf "$iso"
  [ "$status" -ne 0 ]
  grep -qF 'VORLAUF-MARKE-STDOUT' <<<"$output"
  grep -qF 'VORLAUF-MARKE-STDERR' <<<"$output"
}

# Ein frühes `not ok` steht in TAP-Ausgabe vor den späten `ok`-Zeilen; die letzten zwölf
# Zeilen allein zeigen es nicht. Der make-Stub druckt `not ok` samt Diagnose zuerst und dann
# mehr als zwölf `ok`-Zeilen. Die Meldung nennt das `not ok` und seine Diagnose, auch
# wenn spätere Zeilen `ok` sind (LH-QA-02).
@test "driver: der abgebrochene Gruen-Vorlauf nennt ein fruehes not ok trotz spaeterer ok-Zeilen" {
  local iso stub
  iso="$(mktemp -d)"; stub="$iso/bin"
  mkdir -p "$iso/kopie" "$stub"
  cat >"$stub/make" <<'STUB'
#!/usr/bin/env bash
printf '%s\n' '1..30' 'ok 1 erster'
printf '%s\n' 'not ok 2 FRUEHER-FEHLSCHLAG' '# DIAGNOSE-ZEILE-A' '# DIAGNOSE-ZEILE-B'
for i in $(seq 3 30); do printf 'ok %s spaeter\n' "$i"; done
exit 1
STUB
  chmod +x "$stub/make"
  run env "PATH=$stub:$PATH" bash -c "source '$DRIVER' 2>/dev/null || true
    WORK='$iso/kopie'
    green_prerun test"
  rm -rf "$iso"
  [ "$status" -ne 0 ]
  grep -qF 'not ok 2 FRUEHER-FEHLSCHLAG' <<<"$output"
  grep -qF 'DIAGNOSE-ZEILE-A' <<<"$output"
  grep -qF 'DIAGNOSE-ZEILE-B' <<<"$output"
}

# Eine Go-Fehlschlagzeile `--- FAIL` steht in der Go-Testausgabe weit vor den spaeten Paketzeilen;
# die letzten zwoelf Zeilen allein zeigen sie nicht. Der make-Stub druckt sie zuerst, ohne
# bats-`not ok`, und dann mehr als zwoelf `ok`-Paketzeilen. Die Meldung nennt die Zeile
# trotzdem (LH-QA-02).
@test "driver: der abgebrochene Gruen-Vorlauf nennt eine fruehe Go-Fehlschlagzeile trotz spaeterer ok-Zeilen" {
  local iso stub
  iso="$(mktemp -d)"; stub="$iso/bin"
  mkdir -p "$iso/kopie" "$stub"
  cat >"$stub/make" <<'STUB'
#!/usr/bin/env bash
printf '%s\n' '=== RUN   TestX' '--- FAIL: TestX (0.00s)' '    x_test.go:9: ursache'
for i in $(seq 1 30); do printf 'ok  \tpaket/p%s\t0.01s\n' "$i"; done
exit 1
STUB
  chmod +x "$stub/make"
  run env "PATH=$stub:$PATH" bash -c "source '$DRIVER' 2>/dev/null || true
    WORK='$iso/kopie'
    green_prerun test"
  rm -rf "$iso"
  [ "$status" -ne 0 ]
  grep -qF -- '--- FAIL: TestX (0.00s)' <<<"$output"
}

# Das Protokoll des Vorlaufs liegt AUSSERHALB des Repos — dieselbe Ortsregel wie fuer
# die isolierte Kopie und aus demselben Grund: harness/tools/working-tree-hash.sh rechnet
# den MR-003-Stempel ueber getrackte UND untrackte Dateien, und der Vorlauf schreibt sein
# Log mitten im Lauf. Der Fingerabdruck aus Bedingung 5 faengt das nicht — er deckt die
# Mutations-Zieldateien, nicht neue Dateien im Arbeitsbaum.
@test "driver: das Protokoll des Gruen-Vorlaufs liegt AUSSERHALB des Repos" {
  local log dir
  log="$(bash -c "source '$DRIVER' 2>/dev/null || true; prepare_prerun_log")"
  [ -n "$log" ]
  case "$log" in
    "$REPO" | "$REPO"/*) return 1 ;;   # im Repo -> Befund
  esac
  dir="$(dirname "$log")"
  [ -d "$dir" ]
  rm -rf "$dir"
}

# Die Verweigerung selbst: ein Log-Ziel UNTER dem Repo muss FALLEN. Der Fall darueber
# misst die Lage, die `mktemp -d` liefert, und erreicht den case-Zweig nie — unter dem
# hier geltenden $TMPDIR zeigt `mktemp -d` nach /tmp, und im bats-Container ist das Repo
# als /code zusaetzlich :ro gemountet, ein Verzeichnis darunter entstuende dort gar
# nicht. Ein mktemp-Stub auf $PATH stellt die Bedingung her, unter der die Schranke
# greift: dieselbe Technik wie der make-Stub im Vorlauf-Fall oben, und dieselbe Paarung
# aus Lage und Verweigerung wie bei isolation_path.
@test "driver: prepare_prerun_log VERWEIGERT ein Protokoll unter dem Repo" {
  local iso stub
  iso="$(mktemp -d)"; stub="$iso/bin"
  mkdir -p "$stub" "$iso/baum/tmp.vorlauf"
  # Der Stub liefert ein Verzeichnis unter dem $REPO, das der Aufruf unten setzt. Beide
  # liegen im mktemp-Sandkasten, nicht im echten Baum — die Schranke raeumt ihr Argument
  # weg, und das darf nur den Sandkasten treffen.
  cat >"$stub/mktemp" <<STUB
#!/usr/bin/env bash
printf '%s\n' '$iso/baum/tmp.vorlauf'
STUB
  chmod +x "$stub/mktemp"
  run env "PATH=$stub:$PATH" bash -c "source '$DRIVER' 2>/dev/null || true
    REPO='$iso/baum'
    prepare_prerun_log"
  rm -rf "$iso"
  [ "$status" -ne 0 ]
  # Der Status allein traegt die Aussage nicht: ein gescheitertes `mktemp -d` faellt an
  # derselben Stelle mit demselben Status. Erst die Meldung trennt die Schranke davon.
  grep -qF 'das Vorlauf-Protokoll laege im Repo' <<<"$output"
}

@test "driver: das smoke-Muster trifft Fehlschlag-Zeilen, NICHT Fortschritts-Zeilen" {
  local form
  form="$(bash -c "source '$DRIVER' 2>/dev/null || true; failure_form smoke")"
  printf 'smoke: 3/4 Skelett gestaged? ...\n'          | grep -Eq -- "$form" && return 1
  printf 'smoke: OK — Bootstrap laeuft\n'              | grep -Eq -- "$form" && return 1
  printf 'smoke: FEHLER — out-of-scope-Artefakt\n'     | grep -Eq -- "$form"
}

# --- narrow_sensor (slice-056) ------------------------------------------------
# Die Zuordnung `# expect:` -> Sensor ist ab slice-056 STEUERGROESSE, nicht nur
# Dokumentation. Vier Faelle; die letzten beiden sind der eigentliche Schutz: was nicht
# eindeutig zuzuordnen ist, muss den VOLLEN Satz fahren. Ein schnellerer Lauf, der
# weniger prueft, waere das stille Gruen, gegen das make mutate antritt.

@test "driver: narrow_sensor waehlt fuer einen Go-Testnamen nur die Go-Stufe" {
  run bash -c "source '$DRIVER' 2>/dev/null || true; narrow_sensor TestGenerate_Deterministic"
  [ "$output" = "test-go" ]
}

@test "driver: narrow_sensor waehlt fuer einen bats-Titel nur die bats-Stufe" {
  run bash -c "source '$DRIVER' 2>/dev/null || true; narrow_sensor 'emittiert: eingelegter SYMLINK'"
  [ "$output" = "test-bats" ]
}

@test "driver: narrow_sensor faellt bei LEERER Erwartung auf den vollen Satz zurueck" {
  run bash -c "source '$DRIVER' 2>/dev/null || true; narrow_sensor ''"
  [ "$output" = "test" ]
}

@test "driver: narrow_sensor faellt bei MEHRZEILIGER Erwartung auf den vollen Satz zurueck" {
  run bash -c "source '$DRIVER' 2>/dev/null || true; narrow_sensor 'TestEins
TestZwei'"
  [ "$output" = "test" ]
}

# Die neuen Modi brauchen ein Fehlschlag-Muster — sonst faellt Bedingung 4 in den
# F-1-Zustand (rot aus falschem Grund wird als Beleg akzeptiert).
@test "driver: failure_form kennt die zwei neuen Stufen" {
  local m
  for m in test-go test-bats; do
    run bash -c "source '$DRIVER' 2>/dev/null || true; failure_form $m"
    [ -n "$output" ]
  done
}

# Der WERTEBEREICH, nicht die heutige Verzweigung: narrow_sensor waehlt den Sensor
# JEDES Falls ohne eigenen `# verify:`-Kopf, und wer diese Wahl trifft, verteilt
# Laufzeit auf Faelle, die sie nirgends geschrieben stehen haben. Ein teurer Modus
# gehoert deshalb in einen ausdruecklichen Kopf, nie in diese Auswahl. Gemessen wird
# ueber die echte Eingabe-Menge — alle `# expect:`-Zeilen des Fall-Verzeichnisses —
# plus die Rand-Eingaben, die auf den vollen Satz zurueckfallen muessen.
@test "driver: narrow_sensor liefert NUR Werte aus {test, test-go, test-bats}" {
  run bash -c '
    source "$1" 2>/dev/null || true
    ausserhalb() {
      case "$2" in
        test | test-go | test-bats) ;;
        *) printf "ausserhalb des Wertebereichs: [%s] -> [%s]\n" "$1" "$2" ;;
      esac
    }
    while IFS= read -r expect; do
      ausserhalb "$expect" "$(narrow_sensor "$expect")"
    done < <(
      sed -n "s/^# expect: //p" "$2"/test/mutations/*.sh
      printf "%s\n" "" "Test" "TestX" "testklein" "full-smoke" "smoke: FEHLER"
    )
    mehrzeilig="$(printf "TestEins\nTestZwei\n")"
    ausserhalb "mehrzeilig" "$(narrow_sensor "$mehrzeilig")"
  ' _ "$DRIVER" "$REPO"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

# --- Warteschlange, Spur und Zusammenfuehrung (slice-105) ----------------------
# Der Treiber teilt seine Faelle auf mehrere Worker auf. Damit entsteht eine neue Klasse
# von stillem Gruen, die es sequentiell nicht gab: ein Lauf, der weniger geprueft hat als
# er meldet — weil ein Worker starb, weil die Warteschlange einen Fall nie ausgab, oder
# weil zwei Worker einander ein gebautes Bild unterschoben. Die Faelle hier sind die
# Zaehne dagegen, und sie sind hermetisch: kein Docker, kein echter Sensor-Lauf.

# --- Die serielle Spur --------------------------------------------------------
# plan_self_contained entscheidet, ob zwei Worker einen Modus GLEICHZEITIG fahren
# duerfen. Ein falsches "ja" ist ein falsches Urteil, und zwar ein still gruenes: der
# eine Worker extrahierte das Binary des anderen aus demselben Tag. Der Vorgaenger
# dieses Kriteriums las die Treiberskripte nach `make <ziel>`-Zeilen ab und verfehlte
# `make full-smoke`, sobald eine fremde Aenderung den Aufruf in eine
# Kommando-Substitution setzte. Geprueft wird darum die EIGENSCHAFT (ist der Plan
# vollstaendig gelesen?), nicht die Gestalt einer Zeile.
#
# Der make-Stub liefert den Plan: dieselbe Technik wie beim Vorlauf-Fall oben.
plan_stub() {
  PS_ISO="$(mktemp -d)"
  mkdir -p "$PS_ISO/bin" "$PS_ISO/repo"
  cat >"$PS_ISO/bin/make" <<STUB
#!/usr/bin/env bash
# Bildet nach, was GNU make in einem SUB-make wirklich tut: liegt MAKELEVEL in der
# Umgebung, rahmt make seinen Plan mit Verzeichnis-Zeilen ein — es sei denn,
# --no-print-directory steht dabei. Genau diese zwei Zeilen sind kein docker-Aufruf.
rahmen=0
[ -n "\${MAKELEVEL:-}" ] && rahmen=1
for a in "\$@"; do [ "\$a" = "--no-print-directory" ] && rahmen=0; done
[ "\$rahmen" = 1 ] && printf 'make[1]: Verzeichnis wird betreten\n'
printf '%s' "\$PLAN_TEXT"
[ "\$rahmen" = 1 ] && printf '\nmake[1]: Verzeichnis wird verlassen\n'
exit \${PLAN_RC:-0}
STUB
  chmod +x "$PS_ISO/bin/make"
}

# Ruft plan_self_contained mit gestubtem Plan. \$1 = Plantext, \$2 = Exit des Trockenlaufs.
plan_urteil() {
  PLAN_TEXT="$1" PLAN_RC="${2:-0}" env "PATH=$PS_ISO/bin:$PATH" bash -c "
    source '$DRIVER' 2>/dev/null || true
    REPO='$PS_ISO/repo'
    if plan_self_contained irgendein-modus; then echo LEICHT; else echo SCHWER; fi"
}

# Dasselbe, aber MIT der make-Umgebung eines Aufrufers, der selbst aus einer Rezeptur
# kommt — der reale Fall, denn `make mutate` ruft den Treiber aus einem Rezept.
plan_urteil_im_submake() {
  PLAN_TEXT="$1" PLAN_RC="${2:-0}" MAKELEVEL=1 MAKEFLAGS=w \
    env "PATH=$PS_ISO/bin:$PATH" bash -c "
    source '$DRIVER' 2>/dev/null || true
    REPO='$PS_ISO/repo'
    if plan_self_contained irgendein-modus; then echo LEICHT; else echo SCHWER; fi"
}
@test "driver: ein Plan aus lauter docker-Aufrufen darf parallel laufen" {
  plan_stub
  run plan_urteil 'docker build --no-cache-filter test --target test -t ai-harness-init:test .'
  [ "$output" = "LEICHT" ]
  run plan_urteil 'docker run --rm --network none -v "/x":/code:ro -w /code bats/bats test/
docker build --target test -t ai-harness-init:test .'
  [ "$output" = "LEICHT" ]
  rm -rf "$PS_ISO"
}

# DER KERN: ein Plan, der in ein Skript abbiegt, ist NICHT vollstaendig gelesen — egal
# wie der Aufruf dort drin aussieht. Genau diese Gestalt-Unabhaengigkeit fehlte dem
# Vorgaenger.
@test "driver: ein Plan, der in ein Skript abbiegt, ist SCHWER — unabhaengig von der Zeilenform darin" {
  plan_stub
  run plan_urteil "GO_VERSION='1.27.0' bash harness/tools/full-smoke.sh"
  [ "$output" = "SCHWER" ]
  run plan_urteil 'bash harness/tools/smoke.sh'
  [ "$output" = "SCHWER" ]
  rm -rf "$PS_ISO"
}

# Fail-closed: was der Treiber nicht lesen kann, faehrt er seriell. Falsch-seriell
# kostet Zeit, falsch-parallel kostet ein Urteil.
@test "driver: ein unlesbarer oder leerer Trockenlauf ist SCHWER (fail-closed)" {
  plan_stub
  run plan_urteil 'docker build --target test .' 2
  [ "$output" = "SCHWER" ]
  run plan_urteil ''
  [ "$output" = "SCHWER" ]
  rm -rf "$PS_ISO"
}

# Ein docker-Unterkommando, das ein gebautes Bild ZURUECKLIEST, ist genau der Fall, um
# den es geht — `build` und `run` sind die einzigen, deren Urteil im eigenen Exit-Code
# steckt.
@test "driver: ein docker-Aufruf, der kein build/run ist, ist SCHWER" {
  plan_stub
  run plan_urteil 'docker create --name x ai-harness-init:build'
  [ "$output" = "SCHWER" ]
  rm -rf "$PS_ISO"
}

# --- Die Warteschlange --------------------------------------------------------
# Sie ist die dynamische Zuteilung. Gibt sie einen Eintrag ZWEIMAL aus, laeuft ein Fall
# doppelt und ein anderer nie; gibt sie einen nie aus, ist der Lauf unvollstaendig. Beide
# Wege enden im stillen Gruen, wenn niemand nachzaehlt.
@test "driver: die Warteschlange gibt jeden Eintrag genau einmal und meldet dann leer" {
  local dir
  dir="$(mktemp -d)"
  run bash -c "source '$DRIVER' 2>/dev/null || true
    RUN_DIR='$dir'
    printf 'a\nb\n' | queue_new light
    queue_take light; echo
    queue_take light; echo
    rc=0; queue_take light || rc=\$?; echo \"leer-status=\$rc\""
  rm -rf "$dir"
  [ "${lines[0]}" = "a" ]
  [ "${lines[1]}" = "b" ]
  [ "${lines[2]}" = "leer-status=1" ]
}

# Die Abbruch-Flagge ist der Weg, auf dem EIN sterbender Worker den GANZEN Lauf anhaelt.
# Ohne sie zoegen die uebrigen weiter — bei einem Isolations-Bruch mutierten sie dabei
# weiter gegen den Host.
@test "driver: nach abort_run zieht kein Worker mehr einen Fall" {
  local dir
  dir="$(mktemp -d)"
  run bash -c "source '$DRIVER' 2>/dev/null || true
    RUN_DIR='$dir'
    printf 'a\nb\n' | queue_new light
    abort_run
    rc=0; queue_take light || rc=\$?; echo \"status=\$rc\""
  rm -rf "$dir"
  grep -qF 'status=3' <<<"$output"
  grep -qF 'hat den Lauf abgebrochen' <<<"$output"
}

# --- Die Zusammenfuehrung -----------------------------------------------------
# merge_report ist die Stelle, an der „alle Worker sind zurueck" NICHT als Beleg gilt.
# Er zaehlt gegen zwei verschiedene Groessen: die Zug-Protokolle (hat jemand doppelt
# gezogen?) und das Fall-Verzeichnis (hat jeder Fall ein Ergebnis?).
mr_fixture() {
  MR_DIR="$(mktemp -d)"
  local i
  for i in 1 2 3; do
    printf 'mutate: ok      fall-%s\n' "$i" >"$MR_DIR/case.$i.log"
    printf '%s\tfall-%s\tOK\ttest-go\t1.00\n' "$i" "$i" >"$MR_DIR/status.$i"
  done
  printf '1\n2\n3\n' >"$MR_DIR/draws.1"
}

mr_lauf() {
  bash -c "source '$DRIVER' 2>/dev/null || true
    RUN_DIR='$MR_DIR'
    CASE_NAMES=('' fall-1 fall-2 fall-3)
    merge_report 3
    echo \"befunde=\$fail_count ok=\$pass_count\""
}

@test "driver: merge_report bestaetigt Vollstaendigkeit nur, wenn jeder Fall ein Ergebnis hat" {
  mr_fixture
  run mr_lauf
  rm -rf "$MR_DIR"
  grep -qF 'Vollstaendigkeit — 3 von 3 Fall-Dateien mit Ergebnis' <<<"$output"
  grep -qF 'befunde=0 ok=3' <<<"$output"
}

# DoD (3): ein Shard, der abstuerzt, haengt oder nichts meldet, faerbt den Gesamtlauf rot
# — er verkuerzt ihn nicht. Der Fall stellt genau das her: die Statuszeile eines Falls
# fehlt.
@test "driver: merge_report FAELLT, wenn ein Fall ohne Ergebnis geblieben ist" {
  mr_fixture
  rm "$MR_DIR/status.2"
  run mr_lauf
  rm -rf "$MR_DIR"
  grep -qF 'ohne Ergebnis geblieben: fall-2' <<<"$output"
  grep -qF '2 von 3 Fall-Dateien haben ein Ergebnis' <<<"$output"
  ! grep -qF 'Vollstaendigkeit — ' <<<"$output"
  grep -qF 'ok=2' <<<"$output"
}

# Der zweite Weg: ein Cursor, der nicht fortschreibt, gibt denselben Fall zweimal aus.
# Die Statusdatei traegt die Nummer im NAMEN und wuerde ueberschrieben — sichtbar ist der
# Doppelzug nur im Zug-Protokoll.
@test "driver: merge_report FAELLT bei einer mehr als einmal gezogenen Fall-Nummer" {
  mr_fixture
  printf '2\n' >>"$MR_DIR/draws.2"
  run mr_lauf
  rm -rf "$MR_DIR"
  grep -qF 'mehr als einmal gezogen (Fall-Nummern): 2' <<<"$output"
  ! grep -qF 'Vollstaendigkeit — ' <<<"$output"
}

@test "driver: merge_report FAELLT, wenn kein Worker je gezogen hat" {
  mr_fixture
  rm "$MR_DIR"/draws.*
  run mr_lauf
  rm -rf "$MR_DIR"
  grep -qF 'kein einziger Worker hat ein Zug-Protokoll hinterlassen' <<<"$output"
}

# --- Die Zeit-Aufschluesselung ------------------------------------------------
# DoD (1): die Bilanz nennt ihren Nenner. Anteile ueber einer Teilmenge sind Anteile an
# etwas anderem als dem, was die Ueberschrift sagt — darum gibt es sie unvollstaendig
# gar nicht, sondern nur als Befund.
@test "driver: report_times nennt Anteil je Sensor und seinen Nenner" {
  mr_fixture
  printf '2\tfall-2\tOK\tfull-smoke\t9.00\n' >"$MR_DIR/status.2"
  run bash -c "source '$DRIVER' 2>/dev/null || true
    RUN_DIR='$MR_DIR'
    report_times 3"
  rm -rf "$MR_DIR"
  grep -qF 'Zeit je Sensor ueber 3 von 3 Fall-Dateien' <<<"$output"
  grep -qE 'full-smoke +n=1 +summe= +9\.0 anteil= 81\.8%' <<<"$output"
  grep -qE 'test-go +n=2 +summe= +2\.0 anteil= 18\.2%' <<<"$output"
  grep -qF 'laengster Einzelfall: 9.00 s (fall-2)' <<<"$output"
}

@test "driver: report_times FAELLT statt eine Bilanz ueber einer Teilmenge auszugeben" {
  mr_fixture
  rm "$MR_DIR/status.3"
  run bash -c "source '$DRIVER' 2>/dev/null || true
    RUN_DIR='$MR_DIR'
    report_times 3
    echo \"befunde=\$fail_count\""
  rm -rf "$MR_DIR"
  grep -qF '2 von 3 Fall-Dateien tragen eine Dauer' <<<"$output"
  ! grep -qF 'Zeit je Sensor ueber' <<<"$output"
  ! grep -qF 'anteil=' <<<"$output"
  grep -qF 'befunde=1' <<<"$output"
}

# --- Der Gruen-Vorlauf je Worker ----------------------------------------------
# DoD (2): jeder Worker belegt den Sensor in SEINER Kopie, bevor er dessen ersten Fall
# faehrt. Ist er dort ohne Mutation rot, waere jeder Fall danach rot — und zwar nicht
# wegen seiner Mutation. Der Worker bricht dann ab UND legt die Abbruch-Flagge, damit
# kein anderer weiterzieht.
@test "driver: ein Worker BRICHT AB, wenn sein Gruen-Vorlauf in SEINER Kopie rot ist" {
  local iso stub
  iso="$(mktemp -d)"; stub="$iso/bin"
  mkdir -p "$stub" "$iso/w7/repo" "$iso/run"
  cat >"$stub/make" <<'STUB'
#!/usr/bin/env bash
printf '%s\n' 'VORLAUF-KOPIE-ROT'
exit 1
STUB
  chmod +x "$stub/make"
  run env "PATH=$stub:$PATH" bash -c "source '$DRIVER' 2>/dev/null || true
    ISO_ROOT='$iso'; RUN_DIR='$iso/run'
    printf '1\ttest-go\t/kein/fall.sh\n' | queue_new light
    rc=0; worker_main 7 '' light || rc=\$?
    echo \"status=\$rc\"
    [ -e '$iso/run/abort' ] && echo 'ABBRUCH-FLAGGE LIEGT'" 3>&2
  rm -rf "$iso"
  grep -qF 'Worker 7: der Gruen-Vorlauf' <<<"$output"
  grep -qF 'in SEINER Kopie ohne Mutation rot' <<<"$output"
  grep -qF 'VORLAUF-KOPIE-ROT' <<<"$output"
  grep -qF 'status=1' <<<"$output"
  grep -qF 'ABBRUCH-FLAGGE LIEGT' <<<"$output"
}

# DIE VORLAUF-SPUR JE FALL FAHRT DIE FULL-SMOKE-STUFE. Der einmal je Worker
# gefuehrte Gruen-Vorlauf genuegt dieser Stufe nicht: er steht beim ersten Fall
# des Modus, und faellt er spaeter an einem Abschnitt des Kotlin/Gradle-Zugs,
# liest der Fall-Satz des Shards ohne Urteil. Je Fall gemessen liest ein roter
# Vorlauf als Treiber-Befund DIESES Falls.
# · seit slice-mutate-shard-vorlauf-serie-fuer-full-smoke-verifizierte.
@test "driver: der Voll-Vorlauf der full-smoke-Stufe faehrt JE FALL vor der Fall-Faerbe" {
  local iso stub cases n_calls tline
  iso="$(mktemp -d)"; stub="$iso/bin"; cases="$iso/cases"
  mkdir -p "$stub" "$cases" "$iso/w9/repo" "$iso/w9/tmp" "$iso/run" "$iso/baum"
  printf 'alt\n' >"$iso/w9/repo/ziel.txt"
  printf 'alt\n' >"$iso/baum/ziel.txt"
  printf '#!/usr/bin/env bash\n# files: ziel.txt\n# expect: TEST-EXPECT\n# verify: full-smoke\nprintf x >> ziel.txt\n' \
    >"$cases/01-vorlauf-je-fall.sh"
  printf '#!/usr/bin/env bash\n# files: ziel.txt\n# expect: TEST-EXPECT\n# verify: full-smoke\nprintf x >> ziel.txt\n' \
    >"$cases/02-vorlauf-je-fall.sh"
  cat >"$stub/make" <<'STUB'
#!/usr/bin/env bash
n="$(cat "$STUB_CALLS" 2>/dev/null || printf '0')"
n=$((n + 1))
printf '%s' "$n" >"$STUB_CALLS"
if [ $((n % 2)) -eq 1 ]; then exit 0; fi
printf '%s\n' 'full-smoke: FEHLER — TEST-EXPECT'
exit 1
STUB
  chmod +x "$stub/make"
  run env PATH="$stub:$PATH" STUB_CALLS="$iso/calls" bash -c "source '$DRIVER' 2>/dev/null || true
    ISO_ROOT='$iso'; RUN_DIR='$iso/run'; REPO='$iso/baum'
    printf '1\tfull-smoke\t%s\n2\tfull-smoke\t%s\n' '$cases/01-vorlauf-je-fall.sh' '$cases/02-vorlauf-je-fall.sh' | queue_new heavy
    worker_main 9 '' heavy" 3>&2
  # Je Fall EIN Voll-Vorlauf (ungerade Calls) vor der Fall-Faerbe (gerade Calls):
  # zwei Faelle laufen hier vier make-Zuege, nicht zwei. Der einmal-je-Worker-Vorlauf
  # faende den zweiten Fall ohne eigenen Vorlauf an — genau der Bruch, den dieser
  # Wchter misst.
  n_calls="$(cat "$iso/calls" 2>/dev/null || printf 'x')"
  tline="$(wc -l <"$iso/run/prerun.times.9" 2>/dev/null || printf 'x')"
  rm -rf "$iso"
  [[ "$n_calls" == "4" ]]
  [ "$tline" -eq 2 ]
}

# Ein roter je-Fall-Vorlauf ist ein Treiber-Befund DIESES Falls: benannt in der
# Fall-Zeile, mit Urteil in der Statusdatei — und OHNE Lauf-Abbruch, damit die
# uebrigen Faelle des Shards weiterfahren statt „kein Ergebnis im Log“ zu enden.
@test "driver: ein roter je-Fall-Vorlauf liest als Treiber-Befund dieses Falls, ohne den Lauf zu brechen" {
  local iso stub cases
  iso="$(mktemp -d)"; stub="$iso/bin"; cases="$iso/cases"
  mkdir -p "$stub" "$cases" "$iso/w9/repo" "$iso/w9/tmp" "$iso/run"
  printf '#!/usr/bin/env bash\n# files: egal\n# expect: egal\n' >"$cases/01-vorlauf-rot.sh"
  printf '#!/usr/bin/env bash\n# files: egal\n# expect: egal\n' >"$cases/02-vorlauf-rot.sh"
  cat >"$stub/make" <<'STUB'
#!/usr/bin/env bash
printf '%s\n' 'VORLAUF-KOPIE-ROT'
exit 1
STUB
  chmod +x "$stub/make"
  run env "PATH=$stub:$PATH" bash -c "source '$DRIVER' 2>/dev/null || true
    ISO_ROOT='$iso'; RUN_DIR='$iso/run'
    printf '1\tfull-smoke\t%s\n2\tfull-smoke\t%s\n' '$cases/01-vorlauf-rot.sh' '$cases/02-vorlauf-rot.sh' | queue_new heavy
    rc=0; worker_main 9 '' heavy || rc=\$?
    echo \"status=\$rc\"
    [ -e '$iso/run/worker.9.done' ] && echo 'ABSLUSS-MARKE LIEGT'
    [ -e '$iso/run/abort' ] && echo 'ABBRUCH-FLAGGE LIEGT'" 3>&2
  rm -rf "$iso"
  # Fall-Zeile mit Fall-Namen — die Form, die der Konsum als BEFUND liest, nicht
  # als „kein Ergebnis im Log“.
  grep -qE '^mutate: BEFUND +01-vorlauf-rot( |$)' <<<"$output"
  grep -qE '^mutate: BEFUND +02-vorlauf-rot( |$)' <<<"$output"
  grep -qF 'Treiber: der Voll-Vorlauf' <<<"$output"
  grep -qF 'status=0' <<<"$output"
  grep -qF 'ABSLUSS-MARKE LIEGT' <<<"$output"
  ! grep -qF 'ABBRUCH-FLAGGE LIEGT' <<<"$output"
}

# DIE ZUORDNUNG DARF NICHT AN DER UMGEBUNG DES AUFRUFERS HAENGEN, und dieser Fall ist
# nicht theoretisch: `make mutate` ruft den Treiber aus einer Rezeptur, ein `make` darin
# ist ein SUB-make und schaltet `--print-directory` von selbst ein. Beim ersten Lauf ueber
# der echten Fall-Menge fiel damit JEDER Modus in die serielle Spur — dieselbe Funktion
# hatte aus einer normalen Shell gerufen das Gegenteil gesagt. Der make-Stub bildet genau
# diesen Unterschied nach; der Zahn dazu ist test/mutations/195.
@test "driver: die Spur-Zuordnung ist dieselbe, ob aus einer Shell oder aus einem Sub-make gerufen" {
  local plan ohne mit
  plan='docker build --no-cache-filter test --target test -t ai-harness-init:test .'
  plan_stub
  ohne="$(plan_urteil "$plan")"
  mit="$(plan_urteil_im_submake "$plan")"
  rm -rf "$PS_ISO"
  [ "$ohne" = "LEICHT" ]
  [ "$mit" = "LEICHT" ]
}

# --- Die Statuszeile ----------------------------------------------------------
# `>"$f"` legt die Datei an, BEVOR es schreibt. Ein Worker, der dazwischen stirbt —
# Signal, volle Platte —, hinterlaesst eine LEERE Statusdatei. Solange die
# Vollstaendigkeit ueber `[ -f ]` ging, zaehlte sie als Ergebnis, und das leere Urteil
# fiel in den else-Zweig: der verlorene Fall galt als BESTANDEN, waehrend der Lauf
# daneben seine Vollstaendigkeit bestaetigte. Beide Achsen werden hier gefahren, weil
# beide es behaupteten — die Vollstaendigkeit und die Bilanz.
@test "driver: eine LEERE Statusdatei zaehlt NICHT als Ergebnis" {
  mr_fixture
  : >"$MR_DIR/status.2"
  run mr_lauf
  rm -rf "$MR_DIR"
  grep -qF 'ohne lesbares Urteil: fall-2' <<<"$output"
  ! grep -qF 'Vollstaendigkeit — ' <<<"$output"
  grep -qF 'ok=2' <<<"$output"
}

# Eine Statuszeile, die auf den falschen Fall zeigt, ist ebenso wenig sein Ergebnis wie
# gar keine: die Nummer im Dateinamen und die im Inhalt muessen dieselbe sein.
@test "driver: eine Statuszeile mit fremder Fall-Nummer zaehlt NICHT als Ergebnis" {
  mr_fixture
  printf '9\tfall-2\tOK\ttest-go\t1.00\n' >"$MR_DIR/status.2"
  run mr_lauf
  rm -rf "$MR_DIR"
  grep -qF 'ohne lesbares Urteil: fall-2' <<<"$output"
  ! grep -qF 'Vollstaendigkeit — ' <<<"$output"
}

# Die Bilanz nennt als Nenner die ZEILEN, ueber die sie rechnet — nicht die Zahl der
# Statusdateien. Liefen beide auseinander, ueberschrieb `n von total` eine Summe ueber
# weniger, und die Anteile waeren Anteile an etwas anderem.
@test "driver: report_times rechnet ueber gueltige ZEILEN, nicht ueber Dateien" {
  mr_fixture
  : >"$MR_DIR/status.2"
  run bash -c "source '$DRIVER' 2>/dev/null || true
    RUN_DIR='$MR_DIR'
    report_times 3
    echo \"befunde=\$fail_count\""
  rm -rf "$MR_DIR"
  grep -qF '2 von 3 Fall-Dateien tragen eine Dauer' <<<"$output"
  ! grep -qF 'Zeit je Sensor' <<<"$output"
  grep -qF 'befunde=1' <<<"$output"
}

# --- Der Worker unter `set -e` ------------------------------------------------
# Die AUFRUFFORM traegt hier eine Eigenschaft: `worker_main … || rc=$?` setzt errexit
# fuer den ganzen Rumpf aus, bis in run_case hinein — bash tut das in jedem Kommando
# eines `||`-Kontextes. Ein gescheitertes Schreiben brach den Worker dann nicht ab; er
# lief weiter und hinterliess genau die leere Statusdatei aus dem Test darueber.
# Gefahren wird darum spawn_worker SELBST und keine im Test nachgebaute Subshell: sonst
# pruefte der Test seine eigene Form. Der Zug wird unschreibbar gemacht, indem an seiner
# Stelle ein VERZEICHNIS liegt — das braucht keinen Sensor-Lauf und keine volle Platte.
@test "driver: ein Worker BRICHT AB, wenn er seinen Zug nicht protokollieren kann" {
  local root
  root="$(mktemp -d)"
  mkdir -p "$root/run" "$root/w1/repo" "$root/run/draws.1"
  printf '1\ttest-go\t/nicht/vorhanden.sh\n' >"$root/run/light.queue"
  printf '1\n' >"$root/run/light.cursor"
  run bash -c "source '$DRIVER' 2>/dev/null || true
    trap - EXIT INT TERM
    ISO_ROOT='$root'; RUN_DIR='$root/run'
    exec 3>/dev/null
    spawn_worker 1 'test-go' light
    wait \$! || echo \"worker-status=\$?\"
    [ -f '$root/run/worker.1.done' ] && echo 'MARKE-DA' || echo 'MARKE-FEHLT'"
  rm -rf "$root"
  grep -qE 'worker-status=[1-9]' <<<"$output"
  grep -qF 'MARKE-FEHLT' <<<"$output"
}

# --- Die Zeitschranke ---------------------------------------------------------
# DoD (1) aus slice-117: ein Worker, der nicht zurueckkommt, faerbt den Lauf VON SELBST
# rot. `wait` allein kennt keine Schranke — ein haengender Lauf ist von einem langsamen
# nicht zu unterscheiden, und lokal beendet ihn niemand. Gemessen wird STILLE, nicht
# Dauer: hier zieht und beendet niemand einen Fall, waehrend ein Prozess weiterlaeuft.
@test "driver: ein Lauf ohne Fortschritt endet an der Zeitschranke" {
  local root
  root="$(mktemp -d)"
  mkdir -p "$root/run"
  printf '1\n' >"$root/run/draws.1"
  run bash -c "source '$DRIVER' 2>/dev/null || true
    trap - EXIT INT TERM
    RUN_DIR='$root/run'
    STALL_SECONDS=1
    sleep 20 </dev/null >/dev/null 2>&1 3>&- 4>&- & p=\$!
    WORKER_PIDS=(\$p)
    await_workers \$p || echo \"schranke=\$?\"
    kill \$p 2>/dev/null || :
    echo \"befunde=\$fail_count\""
  rm -rf "$root"
  grep -qF 'schranke=1' <<<"$output"
  grep -qF 'Noch laufend: Worker 1' <<<"$output"
  grep -qF 'befunde=1' <<<"$output"
}

# Ein Fortschritts-Ereignis setzt die Uhr zurueck — sonst roetete die Schranke jeden Lauf,
# der laenger als sie dauert, und das waere ein Sensor, der ohne Befund rot wird.
@test "driver: Fortschritt setzt die Zeitschranke zurueck" {
  local root
  root="$(mktemp -d)"
  mkdir -p "$root/run"
  printf '1\n' >"$root/run/draws.1"
  run bash -c "source '$DRIVER' 2>/dev/null || true
    trap - EXIT INT TERM
    RUN_DIR='$root/run'
    STALL_SECONDS=3
    ( sleep 2; printf '2\n' >>'$root/run/draws.1'; sleep 2 ) </dev/null >/dev/null 2>&1 3>&- 4>&- & p=\$!
    WORKER_PIDS=(\$p)
    await_workers \$p && echo 'ohne-schranke'
    echo \"befunde=\$fail_count\""
  rm -rf "$root"
  grep -qF 'ohne-schranke' <<<"$output"
  grep -qF 'befunde=0' <<<"$output"
}

# DoD (3): JEDE Zeitschranke des Treibers traegt einen Zahn. Diese hier stand seit
# slice-105 allein auf ihrem Kommentar — `grep -rln 'QUEUE_LOCK_TRIES' test/` war leer.
@test "driver: queue_take gibt an QUEUE_LOCK_TRIES auf, statt ewig zu warten" {
  local root
  root="$(mktemp -d)"
  mkdir -p "$root/run/light.lock"
  printf '1\ttest-go\tegal\n' >"$root/run/light.queue"
  printf '1\n' >"$root/run/light.cursor"
  run bash -c "source '$DRIVER' 2>/dev/null || true
    trap - EXIT INT TERM
    RUN_DIR='$root/run'
    QUEUE_LOCK_TRIES=2
    WORKER_ID=7
    queue_take light || echo \"status=\$?\""
  rm -rf "$root"
  grep -qF 'status=2' <<<"$output"
  grep -qF 'wartet seit' <<<"$output"
  grep -qF 'Worker 7' <<<"$output"
}

# --- Der Signal-Zweig ---------------------------------------------------------
# Die Disposition des Worker-Zugs ist die Vorbedingung fuer diesen ganzen Zweig: bash
# weist jedem Asynchron-Kommando ohne Job-Control SIGINT und SIGQUIT SIG_IGN zu, und eine
# bei Eintritt ignorierte Fassung faengt kein trap — die Signal-Zaehne unten mit
# `kill -INT` praeten dann einen Treiber, der das Signal nie erhaelt. Der Zahn steht an
# der Fork-Form selbst (set -m an spawn_worker), nicht an diesen Tests.
# Gefahren wird die ECHTE spawn_worker-Form — worker_main ist bewusst ein Stub, weil der
# Test die Fork-Form misst (Disposition des Subshells), nicht den Worker-Rumpf.
@test "driver: der Worker-Zug kann SIGINT fangen (kein vererbtes SIG_IGN)" {
  local root
  root="$(mktemp -d)"
  mkdir -p "$root/run"
  run bash -c "source '$DRIVER' 2>/dev/null || true
    trap - EXIT INT TERM
    ISO_ROOT='$root'; RUN_DIR='$root/run'
    worker_main() { bash -c 'trap \"echo INT-GRIFF\" INT; kill -INT \$\$; echo WEITERGELAUFEN; exit 130'; }
    spawn_worker 1 x
    wait \$! || true
    cat '$root/run/worker.1.log'"
  rm -rf "$root"
  grep -qF 'INT-GRIFF' <<<"$output"
  grep -qF 'WEITERGELAUFEN' <<<"$output"
}

# DoD (2): der Bericht eines abgebrochenen Laufs sagt nichts, was seine eigene Ausgabe
# widerlegt. Frueher loeschte der gemeinsame Handler ISO_ROOT — RUN_DIR liegt darin —,
# kehrte zurueck, und merge_report rechnete ueber ein geloeschtes Verzeichnis: „kein
# einziger Worker hat ein Zug-Protokoll hinterlassen" stand dann unter Faellen mit Urteil.
# Gefahren wird das ECHTE Signal gegen die trap-Verdrahtung des Treibers, nicht ein
# direkter Aufruf von on_signal: sonst bliebe die Verdrahtung ungeprueft.
@test "driver: ein Signal berichtet, BEVOR aufgeraeumt wird" {
  local root
  root="$(mktemp -d)"
  mkdir -p "$root/run"
  printf 'mutate: ok      fall-1\n' >"$root/run/case.1.log"
  printf '1\tfall-1\tOK\ttest-go\t1.00\n' >"$root/run/status.1"
  printf '1\n' >"$root/run/draws.1"
  run bash -c "source '$DRIVER' 2>/dev/null || true
    ISO_ROOT='$root'
    RUN_DIR='$root/run'
    TOTAL=2
    CASE_NAMES=('' fall-1 fall-2)
    kill -INT \$\$
    echo 'NACH-DEM-SIGNAL-WEITERGELAUFEN'"
  rm -rf "$root"
  [ "$status" -eq 130 ]
  grep -qF 'ohne Ergebnis geblieben: fall-2' <<<"$output"
  ! grep -qF 'kein einziger Worker hat ein Zug-Protokoll hinterlassen' <<<"$output"
  ! grep -qF 'NACH-DEM-SIGNAL-WEITERGELAUFEN' <<<"$output"
}

# --- Das Enden als Eigenschaft -------------------------------------------------
# DoD (1) sagt zu, dass ein Worker, der nicht zurueckkommt, den Lauf VON SELBST rot faerbt.
# Weder await_workers' Rueckgabewert noch stop_workers' kill-Zeilen belegen das einzeln:
# ohne die Schranke blockiert `wait` unbegrenzt, ohne die kill kehrt es auch nach
# abgelaufener Schranke nicht zurueck — getrennt gepruefte Teile sind gruen, waehrend das
# Ganze haengt. Der frueheste Entwurf dieses Tests raeumte den Testprozess selbst weg und
# maskierte damit genau die Wirkung, die er belegen sollte.
# `timeout` ist hier DETEKTOR, nicht Hilfsmittel: die Zusage ist, dass es NICHT gebraucht
# wird. Status 124 heisst, der Lauf haette ohne Hilfe von aussen nicht geendet.
@test "driver: das Einsammeln endet OHNE Hilfe von aussen" {
  local root
  root="$(mktemp -d)"
  mkdir -p "$root/run"
  printf '1\n' >"$root/run/draws.1"
  run timeout 30 bash -c "source '$DRIVER' 2>/dev/null || true
    trap - EXIT INT TERM
    RUN_DIR='$root/run'
    STALL_SECONDS=2
    sleep 45 </dev/null >/dev/null 2>&1 3>&- 4>&- & p=\$!
    WORKER_PIDS=(\$p)
    collect_workers \$p
    kill -0 \$p 2>/dev/null && echo 'WORKER-LEBT-NOCH' || echo 'worker-beendet'
    echo \"befunde=\$fail_count\""
  rm -rf "$root"
  # Beide Fassungen von `timeout`: GNU liefert 124, BusyBox 143 — im gepinnten Image ist
  # es BusyBox. Der Test fuehrt beide, damit er nicht auf einer Fassung stumm wird.
  [ "$status" -ne 124 ]
  [ "$status" -ne 143 ]
  grep -qF 'worker-beendet' <<<"$output"
  ! grep -qF 'WORKER-LEBT-NOCH' <<<"$output"
  grep -qE 'befunde=[1-9]' <<<"$output"
}

# Der Worker-Trap hatte denselben Defekt, den dieser Slice im Elternprozess behebt: EXIT,
# INT und TERM lagen auf worker_cleanup, das ZURUECKKEHRT. Ein TERM — von stop_workers
# selbst geschickt, sobald die Schranke greift — raeumte damit mitten in run_case das
# Fall-Backup weg und liess run_case danach in eine geloeschte Datei greifen: ein FALSCHES
# Fall-Urteil ohne jedes Signal von aussen.

# DoD (1) haengt an einer Zahl, die von aussen gesetzt werden kann. Ohne fail-closed-Pruefung
# schaltet eine unsinnige Vorgabe die Zusage LAUTLOS ab — gemessen: `abc` ergab 15
# Arithmetik-Fehler und null Zeitschranken-Befunde.
@test "driver: eine unsinnige MUTATE_STALL_SECONDS-Vorgabe BRICHT AB, statt die Schranke abzuschalten" {
  # Gegen eine echte Treiber-KOPIE ausserhalb des Repos: der Treiber leitet $REPO aus seinem
  # eigenen Ort ab, legt seinen Lock also im Temp-Baum an und beruehrt das Repo nicht.
  # Gefahren wird der ganze Weg — Vorgabe, Pruefung, Abbruch —, nicht nur die Pruefung:
  # eine Pruefung, die niemand ruft, ist gruen.
  local root
  root="$(mktemp -d)"
  mkdir -p "$root/harness/tools"
  cp "$DRIVER" "$root/harness/tools/mutate.sh"
  local bad
  for bad in abc 0 -5 1.5 "3 4"; do
    run env MUTATE_STALL_SECONDS="$bad" MUTATE_FORCE=1 bash "$root/harness/tools/mutate.sh"
    [ "$status" -ne 0 ]
    grep -qF 'keine Sekundenzahl' <<<"$output"
  done
  # Eine LEERE Vorgabe ist keine unsinnige: `${MUTATE_STALL_SECONDS:-900}` behandelt sie wie
  # ungesetzt und faellt auf die Vorgabe des Treibers zurueck — dasselbe Verhalten wie bei
  # MUTATE_JOBS. Der Test haelt das fest, statt es zu bestrafen.
  run env MUTATE_STALL_SECONDS="" MUTATE_FORCE=1 bash "$root/harness/tools/mutate.sh"
  ! grep -qF "keine Sekundenzahl" <<<"$output"
  # Eine gueltige Vorgabe kommt an dieser Schranke VORBEI (sonst prueft der Test nur, dass
  # der Treiber immer abbricht) und faellt erst am fehlenden Fall-Verzeichnis.
  run env MUTATE_STALL_SECONDS=42 MUTATE_FORCE=1 bash "$root/harness/tools/mutate.sh"
  [ "$status" -ne 0 ]
  ! grep -qF 'keine Sekundenzahl' <<<"$output"
  rm -rf "$root"
}
# Der Worker-Trap hatte denselben Defekt, den dieser Slice im Elternprozess behebt: EXIT, INT
# und TERM lagen auf worker_cleanup, das ZURUECKKEHRT. Das TERM schickt stop_workers selbst,
# sobald die Zeitschranke greift — der Abbruch-Pfad erzeugte damit ein FALSCHES Fall-Urteil
# ohne jedes Signal von aussen: worker_cleanup raeumt das Fall-Backup weg, verify.log liegt
# darin, und run_case las danach eine geloeschte Datei.
# Gefahren wird worker_main SELBST, damit SEINE trap-Zeilen unter Messung stehen. Ein Test,
# der die Traps eigenhaendig setzt, misst worker_on_signal und laesst die Verdrahtung frei —
# so ist der erste Entwurf dieses Zahns durch `make mutate` gefallen.
@test "driver: ein Worker unter TERM meldet KEIN Fall-Urteil" {
  local iso stub
  iso="$(mktemp -d)"; stub="$iso/bin"
  mkdir -p "$stub" "$iso/w7/repo" "$iso/run"
  # Der Sensor-Lauf des Falls dauert kurz an; das TERM trifft waehrenddessen ein und wird
  # von bash danach zugestellt — genau die Lage, in der der Handler frueher zurueckkehrte.
  printf '#!/usr/bin/env bash\nsleep 3\n' >"$stub/make"
  chmod +x "$stub/make"
  # `# files:` nennt eine Datei, die es im ECHTEN Repo gibt: run_case rechnet den
  # Host-Fingerabdruck ueber sie, bevor es den Sensor faehrt.
  # `# verify: full-smoke` haelt den Fall unter den Stufen-Zug: ein Fall mit
  # Narrow-Target wuerde den Stub nicht rufen (sensor_lauf faehrt bats/go direkt);
  # `full-smoke` bleibt die Stufe ohne Narrow-Target. `seen` traegt den Modus vor,
  # damit der faule Vorlauf hier nicht dazwischen liegt — der TERM trifft den
  # SENSOR-Lauf des Falls, nicht seinen Vorlauf.
  cp "$REPO/Makefile" "$iso/w7/repo/Makefile"
  cat >"$iso/fall.sh" <<'FALL'
#!/usr/bin/env bash
# files: Makefile
# verify: full-smoke
# expect: egal
sed -i '1i # mutiert' Makefile
FALL
  run timeout 25 env "PATH=$stub:$PATH" bash -c "source '$DRIVER' 2>/dev/null || true
    ISO_ROOT='$iso'; RUN_DIR='$iso/run'
    printf '1\tfull-smoke\t$iso/fall.sh\n' | queue_new light
    ( sleep 1; kill -TERM \$\$ ) </dev/null >/dev/null 2>&1 3>&- 4>&- &
    rc=0; worker_main 7 'full-smoke' light || rc=\$?
    echo \"NACH-DEM-WORKER-WEITERGELAUFEN status=\$rc\"" 3>&2
  local status_da="nein"
  [ -f "$iso/run/status.1" ] && status_da="ja"
  rm -rf "$iso"
  [ "$status" -eq 143 ]
  ! grep -qF 'NACH-DEM-WORKER-WEITERGELAUFEN' <<<"$output"
  [ "$status_da" = "nein" ]
}

# DoD (2): der Bericht eines abgebrochenen Laufs sagt nichts, was seine eigene Ausgabe
# widerlegt. Ein Signal, das WAEHREND des Berichts eintrifft, loeste frueher einen zweiten
# aus — gemessen `800 ok` ueber 400 Faellen mit doppelter Vollstaendigkeitszeile.
@test "driver: ein Signal wiederholt einen begonnenen Bericht NICHT" {
  local root
  root="$(mktemp -d)"
  mkdir -p "$root/run"
  printf 'mutate: ok      fall-1\n' >"$root/run/case.1.log"
  printf '1\tfall-1\tOK\ttest-go\t1.00\n' >"$root/run/status.1"
  printf '1\n' >"$root/run/draws.1"
  run bash -c "source '$DRIVER' 2>/dev/null || true
    ISO_ROOT='$root'; RUN_DIR='$root/run'
    TOTAL=1; CASE_NAMES=('' fall-1)
    BERICHT_BEGONNEN=1
    kill -INT \$\$
    echo 'NACH-DEM-SIGNAL-WEITERGELAUFEN'"
  rm -rf "$root"
  [ "$status" -eq 130 ]
  grep -qF 'wird nicht wiederholt' <<<"$output"
  ! grep -qF 'Vollstaendigkeit — ' <<<"$output"
  ! grep -qF 'NACH-DEM-SIGNAL-WEITERGELAUFEN' <<<"$output"
}

# Ein ZWEITES Signal waehrend des Berichts bricht ohne Bericht ab — und sagt das. Die Zeile
# davor hat zugesagt, dass berichtet wird; sie stillschweigend zu brechen waere eine Ausgabe,
# die ihrer eigenen widerspricht.
@test "driver: ein zweites Signal sagt, dass es OHNE Bericht abbricht" {
  local root
  root="$(mktemp -d)"
  mkdir -p "$root/run"
  run bash -c "source '$DRIVER' 2>/dev/null || true
    ISO_ROOT='$root'; RUN_DIR='$root/run'
    TOTAL=1; CASE_NAMES=('' fall-1)
    SIGNAL_SEEN=1
    kill -TERM \$\$
    echo 'NACH-DEM-SIGNAL-WEITERGELAUFEN'"
  rm -rf "$root"
  [ "$status" -eq 130 ]
  grep -qF 'zweites TERM' <<<"$output"
  grep -qF 'OHNE Bericht' <<<"$output"
  ! grep -qF 'NACH-DEM-SIGNAL-WEITERGELAUFEN' <<<"$output"
}

# --- Beleg statt Lauf (ADR-0035) ---------------------------------------------
# isolation_key_files/isolation_key sind die Bezugsmenge des Beleg-Schluessels: dieselbe
# ISOLATION_EXCLUDES-Definition wie prepare_isolation, plus die deklarierte Ausnahme
# ISOLATION_KEY_EXEMPT (`.git`). Die drei Tests unten sind die drei Zeilen der Fitness
# Function aus ADR-0035.

# Fitness-Function-Zeile 1 (bats, `make test`): jeder von prepare_isolation kopierte Pfad
# geht entweder in den Schluessel ein oder steht in der deklarierten Ausnahmeliste — ein
# dritter Fall ist rot. Beide Mengen kommen aus den ECHTEN Funktionen, nicht aus einer im
# Test nachgebauten Fassung (BEO-028): die Kopie-Seite aus einem echten
# prepare_isolation-Lauf, die Schluessel-Seite aus isolation_key_files selbst.
@test "driver: jeder von prepare_isolation kopierte Pfad geht in den Schluessel ein oder steht in der Ausnahmeliste" {
  local root dest copy key exempt diff p e matched
  root="$(mktemp -d)"
  dest="$(bash -c "source '$DRIVER' 2>/dev/null || true; prepare_isolation '$root'")"
  copy="$(cd "$dest" && find . -mindepth 1 \( -type f -o -type l \) | sed 's|^\./||' | LC_ALL=C sort -u)"
  # FAIL-CLOSED wie target_fingerprint/isolation_key im selben Skript: eine LEERE Kopie
  # macht "diff" trivial leer und die Schleife unten liefe nie — vakuaer gruen ueber der
  # leeren Menge, ohne je einen Pfad geprueft zu haben.
  [ -n "$copy" ]
  key="$(bash -c "source '$DRIVER' 2>/dev/null || true; isolation_key_files")"
  exempt="$(bash -c "source '$DRIVER' 2>/dev/null || true; printf '%s\n' \"\${ISOLATION_KEY_EXEMPT[@]}\"")"
  rm -rf "$root"
  diff="$(LC_ALL=C comm -23 <(printf '%s\n' "$copy") <(printf '%s\n' "$key" | LC_ALL=C sort -u))"
  while IFS= read -r p; do
    [ -z "$p" ] && continue
    matched=""
    while IFS= read -r e; do
      e="${e#./}"
      [ -z "$e" ] && continue
      case "$p" in
        "$e" | "$e"/*) matched=1 ;;
      esac
    done <<<"$exempt"
    if [ -z "$matched" ]; then
      echo "unerklaerter Pfad ausserhalb Schluessel UND Ausnahmeliste: $p" >&2
      return 1
    fi
  done <<<"$diff"
}

# Fitness-Function-Zeile 2 (test/mutations/262, `make mutate`): eine Mutation, die einen
# Pfad aus dem Schluessel nimmt, ohne ihn in ISOLATION_KEY_EXEMPT zu setzen, faerbt genau
# den Test oben rot — geprueft ueber `make mutate` selbst, nicht hier; dieser Kommentar ist
# der Zeiger auf den Fall, kein zweiter Wortlaut.

# --- Die Carrier-Ablage je Kopie ----------------------------------------------
# Die Isolation entzieht der Kopie den ganzen Laufzustand — und damit das
# .harness/state/bin, an dem Basis-Zug und Stufen-Zuege der Kopie ihren Carrier lesen.
# Die zwei Tests unten halten die Ablage-Schaltung (kopie_carrier am Fork-Punkt von
# isolation_kopien) an der echten Treiber-Funktion, je Kopie, und die Rezept-Seite
# einer Kopie ohne Ablage je Rezept-Befund. Die Carrier stehen wie bei der Vorabzug-
# Gruppe unten als Stubs im Fixture-Repo: das misst die Ablage-Schaltung (welche Pfade
# die Kopie erhält), nicht die Fassung der Carrier — die Fassung traegt der Fetch mit
# seiner Digest-Kette (dieselbe Grenze wie carrier_vorabzug). GRENZE am benannten Ort
# (Plan LP2): dieser bats-Ort faehrt keinen vollstaendigen `# verify: full-smoke`-Zug
# je Kopie — dass die 65 full-smoke-Faelle je Kopie am erwarteten Grund faerben, misst
# der Lauf selbst (slice-mutations-faelle-ueber-full-smoke-faerben-am-erwarteten-grund).
# · seit slice-mutate-isolation-traeger.
@test "driver: die isolierte Kopie traegt die Carrier nach der Ablage und sonst nichts aus .harness/state" {
  local iso w rest
  iso="$(mktemp -d)"
  carrier_stubs "$iso/host"
  run bash -c "source '$DRIVER' 2>/dev/null || true
    trap - EXIT INT TERM
    REPO='$iso/host'
    ISO_ROOT='$iso/iso'
    JOBS=2
    isolation_kopien"
  [ "$status" -eq 0 ]
  grep -qF '2 isolierte Kopie(n)' <<<"$output"
  for w in 1 2; do
    # Die zwei Carrier-Pfade sind gefahren aus der Kopie — nicht nur vorhanden.
    "$iso/iso/w$w/repo/.harness/state/bin/d-check" >/dev/null 2>&1
    "$iso/iso/w$w/repo/.harness/state/bin/a-check" >/dev/null 2>&1
    # .harness/state in der Kopie traegt NUR bin — kein Lock, kein Beleg-Slot, keine
    # je-Check-Key-Ablage (ADR-0116: Stempel je Fall Host-seitig); die Schlüssel-Seite
    # haelt Fitness-Zeile 1 oben, die Ablage laeuft nicht ueber prepare_isolation.
    rest="$(find "$iso/iso/w$w/repo/.harness/state" -mindepth 1 -maxdepth 1 -printf '%f\n' | LC_ALL=C sort | tr '\n' ' ')"
    [ "$rest" = "bin " ]
  done
  rm -rf "$iso"
}

@test "driver: eine Kopie ohne Carrier-Ablage bricht am Rezept-eigenen Carrier-Befund, mit Ablage liest sie ihn" {
  local iso dest stub out rc=0
  iso="$(mktemp -d)"
  stub="$iso/stub"
  carrier_stubs "$stub"
  dest="$(bash -c "source '$DRIVER' 2>/dev/null || true; prepare_isolation '$iso/w1'")"
  [ ! -e "$dest/.harness/state/bin/d-check" ]
  out="$( cd "$dest" && env -u DCHECK_CARRIER -u A_CHECK_CARRIER MAKEFLAGS= MFLAGS= make --no-print-directory docs-check-host 2>&1 )" || rc=$?
  [ "$rc" -ne 0 ]
  grep -qF '.harness/state/bin/d-check' <<<"$out"
  grep -qiE 'not found|No such file' <<<"$out"
  # Mit Ablage loest dasselbe Rezept den Carrier relativ zur Kopie und exekutiert die
  # abgelegte Binary — der Rezept-Weg, der oben am eigenen Carrier-Befund brach, laeuft
  # ohne jeden Carrier-Befund durch. Das misst die AUFOESUNG (der Stub fuehrt nichts),
  # nicht den Gate-Ausgang — den traegt der echte Carrier am echten Lauf (make gates).
  rm -rf "$dest/.harness/state"
  mkdir -p "$dest/.harness/state"
  cp -a "$stub/.harness/state/bin" "$dest/.harness/state/bin"
  out="$( cd "$dest" && env -u DCHECK_CARRIER -u A_CHECK_CARRIER MAKEFLAGS= MFLAGS= make --no-print-directory docs-check-host 2>&1 )" || rc=$?
  grep -qF 'carrier-stub 1' <<<"$out"
  ! grep -qiE 'not found|No such file' <<<"$out"
  rm -rf "$iso"
}

@test "driver: die Carrier-Ablage bricht laut ab, wenn der Host die Quelle nicht traegt" {
  local iso
  iso="$(mktemp -d)"
  run bash -c "source '$DRIVER' 2>/dev/null || true
    trap - EXIT INT TERM
    REPO='$iso/host'
    ISO_ROOT='$iso/iso'
    JOBS=1
    isolation_kopien"
  [ "$status" -ne 0 ]
  grep -qF 'die Carrier-Ablage je Kopie hat keine Quelle' <<<"$output"
  rm -rf "$iso"
}

# Fitness-Function-Zeile 3 (bats, `make test`): der Schluessel reagiert auf den Inhalt, den
# er hasht — sonst waere ein "unveraendert" ein Rechen-Artefakt statt einer Messung.
@test "driver: isolation_key bewegt sich mit dem Inhalt, den er hasht" {
  local tmp a b
  tmp="$(mktemp -d)"
  printf 'eins\n' >"$tmp/datei.txt"
  a="$(bash -c "source '$DRIVER' 2>/dev/null || true; REPO='$tmp'; isolation_key")"
  printf 'zwei\n' >"$tmp/datei.txt"
  b="$(bash -c "source '$DRIVER' 2>/dev/null || true; REPO='$tmp'; isolation_key")"
  rm -rf "$tmp"
  [ -n "$a" ]
  [ "$a" != "$b" ]
}

# Fitness-Function-Zeile 3, zweiter Teil (bats, `make test`): ein Lauf mit mindestens
# einem Befund hinterlaesst KEINEN Beleg — auch nicht, wenn schon einer zum SELBEN
# Schluessel dastand (moeglich unter MUTATE_FORCE ueber unveraendertem Baum). Gegenprobe:
# fail_count=0 schreibt den Beleg. GEMESSEN IST NUR finalize_belief ISOLIERT — dass main()
# an ihrem einzigen Aufrufort, als dessen letzte Anweisung, tatsaechlich genauso aufruft,
# UND dass kein Ausgang DAVOR einen bestehenden Beleg unbehandelt laesst, prueft dieser
# Test-Block nicht; dafuer stehen die main()-Tests darunter.
@test "driver: finalize_belief schreibt den Beleg NUR bei fail_count=0" {
  local tmp
  tmp="$(mktemp -d)"
  run bash -c "source '$DRIVER' 2>/dev/null || true
    BELIEF='$tmp/mutate-passed.key'
    fail_count=0
    finalize_belief schluessel-abc"
  [ "$status" -eq 0 ]
  [ "$(cat "$tmp/mutate-passed.key")" = "schluessel-abc" ]
  rm -rf "$tmp"
}

@test "driver: ein Lauf mit Befund hinterlaesst keinen Beleg (auch keinen stehengebliebenen)" {
  local tmp
  tmp="$(mktemp -d)"
  printf 'alter-schluessel\n' >"$tmp/mutate-passed.key"
  run bash -c "source '$DRIVER' 2>/dev/null || true
    BELIEF='$tmp/mutate-passed.key'
    fail_count=1
    finalize_belief schluessel-abc"
  [ "$status" -eq 0 ]
  [ ! -f "$tmp/mutate-passed.key" ]
  rm -rf "$tmp"
}

# Der Beleg-Slot ist EIN Slot, keiner je Schluessel: finalize_belief steht als LETZTE
# Anweisung von main(), und jeder `exit`-Pfad DAVOR (leeres Fall-Set, Fingerabdruck,
# unbekannter Modus, require_isolated, der GRUEN-VORLAUF — der Docker-Cache-Fall aus
# ADR-0035 Festlegung 4 — und `on_signal`) muss einen bestehenden Beleg sofort entwerten,
# bevor er `main()` verlaesst — sonst ueberlebt ein Beleg genau den Lauf, der ihn
# widerlegt: ein erzwungener Lauf, der nach der Beleg-Pruefung rot abbricht, liesse den
# ALTEN Beleg stehen, und der naechste UNERZWUNGENE Aufruf meldete faelschlich
# "unveraendert", Exit 0. Dieser Test trifft NICHT die isolierte Funktion, sondern die
# ECHTE main()-Verdrahtung: er startet `mutate.sh` zweimal als eigenen Prozess, braucht
# kein Docker — der gewaehlte Abbruch (unbekannter `# verify:`-Modus) liegt vor jeder
# Isolations-Kopie und jedem Sensor-Lauf.
@test "driver: main() loescht einen bestehenden Beleg SOFORT, wenn der Lauf danach abbricht (kein Ueberleben)" {
  local fake
  fake="$(mktemp -d)"
  mkdir -p "$fake"/{harness/tools,test/mutations,.harness/state,bin}
  cp "$DRIVER" "$fake/harness/tools/mutate.sh"
  printf '%s\n' '#!/usr/bin/env bash' '# files: datei.txt' '# expect: irgendwas' \
    '# verify: unbekannter-modus' 'set -euo pipefail' 'true' >"$fake/test/mutations/01-demo.sh"
  printf 'inhalt\n' >"$fake/datei.txt"
  # Der Vorabzug haelt die Carrier an JEDEM Lauf: ohne sie stuende dieser Test an
  # einem Umgebungs-Befund (Exit 4, Beleg unberuehrt) statt an seinem Gegenstand
  # (Entwertung am unbekannten Modus).
  carrier_stubs "$fake"
  # make-Stub auf dem PATH: die Umgebungs-Vorbedingung steht im main-Einstieg, der
  # Inventar-Check wird hier gruen gefahrt, damit der Abbruch am Gegenstand des Tests
  # (Entwertung, Sperre) faellt und nicht an der Werkzeug-Umgebung.
  printf '#!/usr/bin/env bash\nexit 0\n' >"$fake/bin/make"
  chmod +x "$fake/bin/make"
  bash -c "source '$fake/harness/tools/mutate.sh' 2>/dev/null || true; isolation_key" \
    >"$fake/.harness/state/mutate-passed.key"
  [ -s "$fake/.harness/state/mutate-passed.key" ]

  run env "PATH=$fake/bin:$PATH" MUTATE_FORCE=1 bash "$fake/harness/tools/mutate.sh"
  [ "$status" -eq 1 ]
  [ ! -f "$fake/.harness/state/mutate-passed.key" ]

  # Ohne Force: der zweite Lauf misst die unveraenderte Folgelage — der geloeschte
  # Beleg entlastet nicht, der Lauf faellt an der Vollauf-Sperre statt zu ueberspringen
  # ('Kein Fall-Lauf' traegt nur der Uebersprung).
  run env "PATH=$fake/bin:$PATH" bash "$fake/harness/tools/mutate.sh"
  [ "$status" -eq 1 ]
  ! grep -qF 'Kein Fall-Lauf' <<<"$output"
  grep -qF 'ohne MUTATE_CASES faehrt hier kein Vollauf' <<<"$output"
  rm -rf "$fake"
}

# Der Uebersprung ist DREITEILIG (Bedingung 6 im Kopf: "NUR bei exaktem Schluessel-Treffer"):
# kein MUTATE_FORCE, eine Beleg-Datei liegt vor, UND ihr Inhalt entspricht dem aktuellen
# belief_key. Die ersten zwei Teile deckt der Test oben (keine Datei -> kein Uebersprung) und
# der volle main()-Lauf ohnehin (kein belief_key ohne Isolationskopie); der DRITTE, der
# Gleichheits-Vergleich selbst, ist ohne diesen Test unbewacht — eine Beleg-Datei mit
# beliebigem Inhalt genuegte dann fuer den Uebersprung. Dieser Test legt eine Beleg-Datei mit
# einem Inhalt an, der zu KEINEM berechenbaren Schluessel passt, und verlangt, dass der
# unerzwungene Lauf trotzdem voll faehrt statt "unveraendert" zu melden.
@test "driver: main() ueberspringt NUR bei einem Beleg, der dem aktuellen Schluessel entspricht" {
  local fake
  fake="$(mktemp -d)"
  mkdir -p "$fake"/{harness/tools,test/mutations,.harness/state,bin}
  cp "$DRIVER" "$fake/harness/tools/mutate.sh"
  printf '%s\n' '#!/usr/bin/env bash' '# files: datei.txt' '# expect: irgendwas' \
    '# verify: unbekannter-modus' 'set -euo pipefail' 'true' >"$fake/test/mutations/01-demo.sh"
  # make-Stub auf dem PATH: dieselbe Begruendung wie im Test darueber — der
  # Inventar-Check wird gruen gefahrt, der Abbruch faellt am Gegenstand des Tests.
  printf '#!/usr/bin/env bash\nexit 0\n' >"$fake/bin/make"
  chmod +x "$fake/bin/make"
  printf 'inhalt\n' >"$fake/datei.txt"
  printf 'VOELLIG-FALSCHER-SCHLUESSEL\n' >"$fake/.harness/state/mutate-passed.key"
  # Der Vorabzug haelt die Carrier an JEDEM Lauf: ohne sie stuende der falsche
  # Schluessel an einem Umgebungs-Befund (Exit 4) statt an der Vollauf-Sperre.
  carrier_stubs "$fake"

  # Ohne Force und ohne Filter: genau diese Aufrufform erreicht den Schluesselvergleich,
  # den der Testname behauptet — ein Force oder eine Sperre davor wuerde ihn
  # kursschliessen. Der falsche Schluessel entlastet nicht: der Lauf faellt an der
  # Vollauf-Sperre statt zu ueberspringen ('Kein Fall-Lauf' traegt nur der Uebersprung).
  run env "PATH=$fake/bin:$PATH" bash "$fake/harness/tools/mutate.sh"
  [ "$status" -eq 1 ]
  ! grep -qF 'Kein Fall-Lauf' <<<"$output"
  grep -qF 'ohne MUTATE_CASES faehrt hier kein Vollauf' <<<"$output"
  rm -rf "$fake"
}

# --- Teillauf: MUTATE_CASES ----------------------------------------------------
# Der Filter und der Beleg-Slot werden am ECHTEN main() gemessen — der Treiber laeuft als
# eigener Prozess gegen ein kleines Fake-Repo, `make` ist ein Stub auf $PATH (kein Docker).
# Repo, Stub und TMPDIR liegen unter EINER Wurzel, aber nur das Repo unter `repo/`: der
# Schluessel des Belegs deckt alles im Repo, und die Isolation darf nicht darin liegen.
# Der Stub faerbt `make test` rot, sobald `datei.txt` „mutiert" traegt; der Fall 01-ok
# mutiert diese Datei (ok), 02-befund mutiert `andere.txt` (der Stub bleibt gruen, also
# Befund), 03-ungewaehlt ist nur da, um ein Verkleinern des Laufs sichtbar zu machen.
# tl_case legt einen Fall <1> an, der <2> mutiert und dessen Waechter <3> heisst.
tl_case() {
  printf '%s\n' '#!/usr/bin/env bash' "# files: $2" "# expect: $3" '# verify: test' \
    'set -euo pipefail' "sed -i 's/inhalt/mutiert/' $2" >"$TL_FAKE/test/mutations/$1.sh"
}

teillauf_fake() {
  TL_ROOT="$(mktemp -d)"
  TL_FAKE="$TL_ROOT/repo"
  mkdir -p "$TL_FAKE"/{harness/tools,test/mutations,.harness/state} "$TL_ROOT/bin" "$TL_ROOT/tmp"
  cp "$DRIVER" "$TL_FAKE/harness/tools/mutate.sh"
  tl_case 01-ok datei.txt erwartet-x
  tl_case 02-befund andere.txt erwartet-y
  tl_case 03-ungewaehlt datei.txt erwartet-z
  printf 'inhalt\n' >"$TL_FAKE/datei.txt"
  printf 'inhalt\n' >"$TL_FAKE/andere.txt"
  carrier_stubs "$TL_FAKE"
  # Der Inventar-Fixture fuer TL_UMGEBUNG_BEFUND: das reale Inventar mit einem
  # abweichenden exakt-Soll fuer go — der Check liefert die reale Umgebungs-
  # Befund-Zeile (Werkzeug · Soll · Ist), nicht eine nachgebaute. Die Ableitung
  # an der Pin-Stelle bleibt unberuehrt: das Soll wird je Lauf gegen 99.99.0
  # gesetzt, unabhaengig vom aktuellen GO_VERSION.
  sed 's@^go|exakt|pflicht|abgeleitet:[0-9.]*@go|exakt|pflicht|abgeleitet:99.99.0@' \
    "$REPO/harness/tools/environment-inventory.txt" >"$TL_ROOT/inventar-befund.txt"
  cat >"$TL_ROOT/bin/make" <<'STUB'
#!/usr/bin/env bash
if [ -n "${TL_MAKE_LOG:-}" ]; then printf '%s\n' "$*" >>"$TL_MAKE_LOG"; fi
if [ -n "${TL_UMGEBUNG_BEFUND:-}" ]; then
  for a in "$@"; do
    if [ "$a" = "environment-check" ]; then
      exec bash "__REPO__/harness/tools/environment-check.sh" --inventar "__FIXTURE__"
    fi
  done
fi
for a in "$@"; do
  if [ "$a" = "-n" ]; then echo "docker build ."; exit 0; fi
done
if grep -q mutiert datei.txt 2>/dev/null; then echo "not ok 1 erwartet-x"; exit 1; fi
exit 0
STUB
  chmod +x "$TL_ROOT/bin/make"
  sed -i "s@__REPO__@$REPO@; s@__FIXTURE__@$TL_ROOT/inventar-befund.txt@" "$TL_ROOT/bin/make"
  # bats-Stub fuer die Narrow-Zuege der `# verify: test-bats`-Faelle: rot genau dann,
  # wenn der make-Stub rot waere (datei.txt traegt „mutiert“), mit dem Filter im
  # Text der `not ok`-Zeile — so liest form_matched den Erwartungs-Namen am selben
  # Zug, den der Sensor-Zug faehrt.
  cat >"$TL_ROOT/bin/bats" <<'BATSSTUB'
#!/usr/bin/env bash
if grep -q mutiert datei.txt 2>/dev/null; then printf 'not ok 1 Befund am Filter (%s)\n' "$2"; exit 1; fi
printf 'ok 1 vorlauf-gruen\n'
BATSSTUB
  chmod +x "$TL_ROOT/bin/bats"
  tl_probe mktemp cp tar
  TL_KEY="$(bash -c "source '$TL_FAKE/harness/tools/mutate.sh' 2>/dev/null || true; isolation_key")"
  [ -n "$TL_KEY" ]
}

# tl_probe legt fuer jedes Programm <1…> einen Wrapper auf dem Stub-PATH an, der den Aufruf in
# $TL_ROOT/probe.log protokolliert und an das echte Programm weiterreicht. Mit dem Protokoll
# ist eine Isolationskopie (mktemp, cp, tar) auch dann sichtbar, wenn der Treiber sie beim
# Ausstieg wieder wegraeumt.
tl_probe() {
  local c real
  for c in "$@"; do
    real="$(command -v "$c")"
    printf '%s\n' '#!/usr/bin/env bash' "echo \"$c \$*\" >>'$TL_ROOT/probe.log'" "exec '$real' \"\$@\"" \
      >"$TL_ROOT/bin/$c"
    chmod +x "$TL_ROOT/bin/$c"
  done
}

# tl_ohne_kopie ist wahr, wenn der Treiber weder mktemp noch cp noch tar gerufen hat; sonst
# nennt es die Aufrufe auf Deskriptor 3.
tl_ohne_kopie() {
  if [ -s "$TL_ROOT/probe.log" ]; then
    echo "vor der Pruefung wurde kopiert oder ein Verzeichnis angelegt; Aufrufe:" >&3
    cat "$TL_ROOT/probe.log" >&3
    return 1
  fi
}

# carrier_stubs legt die zwei Carrier der Treiber-Schaltung (ADR-0109) ins Fixture-Repo <1>:
# je Pfad ein ausfuehrbares Binary, das an der Probe des Vorabzugs antwortet. Ohne sie
# staende jeder Treiber-Lauf des Fixtures an einem Carrier-Fehlschlag statt an seinem
# Gegenstand — der Vorabzug haelt beide Pfade an JEDEM Lauf.
carrier_stubs() {
  local bin="$1/.harness/state/bin"
  mkdir -p "$bin"
  printf '%s\n' '#!/usr/bin/env bash' 'echo "carrier-stub 1"' >"$bin/d-check"
  printf '%s\n' '#!/usr/bin/env bash' 'echo "carrier-stub 1"' >"$bin/a-check"
  chmod +x "$bin/d-check" "$bin/a-check"
}

teillauf() {
  # $1: Wert von MUTATE_CASES; der Treiber laeuft mit einem Worker im Stub-PATH.
  run env "PATH=$TL_ROOT/bin:$PATH" MUTATE_JOBS=1 "TMPDIR=$TL_ROOT/tmp" "MUTATE_CASES=$1" \
    bash "$TL_FAKE/harness/tools/mutate.sh"
}

# vollauf faehrt den Treiber ohne MUTATE_CASES: den vollen Lauf ueber allen Faellen des Fake-Repos.
# MUTATE_FORCE=1 ist die ausdrueckliche Zustimmung zum lokalen Vollauf, die der Treiber
# ohne MUTATE_CASES verlangt (Vollauf-Sperre in main); sie aendert nichts an dem, was diese
# Tests messen — Beleg-Slot und Bericht des vollen Laufs.
vollauf() {
  run env "PATH=$TL_ROOT/bin:$PATH" MUTATE_JOBS=1 "TMPDIR=$TL_ROOT/tmp" MUTATE_FORCE=1 \
    bash "$TL_FAKE/harness/tools/mutate.sh"
}

@test "driver: MUTATE_CASES mit unbekanntem Namen bricht ab, nennt den Namen, kopiert nichts" {
  teillauf_fake
  printf 'stehender-beleg\n' >"$TL_FAKE/.harness/state/mutate-passed.key"
  teillauf '01-ok gibt-es-nicht'
  [ "$status" -eq 1 ]
  grep -qF "mutate: ABBRUCH — MUTATE_CASES nennt einen unbekannten Fall: 'gibt-es-nicht'" <<<"$output"
  tl_ohne_kopie
  [ -z "$(ls -A "$TL_ROOT/tmp")" ]
  [ "$(cat "$TL_FAKE/.harness/state/mutate-passed.key")" = "stehender-beleg" ]
  rm -rf "$TL_ROOT"
}

# Ein Name mit `/` ist nie ein Fall-Name: der Pfad-Zweig von select_cases weist auch
# `../mutations/01-ok` ab, das gegen `<Fall-Verzeichnis>/<name>.sh` zu einer echten Datei
# aufloest. Die Meldung mit dem Punkt am Ende ist die dieses Zweigs, die der Datei-Pruefung
# endet auf `(keine Datei …)`.
@test "driver: MUTATE_CASES mit Pfad-Form ist kein Fall-Name und bricht ab, bevor kopiert wird" {
  teillauf_fake
  printf 'stehender-beleg\n' >"$TL_FAKE/.harness/state/mutate-passed.key"
  teillauf '../mutations/01-ok'
  [ "$status" -eq 1 ]
  if ! grep -qF "mutate: ABBRUCH — MUTATE_CASES nennt einen unbekannten Fall: '../mutations/01-ok'." <<<"$output"; then
    echo "die Meldung des Pfad-Zweigs fehlt; die Ausgabe lautet:" >&3
    echo "$output" | grep 'MUTATE_CASES' >&3 || echo "(keine Zeile mit MUTATE_CASES)" >&3
    false
  fi
  tl_ohne_kopie
  [ "$(cat "$TL_FAKE/.harness/state/mutate-passed.key")" = "stehender-beleg" ]
  rm -rf "$TL_ROOT"
}

# Gegenprobe der Sperren-Tests: der Protokoll-Wrapper sieht die Kopie, die ein Teillauf nach
# der Pruefung anlegt — erst damit belegt ein leeres Protokoll der Sperren-Tests, dass dort
# nicht kopiert wurde.
@test "driver: die Probe sieht die Isolationskopie, die ein gueltiger Teillauf anlegt" {
  teillauf_fake
  teillauf '01-ok'
  [ "$status" -eq 0 ]
  [ "$(grep -c '^mktemp ' "$TL_ROOT/probe.log")" -ge 1 ]
  [ "$(grep -c '^tar ' "$TL_ROOT/probe.log")" -ge 1 ]
  rm -rf "$TL_ROOT"
}

@test "driver: MUTATE_CASES gesetzt, aber leer, bricht ab statt den vollen Lauf zu fahren" {
  teillauf_fake
  local v
  for v in "" "   "; do
    teillauf "$v"
    [ "$status" -eq 1 ]
    grep -qF 'mutate: ABBRUCH — MUTATE_CASES ist gesetzt, nennt aber keinen Fall' <<<"$output"
    tl_ohne_kopie
    [ -z "$(ls -A "$TL_ROOT/tmp")" ]
  done
  rm -rf "$TL_ROOT"
}

@test "driver: MUTATE_CASES mit doppeltem Namen bricht ab und nennt den Namen" {
  teillauf_fake
  teillauf '01-ok 02-befund 01-ok'
  [ "$status" -eq 1 ]
  grep -qF "mutate: ABBRUCH — MUTATE_CASES nennt '01-ok' mehrfach" <<<"$output"
  tl_ohne_kopie
  [ -z "$(ls -A "$TL_ROOT/tmp")" ]
  rm -rf "$TL_ROOT"
}

# Der Filter ist eine ausdrueckliche Anfrage: er faehrt auch dann, wenn der Beleg zum
# AKTUELLEN Schluessel steht — der Uebersprung greift nur ohne Filter. Gemessen wird, dass
# der Fall lief (seine ok-Zeile) und nur er (03 steht nicht in der Ausgabe).
@test "driver: ein Teillauf faehrt trotz stehendem Beleg zum aktuellen Schluessel" {
  teillauf_fake
  printf '%s\n' "$TL_KEY" >"$TL_FAKE/.harness/state/mutate-passed.key"
  teillauf '01-ok'
  [ "$status" -eq 0 ]
  [ "$(grep -cF 'Kein Fall-Lauf' <<<"$output")" -eq 0 ]
  grep -qE 'mutate: ok +01-ok ' <<<"$output"
  [ "$(grep -cF '03-ungewaehlt' <<<"$output")" -eq 0 ]
  rm -rf "$TL_ROOT"
}

# --- SKIP-Lesung (ADR-0116 Festlegung 4, geteilte Konsum-Lesung) --------------
#
# skip_fixture baut auf teillauf_fake auf und legt die Lesung-Werkzeuge samt
# Makefile-Stelle: skip_fahrende loest den Satzerzeuger am Wurzel-Pfad des
# Treibers (TL_FAKE) — ohne ihn liest die Lesung fail-closed als „faehrt“
# (eigener Waechter unten). Die Schluessel- und Stempel-Ablage liest derselbe
# Satzerzeuger, kein zweiter Massstab. Fall-Anlagen der fuenf Skip-Formen:
# test/mutations/885…889 · MR-071/090. Der Wache-Block der
# Reihenfolge-Kopplung — die Basis-Zug-Meldung nennt nur die Stufen der
# fahrenden Faelle — traegt die drei Faelle am Ende dieser Gruppe; der
# Filter-Entzug am echten Quell-Bestand liegt in
# test/mutations/894-vorlauf-modi-nur-fahrende.sh.
skip_fixture() {
  teillauf_fake
  cp "$REPO/harness/tools/mutate-keys.sh" "$REPO/harness/tools/gates-keys.sh" \
    "$REPO/harness/tools/full-smoke-skip.sh" \
    "$REPO/harness/tools/full-smoke-varianten.sh" "$TL_FAKE/harness/tools/"
  printf 'record-gates: test ci-lint shell-lint\n' >"$TL_FAKE/Makefile"
}

# skip_checkkey <klasse> — die Frisch-Rechnung des je-Check-Keys und ihre Ablage
# (dieselbe Lesung wie der Konsum).
skip_checkkey() {
  local frisch
  frisch="$(bash "$TL_FAKE/harness/tools/gates-keys.sh" --wurzel "$TL_FAKE" key "$1")"
  printf '%s\n' "$frisch" >"$TL_FAKE/.harness/state/gates-passed-$1.key"
}

# skip_stempel <stamm> — ein formaler je-Fall-Rot-Stempel ueber der Menge des Falls.
skip_stempel() {
  local frisch
  frisch="$(bash "$TL_FAKE/harness/tools/mutate-keys.sh" --wurzel "$TL_FAKE" hash "$1")"
  printf 'fall %s\nwaechter test\npruefgegenstand %s\n' "$1" "$frisch" \
    >"$TL_FAKE/.harness/state/mutate-rot-$1.key"
}

@test "driver: SKIP-Lesung — ein gedeckter Fall skippt, der ungedeckte faehrt" {
  skip_fixture
  skip_checkkey test
  skip_stempel 01-ok
  teillauf '01-ok 02-befund'
  [ "$status" -eq 1 ]
  grep -qF 'mutate: SKIP 1 von 2' <<<"$output"
  grep -qF 'Die geskippeten Faelle misst dieser Lauf NICHT' <<<"$output"
  if grep -qE '^mutate: ok +01-ok ' <<<"$output"; then
    echo "01-ok lief, obwohl sein Stempel und der je-Check-Key der Klasse decken" >&3
    return 1
  fi
  grep -qE 'BEFUND +02-befund' <<<"$output"
  rm -rf "$TL_ROOT"
}

@test "driver: SKIP-Lesung — ein Stempel ohne gedeckten je-Check-Key faehrt" {
  skip_fixture
  skip_stempel 01-ok
  teillauf '01-ok'
  [ "$status" -eq 0 ]
  grep -qE '^mutate: ok +01-ok ' <<<"$output"
  [ "$(grep -cF 'mutate: SKIP' <<<"$output")" -eq 0 ]
  # die Klasse-Bindung steht, aber der Pruefgegenstand des Stempels driftet
  skip_checkkey test
  local frisch alt
  frisch="$(bash "$TL_FAKE/harness/tools/mutate-keys.sh" --wurzel "$TL_FAKE" hash 01-ok)"
  alt="${frisch:0:40}000000000000000000000000"
  printf 'fall 01-ok\nwaechter test\npruefgegenstand %s\n' "$alt" \
    >"$TL_FAKE/.harness/state/mutate-rot-01-ok.key"
  teillauf '01-ok'
  [ "$status" -eq 0 ]
  grep -qE '^mutate: ok +01-ok ' <<<"$output"
  rm -rf "$TL_ROOT"
}

@test "driver: SKIP-Lesung — ein fehlender Stempel faehrt" {
  skip_fixture
  skip_checkkey test
  teillauf '01-ok 02-befund'
  [ "$status" -eq 1 ]
  grep -qE '^mutate: ok +01-ok ' <<<"$output"
  grep -qE 'BEFUND +02-befund' <<<"$output"
  [ "$(grep -cF 'mutate: SKIP' <<<"$output")" -eq 0 ]
  rm -rf "$TL_ROOT"
}

@test "driver: MUTATE_FORCE=1 re-faerbt alles — der deckende Fall faehrt" {
  skip_fixture
  skip_checkkey test
  skip_stempel 01-ok
  run env "PATH=$TL_ROOT/bin:$PATH" MUTATE_JOBS=1 "TMPDIR=$TL_ROOT/tmp" \
    MUTATE_FORCE=1 MUTATE_CASES='01-ok' \
    bash "$TL_FAKE/harness/tools/mutate.sh"
  [ "$status" -eq 0 ]
  grep -qE '^mutate: ok +01-ok ' <<<"$output"
  [ "$(grep -cF 'mutate: SKIP' <<<"$output")" -eq 0 ]
  rm -rf "$TL_ROOT"
}

@test "driver: SKIP-Lesung — ein leerer Stempel-Bestand liest allesfaehrend, kein Fehler" {
  skip_fixture
  teillauf '01-ok 02-befund'
  [ "$status" -eq 1 ]
  grep -qE '^mutate: ok +01-ok ' <<<"$output"
  grep -qE 'BEFUND +02-befund' <<<"$output"
  [ "$(grep -cF 'mutate: SKIP' <<<"$output")" -eq 0 ]
  [ "$(grep -cF 'Deckungs-Lesung brach' <<<"$output")" -eq 0 ]
  rm -rf "$TL_ROOT"
}

@test "driver: SKIP-Lesung — decken alle genannten Faelle, endet der Lauf ohne Fall-Lauf" {
  skip_fixture
  skip_checkkey test
  skip_stempel 01-ok
  teillauf '01-ok'
  [ "$status" -eq 0 ]
  grep -qF 'alle genannten Faelle decken; kein Fall-Lauf.' <<<"$output"
  grep -qF 'mutate: MUTATE_FORCE=1 re-faerbt alles' <<<"$output"
  grep -qF 'Die geskippeten Faelle misst dieser Lauf NICHT' <<<"$output"
  # Der Carrier-Schlüssel liest (tar auf dem Vorabzug) vor dem Ausgang; eine
  # Isolationskopie (mktemp je Kopie) entsteht trotzdem nicht.
  [ "$(grep -c '^mktemp ' "$TL_ROOT/probe.log")" -eq 0 ]
  rm -rf "$TL_ROOT"
}

@test "driver: SKIP-Lesung — bricht die Lesung, fahren alle genannten Faelle laut" {
  teillauf_fake
  teillauf '01-ok'
  [ "$status" -eq 0 ]
  grep -qF 'Deckungs-Lesung brach — alle genannten Faelle fahren' <<<"$output"
  grep -qE '^mutate: ok +01-ok ' <<<"$output"
  rm -rf "$TL_ROOT"
}

# vorlauf_fall legt den Fall 04-vorlauf an — der einzige `# verify: test-bats`-Fall
# des Fake-Repos, darum der einzige mit einem Narrow-Zug (bats-Stub) und dem
# Ein-Stufen-Modus des Vorlaufs; tl_case traegt alle `# verify: test`.
vorlauf_fall() {
  printf '%s\n' '#!/usr/bin/env bash' '# files: datei.txt' '# expect: vorlauf-befund-waechter' \
    '# verify: test-bats' 'set -euo pipefail' "sed -i 's/inhalt/mutiert/' datei.txt" \
    >"$TL_FAKE/test/mutations/04-vorlauf.sh"
}

# Reihenfolge-Kopplung: die Skip-Lesung steht in main() vor der used_modes-Ableitung,
# darum traegt die Basis-Zug-Meldung nur die Stufen der FAHRENDEN Faelle. Der
# deckende Fall (01-ok, Stufe test) traegt den Vorlauf nicht. Die zwei Mess-Faelle
# darunter fahren beide Entzug-Formen am Fixture-Treiber (je Lauf aus dem
# Quell-Bestand kopiert); der Filter-Entzug am echten Bestand ist die Fall-Anlage
# test/mutations/894-vorlauf-modi-nur-fahrende.sh — sie faerbt den Happy-Fall rot.
@test "driver: SKIP-Lesung — der Vorlauf nennt nur die Stufen der fahrenden Faelle" {
  skip_fixture
  # Der Fall liegt vor der Key-Rechnung: der je-Check-Key liest beim Konsum frisch
  # gegen den Baum, ein spaeter angelegter Fall bricht die Deckung des Stempels.
  vorlauf_fall
  skip_checkkey test
  skip_stempel 01-ok
  teillauf '01-ok 04-vorlauf'
  [ "$status" -eq 0 ]
  grep -qF 'mutate: SKIP 1 von 2' <<<"$output"
  [ "$(grep -cF 'mutate: Basis-Zug einmal vor dem Fork' <<<"$output")" -eq 1 ]
  grep -qF 'mutate: Basis-Zug einmal vor dem Fork (Kopie 1) — test-bats, keine Mutation' <<<"$output"
  rm -rf "$TL_ROOT"
}

@test "driver: SKIP-Lesung — entzieht man den Filter, faehrt der deckende Fall mit und der Vorlauf waechst" {
  skip_fixture
  vorlauf_fall
  # Entzug-Form 1: die Zuweisung des gefilterten Fall-Satzes entfaellt, der Fall-Satz
  # bleibt die gewaehlte Menge — der deckende Fall laeuft und seine Stufe test
  # waechst in die Basis-Zug-Meldung (mit test-go; Faecher von used_modes).
  # Umformung vor der Key-Rechnung; der Konsum liest sie frisch gegen den Baum.
  sed -i "s,cases=(\"\${verbleib\[@\]}\"),true," "$TL_FAKE/harness/tools/mutate.sh"
  skip_checkkey test
  skip_stempel 01-ok
  teillauf '01-ok 04-vorlauf'
  [ "$status" -eq 0 ]
  grep -qF 'mutate: SKIP 1 von 2' <<<"$output"
  grep -qF 'mutate: Basis-Zug einmal vor dem Fork (Kopie 1) — test-bats test-go, keine Mutation' <<<"$output"
  grep -qE '^mutate: ok +01-ok ' <<<"$output"
  rm -rf "$TL_ROOT"
}

@test "driver: SKIP-Lesung — steht die Lesung hinter der used_modes-Ableitung, waechst der Vorlauf" {
  skip_fixture
  vorlauf_fall
  # Entzug-Form 2: der skip-lesung-Block wandert zwischen den heavy_lines-printf,
  # hinter die used_modes-Ableitung. Die Lesung liest wie zuvor (SKIP 1 von 2), aber
  # der Fall-Satz wird erst zugewiesen, wenn die Modus-Menge schon aus beiden Faellen
  # abgeleitet und die Warteschlange verteilt ist — die Meldung waechst um die Stufen
  # des entzogenen Falls. Umformung vor der Key-Rechnung, wie in der Form darueber.
  awk '
    hold == 0 && index($0, "  if [ -z \"${MUTATE_FORCE:-}\" ]; then") == 1 { hold = 1 }
    hold == 1 { blk = blk $0 "\n"; if ($0 == "  fi") hold = 2; next }
    hold == 2 && $0 ~ /queue_new heavy/ { printf "%s", blk; hold = 0; print; next }
    { print }
  ' "$TL_FAKE/harness/tools/mutate.sh" >"$TL_FAKE/harness/tools/mutate.sh.neu" \
    && mv "$TL_FAKE/harness/tools/mutate.sh.neu" "$TL_FAKE/harness/tools/mutate.sh"
  skip_checkkey test
  skip_stempel 01-ok
  teillauf '01-ok 04-vorlauf'
  [ "$status" -eq 0 ]
  grep -qF 'mutate: SKIP 1 von 2' <<<"$output"
  grep -qF 'mutate: Basis-Zug einmal vor dem Fork (Kopie 1) — test-bats test-go, keine Mutation' <<<"$output"
  grep -qE '^mutate: ok +01-ok ' <<<"$output"
  rm -rf "$TL_ROOT"
}

@test "driver: ein Teillauf schreibt den Beleg-Slot nie" {
  teillauf_fake
  [ ! -e "$TL_FAKE/.harness/state/mutate-passed.key" ]
  teillauf '01-ok'
  [ "$status" -eq 0 ]
  grep -qE 'mutate: 1 ok, 0 Befund' <<<"$output"
  [ ! -e "$TL_FAKE/.harness/state/mutate-passed.key" ]
  rm -rf "$TL_ROOT"
}

@test "driver: ein Teillauf mit Befund laesst einen stehenden Beleg byte-gleich stehen" {
  teillauf_fake
  printf 'stehender-beleg\nzweite-zeile\n' >"$TL_FAKE/.harness/state/mutate-passed.key"
  cp "$TL_FAKE/.harness/state/mutate-passed.key" "$TL_ROOT/vorher.key"
  teillauf '01-ok 02-befund'
  [ "$status" -eq 1 ]
  grep -qE 'BEFUND +02-befund' <<<"$output"
  grep -qF 'mutate: TEILLAUF 2 von 3 — kein Beleg' <<<"$output"
  cmp "$TL_ROOT/vorher.key" "$TL_FAKE/.harness/state/mutate-passed.key"
  rm -rf "$TL_ROOT"
}

# `TEILLAUF … kein Beleg` ist die Zeile, die ein Leser statt eines Belegs zitieren koennte;
# der Test liest die AUSGABE eines gruenen Teillaufs und nennt bei Rot, was dort stand.
@test "driver: die Ausgabe eines gruenen Teillaufs sagt kein Beleg, nennt Schluessel und ok-Faelle" {
  teillauf_fake
  teillauf '01-ok'
  [ "$status" -eq 0 ]
  if ! grep -qF 'mutate: TEILLAUF 1 von 3 — kein Beleg' <<<"$output"; then
    echo "die Ausgabe nennt kein 'TEILLAUF 1 von 3 — kein Beleg'; sie lautet:" >&3
    echo "$output" | grep -i 'teillauf\|beleg' >&3 || echo "(keine Zeile mit Teillauf oder Beleg)" >&3
    false
  fi
  grep -qF "mutate: Pruefgegenstand $TL_KEY" <<<"$output"
  grep -qxF 'mutate: ok-Faelle: 01-ok' <<<"$output"
  tl_case 04-zweiter-ok datei.txt erwartet-x
  teillauf '01-ok 04-zweiter-ok'
  [ "$status" -eq 0 ]
  grep -qxF 'mutate: ok-Faelle: 01-ok 04-zweiter-ok' <<<"$output"
  rm -rf "$TL_ROOT"
}

# Der volle Lauf nennt seinen Schluessel — auch mit Befund, den einen Lauf, dessen Ausgabe die
# Vereinigungsregel (harness/sensors/mutate.md) als Hauptlauf liest.
@test "driver: ein voller Lauf mit Befund nennt den Pruefgegenstand-Schluessel und hinterlaesst keinen Beleg" {
  teillauf_fake
  printf 'stehender-beleg\n' >"$TL_FAKE/.harness/state/mutate-passed.key"
  vollauf
  [ "$status" -eq 1 ]
  grep -qE 'BEFUND +02-befund' <<<"$output"
  if ! grep -qxF "mutate: Pruefgegenstand $TL_KEY" <<<"$output"; then
    echo "die Ausgabe des vollen Laufs nennt den Schluessel nicht; sie lautet:" >&3
    echo "$output" | grep -i 'Pruefgegenstand\|Befund(e)' >&3 || echo "(keine Zeile mit Pruefgegenstand)" >&3
    false
  fi
  [ ! -e "$TL_FAKE/.harness/state/mutate-passed.key" ]
  rm -rf "$TL_ROOT"
}

@test "driver: ein gruener voller Lauf nennt den Pruefgegenstand-Schluessel und schreibt ihn als Beleg" {
  teillauf_fake
  rm "$TL_FAKE/test/mutations/02-befund.sh" "$TL_FAKE/test/mutations/03-ungewaehlt.sh"
  TL_KEY="$(bash -c "source '$TL_FAKE/harness/tools/mutate.sh' 2>/dev/null || true; isolation_key")"
  vollauf
  [ "$status" -eq 0 ]
  grep -qE 'mutate: 1 ok, 0 Befund' <<<"$output"
  grep -qxF "mutate: Pruefgegenstand $TL_KEY" <<<"$output"
  [ "$(cat "$TL_FAKE/.harness/state/mutate-passed.key")" = "$TL_KEY" ]
  rm -rf "$TL_ROOT"
}

# --- Vollauf-Sperre ------------------------------------------------------------
# Ohne MUTATE_CASES bricht der Lauf ab, bevor Gruen-Vorlauf, Isolationskopie oder ein
# Fall laeuft — ausgenommen der gueltige Beleg, der den Aufruf entlastet, bevor die
# Sperre fragt (Test darunter). Gefahren wird der Weg des Aufrufers: der Treiber als
# eigener Prozess mit genau dem Aufruf, den das Makefile-Rezept von `make mutate`
# stellt (`bash harness/tools/mutate.sh`, MUTATE_JOBS in der Umgebung) — der gepinnte
# bats-Container traegt kein make, die Rezept-Zeile selbst ist darum nicht Teil dieses
# Tests. `timeout` begrenzt den Aufruf: greift die Sperre nicht, faehrt er als normaler
# Vollauf durch, und der Fall faellt an der Assertion statt an einer Haengerei.
@test "driver: ohne MUTATE_CASES bricht der Lauf ab, bevor kopiert wird" {
  teillauf_fake
  printf 'stehender-beleg\n' >"$TL_FAKE/.harness/state/mutate-passed.key"
  run timeout 60 env "PATH=$TL_ROOT/bin:$PATH" MUTATE_JOBS=1 "TMPDIR=$TL_ROOT/tmp" \
    bash "$TL_FAKE/harness/tools/mutate.sh"
  # GNU timeout liefert bei Ablauf 124, BusyBox 143 — im gepinnten Image. Beide waeren
  # ein Fall, denn der Guard endet mit 1.
  [ "$status" -eq 1 ]
  grep -qF 'mutate: ABBRUCH — ohne MUTATE_CASES faehrt hier kein Vollauf.' <<<"$output"
  grep -qF "MUTATE_CASES='<fall> …'" <<<"$output"
  grep -qF 'gh workflow run mutate.yml' <<<"$output"
  grep -qF 'MUTATE_FORCE=1' <<<"$output"
  # Das lesende Listing des Beleg-Schluessels geht in das Probe-Protokoll ein, eine
  # Isolationskopie allein waere an mktemp sichtbar.
  [ "$(grep -c '^mktemp ' "$TL_ROOT/probe.log")" -eq 0 ]
  [ -z "$(ls -A "$TL_ROOT/tmp")" ]
  # Der Abbruch liegt vor Beleg-Entwertung und Isolationskopie — der stehende Beleg
  # bleibt byte-gleich. Der Beleg-Schluessel listet den Baum zuvor nur LESEND (tar -tf),
  # eine Isolationskopie dagegen braucht ihr ISO_ROOT aus mktemp — daran haelt die Probe
  # den Unterschied.
  [ "$(grep -c '^mktemp ' "$TL_ROOT/probe.log")" -eq 0 ]
  [ -z "$(ls -A "$TL_ROOT/tmp")" ]
  [ "$(cat "$TL_FAKE/.harness/state/mutate-passed.key")" = "stehender-beleg" ]
  rm -rf "$TL_ROOT"
}

# Der Beleg-Uebersprung geht der Sperre VOR: ein gueltiger Beleg entlastet den Aufruf,
# der Lauf endet mit Exit 0, ohne eine Isolationskopie anzulegen. Der Test haelt die
# REIHENFOLGE — steht die Sperre vor dem Uebersprung, faerbt er rot.
@test "driver: ein gueltiger Beleg entlastet den Aufruf vor der Vollauf-Sperre" {
  teillauf_fake
  printf '%s\n' "$TL_KEY" >"$TL_FAKE/.harness/state/mutate-passed.key"
  run timeout 60 env "PATH=$TL_ROOT/bin:$PATH" MUTATE_JOBS=1 "TMPDIR=$TL_ROOT/tmp" \
    bash "$TL_FAKE/harness/tools/mutate.sh"
  [ "$status" -eq 0 ]
  grep -qF 'Beleg fuer Pruefgegenstand' <<<"$output"
  grep -qF 'Kein Fall-Lauf' <<<"$output"
  # Dieselbe Schwaerche-Grenze wie im Test darueber: das lesende Listing des
  # Beleg-Schluessels geht in das Probe-Protokoll ein, eine Kopie allein waere an
  # mktemp sichtbar.
  [ "$(grep -c '^mktemp ' "$TL_ROOT/probe.log")" -eq 0 ]
  [ -z "$(ls -A "$TL_ROOT/tmp")" ]
  rm -rf "$TL_ROOT"
}

# --- Umgebungs-Vorbedingung (host-Rezepte) -------------------------------------
# Der Treiber faehrt Vorlauf und Fall-Sensor-Lauf ueber die host-Rezepte
# (`make <modus>` am Host, ADR-0109); sein erster Zug ist der Inventar-Check wie in
# den Gates. Diese drei Tests halten Ordnung, Umgebungs-Abbruchklasse und die
# Daemon-Vorbedingung, entlassen (die Liste in mutate.sh ist der Traeger), hermetisch: der Fake
# make-Stub beantwortet `environment-check`, und der Umgebungs-Abbruch kommt vom
# REALen Inventar-Check ueber eine Fixture-Inventar-Zeile (inventar-befund.txt) —
# kein nachgebauter Befund.

@test "driver: die Umgebungs-Vorbedingung faehrt VOR Beleg-Entwertung und Isolationskopie" {
  teillauf_fake
  TL_MAKE_LOG="$TL_ROOT/make.log"
  run env "PATH=$TL_ROOT/bin:$PATH" MUTATE_JOBS=1 "TMPDIR=$TL_ROOT/tmp" \
    "TL_MAKE_LOG=$TL_MAKE_LOG" MUTATE_CASES='01-ok' \
    bash "$TL_FAKE/harness/tools/mutate.sh"
  [ "$status" -eq 0 ]
  grep -qF '1 ok, 0 Befund' <<<"$output"
  # Erster make-Zug des Laufs ist der Inventar-Check — vor Beleg-Lesung, dem
  # `-n`-Trockenlauf und dem Fall-Sensor-Lauf.
  [ "$(head -1 "$TL_MAKE_LOG")" = "--no-print-directory environment-check" ]
  rm -rf "$TL_ROOT"
}

@test "driver: ein Umgebungs-Befund bricht vor Beleg-Entwertung und Isolationskopie ab; die Diagnose nennt Werkzeug · Soll · Ist" {
  teillauf_fake
  printf 'stehender-beleg\n' >"$TL_FAKE/.harness/state/mutate-passed.key"
  run env "PATH=$TL_ROOT/bin:$PATH" MUTATE_JOBS=1 "TMPDIR=$TL_ROOT/tmp" \
    TL_UMGEBUNG_BEFUND=1 MUTATE_FORCE=1 \
    bash "$TL_FAKE/harness/tools/mutate.sh"
  [ "$status" -eq 4 ]
  grep -qF 'ABBRUCH — Umgebungs-Befund: die Werkzeuge dieses Hosts tragen ihr Inventar-Soll nicht; kein Fall laeuft.' <<<"$output"
  # Die Zeile stammt aus dem REALen Inventar-Check: Werkzeug · Soll · Ist.
  grep -qF 'umgebung: go · Soll: 99.99.0 · Ist:' <<<"$output"
  # Voller Lauf (MUTATE_FORCE=1) mit stehendem Beleg: Der Abbruch liegt vor der
  # Entwertung — der Beleg bleibt byte-gleich, und es entsteht keine Isolationskopie.
  # (Der mktemp-Wrapper ist hier kein Zeuge: der Check-Skript mktemp-Probe schreibt
  # in sein eigenes Probe-Verzeichnis, und das faerbe die Wrapperaufrufe mit.)
  [ -z "$(find "$TL_ROOT/tmp" -maxdepth 2 -name repo 2>/dev/null)" ]
  [ "$(cat "$TL_FAKE/.harness/state/mutate-passed.key")" = "stehender-beleg" ]
  rm -rf "$TL_ROOT"
}

@test "driver: kein Daemon-Modus ist vorbedingt — ein docker, der nicht traegt, haelt full-smoke nicht vor der Isolationskopie an" {
  teillauf_fake
  # Der Fall traegt einen daemongebundenen Modusnamen (full-smoke), dessen Vorbedingung
  # entlassen ist: die Liste daemon_gebundene_modi in mutate.sh ist leer, ein docker,
  # der nicht traegt, haelt den Lauf nicht vor der Isolationskopie an — der Fall laeuft
  # am Fall-Zug, nicht an einer Daemon-Abbruchklasse. Der Mutations-Fall 816 fuellt die
  # Liste wieder und faerbt diesen Test rot.
  printf '%s\n' '#!/usr/bin/env bash' '# files: datei.txt' '# expect: erwartet-x' \
    '# verify: full-smoke' 'set -euo pipefail' "sed -i 's/inhalt/mutiert/' datei.txt" \
    >"$TL_FAKE/test/mutations/04-full-smoke.sh"
  cat >"$TL_ROOT/bin/docker" <<'DD'
#!/usr/bin/env bash
exit 1
DD
  chmod +x "$TL_ROOT/bin/docker"
  # Der Stub-make macht den full-smoke-Zug je Fall rot (der case-Zug muss faerben, sonst
  # waere der Fall toothless); der docker-Stub bleibt ungerufen.
  cat >"$TL_ROOT/bin/make" <<'STUB'
#!/usr/bin/env bash
if [ -n "${TL_MAKE_LOG:-}" ]; then printf '%s\n' "$*" >>"$TL_MAKE_LOG"; fi
if grep -q mutiert datei.txt 2>/dev/null; then
  echo "not ok 1 erwartet-x"
  echo "full-smoke: FEHLER — make gates nach add-lang kotlin ohne Beleg fuer: [erwartet-x]"
  exit 1
fi
exit 0
STUB
  chmod +x "$TL_ROOT/bin/make"
  run env "PATH=$TL_ROOT/bin:$PATH" MUTATE_JOBS=1 "TMPDIR=$TL_ROOT/tmp" \
    MUTATE_CASES='04-full-smoke' bash "$TL_FAKE/harness/tools/mutate.sh"
  [ "$status" -eq 0 ]
  grep -qF '1 ok, 0 Befund' <<<"$output"
  ! grep -qF 'ABBRUCH — Umgebungs-Befund: docker' <<<"$output"
  # Die Isolationskopie entsteht (der Abbruch vor ihr ist entlassen); Zeuge ist die
  # Proben-Protokollierung der Kopier-Zuege (tl_probe), der Baum selbst wird vom Lauf wieder geräumt.
  grep -m1 -q tar "$TL_ROOT/probe.log" 2>/dev/null
  rm -rf "$TL_ROOT"
}

# --- Der Carrier-Vorabzug (seit slice-mutations-vorabzug-carrier-30s) -----------
# Die zwei Carrier-Pfade sind die Schaltung jedes Sensor-Zugs (ADR-0109); der Vorabzug
# misst sie je Lauf VOR Beleg-Lesung, Beleg-Entwertung, Isolationskopie und Basis-Vorlauf.
# Je Form ein eigener Fall. Der Zahn der Form-Faelle steht in test/mutations/877: die
# Anlage entzieht den Vorabzug-Zug, faerbt die Form-Faelle hier rot.
@test "driver: der Carrier-Vorabzug bricht an 'fehlt' ab, bevor Beleg-Entwertung, Isolationskopie und Basis-Vorlauf fragen" {
  teillauf_fake
  rm -f "$TL_FAKE/.harness/state/bin/d-check"
  printf 'stehender-beleg\n' >"$TL_FAKE/.harness/state/mutate-passed.key"
  run env "PATH=$TL_ROOT/bin:$PATH" MUTATE_JOBS=1 "TMPDIR=$TL_ROOT/tmp" MUTATE_FORCE=1 \
    bash "$TL_FAKE/harness/tools/mutate.sh"
  [ "$status" -eq 4 ]
  grep -qF "mutate: ABBRUCH — Umgebungs-Befund: Carrier 'd-check' fehlt:" <<<"$output"
  grep -qF 'die Ablage traegt make dcheck-fetch' <<<"$output"
  # Keine Isolationskopie (mktemp-Probe still), kein Fall, und der Beleg bleibt
  # unberuehrt: der Abbruch liegt vor jeder dieser drei Stationen.
  [ ! -s "$TL_ROOT/probe.log" ]
  [ -z "$(ls -A "$TL_ROOT/tmp")" ]
  [ "$(cat "$TL_FAKE/.harness/state/mutate-passed.key")" = "stehender-beleg" ]
  rm -rf "$TL_ROOT"
}

@test "driver: der Carrier-Vorabzug bricht an 'nicht ausfuehrbar' ab und nennt den Pfad" {
  teillauf_fake
  chmod -x "$TL_FAKE/.harness/state/bin/a-check"
  run env "PATH=$TL_ROOT/bin:$PATH" MUTATE_JOBS=1 "TMPDIR=$TL_ROOT/tmp" MUTATE_FORCE=1 \
    bash "$TL_FAKE/harness/tools/mutate.sh"
  [ "$status" -eq 4 ]
  grep -qF "mutate: ABBRUCH — Umgebungs-Befund: Carrier 'a-check' ist nicht ausfuehrbar:" <<<"$output"
  grep -qF '/.harness/state/bin/a-check' <<<"$output"
  [ ! -s "$TL_ROOT/probe.log" ]
  rm -rf "$TL_ROOT"
}

@test "driver: der Carrier-Vorabzug bricht an 'Probe schweigt' ab und nennt Probeform und Ausgang" {
  teillauf_fake
  printf '%s\n' '#!/usr/bin/env bash' 'echo "a-check: gebrochen" >&2' 'exit 7' \
    >"$TL_FAKE/.harness/state/bin/a-check"
  run env "PATH=$TL_ROOT/bin:$PATH" MUTATE_JOBS=1 "TMPDIR=$TL_ROOT/tmp" MUTATE_FORCE=1 \
    bash "$TL_FAKE/harness/tools/mutate.sh"
  [ "$status" -eq 4 ]
  grep -qF "mutate: ABBRUCH — Umgebungs-Befund: Carrier 'a-check' schweigt an der Probe (--help, Exit 7):" <<<"$output"
  grep -qF 'a-check: gebrochen' <<<"$output"
  [ ! -s "$TL_ROOT/probe.log" ]
  rm -rf "$TL_ROOT"
}

# THE ORDNUNGS-ZUG: ist ein Carrier tot, darf der Basis-Vorlauf seinen make-Zug
# nicht mehr sehen. Ohne die Vorabzug-Schaltung stuende derselbe Tote erst am
# Basis-Vorlauf (oder am ersten Fall-Zug) — als Sensor-Befund, nicht als
# Schaltungs-Befund. Der Zahn: test/mutations/877.
@test "driver: der Carrier-Vorabzug bricht ab, BEVOR der Basis-Vorlauf make ruft" {
  teillauf_fake
  TL_MAKE_LOG="$TL_ROOT/make.log"
  rm -f "$TL_FAKE/.harness/state/bin/a-check"
  run env "PATH=$TL_ROOT/bin:$PATH" MUTATE_JOBS=1 "TMPDIR=$TL_ROOT/tmp" \
    "TL_MAKE_LOG=$TL_MAKE_LOG" MUTATE_CASES='01-ok' \
    bash "$TL_FAKE/harness/tools/mutate.sh"
  [ "$status" -eq 4 ]
  grep -qF "mutate: ABBRUCH — Umgebungs-Befund: Carrier 'a-check' fehlt:" <<<"$output"
  # Der Basis-Vorlauf (make test-bats/test-go an der Kopie 1) ist nicht gefahren.
  [ ! -f "$TL_MAKE_LOG" ] || ! grep -qE 'test-(bats|go)' "$TL_MAKE_LOG"
  ! grep -qE 'mutate: ok +01-ok' <<<"$output"
  [ ! -s "$TL_ROOT/probe.log" ]
  rm -rf "$TL_ROOT"
}

# Der GRUEN-PFAD: an intakten Carriern faehrt der Lauf unverändert — derselbe
# Fall-Ausgang, dieselbe Kopie-Form wie vor dem Vorabzug (DoD des Slices).
@test "driver: der Carrier-Vorabzug schaltet keinen Vorlauf-Zug ab — ein Lauf an intakten Carriern faehrt wie zuvor" {
  teillauf_fake
  teillauf '01-ok'
  [ "$status" -eq 0 ]
  grep -qF 'mutate: Carrier-Vorabzug ok' <<<"$output"
  grep -qE 'mutate: ok +01-ok ' <<<"$output"
  # Die Isolationskopie ist gefahren wie an der Gegenprobe oben belegt (mktemp,
  # tar in der Probe) — sie ist nicht durch den Vorabzug ersetzt.
  [ "$(grep -c '^mktemp ' "$TL_ROOT/probe.log")" -ge 1 ]
  [ "$(grep -c '^tar ' "$TL_ROOT/probe.log")" -ge 1 ]
  rm -rf "$TL_ROOT"
}

# --- Konkurrenz-Fingerprint und -Attribution -----------------------------------
# Ein zweiter Mutations-Treiber auf demselben HOST teilt Docker-Tags, Build-Cache und
# TMPDIR; der Lock serialisiert nur denselben Repo-Weg (Kopf von harness/tools/mutate.sh).
# Der Fingerprint (konkurrenz_pruefen, LP1) markiert je Lauf-Start mit einer Warnung, der
# Attributions-Zug (run_case über konkurrenz_attribution, LP2) liest den Befund-Grund eines
# smoke/full-smoke-Falls bei Markierung als Konkurrenz-Klasse statt dem Baum-Verdikt. Der
# Zahn beider Befund-Faelle steht in test/mutations/895: die Anlage entzieht den
# Attributions-Zug und die beiden faerben an der fehlenden Klasse rot (MR-071/MR-090).
# GRENZE am Ort: die Abwesenheits-Seite des Fingerprints am REALEN Host-State traegt
# dieser bats-Ort nicht — ein zeitgleicher entfernter Lauf (etwa ein Vollsweep im
# Nachbar-Arbeitsbaum) liest der /proc-argv-Zug mit und liesse eine Abwesenheits-Aussage
# umspringen; die Negative-Seite der Attribution misst der Marker-Leerlauf unten.
konkurrenz_fixture() {
  KF_ROOT="$(mktemp -d)"
  mkdir -p "$KF_ROOT"/{kopie,baum,cases,bin,tmp}
  printf 'inhalt\n' >"$KF_ROOT/kopie/Makefile"
  printf 'inhalt\n' >"$KF_ROOT/baum/Makefile"
  # `# verify: full-smoke` (bzw. smoke) haelt den Fall unter den Stufen-Zug — ohne
  # Narrow-Target faehrt run_case den make-Zug, und der Stub liefert eine FEHLER-Zeile,
  # die die erwartete Erwartung NICHT traegt: genau der falscher-Grund-Zweig.
  printf '%s\n' '#!/usr/bin/env bash' "# files: Makefile" '# expect: egal-kaputt' \
    "# verify: $1" "sed -i '1i # mutiert' Makefile" \
    >"$KF_ROOT/cases/01-konkurrenz.sh"
  printf '%s\n' '#!/usr/bin/env bash' \
    'case "$1" in -n) echo "docker build ."; exit 0 ;; esac' \
    'case "$1" in full-smoke) echo "full-smoke: FEHLER — probe-ohne-waechter" ;; smoke) echo "smoke: FEHLER — probe-ohne-waechter" ;; esac' \
    'exit 1' >"$KF_ROOT/bin/make"
  chmod +x "$KF_ROOT/bin/make"
}

konkurrenz_lauf() {
  run bash -c "source '$DRIVER' 2>/dev/null || true
    trap - EXIT INT TERM
    WORK='$KF_ROOT/kopie'; REPO='$KF_ROOT/baum'
    TMPDIR='$KF_ROOT/tmp'; PATH=\"$KF_ROOT/bin:\$PATH\"
    KONKURRENZ_PIDS='$KF_MARKER'
    run_case '$KF_ROOT/cases/01-konkurrenz.sh'"
}

# dieselbe Iso-Lauf-Form aus konkurrenz_lauf, aber nur bis zur Fingerprint-Messung —
# KONKURRENZ_PIDS entsteht aus konkurrenz_pruefen, nicht aus dem Marker-Argument;
# kein run_case: die Markierung misst den REALEN Host-State, und ein einbettender
# Treiber (etwa ein Mutations-Iso-Lauf ueber dieser Suite) ist ein echter
# Konkurrenz-Treiber, dessen PIDs die Abwesenheits-Abfrage nicht verspricht.
konkurrenz_lauf_pruefen() {
  run bash -c "source '$DRIVER' 2>/dev/null || true
    trap - EXIT INT TERM
    TMPDIR='$KF_ROOT/tmp'
    konkurrenz_pruefen
    echo \"MARK[\$KONKURRENZ_PIDS]\""
}

@test "driver: der Konkurrenz-Fingerprint meldet einen echten zweiten Mutations-Treiber je Warnung und bricht nicht ab" {
  teillauf_fake
  # Der Nachbar ist ein echter Prozess, dessen vorderstes argv-Element auf
  # harness/tools/mutate.sh zeigt — denselben Pfad-Anteil, den eine zweite Treiber-Kopie
  # an ihrem Pfad traegt. Beide Aufruf-Formen je Prozess: die direkte (Skript am
  # argv[0]) und die make-Aufruf-Form (`bash <Pfad>/mutate.sh`, Skript am argv[1], das
  # `mutate`-Target ruft so auf); der /proc-argv-Zug des echten Treibers liest beide
  # wie jeden zweiten Lauf (kein Stub-ersetzt-argv).
  NB_ROOT="$(mktemp -d)"
  mkdir -p "$NB_ROOT/harness/tools"
  # Stub-Koerper: `sleep 240 &` plus TERM-Trap — der kill des Tests trifft den
  # Interpreter, der Trap killt sein einziges Kind und endet; eine blosse
  # `sleep 240; exit 1`-Sequenz haengt beim kill des Interpreters als Waise an PID 1.
  # Die Kommandozeile bleibt je Aufruf-Form unberuehrt · seit
  # slice-mutations-befund-attribution-konkurrenz.
  cat >"$NB_ROOT/harness/tools/mutate.sh" <<'NBSTUB'
#!/usr/bin/env bash
sleep 240 &
trap 'kill "${!}" 2>/dev/null; exit 0' TERM
wait
exit 1
NBSTUB
  chmod +x "$NB_ROOT/harness/tools/mutate.sh"
  "$NB_ROOT/harness/tools/mutate.sh" 99 &
  nachbar=$!
  bash "$NB_ROOT/harness/tools/mutate.sh" 99 &
  nachbar2=$!
  teillauf '01-ok'
  kill "$nachbar" "$nachbar2" 2>/dev/null || true
  wait "$nachbar" "$nachbar2" 2>/dev/null || true
  [ "$status" -eq 0 ]
  grep -qF 'mutate: Warnung — aktive Konkurrenz: ein zweiter Mutations-Treiber faehrt auf diesem Host' <<<"$output"
  # Die Meldung nennt den gemessenen Prozess — der Fingerabdruck, nicht nur die Klasse.
  grep -qF "$nachbar" <<<"$output"
  grep -qF "$nachbar2" <<<"$output"
  # Die Markierung bricht nicht: derselbe Lauf, derselbe Fall-Ausgang wie ohne sie.
  grep -qE 'mutate: ok +01-ok ' <<<"$output"
  rm -rf "$NB_ROOT" "$TL_ROOT"
}

@test "driver: der Konkurrenz-Fingerprint sitzt hinter den Vorabzuegen — ein gebrochener Carrier endet an Exit 4, ohne zu markieren" {
  teillauf_fake
  NB_ROOT="$(mktemp -d)"
  mkdir -p "$NB_ROOT/harness/tools"
  # Stub-Koerper: `sleep 240 &` plus TERM-Trap — der kill des Tests trifft den
  # Interpreter, der Trap killt sein einziges Kind und endet; eine blosse
  # `sleep 240; exit 1`-Sequenz haengt beim kill des Interpreters als Waise an PID 1.
  # Die Kommandozeile bleibt je Aufruf-Form unberuehrt · seit
  # slice-mutations-befund-attribution-konkurrenz.
  cat >"$NB_ROOT/harness/tools/mutate.sh" <<'NBSTUB'
#!/usr/bin/env bash
sleep 240 &
trap 'kill "${!}" 2>/dev/null; exit 0' TERM
wait
exit 1
NBSTUB
  chmod +x "$NB_ROOT/harness/tools/mutate.sh"
  "$NB_ROOT/harness/tools/mutate.sh" 99 &
  nachbar=$!
  rm -f "$TL_FAKE/.harness/state/bin/d-check"
  run env "PATH=$TL_ROOT/bin:$PATH" MUTATE_JOBS=1 "TMPDIR=$TL_ROOT/tmp" MUTATE_CASES='01-ok' \
    bash "$TL_FAKE/harness/tools/mutate.sh"
  kill "$nachbar" 2>/dev/null || true
  wait "$nachbar" 2>/dev/null || true
  [ "$status" -eq 4 ]
  grep -qF "mutate: ABBRUCH — Umgebungs-Befund: Carrier 'd-check' fehlt:" <<<"$output"
  ! grep -qF 'aktive Konkurrenz' <<<"$output"
  rm -rf "$NB_ROOT" "$TL_ROOT"
}

# Nicht-Treiber-Grenze des Fingerprints: ein Prozess, der mutate.sh nur als
# SPAETERES Argument (tail -f auf eine Datei namens mutate.sh) oder als Teilzeichenkette
# im bash -c-String (Warteschleifen-Beobachter vergangener Läufe, die am selben Host
# roamen) bzw. unter der Grenze am Dateinamen (konkurrenz-nachbar-mutate.sh) traegt,
# liest der /proc-argv-Zug nicht. Die Markierung nennt die gemessenen Nicht-Treiber-
# PIDs nicht — wie ein echter zweiter Treiber sie nennt (Happy oben); dass ein echter
# Treiber GELESEN wird, ist dort gemessen, nicht hier. Die Attribution-Seite der
# Grenze tragen die Attribution-Wachen unten je Marker-Zustand · seit
# slice-mutations-befund-attribution-konkurrenz.
@test "driver: ein Nicht-Treiber-Prozess mit mutate.sh je Kommandozeile liest der Konkurrenz-Fingerprint nicht" {
  konkurrenz_fixture full-smoke
  printf 'beobachtet\n' >"$KF_ROOT/beobachtete-mutate.sh"
  tail -f "$KF_ROOT/beobachtete-mutate.sh" >/dev/null 2>&1 &
  fremd1=$!
  bash -c 'exec -a konkurrenz-nachbar-mutate.sh sleep 240' &
  fremd2=$!
  bash -c "until ! pgrep -f 'harness/tools/mutate.sh' >/dev/null; do sleep 0.2; done" &
  fremd3=$!
  konkurrenz_lauf_pruefen
  kill "$fremd1" "$fremd2" "$fremd3" 2>/dev/null || true
  wait "$fremd1" "$fremd2" "$fremd3" 2>/dev/null || true
  local markzeile
  markzeile="$(grep -F 'MARK[' <<<"$output")"
  [ -n "$markzeile" ]
  case "$markzeile" in *"$fremd1"* | *"$fremd2"* | *"$fremd3"*) return 1 ;; esac
  rm -rf "$KF_ROOT"
}

@test "driver: der Befund eines full-smoke-Falls liest bei aktiver Konkurrenz die Konkurrenz-Klasse statt dem Baum-Verdikt" {
  konkurrenz_fixture full-smoke
  KF_MARKER=' 12345'
  konkurrenz_lauf
  grep -qF "01-konkurrenz" <<<"$output"
  grep -qF "rot, aber 'egal-kaputt' faellt nicht — falscher Grund" <<<"$output"
  grep -qF 'Konkurrenz-Klasse: ein zweiter Mutations-Treiber war bei Lauf-Start auf diesem Host aktiv' <<<"$output"
  grep -qF 'liest die Konkurrenz statt dem geprueften Baum' <<<"$output"
  rm -rf "$KF_ROOT"
}

@test "driver: der Befund eines smoke-Falls liest bei aktiver Konkurrenz ebenfalls die Konkurrenz-Klasse" {
  konkurrenz_fixture smoke
  KF_MARKER=' 12345'
  konkurrenz_lauf
  grep -qF 'Konkurrenz-Klasse: ein zweiter Mutations-Treiber war bei Lauf-Start auf diesem Host aktiv' <<<"$output"
  rm -rf "$KF_ROOT"
}

@test "driver: der Befund eines full-smoke-Falls liest ohne Konkurrenz-Markierung das Baum-Verdikt unverändert" {
  konkurrenz_fixture full-smoke
  KF_MARKER=''
  konkurrenz_lauf
  grep -qF "rot, aber 'egal-kaputt' faellt nicht — falscher Grund" <<<"$output"
  ! grep -qF 'Konkurrenz-Klasse' <<<"$output"
  ! grep -qF 'zweiter Mutations-Treiber' <<<"$output"
  rm -rf "$KF_ROOT"
}

# Reichweite der Klasse: sie gilt fuer die zwei ressourcenschweren Modi — ein Befund
# desselben falscher-Grund-Zweigs an einer Test-Stufe liest die Umgebung nicht mit.
@test "driver: die Konkurrenz-Attribution gilt nur fuer smoke und full-smoke, nicht fuer die Test-Stufen" {
  konkurrenz_fixture test
  KF_MARKER=' 12345'
  konkurrenz_lauf
  # run_case meldet den Befund ueber den Zaehler, nicht ueber den Exit — der
  # Befund-Grund selbst traegt die Aussage.
  grep -qF "rot, aber 'egal-kaputt' faellt nicht — falscher Grund" <<<"$output"
  ! grep -qF 'Konkurrenz-Klasse' <<<"$output"
  rm -rf "$KF_ROOT"
}
# Fixtures unter test/fixtures/mutate-greift/ sind die Fall-Fassungen 29 und 247 aus dem
# Stand 98bfab0b^ (byte-gleich zu `git show 98bfab0b^:test/mutations/<fall>.sh`); ihre
# Anker zitieren Quellzeilen, die eine berechtigte Aenderung verschoben hat. Gegen den
# heutigen Bestand greifen sie nicht, und der Befund nennt jeden Fall — LH-QA-01.
@test "greift: die Fall-Fassungen 29/247 aus dem Vorgaenger-Stand von 98bfab0b greifen im Bestand nicht, der Befund nennt beide" {
  run bash -c "source '$DRIVER' 2>/dev/null || true; greift_main '$REPO/test/fixtures/mutate-greift' '$REPO'"
  [ "$status" -ne 0 ]
  grep -qF 'BEFUND 29-roadmap-nicht-neutralisiert — Mutation hat nicht gegriffen bei: internal/emit/templates.go' <<<"$output"
  grep -qF 'BEFUND 247-archive-welle-go-schalter-erreicht-zweig-nicht — Mutation hat nicht gegriffen bei: cmd/ai-harness-init/archive_welle.go' <<<"$output"
}

# Gegenrichtung: dieselben zwei Faelle im heutigen Bestand greifen — der Modus schweigt
# auf dem unveraenderten Bestand.
@test "greift: dieselben Faelle im Bestand greifen" {
  run bash -c "source '$DRIVER' 2>/dev/null || true; MUTATE_CASES='29-roadmap-nicht-neutralisiert 247-archive-welle-go-schalter-erreicht-zweig-nicht' greift_main '$REPO/test/mutations' '$REPO'"
  [ "$status" -eq 0 ]
  grep -qF '2 Fall/Faelle, 2 greifen, 0 Befund(e)' <<<"$output"
}

# VERDRAHTUNG (`make mutate-greift` -> `mutate.sh --greift` -> greift_main): das Rezept wird
# aus dem gelebten Makefile gelesen und als Prozess gefahren — kein `source`, keine
# Nachbildung des Aufrufs. Der Baum ist eine Kopie: der Treiber selbst, die Fixtures 29/247
# als Fall-Set und die zwei Quelldateien, auf die sie zielen; der Treiber leitet REPO und
# CASES_DIR aus seinem eigenen Ort ab. MUTATE_CASES steht dabei in der Umgebung und nennt
# nur einen der zwei Faelle: das Gate faehrt trotzdem das ganze Set (LH-QA-01).
@test "greift: das Rezept von make mutate-greift faehrt mutate.sh --greift als Prozess ueber das ganze Fall-Set, MUTATE_CASES aus der Umgebung engt es nicht ein" {
  local t="$BATS_TEST_TMPDIR/greift-rezept" rezept
  rezept="$(awk '/^mutate-greift:/ { f = 1; next } f && /^\t/ { sub(/^\t@?/, ""); print; next } f { exit }' "$REPO/Makefile")"
  echo "rezept: [$rezept]"
  [ -n "$rezept" ]
  mkdir -p "$t/harness/tools" "$t/test/mutations" "$t/internal/emit" "$t/cmd/ai-harness-init"
  cp "$DRIVER" "$t/harness/tools/mutate.sh"
  cp "$REPO"/test/fixtures/mutate-greift/*.sh "$t/test/mutations/"
  cp "$REPO/internal/emit/templates.go" "$t/internal/emit/"
  cp "$REPO/cmd/ai-harness-init/archive_welle.go" "$t/cmd/ai-harness-init/"
  run env MUTATE_CASES=29-roadmap-nicht-neutralisiert bash -c "cd '$t' && $rezept"
  echo "$output"
  [ "$status" -ne 0 ]
  grep -qF '2 Fall/Faelle, 0 greifen, 2 Befund(e)' <<<"$output"
}

# PRAEFIX-PFADE in `# files:`: der Vergleich vor/nach haengt am exakten Pfad, nicht an einem
# Teilstring. Aendert der Patch nur `a.txt.bak`, ist `a.txt` ungegriffen — auch wenn sein
# Name im anderen Pfad steckt.
@test "greift: ein Pfad, der Praefix eines anderen in # files: ist, gilt nur als gegriffen, wenn er selbst sich aendert" {
  local t="$BATS_TEST_TMPDIR/greift-praefix"
  mkdir -p "$t/root" "$t/cases"
  echo alt >"$t/root/a.txt"
  echo alt >"$t/root/a.txt.bak"
  printf '#!/usr/bin/env bash\n# files: a.txt a.txt.bak\n# expect: x\nset -euo pipefail\nsed -i "s/alt/neu/" a.txt.bak\n' >"$t/cases/1-praefix.sh"
  run bash -c "source '$DRIVER' 2>/dev/null || true; greift_main '$t/cases' '$t/root'"
  echo "$output"
  [ "$status" -ne 0 ]
  grep -qF 'BEFUND 1-praefix — Mutation hat nicht gegriffen bei: a.txt — ' <<<"$output"
}

# --- env-Auszug am inneren make-Zug --------------------------------------------
# Der WAECHTER UEBER DEM REALEN TEILLAUF (ADR-0114 Festlegung 2): der Treiber laeuft
# als eigener Prozess ueber ein kleines Fixture-Repo mit REALEM make — kein make-Stub.
# Das Ziel `test-bats` des Fixtures faehrt eine Leack-Probe mit drei Zuegen: (1) keine
# der vier treiber-eigenen Lauf-Variablen steht in der Umgebung des make-Zugs, (2) der
# geschachtelte greift-Zug (greift_main liest MUTATE_CASES) liest die Umgebungs-Auswahl
# nicht — der einzige Konsument, an dem die Leack-Klasse B-1 greift, und (3) die
# Mutations-Zieldatei des Fixture-Falls ist unmutiert. Unter dem env-Auszug schliesst
# der Vorlauf des Fixtures gruen und der Fixture-Fall faerbt seine Probe rot; entzieht
# man den Auszug (test/mutations/825), erreicht die Umgebungs-Auswahl die Probe und der
# Vorlauf der Kopie bricht — der Fall faerbt diesen Waechter rot.
#
# Grenze: das environment-check-Ziel des Fixtures ist ein Rumpf (`true`) — die echte
# Umgebungs-Vorbedingung ist nicht Gegenstand dieser Messung, sie traegt make gates.
@test "driver: MUTATE_CASES erreicht den inneren make-Zug nicht (Teillauf der Leack-Probe, ADR-0114 Festlegung 2)" {
  local root
  root="$BATS_TEST_TMPDIR/leack-teillauf"
  mkdir -p "$root/repo/harness/tools" "$root/repo/test/mutations" "$root/tmp"
  cp "$DRIVER" "$root/repo/harness/tools/mutate.sh"
  carrier_stubs "$root/repo"
  printf '%s\n' \
    '#!/usr/bin/env bash' \
    '# files: datei.txt' \
    '# expect: leack: die Datei ist unmutiert' \
    '# verify: test-bats' \
    'set -euo pipefail' \
    'sed -i "s/inhalt/mutiert/" datei.txt' \
    >"$root/repo/test/mutations/01-leack.sh"
  printf 'inhalt\n' >"$root/repo/datei.txt"
  printf '%s\n' 'environment-check:' $'\ttrue' 'test-bats:' $'\tbats test/leack.bats' \
    >"$root/repo/Makefile"
  # Der Preprozessor des Runner-bats liest die @test-Zeilen INSIDE dieses Heredocs
  # als Fall-Deklarationen (Plan 777 statt 774, Execute-Differenz, CI-Lauf
  # 46359076762: "unknown test name" je Fixture-Zeile) — das Marker-Praefix
  # #@test haelt sie aus dem Plan, und der sed-Zug schreibt sie beim Anlageln zurueck.
  sed 's/^#@test/@test/' >"$root/repo/test/leack.bats" <<'LEACK'
setup() { REPO="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"; }

#@test "leack: keine treiber-eigene Lauf-Variable erreicht den inneren make-Zug" {
  local v
  for v in MUTATE_CASES MUTATE_FORCE MUTATE_JOBS MUTATE_STALL_SECONDS; do
    [ -z "$(printenv "$v" || true)" ] || { printf 'geleakt: %s\n' "$v"; return 1; }
  done
}

#@test "leack: greift_main liest MUTATE_CASES nicht aus der Umgebung" {
  local t
  t="$(mktemp -d)"
  run bash -c "source '$REPO/harness/tools/mutate.sh' 2>/dev/null || true; greift_main '$t/cases' '$t'"
  rm -rf "$t"
  [ "$status" -ne 0 ]
  grep -qF 'mutate-greift: keine Faelle' <<<"$output"
}

#@test "leack: die Datei ist unmutiert" {
  [ "$(cat "$REPO/datei.txt")" = 'inhalt' ]
}
LEACK
  # Der Treiber unter der Umgebungs-Auswahl, wie sie ein dokumentierter Teillauf
  # stellt; das Fixture kopiert "$DRIVER" — der Zug misst also den Stand der
  # realen Quelle, mutiert oder nicht.
  run env MUTATE_JOBS=1 "TMPDIR=$root/tmp" MUTATE_CASES='01-leack' \
    bash "$root/repo/harness/tools/mutate.sh"
  [ "$status" -eq 0 ] || { echo "$output" | tail -25; return 1; }
  grep -qF -- '-> leack: die Datei ist unmutiert rot' <<<"$output"
  ! grep -qF 'nennt einen unbekannten Fall' <<<"$output"
  rm -rf "$root"
}

# --- Der Fall-Zug am benannten Wchter (ADR-0120 Festlegung 2) ------------------
# Der Basis-Zug liefert den Vorbestand einmal je Lauf; der Fall-Zug traegt die
# Ziel-Stelle: das `# expect:`-Target des Falls, vor der Mutation gruen, nach ihr
# rot am selben Text. Diese Tests fahren die Zuege hermetisch an bats-/go-Stubs
# auf dem PATH — der Treiber ruft beide direkt (sensor_lauf), nicht ueber make.

narrow_stub_dir() {
  local d="$1" ziel="$2"
  mkdir -p "$d"
  cat >"$d/bats" <<STUB
#!/usr/bin/env bash
filter=""
prev=""
for a in "\$@"; do
  if [ "\$prev" = "-f" ]; then filter="\$a"; fi
  prev="\$a"
done
if [ "\$filter" != "egal" ]; then printf 'FILTER-KEIN-WOERTLICH: %s\n' "\$filter" >&2; exit 3; fi
if [ "\${MUTATE_CASES-}" ] || [ "\${MUTATE_FORCE-}" ]; then printf 'ENV-LEAK\n' >&2; exit 4; fi
if grep -q mutiert "$ziel" 2>/dev/null; then printf 'not ok 1 egal\n'; exit 1; fi
printf 'ok 1 egal\n'
STUB
  chmod +x "$d/bats"
}

narrow_case_fixture() {
  local cases="$1"
  cat >"$cases/01-narrow.sh" <<'CASE'
#!/usr/bin/env bash
# files: ziel.txt
# expect: egal
sed -i 's/alt/mutiert/' ziel.txt
CASE
}

@test "driver: der Fall-Zug faehrt den benannten Wchter VOR der Mutation gruen und nach ihr rot am selben Text" {
  local iso stub cases
  iso="$(mktemp -d)"; stub="$iso/bin"; cases="$iso/cases"
  mkdir -p "$stub" "$cases" "$iso/kopie" "$iso/baum"
  printf 'alt\n' >"$iso/kopie/ziel.txt"
  printf 'alt\n' >"$iso/baum/ziel.txt"
  narrow_stub_dir "$stub" "$iso/kopie/ziel.txt"
  narrow_case_fixture "$cases"
  run env "PATH=$stub:/usr/bin:/bin" bash -c "source '$DRIVER' 2>/dev/null || true
    WORK='$iso/kopie'; REPO='$iso/baum'; CASES_DIR='$cases'
    run_case '$cases/01-narrow.sh'"
  rm -rf "$iso"
  grep -qE 'mutate: ok +01-narrow *' <<<"$output"
  grep -qF -- '-> egal rot' <<<"$output"
  if grep -q 'make' <<<"$output"; then
    echo "der Fall-Zug rief make — er bleibt an Target-Tiefe gebunden; Ausgabe:" >&3
    grep 'make' <<<"$output" >&3
    false
  fi
}

@test "driver: der Fall-Zug meldet LAUT, wenn der Wchter schon VOR der Mutation faellt" {
  local iso stub cases
  iso="$(mktemp -d)"; stub="$iso/bin"; cases="$iso/cases"
  mkdir -p "$stub" "$cases" "$iso/kopie"
  # Der Stub ist VOR wie NACH der Mutation rot: ohne den Wchter-Vorlauf wuerde der
  # Lauf die Roethe der Fall-Mutation zuschreiben und 'ok' melden.
  mkdir -p "$stub" "$cases" "$iso/kopie"
  printf 'x\n' >"$iso/kopie/ziel.txt"
  cat >"$stub/bats" <<STUB2
#!/usr/bin/env bash
printf 'not ok 1 egal\n'
exit 1
STUB2
  chmod +x "$stub/bats"
  narrow_case_fixture "$cases"
  run env "PATH=$stub:/usr/bin:/bin" bash -c "source '$DRIVER' 2>/dev/null || true
    WORK='$iso/kopie'; REPO='$iso/kopie'; CASES_DIR='$cases'
    run_case '$cases/01-narrow.sh'"
  rm -rf "$iso"
  grep -qF 'faellt schon VOR der Mutation' <<<"$output"
  grep -qF 'not ok 1 egal' <<<"$output"
  if grep -q '^mutate: ok' <<<"$output"; then
    echo "der Fall stand ohne Vorlauf als ok — die Roethe waere der Mutation zugeschrieben" >&3
    false
  fi
}

@test "driver: der Narrow-Zug haelt den env-Auszug ein und den Carrier" {
  local iso stub cases out
  iso="$(mktemp -d)"; stub="$iso/bin"; cases="$iso/cases"
  mkdir -p "$stub" "$cases" "$iso/kopie" "$iso/baum"
  printf 'alt\n' >"$iso/kopie/ziel.txt"
  printf 'alt\n' >"$iso/baum/ziel.txt"
  cat >"$stub/bats" <<STUB3
#!/usr/bin/env bash
if [ "\${MUTATE_CASES+x}" ] || [ "\${MUTATE_FORCE+x}" ]; then printf 'LEAK: MUTATE_...\n'; exit 4; fi
if [ -z "\${DCHECK_CARRIER-}" ] || [ -z "\${A_CHECK_CARRIER-}" ]; then printf 'KEIN CARRIER\n'; exit 4; fi
if grep -q mutiert "$iso/kopie/ziel.txt" 2>/dev/null; then printf 'not ok 1 egal\n'; exit 1; fi
printf 'ok 1 egal\n'
STUB3
  chmod +x "$stub/bats"
  narrow_case_fixture "$cases"
  run env "PATH=$stub:/usr/bin:/bin" MUTATE_CASES='01-narrow' MUTATE_FORCE=1 \
    bash -c "source '$DRIVER' 2>/dev/null || true
    WORK='$iso/kopie'; REPO='$iso/baum'; CASES_DIR='$cases'
    run_case '$cases/01-narrow.sh'"
  rm -rf "$iso"
  # Der Vorlauf-Zug (vor der Mutation) selbst muss sauber stehen — er faehrt zwei Zuege.
  grep -qE 'mutate: ok +01-narrow' <<<"$output"
  ! grep -qF 'LEAK' <<<"$output"
  ! grep -qF 'KEIN CARRIER' <<<"$output"
}

@test "driver: narrow_case leitet das bats-Target ab und entkoppelt ERE-Metazeichen" {
  local cases
  cases="$(mktemp -d)"
  printf '#!/usr/bin/env bash\n# files: ziel.txt\n# expect: form (a.b) * hier [x]\ntrue\n' >"$cases/01-muster.sh"
  run bash -c "source '$DRIVER' 2>/dev/null || true; narrow_case '$cases/01-muster.sh'"
  rm -rf "$cases"
  [ "$status" -eq 0 ]
  [ "$output" = "test-bats"$'\t'"form \(a\.b\) \* hier \[x\]" ]
}

@test "driver: narrow_case leitet das Go-Target bei Go-Test-Form ab" {
  local cases
  cases="$(mktemp -d)"
  printf '#!/usr/bin/env bash\n# files: ziel.go\n# expect: TestNarrowSensorFaehrtDenZug\ntrue\n' >"$cases/02-go.sh"
  run bash -c "source '$DRIVER' 2>/dev/null || true; narrow_case '$cases/02-go.sh'"
  rm -rf "$cases"
  [ "$status" -eq 0 ]
  [ "$output" = "test-go"$'\t'"TestNarrowSensorFaehrtDenZug" ]
}

@test "driver: narrow_case faellt bei mehrzeiliger oder leerer Erwartung auf die Stufe zurueck (kein Target)" {
  local cases
  cases="$(mktemp -d)"
  printf '#!/usr/bin/env bash\n# files: ziel.txt\n# expect: erstere\n# expect: zweite\ntrue\n' >"$cases/03-mehrzeilig.sh"
  printf '#!/usr/bin/env bash\n# files: ziel.txt\ntrue\n' >"$cases/04-leer.sh"
  run bash -c "source '$DRIVER' 2>/dev/null || true
    r1=0; narrow_case '$cases/03-mehrzeilig.sh' >/dev/null 2>&1 || r1=\$?
    r2=0; narrow_case '$cases/04-leer.sh' >/dev/null 2>&1 || r2=\$?
    printf 'r1=%s r2=%s\n' \$r1 \$r2"
  rm -rf "$cases"
  [ "$output" = "r1=1 r2=1" ]
}

@test "driver: narrow_case verlangt die Go-Test-Form bei ausdruecklicher Go-Stufe und verweigert das bats-Target dort" {
  local cases
  cases="$(mktemp -d)"
  printf '#!/usr/bin/env bash\n# files: ziel.txt\n# verify: test-go\n# expect: bats-titel\ntrue\n' >"$cases/05-gegenschlag.sh"
  printf '#!/usr/bin/env bash\n# files: ziel.txt\n# verify: test\n# expect: bats-titel\ntrue\n' >"$cases/06-voll.sh"
  run bash -c "source '$DRIVER' 2>/dev/null || true
    r1=0; narrow_case '$cases/05-gegenschlag.sh' >/dev/null 2>&1 || r1=\$?
    r2=0; narrow_case '$cases/06-voll.sh' >/dev/null 2>&1 || r2=\$?
    printf 'r1=%s r2=%s\n' \$r1 \$r2"
  rm -rf "$cases"
  [ "$output" = "r1=1 r2=1" ]
}

@test "driver: ein Fall ohne Narrow-Target faehrt den Check der Stufe wie bisher (make, nicht Narrow-Zug)" {
  local iso stub cases
  iso="$(mktemp -d)"; stub="$iso/bin"; cases="$iso/cases"
  mkdir -p "$stub" "$cases" "$iso/kopie"
  printf 'alt\n' >"$iso/kopie/ziel.txt"
  cat >"$stub/make" <<'STUB'
#!/usr/bin/env bash
printf '%s\n' "MAKE-ZUG: $*" >>"$MAKE_ZUG_LOG"
printf 'not ok 1 egal\n'
exit 1
STUB
  chmod +x "$stub/make" 2>/dev/null || chmod +x "$stub/make"
  cat >"$cases/07-fallback.sh" <<'CASE'
#!/usr/bin/env bash
# files: ziel.txt
# expect: egal
# verify: test
sed -i 's/alt/mutiert/' ziel.txt
CASE
  mkdir -p "$iso/baum"; printf 'alt\n' >"$iso/baum/ziel.txt"
  run env "PATH=$stub:/usr/bin:/bin" MAKE_ZUG_LOG="$iso/make.log" bash -c "source '$DRIVER' 2>/dev/null || true
    WORK='$iso/kopie'; REPO='$iso/baum'; CASES_DIR='$cases'
    run_case '$cases/07-fallback.sh'"
  local make_zug
  make_zug="$(cat "$iso/make.log" 2>/dev/null)"
  rm -rf "$iso"
  grep -qE '^mutate: ok +07-fallback' <<<"$output"
  grep -qF -- '-> egal rot' <<<"$output"
  # Der Stufen-Zug ging ueber make, nicht ueber bats/go: der Lauf-Zug-Name im Log.
  grep -qF "MAKE-ZUG: test" <<<"$make_zug"
}

# DER BASIS-ZUG: einmal je Lauf, beide Stufen, fail-closed vor der ersten Mutation
# (ADR-0120 Festlegung 1). Der Stub faerbt NUR test-bats rot — der Lauf bricht an ihm,
# bevor ein Fall faehrt; der Zahn: ohne den Basis-Zug im main-Zug stuende der rote
# Baum erst am faulen Stufen-Vorlauf des Workers, und die Faelle wuerden ihm
# zugerechnet statt dem Vorbestand.
@test "driver: der Basis-Zug bricht einen roten test-bats-Baum VOR der ersten Mutation ab" {
  teillauf_fake
  cat >"$TL_ROOT/bin/make" <<'STUB'
#!/usr/bin/env bash
for a in "$@"; do
  if [ "$a" = "-n" ]; then echo "docker build ."; exit 0; fi
done
for a in "$@"; do
  if [ "$a" = "environment-check" ]; then exit 0; fi
done
if grep -q mutiert datei.txt 2>/dev/null; then echo "not ok 1 erwartet-x"; exit 1; fi
printf 'not ok 1 BASIS-ROT\n'
exit 1
STUB
  chmod +x "$TL_ROOT/bin/make"
  teillauf '01-ok'
  [ "$status" -eq 1 ]
  grep -qF 'Basis-Zug einmal vor dem Fork (Kopie 1) — test-bats test-go, keine Mutation' <<<"$output"
  grep -qF 'ABBRUCH — make test-bats ist in der isolierten Kopie ohne Mutation rot' <<<"$output"
  grep -qF 'BASIS-ROT' <<<"$output"
  if grep -qE '^mutate: ok +01-ok' <<<"$output"; then
    echo "der Fall lief trotz rotem Basis-Baum — der Abbruch faellt still weg" >&3
    false
  fi
  rm -rf "$TL_ROOT"
}

# DER EINZELTOKEN-MIX: ein Lauf, dessen Faelle test-go und test-bats als EINZELMODUS
# tragen, faehrt im Basis-Zug JEDE vorkommende Stufe. Ein `case` ueber `used_modes` waere
# ein Zweig-Eins: der Faecher folgt JEDEM Token. Der Stump macht make test-go IMMER rot:
# post-Fix bricht der Lauf AM BASIS-ZUG ab, bevor ein Fall faehrt; ohne den Faecher stuende
# derselbe rote Baum erst am faulen Stufen-Vorlauf, und die Faelle wuerden ihm zugerechnet.

@test "driver: der Basis-Zug faehrt im Einzeltoken-Mix JEDE vorkommende Stufe (test-go neben test-bats)" {
  teillauf_fake
  printf '%s\n' '#!/usr/bin/env bash' '# files: datei.txt' '# expect: erwartet-x' '# verify: test-go' \
    'set -euo pipefail' "sed -i 's/inhalt/mutiert/' datei.txt" >"$TL_FAKE/test/mutations/04-go.sh"
  printf '%s\n' '#!/usr/bin/env bash' '# files: andere.txt' '# expect: erwartet-y' '# verify: test-bats' \
    'set -euo pipefail' "sed -i 's/inhalt/mutiert/' andere.txt" >"$TL_FAKE/test/mutations/05-bats.sh"
  cat >"$TL_ROOT/bin/make" <<'STUB'
#!/usr/bin/env bash
for a in "$@"; do
  if [ "$a" = "environment-check" ]; then exit 0; fi
done
if [ "$1" = "test-go" ]; then printf '%s\n' '--- FAIL: TESTGO-IMMER-ROT'; exit 1; fi
if grep -q mutiert datei.txt 2>/dev/null; then printf '%s\n' 'not ok 1 erwartet-x'; exit 1; fi
exit 0
STUB
  chmod +x "$TL_ROOT/bin/make"
  teillauf '04-go 05-bats'
  [ "$status" -eq 1 ]
  grep -qF 'Basis-Zug einmal vor dem Fork (Kopie 1) — test-go test-bats, keine Mutation' <<<"$output"
  grep -qF 'ABBRUCH — make test-go ist in der isolierten Kopie ohne Mutation rot' <<<"$output"
  if grep -qE '^mutate: ok' <<<"$output"; then
    echo "die Faelle liefen am roten test-go-Baum — der Basis-Zug liess die Stufe fallen" >&3
    false
  fi
  rm -rf "$TL_ROOT"
}

# DER LEERE TREFFER-SET (narrow_leer): ein `# expect:`-Filter, der keinen Testnamen trifft,
# endet bei bats mit Exit 0 ueber NULL Tests — der Vorlauf stunde vakuumgruen. Der Stump
# gibt KEINE TAP-Zeile aus: der Fall-Zug muss das laut am Fall melden, nicht ok stehen
# lassen ("kein Test je Filter — kein Beweis"). Positiv-Sonde ist die Wache darueber, dass
# ein Filter mit Treffern den Fall-Zug normal durchlaesst (die Wache VOR/nach rot).

@test "driver: ein Narrow-Filter, der NULL Tests faehrt, bricht laut statt vakuumgruen" {
  local iso stub cases
  iso="$(mktemp -d)"; stub="$iso/bin"; cases="$iso/cases"
  mkdir -p "$stub" "$cases" "$iso/kopie" "$iso/baum"
  printf 'alt\n' >"$iso/kopie/ziel.txt"
  printf 'alt\n' >"$iso/baum/ziel.txt"
  cat >"$stub/bats" <<'STUB'
#!/usr/bin/env bash
# Der Stump fuert NULL Tests: Exit 0 ohne eine ok/not-ok-Zeile — genau die
# Vakuum-Form, die ein `# expect:`-Filter ohne jeden Treffer faehrt.
exit 0
STUB
  chmod +x "$stub/bats"
  narrow_case_fixture "$cases"
  run env "PATH=$stub:/usr/bin:/bin" bash -c "source '$DRIVER' 2>/dev/null || true
    WORK='$iso/kopie'; REPO='$iso/baum'; CASES_DIR='$cases'
    run_case '$cases/01-narrow.sh'"
  echo "$output" >&3
  rm -rf "$iso"
  grep -qF 'fuhr NULL Tests' <<<"$output"
  if grep -qE '^mutate: ok' <<<"$output"; then
    echo "der Fall stand ueber NULL Tests als ok — der Vorlauf war vakuumgruen" >&3
    false
  fi
}
