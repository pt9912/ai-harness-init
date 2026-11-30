#!/usr/bin/env bash
# mutate-keys — Satzerzeuger der je-Fall-Rot-Stempel-Schluessel (ADR-0116
# Festlegungen 1, 2 und 5, Plan slice-mutate-rot-stempel-v1 §3; Form
# harness/tools/gates-keys.sh und harness/tools/full-smoke-varianten.sh, hier
# je Fall statt je Check/je Variante). EINE Definition je Fall-Menge, vier Moden:
#   menge <fall>     — die Dateien der `# files:`-Anlage des Falls samt der
#                      Fall-Datei selbst (die Selbst-Bindung: ein Fall-Edit dreht
#                      den eigenen Hash, ADR-0116 Festlegung 2 — die Tafel ist
#                      die Fall-Anlage selbst, es gibt keine zweite), ./-frei,
#                      C-sortiert; `<fall>` loest ueber die zugelassenen
#                      Kennungs-Formen von MR-059 (volle Kennung, Slug hinter dem
#                      Anker-Praefix, reine Nummer), die Fundliste steht in der
#                      Meldung
#   hash <fall>      — der Inhalt-Hash der Fall-Menge, 64 Hex: die Zeilenform des
#                      Satzerzeugers (je Datei eine sha256sum-Zeile ueber der
#                      C-sortierten Menge, der Hash ueber dem Zeilenblock —
#                      dieselbe Zeilform wie schluessel_form in gates-keys.sh)
#   alle             — je Fall eine Zeile `<stamm> <hash>` (die Form des Modus
#                      `alle` in full-smoke-varianten.sh); ein Fall, dessen Anlage
#                      bricht, bricht den Modus (fail-closed, MR-017)
#   konsum <faelle>  — die je-Fall-Deckung, EINE Lesung fuer beide Aufrufer:
#                      der Nacht-Vollsweep (mutate.yml, je Shard seine Zuteilung,
#                      ADR-0116 Festlegung 4) und die Fall-Auswahl des Treibers
#                      (harness/tools/mutate.sh, skip_fahrende — der Skip ruft
#                      dieselbe Lesung ab statt eine zweite zu bauen). `<faelle>`
#                      ist leerzeichengetrennt: die Zuteilung des Shards
#                      (steps.shard des Workflows, Form
#                      `mutate-auswahl.sh shard`) oder die Fall-Namen der
#                      MUTATE_CASES-Anfrage; je Fall ein Skip nur, wenn
#                      Stempel-Form UND je-Check-Key der Pruef-Klasse decken —
#                      und der Fall traegt seinen eigenen `# verify:`-Modus;
#                      Ausgabe: die fahrenden Faelle, je Zeile ein Stamm. LEER
#                      heisst: keiner der genannten Faelle faehrt. Fail-closed
#                      (MR-017): Stempel fehlt, unformal (Zeilen-Form und
#                      Selbst-Bindung je Zeile, ein Feld mehr als einmal), fremd,
#                      der Pruefgegenstand driftet oder der Satzerzeuger bricht,
#                      der je-Check-Key der Klasse fehlt oder driftet — je Fall
#                      FAHREN. Eine unloesbare Eingabe-Kennung ist nicht
#                      entscheidbar und faehrt ebenso, laut auf stderr; der
#                      Treiber selbst bricht an ihr (select_cases), nichts wird
#                      still verkleinert.
# Hermetisch: `--wurzel <dir>` loest die Wurzel auf, wenn kein git faehrt
# (gepinntes bats-Image, Fixture); ohne `--wurzel` gilt das git-Toplevel. Die
# Walk-Form ist die von gates-keys.sh (getrackt + untracked, ignore-standard;
# hermetisch `find` statt git), die Zeilen-Form der Hashes dieselbe.
#
# FAIL-CLOSED ANLAGENLESUNG: `# files:` ist Pflicht — ein Fall ohne lesbares
# `# files:`, ein mehrfacher Anlagen-Kopf, ein Anlagen-Eintrag, der gegen die
# Wurzel nicht genau eine reale Datei loest, bricht mit Meldung (MR-017-Form;
# der Treiber report_fail an denselben Grenzen — eine Lesart, keine zweite).
# `# verify:` liest wie in mutate.sh (run_case): die Zeile, sonst leer — ein
# Fall ohne eigenen Modus traegt `waechter narrow_sensor`, eine zweite
# `# verify:`-Zeile bricht.
#
# MENGE_AUSSCHLUESS ist die eine Ausnahme-Definition, die je Mengen-Lesung gilt
# (ADR-0111 Festlegung 1-Form, ueberommen): die Record-Ablage ./.harness/stamp/**
# (der Record-Konsum rotiert keinen Key), die Key-Ablage ./.harness/state/**
# (ein Stempel deckt sich nicht selbst) und die Lauf-Arbeitsablage ./.tmp/**
# (kein Artefakt). Waechst diese Liste, ist DAS der sichtbare Ort; jeder
# weitere Eintrag traegt seine Begruendung am Eintrag.
#
# WAECHTER-STUFE — je `# verify:`-Modus der je-Check-Key der Kante (ADR-0116
# Festlegung 4; die je-Check-Key-Form traegt ADR-0111 Festlegung 2, die
# Frisch-Rechnung des Schluessels liest gates-keys.sh `key <check>`):
#   test, test-go, test-bats — der `test`-Key (die grobe Bindung: ein Drift in
#           einem Teil faehrt die verifizierten Faelle alle wieder, nie weniger)
#   ci-lint  — der `ci-lint`-Key
#   shell-lint — der `shell-lint`-Key
#   full-smoke — der je-Variante-Satz, gelesen wie
#           full-smoke-skip.sh --entscheide entscheidet (ADR-0113 Festlegung 3)
# Jeder andere Modus (heute `smoke`) traegt keinen baum-abgeleiteten Schluessel
# seiner Klasse — ein Fall dieser Klasse faehrt immer. Dieselbe Fahr-Pflicht
# traegt `narrow_sensor`: was keinen Schluessel traegt, skippt nichts.
set -euo pipefail

# die je-Check-Key-Frisch-Rechnung je Klasse — je Konsum-Aufruf einmal gerechnet
# (der Walk der Kante laeuft einmal je Klasse, nicht je Fall)
declare -A KLASSEN_FRISCH=()

# die Anlagen-Ausschluss-Klassen, siehe Kopf
menge_ausschluss() {
  case "./$1" in
    './.harness/stamp/'* | './.harness/state/'* | './.tmp/'*) return 0 ;;
  esac
  return 1
}

ist_hashform() {
  [[ "$1" =~ ^[0-9a-f]{64}$ ]]
}

# kennung_benennen — Form stamp_records_kennung_benennen (mutate.sh, MR-059):
# die Fundliste steht in der Meldung; die Kennungs-Erkennung ist an beiden
# Stellen einzeln zu halten, jede Fassungs-Aenderung von MR-059 beruehrt beide.
kennung_benennen() {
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
    echo "mutate-keys: ABBRUCH — Fall-Kennung '$kennung' loest gegen test/mutations/ nicht auf: kein Treffer (unbekannt)" >&2
    return 1
  fi
  if [ "${#treffer[@]}" -gt 1 ]; then
    echo "mutate-keys: ABBRUCH — Fall-Kennung '$kennung' ist mehrdeutig (${treffer[*]})" >&2
    return 1
  fi
  printf '%s\n' "${treffer[0]}"
}

# frage_lesen <fall-datei> <kopf> — das Lesen eines Anlagen-Kopfs in der Form
# des Treibers (harness/tools/mutate.sh run_case): genau ein Treffer oder leer.
frage_lesen() {
  local datei="$1" kopf="$2" n
  n="$(grep -c "^# $kopf: " "$datei" || true)"
  if [ "$n" -gt 1 ]; then
    echo "mutate-keys: ABBRUCH — mehrfacher '# $kopf:'-Kopf in $datei" >&2
    return 1
  fi
  sed -n "s/^# $kopf: //p" "$datei"
}

# resolve_genau_eine <angabe> <stamm> — die Aufloesung einer '# files:'-Angabe in
# der Form des Treibers (harness/tools/mutate.sh resolve_file_spec): genau eine
# reale Datei, Glob-Wildcarden zugelassen (compgen -G liest sie ueber '/' hinweg);
# jede andere Aufloesung bricht mit Meldung — dieselbe Lesart, keine zweite.
resolve_genau_eine() {
  local angabe="$1" stamm="$2" matches n
  matches="$(cd "$WURZEL" 2>/dev/null && compgen -G "$angabe" 2>/dev/null)" || {
    echo "mutate-keys: ABBRUCH — '# files: $angabe' ($stamm) loest gegen die Wurzel nicht auf" >&2
    return 1
  }
  n="$(printf '%s\n' "$matches" | sed '/^$/d' | wc -l)"
  if [ "$n" -ne 1 ]; then
    echo "mutate-keys: ABBRUCH — '# files: $angabe' ($stamm) loest gegen die Wurzel auf genau $n Dateien auf" >&2
    return 1
  fi
  printf '%s' "$matches"
}

# menge_fall <fall-kennung> — loest die Kennung, liest die Anlage und setzt die
# Globals FALL_STAMM, WAECHTER (empty liest als narrow_sensor) und MENGE (die
# Fall-Datei selbst immer, die `# files:`-Eintraege der Anlage, C-sortiert, die
# Ausschluss-Klassen heraus — siehe Kopf):
menge_fall() {
  local stamm zeile p
  stamm="$(kennung_benennen "$1" "$WURZEL/test/mutations")" || return 1
  FALL_STAMM="$stamm"
  if ! zeile="$(frage_lesen "$WURZEL/test/mutations/$stamm.sh" files)"; then
    return 1
  fi
  if [ -z "$zeile" ]; then
    echo "mutate-keys: ABBRUCH — die Anlage von $stamm traegt kein '# files:'" >&2
    return 1
  fi
  if ! WAECHTER="$(frage_lesen "$WURZEL/test/mutations/$stamm.sh" verify)"; then
    return 1
  fi
  [ -n "$WAECHTER" ] || WAECHTER='narrow_sensor'
  MENGE=()
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    if ! p="$(resolve_genau_eine "$p" "$stamm")"; then
      return 1
    fi
    menge_ausschluss "$p" && continue
    MENGE+=("$p")
  done < <({
    printf '%s\n' "test/mutations/$stamm.sh"
    printf '%s\n' "$zeile" | tr ' ' '\n' | sed '/^$/d'
  } | LC_ALL=C sort -u)
  if [ "${#MENGE[@]}" -eq 0 ]; then
    echo "mutate-keys: ABBRUCH — die Fall-Menge von $stamm ist leer" >&2
    return 1
  fi
  return 0
}

# hash_aus_menge — die Zeilenform ueber der aktuellen MENGE (je Datei eine
# sha256sum-Zeile, dieselbe Lesung wie schluessel_form in gates-keys.sh).
hash_aus_menge() {
  local f
  for f in "${MENGE[@]}"; do
    if [ -L "$f" ]; then
      printf 'LINK %s -> %s\n' "$f" "$(readlink -- "$f")"
    else
      sha256sum -- "$f"
    fi
  done
}

# zeilen_hash — der Hash ueber dem Zeilenblock auf stdin (die Lesung wie
# `printf '%s\n' "$form" | sha256sum` in gates-keys.sh).
zeilen_hash() {
  sha256sum | awk '{print $1}'
}

# klasse_check — die WAECHTER-STUFE-Zuordnung, siehe Kopf; ein Modus ohne
# Klasse ist in dieser Lesung die `smoke`-Form (kein Skip, der Fall faehrt).
klasse_check() {
  case "$1" in
    test | test-go | test-bats) printf '%s' 'test' ;;
    ci-lint) printf '%s' 'ci-lint' ;;
    shell-lint) printf '%s' 'shell-lint' ;;
    full-smoke) printf '%s' 'full-smoke' ;;
    *) return 1 ;;
  esac
}

# initialisiere_klassen — die zwei Klassen-Skripte der Wurzel; fehlt eines, liest
# jede Klasse als fahrend (fail-closed, MR-017).
initialisiere_klassen() {
  SATZERZEUGER_KEYS="$WURZEL/harness/tools/gates-keys.sh"
  SCHLIESSUNGS_GRIFF="$WURZEL/harness/tools/full-smoke-skip.sh"
  if [ -f "$SATZERZEUGER_KEYS" ] && [ -f "$SCHLIESSUNGS_GRIFF" ]; then
    KLASSEN_LEHRE=0
  else
    echo 'mutate-keys: konsum — der Satzerzeuger der je-Check-Keys oder der je-Variante-Griff fehlt in der Wurzel; jede Klasse faehrt (fail-closed, MR-017)' >&2
    KLASSEN_LEHRE=1
  fi
}

# klasse_frisch <klasse> — die je-Check-Key-Bindung (Festlegung 4): der
# committete Key der Klasse deckt den Baum nach der Frisch-Rechnung, full-smoke
# ueber den je-Variante-Griff. Jede Grenze liest als "faehrt".
klasse_frisch() {
  local klasse="$1" frisch stempel
  [ "$KLASSEN_LEHRE" -eq 0 ] || return 1
  case "$klasse" in
    full-smoke)
      bash "$SCHLIESSUNGS_GRIFF" --entscheide "$WURZEL" >/dev/null 2>&1
      ;;
    *)
      if [ -n "${KLASSEN_FRISCH[$klasse]+x}" ]; then
        frisch="${KLASSEN_FRISCH[$klasse]}"
      else
        frisch="$(bash "$SATZERZEUGER_KEYS" --wurzel "$WURZEL" key "$klasse")" || return 1
        KLASSEN_FRISCH[$klasse]="$frisch"
      fi
      stempel="$WURZEL/.harness/state/gates-passed-$klasse.key"
      [ -f "$stempel" ] || return 1
      [ "$(cat "$stempel")" = "$frisch" ] || return 1
      ;;
  esac
}

hash_wert() {
  menge_fall "$1" >/dev/null 2>&1 || return 1
  hash_aus_menge | zeilen_hash
}

# stempel_deckt <klasse> — die Stempel-Form (drei Zeilen: fall, waechter,
# pruefgegenstand, je genau einmal, kein anderes Feld; die Selbst-Bindung je
# Zeile, ADR-0116 Festlegung 1) und darueber die Frisch-Rechnung gegen die
# Fall-Menge plus die Pruef-Klasse. Jede Grenze liest als "faehrt".
stempel_deckt() {
  local stempel="$WURZEL/.harness/state/mutate-rot-$FALL_STAMM.key" zeile feld frisch
  local f_name="" f_waechter="" f_hash=""
  [ -f "$stempel" ] || return 1
  while IFS= read -r zeile || [ -n "$zeile" ]; do
    [ -n "$zeile" ] || continue
    feld="${zeile%% *}"
    case "$feld" in
      fall)
        [ -z "$f_name" ] || return 1
        f_name="${zeile#* }"
        [ -n "$f_name" ] || return 1
        ;;
      waechter)
        [ -z "$f_waechter" ] || return 1
        f_waechter="${zeile#* }"
        [ -n "$f_waechter" ] || return 1
        ;;
      pruefgegenstand)
        [ -z "$f_hash" ] || return 1
        f_hash="${zeile#* }"
        [ -n "$f_hash" ] || return 1
        ;;
      *) return 1 ;;
    esac
  done <"$stempel"
  [ "$f_name" = "$FALL_STAMM" ] || return 1
  [ "$f_waechter" = "$WAECHTER" ] || return 1
  ist_hashform "$f_hash" || return 1
  frisch="$(hash_wert "$FALL_STAMM")" || return 1
  [ "$f_hash" = "$frisch" ] || return 1
  klasse_frisch "$1" || return 1
  return 0
}

# konsum_modus <faelle> — siehe Kopf: die fahrenden Faelle zeilenweise.
konsum_modus() {
  local liste="${1:-}" name stamm klasse
  local -a wanted=() ausgabe=()
  IFS=$' \t\n' read -r -d '' -a wanted <<<"$liste" || true
  declare -A gesehene=()
  initialisiere_klassen
  for name in "${wanted[@]}"; do
    [ -n "$name" ] || continue
    case "${gesehene[$name]+x}" in x) continue ;; esac
    gesehene[$name]=1
    if ! stamm="$(kennung_benennen "$name" "$WURZEL/test/mutations")"; then
      ausgabe+=("$name")
      continue
    fi
    if menge_fall "$stamm" >/dev/null &&
       [ "$WAECHTER" != "narrow_sensor" ] &&
       klasse="$(klasse_check "$WAECHTER")" &&
       stempel_deckt "$klasse"; then
      :
    else
      # Stempel form oder Pruef-Klasse decken nicht, der Fall traegt
      # narrow_sensor oder der Satzerzeuger bricht — alles liest als "faehrt"
      # (Festlegung 4, MR-017); die Bruchs-Meldung des Satzerzeugers liest der
      # Schritt mit.
      ausgabe+=("$stamm")
    fi
  done
  for stamm in "${ausgabe[@]}"; do
    printf '%s\n' "$stamm"
  done
  return 0
}

# Haupt — die Wurzel loesen, den Modus fahren.
WURZEL=""
MODES=()
while [ "$#" -gt 0 ]; do
  case "$1" in
    --wurzel)
      if [ "$#" -lt 2 ]; then
        printf 'mutate-keys: --wurzel braucht einen Pfad\n' >&2
        exit 2
      fi
      WURZEL="$2"
      shift 2
      ;;
    --wurzel=*)
      WURZEL="${1#--wurzel=}"
      shift
      ;;
    *)
      MODES+=("$1")
      shift
      ;;
  esac
done
if [ "${#MODES[@]}" -eq 0 ]; then
  printf 'mutate-keys: Modus fehlt (menge <fall> | hash <fall> | alle | konsum <faelle>)\n' >&2
  exit 2
fi
if [ -z "$WURZEL" ]; then
  if WURZEL="$(git rev-parse --show-toplevel 2>/dev/null)"; then :; else WURZEL="$PWD"; fi
fi
WURZEL="$(cd "$WURZEL" && pwd)"
cd "$WURZEL"

mode="${MODES[0]}"
shift_array=("${MODES[@]:1}")

case "$mode" in
  menge)
    if [ "${#shift_array[@]}" -ne 1 ]; then
      printf 'mutate-keys: menge braucht genau eine Fall-Kennung\n' >&2
      exit 2
    fi
    menge_fall "${shift_array[0]}" || exit 1
    for f in "${MENGE[@]}"; do
      printf '%s\n' "$f"
    done
    ;;
  hash)
    if [ "${#shift_array[@]}" -ne 1 ]; then
      printf 'mutate-keys: hash braucht genau eine Fall-Kennung\n' >&2
      exit 2
    fi
    menge_fall "${shift_array[0]}" || exit 1
    hash_aus_menge | zeilen_hash
    ;;
  alle)
    if [ "${#shift_array[@]}" -ne 0 ]; then
      printf 'mutate-keys: alle nimmt keine Argumente\n' >&2
      exit 2
    fi
    for f in "$WURZEL/test/mutations"/*.sh; do
      [ -e "$f" ] || continue
      stamm="$(basename "$f" .sh)"
      hash_val="$(hash_wert "$stamm")" || {
        echo "mutate-keys: ABBRUCH — die Anlage von $stamm bricht; alle ist fail-closed (MR-017)" >&2
        exit 1
      }
      printf '%s %s\n' "$stamm" "$hash_val"
    done
    ;;
  konsum)
    if [ "${#shift_array[@]}" -gt 1 ]; then
      printf 'mutate-keys: konsum nimmt hoechstens die Fall-Liste\n' >&2
      exit 2
    fi
    konsum_modus "${shift_array[0]:-}"
    ;;
  *)
    printf 'mutate-keys: unbekannter Modus: %s\n' "$mode" >&2
    exit 2
    ;;
esac
