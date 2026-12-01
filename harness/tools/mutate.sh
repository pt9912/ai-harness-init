#!/usr/bin/env bash
# mutate.sh — Mutations-Sensor fuer AGENTS.md Hard Rule 3.6 ("keine Zusage ohne
# rot gesehenes Gegenbeispiel"). Faehrt ein kuratiertes Set aus
# (Mutation -> erwartet rot faerbender Test) und meldet jeden Waechter, der
# seine Zaehne verloren hat.
#
# WARUM ES DIESES SKRIPT GIBT: 3.6 ist die einzige Hard Rule, die am RUHENDEN
# Baum nicht pruefbar ist — ein Test mit Zaehnen und einer ohne sehen identisch
# aus. Der Unterschied ist eine Eigenschaft der Entstehungsgeschichte. Die
# einzige Messung, die ihn sichtbar macht, ist Mutation. Ohne dieses Skript
# laege 3.6 nur im Feedforward-Quadranten, und Modul 9 nennt das "halb
# durchgesetzt".
#
# WAS ES NICHT LEISTET:
#   - HALTBARKEIT statt ENTSTEHUNG: ein neu geschriebener Waechter ohne Mutation
#     im Set bleibt unbewacht — kuratiert heisst unvollstaendig. Die
#     Entstehungs-Seite haengt an Schritt 19 der Pre-completion-Checkliste.
#   - KEINE Aussage ueber Waechter, die kein Fall adressiert. Der Treiber selbst
#     ist teilweise bewacht (test/mutate-driver.bats + Fall 09 decken failure_form,
#     nicht die uebrigen run_case-Zweige — Review-Befund NR-2, dieselbe
#     kuratiert-ist-unvollstaendig-Grenze).
#   - RICHTIGKEIT statt EXISTENZ/EINDEUTIGKEIT: eine `# files:`-Angabe wird ueber
#     resolve_file_spec AUFGELOEST, nicht gelesen — ein Bash-Glob (z.B.
#     `.harness/baseline/*/templates/…`) trifft gegen den EINEN vendored Baum,
#     ohne dessen Tag im Fall zu nennen, und ein Baseline-Sprung zieht darum
#     keinen Nachzug nach sich. Kein Treffer oder mehr als einer nennt den Fall
#     — mutation_targets bricht darauf den GANZEN Lauf ab (vor jeder
#     Isolationskopie), run_case meldet einen Befund fuer DIESEN Fall und der
#     Lauf geht mit den uebrigen weiter. Zeigt eine Angabe dagegen auf die
#     FALSCHE, aber existierende Datei, bleibt sie still gruen — geprueft sind
#     Existenz und Eindeutigkeit, nicht Richtigkeit.
#
# STALE LOCK (Review-Befund NR-1): der mkdir-Mutex traegt keine PID. Ein hart
# abgebrochener Lauf (SIGKILL, Stromausfall — nicht INT/TERM, die raeumt der trap)
# hinterlaesst .harness/state/mutate.lock, und jeder weitere Lauf bricht ab, bis
# es von Hand entfernt wird. Bewusst fail-closed: ein liegengebliebener Lock
# blockiert laut, statt einen zweiten Lauf auf denselben Baum zu lassen. Die
# Abbruch-Meldung nennt den Pfad; der Lock ist gitignored (.harness/state/).
# Nicht mehr auf `make test` beschraenkt: `# verify: smoke` faehrt einen Fall
# gegen den Tier-2-Sensor. Die frueher hier stehende Zusage "Waechter in
# make smoke sind bauartbedingt nicht abdeckbar" war eine Scope-Aussage, die als
# Architektur-Aussage auftrat (Review-Befund slice-026 F-5).
# Kein node/jq/python — bash, coreutils, GNU sed. `sed` statt `perl` (Befund F-4:
# die frueheren Faelle brauchten Host-perl, waehrend der Kopf "bash + coreutils"
# zusagte). Die Faelle nutzen `sed -i` und GNU-BRE-Escapes, sind also NICHT strikt
# POSIX — die zwischenzeitliche POSIX-Zusage griff weiter als der Code (N-3).
#
# FAIL-CLOSED, sechs Bedingungen. Der Sensor misst die ABWESENHEIT von Rot und
# koennte darum selbst still gruen werden; jede dieser Bedingungen schliesst
# einen Weg dorthin:
#   1. Das Mutations-Skript scheitert            -> Befund (nicht uebersprungen).
#   2. Die Mutation aendert die Datei NICHT      -> Befund. Das faengt den
#      veralteten Patch: waere er nur wirkungslos, saehe "kein Rot" wie
#      "Zaehne intakt" aus.
#   3. Der Sensor (`make test` bzw. `make smoke`, s. `# verify:`) bleibt GRUEN
#      -> Befund. Der eigentliche Zweck.
#   4. Der Sensor wird rot, aber der ERWARTETE Waechter steht nicht in seiner
#      FEHLSCHLAG-Ausgabe -> Befund. Rot aus dem falschen Grund ist kein Beleg.
#   5. Die Zieldatei(en) im HOST-Baum aendern sich waehrend eines Falls -> Befund und
#      ABBRUCH. Die Isolation ist dann gebrochen (oder es wurde parallel editiert);
#      beides macht jede weitere Messung wertlos.
#   6. Ein Beleg-Uebersprung greift NUR bei exaktem Schluessel-Treffer eines
#      vollstaendig gruenen Vorlaufs (ADR-0035, s. isolation_key/finalize_belief);
#      ein nicht berechenbarer Schluessel deaktiviert ihn, ein Lauf mit Befund
#      hinterlaesst KEINEN Beleg, und MUTATE_FORCE erzwingt den vollen Lauf.
#
# BELEG STATT LAUF (ADR-0035): ein zweiter Lauf ueber IDENTISCHEM Pruefgegenstand fragt
# nichts, was der erste nicht beantwortet hat. War der letzte Lauf ueber demselben
# Schluessel vollstaendig gruen (fail_count == 0), gibt DIESER Lauf den frueheren Beleg
# aus, statt den Fall-Satz erneut zu fahren — Exit 0, Beleg-Stand genannt, KEINE Fall-Zahl
# behauptet (der Lauf hat keine gemessen). BEZUGSMENGE des Schluessels ist die
# Isolationskopie aus prepare_isolation (isolation_key_files), NICHT der ganze Arbeitsbaum
# und NICHT harness/tools/working-tree-hash.sh — eine zweite, fuer den Gate-Nachweis
# gepflegte Definition desselben Wortes waere gegen diese hier drift-faehig. EINE
# deklarierte AUSNAHME zusaetzlich zur Kopier-Definition: `.git` (ISOLATION_KEY_EXEMPT) —
# die Kopie braucht es nur fuer die Projektwurzel, ein Schluessel darueber bewegte sich mit
# jedem Commit ohne Inhaltsaenderung. BENANNTER REST, den KEIN baum-abgeleiteter Schluessel
# deckt: der lokale Docker-Cache-Zustand und die Host-Werkzeuge selbst (bash, tar, git,
# docker) — MUTATE_FORCE=1 erzwingt darum den vollen Lauf auch ueber unveraendertem
# Pruefgegenstand, und die Uebersprung-Meldung nennt diesen Rest. EIN Beleg-Slot, nicht
# einer je Schluessel: ein Lauf ueber einem ANDEREN Pruefgegenstand entwertet ihn (siehe
# clear_belief), auch wenn der vorige Schluessel nie widerlegt wurde — kehrt der Baum
# danach zu diesem frueheren, tatsaechlich gruenen Stand zurueck, faehrt der naechste
# Lauf trotzdem wieder voll. Ein voller Lauf, der den Fall-Satz faehrt, nennt seinen Schluessel
# nach dem Bericht (report_key) — auch bei einem Befund, der den Slot leert.
#
# TEILLAUF (MUTATE_CASES): `MUTATE_CASES='<fall> <fall> …'` faehrt nur die genannten Faelle;
# ein Name ist der Fall-Name, wie ihn `mutate: BEFUND  <fall>` nennt, mehrere sind durch
# Leerzeichen getrennt. Ein unbekannter, ein leerer (gesetzt, ohne Namen) und ein doppelt
# genannter Name enden mit ABBRUCH und dem Namen, bevor eine Isolationskopie entsteht
# (select_cases). Der Beleg-Slot gehoert dem VOLLEN Lauf: ein Teillauf uebergeht ihn nie
# (der Filter ist eine ausdrueckliche Anfrage, auch bei passendem Schluessel), schreibt ihn
# nie (kein finalize_belief), loescht ihn nie (keine Sofort-Entwertung) und sagt in seiner
# Ausgabe `TEILLAUF <n> von <total> — kein Beleg` samt Schluessel und ok-Faellen
# (report_partial). Ein Teillauf mit Befund laesst einen stehenden Beleg stehen: der Slot
# sagt „der letzte VOLLE Lauf war gruen", das bleibt eine Aussage ueber jenen Lauf; der
# Befund steht im Exit und in der Ausgabe des Teillaufs. Sensor: test/mutate-driver.bats
# „driver: ein Teillauf schreibt den Beleg-Slot nie".
#
# VOLLAUF-SPERRE: ohne MUTATE_CASES und MUTATE_FORCE bricht der Lauf ab, bevor eine
# Isolationskopie entsteht — ausgenommen der Beleg-Uebersprung (ADR-0035): ein
# gueltiger Beleg entlastet den Aufruf, bevor die Sperre fragt. Der lokale Vollauf
# ist damit an MUTATE_FORCE=1 gebunden — die ausdrueckliche Zustimmung, die die
# Beleg-Mechanik unveraendert laesst — und der regelmaessige Vollsweep laeuft als
# CI-Workflow (mutate.yml), der MUTATE_CASES je Shard setzt. Sensor:
# test/mutate-driver.bats „driver: ohne MUTATE_CASES bricht der Lauf ab, bevor
# kopiert wird" und „driver: ein gueltiger Beleg entlastet den Aufruf vor der
# Vollauf-Sperre".
#
# KONKURRENZ-KLASSE: ein zeitgleicher zweiter Mutations-Treiber auf demselben HOST teilt
# mit diesem Lauf die Ressourcen, die je Host gelten — Docker-Image-Tags, Build-Cache und
# TMPDIR der E2E-Modi —, ohne an dessen Lock zu liegen: der Lock serialisiert denselben
# Repo-Weg, nicht den Host. Je Lauf-Start misst der Konkurrenz-Fingerprint
# (konkurrenz_pruefen, nach dem Carrier-Vorabzug) die aktive Konkurrenz ueber
# /proc/<pid>/cmdline — vorderstes argv-Element auf harness/tools/mutate.sh —
# ausserhalb der eigenen Prozesskette und MARKIERT sie mit einer
# Warnung — kein ABBRUCH und keine Umgebungs-Vorbedingung, die Exit-Klassen (1/2/4/130)
# bleiben unberuehrt. Den Befund eines smoke/full-smoke-Falls liest der Attributions-Zug
# (run_case, konkurrenz_attribution) darunter als Konkurrenz-Klasse statt dem Baum-Verdikt
# („AUSGANG BAUM"): der Befund bleibt ein Fall-Befund — das Rot am benannten Waechter und
# der je-fall-Rot-Stempel aendern sich nicht (ADR-0116). ZWEI GRENZEN: die Klasse benennt
# die Umgebung eines Befunds, nicht seine Ursache; und die Lesung ist ein /proc-Fenster —
# ein zwischen Lesung und Fall-Start endender Nachbar wird gemeldet, ein zwischenzeitlich
# startender nicht. Sensor: test/mutate-driver.bats, Block-Gruppe "Konkurrenz-Fingerprint
# und -Attribution"; Zahn: test/mutations/895 (MR-071/MR-090) · seit
# slice-mutations-befund-attribution-konkurrenz.
#
# NICHT in `make gates` — der Grund ist die LAUFZEIT: je Fall ein voller Sensor-Lauf,
# und die Fall-Menge waechst mit jedem bewachten Waechter. Was der Lauf HEUTE kostet,
# sagt er selbst am Ende (`report_times`), statt es hier als Zahl zu behaupten, die mit
# dem Bestand wandert.
# Der frueher hier stehende Grund („dieser Sensor veraendert den Arbeitsbaum") ist
# mit slice-047 entfallen und wurde ERSETZT, nicht ergaenzt — eine gewanderte Grenze
# umzuschreiben statt zu kommentieren haelt den Kopf ehrlich. Nicht-Gate-Verify neben
# `make smoke`, gebunden an DoD-Verify/Closure (LH-QA-01).
#
# PREIS EINES `# verify: full-smoke`-FALLS, damit die naechste Zusage ihn kennt, bevor
# sie ihn ausloest: der Modus bootstrappt in tmp-Repos und faehrt dort echte
# Docker-Gates. Der Gruen-Vorlauf faehrt jeden benutzten Modus EINMAL, danach faehrt
# jeder Fall seinen eigenen Lauf — der erste solche Fall kostet also zwei Laeufe, jeder
# weitere einen. Gemessen am 2026-08-23 auf dieser Maschine mit
# `/usr/bin/time -f 'FULLSMOKE_SECONDS=%e' make full-smoke`: unmutiert 90.00 s und
# 136.16 s, beide Exit 0 — zwei Laeufe ueber denselben Baum, dazwischen hat ein
# `make mutate` den Docker-Cache umgewaelzt. Der Cache-Zustand ist damit der groessere
# Posten als der Baum, und eine einzelne Zahl waere hier eine Genauigkeit, die es nicht
# gibt. Mit der Mutation von test/mutations/152 53.32 s, Exit 2 (dasselbe Kommando ueber
# dem mutierten Baum): ein Fall-Lauf bricht am getroffenen Waechter ab und ist darum
# kuerzer als der vollstaendige Vorlauf. Wer den Aufschlag gegen die Gesamtlaufzeit
# halten will, rechnet ihn aus diesen Werten.
#
# ISOLATION: der Baum wird JE WORKER nach ausserhalb des Repos kopiert; Seds und
# Sensor-Laeufe treffen nur diese Kopien. Ausserhalb, weil ein Verzeichnis UNTER
# dem Repo ungetrackt im Working Tree laege und den MR-003-Stop-Hook-Hash verschoebe.
# Der Treiber BELEGT die Unversehrtheit selbst — je Fall zwischen Mutation und Restore,
# und einmal ueber alle Ziele am Ende —, statt sie zuzusagen.
#
# PARALLEL, DYNAMISCH ZUGETEILT: MUTATE_JOBS Worker ziehen ihre Faelle aus einer
# gemeinsamen Warteschlange, statt einen fest zugeteilten Block abzuarbeiten. Ein
# statischer Schnitt taugt hier nicht — die Fall-Kosten streuen um mehr als eine
# Groessenordnung (eine bats-Stufe gegen einen full-smoke-Lauf), und der Worker mit dem
# teuren Block bestimmte allein die Wanduhr-Zeit, waehrend die uebrigen leerliefen.
#
# DAS VERDIKT HAENGT NICHT AN DER WORKER-ZAHL, und das ist die Bedingung, unter der
# MUTATE_JOBS ueberhaupt eine Stellschraube sein darf (LH-QA-02): dieselbe Fall-Menge,
# dasselbe Ergebnis, egal ueber wie viele Worker sie lief. Getragen wird das von drei
# Eigenschaften, nicht von Zuversicht — der Vorbestand fuehrt der Basis-Zug einmal je
# Lauf an der Kopie 1, je Fall den Vorlauf am benannten Waechter (ADR-0120 Festlegungen
# 1-2), und die Stufen ohne Narrow-Target faehrt jeder Worker in SEINER Kopie
# (green_prerun, faul); der zusammengefuehrte Bericht BELEGT, dass jede
# Fall-ID genau einmal gelaufen ist (merge_report), statt es aus „alle Worker sind
# zurueck" zu folgern; und die Modi, deren Urteil an einem geteilten Docker-Tag haengt,
# laufen in EINER Spur (is_heavy_mode). Ein Worker, der stirbt, und ein Fall, den die
# Warteschlange nie ausgibt, sind beide ein Befund.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
CASES_DIR="$REPO/test/mutations"
BACKUP=""
# WORK ist der Baum, gegen den mutiert und gemessen wird — die isolierte Kopie.
# Bis prepare_isolation() sie anlegt, ist er leer; run_case laeuft NIE gegen $REPO.
WORK=""
ISO_ROOT=""
# PRERUN_LOG_DIR: das mktemp-Verzeichnis, in dem der Gruen-Vorlauf sein Protokoll
# fuehrt. Leer, bis green_prerun es anlegt; cleanup() raeumt es weg.
PRERUN_LOG_DIR=""
# HOST_BEFORE: Fingerabdruck der Mutations-Ziele im HOST-Baum vor dem Lauf (run_case
# vergleicht mitten im Lauf dagegen).
HOST_BEFORE=""

LOCK="$REPO/.harness/state/mutate.lock"
HAVE_LOCK=""

# KONKURRENZ_PIDS: die Markierung des Konkurrenz-Fingerprints — die PIDs zweiter
# Mutations-Treiber auf diesem Host, ausserhalb der eigenen Prozesskette. Leer ohne
# Konkurrenz-Lesung; gelesen wird sie vom Attributions-Zug (run_case), nicht von main().
KONKURRENZ_PIDS=""

# BELIEF ist der Ablageort des Beleg-Schluessels eines vollstaendig gruenen Laufs —
# dieselbe Ablage wie der Gate-Nachweis (.harness/state/gates-passed.diffsha), aber ein
# Baum-Hash statt eines Namens, der Commit/Diff nahelegte: ADR-0035 Festlegung 3 schliesst
# harness/tools/working-tree-hash.sh als Schluessel ausdruecklich aus.
BELIEF="$REPO/.harness/state/mutate-passed.key"

# write_belief traegt den Schluessel <1> als Beleg ein.
write_belief() {
  mkdir -p "$(dirname "$BELIEF")"
  printf '%s\n' "$1" >"$BELIEF"
}

# clear_belief entfernt einen bestehenden Beleg — auch einen zum AKTUELLEN Schluessel: ein
# Lauf, der trotz uebereinstimmendem Schluessel rot wird (moeglich unter MUTATE_FORCE),
# widerlegt die vorige Zusage, und ein spaeterer, nicht erzwungener Lauf darf sie nicht
# erben.
clear_belief() {
  rm -f "$BELIEF"
}

# finalize_belief traegt den Beleg fuer den Schluessel <1> gemaess dem AKTUELLEN
# fail_count ein oder entfernt ihn. Ausgelagert aus main(), damit
# test/mutate-driver.bats die Zusage "ein Lauf mit Befund hinterlaesst keinen Beleg"
# (ADR-0035 Fitness Function) ohne einen kompletten Lauf pruefen kann.
finalize_belief() {
  local key="$1"
  if [ "$fail_count" -eq 0 ]; then
    [ -n "$key" ] && write_belief "$key"
  else
    clear_belief
  fi
}

# JOBS ist die Zahl der Worker; jeder traegt eine eigene isolierte Kopie. Der Default ist
# eine ZEIT-Stellschraube, keine Verdikt-Stellschraube (s. Kopf): 4, weil die Reihe ueber
# N=1/4/6/8 bei N=4 den Sprung bringt und N=6/8 nur noch 6-7 % daraufsetzen. Ein FESTER
# Default statt einer Ableitung aus `nproc`: leitete er sich aus der Maschine ab, waeren
# zwei Laeufe auf zwei Maschinen in ihrer Wanduhr nicht mehr vergleichbar — und
# Vergleichbarkeit ist genau das, wofuer die Zeiten erhoben werden.
JOBS="${MUTATE_JOBS:-4}"

# require_positive_int ist die fail-closed-Pruefung fuer JEDE von aussen gesetzte Zahl des
# Treibers — EINE Quelle fuer beide Vorgaben, weil zwei getrennt gepflegte Pruefungen genau
# die Drift-Konstruktion sind, die dieses Repo an failure_form schon einmal beseitigt hat.
# Leer, nicht-numerisch, negativ, gebrochen und null fallen alle durch: nichts davon ist
# eine Worker-Zahl, und nichts davon ist eine Sekundenzahl.
require_positive_int() {
  case "$1" in
    "" | *[!0-9]*) return 1 ;;
  esac
  [ "$1" -ge 1 ]
}
# RUN_DIR sammelt Warteschlangen, Cursor, Fall-Protokolle und Statuszeilen EINES Laufs.
# Es liegt unter ISO_ROOT, also ausserhalb des Repos — dieselbe Ortsregel wie fuer die
# Kopien und aus demselben Grund (MR-003-Stempel ueber getrackte UND untrackte Dateien).
RUN_DIR=""
# WORKER_ID steht in den Meldungen, die ein Worker ausserhalb eines Falls schreibt.
# Leer im Elternprozess.
WORKER_ID=""
# CASE_NAMES bildet die Fall-NUMMER auf den Fall-NAMEN ab (1-basiert). merge_report
# braucht den Namen fuer Faelle, die kein Ergebnis geliefert haben — deren Statuszeile
# fehlt ja gerade, und eine Meldung mit blosser Nummer waere keine Adresse.
declare -a CASE_NAMES=()
# CASE_MODES bildet die Fall-NUMMER auf ihren Sensor-Modus ab (1-basiert). Die Modi
# werden in einem ERSTEN Durchgang erhoben: erst die vollstaendige Modus-Menge sagt,
# welche Spur ein Fall bekommt.
declare -a CASE_MODES=()
# HEAVY_MODES ist die serielle Spur, einmal je Lauf erhoben (is_heavy_mode). Leer
# heisst: kein Modus teilt sich einen Tag ueber den Bau hinaus.
HEAVY_MODES=" "

restore() {
  [ -n "$BACKUP" ] || return 0
  # Alles zurueckspielen, was gesichert wurde. tar bewahrt die relativen Pfade.
  # Ziel ist die KOPIE ($WORK), nie der Host-Baum (slice-047).
  if [ -f "$BACKUP/files.tar" ] && [ -n "$WORK" ]; then
    tar -xf "$BACKUP/files.tar" -C "$WORK"
  fi
  rm -rf "$BACKUP"
  BACKUP=""
}

# fingerprint_of_list hasht die INHALTE einer NUL-separierten Dateiliste (relativ zu
# dir), die auf stdin kommt. Getrennt von der Listen-BESCHAFFUNG, damit die Rechen-
# Eigenschaft ohne git pruefbar ist — der bats-Container traegt kein git.
fingerprint_of_list() {
  local dir="$1"
  ( cd "$dir" && LC_ALL=C sort -z | xargs -0 -r sha256sum ) | sha256sum | cut -d' ' -f1
}

# resolve_file_spec loest EINE `# files:`-Angabe (Bash-Glob oder literaler Pfad)
# gegen root auf: `compgen -G` matcht das Muster relativ zu root und prueft damit
# zugleich die EXISTENZ — ein Muster ohne Metazeichen trifft nur sich selbst, und
# nur, wenn ETWAS unter diesem Namen da ist (eine Datei ODER ein Verzeichnis;
# die Unterscheidung trifft compgen -G nicht). GENAU EIN Treffer -> der Pfad auf
# stdout, Exit 0. Kein Treffer oder mehr als einer -> Exit 1, nichts auf
# stdout: eine mehrdeutige oder ins Leere zeigende Angabe wird verworfen, nicht
# geraten.
#
# EINE Funktion fuer beide Leser der `# files:`-Zeile — mutation_targets (die
# Vereinigung fuer target_fingerprint) und run_case (file_list fuer tar/
# sha256sum) —, damit ein Tag-Sprung im vendored Baum (`.harness/baseline/<tag>/…`)
# nicht an zwei Stellen getrennt nachgezogen werden muss: zwei getrennt gepflegte
# Ausloesungen waeren dieselbe Drift-Konstruktion wie bei failure_form (eine
# Quelle, keine zweite Liste).
resolve_file_spec() {
  local root="$1" spec="$2" matches n
  matches="$(cd "$root" 2>/dev/null && compgen -G "$spec" 2>/dev/null)" || return 1
  n="$(printf '%s\n' "$matches" | sed '/^$/d' | wc -l)"
  [ "$n" -eq 1 ] || return 1
  printf '%s' "$matches"
}

# mutation_targets loest jede `# files:`-Angabe unter cases_dir gegen root auf und
# liefert die Vereinigung der Treffer, zeilenweise und sortiert — genau die
# Dateien, die ein Isolations-Bruch im Host-Baum beschaedigen koennte. Iteriert
# PRO Fall, damit ein Abbruch den FALL nennt, dessen Angabe nicht genau eine
# Datei trifft — sonst schrumpfte die Ziel-Menge leiser, als LH-QA-01 zulaesst.
mutation_targets() {
  local cases_dir="$1" root="$2" case_file spec resolved
  local -a resolved_all=()
  for case_file in "$cases_dir"/*.sh; do
    while IFS= read -r spec; do
      [ -n "$spec" ] || continue
      if ! resolved="$(resolve_file_spec "$root" "$spec")"; then
        echo "mutate: ABBRUCH — $(basename "$case_file" .sh): '# files: $spec' loest gegen $root nicht auf genau eine Datei auf." >&2
        return 1
      fi
      resolved_all+=("$resolved")
    done < <(sed -n 's/^# files: //p' "$case_file" | tr ' ' '\n' | sed '/^$/d')
  done
  printf '%s\n' "${resolved_all[@]}" | LC_ALL=C sort -u
}

# target_fingerprint hasht diese Dateien im Baum root. Er ist der Beleg der Kern-Zusage
# des Sensors: „ein Lauf veraendert den Host-Baum nicht."
#
# BEWUSST NUR die Mutations-Ziele, nicht der ganze Baum: sonst roetet jede parallele
# Arbeit am Repo (Doku, Slice-Dateien, Reviews) den Lauf — und die Isolation verloere
# genau den Nutzen, fuer den sie gebaut ist. Der Preis: schreibt ein kuenftiger Defekt
# in eine Host-Datei AUSSERHALB dieser Menge, faellt es hier nicht auf. Die Menge deckt
# ab, was die Faelle anfassen; mehr behauptet dieser Waechter nicht.
#
# FAIL-CLOSED: leere Ziel-Liste, nicht aufloesende Angabe oder fehlende Datei -> Exit
# != 0, kein Hash ueber die leere Menge (zwei leere Hashes waeren gleich und meldeten
# „unveraendert", ohne je gemessen zu haben).
target_fingerprint() {
  local root="$1" cases="$2" targets
  targets="$(mutation_targets "$cases" "$root")" || return 1
  [ -n "$targets" ] || return 1
  printf '%s\n' "$targets" | tr '\n' '\0' | fingerprint_of_list "$root"
}

# isolation_path liefert den Zielpfad der Kopie und VERWEIGERT fail-closed ein Ziel
# unter dem Repo (die slice-044-Falle: ein ungetracktes Verzeichnis im Working Tree
# verschoebe den MR-003-Stop-Hook-Hash und traege die Mutationen zurueck in genau den
# Baum, den die lesenden Rollen messen). Rein — kein Kopieren: so ist die Ortsregel
# pruefbar, ohne dass jeder Test 8 MB schiebt (Review F-5/F-7).
isolation_path() {
  local root="$1" dest="$1/repo"
  case "$dest" in
    "$REPO" | "$REPO"/*)
      echo "mutate: ABBRUCH — die Isolation laege unter dem Repo ($dest)." >&2
      return 1
      ;;
  esac
  [ -n "$root" ] || { echo "mutate: ABBRUCH — leere Isolations-Wurzel." >&2; return 1; }
  printf '%s' "$dest"
}

# ISOLATION_EXCLUDES ist DIE Ausschluss-Menge der Isolationskopie — eine benannte
# Definition statt eines Inline-`--exclude=` im tar-Aufruf, weil zwei Ableitungen aus
# EINER Quelle folgen: was prepare_isolation kopiert, und was isolation_key_files in den
# Beleg-Schluessel aufnimmt (ADR-0035 Festlegung 3). Pfade relativ zur Projektwurzel, in
# tar-Exclude-Syntax (fuehrendes "./"). Heute genau ein Eintrag: der Laufzustand — Lock
# und Beleg jedes mutate-Laufs — darf sich selbst nicht in die Kopie oder den Schluessel
# schreiben.
ISOLATION_EXCLUDES=(./.harness/state)

# ISOLATION_KEY_EXEMPT ist die DEKLARIERTE Ausnahme des Schluessels obenauf auf
# ISOLATION_EXCLUDES (ADR-0035 Festlegung 3: hier deklariert, hier begruendet, als Rest
# gezaehlt statt als Deckung). Heute genau ein Eintrag: `.git`. Die Kopie braucht `.git`
# nur fuer die Projektwurzel (`# verify: ci-lint` faehrt actionlint, das ohne sie
# abbricht) — `.dockerignore` nimmt `.git` ohnehin aus jedem Docker-Build-Kontext, und ein
# Schluessel UEBER `.git` bewegt sich mit jedem Commit ohne Inhaltsaenderung. Waechst diese
# Liste, ist DAS der sichtbare Ort: sie ist Gegenstand von test/mutate-driver.bats
# "driver: jeder von prepare_isolation kopierte Pfad geht in den Schluessel ein oder steht
# in der Ausnahmeliste".
ISOLATION_KEY_EXEMPT=(./.git)

# isolation_tar_args setzt die uebergebenen Pfade in tar-Exclude-Argumente um — EINE
# Funktion fuer beide Listen oben statt zweier fast gleicher Umsetzungen; zwei getrennt
# gepflegte Umsetzungen sind dieselbe Drift-Konstruktion, die dieses Repo an failure_form
# schon einmal beseitigt hat.
isolation_tar_args() {
  local p
  for p in "$@"; do
    printf -- '--exclude=%s\n' "$p"
  done
}

# prepare_isolation kopiert den Host-Baum JE WORKER an diesen Ort — main() ruft sie
# JOBS-mal, jede Kopie traegt genau einen Worker. Die Kopie IST
# das Repo — inklusive `.git`: `make ci-lint` faehrt actionlint, und das bricht ohne
# git-Projektwurzel ab („no project was found in any parent directories"). Der erste
# Entwurf sparte `.git` aus; der Gruen-Vorlauf fing es. Ausgeschlossen bleibt, was
# ISOLATION_EXCLUDES nennt. tar statt rsync/cp -a: tar ist im Repo ohnehin die
# Sicherungs-Mechanik (LH-QA-03). Der Platzbedarf ist der der Kopie MAL JOBS: `du -sh
# --exclude=./.harness/state .` -> 51M (2026-08-27), davon 39M `.git`, das `make ci-lint`
# braucht.
prepare_isolation() {
  local dest
  dest="$(isolation_path "$1")" || return 1
  mkdir -p "$dest"
  local -a excl
  mapfile -t excl < <(isolation_tar_args "${ISOLATION_EXCLUDES[@]}")
  ( cd "$REPO" && tar -cf - "${excl[@]}" . ) | tar -xf - -C "$dest"
  printf '%s' "$dest"
}

# kopie_carrier legt nach dem tar-Zug von prepare_isolation JEDE Worker-Kopie unter
# $REPO/.harness/state/bin ab — dieselbe Ablage, die carrier_vorabzug misst und die
# Gates-/Stufen-Zuege der Kopie lesen; ISOLATION_EXCLUDES schliesst den ganzen
# Laufzustand aus, und ohne diese Ablage fehlt der Kopie das bin-Verzeichnis, an dem
# ihre Basis-Zug- und Stufen-Zuege (Carrier-Ableitung der Rezepte, relative Carrier-Pfade)
# den Carrier suchen. Der Schritt kopiert NUR .harness/state/bin (ganzer Ablage-Inhalt,
# darunter die zwei Carrier-Pfade) und laeuft NICHT ueber prepare_isolation: der
# Beleg-Schluessel (isolation_key_files, ADR-0035
# Festlegung 3) misst weiter genau die tar-Menge, die je-Check-Key-Ablagen und Beleg-Slots
# bleiben draussen (ADR-0116: Stempel je Fall Host-seitig, kein Kopien-Verbrauch). FAIL-CLOSED: fehlt auf
# dem Host ein Carrier an diesem Pfad, bricht der Schritt laut — der Carrier-Vorabzug
# prueft dieselben zwei Pfade mit Existenz, Ausfuehrbarkeit und Probe schon VOR der
# Isolationskopie, und im Treiber-Zug haelt er die Klasse an seiner Station davor; dieser
# Zug haelt die laut-Form am Ablage-Ort selbst.
# Sensor: test/mutate-driver.bats „driver: die Carrier-Ablage bricht laut ab, wenn der
# Host die Quelle nicht traegt" · Fall 891 entzieht die laut-Form · seit
# slice-mutate-isolation-traeger.
kopie_carrier() {
  local src="$REPO/.harness/state/bin"
  if [ ! -e "$src/d-check" ] || [ ! -e "$src/a-check" ]; then
    echo "mutate: ABBRUCH — die Carrier-Ablage je Kopie hat keine Quelle: $src traegt nicht beide Carrier (d-check, a-check) — die Ablage traegt make dcheck-fetch / make acheck-fetch (ADR-0109)." >&2
    return 1
  fi
  mkdir -p "$1/.harness/state" || return 1
  cp -a "$src" "$1/.harness/state/bin" || return 1
}

# isolation_kopien faehrt den Fork-Punkt JE WORKER: Kopie anlegen, tar-Zug von
# prepare_isolation, Ortsregel, Carrier-Ablage. Der Basis-Zug (unten in main()) liest
# seine Kopie 1 bereits mit Carrier, und jeder faehrt sein Stufen-Vorlauf an seiner.
# GRENZE: kopie_carrier traegt nichts aus .harness/state ausser dem bin-Verzeichnis —
# der Laufzustand (Lock, Beleg-Slot, je-Check-Key-Ablagen) bleibt ausgeschlossen
# (ISOLATION_EXCLUDES byte-identisch).
isolation_kopien() {
  local j
  for ((j = 1; j <= JOBS; j++)); do
    mkdir -p "$ISO_ROOT/w$j"
    WORK="$(prepare_isolation "$ISO_ROOT/w$j")"
    require_isolated || exit 1
    kopie_carrier "$WORK" || exit 1
  done
  echo "mutate: $JOBS isolierte Kopie(n) unter $ISO_ROOT — der Host-Baum wird NICHT veraendert."
}

# isolation_key_files listet die Pfade, die IN DEN SCHLUESSEL eingehen: dieselbe
# ISOLATION_EXCLUDES-Definition wie prepare_isolation, zusaetzlich gefiltert um
# ISOLATION_KEY_EXEMPT (ADR-0035 Festlegung 3). Lauf direkt gegen $REPO, nicht gegen eine
# materialisierte Kopie — derselbe tar-Aufruf wie beim Kopieren, ohne den Umweg ueber die
# Platte, und darum bereits VOR der ersten Isolations-Kopie auswertbar. Sortiert;
# Verzeichnis-Eintraege (tar-Zeilen auf "/") sind keine Dateien und fallen heraus.
isolation_key_files() {
  local -a excl kexcl
  mapfile -t excl < <(isolation_tar_args "${ISOLATION_EXCLUDES[@]}")
  mapfile -t kexcl < <(isolation_tar_args "${ISOLATION_KEY_EXEMPT[@]}")
  ( cd "$REPO" && tar -cf - "${excl[@]}" "${kexcl[@]}" . ) | tar -tf - \
    | sed 's|^\./||; /^$/d' | grep -v '/$' | LC_ALL=C sort -u
}

# isolation_key ist der Inhalts-Hash ueber isolation_key_files — der Schluessel, gegen den
# ein Beleg-Uebersprung geprueft wird (ADR-0035). FAIL-CLOSED wie target_fingerprint: eine
# leere Liste liefert KEINEN Hash — zwei leere Hashes waeren gleich und meldeten
# "unveraendert", ohne je gemessen zu haben.
isolation_key() {
  local files
  files="$(isolation_key_files)" || return 1
  [ -n "$files" ] || return 1
  printf '%s\n' "$files" | tr '\n' '\0' | fingerprint_of_list "$REPO"
}

# prepare_prerun_log legt das Verzeichnis fuer das Protokoll des Gruen-Vorlaufs an und
# liefert den Pfad der Log-Datei darin — dasselbe mktemp-Muster, das run_case fuer sein
# Sensor-Log benutzt, und dieselbe Ortsregel wie isolation_path: ein Ziel UNTER dem Repo
# faellt fail-closed. Wohin `mktemp -d -p "${TMPDIR:-/tmp}"` zeigt, entscheidet $TMPDIR
# explizit — ein blosses `mktemp -d` ignoriert $TMPDIR auf BSD-mktemp (macOS) und legt
# immer unter dem System-Default (/var/folders/…) an, unabhaengig vom gesetzten Wert.
# Im Repo laege das Protokoll ungetrackt im Working Tree und verschoebe mitten im Lauf den
# MR-003-Nachweis-Stempel, den harness/tools/working-tree-hash.sh ueber getrackte UND
# untrackte Dateien rechnet.
#
# Ohne Zugriff auf die Globalen: das Verzeichnis traegt der Aufrufer in PRERUN_LOG_DIR
# ein, damit cleanup() es findet. So faehrt test/mutate-driver.bats die Ortsregel, ohne
# dass der EXIT-trap des gesourcten Treibers das Messobjekt vorher wegraeumt.
prepare_prerun_log() {
  local dir
  dir="$(mktemp -d -p "${TMPDIR:-/tmp}")" || return 1
  case "$dir" in
    "$REPO" | "$REPO"/*)
      echo "mutate: ABBRUCH — das Vorlauf-Protokoll laege im Repo ($dir)." >&2
      rm -rf "$dir"; return 1 ;;
  esac
  printf '%s' "$dir/prerun.log"
}

# DER CARRIER-VORABZUG (ADR-0109): die zwei Carrier — das d-check- und das a-check-Binary
# an ihren abgelegten Pfaden — sind die Schaltung, an der jeder Sensor-Zug dieses Treibers
# haengt: sensor_lauf und der make-Zug setzen beide Pfade an jedem ihrer Zuege. Ein Binary,
# das dort fehlt, tritt oder schweigt, stirbt an keiner Schranke dieses Kopfes, sondern am
# ersten carrier-gebundenen Zug — nach Isolationskopie und Basis-Vorlauf, und dort als
# Fall-Befund („kein Ergebnis im Log") statt als Schaltungs-Befund mit benanntem Pfad.
# Die Funktion misst die Schaltung einmal je Lauf, BEVOR main() Beleg-Lesung,
# Beleg-Entwertung, Isolationskopie und Basis-Vorlauf beruehrt: je Carrier Existenz,
# Ausfuehrbarkeit und eine Probe-Instanz (`--help` — die Form, die die Binaries tragen;
# `--version` kennen sie nicht). Je Form bricht sie mit benannter Form ab — fehlt ·
# nicht ausfuehrbar · Probe schweigt —, Klasse Umgebungs-Befund (Exit 4), getrennt von
# Test-Ausgaengen.
# GRENZE: die Probe sagt, dass das Binary ein Zeugnis schreibt, nicht, WELCHE Fassung es
# traegt — ein veraltetes Binary am richtigen Pfad geht hier durch; die Fassung traegt der
# Fetch mit seiner Digest-Kette (Kopf von harness/tools/dcheck-fetch.sh), nicht dieser Check.
# Sensor: test/mutate-driver.bats, vier Tests je wörtlich —
# „driver: der Carrier-Vorabzug bricht an 'fehlt' ab, bevor Beleg-Entwertung,
# Isolationskopie und Basis-Vorlauf fragen" ·
# „driver: der Carrier-Vorabzug bricht an 'nicht ausfuehrbar' ab und nennt den Pfad" ·
# „driver: der Carrier-Vorabzug bricht an 'Probe schweigt' ab und nennt Probeform und Ausgang" ·
# „driver: der Carrier-Vorabzug bricht ab, BEVOR der Basis-Vorlauf make ruft";
# · seit slice-mutations-vorabzug-carrier-30s.
carrier_vorabzug() {
  local pfad name fetch out rc
  for pfad in "$REPO/.harness/state/bin/d-check" "$REPO/.harness/state/bin/a-check"; do
    name="${pfad##*/}"
    case "$name" in
      d-check) fetch="dcheck-fetch" ;;
      a-check) fetch="acheck-fetch" ;;
    esac
    if [ ! -e "$pfad" ]; then
      echo "mutate: ABBRUCH — Umgebungs-Befund: Carrier '$name' fehlt: $pfad — die Ablage traegt make $fetch (ADR-0109)." >&2
      echo "  Der Vorabzug bricht vor Beleg-Lesung, Beleg-Entwertung, Isolationskopie und Basis-Vorlauf." >&2
      exit 4
    fi
    if [ ! -x "$pfad" ]; then
      echo "mutate: ABBRUCH — Umgebungs-Befund: Carrier '$name' ist nicht ausfuehrbar: $pfad." >&2
      echo "  Der Vorabzug bricht vor Beleg-Lesung, Beleg-Entwertung, Isolationskopie und Basis-Vorlauf." >&2
      exit 4
    fi
    rc=0
    out="$("$pfad" --help 2>&1)" || rc=$?
    if [ "$rc" -ne 0 ] || [ -z "$out" ]; then
      echo "mutate: ABBRUCH — Umgebungs-Befund: Carrier '$name' schweigt an der Probe (--help, Exit $rc): $pfad." >&2
      printf '%s\n' "$out" | sed -e 's/^/    | /' >&2
      exit 4
    fi
  done
  echo "mutate: Carrier-Vorabzug ok — d-check und a-check zeichnen an der Probe (--help)."
}

# ppid_von liest die Eltern-PID von /proc/<1>/stat: nach der schliessenden Klammer des
# comm-Felds — das Leerzeichen und Klammern tragen kann — steht der Prozess-Zustand (Feld 3),
# danach die Eltern-PID (Feld 4). Kein ps/awk-Zug; der Ahnen-Walk des Fingerprints laeuft
# ueber /proc allein.
ppid_von() {
  local s rest
  s="$(cat "/proc/$1/stat" 2>/dev/null)" || return 1
  rest="${s##*) }"
  rest="${rest#* }"
  printf '%s' "${rest%% *}"
}

# DER KONKURRENZ-FINGERPRINT (LP1):
# je Lauf-Start misst er die aktive Konkurrenz — weitere Mutations-Treiber auf diesem Host,
# deren vorderste argv-Elemente auf harness/tools/mutate.sh zeigen und deren Ahnenkette NICHT
# zu $$ fuehrt (die eigenen Worker und Forks tragen dieselbe Kommandozeile wie der Lauf
# selbst). GRENZE je argv: die Kandidaten-Lesung liest /proc/<pid>/cmdline (NUL-getrennt)
# und zaehlt nur, wer den Skript-Pfad an argv[0] (direkte Aufruf-Form) oder argv[1]
# (`bash <Pfad>/mutate.sh`, die make-Aufruf-Form) traegt, mit der Grenze am Dateinamen;
# ein Prozess, der mutate.sh nur als SPAETERES Argument oder als Teilzeichenkette traegt —
# ein tail -f auf eine Datei namens mutate.sh, ein Warteschleifen-Beobachter im bash -c-
# String — ist kein Treiber. Er MARKIERT,
# er bricht nicht — anders als der Lock bricht er keinen zweiten Lauf: der Lock
# serialisiert denselben Repo-Weg; die Konkurrenz laeuft auf einem ANDEREN Repo und teilt
# nur die je-Host-Ressourcen (Docker-Tags, Build-Cache, TMPDIR der E2E-Modi). Die Meldung
# ist eine Warnung in der Form der Lock-Meldung, jede Zeile mit dem `mutate:`-Praefix, das
# die Konsum-Lesung als Kopf-/Summen-Klasse skippt; sie ist keine Umgebungs-Vorbedingung
# (Exit 4 bleibt den Inventar-/Carrier-Abbruechen, Exit 1 den Fall- und Lauf-Befunden).
# Die Markierung liest konkurrenz_attribution je Fall-Befund. GRENZE: die Lesung ist ein
# /proc-Fenster — ein zwischen Lesung und Fall-Start endender Nachbar wird gemeldet, ein
# zwischenzeitlich startender nicht. Sensor: test/mutate-driver.bats „driver: der
# Konkurrenz-Fingerprint meldet einen echten zweiten Mutations-Treiber je Warnung und
# bricht nicht ab" (je zwei Aufruf-Formen), „… sitzt hinter den Vorabzuegen …" und
# „driver: ein Nicht-Treiber-Prozess mit mutate.sh je Kommandozeile liest der
# Konkurrenz-Fingerprint nicht" · seit slice-mutations-befund-attribution-konkurrenz.
# konkurrenz_argv_ist_treiber traegt die Grenze je argv: Treiber ist nur, wer den Skript-Pfad
# an den zwei vordersten argv-Elementen traegt, gemessen am Pfad-Ende auf den Dateinamen
# mutate.sh (Grenze am `/` bzw. exakt) — argv[1] liest die make-Aufruf-Form `bash
# harness/tools/mutate.sh`, argv[0] die direkte. Ein Pfad-Ende wie
# `konkurrenz-nachbar-mutate.sh` faellt an der Grenze, keine Teilzeichenkette an spaeteren
# Argumenten; ein Editor, der das Skript als erstes Argument offen haelt, bleibt Rest-Form.
konkurrenz_argv_ist_treiber() {
  local t
  for t in "$1" "$2"; do
    case "$t" in
      mutate.sh | */mutate.sh) return 0 ;;
    esac
  done
  return 1
}

konkurrenz_pruefen() {
  local pid_dir pid cmd0 cmd1 p hop own_mark own=""
  for pid_dir in /proc/[0-9]*; do
    pid="${pid_dir##*/}"
    cmd0=""
    cmd1=""
    { IFS= read -r -d '' cmd0 || true
      IFS= read -r -d '' cmd1 || true
    } <"$pid_dir/cmdline" 2>/dev/null || true
    if ! konkurrenz_argv_ist_treiber "$cmd0" "$cmd1"; then continue; fi
    p="$pid"
    own_mark=""
    for ((hop = 0; hop < 64; hop++)); do
      if [ "$p" = "$$" ]; then own_mark=1; break; fi
      p="$(ppid_von "$p")" || { p=""; break; }
      case "$p" in '' | 1 | 0) break ;; esac
    done
    if [ -z "$own_mark" ]; then own="$own $pid"; fi
  done
  KONKURRENZ_PIDS="$own"
  [ -n "$own" ] || return 0
  echo "mutate: Warnung — aktive Konkurrenz: ein zweiter Mutations-Treiber faehrt auf diesem Host (PID$own)."
  echo "mutate: Warnung — kein ABBRUCH und keine Umgebungs-Vorbedingung: der Lauf faehrt weiter, die Exit-Klassen bleiben unberuehrt."
  echo "mutate: Warnung — ein Fall-Befund von smoke/full-smoke liest darunter die Konkurrenz-Klasse statt dem Baum-Verdikt; die Klasse benennt die Umgebung, nicht die Ursache."
}

# DER ATTRIBUTIONS-ZUG (LP2): der Kopf-Test <1> liest die Stufe des
# Falls — die Klasse gilt fuer die zwei ressourcenschweren Modi smoke und full-smoke,
# die Docker-Tags, Build-Cache und TMPDIR je Host teilen — und die Markierung des
# Fingerprints. Beides zusammen liest run_case den Befund-Grund eines Fall-Befunds als
# Konkurrenz-Klasse statt dem Baum-Verdikt. KEINE Wirkung auf das Urteil selbst: der
# Befund bleibt ein Fall-Befund, report_fail faerbt denselben Fall rot und der
# je-fall-Rot-Stempel (ADR-0116 Festlegung 4) liest dieselbe Klasse — nur die
# Begruendung, die der Lauf ausspricht, liest die Umgebung statt dem Baum. Sensor:
# test/mutate-driver.bats „driver: der Befund eines full-smoke-Falls liest bei aktiver
# Konkurrenz die Konkurrenz-Klasse statt dem Baum-Verdikt"; Zahn: test/mutations/895
# (MR-071/MR-090) · seit slice-mutations-befund-attribution-konkurrenz.
konkurrenz_attribution() {
  case "$1" in
    smoke | full-smoke) ;;
    *) return 1 ;;
  esac
  [ -n "${KONKURRENZ_PIDS:-}" ] || return 1
  return 0
}

# require_isolated ist die fail-closed Schranke VOR jedem Zugriff auf $WORK. Ohne sie
# haengt „run_case laeuft nie gegen $REPO" allein an der Aufruf-Reihenfolge: `cd ""` ist
# in bash Exit 0 OHNE Wirkung, ein leeres $WORK liesse also alle `cd "$WORK"`-Stellen
# lautlos im cwd des Treibers laufen — und das ist unter `make mutate` das Repo
# (Review F-1). Eine Zusage, die nur durch Reihenfolge gilt, ist keine.
require_isolated() {
  case "${WORK:-}" in
    "") echo "mutate: ABBRUCH — WORK ist leer; ohne Isolation wird nicht mutiert." >&2; return 1 ;;
    "$REPO" | "$REPO"/*) echo "mutate: ABBRUCH — WORK liegt im Repo ($WORK)." >&2; return 1 ;;
  esac
  [ -d "$WORK" ] || { echo "mutate: ABBRUCH — WORK ist kein Verzeichnis ($WORK)." >&2; return 1; }
}

cleanup() {
  restore
  # Die Isolation liegt ausserhalb des Repos: sie wegzuwerfen kann den Host-Baum
  # nicht beruehren — auch nicht bei einem Abbruch mitten in einer Mutation.
  [ -n "$ISO_ROOT" ] && rm -rf "$ISO_ROOT"
  # Auch das Vorlauf-Protokoll liegt ausserhalb des Repos (prepare_prerun_log).
  [ -n "$PRERUN_LOG_DIR" ] && rm -rf "$PRERUN_LOG_DIR"
  [ -n "$HAVE_LOCK" ] && rmdir "$LOCK" 2>/dev/null
  return 0
}

# TOTAL ist die Fall-Zahl des Laufs; on_signal braucht sie, um denselben Bericht zu fahren
# wie ein regulaeres Ende. Leer, bis main() sie kennt — dann berichtet ein Signal nichts,
# weil es nichts zu berichten gibt.
TOTAL=""
# WORKER_PIDS traegt die laufenden Worker, damit sowohl die Zeitschranke als auch der
# Signal-Zweig sie beenden koennen.
declare -a WORKER_PIDS=()
SIGNAL_SEEN=""
# BERICHT_BEGONNEN steht, sobald der regulaere Bericht BEGINNT — nicht, sobald er durch ist.
# Der Unterschied ist gemessen: das Berichtsfenster ist bei 196 Faellen 0,94 s breit, bei 400
# Faellen 7,74 s, und ein Signal DARIN traf frueher auf eine noch leere Flagge und loeste
# einen zweiten Bericht aus — `800 ok` ueber 400 Faellen, Vollstaendigkeitszeile zweimal.
# on_signal wiederholt ihn
# dann nicht.
BERICHT_BEGONNEN=""

# stop_workers beendet die noch laufenden Worker und wartet begrenzt auf ihr Ende.
#
# GRENZE, benannt statt zugedeckt: das Signal geht an den Worker, NICHT an dessen Kinder.
# Ein `make`, das im Worker haengt, ueberlebt ihn und muss von Hand gefunden werden — die
# Worker laufen in keiner eigenen Prozessgruppe, und eine einzufuehren waere ein eigener
# Schnitt. Was dieser Treiber zusagt, ist, dass SEIN Lauf endet, nicht dass er jedes von
# ihm gestartete Kind einsammelt.
stop_workers() {
  local pid k noch
  [ "${#WORKER_PIDS[@]}" -eq 0 ] && return 0
  for pid in "${WORKER_PIDS[@]}"; do
    kill -TERM "$pid" 2>/dev/null || :
  done
  # Fuenf Sekunden Frist, damit ein Worker seinen EXIT-trap (restore) noch fahren kann;
  # danach hart. Ein Worker, der auch das nicht schafft, haelt den Lauf nicht auf.
  for ((k = 0; k < 20; k++)); do
    noch=""
    for pid in "${WORKER_PIDS[@]}"; do
      if kill -0 "$pid" 2>/dev/null; then noch=1; fi
    done
    [ -z "$noch" ] && return 0
    sleep 0.25
  done
  for pid in "${WORKER_PIDS[@]}"; do
    kill -KILL "$pid" 2>/dev/null || :
  done
  return 0
}

# on_signal ist der Signal-Zweig: berichten, DANN aufraeumen. Er BEENDET den Lauf, statt
# zurueckzukehren — genau das ist der Unterschied zum frueheren gemeinsamen Handler
# (s. den Kommentar an den trap-Zeilen). Das Aufraeumen macht der EXIT-trap, der durch
# dieses `exit` ausgeloest wird; RUN_DIR steht dem Bericht darum noch zur Verfuegung.
on_signal() {
  local sig="$1"
  # Ein zweites Signal waehrend des Berichts bricht OHNE Bericht ab — und sagt das. Die
  # Zeile davor hat zugesagt, dass berichtet wird; sie stillschweigend zu brechen waere eine
  # Ausgabe, die ihrer eigenen widerspricht, also genau das, wogegen DoD (2) steht.
  if [ -n "$SIGNAL_SEEN" ]; then
    echo "mutate: zweites $sig waehrend des Berichts — Abbruch OHNE Bericht." >&2
    exit 130
  fi
  SIGNAL_SEEN=1
  # WAEHREND ODER NACH dem regulaeren Bericht wird nicht noch einmal berichtet: merge_report
  # und report_times zaehlen in pass_count/fail_count weiter, und ein zweiter Lauf ueber
  # denselben Statusdateien verdoppelt die Bilanz — gemessen `800 ok` ueber 400 Faellen mit
  # doppelter Vollstaendigkeitszeile. Dass die Meldung „kann unvollstaendig sein" einraeumt,
  # ist kein Vorbehalt, sondern das Gemessene: traf das Signal MITTEN in den Bericht, steht
  # er nur zum Teil oben, und eine Zusage auf Vollstaendigkeit waere hier falsch.
  # Sensor: test/mutate-driver.bats „driver: ein Signal wiederholt einen begonnenen Bericht
  # NICHT"; der Zahn dazu ist test/mutations/204. WAS DER ZAHN NICHT DECKT, ist der ORT der
  # Flagge in main() — dass sie VOR dem ersten Bericht-Kommando steht, ist an gefahrenen
  # Laeufen gemessen, nicht von einem Sensor gehalten.
  if [ -n "$BERICHT_BEGONNEN" ]; then
    echo "mutate: ABBRUCH — $sig waehrend oder nach dem Bericht; er wird nicht wiederholt und kann unvollstaendig sein." >&2
    stop_workers
    exit 130
  fi
  echo "mutate: ABBRUCH — $sig empfangen. Berichtet wird, was bis hierher gemessen ist." >&2
  stop_workers
  if [ -n "$RUN_DIR" ] && [ -d "$RUN_DIR" ] && [ -n "$TOTAL" ]; then
    merge_report "$TOTAL"
    report_times "$TOTAL"
    echo "mutate: $pass_count ok, $fail_count Befund(e) — ABGEBROCHEN, keine vollstaendige Messung." >&2
  fi
  exit 130
}
# Bei Abbruch (Ctrl-C, Kill) die Isolation wegraeumen. Der Host-Baum braucht keine
# Wiederherstellung mehr — er wurde nie veraendert (slice-047). Ein SIGKILL laesst
# hoechstens ein Temp-Verzeichnis ausserhalb des Repos liegen, kein Residuum im Baum.
# DER SIGNAL-ZWEIG IST VOM EXIT-ZWEIG GETRENNT, und das ist keine Kosmetik. Stand hier
# frueher `trap 'cleanup' EXIT INT TERM`, dann loeschte ein Ctrl-C das ISO_ROOT — und
# RUN_DIR liegt DARIN —, kehrte mit 0 zurueck, und main() lief in merge_report weiter, das
# nun ueber ein geloeschtes Verzeichnis rechnete. Der Bericht meldete dann „kein einziger
# Worker hat ein Zug-Protokoll hinterlassen" vier Zeilen unter Faellen, die ihr Urteil
# schon gedruckt hatten: eine Ausgabe, die ihrer eigenen Ausgabe widerspricht.
# Ein Signal-Handler, der ZURUECKKEHRT, statt zu beenden, ist die Ursache — bash nimmt den
# Lauf danach an der unterbrochenen Stelle wieder auf.
# Sensor: test/mutate-driver.bats „driver: ein Signal berichtet, BEVOR aufgeraeumt wird";
# der Zahn dazu ist test/mutations/200.
trap 'cleanup' EXIT
trap 'on_signal INT' INT
trap 'on_signal TERM' TERM


fail_count=0
pass_count=0

report_fail() {
  printf 'mutate: BEFUND  %-42s %s\n' "$1" "$2" >&2
  fail_count=$((fail_count + 1))
}

# failure_form liefert das Muster, an dem ein FEHLGESCHLAGENER Waechter des
# jeweiligen Sensors erkennbar ist. Es muss ausschliesslich bei Fehlschlag
# auftreten — sonst ist Bedingung 4 wirkungslos (F-1).
#
# EINZIGE Quelle der erlaubten Modi: ein unbekannter Modus liefert Exit 1, kein
# leeres Muster. Zuvor stand die Zulassungsliste getrennt in run_case; ein Modus
# ohne Arm hier ergab einen LEEREN Regex, und `grep -E ''` matcht jede Zeile —
# Bedingung 4 fiel damit exakt in den F-1-Zustand zurueck (Review-Befund
# slice-026 N-2, gemessen). Zwei Listen, die getrennt gepflegt werden, sind
# genau die Drift-Konstruktion, die dieses Repo mehrfach beseitigt hat.
# narrow_filter entkoppelt die ERE-Metazeichen eines `# expect:`-Texts, damit er als
# Wortlaut-Filter wirkt — gegen bats (`[[ =~ ]]`) wie gegen `go test -run`. Ohne
# diese Entkoppelung traefe ein Text mit `.`, `(` oder `*` als Muster breiter, als
# die Zusage (der benannte Waechter) es traegt.
narrow_filter() {
  local s="$1" out="" c i
  for ((i = 0; i < ${#s}; i++)); do
    c="${s:$i:1}"
    case "$c" in
      . | "[" | "]" | '*' | '+' | '?' | '(' | ')' | '{' | '}' | '|' | '^' | '$' | "\\") out+="\\$c" ;;
      *) out+="$c" ;;
    esac
  done
  printf '%s' "$out"
}

# narrow_case liest die Koepfe des Falls <1> und liefert sein Narrow-Target: zwei
# Tab-Felder, Sensor und Wortlaut-Filter aus `# expect:`. Ohne Target (Exit 1) faehrt
# der Fall-Zug den Check der Stufe wie bisher — der Vorlauf bleibt faul je Worker und
# Modus (worker_main), und run_case faehrt make "$verify" ganz.
# Die Ableitung folgt derselben Regel wie narrow_sensor — eine Quelle, keine zweite
# Liste: ein ausdruecklicher `# verify:`-Kopf schlaegt die Ableitung aus `# expect:`.
# FAIL-CLOSED in beide Richtungen: eine Erwartung ohne Zeile (leer, mehrzeilig) traegt
# keinen Namen und darum kein Target, und ein Go-Target nur bei Go-Test-Form oder
# ausdruecklicher Go-Stufe — ein Filter, der NICHTS trifft, haelt den Vorlauf nicht:
# er faehrt NULL Tests und bricht am Fall laut (narrow_leer im Wacht-Zug von run_case),
# statt vakuumgruen durchzulaufen (LH-QA-01).
# Sensor: test/mutate-driver.bats „driver: narrow_case ..."; · seit
# slice-mutations-vorlauf-split-v1 (ADR-0120 Festlegung 2).
narrow_case() {
  local case_file="$1" verify expect
  [ -f "$case_file" ] || return 1
  [ "$(grep -c '^# verify: ' "$case_file")" -gt 1 ] && return 1
  verify="$(sed -n 's/^# verify: //p' "$case_file")"
  expect="$(sed -n 's/^# expect: //p' "$case_file")"
  case "$expect" in
    "" | *"
"*) return 1 ;;
  esac
  case "$expect" in
    Test[A-Z]*)
      case "$verify" in
        "" | test-go) printf 'test-go\t%s\n' "$(narrow_filter "$expect")"; return ;;
      esac
      ;;
    *)
      case "$verify" in
        "" | test-bats) printf 'test-bats\t%s\n' "$(narrow_filter "$expect")"; return ;;
      esac
      ;;
  esac
  return 1
}

# narrow_sensor waehlt den Sensor eines Falls OHNE eigenen `# verify:`-Modus aus seiner
# `# expect:`-Zeile: nennt sie einen Go-Test, genuegt die Go-Stufe; sonst die bats-Stufe.
# Bis slice-056 fuhr jeder dieser Faelle BEIDE Stufen — 92 Faelle x (bats + voller
# go-test-Build).
#
# FAIL-CLOSED ist der Kern: alles, was nicht eindeutig zuzuordnen ist (leere Erwartung,
# mehrere Zeilen, ein Name der weder Go-Test-Form noch bats-Titel ist), faellt auf den
# VOLLEN Satz zurueck. Ein schnellerer Lauf, der weniger prueft, waere genau das stille
# Gruen, gegen das make mutate antritt (LH-QA-01). test/mutate-driver.bats faehrt die
# drei Faelle; test/mutations/97 nimmt die Auswahl weg und muss den Driver-Test roeten.
narrow_sensor() {
  local expect="$1"
  # Mehrzeilig oder leer -> nicht eindeutig -> voller Satz.
  case "$expect" in
    "") printf '%s' 'test'; return ;;
    *"
"*) printf '%s' 'test'; return ;;
  esac
  # Go-Testfunktionen tragen das Praefix `Test` plus Grossbuchstabe (Konvention des
  # Test-Werkzeugs, nicht unsere) — deshalb dieses Muster und keine Namensliste.
  case "$expect" in
    Test[A-Z]*) printf '%s' 'test-go' ;;
    *)          printf '%s' 'test-bats' ;;
  esac
}

# form_matched: Bedingung 4 des Sensor-Laufs — traegt die Log-Datei <2> eine zur
# Fehlschlag-Form <1> passende Zeile, die den erwarteten Namen <3> enthaelt?
# Here-String statt Live-Pipe: `grep -E | grep -qF` bricht unter pipefail, sobald
# das fruehzeitig aussteigende `grep -qF` seine Lesepipe schliesst — der noch
# schreibende `grep -E` erhaelt SIGPIPE und liefert den rechtesten Nicht-Null-Exit
# der Pipe, obwohl der Treffer real vorhanden war. Das gilt fuer jedes Log mit
# mehr als einer zur Form passenden Zeile, nicht nur fuer den Einzeltreffer.
form_matched() {
  local form="$1" out="$2" expect="$3" matched
  matched="$(grep -E -- "$form" "$out" || true)"
  grep -qF -- "$expect" <<<"$matched"
}

failure_form() {
  case "$1" in
    test)     printf '%s' '--- FAIL:|not ok [0-9]+' ;;  # go test | bats
    test-go)  printf '%s' '--- FAIL:' ;;                # nur die Go-Stufe
    test-bats) printf '%s' 'not ok [0-9]+' ;;           # nur die bats-Stufe
    smoke)   printf '%s' 'smoke: FEHLER' ;;            # harness/tools/smoke.sh
    # Gross-/Kleinschreibung und der Praefix sind hier tragend, nicht kosmetisch: ein
    # GRUENER full-smoke-Lauf faerbt Teil-Gates absichtlich rot und druckt deren Ausgabe,
    # darunter die Zeile `full-smoke: absichtlicher Schicht-Fehler`. Ueber einem gruenen
    # Lauf gemessen (2026-08-23, `make full-smoke >fs.log 2>&1`, Exit 0):
    # `grep -cE 'full-smoke: FEHLER' fs.log` -> 0, `grep -cEi 'full-smoke.*fehler' fs.log`
    # -> 3. Ein weiter gefasstes Muster waere damit schon im Bestehen erfuellt und
    # Bedingung 4 wirkungslos.
    full-smoke) printf '%s' 'full-smoke: FEHLER' ;;    # harness/tools/full-smoke.sh
    ci-lint) printf '%s' ':[0-9]+:[0-9]+:' ;;          # actionlint file:line:col: (nur bei Fehler)
    shell-lint) printf '%s' '\[SC[0-9]+\]' ;;     # gcc-Format von Shellcheck: `datei:z:s: stufe: text [SCnnnn]` (nur bei Befund)
    *)       return 1 ;;
  esac
}

# select_cases prueft den Wert <2> von MUTATE_CASES gegen die Fall-Dateien unter <1> und
# liefert die gewaehlten Namen zeilenweise auf stdout. Exit 1 mit einer Meldung, die den
# Namen nennt, bei einem leeren Wert (gesetzt, aber ohne Namen), einem unbekannten Namen
# (keine Datei `<name>.sh` dort; ein Name mit `/` ist nie ein Fall-Name) und einem doppelt
# genannten Namen. Jeder dieser Faelle bricht ab: der Filter verkleinert den Lauf nie still,
# ein Gruen steht fuer genau die angefragten Faelle.
select_cases() {
  local cases_dir="$1" spec="$2" name seen=" "
  local -a wanted=()
  IFS=$' \t\n' read -r -d '' -a wanted <<<"$spec" || true
  if [ "${#wanted[@]}" -eq 0 ]; then
    echo "mutate: ABBRUCH — MUTATE_CASES ist gesetzt, nennt aber keinen Fall (gelesen: '$spec')." >&2
    return 1
  fi
  for name in "${wanted[@]}"; do
    case "$name" in
      */* | "")
        echo "mutate: ABBRUCH — MUTATE_CASES nennt einen unbekannten Fall: '$name'." >&2
        return 1
        ;;
    esac
    if [ ! -f "$cases_dir/$name.sh" ]; then
      echo "mutate: ABBRUCH — MUTATE_CASES nennt einen unbekannten Fall: '$name' (keine Datei $cases_dir/$name.sh)." >&2
      return 1
    fi
    case "$seen" in
      *" $name "*)
        echo "mutate: ABBRUCH — MUTATE_CASES nennt '$name' mehrfach." >&2
        return 1
        ;;
    esac
    seen="$seen$name "
    printf '%s\n' "$name"
  done
}

# skip_fahrende <faelle> <wurzel> — die FAHRENDEN Faelle der je-Fall-Deckung, ueber
# die GETEILTE Konsum-Lesung (harness/tools/mutate-keys.sh konsum, ADR-0116
# Festlegung 4): ein Fall skippt nur, wenn sein Stempel
# (.harness/state/mutate-rot-<fall>.key) UND der gedeckte je-Check-Key seiner
# `# verify:`-Klasse decken; fehlt ein Teil, faehrt der Fall (fail-closed, MR-017).
# Antwortet die Lesung mit Exit != 0 (der Satzerzeuger fuehrt nicht, die Wurzel
# traegt ihn nicht), fahren ALLE genannten Faelle — laut, fail-closed: der Skip
# verkleinert den Lauf nie still. Der leere Stempel-Bestand liest als „alles
# faehrt“ (Erstbestand-Uebergang, ADR-0116 Festlegung 5): die Konsum-Lesung
# antwortet je Fall „faehrt“, wenn sein Stempel fehlt — kein Abbruch, kein Fehler.
# Die Fall-Auswahl des Laufs liest die Deckung EINMAL je Fall-Satz, nicht je Fall
# einzeln; sie ist ein Lesen-Zug: nichts wird gestempelt, nichts entzogen.
skip_fahrende() {
  local faelle="$1" wurzel="$2" fahrend
  if fahrend="$(bash "$wurzel/harness/tools/mutate-keys.sh" --wurzel "$wurzel" konsum "$faelle")"; then
    if [ -n "$fahrend" ]; then printf '%s\n' "$fahrend"; fi
    return 0
  fi
  echo "mutate: Deckungs-Lesung brach — alle genannten Faelle fahren (fail-closed, MR-017)." >&2
  printf '%s\n' "$faelle" | tr ' ' '\n'
}

# show_tail zeigt die letzten Zeilen des Sensor-Logs $1 eingerueckt auf stderr. Das Log
# wird gleich danach weggeraeumt, ein Pfad-Zeiger in der Meldung ginge also ins Leere —
# die Zeilen selbst nicht (Review-Befund slice-026 N-5, zweite Haelfte von F-8).
# Zwei Aufrufer: der Fall-Pfad in run_case und der Abbruch des Gruen-Vorlaufs. In beiden
# ist die Meldung sonst die vollstaendige Evidenz des Laufs, und ein Exit-Code allein
# sagt nicht, was der Sensor gesehen hat.
show_tail() { sed -e 's/^/    | /' <(tail -n 12 "$1") >&2; }

# show_failures zeigt jede Fehlschlag-Zeile des Sensor-Logs $1 eingerueckt auf stderr: jedes
# bats-`not ok` samt den folgenden `#`-Diagnose-Zeilen und jede Go-Zeile `--- FAIL`. Die Menge
# ist durch die Fehlschlaege begrenzt, nicht durch eine Zeilenzahl — ein fruehes `not ok`
# steht in TAP-Ausgabe vor den spaeten `ok`-Zeilen, die show_tail allein zeigt. "Samt Diagnose"
# gilt nur fuer bats; bei Go zeigt die Funktion allein die `--- FAIL`-Zeile, die Ursache steht
# in den eingerueckten Folgezeilen und bleibt dem Tail. Ein Go-Build-Fehler (`FAIL pkg [build
# failed]` ohne `--- FAIL`) traegt keine Fehlschlag-Zeile und bleibt ebenfalls beim Tail. Ohne
# Fehlschlag-Zeile (Absturz, Sensor ohne TAP) schreibt die Funktion nichts und endet mit 0.
show_failures() {
  awk '
    /^not ok / { print; blk = 1; next }
    blk && /^#/ { print; next }
    { blk = 0 }
    /^--- FAIL/ { print }
  ' "$1" | sed -e 's/^/    | /' >&2
}

# narrow_leer misst, ob der Narrow-Zug des Sensors <1> ueber dem Protokoll <2> einen Test
# gefuehrt hat: bats an der ok/not-ok-TAP-Zeile, Go an der RUN-Zeile des -v-Laufs. Ein
# `# expect:`-Filter ohne jeden Treffer endet bei beiden mit Exit 0 ueber NULL Tests; sein
# Vorlauf stunde vakuumgruen, ohne am benannten Waechter zu messen — ein leerer Treffer-
# Set bricht darum am Fall laut (run_case), statt gruen durchzulaufen (LH-QA-01). Ein
# Filter, der einen ANDEREN Namen trifft, ist hier kein leerer Set; ihn haelt form_matched
# nach der Mutation („rot, aber … falscher Grund”). Nicht gemessen ist ein Go-Lauf, dessen
# Paket den -run-Namen kennt, aber kein `=== RUN` schreibt (Skipped-Form) — er tritt im
# Vorlauf als laut ab, nicht als Rueckfall.
# Sensor: test/mutate-driver.bats „driver: ein Narrow-Filter, der NULL Tests faehrt, bricht
# laut statt vakuumgruen"; · seit slice-mutations-vorlauf-split-v1.
narrow_leer() {
  case "$1" in
    test-bats) [ "$(grep -cE '^(ok |not ok )' "$2")" -gt 0 ] ;;
    test-go)   grep -q '^=== RUN' "$2" ;;
  esac
}

# sensor_lauf fuehrt den Narrow-Zug eines Falls an der Kopie <1> aus: der Sensor <2>
# test-bats traegt den Wchter am Namen (`bats -f <filter> test/`, dieselbe Ziel-Form
# wie das Rezept `make test-bats`, gefiltert), der Sensor test-go den Test-Namen
# (`go test -count=1 -v -run <filter> ./...`); <3> ist der Wortlaut-Filter aus
# narrow_case (narrow_filter). Das -v ist die Lesbarkeit des Treffer-Sets: ohne es
# traege ein Filter ohne jeden Treffer dasselbe protokollierte Bild wie ein
# Treffer-Set (ok-Zeile je Paket), und narrow_leer haette kein Kennzeichen.
# Der env-Auszug gilt JEDEM dieser Zuege — auch den Direktaufrufen von bats/go, nicht
# nur dem make-Zug: dieselbe ADR-0114-Festlegung-2-Zusage mit demselben Grund, dass
# ein mutiertes Suite-Ziel sonst den Teillauf-Selektor aus der Umgebung liest.
# Sensor: test/mutate-driver.bats „driver: der Narrow-Zug haelt den env-Auszug ein";
# · seit slice-mutations-vorlauf-split-v1 (ADR-0120 Festlegung 2).
sensor_lauf() {
  local work="$1" what="$2" filter="$3"
  case "$what" in
    test-bats)
      ( cd "$work" && DCHECK_CARRIER="$REPO/.harness/state/bin/d-check" A_CHECK_CARRIER="$REPO/.harness/state/bin/a-check" env -u MUTATE_CASES -u MUTATE_FORCE -u MUTATE_JOBS -u MUTATE_STALL_SECONDS bats -f "$filter" test/ ) ;;
    test-go)
      ( cd "$work" && DCHECK_CARRIER="$REPO/.harness/state/bin/d-check" A_CHECK_CARRIER="$REPO/.harness/state/bin/a-check" env -u MUTATE_CASES -u MUTATE_FORCE -u MUTATE_JOBS -u MUTATE_STALL_SECONDS go test -count=1 -v -run "$filter" ./... ) ;;
  esac
}

run_case() {
  local case_file="$1"
  local name files expect verify form
  name="$(basename "$case_file" .sh)"

  # Doppelte Koepfe sind ein Befund, kein "letzter gewinnt": `sed -n …p` sammelt
  # ALLE Treffer, `read -r -a … <<<` liest aber nur die erste Zeile — ein zweiter
  # `# files:`-Kopf verschwaende sonst lautlos, die Datei waere weder gesichert
  # noch zurueckgesetzt (Review-Befund slice-026 F-7).
  local k
  for k in files expect verify; do
    if [ "$(grep -c "^# $k: " "$case_file")" -gt 1 ]; then
      report_fail "$name" "mehrfacher '# $k:'-Kopf — nur der erste wuerde wirken"
      return
    fi
  done

  files="$(sed -n 's/^# files: //p' "$case_file")"
  expect="$(sed -n 's/^# expect: //p' "$case_file")"
  # `# verify:` waehlt den Sensor, den die Mutation rot faerben soll — Waechter in
  # `make smoke` waeren sonst bauartbedingt unbewacht (Review-Befund slice-026 F-5).
  # OHNE die Angabe waehlt seit slice-056 narrow_sensor die passende Stufe aus der
  # `# expect:`-Zeile (fail-closed: im Zweifel beide); bis dahin lief immer der volle
  # `make test`.
  verify="$(sed -n 's/^# verify: //p' "$case_file")"
  [ -n "$verify" ] || verify="$(narrow_sensor "$expect")"
  if [ -z "$files" ] || [ -z "$expect" ]; then
    report_fail "$name" "Kopf unvollstaendig: '# files:' und '# expect:' sind Pflicht"
    return
  fi
  # Zulassung kommt aus failure_form — eine Quelle, keine zweite Liste (N-2).
  if ! form="$(failure_form "$verify")"; then
    report_fail "$name" "unbekanntes '# verify: $verify' — kein Fehlschlag-Muster definiert"
    return
  fi
  # Jede Angabe geht durch resolve_file_spec — dieselbe Funktion wie
  # mutation_targets: eine Angabe, die gegen $WORK nicht auf genau eine Datei
  # aufloest (kein Treffer, mehrere Treffer), ist ein Befund mit Fall-Namen,
  # kein stilles Uebergehen (LH-QA-01).
  local -a file_list=()
  local spec resolved
  while IFS= read -r spec; do
    [ -n "$spec" ] || continue
    if ! resolved="$(resolve_file_spec "$WORK" "$spec")"; then
      report_fail "$name" "'# files: $spec' loest gegen \$WORK nicht auf genau eine Datei auf"
      return
    fi
    file_list+=("$resolved")
  done < <(printf '%s\n' "$files" | tr ' ' '\n' | sed '/^$/d')

  # Sichern (Bedingung 1-4 duerfen den Baum nie veraendert zuruecklassen).
  BACKUP="$(mktemp -d -p "${TMPDIR:-/tmp}")"
  ( cd "$WORK" && tar -cf "$BACKUP/files.tar" "${file_list[@]}" )
  # Fuer Bedingung 2 zaehlt der INHALT, nicht die Metadaten: `sed -i` (wie zuvor
  # `perl -pi`) schreibt die Datei auch dann neu, wenn keine Substitution greift —
  # die mtime aendert sich, der Inhalt nicht. Ein tar-Vergleich meldete dann
  # faelschlich "veraendert" und liesse den veralteten Patch als Bedingung 3
  # durchgehen (eigener Sonden-Befund beim Bau dieses Sensors).
  ( cd "$WORK" && sha256sum "${file_list[@]}" >"$BACKUP/before.sums" )

  # Referenzwert der HOST-Fassung DIESES Falls, unmittelbar vor der Mutation.
  local case_before
  case_before="$(printf '%s\n' "${file_list[@]}" | tr '\n' '\0' | fingerprint_of_list "$REPO")" || case_before=""
  if [ -z "$case_before" ]; then
    report_fail "$name" "Host-Fingerabdruck der Zieldatei(en) nicht berechenbar"
    restore
    return
  fi

  # FALL-ZUG: der benannte Waechter aus der `# expect:`-Zeile (ADR-0120 Festlegung 2).
  # Vor der Mutation faehrt der Zug das Narrow-Target ueber der Fall-Kopie — gruen ist
  # die Zusage; rot dort bricht den Fall LAUT, statt ihn der Mutation zuzurechnen.
  # Nach der Mutation faehrt der Zug dasselbe Target und erwartet rot am selben Text
  # (form_matched, Bedingung 4). Der Basis-Zug (Kopie 1, einmal je Lauf) traegt den
  # Vorbestand; dieser Zug traegt die Ziel-Stelle je Fall. Ein Fall ohne Narrow-Target
  # (narrow_case ohne Treffer) faehrt den Check der Stufe wie bisher — unten, im
  # Sensor-Lauf mit make.
  local narrow_target narrow_sensor_name narrow_flt
  narrow_target="$(narrow_case "$case_file")" || narrow_target=""

  # Vor der Mutation: das Narrow-Target muss in der Fall-Kopie gruen stehen. Rot hier
  # waere ohne jede Mutation sichtbar — ein Befund DES Falls, nicht der Fall-Mutation.
  if [ -n "$narrow_target" ]; then
    narrow_sensor_name="${narrow_target%%$'\t'*}"
    narrow_flt="${narrow_target#*$'\t'}"
    local pre_out="$BACKUP/vorlauf-narrow.log" pre_rc=0
    sensor_lauf "$WORK" "$narrow_sensor_name" "$narrow_flt" >"$pre_out" 2>&1 || pre_rc=$?
    if [ "$pre_rc" -ne 0 ]; then
      report_fail "$name" "der Waechter-Zug (${narrow_sensor_name}-Narrow) faellt schon VOR der Mutation — '$expect' waere der Mutation nicht zuzurechnen"
      show_tail "$pre_out"
      restore
      return
    fi
    # Loud statt still: der Fall faellt hier, bevor die Mutation ueber ein
    # Nicht-Urteil hinweglaufen kann — narrow_leer haelt die Treffermenge,
    # form_matched nach der Mutation den Namen.
    if ! narrow_leer "$narrow_sensor_name" "$pre_out"; then
      report_fail "$name" "kein Test je Filter: der Narrow-Zug (${narrow_sensor_name}-Narrow, '$narrow_flt') fuhr NULL Tests — kein Beweis am benannten Waechter"
      restore
      return
    fi
  fi

  # (1) Mutation anwenden. Die Ausgabe wandert in die Meldung, nicht in eine
  # Datei — restore() raeumt das Temp-Verzeichnis sofort weg, ein Pfad-Zeiger
  # darin ginge ins Leere (Review-Befund slice-026, LOW).
  local mut_out
  if ! mut_out="$( cd "$WORK" && bash "$case_file" 2>&1 )"; then
    report_fail "$name" "Mutations-Skript scheiterte: ${mut_out//$'\n'/ }"
    restore
    return
  fi

  # ISOLATIONS-PRUEFUNG MITTEN IM LAUF: genau JETZT ist die Mutation angewandt und
  # noch nicht zurueckgenommen. Ein Vergleich erst NACH dem Lauf kann den symmetrischen
  # Rueckfall nicht sehen — laufen Sed und Restore beide gegen $REPO (das Verhalten vor
  # der Isolation), ist vorher==nachher und der Waechter bliebe gruen. Hier faellt er.
  #
  # Gemessen werden DIE DATEIEN DIESES FALLS, nicht alle Ziele: eine parallel bearbeitete
  # fremde Zieldatei liesse sonst JEDEN Folgefall abbrechen — bis zu 70 falsche Befunde,
  # kein einziger Waechter gemessen, und die Briefings sagen fuer genau diesen Fall das
  # Gegenteil zu (Review-Runde 2, F-3).
  #
  # Steht VOR Bedingung 2: im Rueckfall bleibt die KOPIE unveraendert, also feuerte sonst
  # zuerst „Mutation hat nicht gegriffen" — ein gebrochener Sensor waere als veralteter
  # Patch fehldiagnostiziert. Real so gemessen, als der Rot-Beleg gebaut wurde.
  local case_now
  case_now="$(printf '%s\n' "${file_list[@]}" | tr '\n' '\0' | fingerprint_of_list "$REPO")" || case_now=""
  if [ -z "$case_now" ] || [ "$case_now" != "$case_before" ]; then
    report_fail "$name" "die Zieldatei(en) im HOST-Baum haben sich waehrend des Falls geaendert — Isolation gebrochen, oder parallel editiert"
    # ABBRUCH statt Weiterlaufen (F-4): ist die Isolation gebrochen, mutieren die
    # Folgefaelle weiter gegen den Host — und ein Host-Restore gibt es nicht, das
    # Backup liegt in der Kopie. Lieber laut stehenbleiben.
    #
    # Die Flagge ZUERST, dann der eigene Abbruch: `exit 1` beendet nur DIESEN Worker;
    # die uebrigen zoegen ohne sie weiter Faelle und mutierten weiter gegen den Host.
    abort_run
    echo "mutate: ABBRUCH — der Host-Baum ist betroffen; Folgefaelle wuerden ihn weiter mutieren." >&2
    echo "  Betroffen: ${file_list[*]}" >&2
    restore
    exit 1
  fi

  # (2) Hat sie ueberhaupt gegriffen? Ein wirkungsloser Patch wuerde sonst als
  # "Waechter intakt" durchgehen — der Sensor waere still gruen.
  #
  # JEDE gelistete Datei muss sich geaendert haben, nicht irgendeine: `# files:`
  # benennt die Mutations-ZIELE. Ein blosses `sha256sum -c` ueber alle schlaegt
  # schon fehl, wenn EINE abweicht — bei mehreren Pfaden waere der veraltete
  # Patch fuer die uebrigen unsichtbar (Review-Befund slice-026 F-7). Heute traegt
  # jeder Fall genau einen Pfad; die Schranke gilt, bevor der erste zwei traegt.
  local f unchanged=""
  for f in "${file_list[@]}"; do
    if ( cd "$WORK" && grep -F -- " $f" "$BACKUP/before.sums" | sha256sum -c - ) >/dev/null 2>&1; then
      unchanged="$unchanged $f"
    fi
  done
  if [ -n "$unchanged" ]; then
    report_fail "$name" "Mutation hat nicht gegriffen bei:$unchanged — Patch veraltet?"
    restore
    return
  fi

  # (3)+(4) Sensor-Lauf: rot erwartet, und zwar am benannten Waechter.
  # ADR-0114 Festlegung 2 an JEDEM inneren make-Zug: der env-Auszug ueber die
  # Treiber-eigenen Lauf-Variablen — sonst liest das mutierte Suite-Ziel den
  # Teillauf-Selektor (MUTATE_CASES) aus der Umgebung und bricht an seinem
  # eigenen Fixtur-Aufruf (Fall-Klasse B-1, gemessen am Fall 823 im Teillauf).
  local out rc=0
  out="$BACKUP/verify.log"
  if [ -n "$narrow_target" ]; then
    sensor_lauf "$WORK" "$narrow_sensor_name" "$narrow_flt" >"$out" 2>&1 || rc=$?
  else
    ( cd "$WORK" && DCHECK_CARRIER="$REPO/.harness/state/bin/d-check" A_CHECK_CARRIER="$REPO/.harness/state/bin/a-check" env -u MUTATE_CASES -u MUTATE_FORCE -u MUTATE_JOBS -u MUTATE_STALL_SECONDS MAKEFLAGS= make "$verify" ) >"$out" 2>&1 || rc=$?
  fi

  if [ "$rc" -eq 0 ]; then
    if [ -n "$narrow_target" ]; then
      report_fail "$name" "der Waechter-Zug (${narrow_sensor_name}-Narrow) blieb GRUEN — '$expect' hat keine Zaehne mehr"
    else
      report_fail "$name" "make $verify blieb GRUEN — '$expect' hat keine Zaehne mehr"
    fi
    restore
    return
  fi
  # Nur FEHLSCHLAG-Zeilen zaehlen. bats druckt jeden Testnamen AUCH beim Bestehen
  # ("ok 21 emittiert: eingelegter SYMLINK"), ein blosses grep auf den Namen war
  # damit fuer jeden bats-Fall unter allen Bedingungen erfuellt — Bedingung 4 war
  # dort wirkungslos (Review-Befund slice-026 F-1, per Sonde nachgestellt). Erst die
  # Fehlschlag-Form ist eine Aussage — und sie ist je Sensor eine andere.
  if ! form_matched "$form" "$out" "$expect"; then
    local grund_falsch="rot, aber '$expect' faellt nicht — falscher Grund"
    if konkurrenz_attribution "$verify"; then
      grund_falsch="$grund_falsch — Konkurrenz-Klasse: ein zweiter Mutations-Treiber war bei Lauf-Start auf diesem Host aktiv; der Befund liest die Konkurrenz statt dem geprueften Baum"
    fi
    report_fail "$name" "$grund_falsch"
    show_tail "$out"
    restore
    return
  fi

  printf 'mutate: ok      %-42s %s\n' "$name" "-> $expect rot"
  pass_count=$((pass_count + 1))
  restore
}

# GREIFT-MODUS (`mutate.sh --greift`, Ziel `make mutate-greift`, in `make gates`): je Fall
# Bedingung 2 von run_case allein — greift die Mutation, aendert sich also jede Datei aus
# `# files:`? Kein Gruen-Vorlauf, kein Sensor-Lauf, kein Lock, kein Beleg-Slot, keine
# Isolationskopie des Baums: je Fall werden nur seine `# files:` in ein frisches
# Verzeichnis ausserhalb des Repos kopiert, das Fall-Skript laeuft dort, und der
# Inhalts-Hash jeder Datei muss sich geaendert haben. Ein Befund nennt den Fall; der Lauf
# endet mit Exit != 0, sobald einer fehlt. Beim Direktaufruf engt MUTATE_CASES ein wie beim
# vollen Lauf; das Rezept `make mutate-greift` nimmt es aus der Umgebung heraus. Vorher- und
# Nachher-Hash werden je exaktem Pfad verglichen, nicht ueber einen Teilstring.
# Sensor: test/mutate-driver.bats „greift: die Fall-Fassungen 29/247 aus dem Vorgaenger-Stand von 98bfab0b
# greifen im Bestand nicht, der Befund nennt beide" (Fixtures test/fixtures/mutate-greift/),
# „greift: dieselben Faelle im Bestand greifen", „greift: ein Pfad, der Praefix eines
# anderen in # files: ist, gilt nur als gegriffen, wenn er selbst sich aendert" und — fuer
# den Einstieg `--greift` als Prozess samt Rezept — „greift: das Rezept von make
# mutate-greift faehrt mutate.sh --greift als Prozess ueber das ganze Fall-Set,
# MUTATE_CASES aus der Umgebung engt es nicht ein" · seit
# slice-mutations-anker-greift-in-den-gates.
#
# GRENZE: der Modus sagt, dass der Anker im Quellbestand TRIFFT, nicht, dass der Waechter
# rot wird — das bleibt `make mutate` (naechtlich). Ein Anker, der trifft, aber die falsche
# Stelle (eine Zeilennummer, ein zu breites Muster), geht durch. Ein Fall-Skript, das
# ausser seinen `# files:` weitere Dateien liest, scheitert in der Kopie und wird als
# Befund gemeldet, nicht uebergangen.
greift_case() {
  local case_file="$1" root="$2" name spec resolved f dir rc=0 out
  name="$(basename "$case_file" .sh)"
  if [ "$(grep -c '^# files: ' "$case_file")" -gt 1 ]; then
    echo "mutate-greift: BEFUND $name — mehrfacher '# files:'-Kopf" >&2
    return 1
  fi
  local -a file_list=()
  while IFS= read -r spec; do
    [ -n "$spec" ] || continue
    if ! resolved="$(resolve_file_spec "$root" "$spec")" || [ ! -f "$root/$resolved" ]; then
      echo "mutate-greift: BEFUND $name — '# files: $spec' loest gegen den Bestand nicht auf genau eine Datei auf" >&2
      return 1
    fi
    file_list+=("$resolved")
  done < <(sed -n 's/^# files: //p' "$case_file" | tr ' ' '\n' | sed '/^$/d')
  if [ "${#file_list[@]}" -eq 0 ]; then
    echo "mutate-greift: BEFUND $name — kein '# files:'-Kopf" >&2
    return 1
  fi
  dir="$(mktemp -d -p "${TMPDIR:-/tmp}")"
  for f in "${file_list[@]}"; do
    mkdir -p "$dir/$(dirname "$f")"
    cp "$root/$f" "$dir/$f"
  done
  # Vorher-Hash je Pfad, Schluessel ist der exakte Pfad: ein Pfad, der Praefix eines anderen
  # ist (`a.txt`, `a.txt.bak`), liest nur seinen eigenen Wert.
  local -A vorher=()
  for f in "${file_list[@]}"; do
    vorher[$f]="$(sha256sum <"$dir/$f")"
  done
  out="$( cd "$dir" && bash "$case_file" 2>&1 )" || rc=$?
  if [ "$rc" -ne 0 ]; then
    echo "mutate-greift: BEFUND $name — Fall-Skript scheiterte in der Kopie (Exit $rc): ${out//$'\n'/ }" >&2
    rm -rf "$dir"
    return 1
  fi
  local ungegriffen=""
  for f in "${file_list[@]}"; do
    if [ "$(sha256sum <"$dir/$f")" = "${vorher[$f]}" ]; then
      ungegriffen="$ungegriffen $f"
    fi
  done
  rm -rf "$dir"
  if [ -n "$ungegriffen" ]; then
    echo "mutate-greift: BEFUND $name — Mutation hat nicht gegriffen bei:$ungegriffen — Anker veraltet?" >&2
    return 1
  fi
}

# greift_main faehrt greift_case ueber jeden Fall unter <1> gegen den Bestand <2> (der
# Treiber setzt CASES_DIR und REPO; test/mutate-driver.bats setzt ein Fixture-Verzeichnis).
# Ein leeres Fall-Set ist ein Befund, kein gruener Lauf.
greift_main() {
  local cases_dir="$1" root="$2" cf selected="" fails=0 total=0
  local -a cases=()
  shopt -s nullglob
  cases=("$cases_dir"/*.sh)
  shopt -u nullglob
  if [ "${#cases[@]}" -eq 0 ]; then
    echo "mutate-greift: keine Faelle in $cases_dir — ein leeres Set ist kein gruener Lauf" >&2
    return 1
  fi
  if [ -n "${MUTATE_CASES+x}" ]; then
    selected="$(select_cases "$cases_dir" "$MUTATE_CASES")" || return 1
  fi
  for cf in "${cases[@]}"; do
    if [ -n "$selected" ] && ! grep -qxF "$(basename "$cf" .sh)" <<<"$selected"; then continue; fi
    total=$((total + 1))
    greift_case "$cf" "$root" || fails=$((fails + 1))
  done
  if [ "$total" -eq 0 ]; then
    echo "mutate-greift: keine Faelle in $cases_dir — ein leeres Set ist kein gruener Lauf" >&2
    return 1
  fi
  echo "mutate-greift: $total Fall/Faelle, $((total - fails)) greifen, $fails Befund(e)"
  [ "$fails" -eq 0 ]
}

# STAMP-RECORDS (ADR-0107 Festlegungen 1-5): der Konsum des Mutations-CI-Result-Files in
# Fall-Form. `mutate.sh --stamp-records <result-file> --run <id> --attempt <n>
# [--qualifikator infra|last] [--wurzel <dir>]` liest das Result-File (mutate-ergebnis.txt
# an der Branch-Wurzel, Ergebnis-Fassung je mutate-ergebnis.txt in
# harness/tools/mutate-auswahl.sh) EINMAL vollstaendig, prueft VOR jedem Anhang und haengt
# dann je Fall die Urteils-Zeile
#   <datum> · commit <sha8> · form ok|befund[ · qualifikator infra|last] · run <id> attempt <n>
# an .harness/stamp/mutate/<fall-kennung>.txt; je neuem Fall-File steht vor der ersten Zeile
# der Kopf mit Run, Attempt und geprueftem Commit (MR-051-Form, je Zahl ein Kommando —
# Run/Attempt als Konsum-Argumente, der Commit aus der `gepruefter Commit:`-Zeile). Der
# Anhang URTEILT NICHT — der Exit meldet nur die Transformation (ADR-0107 Festlegung 3).
# FAIL-CLOSED, alle Grenzen pruefen VOR dem ersten Anhang und fassen den Fall-File-Bestand
# nicht an:
#   - fehlendes, leeres oder unlesbares Result-File (unlesbar: eine Zeile von keiner
#     bekannten Form des Vorgangs — Shard-/Wanduhr-/Urteil-Zeilen bleiben bekannt,
#     jede andere faellt laut),
#   - doppelte Bestimmung: derselbe Fall zweimal im Result-File, oder das Paar
#     (fall, run, attempt) steht bereits im Fall-File (die idempotente Wiederholung ist
#     KEIN Durchlauf: sie brach feil-closed — die Paar-Form haelt den geprueften Commit
#     zusaetzlich im Kopf, ADR-0107 Festlegung 5),
#   - unbekannte oder mehrdeutige Fall-Kennung gegen test/mutations/ — die zugelassenen
#     Formen sind der volle Fall-Name, die Slug-Form hinter dem Anker-Praefix und die
#     reine Nummern-Form (MR-059); die Fundliste steht in der Meldung.
# KEIN URTEIL, kein Anhang: FEHLT- und UNERWARTET-Zeilen und Fall-Zeilen der Form
# "BEFUND (kein Ergebnis im Log)" tragen keinen Fall-Ausgang — der Befund steht im Exit
# des Vorgangs und am Kanal, ein Anhang wuerde ein Verdikt behaupten, das die Zeile nicht
# traegt (ADR-0107 Festlegung 1: ein FEHLT-Ergebnis wird nicht angehaengt). Der Konsum
# committe nicht und raumt nicht — lesen → stampen → committen → dann raeumen bleibt der
# Aufrufer-Reihenfolge. Sensor: test/stamp-records-mechanik.bats; Mutations-Fall
# test/mutations/810-stamp-records-konsum-bricht-mit-meldung.sh (Anker am Commit,
# MR-090).
# GRENZE (Review F-2, keine Anlagen-Tiefe je Zweig): der Wächter misst die drei
# ADR-0107-Festlegung-3-Klassen und die Zweig-Formen 11-17 (zwei Commit-Zeilen, keine
# Commit-Zeile, keine Fall-Urteil-Zeile, Kennungs-Doppelung nach Auflösung,
# Fall-Verzeichnis, Aufruf-Vorbedingungen) als Verhaltens-Zug; ein eigener
# Mutations-Fall trägt allein die fehlt-/leer-Prüfung-Klasse (Fall 810).
stamp_records_abbruch() {
  echo "stamp-records: ABBRUCH — $1" >&2
  exit 1
}

# stamp_records_kennung_benennen loest die Fall-Kennung <1> gegen genau eine Datei unter
# <2> auf und druckt den vollen Fall-Namen; bei keinem oder mehr als einem Treffer endet
# sie mit Meldung und der Fundliste (fail-closed, MR-017; die Fundliste steht in der
# Meldung, MR-059).
stamp_records_kennung_benennen() {
  local kennung="$1" fall_dir="$2" f cand
  local -a treffer=()
  shopt -s nullglob
  for f in "$fall_dir"/*.sh; do
    cand="$(basename "$f" .sh)"
    if [ "$cand" = "$kennung" ] || [[ "$cand" == *-"$kennung" ]]; then
      treffer+=("$cand")
    elif [[ "$kennung" =~ ^[0-9]+$ ]] && [[ "$cand" == "$kennung"-* ]]; then
      treffer+=("$cand")
    fi
  done
  shopt -u nullglob
  if [ "${#treffer[@]}" -eq 0 ]; then
    echo "stamp-records: ABBRUCH — Fall-Kennung '$kennung' loest gegen test/mutations/ nicht auf: kein Treffer (unbekannt)" >&2
    return 1
  fi
  if [ "${#treffer[@]}" -gt 1 ]; then
    echo "stamp-records: ABBRUCH — Fall-Kennung '$kennung' ist mehrdeutig (${treffer[*]})" >&2
    return 1
  fi
  printf '%s\n' "${treffer[0]}"
}

stamp_records_main() {
  local resultfile="" run="" attempt="" qualifikator="" wurzel="$REPO" datum
  local line st fall v sha="" form_str
  local cases stamp_dir sha8
  local -a faelle=() formen=() ohne_bestimmung=() zielnamen=()
  declare -A gesehene=() aufgeloest=()
  local i n=0 k=0
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --stamp-records) shift ;;
      --run|--attempt|--qualifikator|--wurzel)
        if [ "$#" -lt 2 ]; then
          stamp_records_abbruch "$1 braucht einen Wert"
        fi
        case "$1" in
          --run) run="$2" ;;
          --attempt) attempt="$2" ;;
          --qualifikator) qualifikator="$2" ;;
          --wurzel) wurzel="$2" ;;
        esac
        shift 2
        ;;
      *)
        if [ -n "$resultfile" ]; then
          stamp_records_abbruch "genau ein Result-File; zusaetzliches Argument: '$1'"
        fi
        resultfile="$1"
        shift
        ;;
    esac
  done
  if [ -z "$resultfile" ]; then
    stamp_records_abbruch "Aufruf-Form: --stamp-records <result-file> --run <id> --attempt <n> [--qualifikator infra|last] [--wurzel <dir>]"
  fi
  case "$run" in "" | *[!0-9]*) stamp_records_abbruch "--run traegt keine Run-Nummer: '$run'" ;; esac
  case "$attempt" in "" | *[!0-9]*) stamp_records_abbruch "--attempt traegt keine Attempt-Nummer: '$attempt'" ;; esac
  [ "$attempt" -ge 1 ] || stamp_records_abbruch "--attempt ist keine positive Attempt-Nummer: $attempt"
  if [ -n "$qualifikator" ] && [ "$qualifikator" != "infra" ] && [ "$qualifikator" != "last" ]; then
    stamp_records_abbruch "--qualifikator ist infra|last: '$qualifikator'"
  fi
  cases="$wurzel/test/mutations"
  stamp_dir="$wurzel/.harness/stamp/mutate"
  [ -d "$cases" ] || stamp_records_abbruch "kein Fall-Verzeichnis: $cases"

  # EINE volle Lesung vor dem ersten Anhang; jede Grenze hier faellt, ohne den
  # Fall-File-Bestand anzutasten.
  if [ ! -f "$resultfile" ]; then
    stamp_records_abbruch "Result-File fehlt: $resultfile"
  fi
  if [ ! -s "$resultfile" ]; then
    stamp_records_abbruch "Result-File ist leer: $resultfile"
  fi
  local re_commit='^gepruefter Commit: ([0-9a-f]{40})$'
  local re_ohne='^(FEHLT|UNERWARTET)[[:space:]]+([^[:space:]]+)[[:space:]]*$'
  local re_erg='^BEFUND \(kein Ergebnis im Log\)(.*)[[:space:]]+Shard[[:space:]]+[0-9]+[[:space:]]*$'
  local re_fall='^(ok|BEFUND)([[:space:]]+)([^[:space:]]+)[[:space:]]+Shard[[:space:]]+[0-9]+[[:space:]]*$'
  local -a kopf_re=( )
  kopf_re=("^mutate-ergebnis: " "^Basis \(Claim-Commit\): " "^Shard [0-9]+: " "^Fallmenge: " "^Wanduhr gesamt" "^Urteil: ")
  while IFS= read -r line || [ -n "$line" ]; do
    [ -n "${line//[[:space:]]/}" ] || continue
    if [[ "$line" =~ $re_commit ]]; then
      if [ -n "$sha" ]; then
        stamp_records_abbruch "doppelte Bestimmung: zwei 'gepruefter Commit:'-Zeilen im Result-File"
      fi
      sha="${BASH_REMATCH[1]}"
    elif [[ "$line" =~ $re_ohne ]]; then
      ohne_bestimmung+=("${BASH_REMATCH[2]}")
    elif [[ "$line" =~ $re_erg ]]; then
      fall="$(sed 's/^ *//;s/ *$//' <<<"${BASH_REMATCH[1]}")"
      [ -n "$fall" ] && ohne_bestimmung+=("$fall")
    elif [[ "$line" =~ ${kopf_re[0]} || "$line" =~ ${kopf_re[1]} || "$line" =~ ${kopf_re[2]} || "$line" =~ ${kopf_re[3]} || "$line" =~ ${kopf_re[4]} || "$line" =~ ${kopf_re[5]} ]]; then
      :
    elif [[ "$line" =~ $re_fall ]]; then
      st="${BASH_REMATCH[1]}"
      fall="${BASH_REMATCH[3]}"
      if [ -n "${gesehene[$fall]+x}" ]; then
        stamp_records_abbruch "doppelte Bestimmung: der Fall '$fall' steht zweimal im Result-File"
      fi
      gesehene[$fall]=1
      faelle+=("$fall")
      formen+=("$st")
    else
      stamp_records_abbruch "unlesbare Result-File-Zeile: $line"
    fi
  done <"$resultfile"
  if [ -z "$sha" ]; then
    stamp_records_abbruch "das Result-File traegt keine 'gepruefter Commit:'-Zeile"
  fi
  if [ "${#faelle[@]}" -eq 0 ]; then
    stamp_records_abbruch "das Result-File traegt keine Fall-Urteil-Zeile (ok|BEFUND) — kein Anhang"
  fi

  sha8="${sha:0:8}"
  for fall in "${faelle[@]}"; do
    if ! v="$(stamp_records_kennung_benennen "$fall" "$cases")"; then
      exit 1
    fi
    if [ -n "${aufgeloest[$v]+x}" ]; then
      stamp_records_abbruch "doppelte Bestimmung: die Kennungen '$fall' und '${aufgeloest[$v]}' loesen beide auf '$v' auf"
    fi
    aufgeloest[$v]="$fall"
    if [ -f "$stamp_dir/$v.txt" ] \
       && grep -qE '· run '"$run"' attempt '"$attempt"'$' "$stamp_dir/$v.txt"; then
      stamp_records_abbruch "doppelte Bestimmung: das Paar (fall, run, attempt) = ($v, $run, $attempt) steht bereits in $stamp_dir/$v.txt"
    fi
    zielnamen+=("$v")
  done

  # Anhang erst nach der vollstaendigen Pruefung; mkdir gehoert hierher, damit kein
  # fail-closed Abgang eine Ablage anlegt, deren Inhalt nie folgt.
  mkdir -p "$stamp_dir"
  datum="$(date -u +%F)"
  for ((i = 0; i < ${#faelle[@]}; i++)); do
    fall="${faelle[$i]}"
    ziel="$stamp_dir/${zielnamen[$i]}.txt"
    if [ "${formen[$i]}" = "BEFUND" ]; then
      form_str="befund"
      if [ -n "$qualifikator" ]; then form_str="befund · qualifikator $qualifikator"; fi
    else
      form_str="ok"
    fi
    if [ ! -e "$ziel" ]; then
      {
        printf '# Fall-File je ADR-0107 Festlegung 1: je Sweep-Lauf eine Urteils-Zeile; der Datei-Name ist die Fall-Kennung (%s), aufgeloest gegen test/mutations/.\n' "${zielnamen[$i]}"
        printf '# Run %s, Attempt %s — Argumente des Konsum-Laufs:\n' "$run" "$attempt"
        printf '#   bash harness/tools/mutate.sh --stamp-records <result-file> --run %s --attempt %s\n' "$run" "$attempt"
        printf '# Gepruefter Commit %s — gelesen aus der Zeile "gepruefter Commit:" des Result-Files\n' "$sha"
        printf '#   (git fetch origin mutate/<kennung>-<sha8> && git show FETCH_HEAD:mutate-ergebnis.txt; MR-051-Form: je Zahl ein Kommando).\n'
      } >"$ziel"
    fi
    printf '%s · commit %s · form %s · run %s attempt %s\n' "$datum" "$sha8" "$form_str" "$run" "$attempt" >>"$ziel"
    n=$((n + 1))
  done
  k="$(( ${#ohne_bestimmung[@]} ))"
  printf 'stamp-records: %s Fall-Urteil(e) angehaengt (commit %s, run %s attempt %s); %s ohne Bestimmung (FEHLT/UNERWARTET/kein Fall-Ergebnis) — kein Anhang (ADR-0107 Festlegung 1).\n' "$n" "$sha8" "$run" "$attempt" "$k"
  printf 'stamp-records: der Konsum urteilt nicht, der Anhang verwandelt; committen und raeumen traegt die Aufrufer-Reihenfolge lesen -> stampen -> committen -> dann raeumen (ADR-0107 Festlegung 4).\n'
  return 0
}

# STAMP-KEYS (ADR-0116 Festlegung 3): der Schreiber-Zug der je-Fall-Rot-Stempel.
# `mutate.sh --stamp-keys <result-file> [--wurzel <dir>]` liest das Result-File
# eines Vollen Laufs (Fassung des CI-Vollsweeps, mutate-ergebnis.txt, und die
# Lauf-Ausgabe des Host-Vollaufs, `make mutate … > result-file 2>&1`) EINMAL
# vollstaendig und traegt je Urteil-Zeile einen Zug: aus `ok` schreibt es den Key
# des Falls, aus `BEFUND` entzieht es einen bestehenden desselben Falls (Datei
# loeschen) — das Entziehen ist die fail-closed-Richtung (LH-QA-01 eine Ebene
# tiefer). Der Stempel traegt drei Zeilen je ADR-0116 Festlegung 1 (`fall
# <stamm>`, `waechter <modus>`, `pruefgegenstand <64-hex>`, der Hash des
# Satzerzeugers harness/tools/mutate-keys.sh `hash <fall>`, der `waechter`-Wert
# der Anlage, sonst narrow_sensor); kein Datums- und kein Commit-Feld — die
# Chronik tragen git und die Fall-Records (ADR-0107).
# NUR DER VOLLAUF SCHREIBT (ADR-0035 Festlegung 5, hier ueberommen): MUTATE_FORCE
# muss 1 sein und MUTATE_CASES darf nicht gesetzt sein — jede andere Umgebung
# bricht mit Meldung, bevor der Bestand angetastet wird.
# FAIL-CLOSED, alle Grenzen pruefen VOR dem ersten Zug und fassen den
# Stempel-Bestand nicht an: fehlendes, leeres oder unlesbares Result-File
# (die Lesung liest nur Fall-Urteil-Zeilen — Kopf-, Fortschritts- und
# Summen-Zeilen der ^mutate:-Klasse, die eingerueckten Worker-Exzert-Zeilen und
# die Treiber-BEFUND-Zeilen mit ihren Namen-Klassen skippen; unlesbar ist eine
# Zeile von keiner bekannten Form des Vorgangs und eine Urteils-Zeile, deren
# Kennung nicht gegen test/mutations/ loest — Fundliste in der Meldung, MR-059),
# doppelte Bestimmung (derselbe Fall zweimal, zwei Kennungen auf denselben
# Stamm), ein Bruch des Satzerzeugers je ok-Fall, mehrfacher '# verify:'-Kopf.
# Ein Result-File ohne eine Fall-Urteil-Zeile bricht vor dem ersten Zug — ein
# reines Befund-Log stempelt nichts; ein Vollauf mit Befund, der Urteil-Zeilen
# nur der gemessenen Faelle traegt, bewegt je Fall genau die gelesenen Zuege.
# Der Commit gehoert dem aufrufenden Host-Zug; kein make-Target committiert und
# die CI stempelt nicht zurueck (Festlegung 3). DER SCHREIBER-REST (Festlegung 3):
# ein verpasster Stempel-Zug oder verpasster Entzug haelt kein Waechter — sein
# Traeger ist die Aufrufer-Reihenfolge (Result-File lesen -> --stamp-keys ->
# committen -> raeumen) und der Re-Evaluierungs-Trigger 3.
# GRENZE: FEHLT-, UNERWARTET-Zeilen und Fall-Zeilen der Form
# "BEFUND (kein Ergebnis im Log)" tragen keinen Zug — ein Fall ohne Fall-Ergebnis
# stempelt und entzieht nicht (ADR-0107 Festlegung 1-Form).
stamp_keys_abbruch() {
  echo "stamp-keys: ABBRUCH — $1" >&2
  exit 1
}

stamp_keys_main() {
  local resultfile="" wurzel="$REPO" line st fall stamm verify out
  local cases state satzerzeuger fall_file hash_val
  local -a faelle=() formen=()
  local -a zielnamen=() werte=() weiche=()
  declare -A gesehene=() aufgeloest=()
  local i n_schreiben=0 n_entziehen=0 n_ohne=0
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --stamp-keys) shift ;;
      --wurzel)
        if [ "$#" -lt 2 ]; then
          stamp_keys_abbruch "--wurzel braucht einen Pfad"
        fi
        wurzel="$2"
        shift 2
        ;;
      *)
        if [ -n "$resultfile" ]; then
          stamp_keys_abbruch "genau ein Result-File; zusaetzliches Argument: '$1'"
        fi
        resultfile="$1"
        shift
        ;;
    esac
  done
  if [ -z "$resultfile" ]; then
    stamp_keys_abbruch "Aufruf-Form: --stamp-keys <result-file> [--wurzel <dir>]"
  fi
  if [ -n "${MUTATE_CASES+x}" ]; then
    stamp_keys_abbruch "MUTATE_CASES ist gesetzt — der Teillauf schreibt und entzieht nie (ADR-0035 Festlegung 5)"
  fi
  if [ "${MUTATE_FORCE:-}" != "1" ]; then
    stamp_keys_abbruch "MUTATE_FORCE ist nicht 1 — nur der Vollauf (MUTATE_FORCE=1) schreibt und entzieht (ADR-0116 Festlegung 3)"
  fi
  cases="$wurzel/test/mutations"
  state="$wurzel/.harness/state"
  satzerzeuger="$wurzel/harness/tools/mutate-keys.sh"
  [ -d "$cases" ] || stamp_keys_abbruch "kein Fall-Verzeichnis: $cases"
  [ -f "$satzerzeuger" ] || stamp_keys_abbruch "der Satzerzeuger fehlt: $satzerzeuger"
  if [ ! -f "$resultfile" ]; then
    stamp_keys_abbruch "Result-File fehlt: $resultfile"
  fi
  if [ ! -s "$resultfile" ]; then
    stamp_keys_abbruch "Result-File ist leer: $resultfile"
  fi

  # EINE volle Lesung vor dem ersten Zug; jede Grenze hier faellt, ohne den
  # Stempel-Bestand anzutasten.
  local re_ci='^(ok|BEFUND)[[:space:]]+([^[:space:]]+)[[:space:]]+Shard[[:space:]]+[0-9]+[[:space:]]*$'
  local re_host='^mutate:[[:space:]]+(ok|BEFUND)[[:space:]]+([^[:space:]]+)'
  local re_ohne='^(FEHLT|UNERWARTET)[[:space:]]+([^[:space:]]+)[[:space:]]*$'
  local re_kein='^BEFUND \(kein Ergebnis im Log\)'
  # die Treiber-BEFUND-Zeilen tragen die aeussere Form einer Fall-Urteils-Zeile, nennen
  # aber keinen Fall: der Worker-Befund (worker-<N>) und die Summen-Befunde des
  # Vollstaendigkeits-, Zeit-Bilanz-, Zeitschranken- und Host-Baum-Zugs (Fundliste: die
  # report_fail-Aufrufer dieser Datei, deren Name kein Fall-Name ist). Eine Fall-Datei
  # mit einem dieser Namen ist je Form unlesbar — der Stempel liest sie nicht; die
  # Form entscheidet nicht zwischen ihr und der Treiber-Zeile, die Grenze dieser Lesung.
  local re_treiber='^(worker-[0-9]+|vollstaendigkeit|zeitschranke|host-baum|zeit-bilanz)$'
  # die zweispacigen Ausgabe-Formen des echten Host-Laufs (report_times am Lauf-Ende,
  # Fortsetzungen der Abbruch-Meldungen im Log mit 2>&1): keine liest als Fall-Urteil —
  # ${re_host} ist an '^' verankert und die Formen sind eingerueckt; ohne ihre Zweige
  # faellt jede durch alle Lesungen in den else-Zweig und bricht dort laut.
  local re_zeit_sensor='^  [^[:space:]]+[[:space:]]+n=[0-9]+[[:space:]]+summe='
  local re_zeit_fall='^  +[0-9]+\.[0-9]+ s[[:space:]]+[^[:space:]]'
  local re_zeit_vorlauf='^  [0-9]+[[:space:]]'
  local re_betroffen='^  Betroffen: '
  local re_vorabzug='^  Der Vorabzug '
  local -a kopf_re=("^mutate-ergebnis: " "^gepruefter Commit: " "^Basis \(Claim-Commit\): " "^Shard [0-9]+: " "^Fallmenge: " "^Wanduhr" "^Urteil: ")
  while IFS= read -r line || [ -n "$line" ]; do
    [ -n "${line//[[:space:]]/}" ] || continue
    if [[ "$line" =~ $re_ci ]]; then
      st="${BASH_REMATCH[1]}"
      fall="${BASH_REMATCH[2]}"
    elif [[ "$line" =~ $re_host ]]; then
      st="${BASH_REMATCH[1]}"
      fall="${BASH_REMATCH[2]}"
    elif [[ "$line" =~ $re_ohne ]] || [[ "$line" =~ $re_kein ]]; then
      n_ohne=$((n_ohne + 1))
      continue
    elif [[ "$line" == "    | "* ]]; then
      # die Worker-Exzert-Zeile (show_tail, die Worker-Protokolle am Abbruch —
      # sed -e 's/^/    | /') traegt Urteil-Zeilen nur EINGERUECKT im Protokoll; sie
      # liest als Fall-Urteil nicht — ${re_host} ist an '^' verankert, die Form faellt
      # ohne diesen Zweig durch alle Lesungen in den else-Zweig und bricht dort laut
      # ('unlesbare Result-File-Zeile'). Der Skip haelt den Konsum ueber echten
      # Exzerpt-Zeilen lautlos — skip
      continue
    elif [[ "$line" =~ $re_zeit_sensor ]] || [[ "$line" =~ $re_zeit_fall ]] || [[ "$line" =~ $re_zeit_vorlauf ]]; then
      # die Zeit-Tabelle des Lauf-Endes (report_times): je Sensor ('  test-bats    n=1 …
      # summe=…'), je Fall mit Dauer ('  10.59 s  <fall> <modus>') und die
      # Gruen-Vorlauf-Bilanz ('  <worker> <modus> <s>') — kein Fall-Urteil, dieselbe
      # Lesung wie die Exzert-Zeile — skip
      continue
    elif [[ "$line" =~ $re_betroffen ]]; then
      # die Fortsetzung der Host-Baum-Abbruch-Meldung ('  Betroffen: <dateien>') —
      # kein Fall-Urteil, dieselbe Lesung wie die Exzert-Zeile — skip
      continue
    elif [[ "$line" =~ $re_vorabzug ]]; then
      # die Fortsetzungs-Zeile des Carrier-Vorabzugs ('  Der Vorabzug bricht vor …') —
      # kein Fall-Urteil, dieselbe Lesung wie die Exzert-Zeile — skip
      continue
    elif [[ "$line" =~ ${kopf_re[0]} || "$line" =~ ${kopf_re[1]} || "$line" =~ ${kopf_re[2]} || "$line" =~ ${kopf_re[3]} || "$line" =~ ${kopf_re[4]} || "$line" =~ ${kopf_re[5]} || "$line" =~ ${kopf_re[6]} ]] \
      || [[ "$line" =~ ^mutate: ]]; then
      # Kopf-, Fortschritts- und Summen-Zeile des Laufs (mutate-ergebnis, serielle
      # Spur, Kopien, Vorlauf, '<n> ok, <m> Befund(e)', Pruefgegenstand, TEILLAUF,
      # ok-Faelle) — kein Fall-Urteil, skip wie die Exzert-Zeile
      continue
    else
      stamp_keys_abbruch "unlesbare Result-File-Zeile: $line"
    fi
    if [[ "$fall" =~ $re_treiber ]]; then
      # die Treiber-BEFUND-Zeile skippt — sie schreibt keinen Zug und entzieht keinen:
      # kein Fall-Name, und ein Result-File, das NUR ihre Zeilen-Klassen traegt, bricht
      # unten laut an 'keine Fall-Urteil-Zeile'. Eine Urteils-Zeile mit einem
      # Fall-Namen, den test/mutations/ nicht kennt, bleibt in der Aufloesung laut.
      continue
    fi
    # eine Fall-Urteils-Zeile
    if [ -n "${gesehene[$fall]+x}" ]; then
      stamp_keys_abbruch "doppelte Bestimmung: der Fall '$fall' steht zweimal im Result-File"
    fi
    gesehene[$fall]=1
    faelle+=("$fall")
    formen+=("$st")
  done <"$resultfile"
  if [ "${#faelle[@]}" -eq 0 ]; then
    stamp_keys_abbruch "das Result-File traegt keine Fall-Urteil-Zeile (ok|BEFUND) — kein Zug"
  fi

  for i in "${!faelle[@]}"; do
    fall="${faelle[$i]}"
    if ! stamm="$(stamp_records_kennung_benennen "$fall" "$cases")"; then
      stamp_keys_abbruch "die Fall-Kennung '$fall' loest nicht gegen test/mutations/ auf — kein Zug"
    fi
    if [ -n "${aufgeloest[$stamm]+x}" ]; then
      stamp_keys_abbruch "doppelte Bestimmung: die Kennungen '$fall' und '${aufgeloest[$stamm]}' loesen beide auf '$stamm' auf"
    fi
    aufgeloest[$stamm]="$fall"
    zielnamen+=("$stamm")
    fall_file="$cases/$stamm.sh"
    if [ "$(grep -c '^# verify: ' "$fall_file")" -gt 1 ]; then
      stamp_keys_abbruch "mehrfacher '# verify:'-Kopf im Fall $stamm"
    fi
    verify="$(sed -n 's/^# verify: //p' "$fall_file")"
    # Das waechter-Feld traegt den '# verify:'-Wert der Anlage, sonst das Literal
    # narrow_sensor (ADR-0116 Festlegung 1) — dieselbe Lesung wie der Konsum
    # (harness/tools/mutate-keys.sh menge_fall). Die narrow_sensor-Derivation aus
    # '# expect:' ist die Sensor-Wahl DES LAUFS (run_case), kein Stempel-Wert;
    # eine Derivation hier schriebe ein Feld, das Festlegung 1 nicht traegt.
    [ -n "$verify" ] || verify='narrow_sensor'
    weiche+=("$verify")
    hash_val=""
    if [ "${formen[$i]}" = "ok" ]; then
      # die Frisch-Rechnung je ok-Fall vor dem ersten Zug — der Bruch des
      # Satzerzeugers oder einer Anlage faellt laut und ohne Bestand
      hash_val="$(bash "$satzerzeuger" --wurzel "$wurzel" hash "$stamm")" ||
        stamp_keys_abbruch "der Satzerzeuger bricht fuer $stamm (siehe Meldung oben)"
    fi
    werte+=("$hash_val")
  done

  mkdir -p "$state"
  for i in "${!faelle[@]}"; do
    stamm="${zielnamen[$i]}"
    out="$state/mutate-rot-$stamm.key"
    if [ "${formen[$i]}" = "ok" ]; then
      {
        printf 'fall %s\n' "$stamm"
        printf 'waechter %s\n' "${weiche[$i]}"
        printf 'pruefgegenstand %s\n' "${werte[$i]}"
      } >"$out"
      n_schreiben=$((n_schreiben + 1))
    else
      if [ -f "$out" ]; then
        rm -f "$out"
        n_entziehen=$((n_entziehen + 1))
      fi
    fi
  done
  printf 'stamp-keys: %s Key(s) geschrieben, %s entzogen, %s ohne Bestimmung (FEHLT/UNERWARTET/kein Fall-Ergebnis — kein Zug).\n' "$n_schreiben" "$n_entziehen" "$n_ohne"
  printf 'stamp-keys: der Commit traegt der aufrufende Host-Zug — kein make-Target committiert, die CI stempelt nicht zurueck (ADR-0116 Festlegung 3); Reihenfolge lesen -> stampen -> committen -> raeumen.\n'
  return 0
}

# green_prerun faehrt jeden uebergebenen Modus EINMAL, bevor die erste Mutation laeuft
# (Review-Befund slice-026 F-6). Ohne ihn wuerde jeder Fall auf einem bereits roten
# Baum "bestehen" — aus dem falschen Grund. Der Fall ist nicht theoretisch: waehrend des
# Reviews faerbte ein paralleler mutate-Lauf im selben Arbeitsbaum die Tests rot.
# Je Sensor, den irgendein Fall benutzt — sonst liefe ein smoke-Fall auf einem bereits
# roten smoke los und "bestuende".
#
# Der Lauf jedes Modus geht in ein Protokoll, und der Abbruch zeigt dessen
# Fehlschlag-Zeilen (show_failures) und dessen letzte Zeilen. Ein Vorlauf, der beide Stroeme des Sensors verwirft, laesst als Evidenz einen
# Exit-Code und einen Satz zurueck; welcher Zustand den Sensor rot gemacht hat, steht
# dann in keinem Protokoll (test/mutate-driver.bats haelt beide Stroeme).
#
# Ausser $WORK und dieser Liste braucht die Funktion keinen Zustand aus main — so faehrt
# test/mutate-driver.bats sie mit einem make-Stub auf $PATH, ohne echten Sensor-Lauf.
green_prerun() {
  local m log
  # Ein Worker ruft diese Funktion je Modus ERNEUT (fauler Vorlauf, s. worker_main).
  # Das Protokoll des vorigen Aufrufs faellt dabei weg, statt bis zum Lauf-Ende
  # liegenzubleiben — sonst haelt ein Worker so viele Verzeichnisse offen, wie er Modi
  # beruehrt hat, und cleanup() kennt nur das letzte.
  [ -n "$PRERUN_LOG_DIR" ] && rm -rf "$PRERUN_LOG_DIR"
  log="$(prepare_prerun_log)" || return 1
  PRERUN_LOG_DIR="$(dirname "$log")"
  for m in "$@"; do
    # Erst die Zulassung, dann der Lauf: ein vertippter Modus liefe sonst als
    # `make <tippfehler>` und wuerde als "Baum ist rot" gemeldet — eine
    # irrefuehrende Diagnose fuer einen Kopf-Fehler (Review-Befund slice-026 N-4).
    if ! failure_form "$m" >/dev/null; then
      echo "mutate: ABBRUCH — unbekannter '# verify: $m' in test/mutations/." >&2
      echo "  Erlaubt ist, wofuer failure_form ein Fehlschlag-Muster kennt." >&2
      return 1
    fi
    echo "mutate: Gruen-Vorlauf make $m (muss VOR der ersten Mutation gruen sein)"
    # KEINE ZEITSCHRANKE UM DIESEN LAUF, und das ist eine Entscheidung, keine Luecke.
    # Hier stand eine (`timeout "$STALL_SECONDS" make "$m"`), und sie ist zurueckgebaut:
    # sie war eine DAUER-Schranke um einen Modus-Lauf, waehrend der Entwurf dieses Treibers
    # STILLE begrenzt (s. STALL_SECONDS) — Plan §3 Frage A hat Dauer-Schranken vor dem Code
    # ausdruecklich verworfen, weil sie je Modus verschieden bemessen sein muessten und auf
    # einem langsamen Runner rot ohne Befund werden. Dazu kam eine gemessene Regression:
    # `timeout` legt sich in eine eigene Prozessgruppe, worauf der Docker-Build dem Ctrl-C
    # des Aufrufers entkam (bei 6020941 lag `make` in der Treiber-PGID und starb).
    #
    # MAKEFLAGS= im Auszug ist dieselbe Zusage wie die -u-Liste: make exportiert
    # Kommandozeilen-Variablen (MUTATE_CASES beim Teillauf) ueber MAKEFLAGS an JEDES
    # Sub-make, und env -u entzieht allein die Umgebungs-Variable — ohne das Leeren
    # des MAKEFLAGS liest der Suite-Zug die Auswahl dennoch.
    local rc=0
    ( cd "$WORK" && DCHECK_CARRIER="$REPO/.harness/state/bin/d-check" A_CHECK_CARRIER="$REPO/.harness/state/bin/a-check" env -u MUTATE_CASES -u MUTATE_FORCE -u MUTATE_JOBS -u MUTATE_STALL_SECONDS MAKEFLAGS= make "$m" ) >"$log" 2>&1 || rc=$?
    if [ "$rc" -ne 0 ]; then
      # Gemessen ist dieser eine Lauf: dieser Modus, diese Kopie, keine Mutation,
      # Exit != 0. Woran er lag, steht in den Zeilen darunter — die Meldung nennt es
      # nicht, weil der Treiber es nicht misst.
      echo "mutate: ABBRUCH — make $m ist in der isolierten Kopie ohne Mutation rot." >&2
      echo "  Ein Fall gegen diesen Sensor waere danach ebenfalls rot, aber nicht" >&2
      echo "  wegen SEINER Mutation." >&2
      if grep -qE '^(not ok |--- FAIL)' "$log"; then
        echo "  Die Fehlschlaege von make $m (jedes 'not ok' samt Diagnose, jedes '--- FAIL'):" >&2
        show_failures "$log"
      fi
      echo "  Die letzten Zeilen von make $m:" >&2
      show_tail "$log"
      return 1
    fi
  done
}

# --- Warteschlange ----------------------------------------------------------
# Die Zuteilung ist DYNAMISCH: ein Worker zieht seinen naechsten Fall, wenn er frei ist.
# Traeger ist ein Cursor (eine Datei mit der naechsten Zeilennummer) unter einem
# mkdir-Mutex — dieselbe atomare, portable Mechanik wie der Lauf-Lock in main(), und
# ohne flock/jq/node/python (LH-QA-03). Ein FIFO waere kuerzer, aber zeilenweises Lesen
# durch MEHRERE Leser ist nicht garantiert atomar; der Cursor braucht diese Zusage nicht.
# Sensor: test/mutate-driver.bats „driver: die Warteschlange gibt jeden Eintrag genau
# einmal und meldet dann leer" — und, falls die Zuteilung doch danebengeht, die zweite
# Achse der Zusammenfuehrung (merge_report, „mehr als einmal gezogen").

# elapsed rechnet die Differenz zweier `date +%s.%N`-Marken in Sekunden. awk, weil bash
# keine Gleitkomma-Arithmetik kennt.
elapsed() { awk -v a="$1" -v b="$2" 'BEGIN { printf "%.2f", b - a }'; }

# abort_run legt die Flagge, an der JEDER Worker vor seinem naechsten Zug haengenbleibt.
# Ohne sie stoppte ein Isolations-Bruch nur den Worker, der ihn entdeckt.
abort_run() {
  [ -n "$RUN_DIR" ] && : >"$RUN_DIR/abort"
  return 0
}

# queue_new legt die Warteschlange <name> aus den Zeilen auf stdin an und setzt ihren
# Cursor auf den ersten Eintrag.
queue_new() {
  local name="$1"
  cat >"$RUN_DIR/$name.queue"
  printf '1\n' >"$RUN_DIR/$name.cursor"
}

# QUEUE_LOCK_TRIES x 0,05 s ist die Geduld eines Wartenden am Mutex. Sie ist eine
# FAIL-CLOSED-Schranke, kein Komfort: stirbt ein Worker, waehrend er den Mutex haelt,
# wartete ohne sie jeder andere ewig — der Lauf saehe aus wie ein langsamer Lauf und
# lieferte nie ein Ergebnis. Mit ihr bricht der Wartende ab und der Lauf wird rot.
# Bemessen am teuersten Fall (ein full-smoke-Lauf), damit ein LANGSAMER Halter nicht
# faelschlich fuer einen toten gehalten wird — der Halter gibt den Mutex frei, BEVOR er
# seinen Fall faehrt, dieser Wert ist also um Groessenordnungen zu grosszuegig.
QUEUE_LOCK_TRIES=6000

# queue_take zieht den naechsten Eintrag der Warteschlange <name> und druckt ihn.
# Status: 0 = Eintrag geliefert, 1 = Schlange leer, 2 = Mutex-Zeitueberschreitung,
# 3 = ein anderer Worker hat den Lauf abgebrochen.
queue_take() {
  local name="$1"
  local lock="$RUN_DIR/$name.lock" tries=0 pos line
  if [ -e "$RUN_DIR/abort" ]; then
    echo "mutate: Worker $WORKER_ID zieht nicht weiter — ein anderer Worker hat den Lauf abgebrochen." >&2
    return 3
  fi
  until mkdir "$lock" 2>/dev/null; do
    tries=$((tries + 1))
    if [ "$tries" -gt "$QUEUE_LOCK_TRIES" ]; then
      echo "mutate: ABBRUCH — Worker $WORKER_ID wartet seit $((tries / 20)) s auf den Warteschlangen-Mutex ($lock)." >&2
      echo "  Gemessen ist die Wartezeit, nicht ihr Grund; sicher ist nur, dass dieser Lauf" >&2
      echo "  kein vollstaendiges Ergebnis mehr liefern kann." >&2
      return 2
    fi
    sleep 0.05
  done
  pos="$(cat "$RUN_DIR/$name.cursor")"
  line="$(sed -n "${pos}p" "$RUN_DIR/$name.queue")"
  printf '%s\n' "$((pos + 1))" >"$RUN_DIR/$name.cursor"
  rmdir "$lock"
  [ -n "$line" ] || return 1
  printf '%s' "$line"
}

# case_mode liefert den Sensor-Modus eines Falls nach derselben Regel, die run_case
# anwendet: ein ausdruecklicher `# verify:`-Kopf schlaegt die Ableitung aus `# expect:`.
# Ein MEHRFACHER Kopf ergibt hier '-' statt eines Modus: run_case meldet ihn als Befund,
# bevor ein Sensor laeuft, ein Gruen-Vorlauf dafuer haette also keinen Gegenstand.
case_mode() {
  local v
  v="$(sed -n 's/^# verify: //p' "$1")"
  case "$v" in
    "") narrow_sensor "$(sed -n 's/^# expect: //p' "$1")" ;;
    *"
"*) printf '%s' '-' ;;
    *) printf '%s' "$v" ;;
  esac
}

# mode_rank ist der Sortierschluessel der Warteschlange: TEUERSTE MODI ZUERST
# (longest-processing-time-first). Zwei Wirkungen, beide tragend. (a) Ein Fall ist nicht
# teilbar; laeuft der teuerste zufaellig spaet an, haengt ein Worker allein nach, waehrend
# die uebrigen leerlaufen — die Wanduhr richtet sich dann nach dem Nachzuegler statt nach
# dem Durchschnitt. (b) Gleiche Modi liegen dabei von selbst beieinander, weil die Kosten
# je SENSOR konstant sind: absteigend nach Kosten sortieren IST nach Sensor gruppieren.
# Ein Worker beruehrt darum typisch ein bis zwei Modi, und ein Wechsel zwischen Stufen
# OHNE Narrow-Target kostet ihn einen Gruen-Vorlauf in seiner Kopie; die Faelle mit
# Narrow-Target tragen ihren Vorlauf am Waechter selbst (ADR-0120 Festlegung 2).
#
# Die REIHENFOLGE ist die Zusage, nicht die Zahl dahinter: welcher Modus wirklich wie
# teuer ist, misst der Lauf selbst und schreibt es in report_times. Weicht die dortige
# Reihenfolge von dieser ab, gehoert diese Funktion nachgezogen — der Rang ist eine
# Annahme ueber die Kosten, und report_times ist ihre Messung.
mode_rank() {
  case "$1" in
    full-smoke) printf '%s' '1' ;;
    test) printf '%s' '2' ;;
    smoke) printf '%s' '3' ;;
    test-bats) printf '%s' '4' ;;
    test-go) printf '%s' '5' ;;
    ci-lint) printf '%s' '6' ;;
    shell-lint) printf '%s' '4' ;;
    *) printf '%s' '9' ;;
  esac
}

# plan_self_contained entscheidet, ob das Urteil des Modus <1> vollstaendig in dem
# steckt, was `make -n` zeigt. Nur dann duerfen zwei Worker den Modus GLEICHZEITIG
# fahren; sonst gehoert er in die serielle Spur (is_heavy_mode).
#
# WORUM ES GEHT: `docker build` und `docker run` tragen ihr Urteil in ihrem eigenen
# Exit-Code. Zwei Worker duerfen denselben Image-Tag ueberschreiben, weil danach niemand
# ihn liest — jeder Build hat seinen eigenen Kontext, und der ist die Kopie des Workers.
# `harness/tools/artifact-copy.sh` bricht das: es holt das Binary mit
# `docker create`/`docker cp` AUS dem Tag, also NACH dem Bau. Liefen zwei Worker
# gleichzeitig durch ein solches Ziel, koennte der eine das Binary des anderen
# extrahieren — verschiedene Mutationen, falsches Urteil, und zwar eines, das still
# GRUEN meldet.
#
# DAS KRITERIUM IST DIE DELEGATION, NICHT DIE ZEILENFORM. Ein Plan, der ausschliesslich
# `docker build`/`docker run` ausfuehrt, ist vollstaendig gelesen. Ein Plan, der in ein
# Skript oder ein anderes Werkzeug abbiegt, ist es NICHT — was dort geschieht, steht
# nicht im Plan, und ein Treiber, der es dort nachschlaegt, bindet sich an die Gestalt
# fremder Zeilen. Genau daran ist der erste Entwurf zerbrochen: er suchte
# `artifact-copy.sh` eine Ebene tiefer ueber `^[[:space:]]*make ` in den Treiberskripten
# und verfehlte `full-smoke` in dem Moment, in dem eine fremde Aenderung
# `make artifact …` in eine Kommando-Substitution setzte (`x="$( make artifact … )"`) —
# der gefaehrlichste Modus galt danach als sicher, und kein Sensor sagte es.
#
# FAIL-CLOSED in beide Richtungen: ein Trockenlauf, der nicht auswertbar ist, und jede
# Zeile, die kein `docker build`/`docker run` ist, machen den Modus seriell.
# Falsch-seriell kostet Zeit, falsch-parallel kostet ein Urteil.
#
# GRENZE, benannt statt zugedeckt: gemessen wird EINMAL je Lauf, ueber dem HOST-Baum und
# vor der ersten Mutation. Ein Fall, der das Makefile so mutiert, dass sein Modus danach
# ein Bild ueber den Tag zurueckliest, liefe in der Spur, die vor seiner Mutation galt.
# Kein Fall in test/mutations/ tut das; wer den ersten schreibt, faellt hierunter.
# DER TROCKENLAUF LAEUFT OHNE DIE MAKE-UMGEBUNG SEINES AUFRUFERS, und das ist nicht
# Kosmetik. `make mutate` ruft diesen Treiber aus einer Rezeptur; ein `make` darin ist ein
# SUB-make und schaltet `--print-directory` von selbst ein. Gemessen, aus einer Rezeptur
# heraus (`sonde: <TAB> @make -n test-go`):
#   make[1]: Verzeichnis „…" wird betreten
#   docker build --no-cache-filter test … --target test -t ai-harness-init:test .
#   make[1]: Verzeichnis „…" wird verlassen
# Die zwei Rahmenzeilen sind kein docker-Aufruf — JEDER Modus fiel damit in die serielle
# Spur, und der ganze Lauf lief auf einem Worker. Dieselbe Funktion, aus einer normalen
# Shell gerufen, sagte das Gegenteil: die Zuordnung haing an der Umgebung des Aufrufers
# statt am Ziel. `env -u …` plus `--no-print-directory` macht den Trockenlauf davon
# unabhaengig — er sieht aus wie ein Aufruf von der Kommandozeile.
plan_self_contained() {
  local mode="$1" plan line
  plan="$( cd "$REPO" && env -u MAKEFLAGS -u MAKELEVEL -u MFLAGS \
    make --no-print-directory -n "$mode" 2>/dev/null )" || return 1
  [ -n "$plan" ] || return 1
  while IFS= read -r line; do
    # Leere Zeilen und Kommentar-Echos des Trockenlaufs tragen kein Kommando.
    case "$line" in
      "" | "#"*) continue ;;
    esac
    # Fuehrende Variablen-Zuweisungen (`GO_VERSION='…' bash …`) gehoeren zum Kommando
    # und werden uebersprungen, bis das erste Wort ohne '=' kommt.
    local -a words
    read -r -a words <<<"$line"
    local w=0
    while [ "$w" -lt "${#words[@]}" ]; do
      case "${words[$w]}" in
        *=*) w=$((w + 1)) ;;
        *) break ;;
      esac
    done
    [ "${words[$w]:-}" = "docker" ] || return 1
    case "${words[$((w + 1))]:-}" in
      build | run) ;;
      *) return 1 ;;
    esac
  done <<<"$plan"
  return 0
}

# --- Die Zeitschranke -------------------------------------------------------
# STALL_SECONDS begrenzt die STILLE des Laufs, nicht seine Dauer — und das ist der ganze
# Entwurf. Eine Schranke um den einzelnen Fall muesste je Modus verschieden sein (der
# teuerste Fall kostet 80,24 s, ein ci-lint-Fall 0,64 s), eine um die Gesamtlaufzeit
# muesste 744,07 s hier und 1299 s in der CI decken. Stille bedeutet auf beiden Maschinen
# dasselbe: ein langsamer Runner macht LANGSAMER Fortschritt, ein Haenger macht KEINEN.
#
# DER WERT kommt aus der laengsten LEGITIMEN Stille, und die ist WEDER ein Fall NOCH ein
# Gruen-Vorlauf allein, sondern beide zusammen und IM SELBEN MODUS: bei den Stufen ohne
# Narrow-Target wird der Zug protokolliert, BEVOR der Vorlauf laeuft (s. worker_main),
# also liegen Vorlauf und Fall in EINER Stille — und ein Worker faehrt den Vorlauf eines
# Modus genau dann, wenn er dessen ersten so versorgten Fall zieht; Faelle mit
# Narrow-Target halten ihre eigene Stille unter dem Fall-Zug. Ueber einem Lauf-Protokoll
# ist das je Modus das Maximum der dritten
# Spalte von `sed -n '/Gruen-Vorlaeufe/,/Zeit je Fall/p'` plus das Maximum derselben Modus-
# Spalte in `sed -n '/Zeit je Fall, absteigend/,/untere Schranke/p'`; die schlechteste
# Paarung ist `full-smoke` mit 95,26 + 53,71 = 148,97 s. 900 s ist damit das 6,04-fache der
# laengsten legitimen Stille. Zwei frueher hier stehende Herleitungen waren kleiner: eine
# mass nur den Vorlauf, die naechste addierte den teuersten Fall EINES ANDEREN Modus hinzu.
# In der CI ist der Lauf je Fall 2,4x langsamer.
# Bewusst grosszuegig: ein Haenger ist UNBEGRENZT, also loest ihn jede endliche Schranke aus,
# waehrend eine knappe Schranke einen langsamen Runner roetet — und ein Sensor, der ohne
# Befund rot wird, senkt seine eigene Aussage (LH-QA-01).
# NICHT gedeckt: ein Fall, der langsamer als die Schranke, aber endlich ist, und die
# Unterscheidung langsam gegen haengend: die Schranke trifft jeden Fall, dessen Gruen-Vorlauf
# (`make full-smoke`) oder Lauf laenger als STALL_SECONDS keinen Fall zieht oder abschliesst,
# und sagt nicht, ob er haengt oder langsam ist. Ein `full-smoke`-Fall im CI-Worker kann sie
# erreichen (belegt an einem CI-Lauf, Beobachtung `BEO-ALL/mutate-zeitschranke-trifft-den-full-smoke-fall-in-der-ci`);
# lokal liegt die laengste Stille von `full-smoke` bei 148,97 s (s. oben). Ein Fall ohne
# Ergebnis steht in `mutate-ergebnis.txt` als `BEFUND (kein Ergebnis im Log)`, ein Fall ohne
# Shard als `FEHLT`. Der Wert 900 ist unveraendert.
# Die Vorgabe steht HIER und nicht im Makefile — dieselbe Begruendung wie bei MUTATE_JOBS:
# eine zweite Vorgabe waere eine zweite Quelle.
# Sensor: test/mutate-driver.bats „driver: ein Lauf ohne Fortschritt endet an der
# Zeitschranke"; der Zahn dazu ist test/mutations/199.
STALL_SECONDS="${MUTATE_STALL_SECONDS:-900}"

# progress_count zaehlt die Fortschritts-EREIGNISSE des Laufs: jede Zeile eines
# Zug-Protokolls (ein Fall wurde gezogen) und jede Statusdatei (ein Fall ist fertig).
# Beide zusammen, weil je eines allein eine Luecke laesst — ein Worker, der lange an einem
# teuren Fall sitzt, hat gezogen und noch nichts abgeschlossen.
progress_count() {
  local n=0 f
  shopt -s nullglob
  for f in "$RUN_DIR"/draws.*; do n=$((n + $(wc -l <"$f"))); done
  for f in "$RUN_DIR"/status.*; do n=$((n + 1)); done
  shopt -u nullglob
  printf '%s' "$n"
}

# await_workers wartet, bis alle Worker von selbst zurueck sind — oder bis der Lauf
# STILLSTEHT. Aufruf: await_workers <pid>...; die Worker-NUMMER ist die Stelle in dieser
# Liste, denn die Meldung muss den Worker benennen und nicht seine PID.
# Rueckgabe: 0 = alle zurueck, 1 = die Schranke hat gegriffen.
await_workers() {
  local -a wpids=("$@")
  local last cur marke alive k
  last="$(progress_count)"
  marke="$SECONDS"
  while :; do
    alive=""
    for ((k = 0; k < ${#wpids[@]}; k++)); do
      if kill -0 "${wpids[$k]}" 2>/dev/null; then alive="$alive $((k + 1))"; fi
    done
    [ -z "$alive" ] && return 0
    cur="$(progress_count)"
    if [ "$cur" != "$last" ]; then
      last="$cur"
      marke="$SECONDS"
    fi
    if [ "$((SECONDS - marke))" -ge "$STALL_SECONDS" ]; then
      # Gemessen ist die STILLE, nicht ihr Grund: der Treiber weiss nicht, ob der Worker
      # haengt, sein Sensor haengt oder die Maschine steht. Die Meldung sagt darum, was
      # gemessen ist, und benennt die Worker, die noch laufen.
      report_fail "zeitschranke" "seit $STALL_SECONDS s hat kein Worker einen Fall gezogen oder abgeschlossen — der Lauf steht. Noch laufend: Worker$alive"
      stop_workers
      return 1
    fi
    sleep 2
  done
}

# collect_workers bringt den Lauf zu Ende: erst die Zeitschranke, dann das Einsammeln.
#
# BEIDE TEILE SIND EINE ZUSAGE, und darum stehen sie in EINER Funktion. DoD (1) von
# slice-117 lautet „ein Worker, der nicht zurueckkommt, faerbt den Lauf VON SELBST rot" —
# das haelt weder `await_workers` allein noch `wait` allein: ohne die Schranke davor
# blockiert `wait` unbegrenzt, und ohne die `kill` IN stop_workers kehrt `wait` auch nach
# abgelaufener Schranke nicht zurueck. Getrennt gepruefte Teile sind hier gruen, waehrend
# das Ganze haengt — genau so ist der erste Entwurf durch den Review gefallen.
#
# Sensor: test/mutate-driver.bats „driver: das Einsammeln endet OHNE Hilfe von aussen". Er
# faehrt diese Funktion unter `timeout` und verlangt, dass `timeout` NICHT gebraucht wird.
# WORAN das rot wird, ist gemessen und nicht angenommen: im gepinnten bats-Image ist
# `timeout` BusyBox und liefert bei Ablauf 143, NICHT die 124 von GNU coreutils. Rot faerbt
# darum die Zusage „der Worker ist danach beendet", nicht ein Status-Vergleich. Der Test
# fuehrt beide, damit er auf beiden Fassungen misst. Damit misst er das ENDEN und nicht den
# Rueckgabewert einer
# Teilfunktion. Der Zahn dazu ist test/mutations/202.
collect_workers() {
  local -a wpids=("$@")
  local k wrc
  await_workers "${wpids[@]}" || :
  for ((k = 0; k < ${#wpids[@]}; k++)); do
    wrc=0
    wait "${wpids[$k]}" || wrc=$?
    if [ "$wrc" -ne 0 ]; then
      # Die Marker-Datei unterscheidet, WAS gemessen ist: liegt sie, hat der Worker seinen
      # eigenen Rumpf zu Ende gefuehrt und seinen Status selbst gemeldet; fehlt sie, ist er
      # unterwegs ausgestiegen. Warum, misst der Treiber nicht — und behauptet es nicht.
      if [ -f "$RUN_DIR/worker.$((k + 1)).done" ]; then
        report_fail "worker-$((k + 1))" "Worker kehrte mit Status $wrc zurueck — sein Anteil an der Fall-Menge ist unvollstaendig"
      else
        report_fail "worker-$((k + 1))" "Worker endete mit Status $wrc OHNE Abschluss-Marke, ist also nicht bis zum Ende seines Rumpfes gekommen — sein Anteil an der Fall-Menge ist unvollstaendig"
      fi
    fi
  done
  return 0
}

# is_heavy_mode fragt die einmal je Lauf erhobene Spur ab (main fuellt HEAVY_MODES).
is_heavy_mode() {
  grep -qF " $1 " <<<"$HEAVY_MODES"
}

# --- Worker -----------------------------------------------------------------
worker_cleanup() {
  restore
  [ -n "$PRERUN_LOG_DIR" ] && rm -rf "$PRERUN_LOG_DIR"
  return 0
}

# worker_on_signal ist der Signal-Zweig DES WORKERS und existiert aus demselben Grund wie
# on_signal im Elternprozess: ein Handler, der ZURUECKKEHRT, laesst bash den Lauf an der
# unterbrochenen Stelle wieder aufnehmen.
#
# Beim Worker traf das mitten in run_case. Lagen EXIT, INT und TERM auf worker_cleanup,
# dann raeumte ein TERM das Fall-Backup weg — darin liegt verify.log —, kehrte zurueck, und
# run_case las danach eine geloeschte Datei: der Fall meldete `rot, aber '<expect>' faellt
# nicht — falscher Grund`. Ein FALSCHES Fall-Urteil, und zwar OHNE Signal von aussen, denn
# das TERM schickt stop_workers selbst, sobald die Zeitschranke greift. Gegen eine
# identische Fixture gemessen, die ohne den Abbruch `ok` meldet; der Worker zog danach sogar
# noch einen weiteren Fall.
# Sensor: test/mutate-driver.bats „driver: ein Worker unter TERM meldet KEIN Fall-Urteil";
# der Zahn dazu ist test/mutations/201.
worker_on_signal() {
  case "$1" in
    INT) exit 130 ;;
    *) exit 143 ;;
  esac
}

# worker_done setzt die Abschluss-Marke: dieser Worker hat seinen Rumpf zu Ende gefuehrt
# und meldet seinen Status SELBST. Sie steht an jedem BEABSICHTIGTEN Ausgang von
# worker_main und an keinem sonst — daran unterscheidet main(), ob ein Worker berichtet
# hat oder unterwegs ausgestiegen ist (ein Signal, der Isolations-Abbruch in run_case,
# oder `set -e` an einem Kommando, das niemand fuer fehlschlagbar hielt).
worker_done() {
  printf '%s\n' "$1" >"$RUN_DIR/worker.$WORKER_ID.done"
}

# spawn_worker startet EINEN Worker in seiner eigenen Subshell und im Hintergrund; `$!`
# des Aufrufers traegt danach seine PID.
#
# DER AUFRUF STEHT HIER UND NICHT IN main(), aus zwei Gruenden. Erstens ist die FORM des
# Aufrufs tragend: `worker_main … || rc=$?` setzt `set -e` fuer den GESAMTEN Rumpf aus —
# fuer die Schleife, fuer green_prerun und fuer run_case —, weil bash errexit in jedem
# Kommando eines `||`-Kontextes aussetzt, und zwar bis in die gerufenen Funktionen hinein.
# Ein gescheitertes Schreiben (volle Platte) brach den Worker damit nicht ab; er lief
# weiter und hinterliess die leere Statusdatei, die status_line_valid heute faengt.
# Zweitens misst test/mutate-driver.bats damit GENAU die Form, die der Lauf faehrt: eine
# im Test nachgebaute Subshell prueft die Form des Tests, nicht die des Treibers.
# Sensor: test/mutate-driver.bats „driver: ein Worker BRICHT AB, wenn er seinen Zug nicht
# protokollieren kann"; der Zahn dazu ist test/mutations/197.
spawn_worker() {
  local id="$1" seen="$2"
  shift 2
  # set -m steht VOR dem Async-Zug, weil die Disposition dort vergeben wird: ohne
  # Job-Control weist bash jedem Asynchron-Kommando SIGINT und SIGQUIT SIG_IGN zu, und
  # eine bei Eintritt ignorierte Fassung faengt kein trap — der Worker erbe die
  # wirkungslose Disposition und alles unter ihm mit (make, bats, go, die
  # Signal-Zaehne, die ein `kill -INT`/`kill -TERM` gegen den gesourcten Treiber
  # fahren). Mit Job-Control bleibt die Fassung fangbar. Ein `set +m` folgt nicht:
  # der Zustand gilt fuer den Rest des Laufs, und der Treiber forkt danach nichts
  # Asynchrones.
  set -m
  ( worker_main "$id" "$seen" "$@" ) >"$RUN_DIR/worker.$id.log" 2>&1 &
}

# worker_main ist EIN Worker: eigene Kopie, eigener Vorlauf-Zustand, eigene Protokolle.
# Aufruf: worker_main <id> <schon-gruene-modi> <schlange>...
#
# GRUEN-VORLAUF FAUL, je Worker UND Modus, NUR fuer Faelle ohne Narrow-Target: der
# Worker faehrt den Vorlauf eines Modus erst, wenn er den ersten solchen Fall dieses
# Modus zieht — und dann in SEINER Kopie. Ein Fall mit Narrow-Target traegt seinen
# Vorlauf selbst am benannten Waechter (run_case, ADR-0120 Festlegung 2), und die
# Basis-Suite fuehrt der Basis-Zug einmal je Lauf an der Kopie 1 (Festlegung 1);
# die je-Worker-je-Modus-Vorlaeufe ueber die test-Stufen entfallen damit.
# Sensor: test/mutate-driver.bats „driver: ein Worker BRICHT AB, wenn sein Gruen-Vorlauf
# in SEINER Kopie rot ist"; der Zahn dazu ist test/mutations/192.
worker_main() {
  local id="$1" seen="$2"
  shift 2
  WORKER_ID="$id"
  WORK="$ISO_ROOT/w$id/repo"
  # Die fail-closed-Schranke gilt JE WORKER, nicht einmal fuer den Lauf: jeder Worker
  # setzt sein eigenes $WORK, und ein leeres oder repo-internes liesse SEINE Seds im
  # cwd des Treibers laufen (Review F-1).
  require_isolated || { worker_done 1; return 1; }
  # Alle Temp-Dateien dieses Workers (Fall-Backups, Vorlauf-Protokolle, die tmp-Repos
  # der Smokes) liegen unter seiner Kopie. Ein hart abgebrochener Worker laesst damit
  # nichts liegen, was das cleanup() des Elternteils nicht ohnehin mit ISO_ROOT wegraeumt.
  TMPDIR="$ISO_ROOT/w$id/tmp"
  export TMPDIR
  mkdir -p "$TMPDIR"
  trap 'worker_cleanup' EXIT
  trap 'worker_on_signal INT' INT
  trap 'worker_on_signal TERM' TERM

  local queue rc line idx mode case_file log t0 t1 pt0 pt1 fc0 st
  for queue in "$@"; do
    while :; do
      rc=0
      line="$(queue_take "$queue")" || rc=$?
      case "$rc" in
        0) ;;
        1) break ;;
        *) worker_done "$rc"; return "$rc" ;;
      esac
      IFS=$'\t' read -r idx mode case_file <<<"$line"
      # Der Zug wird protokolliert, BEVOR der Fall laeuft: stirbt der Worker mitten im
      # Fall, ist der Zug belegt und die fehlende Statuszeile faellt als Befund auf.
      # Sensor: test/mutate-driver.bats „driver: merge_report FAELLT, wenn ein Fall ohne
      # Ergebnis geblieben ist"; der Zahn dazu ist test/mutations/193.
      printf '%s\n' "$idx" >>"$RUN_DIR/draws.$id"

      # Die Vorlauf-Spur je Fall faehrt die full-smoke-Stufe: je Fall sein eigener
      # Voll-Vorlauf unmittelbar vor der Fall-Faerbe, in der seriellen Spur. Der
      # einmal je Worker gefuehrte Vorlauf reicht fuer diese Stufe nicht: er steht
      # beim ersten Fall des Modus, und ein Vorlauf, der an einem spaeteren Abschnitt
      # des Kotlin/Gradle-Zugs bricht, liess unter dem einmaligen Vorlauf den ganzen
      # Fall-Satz ohne Urteil zurueck. Je Fall gemessen steht ein roter Vorlauf als
      # benannter Treiber-Befund DIESES Falls im Bericht — der Lauf faehrt weiter, und
      # die Fall-Zeile traegt ein Urteil statt „kein Ergebnis im Log“.
      # Sensor: test/mutate-driver.bats „driver: der Voll-Vorlauf der full-smoke-Stufe
      # faehrt JE FALL vor der Fall-Faerbe“ und „driver: ein roter je-Fall-Vorlauf
      # liest als Treiber-Befund dieses Falls, ohne den Lauf zu brechen“.
      # · seit slice-mutate-shard-vorlauf-serie-fuer-full-smoke-verifizierte.
      local t0v t1v name
      if [ "$mode" = "full-smoke" ]; then
        name="$(basename "$case_file" .sh)"
        t0v="$(date +%s.%N)"
        if ! green_prerun full-smoke >>"$RUN_DIR/prerun.$id.log" 2>&1; then
          t1v="$(date +%s.%N)"
          report_fail "$name" "Treiber: der Voll-Vorlauf 'make full-smoke' ist in der Kopie rot; der Fall ist gegen seine Mutation NICHT gemessen"
          printf '%s\t%s\t%s\t%s\t%s\n' \
            "$idx" "$name" "BEFUND" "$mode" "$(elapsed "$t0v" "$t1v")" \
            >"$RUN_DIR/status.$idx"
          printf 'mutate: [w%s] %-42s %s (%s s)\n' "$id" "$name" "TREIBER-VORLAUF" "$(elapsed "$t0v" "$t1v")" >&3
          continue
        fi
        t1v="$(date +%s.%N)"
        printf '%s\t%s\t%s\n' "$id" "$mode" "$(elapsed "$t0v" "$t1v")" >>"$RUN_DIR/prerun.times.$id"
        seen="$seen $mode"
      fi

      # Marker-Grep als Here-String, nicht `printf | grep -q`: unter pipefail bricht
      # ein grep, das frueh aussteigt, die Pipe mit EPIPE — und der Treffer saehe wie
      # ein Fehlschlag aus.
      if [ "$mode" != "-" ] && ! grep -qF " $mode " <<<" $seen "; then
        # Der faule Stufen-Vorlauf traegt nur noch Faelle OHNE Narrow-Target: der
        # Fall-Zug beweist die Ziel-Stelle am benannten Waechter selbst, vor gruen,
        # nach rot (ADR-0120 Festlegung 2). Die Basis-Suite fuehrt der Basis-Zug
        # einmal je Lauf an der Kopie 1 (Festlegung 1). narrow_case ohne Treffer
        # ist hier die Fallback-Form — unter ihr faehrt dieser Worker den Vorlauf
        # seines ersten solchen Falls wie bisher.
        if ! narrow_case "$case_file" >/dev/null; then
          pt0="$(date +%s.%N)"
          if ! green_prerun "$mode" >>"$RUN_DIR/prerun.$id.log" 2>&1; then
            echo "mutate: ABBRUCH — Worker $id: der Gruen-Vorlauf 'make $mode' ist in SEINER Kopie ohne Mutation rot." >&2
            echo "  Jeder Fall dieses Modus waere danach ebenfalls rot, aber nicht wegen SEINER Mutation." >&2
            cat "$RUN_DIR/prerun.$id.log" >&2
            abort_run
            worker_done 1
            return 1
          fi
          pt1="$(date +%s.%N)"
          printf '%s\t%s\t%s\n' "$id" "$mode" "$(elapsed "$pt0" "$pt1")" >>"$RUN_DIR/prerun.times.$id"
          seen="$seen $mode"
        fi
      fi

      # Die Ausgabe des Falls geht in SEINE eigene Datei — merge_report setzt sie in
      # Fall-Reihenfolge zusammen, unabhaengig davon, wie die Laeufe verschraenkt waren.
      log="$RUN_DIR/case.$idx.log"
      fc0="$fail_count"
      t0="$(date +%s.%N)"
      { run_case "$case_file"; } >"$log" 2>&1
      t1="$(date +%s.%N)"
      # Das Urteil kommt aus dem Zaehler, den run_case selbst fuehrt — nicht aus einem
      # zweiten Kriterium daneben, das mit ihm auseinanderlaufen koennte.
      if [ "$fail_count" -gt "$fc0" ]; then st="BEFUND"; else st="OK"; fi
      printf '%s\t%s\t%s\t%s\t%s\n' \
        "$idx" "$(basename "$case_file" .sh)" "$st" "$mode" "$(elapsed "$t0" "$t1")" \
        >"$RUN_DIR/status.$idx"
      # FORTSCHRITT auf Deskriptor 3, in der Reihenfolge des Laufs — nicht der Bericht.
      # Der entsteht erst am Ende (merge_report), und ohne diese Zeile schwiege ein Lauf
      # ueber Minuten vollstaendig: an einem stummen Sensor ist nicht unterscheidbar, ob
      # er arbeitet oder haengt. Bewusst getrennt vom Bericht, dessen Reihenfolge gerade
      # NICHT vom Scheduler abhaengen darf.
      printf 'mutate: [w%s] %-42s %s (%s s)\n' "$id" "$(basename "$case_file" .sh)" "$st" "$(elapsed "$t0" "$t1")" >&3
    done
  done
  worker_done 0
  return 0
}

# --- Zusammenfuehrung -------------------------------------------------------
# status_line_valid prueft, ob <1> die Statuszeile des Falls <2> IST: fuenf Tab-Felder —
# Fall-Nummer, Fall-Name, Urteil, Modus, Dauer —, die Nummer die erwartete, das Urteil
# eines der zwei geschriebenen, die Dauer eine Zahl.
#
# WARUM DER INHALT GEPRUEFT WIRD UND NICHT NUR, DASS DIE DATEI DA IST: `>"$f"` legt die
# Datei an, BEVOR es schreibt. Ein Worker, der zwischen Anlegen und Schreiben stirbt —
# Signal, volle Platte —, hinterlaesst eine LEERE Statusdatei. Eine Vollstaendigkeit ueber
# `[ -f ]` zaehlt sie als Ergebnis, das leere Urteil faellt in den else-Zweig, und der
# verlorene Fall gilt als BESTANDEN. Am echten Treiber gemessen, bevor diese Pruefung
# stand: `Vollstaendigkeit — 3 von 3 Fall-Dateien mit Ergebnis, jede Fall-ID genau einmal
# gezogen` neben `ok=3` bei zwei gelaufenen Faellen, und daneben eine Bilanz, die `3 von 3`
# ueberschreibt und ueber `n=2` rechnet. Das ist das stille Gruen, gegen das dieser Sensor
# antritt, im Sensor selbst.
# Sensor: test/mutate-driver.bats „driver: eine LEERE Statusdatei zaehlt NICHT als
# Ergebnis"; der Zahn dazu ist test/mutations/196.
status_line_valid() {
  local line="$1" idx="$2"
  local -a f
  # Der Status von `read` wird abgefangen, obwohl das Here-String einen Zeilenumbruch
  # anhaengt und er darum 0 ist: eine Zusage, die nur durch den Aufrufkontext gilt, ist
  # keine (dieselbe Begruendung wie bei require_isolated).
  IFS=$'\t' read -r -a f <<<"$line" || true
  [ "${#f[@]}" -eq 5 ] || return 1
  [ "${f[0]}" = "$idx" ] || return 1
  case "${f[2]}" in
    OK | BEFUND) ;;
    *) return 1 ;;
  esac
  case "${f[4]}" in
    "" | *[!0-9.]*) return 1 ;;
  esac
  return 0
}

# collect_status druckt die GUELTIGEN Statuszeilen in Fall-Reihenfolge. EINE Quelle fuer
# beide Leser: die Vollstaendigkeit (merge_report) und die Bilanz (report_times) duerfen
# nicht ueber verschiedenen Mengen rechnen — zwei getrennt gepflegte Pruefungen sind die
# Drift-Konstruktion, die dieses Repo an failure_form schon einmal beseitigt hat (N-2).
collect_status() {
  local total="$1" i line
  for ((i = 1; i <= total; i++)); do
    [ -f "$RUN_DIR/status.$i" ] || continue
    line="$(cat "$RUN_DIR/status.$i")"
    status_line_valid "$line" "$i" || continue
    printf '%s\n' "$line"
  done
}

# merge_report setzt die Fall-Protokolle in FALL-Reihenfolge zusammen und BELEGT die
# Vollstaendigkeit. Die Zeilenfolge des Berichts haengt damit nicht daran, wie die Laeufe
# verschraenkt waren; ein Bericht, den der Scheduler umsortiert, waere als Sensor-Ausgabe
# nicht vergleichbar (LH-QA-02).
#
# Vier Wege in ein stilles Gruen sind hier zugehalten, jeder mit eigener Meldung:
#   1. ein Fall OHNE Statusdatei (Worker gestorben, Fall nie gezogen)   -> Befund,
#   2. eine Statusdatei OHNE lesbares Urteil (Worker starb beim Schreiben) -> Befund,
#   3. eine Fall-ID MEHR ALS EINMAL gezogen (Cursor-Defekt)             -> Befund,
#   4. die Zahl der gelaufenen Faelle weicht von der Zahl der FALL-DATEIEN ab -> Befund.
# Der vierte ist nicht redundant: 1 bis 3 messen gegen die Warteschlange, 4 gegen das
# Verzeichnis. Waere die Warteschlange selbst unvollstaendig gebaut worden, waeren 1 bis 3
# still gruen — genau die Konstruktion, gegen die dieser Sensor antritt.
# 1 und 2 sind getrennt, weil sie VERSCHIEDENES messen: dort fehlt die Datei, hier ihr
# Inhalt. Eine gemeinsame Meldung nennte einen Grund, den der Treiber nicht gemessen hat.
merge_report() {
  local total="$1" i st_line st
  for ((i = 1; i <= total; i++)); do
    if [ -f "$RUN_DIR/case.$i.log" ]; then cat "$RUN_DIR/case.$i.log"; fi
  done

  # (1) Statuszeilen, in Fall-Reihenfolge, und die Faelle ohne eine solche. Die Liste
  # wird GEKUERZT, aber ihre Laenge genannt: ein Abbruch laesst leicht dreistellig viele
  # Faelle ohne Ergebnis, und eine Meldung, die man nicht mehr liest, ist keine.
  local missing="" missing_n=0 unlesbar="" unlesbar_n=0 gelaufen=0
  for ((i = 1; i <= total; i++)); do
    if [ ! -f "$RUN_DIR/status.$i" ]; then
      missing_n=$((missing_n + 1))
      if [ "$missing_n" -le 12 ]; then missing="$missing ${CASE_NAMES[$i]}"; fi
      continue
    fi
    st_line="$(cat "$RUN_DIR/status.$i")"
    if ! status_line_valid "$st_line" "$i"; then
      unlesbar_n=$((unlesbar_n + 1))
      if [ "$unlesbar_n" -le 12 ]; then unlesbar="$unlesbar ${CASE_NAMES[$i]}"; fi
      continue
    fi
    # Nur das Urteil wird hier gebraucht; Name, Modus und Zeit stehen im Bericht
    # (report_times) und in der Statuszeile selbst.
    IFS=$'\t' read -r _ _ st _ _ <<<"$st_line"
    gelaufen=$((gelaufen + 1))
    if [ "$st" = "BEFUND" ]; then
      fail_count=$((fail_count + 1))
    else
      pass_count=$((pass_count + 1))
    fi
  done
  if [ "$missing_n" -gt 0 ]; then
    if [ "$missing_n" -gt 12 ]; then missing="$missing … (${missing_n} insgesamt)"; fi
    report_fail "vollstaendigkeit" "ohne Ergebnis geblieben:$missing — ein Worker ist gestorben oder die Warteschlange hat den Fall nie ausgegeben"
  fi
  if [ "$unlesbar_n" -gt 0 ]; then
    if [ "$unlesbar_n" -gt 12 ]; then unlesbar="$unlesbar … (${unlesbar_n} insgesamt)"; fi
    report_fail "vollstaendigkeit" "ohne lesbares Urteil:$unlesbar — die Statusdatei ist da, traegt aber keine Statuszeile; gemessen ist das, nicht der Grund dafuer"
  fi

  # (2) Jede gezogene ID GENAU EINMAL. Gemessen an den Zug-Protokollen der Worker, nicht
  # an den Statusdateien: die tragen die ID im NAMEN, ein Doppelzug ueberschriebe die
  # Datei und bliebe damit unsichtbar.
  #
  # nullglob, weil ein Glob OHNE Treffer sonst als Literal an `cat` geht: das scheitert,
  # unter `pipefail` faellt die ganze Pipe, und die Zuweisung reisst unter `set -e` den
  # Bericht ab — ausgerechnet in dem Fall, in dem KEIN Worker je gezogen hat und die
  # Meldung am noetigsten waere.
  local doppelt
  local -a draw_files
  shopt -s nullglob
  draw_files=("$RUN_DIR"/draws.*)
  shopt -u nullglob
  if [ "${#draw_files[@]}" -gt 0 ]; then
    doppelt="$(cat "${draw_files[@]}" | LC_ALL=C sort -n | uniq -d | tr '\n' ' ')"
  else
    doppelt=""
    report_fail "vollstaendigkeit" "kein einziger Worker hat ein Zug-Protokoll hinterlassen — der Lauf hat nichts gemessen"
  fi
  if [ -n "${doppelt// /}" ]; then
    # Die Meldung nennt, was GEMESSEN ist — dieselbe Nummer mehrfach ausgegeben —, nicht
    # den Mechanismus dahinter. Der kann ein nicht fortgeschriebener Cursor sein oder ein
    # ausgefallener Mutex (dann lesen mehrere Worker denselben Stand, und der Cursor
    # stimmt trotzdem); der Treiber unterscheidet das nicht und behauptet es darum nicht.
    report_fail "vollstaendigkeit" "mehr als einmal gezogen (Fall-Nummern): $doppelt — die Warteschlange hat dieselbe Nummer mehrfach ausgegeben und teilt damit nicht mehr zu"
  fi

  # (3) Zahl der gelaufenen Faelle gegen die Zahl der Fall-DATEIEN.
  local unvollstaendig=""
  if [ "$gelaufen" -ne "$total" ]; then
    report_fail "vollstaendigkeit" "$gelaufen von $total Fall-Dateien haben ein Ergebnis — der Lauf ist unvollstaendig"
    unvollstaendig=1
  fi
  # Die BESTAETIGUNG faellt weg, sobald eine der drei Pruefungen angeschlagen hat. Ein
  # Lauf, der „jede Fall-ID genau einmal gezogen" meldet und daneben einen fehlenden Fall
  # als Befund fuehrt, sagt in derselben Ausgabe beides — und die Bestaetigung ist die
  # Zeile, die man zuerst glaubt.
  if [ -z "$unvollstaendig" ] && [ "$missing_n" -eq 0 ] && [ "$unlesbar_n" -eq 0 ] && [ -z "${doppelt// /}" ]; then
    echo "mutate: Vollstaendigkeit — $gelaufen von $total Fall-Dateien mit Ergebnis, jede Fall-ID genau einmal gezogen."
  fi
}

# report_times ist die Zeit-Aufschluesselung: je Fall eine Dauer, je Sensor Summe und
# ANTEIL an der Fall-Arbeit. Sie ist MESSUNG, kein Urteil ueber einen Waechter — die
# Zahlen haengen an der Maschine und an dem, was sonst auf ihr laeuft; ein Schwellenwert
# darueber waere rot ohne Befund und gruen ohne Deckung (LH-QA-01).
#
# UEBER IHRE EIGENE VOLLSTAENDIGKEIT urteilt sie aber sehr wohl, und darum nennt sie
# ihren Nenner: Anteile ueber einer Teilmenge sind Anteile an etwas anderem als dem, was
# die Ueberschrift sagt. Weicht die Zahl der Faelle mit Dauer von der Zahl der
# Fall-Dateien ab, gibt es KEINE Bilanz, sondern einen Befund.
report_times() {
  local total="$1"
  local -a prerun_files
  # Dieselbe nullglob-Vorsicht wie in merge_report: ein leerer Glob ginge als Literal an
  # `cat` und risse unter `pipefail`/`set -e` den Bericht ab.
  shopt -s nullglob
  prerun_files=("$RUN_DIR"/prerun.times.*)
  shopt -u nullglob
  # Der Nenner sind die ZEILEN, ueber die gleich gerechnet wird — nicht die Zahl der
  # Statusdateien. Beides lief frueher auseinander: eine leere Datei zaehlte im Nenner mit
  # und fehlte in der Summe, worauf die Ueberschrift `n von total` behauptete, waehrend die
  # Bilanz darunter ueber weniger rechnete (s. status_line_valid).
  local rows n=0
  rows="$(collect_status "$total")"
  if [ -n "$rows" ]; then n="$(printf '%s\n' "$rows" | wc -l)"; fi
  if [ "$n" -ne "$total" ]; then
    report_fail "zeit-bilanz" "$n von $total Fall-Dateien tragen eine Dauer — eine Bilanz ueber einer Teilmenge nennt Anteile, die nicht gelten"
    return 0
  fi

  echo "mutate: Zeit je Sensor ueber $n von $total Fall-Dateien (Summe / Anteil / Mittel / laengster Fall, Sekunden):"
  printf '%s\n' "$rows" | awk -F'\t' '
    { n[$4]++; s[$4] += $5; g += $5; if ($5 + 0 > m[$4] + 0) { m[$4] = $5; mn[$4] = $2 } }
    END {
      for (k in n)
        printf "  %-12s n=%-4d summe=%9.1f anteil=%5.1f%% mittel=%6.2f max=%7.2f (%s)\n",
               k, n[k], s[k], (g > 0 ? 100 * s[k] / g : 0), s[k] / n[k], m[k], mn[k]
    }
  ' | LC_ALL=C sort
  if [ "${#prerun_files[@]}" -gt 0 ]; then
    echo "mutate: Gruen-Vorlaeufe (Worker, Modus, Sekunden) — der Preis der Aufteilung:"
    cat "${prerun_files[@]}" | LC_ALL=C sort | sed -e 's/^/  /'
  fi
  echo "mutate: Zeit je Fall, absteigend (alle $n):"
  printf '%s\n' "$rows" | LC_ALL=C sort -t"$(printf '\t')" -k5,5gr \
    | awk -F'\t' '{ printf "  %8.2f s  %-42s %s\n", $5, $2, $4 }'
  printf '%s\n' "$rows" | awk -F'\t' '
    { s += $5; if ($5 + 0 > m + 0) { m = $5; mn = $2 } }
    END { printf "mutate: untere Schranke jeder Parallelisierung = laengster Einzelfall: %.2f s (%s); Fall-Arbeit gesamt %.1f s\n", m, mn, s }
  '
}

# report_partial ist die Schlusszeile eines Teillaufs: <1> gewaehlte Faelle von <2> Faellen im
# Verzeichnis, Schluessel <3> des Pruefgegenstands (leer: nicht berechenbar) und die Namen der
# ok-Faelle aus den gueltigen Statuszeilen (collect_status). Sie steht auch bei einem
# Befund — `kein Beleg` ist die Aussage ueber den Lauf, nicht ueber sein Ergebnis.
report_partial() {
  local n="$1" all="$2" key="$3" ok
  ok="$(collect_status "$n" | awk -F'\t' '$3 == "OK" { printf "%s%s", (c++ ? " " : ""), $2 }')"
  echo "mutate: TEILLAUF $n von $all — kein Beleg (der Beleg-Slot bleibt unberuehrt)."
  report_key "$key"
  echo "mutate: ok-Faelle: ${ok:-keine}"
}

# report_key nennt den Pruefgegenstand-Schluessel <1> dieses Laufs (leer: nicht berechenbar) —
# die Zeile, an der ein Bericht zwei Laeufe als denselben Pruefgegenstand erkennt
# (harness/sensors/mutate.md, „Zwei Laeufe, eine Aussage"). Ein Teillauf ruft sie in
# report_partial, ein voller Lauf nach seinem Bericht, auch bei einem Befund; der
# Beleg-Uebersprung nennt den Schluessel in seiner eigenen Meldung.
report_key() {
  if [ -n "$1" ]; then
    echo "mutate: Pruefgegenstand $1"
  else
    echo "mutate: Pruefgegenstand nicht berechenbar (kein Schluessel)"
  fi
}

# Hauptteil gekapselt, damit test/mutate-driver.bats die Funktionen SOURCEN
# kann, ohne den ganzen Lauf auszuloesen. Ohne die Kapselung fuehrt jedes
# `source` den Gruen-Vorlauf und die Mutations-Schleife aus — mein erster
# Test-Entwurf tat genau das (Konstruktionsfehler im Test, nicht im Treiber).
main() {
  # LOCK gegen parallele Laeufe. Seine URSPRUENGLICHE Begruendung ist mit slice-047
  # entfallen: zwei Laeufe mutieren nicht mehr denselben Arbeitsbaum (jeder hat seine
  # eigene Kopie). Was bleibt, ist die geteilte RESSOURCE: beide Laeufe fahren dieselben
  # Rezept-Werkzeuge am Host; solange full-smoke im Fall-Satz ist, dieselben
  # Docker-Image-Tags (`ai-harness-init:test` …) und denselben Build-Cache, und die
  # tmp-Repos der E2E-Modi teilen denselben TMPDIR (smoke und full-smoke). Der Lock
  # bleibt also,
  # mit geaenderter Begruendung — nicht mehr Baum-Schutz, sondern Ressourcen-Serialisierung.
  # `mkdir` ist atomar, also ein portabler Mutex ohne flock. Er steht IN main(), nicht
  # im Top-Level: test/mutate-driver.bats sourct die Datei fuer ihre Funktionen, und ein
  # Lock beim Sourcen wuerde die Tests verschmutzen (von genau diesen Tests gefangen).
  mkdir -p "$(dirname "$LOCK")"
  if ! mkdir "$LOCK" 2>/dev/null; then
    echo "mutate: ABBRUCH — ein Lauf ist bereits aktiv ($LOCK)." >&2
    echo "  Zwei gleichzeitige Laeufe teilen sich Docker-Tags und Build-Cache." >&2
    echo "  Stale? Dann '$LOCK' entfernen." >&2
    exit 1
  fi
  HAVE_LOCK=1

  # Fail-closed auf die Worker-Zahl. Ohne diese Schranke liefe eine unsinnige Vorgabe
  # (leer, 0, Text) auf null Worker hinaus: die Warteschlange bliebe voll, kein Fall
  # liefe, und der Lauf faende seinen Befund erst in der Zusammenfuehrung — als
  # Vollstaendigkeits-Meldung statt als das, was er ist, ein Aufruf-Fehler.
  if ! require_positive_int "$JOBS"; then
    echo "mutate: ABBRUCH — MUTATE_JOBS ist keine Worker-Zahl >= 1 (gelesen: '${MUTATE_JOBS:-}')." >&2
    exit 1
  fi

  # Dieselbe fail-closed-Schranke fuer die ZEIT-Vorgabe, und sie ist noetiger als die oben:
  # eine unsinnige Worker-Zahl faellt sofort auf, eine unsinnige Zeitschranke schaltet
  # LAUTLOS die Zusage von DoD (1) ab. Gemessen ohne diese Pruefung: `MUTATE_STALL_SECONDS=abc`
  # ergab 15 Arithmetik-Fehler und NULL Zeitschranken-Befunde — der Lauf lief weiter, als
  # gaebe es keine Schranke. `=0` kehrte das Gegenteil hervor und roetete einen gruenen Lauf.
  if ! require_positive_int "$STALL_SECONDS"; then
    echo "mutate: ABBRUCH — MUTATE_STALL_SECONDS ist keine Sekundenzahl >= 1 (gelesen: '${MUTATE_STALL_SECONDS:-}')." >&2
    echo "  Eine Vorgabe unterhalb der laengsten legitimen Stille roetet einen gesunden Lauf;" >&2
    echo "  die Vorgabe des Treibers und ihre Herleitung stehen bei STALL_SECONDS." >&2
    exit 1
  fi

  # UMGEBUNGS-VORBEDINGUNG — wie in den Gates (`record-gates`, environment-check als
  # erster Check der Kante) traegt der Inventar-Check die Werkzeug-Zusage des Laufs
  # (LH-QA-02/LH-QA-03): der Treiber fährt host-native Rezepte, sein Gruen-Vorlauf und
  # sein Fall-Sensor-Lauf scheitern darum an fehlender oder abweichender Werkzeug-
  # Umgebung — und ein solcher Umgebungs-Befund ist von einem Test-Ausgang GETRENNT:
  # eigene Meldungsklasse und eigene Exit-Klasse (4), die Diagnose nennt
  # Werkzeug · Soll · Ist, und der Abbruch liegt vor Beleg-Lesung, Beleg-Entwertung
  # und Isolationskopie — kein Fall laeuft, der Beleg-Slot bleibt unberuehrt. Der
  # Beleg deckt Host-Werkzeuge ausdruecklich nicht (ADR-0035 Festlegung 4); der Check
  # steht darum VOR dem Beleg-Uebersprung. Der Modus ist das Gates-Rezept selbst —
  # der Host-Baum-Zug des Targets `environment-check`, nicht das Check-Skript
  # zweiteilig nachgebaut; die Diagnose-Zeilen traegt der echte Check.
  local umgebung_aus
  if ! umgebung_aus="$(cd "$REPO" && env -u MAKEFLAGS -u MAKELEVEL -u MFLAGS \
      make --no-print-directory environment-check 2>&1)"; then
    printf '%s\n' "$umgebung_aus" | sed 's/^/    | /' >&2
    echo "mutate: ABBRUCH — Umgebungs-Befund: die Werkzeuge dieses Hosts tragen ihr Inventar-Soll nicht; kein Fall laeuft." >&2
    echo "  Die Klasse ist von Test-Ausgaengen getrennt (Exit 4): die Diagnose nennt Werkzeug · Soll · Ist," >&2
    echo "  nicht einen Waechter; Beleg-Slot und Isolationskopie bleiben unberuehrt." >&2
    exit 4
  fi

  # DER CARRIER-VORABZUG an derselben Kante wie die Umgebungs-Vorbedingung: der Abbruch
  # (Exit 4) liegt vor Beleg-Lesung, Beleg-Entwertung und Isolationskopie — und vor dem
  # Basis-Vorlauf, dessen make-Zug die Carrier erst nach der Isolation faehrt.
  carrier_vorabzug

  # DER KONKURRENZ-FINGERPRINT je Lauf-Start, hinter den brechenden Vorabzuegen (Sensor:
  # test/mutate-driver.bats „driver: der Konkurrenz-Fingerprint sitzt hinter den
  # Vorabzuegen“): er fragt und markiert nur, er bricht nicht.
  konkurrenz_pruefen

  [ -d "$CASES_DIR" ] || { echo "mutate: $CASES_DIR fehlt" >&2; exit 1; }

  # TEILLAUF: `${MUTATE_CASES+x}` unterscheidet „gesetzt, aber leer" von „nicht gesetzt" —
  # ein leerer Wert ist eine Anfrage ohne Namen und bricht ab (select_cases), er faellt
  # nicht auf den vollen Lauf zurueck. Die Pruefung steht vor Beleg-Schluessel,
  # Sofort-Entwertung und jeder Isolationskopie: ein Abbruch hier beruehrt den Slot nicht.
  local partial="" selected=""
  if [ -n "${MUTATE_CASES+x}" ]; then
    partial=1
    selected="$(select_cases "$CASES_DIR" "$MUTATE_CASES")" || exit 1
  fi

  # BELEG STATT LAUF (ADR-0035): belief_key traegt den Schluessel des LAUFENDEN Baums
  # durch main() — fuer den Vergleich hier UND fuer finalize_belief am Ende. Berechnet
  # einmal, VOR jeder Isolations-Kopie, weil er den Baum-Zustand festhalten soll, den
  # dieser Lauf tatsaechlich prueft. UNGEDECKT: dass der Host-Baum zwischen dieser Zeile
  # und dem Schreiben des Belegs unveraendert bleibt, erzwingt hier NICHTS — die fuenfte
  # fail-closed-Bedingung (Sensor: test/mutate-driver.bats „driver: run_case meldet einen
  # HOST-Treffer und BRICHT AB") deckt nur die `# files:`-Zielpfade (`target_fingerprint`),
  # nicht die volle Schluessel-Bezugsmenge aus `isolation_key_files` — gemessen gegen
  # `sed -n 's/^# files: //p' test/mutations/*.sh | tr ' ' '\n' | sed '/^$/d' | LC_ALL=C sort -u | wc -l`
  # (Zahl der `# files:`-MUSTER, vor der Aufloesung durch resolve_file_spec — nicht die Zahl
  # der Pfade, auf die sie am Ende treffen) vs.
  # `bash -c "source harness/tools/mutate.sh 2>/dev/null||true; isolation_key_files | wc -l"`
  # (Schluessel-Menge); keine Erwartungswerte, beide Zahlen wandern mit dem Fall- bzw. Datei-Bestand.
  # Diese Luecke ist `BEO-025` (`docs/plan/planning/observations.md`), ihr Ausgang
  # ist geplant. Ein nicht berechenbarer Schluessel schaltet NUR den Uebersprung/den Beleg
  # fuer DIESEN Lauf ab, nicht den Lauf selbst — derselbe fail-closed-Vorrang wie bei den
  # Bedingungen 1-5.
  local belief_key=""
  if ! belief_key="$(isolation_key)"; then
    if [ -n "$partial" ]; then
      echo "mutate: Schluessel nicht berechenbar — der Teillauf nennt keinen Pruefgegenstand." >&2
    else
      echo "mutate: Schluessel nicht berechenbar — Beleg-Uebersprung fuer diesen Lauf deaktiviert." >&2
    fi
    belief_key=""
  elif [ -z "$partial" ] && [ -z "${MUTATE_FORCE:-}" ] && [ -f "$BELIEF" ] && [ "$(cat "$BELIEF" 2>/dev/null)" = "$belief_key" ]; then
    echo "mutate: Beleg fuer Pruefgegenstand $belief_key liegt vor (.harness/state/mutate-passed.key, $(date -r "$BELIEF" '+%Y-%m-%d %H:%M:%S')) — seit dem letzten vollstaendig gruenen Lauf unveraendert. Kein Fall-Lauf."
    echo "mutate: MUTATE_FORCE=1 erzwingt einen vollen Lauf; ungedeckt bleiben Docker-Cache-Zustand und Host-Werkzeuge (ADR-0035 Festlegung 4)."
    exit 0
  fi

  # VOLLAUF-SPERRE: ein Lauf ohne MUTATE_CASES und ohne MUTATE_FORCE bricht hier ab —
  # bevor Entwertung, Isolationskopie oder ein Fall laeuft. Der Beleg-Uebersprung geht
  # ihr VOR: ein gueltiger Beleg entlastet den Aufruf, bevor die Sperre fragt; hier
  # landen nur Laeufe, die wirklich fahren wuerden. Auswege: gezielter Teillauf
  # (MUTATE_CASES), Vollsweep als CI-Workflow (mutate.yml setzt MUTATE_CASES je Shard
  # im Step-Umfeld) und der lokale Vollauf mit MUTATE_FORCE=1 — die ausdrueckliche
  # Zustimmung, die die Beleg-Mechanik unveraendert laesst: nur ein voller Lauf
  # schreibt den Slot.
  # Sensor: test/mutate-driver.bats „driver: ohne MUTATE_CASES bricht der Lauf ab,
  # bevor kopiert wird" und „driver: ein gueltiger Beleg entlastet den Aufruf vor der
  # Vollauf-Sperre".
  if [ -z "${MUTATE_CASES+x}" ] && [ -z "${MUTATE_FORCE:-}" ]; then
    echo "mutate: ABBRUCH — ohne MUTATE_CASES faehrt hier kein Vollauf." >&2
    echo "  Gezielter Teillauf:           MUTATE_CASES='<fall> …' make mutate" >&2
    echo "  Vollsweep als CI-Workflow:    gh workflow run mutate.yml" >&2
    echo "  Lokaler Vollauf (Zustimmung): MUTATE_FORCE=1 make mutate" >&2
    exit 1
  fi

  # SOFORTIGE ENTWERTUNG (ADR-0035): ab hier laeuft ein ECHTER Versuch,
  # kein Uebersprung — und ab jetzt gilt der Beleg-Slot als WIDERLEGT, bis finalize_belief
  # ihn am Ende neu schreibt. Ohne dieses Loeschen HIER ueberlebt ein stehender Beleg jeden
  # der sechs `exit`-Pfade zwischen hier und `finalize_belief` (leeres Fall-Set, Fingerabdruck
  # nicht berechenbar, unbekannter `# verify:`-Modus, `require_isolated`, der GRUEN-VORLAUF —
  # das ist der Docker-Cache-Fall aus Festlegung 4 — und `on_signal`): jeder dieser Abbrueche
  # ist ein ROTER oder unvollstaendiger Versuch, und der naechste, unerzwungene Aufruf muss
  # ihn als solchen sehen, nicht den STEHENGEBLIEBENEN Beleg eines FRUEHEREN gruenen Laufs
  # erben. Es gibt nur EINEN Beleg-Slot (BELIEF) — nicht einen je Schluessel —, darum wird
  # hier in jedem VOLLEN Lauf geloescht, unabhaengig davon, ob belief_key berechenbar war oder
  # ob er zum aktuellen Baum passte: ein Beleg gilt erst wieder, wenn DIESER Lauf ihn neu verdient
  # hat. Ein Teillauf ist davon ausgenommen und loescht nie: seine Aussage reicht nicht bis zum
  # Slot (s. TEILLAUF im Kopf). Sensor: test/mutations/263 (bricht den Gruen-Vorlauf-Analogon-Fall
  # ab und verlangt, dass der naechste Aufruf wieder voll faehrt statt "unveraendert" zu melden).
  [ -n "$partial" ] || clear_belief

  # ISOLATION: den Baum EINMAL nach ausserhalb des Repos kopieren. Ab hier trifft
  # keine Mutation mehr den Host-Baum — parallele Gate-/Test-Laeufe in diesem Repo
  # sind unbedenklich, und ein Abbruch laesst nichts zurueck (slice-047).
  shopt -s nullglob
  cases=("$CASES_DIR"/*.sh)
  shopt -u nullglob
  if [ "${#cases[@]}" -eq 0 ]; then
    # Ein leeres Set waere ein gruener Lauf ohne jede Aussage — genau das stille
    # Gruen, gegen das der Sensor gerichtet ist. Steht VOR dem Fingerabdruck: der
    # scheitert ueber einem leeren Fall-Verzeichnis ohnehin, und dann meldete der Lauf
    # einen Rechen-Fehler statt der wahren Ursache.
    echo "mutate: keine Faelle in $CASES_DIR — ein leeres Set ist kein gruener Lauf" >&2
    exit 1
  fi
  # Der Filter wirkt auf die Fall-LISTE, nicht auf die Worker: was danach `total` heisst, ist
  # die Zahl der gewaehlten Faelle, und die Vollstaendigkeit (merge_report) misst gegen sie.
  # Die Reihenfolge bleibt die sortierte des Verzeichnisses, nicht die der Anfrage.
  local all_total="${#cases[@]}" cf
  if [ -n "$partial" ]; then
    local -a chosen=()
    for cf in "${cases[@]}"; do
      if grep -qxF "$(basename "$cf" .sh)" <<<"$selected"; then chosen+=("$cf"); fi
    done
    cases=("${chosen[@]}")
    echo "mutate: MUTATE_CASES waehlt ${#cases[@]} von $all_total Faellen — Teillauf."
  fi

  # SKIP-LESUNG (ADR-0116 Festlegung 4 — die geteilte Konsum-Lesung): ohne
  # MUTATE_FORCE liest die Fall-Auswahl je Fall die Deckung ueber
  # skip_fahrende (harness/tools/mutate-keys.sh konsum) — dieselbe Lesung, die der
  # Nacht-Vollsweep je Shard liest; keine zweite Deckungs-Implementierung. Ein
  # Fall skippt nur bei Stempel UND gedecktem je-Check-Key seiner `# verify:`-Klasse;
  # fehlt ein Teil, faehrt er; ein leerer Stempel-Bestand liest als „alles faehrt“
  # (Erstbestand-Uebergang, ADR-0116 Festlegung 5), nicht als Fehler.
  # MUTATE_FORCE=1 re-faerbt alles: der FORCE-Sinn erweitert sich um den Skip —
  # er bleibt die Zustimmung zum vollen Lauf und ueberschreibt zusaetzlich den
  # Skip, kein deckender Fall springt. Der Skip ist ein Lesen-Zug: er schreibt und
  # entzieht keinen Stempel und beruehrt den Beleg-Slot nicht.
  # Die SKIP-Meldung nennt Zahl der gesprungenen Faelle und, was der Lauf damit
  # NICHT misst: keine Rot-Fahrt am benannten Waechter — die Rot-Aussage steht im
  # Stempel-Bestand (ADR-0116 Festlegung 1), nicht in diesem Lauf.
  if [ -z "${MUTATE_FORCE:-}" ]; then
    local -a namen=() verbleib=() skip_liste=()
    local fahrend_f n frisch_seen
    for cf in "${cases[@]}"; do namen+=("$(basename "$cf" .sh)"); done
    frisch_seen=" "
    while IFS= read -r fahrend_f; do
      [ -n "$fahrend_f" ] || continue
      frisch_seen="$frisch_seen$fahrend_f "
    done < <(skip_fahrende "${namen[*]}" "$REPO")
    for n in "${namen[@]}"; do
      case "$frisch_seen" in
        *" $n "*)
          verbleib+=("$CASES_DIR/$n.sh")
          ;;
        *)
          skip_liste+=("$n")
          ;;
      esac
    done
    if [ "${#skip_liste[@]}" -gt 0 ]; then
      echo "mutate: SKIP ${#skip_liste[@]} von ${#namen[@]} — deckende je-Fall-Rot-Stempel (Stempel + gedeckter je-Check-Key, geteilte Konsum-Lesung): ${skip_liste[*]}"
      echo "  Die geskippeten Faelle misst dieser Lauf NICHT — keine Rot-Fahrt am benannten Waechter; die Rot-Aussage steht im Stempel-Bestand (.harness/state/mutate-rot-<fall>.key, ADR-0116), nicht in diesem Lauf."
    fi
    if [ "${#verbleib[@]}" -eq 0 ]; then
      echo "mutate: SKIP ${#skip_liste[@]} von ${#namen[@]} — alle genannten Faelle decken; kein Fall-Lauf."
      echo "  Die geskippeten Faelle misst dieser Lauf NICHT — keine Rot-Fahrt am benannten Waechter; die Rot-Aussage steht im Stempel-Bestand (.harness/state/mutate-rot-<fall>.key, ADR-0116), nicht in diesem Lauf."
      echo "mutate: MUTATE_FORCE=1 re-faerbt alles (auch deckende Faelle); die Deckungs-Lesung steht in harness/tools/mutate-keys.sh konsum (ADR-0116 Festlegung 4)."
      exit 0
    fi
    cases=("${verbleib[@]}")
  fi

  local host_after
  if ! HOST_BEFORE="$(target_fingerprint "$REPO" "$CASES_DIR")"; then
    echo "mutate: ABBRUCH — Fingerabdruck der Mutations-Ziele nicht berechenbar." >&2
    echo "  Ohne ihn liefe der Lauf ohne den Beleg, dass der Host-Baum unberuehrt bleibt." >&2
    exit 1
  fi
  ISO_ROOT="$(mktemp -d -p "${TMPDIR:-/tmp}")"
  RUN_DIR="$ISO_ROOT/run"
  mkdir -p "$RUN_DIR"
  # Deskriptor 3 ist die Fortschritts-Ausgabe des Laufs. Die Worker leiten stdout und
  # stderr je in eine eigene Datei um — der Bericht muss deterministisch bleiben —, ihre
  # Fortschrittszeile soll aber den Aufrufer erreichen und nicht die Datei. Er wird HIER
  # geoeffnet und nicht im Kopf der Datei: test/mutate-driver.bats sourct den Treiber,
  # und bats fuehrt auf Deskriptor 3 seine eigene Ausgabe.
  exec 3>&2

  # Die Fall-Nummer ist die Stelle des Falls in der SORTIERTEN Datei-Liste. Sie ist der
  # Schluessel, an dem der Bericht wieder in Fall-Reihenfolge kommt — und die Groesse,
  # gegen die die Vollstaendigkeit gemessen wird. 1-basiert, damit sie mit den
  # Zeilennummern der Warteschlange zusammenfaellt.
  local total="${#cases[@]}" i mode rank
  TOTAL="$total"
  CASE_NAMES=()
  CASE_MODES=()
  for ((i = 1; i <= total; i++)); do
    CASE_NAMES[i]="$(basename "${cases[$((i - 1))]}" .sh)"
  done

  # Modus je Fall, und die Zulassung EINMAL vorab statt erst beim Ziehen: ein vertippter
  # `# verify:`-Kopf soll den Lauf sofort anhalten, nicht nach zwanzig Minuten Arbeit.
  # Quelle der erlaubten Modi bleibt failure_form — keine zweite Liste (N-2).
  local used_modes=" "
  for ((i = 1; i <= total; i++)); do
    mode="$(case_mode "${cases[$((i - 1))]}")"
    if [ "$mode" != "-" ] && ! failure_form "$mode" >/dev/null; then
      echo "mutate: ABBRUCH — unbekannter '# verify: $mode' in test/mutations/." >&2
      echo "  Erlaubt ist, wofuer failure_form ein Fehlschlag-Muster kennt." >&2
      exit 1
    fi
    if ! grep -qF " $mode " <<<"$used_modes"; then used_modes="$used_modes$mode "; fi
    CASE_MODES[i]="$mode"
  done

  # Welche Modi duerfen NICHT nebeneinander laufen? Einmal je Lauf gemessen, bevor die
  # erste Kopie steht — die Antwort entscheidet, welche Faelle sich einen Docker-Tag
  # teilen duerfen, und eine falsche Antwort hier ist ein falsches Urteil dort.
  # Der Pseudo-Modus '-' hat keinen Sensor-Lauf und darum keine Spur.
  for mode in $used_modes; do
    [ "$mode" = "-" ] && continue
    if ! plan_self_contained "$mode"; then HEAVY_MODES="$HEAVY_MODES$mode "; fi
  done
  if [ -n "${HEAVY_MODES// /}" ]; then
    echo "mutate: serielle Spur fuer:${HEAVY_MODES% } — ihr Plan besteht nicht nur aus docker-Aufrufen, ihr Urteil ist damit nicht vollstaendig gelesen."
  fi

  # DIE DAEMON-VORBEDINGUNG IST ENTLASSEN: die Stufen der smoke- und full-smoke-Spur
  # fahren host-native — die Code-Gate-Rezepte der Sprach-Skelette rufen keinen
  # docker-Aufruf, der a-check-/docs-check-Anteil laeuft am Carrier (A_CHECK_CARRIER/
  # DCHECK_CARRIER, ADR-0109) · seit slice-sprach-gates-host-wege-v1, die
  # smoke-Entlassung vorangegangen. Traeger
  # der Entscheidung ist die Liste daemon_gebundene_modi: sie ist leer, der Fall-Arm
  # darunter ist inert, und der Mutations-Fall, der die Liste wieder fuellt, faerbt den
  # Daemon-Waechter der Fake-Belebung (test/mutate-driver.bats) rot.
  local daemon_gebundene_modi="" docker_ist="nicht erreichbar (docker info schlug fehl)"
  if [ -n "${daemon_gebundene_modi// /}" ]; then
    local daemons=" " mode_w
    for mode_w in $daemon_gebundene_modi; do
      case "$mode_w" in
        full-smoke) daemons="$daemons$mode_w " ;;
      esac
    done
    if ! command -v docker >/dev/null 2>&1; then
      docker_ist="fehlt am PATH"
    elif ! docker info >/dev/null 2>&1; then
      :
    else
      docker_ist=""
    fi
    if [ -n "$docker_ist" ]; then
      echo "mutate: ABBRUCH — Umgebungs-Befund: docker · Soll: erreichbarer Docker-Daemon · Ist: $docker_ist." >&2
      echo "  Die Fall-Modi:${daemons% } bootstrappen tmp-Repos an Docker-bundenen Stufen (Docker-Builds" >&2
      echo "  der Code-Gates des Mono-Repos); der Abbruch liegt vor der" >&2
      echo "  ersten Isolationskopie und ist der Umgebungs-Klasse zugeordnet (Exit 4), nicht einem Fall." >&2
      exit 4
    fi
  fi

  # Zwei Warteschlangen: die schwere laeuft in EINER Spur, die leichte leeren alle
  # Worker dynamisch. Der Rang steht beim Sortieren vorn und faellt danach weg; die
  # Schlange traegt Nummer, Modus und Fall-Datei.
  local heavy_lines="" light_lines="" line
  for ((i = 1; i <= total; i++)); do
    mode="${CASE_MODES[$i]}"
    rank="$(mode_rank "$mode")"
    line="$(printf '%s\t%s\t%s\t%s' "$rank" "$i" "$mode" "${cases[$((i - 1))]}")"
    if [ "$mode" != "-" ] && is_heavy_mode "$mode"; then
      heavy_lines="$heavy_lines$line"$'\n'
    else
      light_lines="$light_lines$line"$'\n'
    fi
  done
  printf '%s' "$heavy_lines" | LC_ALL=C sort | cut -f2- | queue_new heavy
  printf '%s' "$light_lines" | LC_ALL=C sort | cut -f2- | queue_new light

  # Je Worker eine eigene Kopie. prepare_isolation ist dieselbe Mechanik wie zuvor, nur
  # JOBS-mal gerufen; require_isolated haelt fuer jede einzelne; kopie_carrier legt je
  # Kopie die Carrier-Ablage nach (isolation_kopien).
  isolation_kopien

  # DER BASIS-ZUG EINMAL JE LAUF. `make test-bats` und `make test-go` ganz — dieselbe
  # Form, wie sie heute der Go-Hochzug vor dem Fork traegt, generalisiert auf beide
  # Stufen (ADR-0120 Festlegung 1) — einmal an der ersten Isolationskopie, keine
  # Mutation. Der Beweis gilt ueber dem Basis-Baum, aus dem alle Kopien isolieren; je
  # Fall traegt der Fall-Zug seinen Vorlauf am benannten Waechter (Festlegung 2). Ein
  # ROTER Basis-Baum bricht hier laut ab, bevor irgendein Fall faehrt — dieselbe
  # fail-closed-Richtung, die der faule je-Worker-Vorlauf fuer die Faelle ohne
  # Narrow-Target traegt (MR-017).
  # Uebersprungen, wenn kein Fall eine der beiden Stufen faehrt: dann gibt es keinen
  # Basis-Zug und keinen Fall-Zug ueber sie. Der Faecher folgt JEDEM vorkommenden Token —
  # ein `case` wuerde einem Mix aus Einzeltokens nur den zuerst passenden Zweig zuweisen
  # und die zweite Stufe still fallen lassen. Der Modus `test` traegt beide Stufen, jeder
  # Einzelmodus seine. Ein Modus ohne Test-Stufe (smoke, full-smoke, ci-lint, shell-lint,
  # der Pseudo-Modus '-') traegt keinen Basis-Zug; ein Token, fuer das failure_form kein
  # Fehlschlag-Muster kennt, bricht ab — dieselbe Zulassung, die die Mode-Pruefung oben
  # je Fall treibt, hier am Faecher.
  local warm_seen="" mode_b stufe
  local -a basis_zuege=() basis_stufen=()
  local basis_seen=" "
  for mode_b in $used_modes; do
    case "$mode_b" in
      test)      basis_stufen=(test-bats test-go) ;;
      test-bats) basis_stufen=(test-bats) ;;
      test-go)   basis_stufen=(test-go) ;;
      -)         basis_stufen=() ;;
      *)
        if ! failure_form "$mode_b" >/dev/null; then
          echo "mutate: ABBRUCH — Basis-Zug: unbekannter Modus '$mode_b' in test/mutations/." >&2
          echo "  Erlaubt ist, wofuer failure_form ein Fehlschlag-Muster kennt." >&2
          exit 1
        fi
        basis_stufen=() ;;
    esac
    for stufe in "${basis_stufen[@]}"; do
      if ! grep -qF " $stufe " <<<"$basis_seen"; then
        basis_zuege+=("$stufe")
        basis_seen="$basis_seen$stufe "
      fi
    done
  done
  if [ "${#basis_zuege[@]}" -gt 0 ]; then
    WORK="$ISO_ROOT/w1/repo"
    require_isolated || exit 1
    echo "mutate: Basis-Zug einmal vor dem Fork (Kopie 1) — ${basis_zuege[*]}, keine Mutation; ein roter Baum bricht hier, bevor ein Fall faehrt."
    green_prerun "${basis_zuege[@]}" || exit 1
    warm_seen="${basis_zuege[*]}"
  fi

  echo "mutate: $total Faelle auf $JOBS Worker, dynamisch aus einer gemeinsamen Warteschlange."
  local -a pids=()
  for ((j = 1; j <= JOBS; j++)); do
    # Worker 1 leert ERST die schwere Spur (sie ist die untere Schranke des Laufs) und
    # geht dann in die leichte. Alle uebrigen fahren nur die leichte.
    if [ "$j" -eq 1 ]; then
      spawn_worker "$j" "$warm_seen" heavy light
    else
      spawn_worker "$j" "" light
    fi
    pids+=("$!")
    WORKER_PIDS+=("$!")
  done

  # EIN WORKER, DER STIRBT, MACHT DEN LAUF ROT — hier faellt es auf. Die Marker-Datei
  # unterscheidet dabei, WAS gemessen ist: liegt sie, hat der Worker seinen eigenen Rumpf
  # zu Ende gefuehrt und seinen Status selbst gemeldet (sein Protokoll sagt, warum);
  # fehlt sie, ist er unterwegs ausgestiegen. Warum, misst der Treiber nicht — und
  # behauptet es darum auch nicht.
  collect_workers "${pids[@]}"

  # Die Ausgabe, die ein Worker AUSSERHALB eines Falls geschrieben hat (Vorlauf-Abbruch,
  # Mutex-Zeitueberschreitung), in Worker-Reihenfolge — sie erklaert die Befunde oben.
  for ((j = 1; j <= JOBS; j++)); do
    if [ -s "$RUN_DIR/worker.$j.log" ]; then
      echo "mutate: --- Worker $j ---" >&2
      sed -e 's/^/    | /' "$RUN_DIR/worker.$j.log" >&2
    fi
  done

  # Die Flagge steht VOR dem ersten Bericht-Kommando, nicht nach dem letzten: ein Signal
  # INNERHALB des Berichtsfensters soll den Bericht nicht ein zweites Mal starten.
  BERICHT_BEGONNEN=1
  merge_report "$total"

  # FUENFTE Bedingung, fail-closed: die Mutations-Ziele im Host-Baum sind nach dem Lauf
  # byte-gleich. Sie faengt ein LIEGENGEBLIEBENES Residuum. Den symmetrischen Rueckfall
  # (Sed und Restore beide gegen $REPO) faengt NICHT sie, sondern die Pruefung mitten im
  # Lauf in run_case — dort ist der Host im Moment der Messung mutiert (Review F-2).
  if ! host_after="$(target_fingerprint "$REPO" "$CASES_DIR")"; then
    report_fail "host-baum" "Fingerabdruck nach dem Lauf nicht berechenbar — Ziel-Datei entfernt?"
    host_after=""
  fi
  if [ "$HOST_BEFORE" != "$host_after" ]; then
    report_fail "host-baum" "eine Mutations-Zieldatei im HOST-Baum hat sich geaendert — entweder greift die Isolation nicht, oder es wurde parallel editiert"
  fi

  report_times "$total"
  echo "mutate: $pass_count ok, $fail_count Befund(e)"
  if [ -n "$partial" ]; then
    report_partial "$total" "$all_total" "$belief_key"
  else
    report_key "$belief_key"
    finalize_belief "$belief_key"
  fi
  [ "$fail_count" -eq 0 ]
}

# Nur bei DIREKTEM Aufruf laufen, nicht beim Sourcen.
if [ "${BASH_SOURCE[0]}" = "$0" ]; then
  if [ "${1:-}" = "--greift" ]; then
    greift_main "$CASES_DIR" "$REPO"
  elif [ "${1:-}" = "--stamp-records" ]; then
    stamp_records_main "$@"
  elif [ "${1:-}" = "--stamp-keys" ]; then
    stamp_keys_main "$@"
  else
    main "$@"
  fi
fi
