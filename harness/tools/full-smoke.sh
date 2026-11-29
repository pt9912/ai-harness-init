#!/usr/bin/env bash
# full-smoke.sh — Voll-E2E-Smoke (slice-024, LH-FA-01 Happy-Path + LH-QA-01).
#
# Bootstrap in ein tmp-Repo, dann dort `make gates` — der EINE Einstiegspunkt, den
# ein Adopter faehrt. Das ist der Beweis, den welle-01 aufschob und welle-02
# weitergab: ein frisch gebootstrapptes Zielrepo faehrt `make gates` out-of-the-box
# gruen, ohne Nacharbeit.
#
# Abgrenzung zum Tier-2 `make smoke` (slice-002): jener prueft die Bootstrap-SCHRITTE
# einzeln (Templates emittiert, docs-check-Config valide + 0 Befunde, Go-Gates
# getrennt via `-f d-check.mk` bzw. `lint build test`). DIESER faehrt den
# ZUSAMMENGEFUEHRTEN `make -j gates` (slice-034: das Aggregator-Makefile bindet die
# Gate-Fragmente harness/mk/*.mk ein — baseline/doc-gate/enforce + go —, die Checks
# akkumulieren in GATE_CHECKS und record-gates stempelt zuletzt via Ordnungskante)
# — die Sicht des echten Nutzers, die `make smoke` bewusst NICHT nimmt.
#
# Eingang docker-los (Traeger aus `host-bin`, ADR-0109) + die doc-only/go-Stufen am
# d-check-Carrier (wenn er vorliegt). DIE VORLAUF-WAECHTER-/DOKU-ZAHN-STUFEN ueber den
# EMITTIERTEN d-check.mk-Zielen (`make -f d-check.mk doc-commits`/`doc-immutable` und
# die docs-check-Zaehne) sind es nicht mehr: die Rezept-Auswahl des emittierten
# Fragments ($(DCHECK_RUN)) faehrt den Carrier — jede Stufe unten haengt der env
# DCHECK_CARRIER an ihre Rezept-fuehrenden make-Aufrufe — und der docker-Lauf bleibt
# Rueffall am opt-in Weg. Am daemon-losen Host ist der hexslice-Trakt getragen: die
# Bootstraps (a-check --print-mk) und die Arch-Gate-Zaehne fahren am a-check-Carrier
# (A_CHECK_CARRIER, make acheck-fetch). Die verbleibenden Abbruch-Punkte sind die
# Docker-Builds der Code-Gates des Mono-Repos (Sprach- und Modul-Gates; die
# Inventar-Ableitung der Emission liefert je Sprach-Skelett nil) und das
# tool-generierte a-check.mk des Modul-Roots.
# DIE ARCHIV-LESEPROBE (`archiv_gueltig`) ist es
# nicht mehr: sie liest am Host durch das Traeger-Unterkommando `archive-lesen` (Traeger
# aus `make host-bin`) — das Inventar traegt kein `unzip`, und der docker-Lauf der
# Leseprobe ist entfallen.
# DAVON GETRENNT die carrier-gebundenen Zuege: die weiter
# `make gates`-Laeufe des Mono-Repos (cpp/kotlin/java/python/csharp- und repo.mk-Stufen)
# brauchen fuer den emittierten docs-check-host (fail-closed ohne Ablage) den CARRIER,
# nicht den Daemon — mit Host-Carrier sind ihre Doku-Anteile docker-oesbar; die
# Docker-Builds ihrer Code-Gates bleiben am opt-in Weg. Ggf. Netz-Pull -> NICHT in
# `make gates` (offline-schlank, LH-QA-01);
# gehoert an DoD-Verify/CI/Wellen-Closure. Logik in harness/tools/ (shell-lint deckt sie).
set -euo pipefail

HIER="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# psed_i — portables `sed -i`: BSD-sed (macOS) verlangt nach `-i` zwingend eine eigene
# Backup-Extension als naechstes Token (auch leer) und verschluckt sonst das naechste
# Argument dafuer — ein blosses `sed -i SCRIPT FILE` (Extension = FILE, FILE fehlt als
# Ziel) oder `sed -i -E SCRIPT FILE` (Extension = "-E", -E greift nicht) scheitert dort
# mit "extra characters"/"\1 not defined in the RE", auf GNU-sed nicht. Kein -i: Ausgabe
# in eine temporaere Datei, dann in die Zieldatei GESCHRIEBEN statt ueber sie verschoben
# — `mktemp` legt die temporaere Datei mit 0600 an, und `mv` traegt diesen Modus auf das
# Ziel; ein `d-check`-Container liest als Nicht-Root, und ein derart auf 0600 gefallenes
# Ziel wird dort unlesbar (secured erst auf einem Host, der Bind-Mount-Rechte real
# durchsetzt — lokal unter Docker Desktop/Colima maskiert, real unter nativem Linux-CI).
# `cat >` in die bestehende Zieldatei behaelt deren Inode und damit ihren Modus.
# Aufruf wie `sed -i`: optionale Flags, dann SCRIPT, dann FILE als letztes Argument.
psed_i() {
	local tmp ziel
	tmp="$(mktemp -p "${TMPDIR:-/tmp}")"
	ziel="${!#}"
	sed "$@" >"$tmp"
	cat "$tmp" >"$ziel"
	rm -f "$tmp"
}

# arch_gate_belegt — der Beleg des Arch-Gate-Laufs im Recipe-Echo eines gates-Zugs,
# je Emit-Form (ADR-0109): die Docker-Mount-Form (`-v "<pfad>":/src:ro`, Rueckfall
# am Pin, opt-in Weg) ODER die Träger-Fassung der Rezept-Auswahl der emittierten
# a-check.mk (`"<…>/a-check" "<pfad>"` bei gesetztem A_CHECK_CARRIER); Anker der
# zweiten Form ist der Modul-Pfad (`apps/<modul>"`) in derselben Zeile wie der
# Lauf des a-check-Binary. Nur die modul-scoped Fragment-Formen (arch-<modul>.mk)
# traegen beide Formen; das tool-generierte a-check.mk am Modul-Root bleibt bei
# seiner $(DOCKER)-Rezept-Form, sein Wächter misst nur die Docker-Form.
arch_gate_belegt() {
	local out="$1" modul="$2"
	grep -qE "(${modul}\":/src:ro|/a-check\" \"[^\"]*${modul}\")" <<<"$out"
}

# MAKE_JFLAGS — die parallelen Gate-Laeufe puffern ihre Ausgabe je Target
# (--output-sync=target/-Otarget), sonst zerhackt ein langer Docker-Build (z. B. der
# apt-Lauf des C++-Bildes) die Recipe-Echo-Zeilen ANDERER paralleler Targets, und der
# Marker-Grep der jeweiligen Stufe faende seine Zeile nicht mehr. -Otarget ist ein
# GNU-Make-4.0-Feature; macOS liefert mit den Xcode Command Line Tools GNU Make 3.81
# aus (GPLv2-Einfrierung) und lehnt das Flag als unbekannte Kurzoptionen ab (-O, -a, …).
# Ohne Output-Sync bleibt der Lauf FUNKTIONAL unveraendert (semantik-neutral laut
# Ursprungs-Kommentar) — nur die Ausgabe kann interleaven, was auf einem 3.81-Host in
# Kauf genommen wird, statt den ganzen Zahn dort abzubrechen.
MAKE_JFLAGS=(-j)
if make --version 2>/dev/null | head -1 | grep -qE 'GNU Make ([4-9]|[0-9]{2,})\.'; then
	MAKE_JFLAGS=(-j -Otarget)
fi

# Der E2E-Skip-Griff (ADR-0111 Festlegung 2, ADR-0113 Festlegung 3): die Umgebung
# FULL_SMOKE_SKIP_KONSULT, gesetzt nur vom push-auf-main-Job der CI; am Host bleibt
# sie ungesetzt und der Lauf faehrt voll — er ist der Schreiber der sieben Stempel
# (ADR-0113 Festlegung 4). Der Konsum liest die sieben committeten Stempel-Dateien
# je gegen die frisch gerechnete Vorlagen-Menge des Satzerzeugers (kein zweiter
# Massstab, LH-QA-02); SKIP nur bei voller Deckung aller sieben (ADR-0113
# Festlegung 3); jeder Zweifel faellt auf den vollen Lauf zurueck (fail-closed,
# MR-017).
if [ "${FULL_SMOKE_SKIP_KONSULT:-}" = "1" ]; then
	if bash "$HIER/full-smoke-skip.sh" --entscheide; then
		exit 0
	fi
fi

# einordnen sagt fuer einen fehlgeschlagenen Abschnitt, welcher der zwei Ausgaenge
# vorliegt: eine ausgehende Anfrage nach einem gepinnten Artefakt blieb unbeantwortet
# (LEITUNG) oder der gepruefte Baum ist rot (BAUM). Der Aufruf steht NEBEN der
# FEHLER-Zeile des Abschnitts, nicht an ihrer Stelle: jene nennt den
# Pruefgegenstand, diese die Herkunft des Rots. Der Exit-Code aendert sich durch die
# Einordnung nicht.
#
# ABDECKUNG — ein KRITERIUM statt einer Aufzaehlung: eingeordnet ist jeder Abschnitt,
# der ein Bild anfordern kann. Das ist die Eigenschaft, um die es geht; eine Liste von
# Fundstellen veraltet mit der naechsten eingefuegten Stufe, das Kriterium nicht.
#
# Die Menge, ueber der es gilt, ist mechanisch abgegrenzt — ein Abschnitt fuehrt seinen
# eigenen Exit-Code:
#   (A) grep -cE '\|\| [a-z_0-9]+=\$\?$' harness/tools/full-smoke.sh
# Fuenf Formen darin fordern KEIN Bild an, und zwar nachpruefbar: der Trockenlauf (make -n
# fuehrt kein Rezept aus), make span-clean (sein Rezept im Ziel ist rm -rf plus echo), der
# Hook-Wrapper (ein Shell-Skript, das das Host-Binaer startet und docker nicht nennt) und
# make e2e-abdeckung (sein Rezept im Ziel ist bash + coreutils ueber dem Quelltext eines
# Skripts; es nennt docker nicht) und make help (sein Rezept ist ein grep ueber den
# Makefiles des Ziels, es nennt docker ebenso wenig):
#   (B) … | grep -cE ' -n |span-clean|bash "\$wrapper"| e2e-abdeckung | help 2>&1'
# Der Rest teilt sich in make-Stufen und Aufrufe des Werkzeugs:
#   (C) … | grep -c 'tmpbin/ai-harness-init'
# JEDE make-Stufe dieser Restmenge traegt eine Einordnung, dazu die zwei Werkzeug-Aufrufe,
# die als erste ein noch nicht lokal liegendes Bild anfordern (d-check beim ersten
# Bootstrap, a-check beim ersten --arch-Modul). Die Probe auf das Kriterium ist eine
# Gleichung und kein Nachzaehlen:
#   A - B - C  ==  grep -cE '^[[:space:]]*einordnen "' harness/tools/full-smoke.sh  -  2
#
# NICHT eingeordnet sind die uebrigen Werkzeug-Aufrufe. Sie koennen nur dieselben zwei
# Bilder anfordern — das Werkzeug hat genau einen Docker-Aufrufpunkt (printMK in
# internal/emit/emit.go, geteilt von d-check und a-check) —, und die liegen nach den zwei
# Erstbezuegen lokal. Sie laufen unter set -e und brechen ohne eigene Meldung ab.
#
# Die Muster, ihre Messung und ihre Grenzen stehen im Kopf des gerufenen Skripts.
einordnen() {
	bash "$HIER/full-smoke-ausgang.sh" "$1" <<<"$2" >&2
}

# archiv_gueltig <zip> <Eintrag>... — das Archiv ist LESBAR und fuehrt jeden genannten
# Eintrag. Gelesen wird am Host durch das Traeger-Unterkommando `archive-lesen` (der
# Traeger aus `make host-bin`, tmpbin): es oeffnet das Zip, liest jeden Eintrag bis zum
# Ende (der CRC-Vergleich liegt am Ende des Lesens) und haelt jeden genannten Eintrag in
# der Namensliste. Die Funktion ist die Leseprobe des E2E, unabhaengig von der
# Rueckleseprobe des Traegers (archive-welle, pruefeArchiv): sie liest die Datei, die der
# Lauf hinterlassen hat, ohne Vergleich gegen Quellen — die Quellen koennen schon zum Stub
# gekuerzt sein.
# NICHT geprueft: dass die Bytes einer Quelle gleichen — das haelt allein die Probe des
# Traegers an ihrem Schreibzeitpunkt; und dass die Datei nach dem Lauf lesbar BLEIBT. Der
# Lauf braucht kein Bild und kein `unzip` (das traegt das Inventar am Host nicht) — der
# docker-Lauf der Leseprobe ist entfallen, kein Rueffall haelt ihn.
# Rueckgabe 0 gueltig, 1 mit dem Grund auf stdout.
archiv_gueltig() {
	local zip="$1" out
	shift
	if [ ! -f "$zip" ]; then
		echo "$zip liegt nicht"
		return 1
	fi
	if ! out="$("$tmpbin/ai-harness-init" archive-lesen "$zip" "$@" 2>&1)"; then
		echo "$zip besteht die Leseprobe nicht (archive-lesen): $(tr -s '[:space:]' ' ' <<<"$out")"
		return 1
	fi
	return 0
}

# e2e_abdeckung <Kennungen> <Kurzbeschreibung> <Anker> — DIE DEKLARATION EINER STUFE.
#
# WOZU: Diese Funktion gibt der Beziehung ANFORDERUNG -> STUFE einen ORT. Der Aufruf steht
# IN der Stufe, die er deklariert, und der Anker ist ein woertlicher Ausschnitt aus einer
# Zeile DIESER Stufe. Die drei Argumente sind in docs/user/e2e-abdeckung.md die drei
# Spalten je Zeile; erzeugt wird die Tabelle von `make e2e-abdeckung`.
#
# DIE STUFEN-MENGE ist ein KRITERIUM und keine Aufzaehlung: eine Zeile
# `echo "full-smoke: … ..."` eroeffnet eine Stufe, ihre Region reicht bis zur naechsten
# solchen. Beide Seiten — dieser Aufruf und der Erzeuger — lesen dasselbe Muster aus
# DIESER Datei. Es steht an zwei Stellen, weil der Aufruf zur LAUFZEIT keine zweite Datei
# aufruft und der Erzeuger keinen E2E faehrt; wer es aendert, aendert beide.
#
# WAS DER AUFRUF SELBST PRUEFT: dass sein Anker in der Region SEINER Stufe noch
# woertlich vorkommt — auf einer ANDEREN Zeile als der des Aufrufs selbst, denn der Anker
# steht ja in seinem dritten Argument. Seine eigene Zeilennummer liefert
# BASH_LINENO[0]: genau die Angabe, die wandert, wenn jemand die Stufe umbaut. Loest der
# Anker dort nicht mehr auf, endet der Aufruf LAUT, statt eine Deklaration
# weiterzufuehren, deren Ort es nicht mehr gibt. Der Lauf nennt fuer jede Stufe
# Kennungen, Region und aufgeloesten Ort.
#
# WAS ER NICHT PRUEFT: ob die genannte Anforderung noch ZU der Stufe gehoert. Der Anker
# kann aufloesen, waehrend die Stufe ihre Aussage aendert — die Zuordnung bleibt ein
# Urteil, das der Review haelt. Und die beiden Luecken-Richtungen (Deklaration ohne
# Stufe, Stufe ohne Deklaration) prueft der Erzeuger ueber dem TEXT des Skripts: nur er
# sieht auch eine Stufe, die gar keinen Aufruf mehr fuehrt.
#
# Rot-Gegenbeispiele: test/e2e-abdeckung.bats faehrt beide Richtungen ueber Kopien,
# test/mutations/362-e2e-stufe-ohne-deklaration.sh nimmt einer Stufe ihre Deklaration.
e2e_abdeckung() {
	local kennungen="$1" kurz="$2" anker="$3"
	local quelle="$HIER/full-smoke.sh"
	local stufen ruf start ende ort
	ruf="${BASH_LINENO[0]}"
	stufen="$(grep -nE '^echo "full-smoke: .* \.\.\."$' "$quelle" || true)"
	if [ -z "$stufen" ]; then
		echo "full-smoke: FEHLER — Deklaration ohne Stufe: $quelle fuehrt keine Stufen-Kopfzeile — der Aufruf steht damit ueber keiner Stufe, die er deklarieren koennte (Zeile $ruf)." >&2
		exit 1
	fi
	start="$(awk -F: -v z="$ruf" '$1 < z { s = $1 } END { print s }' <<<"$stufen")"
	ende="$(awk -F: -v z="$ruf" '$1 > z { print $1; exit }' <<<"$stufen")"
	if [ -z "$start" ]; then
		echo "full-smoke: FEHLER — Deklaration ohne Stufe: der Aufruf in Zeile $ruf steht VOR der ersten Stufen-Kopfzeile; die erste liegt in Zeile $(sed -n '1p' <<<"$stufen" | cut -d: -f1)." >&2
		exit 1
	fi
	[ -n "$ende" ] || ende="$(wc -l <"$quelle")"
	# Die Deklarations-Zeilen sind von der Anker-Suche AUSGENOMMEN: der Anker steht
	# wortwoertlich im dritten Argument des Aufrufs. Die Ausnahme ist der Grund, warum
	# der aufgeloeste Ort auf eine Zeile der STUFE zeigt und nicht auf die Deklaration,
	# und warum die Pruefung an einem gebrochenen Anker nicht still vorbeilaeuft.
	ort="$(awk -v s="$start" -v e="$ende" -v a="$anker" -v rufmuster='^[[:space:]]*e2e_abdeckung "' \
		'NR >= s && NR <= e && $0 !~ rufmuster && index($0, a) { print NR; exit }' "$quelle")"
	if [ -z "$ort" ]; then
		echo "full-smoke: FEHLER — Deklaration ohne Stufe: der Anker loest in der Region dieser Stufe nicht auf ($quelle:$start-$ende, Anker: [$anker]). Beide Seiten lesen denselben Anker; make e2e-abdeckung endet hier ebenso mit Exit 1." >&2
		exit 1
	fi
	echo "full-smoke: Abdeckung der Stufe ab Zeile $start: $kennungen — $kurz (Anker aufgeloest in $quelle:$ort)."
}

GO_VERSION="${GO_VERSION:-1.27.4}"
tmpbin="$(mktemp -d -p "${TMPDIR:-/tmp}")"
# Elternverzeichnis der Klone des Ziels tmprepo: der zwei, die der Vorlauf-Waechter-Abschnitt
# derselben Quelle anlegt (flach und vollstaendig), und des unaktivierten Klons der Stufe
# "Aktivierung im Klon". chmod 755 aus demselben Grund wie beim tmprepo-Root
# unten: das d-check-Modul mountet sie read-only in einen Nicht-Root-Container.
tmpklon="$(mktemp -d -p "${TMPDIR:-/tmp}")"
tmprepo="$(mktemp -d -p "${TMPDIR:-/tmp}")"
git init -q "$tmprepo"
tmprepo_doc="$(mktemp -d -p "${TMPDIR:-/tmp}")"
git init -q "$tmprepo_doc"
tmprepo_hex="$(mktemp -d -p "${TMPDIR:-/tmp}")"
git init -q "$tmprepo_hex"
tmprepo_cpphex="$(mktemp -d -p "${TMPDIR:-/tmp}")"
tmprepo_kthexroot="$(mktemp -d -p "${TMPDIR:-/tmp}")"
git init -q "$tmprepo_kthexroot"
git init -q "$tmprepo_cpphex"
tmprepo_traeger="$(mktemp -d -p "${TMPDIR:-/tmp}")"
tmprepo_mixed="$(mktemp -d -p "${TMPDIR:-/tmp}")"
git init -q "$tmprepo_mixed"
# EIGENES ZIEL FUER DIE SELBSTPRUEFUNG, weil sie einen KLON ihres Ziels faehrt und darin
# dessen Gate-Kette: gelesen wird damit der committete Stand, nicht das Arbeitsverzeichnis.
# Die uebrigen Ziele tragen absichtlich committete Smoke-Artefakte, deren Drift ein
# Abschnitt hier als Zusage FUEHRT (der Lifecycle-Abschnitt laesst eine ADR nach der
# Repo-Politik des Fragments unberuehrt, mitsamt ihrem Verweis auf den bewegten Slice);
# ihr Klon waere darum nie gruen, und das Rot kaeme aus dem Fixture statt aus dem
# Pruefgegenstand.
tmprepo_selbst="$(mktemp -d -p "${TMPDIR:-/tmp}")"
# Elternverzeichnis der frischen Ziele des Kennungs-Form-Abschnitts (kennungs_form_im_ziel);
# d-check mountet jedes Ziel read-only in einen Nicht-Root-Container, darum 0755.
tmprepo_kf="$(mktemp -d -p "${TMPDIR:-/tmp}")"
chmod 755 "$tmprepo_kf"
# Elternverzeichnis der drei frischen Ziele der Stufe "Handbuch-Baum"; d-check
# mountet jedes Ziel read-only in einen Nicht-Root-Container, darum 0755.
tmprepo_baum="$(mktemp -d -p "${TMPDIR:-/tmp}")"
chmod 755 "$tmprepo_baum"
git init -q "$tmprepo_selbst"
cleanup() { rm -rf "$tmpbin" "$tmpklon" "$tmprepo" "$tmprepo_doc" "$tmprepo_hex" "$tmprepo_cpphex" "$tmprepo_kthexroot" "$tmprepo_selbst" "$tmprepo_traeger" "$tmprepo_mixed" "$tmprepo_kf" "$tmprepo_baum"; }
trap cleanup EXIT
# Aus demselben Grund wie bei den uebrigen Zielen: der Klon dieses Ziels wird von
# d-check read-only gemountet, und der Container laeuft als Nicht-Root.
chmod 755 "$tmprepo_selbst"
chmod 755 "$tmpklon"
chmod 755 "$tmprepo_doc"
# Auch das gemischte Root-Ziel (unscoped-Ziele) wird beim Bootstrap von d-check
# read-only gemountet — dieselbe 0755-Pflicht.
chmod 755 "$tmprepo_mixed"
# Das Root-Modul-Ziel (slice-046) wird von a-check als read-only Mount gelesen — wie die
# anderen Ziele braucht es 0755 (ein echtes Adopter-Repo hat das).
chmod 755 "$tmprepo_hex"
# Auch das cpp-Root-Ziel (slice-054) wird von a-check read-only gemountet.
chmod 755 "$tmprepo_cpphex"
# Ebenso das Kotlin-Root-Ziel: a-check und d-check mounten es read-only.
chmod 755 "$tmprepo_kthexroot"
# mktemp -d liefert 0700; der d-check-Container laeuft als Nicht-Root und kann den
# 0700-Mount nicht traversieren. Ein echtes Adopter-Git-Repo hat 0755.
chmod 755 "$tmprepo"

# DAS ZIEL SAGT, WAS SEIN MITGELIEFERTER BAUM IST — UND WAS ER NICHT VERSPRICHT.
#
# Drei Aussagen in der emittierten harness/conventions.md: der Baum ist Kurs-Inhalt und
# seine `make`-Namen sind Beispiele; er altert still und der Freshness-Audit ist eine
# Handlung dieses Repos, kein Sensor; und je Regelblock steht genau einer von drei
# Traeger-Werten.
#
# VIER ACHSEN, und die dritte ist die, die nur HIER laeuft: der NENNER der Inventur wird
# im ZIEL gelesen (ls .harness/baseline/*/regelwerk/*.md), nicht in diesem Repo. Nur so
# faellt der Fall auf, in dem das Ziel einen anderen Baum bekommt als dieses Repo fuehrt —
# die hermetische Haelfte (test/baum-inventur.bats) misst gegen den vendored Baum HIER.
#
# Die vierte haelt die Gegenrichtung zur Eigenschafts-Aussage: der Block nennt keinen
# `make`-Namen, den das Ziel nicht fuehrt. Dass die Aussage eine EIGENSCHAFT nennt statt
# einer Namensliste, faerbt kein Kommando rot — das ist ein Urteil beim Schreiben.
#
# Aufgerufen fuer BEIDE Bootstrap-Varianten: der Baum kommt in jeder mit, und ein Marker
# an nur einer Variante liesse die zweite still durchfallen.
baum_aussagen_im_ziel() {
	local repo="$1" label="$2"
	local datei="$repo/harness/conventions.md"
	local marke fehlend="" block regelwerk="" ziel d f n=0

	if [ ! -f "$datei" ]; then
		echo "full-smoke: FEHLER — $label: harness/conventions.md fehlt im Ziel — die drei Aussagen ueber den mitgelieferten Baum haetten keinen Ort." >&2
		exit 1
	fi
	for marke in "### Was der mitgelieferte Baum ist — und was er nicht verspricht" \
	             "### Der mitgelieferte Baum altert still" \
	             "### Welche Regelblöcke des Baums hier einen Träger haben"; do
		grep -qxF -- "$marke" "$datei" || fehlend="$fehlend [$marke]"
	done
	if [ -n "$fehlend" ]; then
		echo "full-smoke: FEHLER — $label: die emittierte harness/conventions.md traegt die Aussage(n) nicht:$fehlend" >&2
		exit 1
	fi

	# Der Block reicht von seiner ersten Marke bis zur naechsten `## `-Ueberschrift.
	block="$(awk '/^### Was der mitgelieferte Baum ist/{f=1} f&&/^## /{exit} f' "$datei")"

	for d in "$repo"/.harness/baseline/*/regelwerk; do
		if [ -d "$d" ]; then
			regelwerk="$d"
			break
		fi
	done
	if [ -z "$regelwerk" ]; then
		echo "full-smoke: FEHLER — $label: das Ziel fuehrt kein .harness/baseline/*/regelwerk — der Nenner der Inventur ist leer." >&2
		exit 1
	fi
	fehlend=""
	for f in "$regelwerk"/*.md; do
		n=$((n + 1))
		grep -qF -- "\`$(basename "$f")\`" <<<"$block" || fehlend="$fehlend [$(basename "$f")]"
	done
	if [ "$n" -eq 0 ]; then
		echo "full-smoke: FEHLER — $label: kein Regelblock unter $regelwerk (leerer Pruefbereich)." >&2
		exit 1
	fi
	if [ -n "$fehlend" ]; then
		echo "full-smoke: FEHLER — $label: Regelbloecke des ZIEL-Baums ohne Inventur-Zeile:$fehlend — das Ziel bekam einen anderen Baum, als die Inventur fuehrt." >&2
		exit 1
	fi

	fehlend=""
	while read -r ziel; do
		[ -n "$ziel" ] || continue
		make -n -C "$repo" "$ziel" >/dev/null 2>&1 || fehlend="$fehlend [$ziel]"
	done < <(grep -oE 'make [a-z][a-z0-9-]*' <<<"$block" | sed 's/^make //' | sort -u)
	if [ -n "$fehlend" ]; then
		echo "full-smoke: FEHLER — $label: der Block nennt make-Ziel(e), die das Ziel nicht fuehrt:$fehlend (LH-QA-01)." >&2
		exit 1
	fi

	echo "full-smoke: Baum-Aussagen im Ziel ($label): drei Aussagen stehen, die Inventur deckt $n Regelbloecke des ZIEL-Baums, und jedes genannte make-Ziel existiert dort."
}

# DIE ROLLEN-TYPEN LIEGEN IM ZIEL (LH-FA-10 / ADR-0022 Festlegung 3). Sechs Dateien
# unter .claude/agents/, je eine kanonische Rolle, und jede fuehrt ihren Rollen-Namen im
# Frontmatter — dieser Name ist der Vertrag zur Rollen-Achse: die Erfassung besetzt sie
# nur bei einer der sechs, jeder andere Wert ergibt ein leeres Feld.
#
# WOZU DIESE PRUEFUNG NEBEN DEM `make gates` DES ZIELS: jener Lauf scannt die Typ-Dateien
# mit (die emittierte .d-check.yml faehrt links/anchors ueber roots: ["."]) und faellt
# ueber einem toten relativen Verweis darin. Ueber einem LEEREN .claude/agents/ faellt er
# nicht — er bliebe gruen und pruefte nichts. Erst die Anwesenheit macht sein Gruen zur
# Aussage ueber die Typ-Dateien.
#
# KEINE EIGENE NAMENSLISTE: die erwarteten Rollen kommen aus der QUELLE dieses Repos
# (internal/emit/templates/agents/*.md), nicht aus einem hier gepflegten Literal. Ein
# Uebertragungsfehler, der eine Rolle auf dem Weg zum Ziel verliert, faellt damit auf —
# die Quelle fuehrt sie weiterhin, das Ziel nicht mehr. Ein leerer Fund unter der Quelle
# selbst (falscher Pfad, verschobenes Verzeichnis) ist ein eigener Fehler und kein
# stilles Durchlaufen ueber null Rollen.
#
# Aufgerufen fuer BEIDE Bootstrap-Varianten: die Rollen-Sequenz ist sprach-agnostisch,
# und ein Zahn in nur einer Variante belegte das nicht.
rollen_typen_im_ziel() {
	local repo="$1" label="$2" quelle role f n=0
	quelle="$HIER/../../internal/emit/templates/agents"
	shopt -s nullglob
	for f in "$quelle"/*.md; do
		role="$(basename "$f" .md)"
		n=$((n + 1))
		f="$repo/.claude/agents/$role.md"
		if [ ! -f "$f" ]; then
			echo "full-smoke: FEHLER — Rollen-Typ fehlt ($label): .claude/agents/$role.md" >&2
			exit 1
		fi
		if ! grep -qxF "name: $role" "$f"; then
			echo "full-smoke: FEHLER — Rollen-Typ ($label) ohne 'name: $role' im Frontmatter — die Rollen-Achse bliebe leer" >&2
			exit 1
		fi
	done
	shopt -u nullglob
	if [ "$n" -eq 0 ]; then
		echo "full-smoke: FEHLER — keine Rollen-Typ-Quellen unter $quelle gefunden (leerer Pruefbereich)" >&2
		exit 1
	fi
	echo "full-smoke: Rollen-Typen im Ziel ($label): $n kanonische Typen unter .claude/agents/, je mit ihrem Namen im Kopf."
}

# DIE DREI QUELLEN-POINTER STEHEN IM ZIEL (slice-rules-pointer-emission-v1 · MR-035 /
# LH-FA-01). Je ein Symlink unter .claude/rules/ auf die kanonischen Quellen des Ziel-
# Baums (AGENTS.md, harness/README.md) und auf den Regelwerk-Index der vendored
# Baseline — der Agent-Kontext des Ziels liest beim Sitzungsstart seine eigenen Quellen.
#
# WOZU DIESE PRUEFUNG NEBEN DEM `make gates` DES ZIELS: die drei Pointer sind Eintraege
# ohne durchsuchbaren Inhalt — der Doku-Scan des Ziels liest nicht-regulaere Eintraege
# nicht (Lesestelle internal/archive/scan.go, lies()) und bliebe ueber einem fehlenden
# Pointer gruen. Erst die Anwesenheit macht den Gate-Lauf zur Aussage ueber den
# Kontext-Baum.
#
# GEMESSEN IST EXISTENZ UND AUFLOESUNG je Pointer. Nicht gemessen ist die
# Sitzungsstart-Ladung der Werkzeugschicht — die liegt ausserhalb dieses Baums; und
# Bestands-Behandlung (Reparatur des Tag-Pointers, Unberuehrtheit eines regular file)
# misst der Go-Waechter unter internal/emit/rules_test.go am Emit, nicht dieser Lauf.
#
# Der Tag im Baseline-Zielpfad wird aus der Baseline GELESEN, die der Bootstrap
# abgelegt hat, und genau die einen Anker verlangt: die Form lautet
# .harness/baseline/<tag>/regelwerk/README.md. Es muss genau EINE Regelwerk-Ablage
# stehen — ueber einer mehrdeutigen Menge waere der Pruefbereich nicht hermetisch.
quellen_pointer_im_ziel() {
	local repo="$1" label="$2" name ziel steht regelwerk tag
	regelwerk="$(ls -d "$repo"/.harness/baseline/*/regelwerk 2>/dev/null)"
	if [ "$(printf '%s\n' "$regelwerk" | grep -c .)" -ne 1 ]; then
		echo "full-smoke: FEHLER — $label: genau EINE .harness/baseline/*/regelwerk-Ablage wird verlangt, gefunden $(printf '%s\n' "$regelwerk" | grep -c . | tr -d ' ')." >&2
		exit 1
	fi
	tag="$(basename "$(dirname "$regelwerk")")"
	for name in AGENTS.md harness-README.md regelwerk-README.md; do
		case "$name" in
			AGENTS.md) ziel="../../AGENTS.md" ;;
			harness-README.md) ziel="../../harness/README.md" ;;
			regelwerk-README.md) ziel="../../.harness/baseline/$tag/regelwerk/README.md" ;;
		esac
		if [ ! -L "$repo/.claude/rules/$name" ]; then
			echo "full-smoke: FEHLER — $label: unter .claude/rules/ fehlt $name oder ist kein Symlink." >&2
			exit 1
		fi
		steht="$(readlink "$repo/.claude/rules/$name")"
		if [ "$steht" != "$ziel" ]; then
			echo "full-smoke: FEHLER — $label: .claude/rules/$name loest auf [$steht], erwartet [$ziel]." >&2
			exit 1
		fi
	done
	echo "full-smoke: Quellen-Pointer im Ziel ($label): drei Symlinks unter .claude/rules/, je auf ihre Quelle aufgelöst (AGENTS, harness/README, Regelwerk-Index der Baseline $tag)."
}

# slice-098 (LH-FA-13 / ADR-0022 Festlegung 7 und 5(a)): DIE FELDLISTE LIEGT IM GEPRUEFTEN
# DOKU-BEREICH DES ZIELS UND FUEHRT IHRE GRENZEN STEHEND.
#
# Zwei Gegenstaende in einer Datei, und der zweite ist kein Anhang: die Tabelle sagt, WAS
# erfasst wird; die drei Saetze sagen, wie wenig darueber zugesagt ist. Sie gelten auch
# dann, wenn niemand eine Auswertung ruft — deshalb stehen sie im Dokument und nicht nur
# in deren Ausgabe.
#
# VOR dem Gate-Lauf aufgerufen, aus demselben Grund wie bei den Rollen-Typen: ueber einer
# FEHLENDEN Datei bliebe das `make gates` des Ziels gruen und pruefte nichts. Erst die
# Anwesenheit macht sein Gruen zur Aussage ueber dieses Dokument.
FELDLISTE_REL="harness/erfassung-feldliste.md"
feldliste_im_ziel() {
	local repo="$1" label="$2"
	local doc="$repo/$FELDLISTE_REL"
	if [ ! -f "$doc" ]; then
		echo "full-smoke: FEHLER — $label: die Feldliste liegt nicht im GEPRUEFTEN Doku-Bereich des Ziels (erwartet $FELDLISTE_REL). Dort liest das Doku-Gate des Ziels sie; unter .harness/** nimmt die emittierte .d-check.yml sie aus (slice-098)." >&2
		exit 1
	fi
	# Der Backtick steht in einer VARIABLEN: in einfachen Anfuehrungszeichen liest der
	# Shell-Lint ihn als beabsichtigte Kommando-Substitution, in doppelten waere er eine.
	# Die Umformulierung ist der Weg, den AGENTS.md §3.2 laesst — eine Inline-Suppression
	# nicht.
	local bt zeilen
	bt='`'
	zeilen="$(grep -cE "^[|] ${bt}[a-z0-9_]+${bt} [|] (Pflicht|Optional) [|]" "$doc" || true)"
	if [ "$zeilen" -lt 1 ]; then
		echo "full-smoke: FEHLER — $label: die Feldliste traegt keine einzige Feld-Zeile — eine Ueberschrift ohne Liste sagt nicht, was erfasst wird (slice-098)." >&2
		exit 1
	fi
	# Leerraum-normalisiert vergleichen: WO das Dokument umbricht, ist gleichgueltig; WAS
	# es sagt, nicht. Ohne die Normalisierung braeche jeder Zeilenumbruch mitten in einem
	# Satz den Vergleich, und der Waechter haenge an der Textbreite statt an der Aussage.
	local flach fehlend="" satz
	flach="$(tr -s '[:space:]' ' ' <"$doc")"
	for satz in "Über die Aufrufform des Agenten-Werkzeugs führt diese Ebene keinen Wächter" \
	            "Die Verbrauchs-Zähler kommen aus der Mechanik des Agenten-Werkzeugs nicht" \
	            "Über den Schutz des Bestands ist wenig zugesagt"; do
		grep -qF -- "$satz" <<<"$flach" || fehlend="$fehlend [$satz]"
	done
	if [ -n "$fehlend" ]; then
		echo "full-smoke: FEHLER — $label: die Feldliste fuehrt eine Grenze nicht, die kein Sensor haelt:$fehlend (slice-098)." >&2
		exit 1
	fi
	echo "full-smoke: Feldliste im Ziel ($label): $FELDLISTE_REL mit $zeilen Feld-Zeilen und den drei stehenden Grenz-Saetzen."
}

# slice-098, die inhaltliche Haelfte: WAS DER TRAEGER SCHREIBT, STEHT AUCH IN DER LISTE.
# Gemessen wird gegen eine ECHTE Span-Zeile aus dem Ziel, nicht gegen eine zweite Liste im
# Skript — jedes Feld, das die Zeile fuehrt, braucht seine Tabellen-Zeile. Ein Feld, das
# erfasst wird und dort fehlt, ist genau die Drift, die ADR-0022 Festlegung 7 konstruktiv
# ausschliesst.
feldliste_deckt_die_zeile() {
	local repo="$1" label="$2" line="$3"
	local doc="$repo/$FELDLISTE_REL"
	local feld fehlend="" gemessen=0
	for feld in $(grep -oE '"[a-z0-9_]+":' <<<"$line" | tr -d '":' | sort -u); do
		gemessen=$((gemessen + 1))
		grep -qF -- "| \`$feld\` |" "$doc" || fehlend="$fehlend [$feld]"
	done
	if [ "$gemessen" -eq 0 ]; then
		echo "full-smoke: FEHLER — $label: aus der Span-Zeile des Ziels liess sich kein Feldname lesen — der Abgleich mit der Feldliste misst nichts (slice-098)." >&2
		exit 1
	fi
	if [ -n "$fehlend" ]; then
		echo "full-smoke: FEHLER — $label: der Traeger schreibt Felder, die seine Feldliste nicht fuehrt:$fehlend — das Ziel erfasst mehr, als es lesbar sagt (slice-098)." >&2
		exit 1
	fi
	echo "full-smoke: Feldliste deckt die Zeile ($label): alle $gemessen Feldnamen der geschriebenen Span-Zeile haben ihre Zeile in $FELDLISTE_REL."
}

# Die vier Saetze ueber Verfuegbarkeit und Aufbewahrung im EMITTIERTEN Dokument des Ziels:
# Cache-Status nur aus einem Subagenten-Aufruf im Vordergrund, keine PR-Nummer im Schema,
# keine Zahl fuer den Haupt-Kontext, Raeumen nur ausdruecklich mit `make span-clean`. Gelesen
# wird je Satz sein fett gesetzter Kopf, leerraum-normalisiert. Gemessen ist der Text, den
# das Ziel bekommt, nicht das Verhalten, das er beschreibt; dessen Waechter sind die Tests in
# internal/span/fieldlist_test.go an der Spezifikation.
feldliste_verfuegbarkeit_im_ziel() {
	local repo="$1" label="$2"
	local flach fehlend="" satz
	flach="$(tr -s '[:space:]' ' ' <"$repo/$FELDLISTE_REL")"
	for satz in "**Den Cache-Status liefert nur ein Subagenten-Aufruf im Vordergrund.**" \
	            "**Eine PR-Nummer steht bewusst nicht im Schema.**" \
	            "**Der Haupt-Kontext trägt keine Zahl.**" \
	            "**Der Bestand wird nie nebenbei geräumt.**"; do
		grep -qF -- "$satz" <<<"$flach" || fehlend="$fehlend [$satz]"
	done
	if [ -n "$fehlend" ]; then
		echo "full-smoke: FEHLER — $label: die Feldliste im Ziel fuehrt einen Satz ueber Verfuegbarkeit oder Aufbewahrung nicht:$fehlend" >&2
		exit 1
	fi
	echo "full-smoke: Feldliste im Ziel ($label) traegt die vier Saetze ueber Verfuegbarkeit und Aufbewahrung."
}

# review_vorlagen_im_ziel <repo> <label> — die Review-Deckung im frisch emittierten Ziel,
# gemessen am Text (ADR-0091 Festlegung 2): die .d-check.yml fuehrt reviews nicht in
# modules: und nicht als unkommentierten Block, ihr Kommentar-Block traegt die vier
# Schluessel der Baseline-Vorlage neben match: name; die Report-Vorlage im mitgelieferten
# Baum (.harness/baseline/<tag>/templates/) nennt die volle Slice-Kennung im Dateinamen,
# die README-Vorlage dort die Voraussetzungen des Moduls — der emittierte harness/README.md
# fuehrt diesen Absatz der Vorlage nicht.
# Grenze: gemessen ist der Text, nicht dass ein aktivierter Block im Ziel greift — das
# misst keine Stufe, und ein frisches Ziel startet mit ihm rot (ADR-0091 Festlegung 2).
review_vorlagen_im_ziel() {
	local repo="$1" label="$2"
	local yml="$repo/.d-check.yml" fehlend="" zeile flach
	if grep -E '^modules:' "$yml" | grep -q 'reviews' || grep -qE '^reviews:' "$yml"; then
		echo "full-smoke: FEHLER — $label: die emittierte .d-check.yml schaltet reviews aktiv — ein frisches Ziel startet damit rot." >&2
		exit 1
	fi
	for zeile in '#   match: name' '#   require-promises: true' '#   recursive: true' \
	             "#   skip-pattern: '(?m)^> \\*\\*ARCHIVIERT\\*\\* — Volltext:'" '#   skip-allows-empty: true'; do
		grep -qxF -- "$zeile" "$yml" || fehlend="$fehlend [$zeile]"
	done
	local vorlage
	vorlage="$(find "$repo/.harness/baseline" -path '*/templates/docs/reviews/review-report.template.md' -print -quit)"
	{ [ -n "$vorlage" ] && grep -qF -- 'docs/reviews/<YYYY-MM-DD>-<slice-Kennung>.md' "$vorlage"; } \
		|| fehlend="$fehlend [Report-Vorlage im mitgelieferten Baum: volle Slice-Kennung im Dateinamen]"
	vorlage="$(find "$repo/.harness/baseline" -path '*/templates/harness/README.template.md' -print -quit)"
	flach=""
	[ -n "$vorlage" ] && flach="$(tr -s '[:space:]' ' ' <"$vorlage")"
	grep -qF -- "mit \`match: name\`, \`require-promises\`" <<<"$flach" \
		|| fehlend="$fehlend [README-Vorlage im mitgelieferten Baum: Voraussetzungen des Moduls reviews]"
	if [ -n "$fehlend" ]; then
		echo "full-smoke: FEHLER — $label: die Review-Deckung im Ziel folgt der Baseline-Vorlage nicht:$fehlend" >&2
		exit 1
	fi
	echo "full-smoke: Review-Deckung im Ziel ($label) — reviews aus, Kommentar-Block mit den fuenf Schluesseln, Report- und README-Vorlage im mitgelieferten Baum nennen die volle Kennung bzw. die Voraussetzungen."
}

# ARTIFACT_TARGET waehlt, WIE das Binary auf den Host kommt: `artifact` (Default,
# byte-identisch, slice-048/LH-QA-04) oder `artifact-host` (fuer den Host
# cross-kompiliert — additiv, fuer Hosts, deren Kernel/Architektur vom Docker-
# Build-Image abweicht; s. Makefile `full-smoke-host`) — docker-los Default ist
# `host-bin` (go am Host, je Lauf frisch — ADR-0109).
ARTIFACT_TARGET="${SMOKE_ARTIFACT_TARGET:-host-bin}"

# DER D-CHECK-CARRIER — wenn er vorliegt (Umgebung DCHECK_CARRIER oder die fetched
# Ablage dieses Labors, make dcheck-fetch), faehrt ihn jede Bootstrap- und
# gates-Auflage unten per Umgebungs-Prefix; LEER laesst den Docker-Rueckfall (opt-in
# Weg, ADR-0109). Nicht exportiert: die d-check- und a-check-Tore der Emission sind
# zwei Binary mit zwei Carrier-Umgebungen (DCHECK_CARRIER / A_CHECK_CARRIER;
# internal/emit, DocPrintMK/ArchPrintMK) — ein gemeinsamer Name wuerde am a-check-Tor
# die falsche Binary laufen lassen und dort "unerwartete --print-mk-ausgabe" melden;
# dieselbe Ablage faehrt ueber die env DCHECK_CARRIER unten auch die Stufen der
# emittierten d-check.mk-Ziele, deren Rezept-Auswahl den Carrier waehlt, wenn sie
# gesetzt und die Ablage laeuft, und den docker-Lauf als Rueffall am opt-in Weg haelt.
# Grenze der docker-losen Deckung: die hexslice-/hexagonal-Bootstraps (a-check
# --print-mk) und die Arch-Gate-Zaehne fahren am a-check-Carrier (A_CHECK_CARRIER,
# unten); die Docker-Builds der Code-Gates des Mono-Repos und das tool-generierte
# a-check.mk des Modul-Roots bleiben am opt-in Weg — kein host-nativer Träger, den
# der Host-Vorrat trägt (die Inventar-Ableitung der Emission liefert je Sprach-Skelett
# nil). Die Archiv-Leseprobe (archiv_gueltig) liest am Host durch das Traeger-
# Unterkommando archive-lesen (Traeger aus `make host-bin`).
dcheck_carrier="${DCHECK_CARRIER:-}"
if [ -z "$dcheck_carrier" ] && [ -x "$HIER/../../.harness/state/bin/d-check" ]; then
	dcheck_carrier="$HIER/../../.harness/state/bin/d-check"
fi
# JE TOR SEIN EIGENER NAME — je export der aufgeloeste Wert: jede Emission- und
# Rezept-Form (Bootstrap, add-lang, gates-Zug, Arch-Zahn) liest ihre Binary aus
# der Umgebung je Namen; ein gemeinsamer Name waere am a-check-Tor die falsche
# Binary gewesen ("unerwartete --print-mk-ausgabe"), und darum stand hier einmal
# Nicht-Export. LEER (kein Carrier-Soll) laesst jede Form am Docker-Rueckfall
# (opt-in Weg, ADR-0109): dieselbe Zusage wie die je-Zug-Prefix-Formen unten,
# ein Ort.
export DCHECK_CARRIER="$dcheck_carrier"

# Der A-CHECK-CARRIER — dasselbe Muster fuer das zweite Tor der Emission: die
# a-check-Binary ist ein eigenes Werkzeug mit eigenem Pin (A_CHECK_IMAGE/
# A_CHECK_DIGEST, make acheck-fetch), darum eine zweite Umgebung statt eines
# Export-Namens.
acheck_carrier="${A_CHECK_CARRIER:-}"
if [ -z "$acheck_carrier" ] && [ -x "$HIER/../../.harness/state/bin/a-check" ]; then
	acheck_carrier="$HIER/../../.harness/state/bin/a-check"
fi
export A_CHECK_CARRIER="$acheck_carrier"
acheck_carrier="${A_CHECK_CARRIER:-}"
if [ -z "$acheck_carrier" ] && [ -x "$HIER/../../.harness/state/bin/a-check" ]; then
	acheck_carrier="$HIER/../../.harness/state/bin/a-check"
fi
export A_CHECK_CARRIER="$acheck_carrier"

echo "full-smoke: 1/3 Produkt-Binary fuer den HOST bauen (make $ARTIFACT_TARGET) ..."
	e2e_abdeckung "LH-FA-01" "Produkt-Traeger liegt auf dem Host; ohne ihn laeuft kein Ziel-Bootstrap" "das Release-Binary kam nicht auf den Host"
# Die Ausgabe wird EINGEFANGEN und danach gedruckt, statt zu stroemen: nur eingefangen
# steht sie der Einordnung zur Verfuegung. Unter pipefail traegt der Zuweisungs-Exit
# den Exit der make-Stufe.
artefakt_rc=0
artefakt_out="$( make "$ARTIFACT_TARGET" DEST="$tmpbin" GO_VERSION="$GO_VERSION" 2>&1 )" || artefakt_rc=$?
printf '%s\n' "$artefakt_out"
if [ "$artefakt_rc" -ne 0 ]; then
	echo "full-smoke: FEHLER — make $ARTIFACT_TARGET ist NICHT Exit 0: das Release-Binary kam nicht auf den Host (Exit $artefakt_rc)." >&2
	einordnen "make $ARTIFACT_TARGET (Host-Bau und Extraktion des Release-Binaers)" "$artefakt_out"
	exit 1
fi

# DER BAUM IM BENUTZERHANDBUCH IST DER BESTAND FRISCHER ZIELE. docs/user/benutzerhandbuch.md
# §6 nennt jede Datei, die ein Bootstrap anlegt; harness/tools/handbuch-baum.sh haelt die
# Pfad-Menge eines Baums gegen `find` ueber einem Ziel, in beide Richtungen. Die Soll-Menge
# ist der reale Lauf aller Emissions-Stufen, keine Liste daneben: sieben frische Ziele —
# sprachlos und je --lang go, cpp, kotlin, java, python, csharp —, die sechs Sprach-Ziele
# als Delta gegen das sprachlose. Die Stufe steht VOR jeder anderen Ziel-Stufe, damit ein Pfad, den ein Lauf
# nicht mehr anlegt, zuerst hier und mit seinem Namen rot wird.
echo "full-smoke: Handbuch-Baum gegen den Bestand frischer Ziele (sprachlos, --lang go, cpp, kotlin, java, python, csharp) ..."
	e2e_abdeckung "LH-FA-02" "Der Baum in Paragraf 6 des Benutzerhandbuchs nennt genau die Pfade frischer Ziele (sprachlos, Delta von --lang go, cpp, kotlin, java, python und csharp), in beide Richtungen; gemessen ist die Pfad-Menge im Gelingens-Zweig der Traeger-Ablage und nur der Wurzel-Variante --lang, nicht die Etiketten hinter den Namen, nicht die --arch-Varianten, nicht add-lang unter einem Unterpfad, nicht die Ablage-Klassen selbst, und kein Sensor haelt die uebrige Sprach-Prosa des Handbuchs: den Code-Teil von hexslice je Sprache, die Standard-Tags der SKEL-Knoepfe und den Wortlaut der Fehlermeldungen" "handbuch_baum_pruefen"
handbuch_baum_pruefen() {
	local variante="$1" ziel="$2" basis="${3:-}" aus
	# Der Vergleich fordert kein Bild an; ein Fehlschlag ist darum ein Befund und kein
	# Ausgang, den einordnen zuweist.
	if ! aus="$(bash "$HIER/handbuch-baum.sh" "$HIER/../../docs/user/benutzerhandbuch.md" "$variante" "$ziel" ${basis:+"$basis"} 2>&1)"; then
		echo "full-smoke: FEHLER — Handbuch-Baum ($variante): $aus" >&2
		exit 1
	fi
	echo "full-smoke: Handbuch-Baum ($variante): $aus"
}
# Der erste Bootstrap dieser Schleife ist die erste Anfrage nach dem d-check-Bild (das
# Werkzeug erzeugt das Doku-Gate-Fragment aus dessen --print-mk-Ausgabe); auf einem
# frischen Laeufer liegt das Bild nicht lokal, darum ordnet ein Fehlschlag ein.
for baum_lang in sprachlos go cpp kotlin java python csharp; do
	baum_ziel="$tmprepo_baum/$baum_lang"
	mkdir "$baum_ziel"
	chmod 755 "$baum_ziel"
	git init -q "$baum_ziel"
	baum_args=(--name full-smoke-baum)
	[ "$baum_lang" = sprachlos ] || baum_args=(--lang "$baum_lang" "${baum_args[@]}")
	baum_rc=0
	# Der Env-Prefix richtet beides: den print-mk-Lauf am Carrier, wenn er liegt, und
	# den Go-Skelett-Pin am GO_VERSION des Labors — das emittierte Skeleton-Soll tragen
	# Tool-Default (internal/gen DefaultGoVersion, gegen das Repo-Dockerfile gekoppelt,
	# TestGoProfile_PinsMatchRepo) und Labor-Pin je fuer sich; der Prefix haelt das Soll
	# am Labor-Pin, auch wenn eine der zwei Pin-Stellen zuerst bewegt wird — ohne den
	# Prefix faerbt der Ziel-gates der go-Variante an der go-Zeile des Inventars.
	baum_out="$( DCHECK_CARRIER="$dcheck_carrier" SKEL_GO_VERSION="$GO_VERSION" "$tmpbin/ai-harness-init" "${baum_args[@]}" "$baum_ziel" 2>&1 )" || baum_rc=$?
	if [ "$baum_rc" -ne 0 ]; then
		printf '%s\n' "$baum_out"
		echo "full-smoke: FEHLER — der Bootstrap ($baum_lang) der Stufe Handbuch-Baum ist NICHT Exit 0 (Exit $baum_rc)." >&2
		einordnen "Bootstrap $baum_lang (das Werkzeug holt d-check fuer --print-mk)" "$baum_out"
		exit 1
	fi
	if [ "$baum_lang" = sprachlos ]; then
		handbuch_baum_pruefen dokument-only "$baum_ziel"
	else
		handbuch_baum_pruefen "$baum_lang" "$baum_ziel" "$tmprepo_baum/sprachlos"
	fi
done

echo "full-smoke: 2/3 Bootstrap (--lang go --name full-smoke) in ein leeres tmp-Repo ..."
	e2e_abdeckung "LH-FA-01 LH-FA-10 LH-FA-13" "Bootstrap in ein leeres Zielverzeichnis, sprachgebunden in einem Lauf" "der Bootstrap (--lang go) ist NICHT Exit 0"
# Das Werkzeug erzeugt das Doku-Gate-Fragment aus der --print-mk-Ausgabe des d-check-Bilds;
# die erste Anfrage nach dem Bild stellt die Stufe "Handbuch-Baum" davor.
# Der Aufruf steht OHNE cd im Ziel: der Zielordner kommt als ARGUMENT, und das
# Arbeitsverzeichnis des Laufs ist nicht das Ziel — die Ziel-Aufloesung aus dem
# Argument (LH-FA-01) wird hier am echten Lauf gemessen.
init_rc=0
# Env-Prefix wie in der Stufe Handbuch-Baum: print-mk am Carrier (wenn er liegt,
# leer -> Daemon-Rueckfall) und der Go-Skelett-Pin am Labor-Pin GO_VERSION — ohne ihn
# traegt das emittierte Inventar das Soll des Tool-Defaults, das vom Labor-Pin
# abweichen kann, und der Ziel-gates faerbt am Tool-/Versions-Check (go-Zeile),
# bevor er misst.
init_out="$( DCHECK_CARRIER="$dcheck_carrier" SKEL_GO_VERSION="$GO_VERSION" "$tmpbin/ai-harness-init" --lang go --name full-smoke "$tmprepo" 2>&1 )" || init_rc=$?
printf '%s\n' "$init_out"
if [ "$init_rc" -ne 0 ]; then
	echo "full-smoke: FEHLER — der Bootstrap (--lang go) ist NICHT Exit 0 (Exit $init_rc)." >&2
	exit 1
fi

# Vor dem Gate-Lauf, damit dessen Gruen eine Aussage ueber die Typ-Dateien ist (slice-097).
baum_aussagen_im_ziel "$tmprepo" "--lang go"
rollen_typen_im_ziel "$tmprepo" "--lang go"
# Aus demselben Grund vor dem Gate-Lauf: das Dokument liegt im geprueften Bereich (slice-098).
feldliste_im_ziel "$tmprepo" "--lang go"

echo "full-smoke: Quellen-Pointer im Ziel — drei Symlinks unter .claude/rules/ (--lang go) ..."
	e2e_abdeckung "LH-FA-01" "Der Bootstrap legt die drei Quellen-Pointer unter .claude/rules/ an (AGENTS.md, harness/README.md, Regelwerk-Index der vendored Baseline); gemessen im Ziel sind Existenz und Aufloesung je Pointer — ein regular file am exakten Namen bleibt laut der Bestands-Behandlung stehen; NICHT gemessen: die Sitzungsstart-Ladung der Werkzeugschicht und die Bestands-Behandlung (Reparatur, Unberuehrtheit), die der Go-Waechter am Emit misst" "drei Symlinks unter .claude/rules/"
quellen_pointer_im_ziel "$tmprepo" "--lang go"

echo "full-smoke: Feldliste im Ziel — Verfuegbarkeit und Aufbewahrung (--lang go) ..."
	e2e_abdeckung "LH-FA-13 LH-FA-16" "Die emittierte Feldliste fuehrt die Saetze zu Cache-Status, fehlender PR-Nummer, Haupt-Kontext ohne Zahl und Aufbewahrung; gemessen ist der Text im Ziel, nicht das Verhalten, das er beschreibt" "feldliste_verfuegbarkeit_im_ziel"
feldliste_verfuegbarkeit_im_ziel "$tmprepo" "--lang go"

echo "full-smoke: Review-Deckung im Ziel — Kommentar-Block und Vorlagen (--lang go) ..."
	e2e_abdeckung "LH-FA-09 LH-QA-01" "Die emittierte .d-check.yml fuehrt reviews nicht aktiv und traegt im Kommentar-Block match: name und die vier Schluessel der Baseline-Vorlage; Report- und README-Vorlage im mitgelieferten Baum nennen die volle Slice-Kennung bzw. die Voraussetzungen des Moduls; gemessen ist der Text im Ziel, nicht dass ein aktivierter Block greift, und nicht der emittierte harness/README.md, der den Absatz nicht fuehrt" "review_vorlagen_im_ziel"
review_vorlagen_im_ziel "$tmprepo" "--lang go"

# slice-031: ein echter Adopter bootstrappt IN sein git-Repo. Der Gate-Nachweis
# (record-gates -> working-tree-hash, jetzt letztes gates-Prerequisite) braucht
# git (rev-parse/ls-files). Kein Commit noetig — --others erfasst die untracked
# Bootstrap-Dateien; .harness/.gitignore haelt den Stempel aus dem Hash.
git init -q "$tmprepo"

echo "full-smoke: 3/3 im Ziel: make -j gates (der zusammengefuehrte Einstiegspunkt, Fragment-Assembly slice-034) ..."
	e2e_abdeckung "LH-FA-01 LH-FA-03 LH-FA-06 LH-FA-08 LH-FA-09 LH-FA-10 LH-FA-13 LH-FA-15 LH-FA-16 LH-FA-17 LH-QA-01 LH-QA-03" "Das gates des Ziels laeuft vollstaendig, nicht als stille Teilmenge; die Erfassung ist nur teilweise gemessen (FA-13: Pflichtfeld-Schluessel und Feldlisten-Abgleich; FA-15: Rolle besetzt und leer heisst unbekannt, nicht tool_response.agentType, nicht die Lesevorschrift; FA-16: Aufbewahrung und fail-open fuer einen gueltigen Payload; FA-17: nur Abdeckung zuerst)" "stilles Teilmengen-Gate"
gates_rc=0
# Der Carrier-Prefix (wenn er liegt, leer -> Daemon-Rueckfall) richtet den
# docs-check-host der emittierten Kette am Host; ohne ihn faerbt der Lauf an der
# fail-closed Diagnose des Fragments, bevor die Go-Gates messen.
gates_out="$( DCHECK_CARRIER="$dcheck_carrier" make -j -C "$tmprepo" gates 2>&1 )" || gates_rc=$?
printf '%s\n' "$gates_out"
if [ "$gates_rc" -ne 0 ]; then
	echo "full-smoke: FEHLER — make gates im emittierten Repo ist NICHT Exit 0 (LH-FA-01 Happy-Path verletzt)." >&2
	einordnen "make -j gates im Ziel (--lang go)" "$gates_out"
	exit 1
fi

# LH-QA-01: `make gates` muss die BEHAUPTETEN Gates WIRKLICH fahren, nicht still eine
# Teilmenge. Belege im Lauf-Output, dass ALLE Checks liefen: die drei Go-Gates
# (emittiert host-native, per make-Recipe-Echo `golangci-lint run` / `go build` /
# `go test ./...` — die Docker-Stage-Fassung echo't `--target <stage>` und bleibt der
# opt-in Weg), das Doc-Gate (d-check
# druckt "… Datei(en) geprueft") UND baseline-verify (seit slice-034 verdrahtet, sein
# Erfolgs-Satz "Integritaet + Vollstaendigkeit"). Ein gruenes make gates ueber einer
# stillen Teilmenge waere ein halluziniertes Gate. Die Marker decken zugleich die
# Fragment-Assembly (slice-034): fehlte die Ordnungskante record-gates auf GATE_CHECKS,
# haengte gates nur an record-gates (ohne Prereqs) -> die Checks liefen GAR NICHT, alle
# Marker fehlten -> hier rot (nicht bloss Exit 0 pruefen). Die Marker stammen aus der
# Laufzeit bzw. dem Recipe-Echo, nicht aus einer statischen Behauptung.
#
# Marker-Grep per HERE-STRING (grep -qF <<<"$var"), NICHT `printf | grep -q`: unter
# `set -o pipefail` schliesst `grep -q` beim ersten Treffer die Pipe, `printf` bekommt
# EPIPE (Broken pipe), und pipefail propagiert dessen Nonzero -> der `|| missing`-Zweig
# feuert, OBWOHL der Marker gefunden wurde. Das schlaegt nur bei GROSSEM $var zu (printf
# schreibt noch, wenn grep frueh matcht) -> in CI beim langen apt-Log des C++-Bildes rot,
# lokal gruen (Race). Der Here-String hat keinen Producer-Prozess -> kein EPIPE (slice-039).
missing=""
for marker in "golangci-lint run" "go build -trimpath" "go test ./" "geprüft" "Integritaet + Vollstaendigkeit"; do
	grep -qF -- "$marker" <<<"$gates_out" || missing="$missing [$marker]"
done
if [ -n "$missing" ]; then
	echo "full-smoke: FEHLER — make gates lief gruen, aber ohne Beleg fuer:$missing — stilles Teilmengen-Gate? (LH-QA-01)" >&2
	exit 1
fi

# slice-031 (LH-FA-06/ADR-0006): der Gate-Nachweis-Kreis muss sich schliessen.
# `make gates` endet mit record-gates, das den Content-Hash des Working Tree
# stempelt. Beleg: (a) der Stempel existiert; (b) er == einer frischen
# working-tree-hash-Berechnung. (b) validiert ZUGLEICH .harness/.gitignore: fehlte
# der state/-Ignore, zaehlte der Stempel selbst in den Hash und (b) wiche ab — im
# Ziel blockte der Stop-Hook sich dann selbst. Ein blosses „Stempel da" waere zu
# schwach (der Selbst-Blockade-Bug erzeugt AUCH einen Stempel).
stamp_file="$tmprepo/.harness/state/gates-passed.diffsha"
if [ ! -f "$stamp_file" ]; then
	echo "full-smoke: FEHLER — record-gates schrieb keinen Gate-Nachweis-Stempel (slice-031)." >&2
	exit 1
fi
recomputed="$( cd "$tmprepo" && bash tools/harness/working-tree-hash.sh )"
if [ "$recomputed" != "$(cat "$stamp_file")" ]; then
	echo "full-smoke: FEHLER — Gate-Nachweis-Hash weicht vom Stempel ab: der Stop-Hook blockte sich" >&2
	echo "  selbst (fehlt/greift .harness/.gitignore nicht? zaehlt der Stempel in den Hash?) (slice-031)." >&2
	exit 1
fi

# --- Vorlauf-Waechter der zwei history-lesenden Targets --------------------------------
#
# WAS DER HAPPY PATH NICHT SIEHT: `make gates` faehrt `doc-immutable`/`doc-commits` NICHT —
# beide brauchen eine RANGE, ein gruener gates-Lauf im Ziel prueft den Waechter also nie
# (LH-QA-01: ein Gate ueber leerem Pruefbereich, das gruen meldet, behauptet mehr als es
# prueft). Gefahren wird er darum ausdruecklich, und in beiden Richtungen: der Abbruch
# ueber einer leeren Range UND der gruene Lauf daneben. Eine Richtung allein belegt nichts
# (AGENTS.md §3.6) — ein Waechter, der immer rot faerbt, bestuende die erste Haelfte.
#
# NUR HIER MESSBAR: die Kette Aggregator -> Fragment -> d-check.mk-Target -> abgelegtes
# Skript entsteht erst im gebootstrappten Ziel. Der Go-Test liest den TEXT des Fragments
# (internal/emit/emit_test.go), nicht seine Wirkung.
#
# KEIN EIGENER EXIT-CODE-ABSCHNITT fuer die git-Schritte unten: sie koennen kein Bild
# anfordern, und der Einordner deckt Registry-Ausfaelle. Ein Abschnitt, der ein Ziel mit
# `docker run` faehrt, traegt dagegen Einordnung UND Exit-Code — die Abdeckungs-Gleichung
# im Kopf zaehlt beide Seiten.

# waechter_bricht_ab faehrt ein bewachtes Target ueber einer Range, die ABBRECHEN MUSS, und
# liest den Grund. `exit != 0` genuegt nicht (AGENTS.md §3.6): die Meldung muss vom
# Vorlauf-Waechter kommen, und der Modul-Lauf darf nicht stattgefunden haben — er sitzt VOR
# ihm, nicht danach.
waechter_bricht_ab() {
	local repo="$1" ziel="$2" range="$3" erwartet="$4" kennung="$5"
	local out="" rc=0 grund="" flach
	out="$( DCHECK_CARRIER="$dcheck_carrier" make --no-print-directory -C "$repo" "$ziel" RANGE="$range" 2>&1 )" || rc=$?
	flach="$(tr -s '[:space:]' ' ' <<<"$out")"
	if [ "$rc" -eq 0 ]; then
		grund="make $ziel blieb ueber '$range' GRUEN (Exit 0)"
	elif ! grep -qF -- "$erwartet" <<<"$flach"; then
		grund="der Abbruch nennt '$erwartet' nicht (rot aus falschem Grund?)"
	elif grep -qF -- "Datei(en) geprüft" <<<"$flach"; then
		grund="der d-check-Lauf fand trotzdem statt — der Waechter steht NACH dem Modul-Lauf"
	fi
	if [ -n "$grund" ]; then
		echo "full-smoke: FEHLER — $kennung ($ziel, RANGE=$range): $grund. Ausgabe:" >&2
		printf '%s\n' "$out" >&2
		einordnen "make $ziel im Ziel ($kennung)" "$out"
		exit 1
	fi
	echo "full-smoke: Waechter greift ($kennung): make $ziel RANGE=$range bricht ab, ohne ein Modul zu fahren."
}

# leere_range_vorbedingung <repo> <ziel> <kennung> <aufbau> haelt fest, dass der uebergebene
# Aufbau den ANLASS des Waechters vorlegt — eine aufloesbare UND leere Range (`git rev-list
# --count HEAD..HEAD` -> 0). Nur dann misst der Lauf danach den zugesagten Fall. <aufbau> ist
# PFLICHT und nennt den Klon in der Beleg-Zeile; ein Aufruf ohne das Argument bricht ab, statt
# ein Etikett zu raten.
leere_range_vorbedingung() {
	local repo="$1" ziel="$2" kennung="$3" aufbau="${4-}"
	if [ -z "$aufbau" ]; then
		echo "full-smoke: FEHLER — $kennung ($ziel): Sonde zur leeren Range ohne viertes Argument aufgerufen. Das Etikett des Aufbaus steht in der Beleg-Zeile; es wird genannt, nicht vorbelegt." >&2
		exit 1
	fi
	# KOPPLUNG: `|| <var>=$?` ist der Ausdruck, ueber dem die Einordnungs-Zusage des
	# Sensor-Kopfes gilt (test/full-smoke-ausgang.bats). Diese Zeile fordert kein Bild an und
	# fuehrt ihren Exit-Code darum in der `if`-Bedingung statt in einer eigenen Variablen.
	local anzahl=""
	if ! anzahl="$( git -C "$repo" rev-list --count HEAD..HEAD 2>&1 )" || [ "$anzahl" != "0" ]; then
		echo "full-smoke: FEHLER — $kennung ($aufbau, $ziel): HEAD..HEAD ist dort nicht aufloesbar-und-leer — git rev-list --count meldet '$anzahl'. Der Anlass des Waechters liegt nicht vor." >&2
		exit 1
	fi
}

# blind_gruen_ohne_waechter <repo> <ziel> <kennung> <aufbau> faehrt ein bewachtes Target OHNE das
# Doc-Gate-Fragment — `-f d-check.mk` DIREKT, dieselbe Form wie `make smoke` — und erwartet
# ueber der leeren Range die Klasse, gegen die der Waechter steht: "0 Befund(e)", Exit 0.
# Gefahren wird damit `doc-commits` (Modul `commits`) am VOLLSTAENDIGEN Klon: dort meldet der
# gepinnte d-check ueber der leeren Range "0 Befund(e)" bei Exit 0. Im FLACHEN Klon bricht
# dasselbe Modul an der unaufloesbaren Vorfahren-Kette ab ("Range-Basis-Vorfahren nicht
# lesbar: object not found", Exit 2) — dort laege der Anlass nicht frei.
blind_gruen_ohne_waechter() {
	local repo="$1" ziel="$2" kennung="$3" aufbau="${4-}"
	local roh="" roh_rc=0 rohgrund="" rohflach=""
	leere_range_vorbedingung "$repo" "$ziel" "$kennung" "$aufbau"
	roh="$( DCHECK_CARRIER="$dcheck_carrier" make --no-print-directory -C "$repo" -f d-check.mk "$ziel" RANGE=HEAD..HEAD 2>&1 )" || roh_rc=$?
	rohflach="$(tr -s '[:space:]' ' ' <<<"$roh")"
	if [ "$roh_rc" -ne 0 ]; then
		rohgrund="das Modul ohne den Waechter endet mit Exit $roh_rc statt mit 0"
	elif ! grep -qF -- '0 Befund(e)' <<<"$rohflach"; then
		rohgrund="das Modul meldet ueber der leeren Range nicht '0 Befund(e)' — der Anlass ist hier nicht reproduziert"
	fi
	if [ -n "$rohgrund" ]; then
		echo "full-smoke: FEHLER — $kennung (d-check.mk direkt, $ziel, $aufbau): $rohgrund. Ausgabe:" >&2
		printf '%s\n' "$roh" >&2
		einordnen "make -f d-check.mk $ziel im $aufbau ($kennung)" "$roh"
		exit 1
	fi
	echo "full-smoke: OHNE den Waechter meldet dasselbe Modul ueber derselben leeren Range gruen ($ziel, $aufbau) — die Klasse 'blind und gruen', gegen die der Waechter steht:"
	grep -F -- '0 Befund(e)' <<<"$roh" | sed -n '1p' | sed 's/^/full-smoke:   /'
}

# leerfall_laut_ohne_waechter <repo> <ziel> <kennung> <aufbau> faehrt `doc-immutable` (Modul
# `vcs`) OHNE das Doc-Gate-Fragment — `-f d-check.mk` DIREKT — ueber derselben leeren Range
# und erwartet den Abbruch DES MODULS: Exit 2, die Meldung "Range-Leerfall", kein Modul-Lauf
# ("Datei(en) geprüft" fehlt). Der gepinnte d-check deckt den Anlass am Modul `vcs` damit
# selbst ab; der Waechter davor bricht an derselben Range frueher ab, ohne ein Bild zu fahren.
leerfall_laut_ohne_waechter() {
	local repo="$1" ziel="$2" kennung="$3" aufbau="${4-}"
	local roh="" roh_rc=0 rohgrund="" rohflach=""
	leere_range_vorbedingung "$repo" "$ziel" "$kennung" "$aufbau"
	roh="$( DCHECK_CARRIER="$dcheck_carrier" make --no-print-directory -C "$repo" -f d-check.mk "$ziel" RANGE=HEAD..HEAD 2>&1 )" || roh_rc=$?
	rohflach="$(tr -s '[:space:]' ' ' <<<"$roh")"
	if [ "$roh_rc" -eq 0 ]; then
		rohgrund="das Modul ohne den Waechter bleibt ueber der leeren Range gruen (Exit 0) — der gepinnte Stand faengt den Leerfall nicht selbst ab"
	elif ! grep -qF -- 'Range-Leerfall' <<<"$rohflach"; then
		rohgrund="der Abbruch nennt 'Range-Leerfall' nicht (rot aus falschem Grund?)"
	elif grep -qF -- 'Datei(en) geprüft' <<<"$rohflach"; then
		rohgrund="der Modul-Lauf fand trotzdem statt"
	fi
	if [ -n "$rohgrund" ]; then
		echo "full-smoke: FEHLER — $kennung (d-check.mk direkt, $ziel, $aufbau): $rohgrund. Ausgabe:" >&2
		printf '%s\n' "$roh" >&2
		einordnen "make -f d-check.mk $ziel im $aufbau ($kennung)" "$roh"
		exit 1
	fi
	echo "full-smoke: OHNE den Waechter bricht das Modul ueber derselben leeren Range selbst ab ($ziel, $aufbau, Exit $roh_rc):"
	grep -F -- 'Range-Leerfall' <<<"$roh" | sed -n '1p' | sed 's/^/full-smoke:   /'
}

# vorbindung_ohne_zieldefinition <repo> <ziel> <kennung> erwartet den LAUTEN Abbruch ueber
# einem d-check.mk, in dem die Ziel-Definition fehlt — die Ziel-Zeile selbst ODER ihr Rezept:
# Exit != 0, die Meldung des Fragments, kein Modul-Lauf. Eine Vorbindung ueber einem Ziel
# ohne Rezept laesst allein den Waechter laufen (Exit 0); dagegen steht die fail-closed Zeile
# des Fragments.
vorbindung_ohne_zieldefinition() {
	local repo="$1" ziel="$2" kennung="$3"
	local out="" rc=0 flach="" grund=""
	out="$( DCHECK_CARRIER="$dcheck_carrier" make --no-print-directory -C "$repo" "$ziel" RANGE=HEAD~1..HEAD 2>&1 )" || rc=$?
	flach="$(tr -s '[:space:]' ' ' <<<"$out")"
	if [ "$rc" -eq 0 ]; then
		grund="make $ziel blieb ueber einem d-check.mk OHNE die Ziel-Definition GRUEN (Exit 0) — die Vorbindung hat dort kein Rezept"
	elif ! grep -qF -- "fuehrt '$ziel' nicht" <<<"$flach"; then
		grund="der Abbruch nennt die fehlende Ziel-Definition nicht (rot aus falschem Grund?)"
	elif grep -qF -- "Datei(en) geprüft" <<<"$flach"; then
		grund="der Modul-Lauf fand trotzdem statt"
	fi
	if [ -n "$grund" ]; then
		echo "full-smoke: FEHLER — $kennung (d-check.mk ohne Ziel-Definition, $ziel): $grund. Ausgabe:" >&2
		printf '%s\n' "$out" >&2
		einordnen "make $ziel ueber einem d-check.mk ohne Ziel-Definition ($kennung)" "$out"
		exit 1
	fi
	echo "full-smoke: Zieldefinition ($kennung): make $ziel bricht ueber einem d-check.mk ohne Ziel-Definition LAUT ab, ohne ein Modul zu fahren."
}

# vorbindung_mit_zieldefinition <repo> <ziel> <kennung> ist die gruene Haelfte derselben Sonde:
# derselbe Aufruf ueber dem UNVERFAELSCHTEN d-check.mk — Waechter greift, das Modul laeuft, Exit 0.
vorbindung_mit_zieldefinition() {
	local repo="$1" ziel="$2" kennung="$3"
	local out="" rc=0 flach="" grund=""
	out="$( DCHECK_CARRIER="$dcheck_carrier" make --no-print-directory -C "$repo" "$ziel" RANGE=HEAD~1..HEAD 2>&1 )" || rc=$?
	flach="$(tr -s '[:space:]' ' ' <<<"$out")"
	if [ "$rc" -ne 0 ]; then
		grund="derselbe Aufruf endet ueber dem unverfaelschten d-check.mk mit Exit $rc statt mit 0"
	elif ! grep -qF -- 'Datei(en) geprüft' <<<"$flach"; then
		grund="der Modul-Lauf fand nicht statt — das Gruen waere dann keines des Moduls"
	fi
	if [ -n "$grund" ]; then
		echo "full-smoke: FEHLER — $kennung (d-check.mk mit Ziel-Definition, $ziel): $grund. Ausgabe:" >&2
		printf '%s\n' "$out" >&2
		einordnen "make $ziel ueber dem unverfaelschten d-check.mk ($kennung)" "$out"
		exit 1
	fi
	echo "full-smoke: Zieldefinition ($kennung): derselbe Aufruf ueber dem unverfaelschten d-check.mk bleibt gruen ($ziel), der Modul-Lauf fand statt."
}

# vorbindung_ohne_probewerkzeug <repo> <ziel> <kennung> faehrt die Randlage derselben Sonde:
# die Ziel-Definition FEHLT und das Probe-Werkzeug (awk) ist nicht im PATH. Der unbekannte
# Ausgang darf nicht in den permissiven Zweig fallen — der Aufruf muss abbrechen.
vorbindung_ohne_probewerkzeug() {
	local repo="$1" ziel="$2" kennung="$3" mk
	local out="" rc=0 flach="" grund=""
	if ! mk="$(command -v make)"; then
		echo "full-smoke: FEHLER — $kennung: make ist nicht auffindbar." >&2
		exit 1
	fi
	out="$( env PATH=/nonexistent "$mk" --no-print-directory -C "$repo" -n "$ziel" RANGE=HEAD~1..HEAD 2>&1 )" || rc=$?
	flach="$(tr -s '[:space:]' ' ' <<<"$out")"
	# Der Trockenlauf fuehrt kein Rezept aus — die Entscheidung ist an der GEDRUCKTEN Kette
	# abgelesen: die Bindung druckt die Waechter-Zeile, der Abbruch seine Meldung.
	if grep -qF -- 'history-range-guard.sh' <<<"$flach"; then
		grund="der Aufruf waehlte trotz fehlenden Probe-Werkzeugs die Bindung — make -n druckt die Waechter-Zeile (Exit $rc)"
	elif ! grep -qF -- "fuehrt '$ziel' nicht" <<<"$flach"; then
		grund="der Aufruf nennt die fehlende Ziel-Definition nicht (rot aus falschem Grund?)"
	fi
	if [ -n "$grund" ]; then
		echo "full-smoke: FEHLER — $kennung (ohne Probe-Werkzeug im PATH, $ziel): $grund. Ausgabe:" >&2
		printf '%s\n' "$out" >&2
		exit 1
	fi
	echo "full-smoke: Zieldefinition ($kennung): ohne das Probe-Werkzeug bricht make $ziel LAUT ab, statt zu binden."
}

# vorbindung_gegen_die_kommandozeile <repo> <ziel> <kennung> faehrt denselben verfaelschten
# Baum mit DOC_GATE_ZIEL=da auf der KOMMANDOZEILE: die Entscheidung des Fragments bleibt, der
# Aufruf bricht ab. Ohne override setzt der Aufrufer die Zusage ausser Kraft.
vorbindung_gegen_die_kommandozeile() {
	local repo="$1" ziel="$2" kennung="$3"
	local out="" rc=0 flach="" grund=""
	out="$( make --no-print-directory -C "$repo" -n DOC_GATE_ZIEL=da "$ziel" RANGE=HEAD~1..HEAD 2>&1 )" || rc=$?
	flach="$(tr -s '[:space:]' ' ' <<<"$out")"
	if grep -qF -- 'history-range-guard.sh' <<<"$flach"; then
		grund="die Kommandozeile setzte die Entscheidung — make -n druckt die Waechter-Zeile (Exit $rc)"
	elif ! grep -qF -- "fuehrt '$ziel' nicht" <<<"$flach"; then
		grund="der Aufruf nennt die fehlende Ziel-Definition nicht (rot aus falschem Grund?)"
	fi
	if [ -n "$grund" ]; then
		echo "full-smoke: FEHLER — $kennung (DOC_GATE_ZIEL auf der Kommandozeile, $ziel): $grund. Ausgabe:" >&2
		printf '%s\n' "$out" >&2
		exit 1
	fi
	echo "full-smoke: Zieldefinition ($kennung): die Kommandozeile setzt die Entscheidung nicht — make $ziel bricht LAUT ab, statt zu binden."
}

vorlauf_waechter_im_ziel() {
	local repo="$1" kennung="$2"
	local klon="$tmpklon/flach" voll="$tmpklon/voll"
	local kette="" kette_rc=0 kette_commits="" kette_commits_rc=0
	local z_guard="" z_modul="" fehlt="" tiefe=""

	# (a) DIE KETTE DES ZIELS, an SEINER Kante gelesen (`make -n` fuehrt kein Rezept aus):
	# der Waechter steht VOR dem Modul-Lauf, nicht daneben. Belegt wird die ORDNUNG — ein
	# "beides kommt vor" haette keine, und `make -j` faehrt die Vorbedingungen eines Ziels
	# vor dessen Rezept.
	kette="$( make --no-print-directory -C "$repo" -n doc-immutable RANGE=HEAD..HEAD 2>&1 )" || kette_rc=$?
	kette_commits="$( make --no-print-directory -C "$repo" -n doc-commits RANGE=HEAD..HEAD 2>&1 )" || kette_commits_rc=$?
	if [ "$kette_rc" -ne 0 ] || [ "$kette_commits_rc" -ne 0 ]; then
		echo "full-smoke: FEHLER — $kennung: die Kette des Ziels ist nicht lesbar (make -n, Exit $kette_rc/$kette_commits_rc):" >&2
		printf '%s\n' "$kette" "$kette_commits" >&2
		exit 1
	fi
	z_guard="$(grep -nF 'history-range-guard.sh' <<<"$kette" | sed -n '1p' | cut -d: -f1)"
	# Der Modul-Lauf liest sich ueber beiden Weg-Formen: die Rezept-Auswahl des emittierten
	# d-check.mk expandiert zu $(DCHECK_RUN) — der Carrier-Pfad oder der docker-Rueffall, und
	# beide tragen den Namen des Binary.
	z_modul="$(grep -nF 'd-check' <<<"$kette" | sed -n '1p' | cut -d: -f1)"
	if [ -z "$z_guard" ]; then fehlt="$fehlt [doc-immutable nennt den Waechter nicht]"; fi
	if [ -z "$z_modul" ]; then fehlt="$fehlt [doc-immutable nennt den Modul-Lauf nicht]"; fi
	if [ -n "$z_guard" ] && [ -n "$z_modul" ] && [ "$z_guard" -ge "$z_modul" ]; then
		fehlt="$fehlt [der Waechter steht NACH dem Modul-Lauf: Zeile $z_guard gegen $z_modul]"
	fi
	if ! grep -qF 'history-range-guard.sh' <<<"$kette_commits"; then
		fehlt="$fehlt [doc-commits nennt den Waechter nicht]"
	fi
	if [ -n "$fehlt" ]; then
		echo "full-smoke: FEHLER — $kennung: die Kette des Ziels ist nicht die zugesagte:$fehlt (LH-QA-01). Ausgabe:" >&2
		printf '%s\n' "$kette" >&2
		exit 1
	fi

	# ECHTE Historie: eine leere Range gibt es nur, wo Commits liegen. Der zweite Commit ist
	# leer (--allow-empty) — gemessen wird die Historie, nicht ein Diff.
	if ! git -C "$repo" -c user.email=full-smoke@example.invalid -c user.name=full-smoke add -A; then
		echo "full-smoke: FEHLER — $kennung: der gebootstrappte Baum liess sich nicht in den Index nehmen." >&2
		exit 1
	fi
	if ! git -C "$repo" -c user.email=full-smoke@example.invalid -c user.name=full-smoke commit -q -m "Bootstrap (full-smoke)"; then
		echo "full-smoke: FEHLER — $kennung: der Bootstrap-Commit ist nicht entstanden." >&2
		exit 1
	fi
	if ! git -C "$repo" -c user.email=full-smoke@example.invalid -c user.name=full-smoke commit -q --allow-empty -m "zweiter Commit (full-smoke)"; then
		echo "full-smoke: FEHLER — $kennung: der zweite Commit ist nicht entstanden — ohne ihn traegt die volle Range nichts." >&2
		exit 1
	fi
	# ZWEI KLONE DERSELBEN QUELLE, ein Unterschied: --depth 1. `file://` ist Pflicht — bei
	# einem lokalen Pfad ignoriert git die Tiefe und legt einen vollstaendigen Klon an.
	if ! git clone -q --depth 1 "file://$repo" "$klon"; then
		echo "full-smoke: FEHLER — $kennung: der flache Klon ist nicht entstanden." >&2
		exit 1
	fi
	if ! git clone -q "file://$repo" "$voll"; then
		echo "full-smoke: FEHLER — $kennung: der vollstaendige Klon ist nicht entstanden." >&2
		exit 1
	fi
	# Vorbedingung der Sonde: der flache Klon muss wirklich flach sein. Traegt er die
	# Historie, misst der naechste Schritt einen anderen Fall als den zugesagten.
	tiefe="$(git -C "$klon" rev-list --count HEAD)"
	if [ "$tiefe" -ne 1 ]; then
		echo "full-smoke: FEHLER — $kennung: der Klon der Tiefe 1 traegt $tiefe Commit(s), nicht 1 — die Sonde misst einen anderen Fall." >&2
		exit 1
	fi

	# (b) DER ANLASS, an BEIDEN history-lesenden Targets: eine aufloesbare, aber LEERE Range.
	waechter_bricht_ab "$klon" doc-immutable "HEAD..HEAD" "ist aufloesbar, aber LEER" "$kennung"
	waechter_bricht_ab "$klon" doc-commits "HEAD..HEAD" "ist aufloesbar, aber LEER" "$kennung"

	# (c) DIE GRENZE, benannt statt ueberdehnt: eine UNAUFLOESBARE Basis bricht ebenfalls ab
	# — hier deckt der Waechter nur dieselbe Klasse VOR dem teureren Image-Lauf; ohne ihn
	# faellt der Modul-Lauf selbst. Dieselbe Range dient unten als Gegenprobe auf dem
	# vollstaendigen Klon.
	waechter_bricht_ab "$klon" doc-immutable "HEAD~1..HEAD" "ist NICHT aufloesbar" "$kennung"

	# (d) OHNE DEN WAECHTER, an beiden history-lesenden Targets, weil die Zusage des Fragments
	# beide nennt — gefahren wird d-check.mk DIREKT (dieselbe Form wie `make smoke`,
	# `-f d-check.mk`), am VOLLSTAENDIGEN Klon, der die aufloesbare, aber leere Range ohne
	# unaufloesbare Vorfahren-Kette vorlegt. Die zwei Module unterscheiden sich am gepinnten
	# Stand: `doc-commits` (Modul `commits`) meldet "0 Befund(e)", Exit 0 — die Klasse, gegen
	# die der Waechter steht; `doc-immutable` (Modul `vcs`) bricht selbst mit "Range-Leerfall",
	# Exit 2 ab. Einzelheiten in den Koepfen der zwei Funktionen.
	blind_gruen_ohne_waechter "$voll" doc-commits "$kennung" "vollstaendigen Klon"
	leerfall_laut_ohne_waechter "$voll" doc-immutable "$kennung" "vollstaendigen Klon"

	# (e) DIE GEGENPROBE: derselbe Aufruf auf einem VOLLSTAENDIGEN Klon derselben Quelle,
	# mit der Range, die der flache Klon nicht aufloesen konnte. Er bleibt gruen — der
	# Waechter faerbt nichts rot, wo Historie da ist, und das Modul laeuft wirklich.
	local voll_out="" voll_rc=0 vollgrund="" vollflach=""
	voll_out="$( DCHECK_CARRIER="$dcheck_carrier" make --no-print-directory -C "$voll" doc-immutable RANGE=HEAD~1..HEAD 2>&1 )" || voll_rc=$?
	vollflach="$(tr -s '[:space:]' ' ' <<<"$voll_out")"
	if [ "$voll_rc" -ne 0 ]; then
		vollgrund="derselbe Aufruf endet auf dem vollstaendigen Klon mit Exit $voll_rc statt mit 0"
	elif ! grep -qF -- 'aufgeloest, 1 Commit(s) — OK' <<<"$vollflach"; then
		vollgrund="der Waechter meldet den aufgeloesten Lauf nicht"
	elif ! grep -qF -- 'Datei(en) geprüft' <<<"$vollflach"; then
		vollgrund="der Modul-Lauf fand nicht statt — das Gruen waere dann keines des Moduls"
	fi
	if [ -n "$vollgrund" ]; then
		echo "full-smoke: FEHLER — $kennung (vollstaendiger Klon): $vollgrund. Ausgabe:" >&2
		printf '%s\n' "$voll_out" >&2
		einordnen "make doc-immutable im vollstaendigen Klon ($kennung)" "$voll_out"
		exit 1
	fi
	echo "full-smoke: Gegenprobe ($kennung): dieselbe Range auf dem vollstaendigen Klon bleibt gruen —"
	grep -F -- 'aufgeloest, 1 Commit(s) — OK' <<<"$voll_out" | sed -n '1p' | sed 's/^/full-smoke:   /'
	grep -F -- 'Datei(en) geprüft' <<<"$voll_out" | sed -n '1p' | sed 's/^/full-smoke:   /'

	# (f) DIE VORBINDUNG UEBER EINEM d-check.mk OHNE ZIEL-DEFINITION, am gebootstrappten Baum:
	# die Vorbindungs-Zeile setzt voraus, dass das Ziel dort MIT REZEPT definiert ist. Die
	# fail-closed Zeile des Fragments haelt den Fall auf, in dem make allein den Waechter faehrt
	# und das Modul nicht (Exit 0). Verfaelscht wird die DEFINITION — die Ziel-Zeile umbenannt
	# bzw. ihr Rezept entfernt, die .PHONY-Marke bleibt stehen: geprueft ist die Definition mit
	# Rezept, nicht die Marke. Beide Richtungen ueber demselben Klon: mit verfaelschtem
	# d-check.mk der laute Abbruch, ueber dem unverfaelschten das Gruen aus (e) fuer
	# doc-immutable und der Modul-Lauf fuer doc-commits.
	cp "$voll/d-check.mk" "$voll/d-check.mk.orig"
	psed_i -E 's/^(doc-immutable|doc-commits):/doc-ohne-definition-\1:/' "$voll/d-check.mk"
	vorbindung_ohne_zieldefinition "$voll" doc-immutable "$kennung"
	vorbindung_ohne_zieldefinition "$voll" doc-commits "$kennung"
	# Zweiter Auslöser derselben Klasse: die Ziel-Zeile bleibt, ihr Rezept geht — an BEIDEN
	# Zielen, denn die Probe ist EINE Quelle und beide Aufrufer lesen sie.
	cp "$voll/d-check.mk.orig" "$voll/d-check.mk"
	psed_i '/^doc-immutable:/{
n
d
}' "$voll/d-check.mk"
	vorbindung_ohne_zieldefinition "$voll" doc-immutable "$kennung"
	cp "$voll/d-check.mk.orig" "$voll/d-check.mk"
	psed_i '/^doc-commits:/{
n
d
}' "$voll/d-check.mk"
	vorbindung_ohne_zieldefinition "$voll" doc-commits "$kennung"
	# Drittens die Randlage: dasselbe verfaelschte d-check.mk OHNE das Probe-Werkzeug im PATH.
	# Ein unbekannter Ausgang darf nicht in den permissiven Zweig fallen.
	cp "$voll/d-check.mk.orig" "$voll/d-check.mk"
	psed_i -E 's/^(doc-immutable|doc-commits):/doc-ohne-definition-\1:/' "$voll/d-check.mk"
	vorbindung_ohne_probewerkzeug "$voll" doc-immutable "$kennung"
	# Viertens die Zusage gegen den Aufruf: DOC_GATE_ZIEL=da auf der Kommandozeile setzt die
	# Entscheidung nicht ausser Kraft.
	vorbindung_gegen_die_kommandozeile "$voll" doc-immutable "$kennung"
	mv "$voll/d-check.mk.orig" "$voll/d-check.mk"
	vorbindung_mit_zieldefinition "$voll" doc-commits "$kennung"
}

vorlauf_waechter_im_ziel "$tmprepo" "golang"

# ZAEHNE zur Ortswahl aus slice-098 (AGENTS.md §3.6): dass die Feldliste DA ist, sagt noch
# nicht, dass das Doku-Gate des Ziels sie LIEST — genau das unterscheidet den geprueften
# Bereich von .harness/**, das die emittierte .d-check.yml ausnimmt. Ein toter relativer
# Verweis im Dokument MUSS das docs-check des Ziels roetten, und der Befund muss diese
# Datei nennen. Danach zuruecknehmen: die Datei ist konvergent, aber der Rest des Smokes
# laeuft auf dem heilen Stand (dieselbe Disziplin wie beim Arch-Gate-Zahn unten).
feld_doc="$tmprepo/$FELDLISTE_REL"
cp "$feld_doc" "$feld_doc.orig"
printf '\n[toter Verweis](./gibt-es-nicht.md)\n' >>"$feld_doc"
feldzahn_rc=0
feldzahn_out="$( DCHECK_CARRIER="$dcheck_carrier" make -C "$tmprepo" docs-check 2>&1 )" || feldzahn_rc=$?
mv "$feld_doc.orig" "$feld_doc"
if [ "$feldzahn_rc" -eq 0 ]; then
	echo "full-smoke: FEHLER — ein toter Verweis in $FELDLISTE_REL laesst das docs-check des Ziels GRUEN: das Dokument liegt ausserhalb des geprueften Bereichs (slice-098/AGENTS.md §3.6)." >&2
	printf '%s\n' "$feldzahn_out" >&2
	exit 1
fi
if ! grep -qE "$FELDLISTE_REL:[0-9]+.*target-missing" <<<"$feldzahn_out"; then
	echo "full-smoke: FEHLER — docs-check des Ziels rot, aber ohne Befund AUF der Feldliste (rot aus falschem Grund? slice-098). Ausgabe:" >&2
	printf '%s\n' "$feldzahn_out" >&2
	einordnen "make docs-check im Ziel (Feldlisten-Zahn)" "$feldzahn_out"
	exit 1
fi
echo "full-smoke: Feldlisten-Ortswahl belegt (toter Verweis im Dokument faerbt das docs-check des Ziels rot, danach zurueckgenommen):"
grep -E "$FELDLISTE_REL:[0-9]+" <<<"$feldzahn_out" | sed -n '1,2s/^/full-smoke:   /p'

# ZAEHNE zu den vier in der emittierten Konfiguration aktiven Modulen ids/matrix/spans/codepaths —
# SIEBEN Gegenbeispiele im gebootstrappten Ziel (AGENTS.md §3.6), nach derselben Form wie der
# Feldlisten-Zahn oben: Verletzung einschmuggeln -> docs-check MUSS roeten, MIT der
# benannten Befund-Art -> zurueckgenommen. matrix traegt vier gepruefte Aussagen und
# vier eigene Zaehne (matrix-forbidden abwaerts, matrix-downward, matrix-forbidden nach
# aussen, matrix-forbidden auf dem token: der Klasse adaptionsblock); ids traegt einen
# (ADR-Kennung), spans und codepaths je einen; eine Regel ohne eigenes Gegenbeispiel waere
# gelistet-aber-unbewacht. Die ZWEITE Richtung gehoert bei allen sieben dazu: dieselbe
# Verletzung MUSS unter dem AELTEREN modules: [links, anchors] gruen bleiben — sonst
# belegt der Zahn nur "irgendein Modul faengt es", nicht "ERST dieses Modul findet sie".
modul_zahn_alte_module_gruen() {
	local repo="$1" kennung="$2"
	local out="" rc=0
	cp "$repo/.d-check.yml" "$repo/.d-check.yml.zahn-bak"
	psed_i 's/^modules: \[.*\]$/modules: [links, anchors]/' "$repo/.d-check.yml"
	out="$( DCHECK_CARRIER="$dcheck_carrier" make -C "$repo" docs-check 2>&1 )" || rc=$?
	mv "$repo/.d-check.yml.zahn-bak" "$repo/.d-check.yml"
	if [ "$rc" -ne 0 ]; then
		echo "full-smoke: FEHLER — $kennung: dieselbe Verletzung faerbt auch unter dem VORHERIGEN modules: [links, anchors] rot — der Zahn belegt nicht, dass ERST das neue Modul sie findet (slice-073)." >&2
		printf '%s\n' "$out" >&2
		einordnen "make docs-check im Ziel unter modules: [links, anchors] ($kennung)" "$out"
		exit 1
	fi
}

# (1) matrix-forbidden: eine spec-straten -> adr Referenz (Referenz-Richtung SDP verboten).
matrix_doc="$tmprepo/spec/lastenheft.md"
matrix_adr="$tmprepo/docs/plan/adr/9999-smoke-zahn.md"
cp "$matrix_doc" "$matrix_doc.orig"
printf '# ADR-9999: Smoke-Zahn\n\n**Status:** Accepted\n\n## Kontext\n\nSmoke.\n' >"$matrix_adr"
psed_i '5a\
\
Siehe [ADR-9999](../docs/plan/adr/9999-smoke-zahn.md) fuer Kontext.
' "$matrix_doc"
matrixzahn_rc=0
matrixzahn_out="$( DCHECK_CARRIER="$dcheck_carrier" make -C "$tmprepo" docs-check 2>&1 )" || matrixzahn_rc=$?
if [ "$matrixzahn_rc" -eq 0 ]; then
	echo "full-smoke: FEHLER — matrix-Zahn: eine spec-straten->adr Referenz laesst docs-check im Ziel GRUEN: matrix nicht wirksam (slice-073/AGENTS.md §3.6)." >&2
	printf '%s\n' "$matrixzahn_out" >&2
	exit 1
fi
if ! grep -qE 'matrix-forbidden' <<<"$matrixzahn_out"; then
	echo "full-smoke: FEHLER — matrix-Zahn: docs-check im Ziel rot, aber ohne matrix-forbidden (rot aus falschem Grund? slice-073). Ausgabe:" >&2
	printf '%s\n' "$matrixzahn_out" >&2
	einordnen "make docs-check im Ziel (matrix-Zahn)" "$matrixzahn_out"
	exit 1
fi
echo "full-smoke: matrix-Zahn belegt (spec-straten->adr Referenz faerbt matrix im Ziel rot, danach zurueckgenommen):"
grep -E 'matrix-forbidden' <<<"$matrixzahn_out" | sed -n '1,2s/^/full-smoke:   /p'
modul_zahn_alte_module_gruen "$tmprepo" "matrix-Zahn"
mv "$matrix_doc.orig" "$matrix_doc"
rm -f "$matrix_adr"

# (2) matrix-downward: ein Abwaertslink Vertrag -> Technik INNERHALB der Spec-Straten
# (order:/direction: no-downward auf der spec-straten-Klasse).
matrixdown_doc="$tmprepo/spec/lastenheft.md"
cp "$matrixdown_doc" "$matrixdown_doc.orig"
psed_i '5a\
\
Siehe [spec/specification.md](specification.md) fuer Details (Abwaertslink, Zahn).
' "$matrixdown_doc"
matrixdownzahn_rc=0
matrixdownzahn_out="$( DCHECK_CARRIER="$dcheck_carrier" make -C "$tmprepo" docs-check 2>&1 )" || matrixdownzahn_rc=$?
if [ "$matrixdownzahn_rc" -eq 0 ]; then
	echo "full-smoke: FEHLER — matrix-downward-Zahn: ein Abwaertslink Vertrag->Technik laesst docs-check im Ziel GRUEN: order:/direction: nicht wirksam (slice-073/AGENTS.md §3.6)." >&2
	printf '%s\n' "$matrixdownzahn_out" >&2
	exit 1
fi
if ! grep -qE 'matrix-downward' <<<"$matrixdownzahn_out"; then
	echo "full-smoke: FEHLER — matrix-downward-Zahn: docs-check im Ziel rot, aber ohne matrix-downward (rot aus falschem Grund? slice-073). Ausgabe:" >&2
	printf '%s\n' "$matrixdownzahn_out" >&2
	einordnen "make docs-check im Ziel (matrix-downward-Zahn)" "$matrixdownzahn_out"
	exit 1
fi
echo "full-smoke: matrix-downward-Zahn belegt (Abwaertslink Vertrag->Technik faerbt matrix im Ziel rot, danach zurueckgenommen):"
grep -E 'matrix-downward' <<<"$matrixdownzahn_out" | sed -n '1,2s/^/full-smoke:   /p'
modul_zahn_alte_module_gruen "$tmprepo" "matrix-downward-Zahn"
mv "$matrixdown_doc.orig" "$matrixdown_doc"

# (2a) matrix-forbidden nach aussen: eine Referenz aus einem Spec-Stratum auf eine Datei
# ausserhalb der Spec (Klasse aussen, letzte Klasse im First-Match). Die Regel
# spec-straten -> adr oben deckt nur den Abwaerts-Fall; diese hier deckt jedes andere Ziel.
matrixaussen_doc="$tmprepo/spec/lastenheft.md"
cp "$matrixaussen_doc" "$matrixaussen_doc.orig"
psed_i '5a\
\
Siehe [README](../README.md) fuer den Ueberblick (Referenz nach aussen, Zahn).
' "$matrixaussen_doc"
matrixaussenzahn_rc=0
matrixaussenzahn_out="$( DCHECK_CARRIER="$dcheck_carrier" make -C "$tmprepo" docs-check 2>&1 )" || matrixaussenzahn_rc=$?
if [ "$matrixaussenzahn_rc" -eq 0 ]; then
	echo "full-smoke: FEHLER — matrix-aussen-Zahn: eine Referenz aus einem Spec-Stratum nach aussen laesst docs-check im Ziel GRUEN: die Klasse aussen ist nicht wirksam (AGENTS.md §3.6)." >&2
	printf '%s\n' "$matrixaussenzahn_out" >&2
	exit 1
fi
if ! grep -qE 'matrix-forbidden.*spec-straten . aussen' <<<"$matrixaussenzahn_out"; then
	echo "full-smoke: FEHLER — matrix-aussen-Zahn: docs-check im Ziel rot, aber ohne matrix-forbidden auf der Regel spec-straten -> aussen (rot aus falschem Grund?). Ausgabe:" >&2
	printf '%s\n' "$matrixaussenzahn_out" >&2
	einordnen "make docs-check im Ziel (matrix-aussen-Zahn)" "$matrixaussenzahn_out"
	exit 1
fi
echo "full-smoke: matrix-aussen-Zahn belegt (Referenz aus einem Spec-Stratum nach aussen faerbt matrix im Ziel rot, danach zurueckgenommen):"
grep -E 'matrix-forbidden' <<<"$matrixaussenzahn_out" | sed -n '1,2s/^/full-smoke:   /p'
modul_zahn_alte_module_gruen "$tmprepo" "matrix-aussen-Zahn"
mv "$matrixaussen_doc.orig" "$matrixaussen_doc"

# (3) id-unlinked: eine bare ADR-Kennung (kein Link) — link-policy: always verlangt einen
# klickbaren Verweis auch in Prosa.
ids_doc="$tmprepo/spec/lastenheft.md"
cp "$ids_doc" "$ids_doc.orig"
psed_i '5a\
\
Siehe ADR-9998 fuer Kontext (bare Kennung, kein Link).
' "$ids_doc"
idszahn_rc=0
idszahn_out="$( DCHECK_CARRIER="$dcheck_carrier" make -C "$tmprepo" docs-check 2>&1 )" || idszahn_rc=$?
if [ "$idszahn_rc" -eq 0 ]; then
	echo "full-smoke: FEHLER — ids-Zahn: eine bare ADR-Kennung laesst docs-check im Ziel GRUEN: ids nicht wirksam (slice-073/AGENTS.md §3.6)." >&2
	printf '%s\n' "$idszahn_out" >&2
	exit 1
fi
if ! grep -qE 'id-unlinked' <<<"$idszahn_out"; then
	echo "full-smoke: FEHLER — ids-Zahn: docs-check im Ziel rot, aber ohne id-unlinked (rot aus falschem Grund? slice-073). Ausgabe:" >&2
	printf '%s\n' "$idszahn_out" >&2
	einordnen "make docs-check im Ziel (ids-Zahn)" "$idszahn_out"
	exit 1
fi
echo "full-smoke: ids-Zahn belegt (bare ADR-Kennung faerbt ids im Ziel rot, danach zurueckgenommen):"
grep -E 'id-unlinked' <<<"$idszahn_out" | sed -n '1,2s/^/full-smoke:   /p'
modul_zahn_alte_module_gruen "$tmprepo" "ids-Zahn"
mv "$ids_doc.orig" "$ids_doc"

# (3a) matrix-forbidden auf einer baren MR-Kennung: das token: der Klasse adaptionsblock
# macht die blanke Kennung im Fliesstext zu einer Referenz. Ein ids-Muster leistete das
# auch, faerbte aber jedes frische Ziel rot: die emittierte harness/conventions.md nennt
# ihre eigenen Kennungen blank. Die Klasse aussen deckt Referenzen, nicht Kennungen.
matrixmr_doc="$tmprepo/spec/lastenheft.md"
cp "$matrixmr_doc" "$matrixmr_doc.orig"
psed_i '5a\
\
Siehe MR-001 fuer die Abweichung (bare Kennung, kein Link).
' "$matrixmr_doc"
matrixmrzahn_rc=0
matrixmrzahn_out="$( DCHECK_CARRIER="$dcheck_carrier" make -C "$tmprepo" docs-check 2>&1 )" || matrixmrzahn_rc=$?
if [ "$matrixmrzahn_rc" -eq 0 ]; then
	echo "full-smoke: FEHLER — matrix-MR-Zahn: eine bare MR-Kennung laesst docs-check im Ziel GRUEN: das token: der Klasse adaptionsblock ist nicht wirksam (AGENTS.md §3.6)." >&2
	printf '%s\n' "$matrixmrzahn_out" >&2
	exit 1
fi
if ! grep -qE 'MR-001.*matrix-forbidden' <<<"$matrixmrzahn_out"; then
	echo "full-smoke: FEHLER — matrix-MR-Zahn: docs-check im Ziel rot, aber ohne matrix-forbidden auf MR-001 (rot aus falschem Grund?). Ausgabe:" >&2
	printf '%s\n' "$matrixmrzahn_out" >&2
	einordnen "make docs-check im Ziel (matrix-MR-Zahn)" "$matrixmrzahn_out"
	exit 1
fi
echo "full-smoke: matrix-MR-Zahn belegt (bare MR-Kennung faerbt matrix im Ziel rot, danach zurueckgenommen):"
grep -E 'matrix-forbidden' <<<"$matrixmrzahn_out" | sed -n '1,2s/^/full-smoke:   /p'
modul_zahn_alte_module_gruen "$tmprepo" "matrix-MR-Zahn"
mv "$matrixmr_doc.orig" "$matrixmr_doc"

# (4) span-unclosed: ein nicht geschlossener Inline-Code-Span.
spans_doc="$tmprepo/spec/lastenheft.md"
cp "$spans_doc" "$spans_doc.orig"
printf '\nEin `ungeschlossener Code-Span.\n' >>"$spans_doc"
spanszahn_rc=0
spanszahn_out="$( DCHECK_CARRIER="$dcheck_carrier" make -C "$tmprepo" docs-check 2>&1 )" || spanszahn_rc=$?
if [ "$spanszahn_rc" -eq 0 ]; then
	echo "full-smoke: FEHLER — spans-Zahn: ein ungeschlossener Code-Span laesst docs-check im Ziel GRUEN: spans nicht wirksam (slice-073/AGENTS.md §3.6)." >&2
	printf '%s\n' "$spanszahn_out" >&2
	exit 1
fi
if ! grep -qE 'span-unclosed' <<<"$spanszahn_out"; then
	echo "full-smoke: FEHLER — spans-Zahn: docs-check im Ziel rot, aber ohne span-unclosed (rot aus falschem Grund? slice-073). Ausgabe:" >&2
	printf '%s\n' "$spanszahn_out" >&2
	einordnen "make docs-check im Ziel (spans-Zahn)" "$spanszahn_out"
	exit 1
fi
echo "full-smoke: spans-Zahn belegt (ungeschlossener Code-Span faerbt spans im Ziel rot, danach zurueckgenommen):"
grep -E 'span-unclosed' <<<"$spanszahn_out" | sed -n '1,2s/^/full-smoke:   /p'
modul_zahn_alte_module_gruen "$tmprepo" "spans-Zahn"
mv "$spans_doc.orig" "$spans_doc"

# (5) codepath-missing: ein Inline-Code-Pfad unter einer der roots, dessen Ziel es nicht gibt.
codepaths_doc="$tmprepo/spec/lastenheft.md"
cp "$codepaths_doc" "$codepaths_doc.orig"
printf '\nDie Festlegung steht in %s (erfundener Pfad, Zahn).\n' "\`docs/zahn-nicht-vorhanden.md\`" >>"$codepaths_doc"
codepathszahn_rc=0
codepathszahn_out="$( DCHECK_CARRIER="$dcheck_carrier" make -C "$tmprepo" docs-check 2>&1 )" || codepathszahn_rc=$?
if [ "$codepathszahn_rc" -eq 0 ]; then
	echo "full-smoke: FEHLER — codepaths-Zahn: ein Inline-Code-Pfad ohne Ziel laesst docs-check im Ziel GRUEN: codepaths nicht wirksam (AGENTS.md §3.6)." >&2
	printf '%s\n' "$codepathszahn_out" >&2
	exit 1
fi
if ! grep -qE 'docs/zahn-nicht-vorhanden\.md.*codepath-missing' <<<"$codepathszahn_out"; then
	echo "full-smoke: FEHLER — codepaths-Zahn: docs-check im Ziel rot, aber ohne codepath-missing auf dem erfundenen Pfad (rot aus falschem Grund?). Ausgabe:" >&2
	printf '%s\n' "$codepathszahn_out" >&2
	einordnen "make docs-check im Ziel (codepaths-Zahn)" "$codepathszahn_out"
	exit 1
fi
echo "full-smoke: codepaths-Zahn belegt (Inline-Code-Pfad ohne Ziel faerbt codepaths im Ziel rot, danach zurueckgenommen):"
grep -E 'codepath-missing' <<<"$codepathszahn_out" | sed -n '1,2s/^/full-smoke:   /p'
modul_zahn_alte_module_gruen "$tmprepo" "codepaths-Zahn"
mv "$codepaths_doc.orig" "$codepaths_doc"

# slice-099 (LH-FA-17 §Leser und LH-FA-16 §Aufbewahrung / ADR-0022 Festlegung 8 und 6 Stueck 2):
# DER LESER LAEUFT IM ZIEL UEBER DESSEN EIGENEM BESTAND, UND DAS AUFRAEUM-KOMMANDO IST DA.
#
# Nur ein echter Lauf kann das zeigen. Ein Go-Waechter misst den Text des Fragments; ob
# das gebootstrappte Repo mit `make span-report` wirklich beim Leser ankommt, entscheidet
# die Kette Aggregator -> Fragment -> abgelegter Traeger -> Bestand, und die gibt es nur
# hier. Der GRUND-SATZ hat aus demselben Grund keinen Go-Waechter: die Zusage ist, dass
# ein Adopter ihn in seinem Repo liest.
#
# VIER SCHRITTE, VIER AUSSAGEN:
#   (a) das `gates` des Ziels haengt an keinem der beiden Ziele — gemessen an SEINER
#       Kette (make -n), nicht an unserer Vorstellung davon,
#   (b) ueber dem Bestand aus dem Bash-Span UND einem zweiten, eigens erzeugten
#       Agenten-Span ohne Zaehler (slice-071 DoD (2)) nennt der Leser seine ABDECKUNG
#       ZUERST, weist KEINE Bilanz aus und nennt den GRUND seiner Leere — den
#       Mechanik-Satz traegt hier genau die Lage MIT Agenten-Lauf, nicht die aus dem
#       Bash-Span allein,
#   (c) das Fragment sagt, was es nicht zusagt: ohne Aufruf waechst der Bestand
#       unbegrenzt,
#   (d) `make span-clean` entfernt den Bestand und meldet das GETANE — ueber einem
#       Bestand ebenso wie im zweiten Lauf ueber der bereits geraeumten Leere —, und
#       danach meldet der Leser, dass der Ablageort NICHT EXISTIERT (slice-071
#       DoD (1)) — nicht dieselbe Meldung wie in (b).
#
# Rot-Gegenbeispiel: test/mutations/176 nimmt den Grund-Satz aus der Ausgabe;
# test/mutations/491-494 pruefen die drei slice-071-Lagen auf Go-Test-Ebene.
leser_und_aufraeumen_im_ziel() {
	local repo="$1" kennung="$2"
	local spans="$repo/.harness/state/spans"
	local frag="$repo/harness/mk/erfassung.mk"
	local grund="Die Verbrauchs-Zaehler kommen aus der Mechanik des Agenten-Werkzeugs nicht"

	# (a) Die Kette DES ZIELS. `make -n` druckt, was `gates` faehrt, ohne es zu fahren.
	local kette_out="" kette_rc=0
	kette_out="$( make --no-print-directory -C "$repo" -n gates 2>&1 )" || kette_rc=$?
	if [ "$kette_rc" -ne 0 ]; then
		echo "full-smoke: FEHLER — $kennung: die gates-Kette des Ziels ist nicht lesbar (make -n gates, Exit $kette_rc):" >&2
		printf '%s\n' "$kette_out" >&2
		exit 1
	fi
	if grep -qE 'span-(report|clean)' <<<"$kette_out"; then
		echo "full-smoke: FEHLER — $kennung: die gates-Kette des Ziels nennt span-report/span-clean — ein Gate ueber einem Bericht ist eines ueber leerem Pruefbereich (LH-QA-01, slice-099)." >&2
		grep -nE 'span-(report|clean)' <<<"$kette_out" >&2
		exit 1
	fi

	# (b) Der Leser ueber dem echten Bestand des Ziels.
	if [ -z "$(find "$spans" -name '*.jsonl' -type f 2>/dev/null | head -n 1)" ]; then
		echo "full-smoke: FEHLER — $kennung: kein Bestand im Ziel, bevor der Leser laeuft — dieser Zahn misst dann den leeren Fall (slice-099)." >&2
		exit 1
	fi
	# slice-071 DoD (2): der GRUND-Satz gilt NUR ueber einem Bestand MIT Agenten-Laeufen
	# und ohne Zaehler. Der Bash-Span oben allein traegt keinen Agenten-Lauf (tool !=
	# Agent) und waere jetzt die ANDERE, neu abgetrennte Lage (kein Agent lief). Ein
	# zweiter, echter Hook-Aufruf mit `tool_name":"Agent"` und OHNE `tool_response`
	# legt genau den Fall an, den der Grund-Satz beschreibt: ein echter Agenten-Lauf,
	# dessen Zaehler die Mechanik nicht liefert. Ohne diesen Zusatz misst dieser
	# Schritt die Lage, die DoD (2) gerade abtrennt, statt die, die den Satz noch
	# traegt (harness/mk/erfassung.mk lebt davon unberuehrt: der Grund-Satz steht
	# dort, nicht hier).
	local wrapper="$repo/.claude/hooks/span-emit.sh"
	local agent_payload="{\"hook_event_name\":\"PostToolUse\",\"tool_name\":\"Agent\",\"tool_use_id\":\"tu_fs_agent\",\"session_id\":\"${kennung}agent\"}"
	local agent_out="" agent_rc=0
	agent_out="$( cd "$repo" && CLAUDE_PROJECT_DIR="$repo" bash "$wrapper" <<<"$agent_payload" )" || agent_rc=$?
	if [ "$agent_rc" -ne 0 ] || [ -n "$agent_out" ]; then
		echo "full-smoke: FEHLER — $kennung: der zweite Erfassungs-Hook (Agent, ohne Zaehler) endete mit Exit $agent_rc oder schrieb auf stdout — [$agent_out] (slice-071)." >&2
		exit 1
	fi
	local bericht="" bericht_rc=0
	bericht="$( make --no-print-directory -C "$repo" span-report 2>&1 )" || bericht_rc=$?
	if [ "$bericht_rc" -ne 0 ]; then
		echo "full-smoke: FEHLER — $kennung: make span-report im Ziel endet mit Exit $bericht_rc — ein Bericht faerbt nichts rot (slice-099):" >&2
		printf '%s\n' "$bericht" >&2
		einordnen "make span-report im Ziel ($kennung)" "$bericht"
		exit 1
	fi
	local erste
	erste="$(sed -n '1p' <<<"$bericht")"
	case "$erste" in
	Abdeckung:*) ;;
	*)
		echo "full-smoke: FEHLER — $kennung: der Leser nennt seine Abdeckung nicht ZUERST; erste Zeile: [$erste] (LH-FA-17 §Leser, slice-099)." >&2
		printf '%s\n' "$bericht" >&2
		exit 1
		;;
	esac
	# Leerraum-normalisiert, damit der Zeilenumbruch der Ausgabe den Vergleich nicht traegt.
	local flach
	flach="$(tr -s '[:space:]' ' ' <<<"$bericht")"
	if ! grep -qF -- "$grund" <<<"$flach"; then
		echo "full-smoke: FEHLER — $kennung: der Leser meldet seine Leere OHNE ihren Grund — die Abdeckungs-Zeile nennt einen Zustand, erst der Satz nennt die Grenze (ADR-0021 Folgepflicht 6, slice-099). Ausgabe:" >&2
		printf '%s\n' "$bericht" >&2
		exit 1
	fi
	if ! grep -qF -- "Keine Bilanz:" <<<"$flach"; then
		echo "full-smoke: FEHLER — $kennung: der Leser sagt nicht, dass er keine Bilanz ausweist (slice-099). Ausgabe:" >&2
		printf '%s\n' "$bericht" >&2
		exit 1
	fi
	if grep -qF -- "Groesste Rolle" <<<"$flach"; then
		echo "full-smoke: FEHLER — $kennung: der Leser weist ueber einem Bestand OHNE Verbrauchs-Zaehler eine Bilanz aus (slice-099). Ausgabe:" >&2
		printf '%s\n' "$bericht" >&2
		exit 1
	fi

	# (c) Die Nicht-Zusage steht im Ziel geschrieben, nicht nur in unserem Kopf.
	if [ ! -f "$frag" ]; then
		echo "full-smoke: FEHLER — $kennung: das Aufraeum- und Berichts-Fragment fehlt im Ziel (harness/mk/erfassung.mk, slice-099)." >&2
		exit 1
	fi
	local fragflach
	fragflach="$(tr -s '[:space:]' ' ' <"$frag")"
	if ! grep -qF -- "OHNE DIESEN AUFRUF WAECHST DER BESTAND UNBEGRENZT." <<<"$fragflach"; then
		echo "full-smoke: FEHLER — $kennung: das Ziel sagt nicht, dass sein Bestand ohne den Aufruf unbegrenzt waechst (LH-FA-16 §Aufbewahrung, slice-099)." >&2
		exit 1
	fi

	# (d) Aufraeumen — ausdruecklich, und danach ist der Bestand weg. Das Ziel meldet, was
	# es GETAN hat: die zwei Laeufe unten pruefen dieselbe Meldung je einmal ueber einem
	# Bestand und ueber der bereits geraeumten Leere.
	local clean_out="" clean_rc=0
	clean_out="$( make --no-print-directory -C "$repo" span-clean 2>&1 )" || clean_rc=$?
	if [ "$clean_rc" -ne 0 ] || [ -e "$spans" ]; then
		echo "full-smoke: FEHLER — $kennung: make span-clean endet mit Exit $clean_rc oder laesst den Bestand liegen (slice-099):" >&2
		printf '%s\n' "$clean_out" >&2
		exit 1
	fi
	if ! grep -qF -- "entfernt" <<<"$clean_out"; then
		echo "full-smoke: FEHLER — $kennung: make span-clean meldet nicht, was es getan hat (slice-leser-und-aufraeum-waechter-decken-was-sie-sagen). Ausgabe:" >&2
		printf '%s\n' "$clean_out" >&2
		exit 1
	fi
	local clean_out2="" clean_rc2=0
	clean_out2="$( make --no-print-directory -C "$repo" span-clean 2>&1 )" || clean_rc2=$?
	if [ "$clean_rc2" -ne 0 ] || [ -e "$spans" ]; then
		echo "full-smoke: FEHLER — $kennung: der zweite span-clean-Lauf ueber bereits leerem Bestand endet mit Exit $clean_rc2 oder legt den Bestand wieder an (slice-leser-und-aufraeum-waechter-decken-was-sie-sagen):" >&2
		printf '%s\n' "$clean_out2" >&2
		exit 1
	fi
	if ! grep -qF -- "entfernt" <<<"$clean_out2"; then
		echo "full-smoke: FEHLER — $kennung: der zweite span-clean-Lauf ueber bereits leerem Bestand meldet nicht, was er getan hat (slice-leser-und-aufraeum-waechter-decken-was-sie-sagen). Ausgabe:" >&2
		printf '%s\n' "$clean_out2" >&2
		exit 1
	fi
	local leer="" leer_rc2=0
	leer="$( make --no-print-directory -C "$repo" span-report 2>&1 )" || leer_rc2=$?
	local leerflach
	leerflach="$(tr -s '[:space:]' ' ' <<<"$leer")"
	# ZWEI BEDINGUNGEN, ZWEI MELDUNGEN: ein Absturz des Berichts und eine Ausgabe ohne
	# die Leere-Meldung sind verschiedene Fehler, und eine gemeinsame Kopfzeile waere in
	# einem der beiden Faelle die falsche Begruendung.
	if [ "$leer_rc2" -ne 0 ]; then
		echo "full-smoke: FEHLER — $kennung: make span-report ueber dem geraeumten Bestand endet mit Exit $leer_rc2 — ein Bericht faerbt nichts rot (slice-099):" >&2
		printf '%s\n' "$leer" >&2
		einordnen "make span-report ueber dem geraeumten Bestand ($kennung)" "$leer"
		exit 1
	fi
	if ! grep -qF -- "Kein Bestand:" <<<"$leerflach"; then
		echo "full-smoke: FEHLER — $kennung: ueber dem geraeumten Bestand meldet der Leser nicht dessen Leere (slice-099):" >&2
		printf '%s\n' "$leer" >&2
		exit 1
	fi
	# slice-071 DoD (1): NACH span-clean existiert der Ablageort selbst nicht mehr
	# (rm -rf) — das ist die ERSTE der drei Leeren, nicht die zweite (vorhanden, aber
	# leer). Beide teilen das Literal "Kein Bestand:"; erst dieser Satz unterscheidet
	# sie im Text.
	if ! grep -qF -- "existiert nicht" <<<"$leerflach"; then
		echo "full-smoke: FEHLER — $kennung: nach span-clean sagt der Leser nicht, dass der Ablageort nicht EXISTIERT — er meldet dann die Lage eines vorhandenen, leeren Ablageorts (slice-071 DoD (1)):" >&2
		printf '%s\n' "$leer" >&2
		exit 1
	fi
	if grep -qF -- "$grund" <<<"$leerflach"; then
		echo "full-smoke: FEHLER — $kennung: der LEERE Bestand bekommt die Begruendung des zaehlerlosen — ohne Zeile gibt es nichts, was Zaehler tragen koennte (slice-099):" >&2
		printf '%s\n' "$leer" >&2
		exit 1
	fi

	# (e) DIE VIERTE LAGE, und sie liegt VOR den drei Lagen des Lesers: der Traeger
	# fehlt. Dann startet das Fragment das Go-Programm gar nicht — es meldet die
	# Abwesenheit selbst, statt auf ein fehlendes Programm zu zeigen (LH-QA-01). Ein
	# frischer Klon des Adopter-Repos ist genau dieser Fall.
	#
	# NUR HIER MESSBAR: die Schleife liegt im Makefile-Rezept, kein Go-Test faehrt make.
	# Der Traeger wird beiseitegelegt und danach zurueckgeholt — dieselbe Disziplin wie
	# bei den uebrigen Zaehne-Beweisen.
	#
	# Der ZWEITE Satz ist der tragende: ohne ihn liest ein Adopter die Stille als Aussage
	# ueber seinen Bestand, waehrend sie eine ueber den Leser ist.
	# Rot-Gegenbeispiel: test/mutations/186-bericht-ohne-leser-schweigt-falsch.sh.
	local carrier="$repo/.harness/state/bin/ai-harness-init"
	if [ ! -x "$carrier" ]; then
		echo "full-smoke: FEHLER — $kennung: der Traeger liegt nicht, bevor er beiseitegelegt wird — dieser Zahn misst dann den falschen Zweig (slice-099)." >&2
		exit 1
	fi
	mv "$carrier" "$carrier.beiseite"
	local ohne="" ohne_rc=0
	ohne="$( make --no-print-directory -C "$repo" span-report 2>&1 )" || ohne_rc=$?
	mv "$carrier.beiseite" "$carrier"
	if [ "$ohne_rc" -ne 0 ]; then
		echo "full-smoke: FEHLER — $kennung: ohne Traeger endet make span-report mit Exit $ohne_rc — ein fehlender Leser ist kein Fehler des Repos (slice-099):" >&2
		printf '%s\n' "$ohne" >&2
		einordnen "make span-report ohne Traeger ($kennung)" "$ohne"
		exit 1
	fi
	local ohneflach fehlt="" satz
	ohneflach="$(tr -s '[:space:]' ' ' <<<"$ohne")"
	for satz in "der Traeger liegt nicht" \
	            "das ist KEINE Aussage ueber den Bestand, sondern ueber den Leser" \
	            "ein erneuter Lauf des Werkzeugs legt ihn wieder ab"; do
		grep -qF -- "$satz" <<<"$ohneflach" || fehlt="$fehlt [$satz]"
	done
	if [ -n "$fehlt" ]; then
		echo "full-smoke: FEHLER — $kennung: ohne Traeger sagt make span-report nicht, was fehlt und was das NICHT heisst:$fehlt (slice-099). Ausgabe:" >&2
		printf '%s\n' "$ohne" >&2
		exit 1
	fi
	if grep -qF -- "Abdeckung:" <<<"$ohneflach"; then
		echo "full-smoke: FEHLER — $kennung: ohne Traeger meldet make span-report eine Abdeckung — dann laeuft ein Leser, den es nicht gibt (slice-099):" >&2
		printf '%s\n' "$ohne" >&2
		exit 1
	fi
	echo "full-smoke: Leser + Aufraeum-Kommando im Ziel ($kennung): Abdeckung zuerst, keine Bilanz, Grund genannt; span-clean raeumt; der geraeumte Bestand meldet seine eigene Leere, und ohne Traeger meldet das Ziel den fehlenden Leser."
}

# LH-FA-15 (Kriterien "Rolle besetzt" und "Rolle wird abgeleitet", erster Teil): der
# ABGELEGTE Traeger leitet die Rolle im Ziel ab. Typ-Namen kommen aus den im Ziel
# emittierten Rollen-Typ-Dateien (`name:`), nicht aus einer Liste im Skript; dazu
# `general-purpose` und ein fremder Typ (Kennzeichnung `nicht bekannt: agent_type` = unbekannt, nie rollenlos). Je Payload
# ein eigener Strom (session_id). Grenze: ein synthetischer Payload zeigt die Ableitung
# des Emitters, nicht ob das Agenten-Werkzeug `agent_type` so setzt (kein Claude-Code-Lauf
# im Ziel).
# TEILABDECKUNG von LH-FA-15: gemessen sind "Rolle besetzt" und "unbekannt traegt die Kennzeichnung".
# NICHT gemessen sind die Rolle aus tool_response.agentType und die Lesevorschrift; im E2E
# traegt sie kein Waechter. Die Ableitung aus agentType deckt allein der Go-Test in
# internal/span/response_test.go (Pfad tool_response.agentType, nie tool_input.subagent_type).
# VOLLZAEHLIGKEIT: die Zahl der emittierten Typ-Dateien gleicht der Zahl der Typ-Quellen
# dieses Repos (internal/emit/templates/agents/*.md, dieselbe Quelle wie
# rollen_typen_im_ziel), ohne Namen im Skript; ein Ziel mit weniger Typen faellt.
# Rot-Gegenbeispiel: agentRole (internal/span/emit.go) verfaelscht; eine gekuerzte
# Typ-Liste im Ziel.
rolle_im_ziel() {
	local repo="$1" kennung="$2"
	local wrapper="$repo/.claude/hooks/span-emit.sh"
	local f name n=0 erwartet typ sess out rc zeile soll=0
	local -a faelle=()
	for f in "$HIER/../../internal/emit/templates/agents"/*.md; do
		[ -f "$f" ] && soll=$((soll + 1))
	done
	if [ "$soll" -eq 0 ]; then
		echo "full-smoke: FEHLER — $kennung: keine Rollen-Typ-Quellen unter internal/emit/templates/agents/ — LH-FA-15 hat keine Soll-Zahl." >&2
		exit 1
	fi
	for f in "$repo"/.claude/agents/*.md; do
		name="$(sed -n 's/^name:[[:space:]]*//p' "$f" | head -n 1 | tr -d '[:space:]')"
		if [ -z "$name" ]; then
			echo "full-smoke: FEHLER — $kennung: Rollen-Typ-Datei $f ohne 'name:' — LH-FA-15 (Rolle besetzt) hat keinen Typ-Namen zum Messen." >&2
			exit 1
		fi
		faelle+=("$name:$name")
	done
	if [ "${#faelle[@]}" -eq 0 ]; then
		echo "full-smoke: FEHLER — $kennung: keine Rollen-Typ-Datei unter .claude/agents/ im Ziel — LH-FA-15 (Rolle besetzt) misst sonst den leeren Fall." >&2
		exit 1
	fi
	if [ "${#faelle[@]}" -ne "$soll" ]; then
		echo "full-smoke: FEHLER — $kennung: LH-FA-15: das Ziel emittiert ${#faelle[@]} Rollen-Typ-Dateien, die Quelle fuehrt $soll — 'jeder emittierte Rollen-Typ' misst sonst eine Teilmenge." >&2
		exit 1
	fi
	faelle+=("general-purpose:nicht bekannt: agent_type" "kein-rollen-typ:nicht bekannt: agent_type")
	for typ in "${faelle[@]}"; do
		name="${typ%%:*}"
		erwartet="${typ#*:}"
		n=$((n + 1))
		sess="${kennung}rolle$n"
		out="" rc=0
		out="$( cd "$repo" && CLAUDE_PROJECT_DIR="$repo" bash "$wrapper" <<<"{\"hook_event_name\":\"PostToolUse\",\"tool_name\":\"Bash\",\"tool_use_id\":\"tu_rolle$n\",\"session_id\":\"$sess\",\"agent_type\":\"$name\",\"tool_input\":{\"command\":\"make gates\"}}" )" || rc=$?
		if [ "$rc" -ne 0 ] || [ -n "$out" ]; then
			echo "full-smoke: FEHLER — $kennung: der Erfassungs-Hook mit agent_type=$name endete mit Exit $rc oder schrieb auf stdout [$out] (LH-FA-15)." >&2
			exit 1
		fi
		zeile="$(cat "$repo/.harness/state/spans/$sess.jsonl" 2>/dev/null || true)"
		if ! grep -qF -- "\"agent_type\":\"$name\"" <<<"$zeile" || ! grep -qF -- "\"agent_role\":\"$erwartet\"" <<<"$zeile"; then
			echo "full-smoke: FEHLER — $kennung: LH-FA-15: bei agent_type=$name erwartet die Span-Zeile des abgelegten Traegers \"agent_role\":\"$erwartet\" (die Kennzeichnung heisst unbekannt, nie rollenlos) — Zeile: [$zeile]" >&2
			exit 1
		fi
	done
	echo "full-smoke: Rolle im Ziel ($kennung): $n Payloads ueber den Wrapper — jeder emittierte Rollen-Typ traegt seinen Namen als agent_role, general-purpose und ein fremder Typ die Kennzeichnung \"nicht bekannt: agent_type\" (LH-FA-15)."
}

# slice-096 (LH-FA-10 / ADR-0022 Festlegung 1 und 5): DER TRAEGER LIEGT IM ZIEL.
# Der Nachbau dessen, was `make span-check` fuer den DOGFOOD leistet — am gebootstrappten
# ZIEL und ueber den Weg, den das Agenten-Werkzeug dort wirklich nimmt:
#   (a) der Traeger liegt im gitignorierten Zustands-Bereich und ist ausfuehrbar,
#   (b) die emittierte .claude/settings.json ruft den WRAPPER, nie den Traeger direkt —
#       eine Konfiguration, die direkt auf den gitignorierten Ort zeigte, waere ein Hook
#       auf ein fehlendes Programm, sobald ein frischer Klon ihn nicht mitbringt,
#   (c) der Wrapper erzeugt aus einer synthetischen Payload einen Span mit der VOLLEN
#       Pflicht-Spalte (spec/spezifikation.md §5) — nicht mit einer Auswahl,
#   (d) `git check-ignore` IM ZIEL bestaetigt dessen Ablageort: ein Span im getrackten
#       Baum verschoebe dort den working-tree-hash bei jedem Tool-Call (MR-003),
#   (e) ohne Traeger schweigt der Wrapper und endet mit 0 — der Fall des frischen Klons.
#
# Nur der ECHTE Lauf kann das zeigen: das laufende Bild eines Go-Testlaufs ist das
# Test-Binary und taugt nicht als Traeger. Aufgerufen wird die Pruefung fuer BEIDE
# Bootstrap-Varianten — die Erfassung ist sprach-agnostisch, ein Zahn in nur einer
# Variante belegte das nicht.
#
# Rot-Gegenbeispiel: test/mutations/160 legt den Traeger ohne Ausfuehrungsrecht ab.
traeger_im_ziel() {
	local repo="$1" kennung="$2"
	local carrier="$repo/.harness/state/bin/ai-harness-init"
	local wrapper="$repo/.claude/hooks/span-emit.sh"

	if [ ! -x "$carrier" ]; then
		echo "full-smoke: FEHLER — $kennung: der Traeger fehlt oder ist nicht ausfuehrbar (.harness/state/bin/ai-harness-init) — der Hook startet ihn je Tool-Call (slice-096)." >&2
		exit 1
	fi
	if [ ! -x "$wrapper" ]; then
		echo "full-smoke: FEHLER — $kennung: der Hook-Wrapper fehlt oder ist nicht ausfuehrbar (.claude/hooks/span-emit.sh) — er entsteht mit dem Traeger (slice-096)." >&2
		exit 1
	fi
	local hook_missing="" marker
	for marker in '"PostToolUse"' '"PostToolUseFailure"' '"SubagentStart"' '.claude/hooks/span-emit.sh'; do
		if ! grep -qF -- "$marker" "$repo/.claude/settings.json"; then
			hook_missing="$hook_missing [$marker]"
		fi
	done
	if [ -n "$hook_missing" ]; then
		echo "full-smoke: FEHLER — $kennung: die emittierte settings.json traegt den Erfassungs-Eintrag nicht:$hook_missing (slice-096)." >&2
		exit 1
	fi
	if grep -qF -- '.harness/state/bin' "$repo/.claude/settings.json"; then
		echo "full-smoke: FEHLER — $kennung: settings.json zeigt DIREKT auf den gitignorierten Ablageort statt auf den Wrapper (LH-QA-01)." >&2
		exit 1
	fi

	# Eigener Strom-Name je Variante, damit die zwei Laeufe einander nie ueberschreiben.
	local stream="fullsmoke$kennung"
	local payload="{\"hook_event_name\":\"PostToolUse\",\"tool_name\":\"Bash\",\"tool_use_id\":\"tu_fs\",\"session_id\":\"$stream\",\"tool_input\":{\"command\":\"make gates\"}}"
	local span_out="" span_rc=0
	span_out="$( cd "$repo" && CLAUDE_PROJECT_DIR="$repo" bash "$wrapper" <<<"$payload" )" || span_rc=$?
	if [ "$span_rc" -ne 0 ]; then
		echo "full-smoke: FEHLER — $kennung: der Erfassungs-Hook endete mit Exit $span_rc — ein Nicht-Null-Hook blockt den Tool-Call, den er beobachten soll (ADR-0011 Festlegung 6)." >&2
		exit 1
	fi
	if [ -n "$span_out" ]; then
		echo "full-smoke: FEHLER — $kennung: der Erfassungs-Hook schrieb auf stdout — dort liegt der Entscheidungs-Kanal: [$span_out]" >&2
		exit 1
	fi
	local file=".harness/state/spans/$stream.jsonl"
	if [ ! -s "$repo/$file" ]; then
		echo "full-smoke: FEHLER — $kennung: kein Span im Ziel ($file fehlt oder ist leer) — der abgelegte Traeger schreibt nicht (LH-FA-10 Happy Path)." >&2
		exit 1
	fi
	# Die VOLLE Pflicht-Spalte, dieselbe Liste wie in harness/tools/span-check.sh: eine
	# Auswahl liesse ausgerechnet die Felder ungeprueft, die zuletzt hinzukamen.
	local line feld
	line="$(cat "$repo/$file")"
	for feld in '"seq":1' '"ts":' '"event":' '"tool":"Bash"' '"tool_use_id":"tu_fs"' \
	            '"session":' '"agent":' '"agent_type":' '"agent_role":' '"slice":' '"requirement":' \
	            '"adr":' '"branch":' '"commit":' '"status":"ok"' '"program":"make"'; do
		if ! grep -qF -- "$feld" <<<"$line"; then
			echo "full-smoke: FEHLER — $kennung: Pflichtfeld fehlt im Span des Ziels: $feld — $line" >&2
			exit 1
		fi
	done
	if ! ( cd "$repo" && git check-ignore -q "$file" ); then
		echo "full-smoke: FEHLER — $kennung: der Span liegt im GETRACKTEN Baum des Ziels ($file) — jeder Tool-Call verschoebe dort den working-tree-hash (MR-003)." >&2
		exit 1
	fi
	# slice-098: hier — und nur hier — liegt eine ECHTE Span-Zeile des Ziels vor. Der
	# Abgleich mit der Feldliste gehoert deshalb an diese Stelle, statt eine zweite Zeile
	# eigens dafuer zu erzeugen.
	feldliste_deckt_die_zeile "$repo" "$kennung" "$line"
	# slice-099: hier liegt ein ECHTER Bestand des Ziels — genau der Gegenstand, ueber
	# dem der emittierte Leser laufen soll. Er raeumt am Ende auf; danach ist der
	# Bestand weg, und der Rest dieser Funktion braucht ihn nicht mehr.
	leser_und_aufraeumen_im_ziel "$repo" "$kennung"
	# LH-FA-15: der Leser hat den Bestand geraeumt; die Rolle bekommt eigene Stroeme.
	rolle_im_ziel "$repo" "$kennung"

	# (e) Ohne Traeger schweigt der Wrapper. Danach zuruecknehmen — der Rest des Smokes
	# laeuft auf dem heilen Stand (dieselbe Disziplin wie bei den Zaehne-Beweisen unten).
	mv "$carrier" "$carrier.beiseite"
	local leer_out="" leer_rc=0
	leer_out="$( cd "$repo" && CLAUDE_PROJECT_DIR="$repo" bash "$wrapper" <<<"$payload" 2>&1 )" || leer_rc=$?
	mv "$carrier.beiseite" "$carrier"
	if [ "$leer_rc" -ne 0 ] || [ -n "$leer_out" ]; then
		echo "full-smoke: FEHLER — $kennung: ohne Traeger endet der Wrapper mit Exit $leer_rc und der Ausgabe [$leer_out] — er soll schweigen und mit 0 enden (slice-096)." >&2
		exit 1
	fi
	rm -rf "${repo:?}/.harness/state/spans"
	echo "full-smoke: OK — $kennung: Traeger + Wrapper + Hook-Eintrag liegen im Ziel; der Hook schrieb einen Span mit voller Pflicht-Spalte an einem git-ignorierten Ort und schweigt ohne Traeger."
}

traeger_im_ziel "$tmprepo" "golang"

# --- Archivierung: das gebootstrappte Ziel erreicht das Unterkommando ---------------
echo "full-smoke: Archivierung im Ziel — Sperren, Vollzug, Fehlt-Fall und Schluessel altbestand ..."
#
# WAS DIE GO-STUFE NICHT SIEHT: sie liest den TEXT des emittierten Fragments. Ob ein
# `make`-Aufruf im gebootstrappten Repo wirklich beim Unterkommando des abgelegten
# Traegers ankommt, entscheidet die Kette Aggregator -> Fragment -> Traeger ->
# vendored Stub-Vorlage — und die gibt es nur hier (ADR-0033 Folgepflicht 8).
#
# DIE AUSSAGEN DIESES ABSCHNITTS, in der Reihenfolge, in der er sie faehrt:
#   (a) die zwei fail-closed-Sperren `[untergrenze]` und `[haenger]` aus
#       internal/archive erreichen den Aufruf: ueber einem Bestand, der beide
#       ausloest, endet `make archive-welle` nicht erfolgreich und schreibt nichts.
#       Der Exit-Code des Traegers ist hier NICHT lesbar — `make` gibt fuer ein
#       fehlgeschlagenes Rezept immer 2 zurueck —, die zwei Sperren stehen darum
#       in der Ausgabe,
#   (b) ueber demselben Bestand ohne die zwei Ausloeser laeuft die Operation real:
#       Archiv und Stubs liegen danach in done/<wave-id>/,
#   (c) das Kommando ist KEIN Gate: die gates-Kette des Ziels nennt es nicht,
#   (c2) ein Name, den die Anleitung nicht fuehrt, endet laut statt still: der
#       Adopter, der das Ziel umbenennt und nur die skip-if-present-Anleitung
#       zieht, faellt hier auf,
#   (d) ohne Traeger sagt das Kommando das und endet mit 0 — der frische Klon,
#   (e) der Schluessel `altbestand` erreicht den Traeger und legt altbestand/archive.zip
#       an — ueber einem synthetischen Altbestand und dem Traeger aus dem Arbeitsbaum;
#       die Grenze aus der Commit-Abstammung laesst einen nach der Closure von welle-1
#       geschlossenen Slice in beiden Laeufen liegen, und ein realer flacher Klon
#       sperrt mit [flacher-klon] (ADR-0081).
#
# NUR HIER MESSBAR: kein Go-Test faehrt `make`, und ein Lauf auf dem HOST findet den
# Traeger eines gebootstrappten Repos nicht.
#
# EINE VARIANTE, und die Grenze steht hier: gefahren wird das --lang-go-Ziel. Das
# Fragment kommt aus enforceFiles() und liegt in BEIDEN Bootstrap-Varianten unter
# demselben Glob; dass es auch sprachlos entsteht, misst
# TestArchivierungFragment_LiegtAuchOhneTraeger ueber einen Emit ohne Sprache.
archivierung_im_ziel() {
	local repo="$1" kennung="$2"
	local frag="$repo/harness/mk/archivierung.mk"
	local carrier="$repo/.harness/state/bin/ai-harness-init"
	local plan_done="$repo/docs/plan/planning/done"
	local reviews="$repo/docs/reviews"
	local welle="welle-smoke"

	if [ ! -f "$frag" ]; then
		echo "full-smoke: FEHLER — $kennung: das Fragment der Wellen-Archivierung liegt nicht im Ziel (harness/mk/archivierung.mk, ADR-0033 Festlegung 4)." >&2
		exit 1
	fi
	if [ ! -x "$carrier" ]; then
		echo "full-smoke: FEHLER — $kennung: der Traeger liegt nicht, bevor dieser Abschnitt ihn ruft — dieser Abschnitt misst dann den falschen Zweig (der Traeger-Abschnitt oben hat ihn abgelegt)." >&2
		exit 1
	fi
	if [ -n "$(git -C "$repo" status --porcelain)" ]; then
		echo "full-smoke: FEHLER — $kennung: der Arbeitsbaum des Ziels ist vor diesem Abschnitt nicht sauber — ein Lauf bricht an seiner eigenen Sauberkeits-Sperre ab, der Fall ist damit nicht der zugesagte:" >&2
		git -C "$repo" status --porcelain >&2
		exit 1
	fi

	# (c) KEIN GATE. `make -n` druckt die Kette, ohne sie zu fahren.
	#
	# DIE VORBEDINGUNG STEHT ZUERST: die Zusicherung "archive-welle steht nicht in
	# der Kette" ist ueber einer leeren Kette still gruen. Gelesen wird darum, dass
	# die Kette die Gate-Rezepte traegt, die jeder Bootstrap fahrt — der Nachweis,
	# die Baseline-Pruefung und der Modul-Lauf des Doku-Gates, emittiert am
	# Carrier-Ablagepfad (docs-check-host, ".harness/state/bin/d-check"; die Docker-
	# Fassung des Laufs bleibt der opt-in Weg). Die Marker sind
	# REZEPT-Zeilen: `make -n` druckt die Befehle, nicht die Ziel-Namen.
	local kette="" kette_rc=0 fehlt=""
	kette="$( make --no-print-directory -C "$repo" -n gates 2>&1 )" || kette_rc=$?
	if [ "$kette_rc" -ne 0 ]; then
		echo "full-smoke: FEHLER — $kennung: die gates-Kette des Ziels ist nicht lesbar (make -n gates, Exit $kette_rc):" >&2
		printf '%s\n' "$kette" >&2
		exit 1
	fi
	local noetig
	for noetig in 'record-gates.sh' 'baseline-verify.sh' 'state/bin/d-check'; do
		grep -qF -- "$noetig" <<<"$kette" || fehlt="$fehlt [$noetig]"
	done
	if [ -n "$fehlt" ]; then
		echo "full-smoke: FEHLER — $kennung: die gelesene gates-Kette traegt nicht, was sie tragen muss:$fehlt — der Nicht-Gate-Zahn misst dann einen leeren Pruefbereich." >&2
		printf '%s\n' "$kette" >&2
		exit 1
	fi
	if grep -qF -- 'archive-welle' <<<"$kette"; then
		echo "full-smoke: FEHLER — $kennung: die gates-Kette des Ziels nennt archive-welle — eine Archivierung prueft nichts (LH-QA-01)." >&2
		grep -nF -- 'archive-welle' <<<"$kette" >&2
		exit 1
	fi

	# (c2) EIN NAME, DEN DIE ANLEITUNG NICHT FUEHRT, ENDET LAUT. Die emittierte
	# Anleitung nennt `archive-welle`, und das Fragment fuehrt genau dieses Ziel; der
	# Name daneben kennt `make` nicht. Gemessen wird die Richtung, die den Adopter
	# trifft, der das Ziel umbenennt und nur die skip-if-present-Anleitung zieht:
	# `make` bricht ueber dem unbekannten Namen ab und nennt ihn, statt still nichts
	# zu tun.
	local fremd="" fremd_rc=0
	fremd="$( make --no-print-directory -C "$repo" archiv-welle WAVE="$welle" 2>&1 )" || fremd_rc=$?
	if [ "$fremd_rc" -eq 0 ]; then
		echo "full-smoke: FEHLER — $kennung: make archiv-welle laeuft — ein Ziel, das kein Fragment dieses Repos fuehrt, ist damit still erreichbar." >&2
		printf '%s\n' "$fremd" >&2
		exit 1
	fi
	if ! grep -qF -- 'archiv-welle' <<<"$fremd"; then
		echo "full-smoke: FEHLER — $kennung: der Aufruf bricht ab, nennt den unbekannten Namen aber nicht (rot aus falschem Grund?):" >&2
		printf '%s\n' "$fremd" >&2
		einordnen "make archiv-welle im Ziel ($kennung)" "$fremd"
		exit 1
	fi
	echo "full-smoke: unbekanntes Ziel ($kennung): make archiv-welle endet laut und nennt den Namen — die Anleitung zeigt auf das Ziel, das das Fragment fuehrt:"
	grep -F -- 'archiv-welle' <<<"$fremd" | sed -n '1p' | sed 's/^/full-smoke:   /'

	# Ein minimaler, GESCHLOSSENER Bestand: Welle-Plan, Ergebnisnotiz und ein Mitglied.
	mkdir -p "$plan_done" "$reviews"
	cat >"$plan_done/$welle.md" <<'SMOKEEOF'
# Welle welle-smoke: E2E der Archivierung

**Verantwortlich:** full-smoke.

## 1. Welle-Ziel

Nur fuer den E2E der Wellen-Archivierung angelegt.
SMOKEEOF
	cat >"$plan_done/$welle-results.md" <<'SMOKEEOF'
# welle-smoke-results: E2E der Archivierung

**Abschluss:** 2026-01-01

## Geliefert

Nur fuer den E2E der Wellen-Archivierung angelegt.
SMOKEEOF
	cat >"$plan_done/slice-999-archiv-smoke.md" <<'SMOKEEOF'
# Slice slice-999: E2E der Archivierung

**Welle:** welle-smoke

## 1. Ziel

Nur fuer den E2E der Wellen-Archivierung angelegt.
SMOKEEOF
	# Der Ausloeser ist der wellenlose Slice ohne beobachtbare Untergrenze
	# (kein done/*/archive.zip existiert noch): [untergrenze]. Der Review-Report,
	# auf den bleibt.md zeigt, ist KEIN Ausloeser mehr — seit ADR-0061
	# Festlegung 1 ueberlebt er als Stub am unveranderten Pfad; bleibt.md bleibt
	# als Resolutions-Nachweis im Baum und wird weiter unten gelesen.
	cat >"$plan_done/slice-998-ohne-welle.md" <<'SMOKEEOF'
# Slice slice-998: wellenlos

**Welle:** ohne Welle

## 1. Ziel

Nur fuer den E2E der Wellen-Archivierung angelegt.
SMOKEEOF
	cat >"$reviews/slice-999-review.md" <<'SMOKEEOF'
# Review slice-999

Nur fuer den E2E der Wellen-Archivierung angelegt.
SMOKEEOF
	cat >"$reviews/bleibt.md" <<'SMOKEEOF'
# Review, der bleibt

Er verweist auf [`slice-999-review.md`](slice-999-review.md).
SMOKEEOF
	git -C "$repo" -c user.email=full-smoke@example.invalid -c user.name=full-smoke add -A
	git -C "$repo" -c user.email=full-smoke@example.invalid -c user.name=full-smoke \
		commit -q -m "Archivierungs-Smoke: geschlossene Welle (full-smoke)"
	# Der schreibende Lauf committet SELBST und braucht darum eine Identitaet im Repo:
	# die vier git-Aufrufe des Traegers rufen `git commit` ohne -c.
	git -C "$repo" config user.email full-smoke@example.invalid
	git -C "$repo" config user.name full-smoke

	# (a) DIE ZWEI SPERREN, ueber demselben Aufruf wie (b). Kein Erfolg, nichts
	# geschrieben: die Sperren liegen im Binaer, und der Aufruf erbt sie, statt sie
	# nachzubauen. Der Exit-Code des Traegers kommt durch `make` nicht an — ein
	# fehlgeschlagenes Rezept endet dort immer mit 2.
	local gesperrt="" gesperrt_rc=0 gesperrt_flach=""
	gesperrt="$( make --no-print-directory -C "$repo" archive-welle WAVE="$welle" 2>&1 )" || gesperrt_rc=$?
	gesperrt_flach="$(tr -s '[:space:]' ' ' <<<"$gesperrt")"
	if [ "$gesperrt_rc" -eq 0 ]; then
		echo "full-smoke: FEHLER — $kennung: make archive-welle endet ueber einem Bestand mit zwei Ausloesern mit Exit 0 — die Sperren des Unterkommandos erreichen den Aufruf nicht. Ausgabe:" >&2
		printf '%s\n' "$gesperrt" >&2
		einordnen "make archive-welle ueber zwei Ausloesern ($kennung)" "$gesperrt"
		exit 1
	fi
	if ! grep -qF -- '[untergrenze]' <<<"$gesperrt_flach"; then
		echo "full-smoke: FEHLER — $kennung: der gesperrte Lauf nennt die Sperre [untergrenze] nicht — rot aus falschem Grund? Ausgabe:" >&2
		printf '%s\n' "$gesperrt" >&2
		exit 1
	fi
	if [ -e "$plan_done/$welle" ]; then
		echo "full-smoke: FEHLER — $kennung: der gesperrte Lauf hat trotzdem geschrieben (done/$welle liegt) — die Vorschau steht vor dem Schreibzugriff, und der Lauf hat ihn getan." >&2
		exit 1
	fi
	echo "full-smoke: Sperren erreichen den Aufruf ($kennung): make archive-welle endet ueber dem Ausloeser nicht erfolgreich, nennt ihn und schreibt nichts:"
	grep -oE '\[(untergrenze)\]' <<<"$gesperrt_flach" | sort -u | sed 's/^/full-smoke:   /'

	# (b) DERSELBE AUFRUF OHNE DEN AUSLOESER laeuft real durch; bleibt.md bleibt
	# liegen — sein Verweis loest am Report-Stub weiter auf (ADR-0061 Festlegung 1).
	git -C "$repo" rm -q -- "$plan_done/slice-998-ohne-welle.md"
	git -C "$repo" -c user.email=full-smoke@example.invalid -c user.name=full-smoke \
		commit -q -m "Archivierungs-Smoke: der Ausloeser entfernt (full-smoke)"
	local lauf="" lauf_rc=0 lauf_flach=""
	lauf="$( make --no-print-directory -C "$repo" archive-welle WAVE="$welle" 2>&1 )" || lauf_rc=$?
	printf '%s\n' "$lauf"
	lauf_flach="$(tr -s '[:space:]' ' ' <<<"$lauf")"
	if [ "$lauf_rc" -ne 0 ]; then
		echo "full-smoke: FEHLER — $kennung: make archive-welle endet ueber demselben Bestand mit Exit $lauf_rc statt mit 0 — die Archivierung ist im gebootstrappten Repo nicht erreichbar (ADR-0033 Festlegung 4)." >&2
		printf '%s\n' "$lauf" >&2
		einordnen "make archive-welle im Ziel ($kennung)" "$lauf"
		exit 1
	fi
	if ! grep -qF -- "archive-welle ok: $welle" <<<"$lauf_flach"; then
		echo "full-smoke: FEHLER — $kennung: der Lauf meldet den Vollzug nicht (rot aus falschem Grund?). Ausgabe:" >&2
		printf '%s\n' "$lauf" >&2
		exit 1
	fi
	local zip_grund=""
	if ! zip_grund="$(archiv_gueltig "$plan_done/$welle/archive.zip" \
		"docs/plan/planning/done/$welle/$welle.md" "docs/plan/planning/done/$welle/slice-999-archiv-smoke.md" \
		"docs/reviews/slice-999-review.md")"; then
		echo "full-smoke: FEHLER — $kennung: die Archivierung meldet Vollzug, aber $welle/archive.zip ist nicht gelesen und vollstaendig: $zip_grund — der Traeger ist nicht gelaufen oder hat ein defektes Archiv abgelegt." >&2
		exit 1
	fi
	local stub
	for stub in "$welle.md" "slice-999-archiv-smoke.md"; do
		if [ ! -f "$plan_done/$welle/$stub" ]; then
			echo "full-smoke: FEHLER — $kennung: kein Stub an der Stelle des bewegten $stub — die Operation laeuft ohne die vendored Vorlage des Ziels (ADR-0033 Festlegung 3)." >&2
			exit 1
		fi
	done
	report_stub="$(cat "$reviews/slice-999-review.md" 2>/dev/null)" || report_stub=""
	if [ -z "$report_stub" ] || ! grep -qF -- '> **ARCHIVIERT**' <<<"$report_stub" \
		|| ! grep -qF -- 'unzip -p docs/plan/planning/done/'"$welle"'/archive.zip docs/reviews/slice-999-review.md' <<<"$report_stub"; then
		echo "full-smoke: FEHLER — $kennung: der Review-Report des archivierten Slice liegt nicht als Stub am unveränderten Pfad $reviews/slice-999-review.md — ADR-0061 Festlegung 1 verlangt ihn dort, den vollen Inhalt im Archiv." >&2
		exit 1
	fi
	if ! grep -qF -- 'slice-999-review.md' "$reviews/bleibt.md"; then
		echo "full-smoke: FEHLER — $kennung: der Verweis aus bleibt.md wurde angefasst — der Report-Stub steht am unveränderten Pfad, kein Verweis-Nachzug greift." >&2
		exit 1
	fi
	echo "full-smoke: Archivierung im Ziel ($kennung): make archive-welle archiviert real — $welle/archive.zip mit $welle.md und slice-999-archiv-smoke.md als Stubs, der Review-Report des Slice als Stub am unveränderten Pfad; der Verweis aus bleibt.md loest unverändert auf."

	# (e) DER SCHLUESSEL altbestand erreicht den Traeger, und die Grenze aus der
	# Commit-Abstammung haelt (ADR-0081). Drei Commits in dieser Reihenfolge: ein
	# wellenloser Slice (frueh), die geschlossene, unarchivierte welle-1 (Plan,
	# Ergebnisnotiz, ein Mitglied), ein wellenloser Slice danach (spaet). Der Lauf
	# unter dem Schluessel nimmt nur den fruehen; ein anschliessendes
	# `archive-welle welle-1` laesst den spaeten flach liegen. Gelesen werden
	# Ausgabe, Archiv und Stubs (`make` gibt fuer ein fehlgeschlagenes Rezept immer
	# 2 zurueck). TEILMESSUNG: der Altbestand ist synthetisch, die Historie linear
	# (kein Merge), und der Traeger ist der aus dem Arbeitsbaum gebaute, nicht der
	# gepinnte Release-Traeger.
	smoke_slice() { # <datei> <welle-feld>
		printf '# Slice: E2E der Archivierung\n\n**Welle:** %s\n\n## 1. Ziel\n\nNur fuer den E2E der Wellen-Archivierung angelegt.\n' "$2" >"$plan_done/$1"
		git -C "$repo" add -A
		git -C "$repo" commit -q -m "Archivierungs-Smoke: $1 (full-smoke)"
	}
	smoke_slice slice-997-altbestand.md "ohne Welle"
	printf '# Welle welle-1: E2E der Grenze\n' >"$plan_done/welle-1.md"
	printf '# welle-1-results: E2E der Grenze\n\n**Abschluss:** 2026-01-02\n' >"$plan_done/welle-1-results.md"
	smoke_slice slice-995-welle-1.md "welle-1"
	smoke_slice slice-996-spaet.md "ohne Welle"

	# (e1) REALER FLACHER KLON desselben Stands: die Shallow-Sperre haelt den Lauf
	# an, done/ bleibt unveraendert (ADR-0081 Festlegung 4(a)). Die Identitaet
	# steht im Klon, damit ein Lauf ohne die Sperre wirklich committen koennte.
	local klon="$repo-flach" flach="" flach_flach="" vorher_klon
	rm -rf "$klon"
	git clone -q --depth 1 "file://$repo" "$klon"
	mkdir -p "$klon/.harness/state/bin"
	cp "$carrier" "$klon/.harness/state/bin/"
	git -C "$klon" config user.email full-smoke@example.invalid
	git -C "$klon" config user.name full-smoke
	vorher_klon="$(git -C "$klon" rev-parse HEAD)"
	flach="$( make --no-print-directory -C "$klon" archive-welle WAVE=altbestand 2>&1 )" || true
	flach_flach="$(tr -s '[:space:]' ' ' <<<"$flach")"
	if ! grep -qF -- '[flacher-klon]' <<<"$flach_flach" || [ -e "$klon/docs/plan/planning/done/altbestand" ] \
		|| [ "$(git -C "$klon" rev-parse HEAD)" != "$vorher_klon" ] || [ -n "$(git -C "$klon" status --porcelain)" ]; then
		echo "full-smoke: FEHLER — $kennung: im flachen Klon (git clone --depth 1) sperrt make archive-welle WAVE=altbestand nicht mit [flacher-klon], oder done/ ist veraendert (ADR-0081 Festlegung 4). Ausgabe:" >&2
		printf '%s\n' "$flach" >&2
		exit 1
	fi
	rm -rf "$klon"
	echo "full-smoke: flacher Klon ($kennung): make archive-welle WAVE=altbestand sperrt mit [flacher-klon], HEAD und done/ unveraendert."

	# (e0) Ohne KENNUNG: das emittierte Fragment traegt keine Voreinstellung, der
	# Traeger bricht ab, bevor er etwas bewegt, und nennt das Argument (ADR-0090
	# Festlegung 1 und 2).
	local ohne_k="" ohne_k_rc=0 vorher_k
	vorher_k="$(git -C "$repo" rev-parse HEAD)"
	ohne_k="$( make --no-print-directory -C "$repo" archive-welle WAVE=altbestand 2>&1 )" || ohne_k_rc=$?
	if [ "$ohne_k_rc" -eq 0 ] || ! grep -qF -- '--kennung' <<<"$ohne_k" || [ -e "$plan_done/altbestand" ] \
		|| [ "$(git -C "$repo" rev-parse HEAD)" != "$vorher_k" ] || [ -n "$(git -C "$repo" status --porcelain)" ]; then
		echo "full-smoke: FEHLER — $kennung: make archive-welle WAVE=altbestand ohne KENNUNG bricht nicht vor dem Move ab (Exit $ohne_k_rc), nennt --kennung nicht, oder Baum/HEAD sind veraendert (ADR-0090 Festlegung 1). Ausgabe:" >&2
		einordnen "make archive-welle WAVE=altbestand ohne KENNUNG im Ziel ($kennung)" "$ohne_k"
		printf '%s\n' "$ohne_k" >&2
		exit 1
	fi
	echo "full-smoke: Altbestand ohne KENNUNG ($kennung): Abbruch vor dem Move, das Argument genannt, HEAD und Baum unveraendert."

	# (e1) Mit der Saat-Kennung des Ziels und AKTIVIERTEM commit-msg-Traeger: beide
	# Commits tragen sie und passieren ihn; keiner traegt eine Kennung des Werkzeugs.
	# Die Aktivierung gilt nur fuer diesen Lauf — die Welle-Laeufe danach tragen keine.
	local alt="" alt_rc=0 alt_flach="" alt_betreffe=""
	git -C "$repo" config core.hooksPath .githooks
	alt="$( make --no-print-directory -C "$repo" archive-welle WAVE=altbestand KENNUNG=LH-FA-01 2>&1 )" || alt_rc=$?
	git -C "$repo" config --unset core.hooksPath
	alt_betreffe="$(git -C "$repo" log -2 --format=%s)"
	if [ "$alt_rc" -eq 0 ] && { [ "$(grep -c ', LH-FA-01)$' <<<"$alt_betreffe")" -ne 2 ] || grep -qF -- 'ADR-0041' <<<"$alt_betreffe"; }; then
		echo "full-smoke: FEHLER — $kennung: die zwei Altbestand-Commits enden nicht beide auf die Kennung des Aufrufers, oder einer traegt eine Kennung des Werkzeugs (ADR-0090 Festlegung 1):" >&2
		printf '%s\n' "$alt_betreffe" >&2
		exit 1
	fi
	printf '%s\n' "$alt"
	alt_flach="$(tr -s '[:space:]' ' ' <<<"$alt")"
	if [ "$alt_rc" -ne 0 ] || ! grep -qF -- "archive-welle ok: altbestand" <<<"$alt_flach"; then
		echo "full-smoke: FEHLER — $kennung: make archive-welle WAVE=altbestand meldet den Vollzug nicht (Exit $alt_rc) — der Schluessel erreicht den Traeger nicht, oder der Lauf sperrt aus anderem Grund. Ausgabe:" >&2
		printf '%s\n' "$alt" >&2
		einordnen "make archive-welle WAVE=altbestand im Ziel ($kennung)" "$alt"
		exit 1
	fi
	local alt_grund=""
	if ! alt_grund="$(archiv_gueltig "$plan_done/altbestand/archive.zip" \
		"docs/plan/planning/done/altbestand/slice-997-altbestand.md")"; then
		echo "full-smoke: FEHLER — $kennung: der Altbestand-Lauf meldet Vollzug, aber altbestand/archive.zip ist nicht gelesen und vollstaendig: $alt_grund" >&2
		exit 1
	fi
	if [ ! -f "$plan_done/altbestand/slice-997-altbestand.md" ] || [ ! -f "$plan_done/slice-996-spaet.md" ] \
		|| ! grep -qF -- 'bleibt liegen (nach der Grenze): 1' <<<"$alt_flach"; then
		echo "full-smoke: FEHLER — $kennung: der Altbestand-Lauf nimmt nicht genau den fruehen Slice — slice-997 gehoert ins Sammel-Archiv, slice-996 (nach der Grenze von welle-1) bleibt flach und wird gezaehlt (ADR-0081 Festlegung 2). Ausgabe:" >&2
		printf '%s\n' "$alt" >&2
		exit 1
	fi
	echo "full-smoke: Altbestand im Ziel ($kennung): make archive-welle WAVE=altbestand legt altbestand/archive.zip mit dem fruehen Slice an; der spaete bleibt liegen (nach der Grenze)."

	# (e2) Der nachgeholte Welle-Lauf: welle-1 nimmt ihr Mitglied, der spaete
	# wellenlose Slice bleibt flach (ADR-0081 Festlegung 3).
	local w1="" w1_rc=0 w1_flach=""
	w1="$( make --no-print-directory -C "$repo" archive-welle WAVE=welle-1 2>&1 )" || w1_rc=$?
	printf '%s\n' "$w1"
	w1_flach="$(tr -s '[:space:]' ' ' <<<"$w1")"
	if [ "$w1_rc" -ne 0 ] || ! grep -qF -- "archive-welle ok: welle-1" <<<"$w1_flach" \
		|| [ ! -f "$plan_done/welle-1/slice-995-welle-1.md" ] || [ ! -f "$plan_done/slice-996-spaet.md" ] \
		|| [ -e "$plan_done/welle-1/slice-996-spaet.md" ] || ! grep -qF -- 'bleibt liegen (nach der Grenze): 1' <<<"$w1_flach"; then
		echo "full-smoke: FEHLER — $kennung: archive-welle welle-1 nimmt den nach ihrer Closure geschlossenen Slice mit oder laeuft nicht (Exit $w1_rc; ADR-0081 Festlegung 3). Ausgabe:" >&2
		printf '%s\n' "$w1" >&2
		einordnen "make archive-welle WAVE=welle-1 im Ziel ($kennung)" "$w1"
		exit 1
	fi
	echo "full-smoke: Welle-Lauf nach dem Altbestand ($kennung): make archive-welle WAVE=welle-1 archiviert ihr Mitglied, slice-996 bleibt flach liegen."

	# (d) OHNE TRAEGER: Meldung, Exit 0, nichts geschrieben. Der Fall des frischen Klons.
	mv "$carrier" "$carrier.beiseite"
	local ohne="" ohne_rc=0 ohne_flach=""
	ohne="$( make --no-print-directory -C "$repo" archive-welle WAVE=welle-zweit 2>&1 )" || ohne_rc=$?
	mv "$carrier.beiseite" "$carrier"
	ohne_flach="$(tr -s '[:space:]' ' ' <<<"$ohne")"
	if [ "$ohne_rc" -ne 0 ]; then
		echo "full-smoke: FEHLER — $kennung: ohne Traeger endet make archive-welle mit Exit $ohne_rc — ein fehlender Traeger ist kein Fehler des Repos (ADR-0033 Festlegung 4). Ausgabe:" >&2
		printf '%s\n' "$ohne" >&2
		einordnen "make archive-welle ohne Traeger ($kennung)" "$ohne"
		exit 1
	fi
	if ! grep -qF -- "der Traeger liegt nicht" <<<"$ohne_flach"; then
		echo "full-smoke: FEHLER — $kennung: ohne Traeger sagt make archive-welle nicht, was fehlt — dass etwas fehlt, steht dann nirgends, und der Fall des frischen Klons bleibt unbemerkt. Ausgabe:" >&2
		printf '%s\n' "$ohne" >&2
		exit 1
	fi
	if grep -qF -- "archive-welle ok:" <<<"$ohne_flach"; then
		echo "full-smoke: FEHLER — $kennung: ohne Traeger meldet der Aufruf einen Vollzug — dann lief ein Programm, das es nicht gibt." >&2
		exit 1
	fi
	echo "full-smoke: ohne Traeger ($kennung): make archive-welle meldet den fehlenden Traeger, endet mit 0 und schreibt nichts."
}

archivierung_im_ziel "$tmprepo" "golang"
e2e_abdeckung "LH-FA-01 LH-QA-01 LH-QA-02" "Das Ziel archiviert real: Sperren, Vollzug, Fehlt-Fall des Traegers, der Schluessel altbestand, die Grenze aus der Commit-Abstammung und der Review-Report als Stub am unveranderten Pfad ([ADR-0061](../../docs/plan/adr/0061-review-report-bekommt-beim-archivieren-einen-stub.md) Festlegung 1, Verweis aus bleibt.md loest unverändert auf) — altbestand nimmt nur den Slice vor der Closure von welle-1, der nachgeholte Lauf welle-1 laesst den spaeteren flach liegen, ein realer git clone --depth 1 sperrt mit [flacher-klon] (synthetischer Altbestand, lineare Historie ohne Merge, Traeger aus dem Arbeitsbaum, nicht der gepinnte Release-Traeger); die Reproduzierbarkeit ist nur teilweise gemessen (QA-02: nur dass ein flacher Klon sperrt statt abweichend zu archivieren, nicht der Pin, nicht dieselbe Ausgabe ueber zwei Laeufe)" "WAVE=altbestand"

# klon_traeger_fetch <klon> [<var=wert>...] — make traeger-fetch im Klon unter
# ADOPTER-BEDINGUNG: der Pin des Laufs ist der des emittierten harness/mk/traeger.mk.
# Das Dogfood-Makefile exportiert TRAEGER_TAG, make full-smoke laeuft unter ihm, und
# ein geerbter Wert schlaegt das "?=" des Fragments — env -u nimmt ihn dem Aufruf.
# MAKEFLAGS/MFLAGS fallen mit: eine Kommandozeilen-Zuweisung an den aeusseren Lauf
# (make full-smoke TRAEGER_TAG=...) reist ueber sie in jeden inneren make.
# Die sechs Digest-Pins TRAEGER_SHA256_* fallen ebenso: ohne sie nimmt das emittierte
# Skript den Kanal des Adopters und verifiziert gegen die SHA256SUMS des gepinnten
# Release (Manifest-Kanal). Eine Zuweisung als Argument (<var=wert>) setzt einen Pin fuer
# genau diesen Aufruf und waehlt damit den Pin-Kanal, der das Manifest schlaegt
# (ADR-0059 Festlegung 3).
# GRENZE: beide Kanaele laufen am realen Release; eine Digest-Abweichung misst nur der
# Pin-Kanal — im Manifest-Kanal kommen Asset und SHA256SUMS aus demselben Tag. Den
# Export TRAEGER_CARRIER erbt der Aufruf weiter (LH-QA-02, ADR-0058 Festlegung 1).
klon_traeger_fetch() {
	local klon="$1"
	shift
	env -u TRAEGER_TAG -u MAKEFLAGS -u MFLAGS \
		-u TRAEGER_SHA256_LINUX_AMD64 -u TRAEGER_SHA256_LINUX_ARM64 \
		-u TRAEGER_SHA256_DARWIN_AMD64 -u TRAEGER_SHA256_DARWIN_ARM64 \
		-u TRAEGER_SHA256_WINDOWS_AMD64 -u TRAEGER_SHA256_WINDOWS_ARM64 \
		make --no-print-directory -C "$klon" traeger-fetch "$@"
}

# --- Traeger-Fetch: der frische Klon holt den Traeger aus dem gepinnten Release ------
echo "full-smoke: Traeger-Fetch — frischer Klon ohne Traeger, Fetch aus dem gepinnten Release (ADR-0058) ..."
e2e_abdeckung "LH-FA-01 LH-QA-02 LH-QA-03" "Der frische Klon holt den Traeger per Fetch aus dem gepinnten Release — der Pin des Laufs ist der des emittierten Fragments harness/mk/traeger.mk (kein geerbter TRAEGER_TAG, keine geerbten Digest-Pins), sha256 vor der Ablage verifiziert — im Gelingens-Fall gegen die SHA256SUMS des gepinnten Release (Manifest-Kanal des Adopters), im Negativ-Fall gegen einen allein gesetzten Pin der Host-Plattform, der das Manifest schlaegt (Pin-Kanal; eine Abweichung im Manifest-Kanal misst die Stufe nicht), Transport am Host-curl (docker-los — kein Docker-Bild, der Pflicht-Weg des Ziels), und der gefetchte Traeger fuehrt den Konsumenten-Aufruf (Vollzug) und den laut-Bruch" "ohne den Traeger zu legen"
#
# WAS DIE STUFE DAVOR NICHT SIEHT: der Traeger liegt gitignored — der Bootstrap-Lauf
# legt ihn im Bootstrap-Ziel ab, aber ein FRISCHER KLON dieses Ziels hat ihn nicht
# (ADR-0022 Festlegung 5(b)). Der Fetch (ADR-0058) ist der Weg aus diesem Zustand mit
# einem Kommando, und die Kette Fragment (harness/mk/traeger.mk) -> Transport-Skript
# -> gepinntes Bild -> Digest vor der Ablage -> gitignorierte Ablage gibt es nur hier.
#
# DIE AUSSAGEN DIESES ABSCHNITTS, in der Reihenfolge, in der er sie faehrt:
#   (a) die Vorbereitung ist echt: der Klon traegt keinen Traeger, und der Fehlt-Fall
#       der Konsumenten bleibt, wie er zugesagt ist — Exit 0, nennt das Fehlende,
#       schreibt nichts (ADR-0033 Festlegung 4; der Fetch ist kein Prerequisite und
#       kein Automatismus, ADR-0058 Festlegung 3),
#   (b) der Fetch laeuft REAL gegen das gepinnte Release, im Kanal des Adopters: ohne
#       Digest-Pin laedt er die SHA256SUMS des Release und verifiziert dagegen; Exit 0,
#       der Traeger liegt ausfuehrbar, der Digest war vor der Ablage verifiziert
#       (LH-QA-02, LH-QA-04, ADR-0059 Festlegung 1),
#   (c) der Pin-Kanal bricht fail-closed: allein der Pin der Host-Plattform ist gesetzt,
#       verdreht; er schlaegt das Manifest (die Meldung nennt "aus Pin"), laesst denselben
#       Aufruf das Asset EINMAL laden und bricht ab, ohne den Traeger zu legen; der
#       abgelegte Traeger bleibt unangetastet (LH-QA-02, ADR-0059 Festlegung 3),
#   (d) der Gelingens-Fall des Konsumenten-Aufrufs: der gefetchte Traeger fuehrt das
#       Unterkommando, das das Fragment ruft — die Archivierung laeuft real und meldet
#       den Vollzug (ADR-0033 Festlegung 4),
#   (e) der laut-Bruch: ein Aufruf, dessen Unterkommando der Traeger nicht fuehrt,
#       bricht mit einem Fehler statt still zu starten (ADR-0058 Festlegung 2).
#
# GRENZE, GEMESSEN AM ASSET: der gepinnte Release-Stand fuehrt das Unterkommando
# archive-welle UND die Sperre im Dispatch — deshalb sind (d) und (e) hier messbar. Ein
# Traeger ohne diese zwei, der v0.1.1-Stand, startet in derselben Lage still den
# Init-Pfad: der Konsumenten-Aufruf dort laeuft in den Bootstrap-Versuch, und ein
# unbekanntes Unterkommando endet lautlos. Die Kopplung Pin zu Werkzeug-Fassung traegt
# der Release-Schnitt (ADR-0058 Festlegung 2, Folgepflicht 3): er schneidet den Stand,
# dessen Dispatch das Unterkommando fuehrt, und pinnt ihn im selben Vorgang — der Pin
# bleibt damit vor jedem Fassungs-Bruch, solange er mit jedem Werkzeug-Fortschritt am
# Unterkommando nachgezogen wird. Diese Stufe misst den laut-Bruch am Aufruf, nicht an
# einem Kommentar; das Verhalten eines Traegers ohne die Sperren misst sie nicht — das
# gepinnte Release waere dafuer der Ort, und die Sperre im Dispatch ist dort nicht
# ersatzweise auszuschalten.
#
# NUR HIER MESSBAR: kein Go-Test faehrt `make` mit Netz, und der hermetische bats-Zahn
# (test/traeger-fetch.bats) ersetzt die Grenzen docker/curl durch Stubs — dass auch
# sie real sind, misst nur diese Stufe.
traeger_fetch_im_ziel() {
	local repo="$1" kennung="$2"
	local frag="$repo/harness/mk/traeger.mk"
	local skript="$repo/tools/harness/traeger-fetch.sh"
	local carrier=".harness/state/bin/ai-harness-init"
	local klon="$tmprepo_traeger"
	# Plattform-spezifischer Pin-Name des HOST — dieselbe Zuordnung wie in
	# harness/tools/traeger-fetch.sh (os/arch -> TRAEGER_SHA256_<PLAT>_<ARCH>). Der
	# Negative-Fall unten muss GENAU DIESEN Namen verdrehen, sonst verifiziert der Fetch
	# gegen den unveraenderten, richtigen Pin und der Fall ist wirkungslos.
	local ts_os="" ts_arch="" ts_plat="" ts_a="" ts_pin_var=""
	ts_os="$(uname -s)"
	ts_arch="$(uname -m)"
	case "$ts_os" in
	Linux) ts_plat="LINUX" ;;
	Darwin) ts_plat="DARWIN" ;;
	MINGW* | MSYS* | CYGWIN*) ts_plat="WINDOWS" ;;
	*) ts_plat="LINUX" ;;
	esac
	case "$ts_arch" in
	x86_64 | amd64) ts_a="AMD64" ;;
	aarch64 | arm64) ts_a="ARM64" ;;
	*) ts_a="AMD64" ;;
	esac
	ts_pin_var="TRAEGER_SHA256_${ts_plat}_${ts_a}"

	if [ ! -f "$frag" ]; then
		echo "full-smoke: FEHLER — $kennung: das Fragment des Traeger-Fetch liegt nicht im Ziel (harness/mk/traeger.mk, ADR-0058 Festlegung 3)." >&2
		exit 1
	fi
	if [ ! -x "$skript" ]; then
		echo "full-smoke: FEHLER — $kennung: das Transport-Skript liegt nicht ausfuehrbar im Ziel (tools/harness/traeger-fetch.sh) — das Fragment zeigt damit auf ein Programm, das es nicht gibt (LH-QA-01)." >&2
		exit 1
	fi
	git clone --quiet "$repo" "$klon"
	if [ -e "$klon/$carrier" ]; then
		echo "full-smoke: FEHLER — $kennung: der frische Klon traegt einen Traeger — die gitignore der Ablage greift nicht, die Stufe misst dann nicht den Fall des frischen Klons (ADR-0022 Festlegung 5(b))." >&2
		exit 1
	fi

	# (a) DER FEHLT-FALL BLEIBT.
	local ohne="" ohne_rc=0 ohne_flach=""
	ohne="$( make --no-print-directory -C "$klon" archive-welle WAVE=welle-smoke 2>&1 )" || ohne_rc=$?
	ohne_flach="$(tr -s '[:space:]' ' ' <<<"$ohne")"
	if [ "$ohne_rc" -ne 0 ]; then
		echo "full-smoke: FEHLER — $kennung: ohne Traeger endet make archive-welle im frischen Klon mit Exit $ohne_rc — ein fehlender Traeger ist kein Fehler des Repos (ADR-0033 Festlegung 4); der Fetch ist kein Prerequisite (ADR-0058 Festlegung 3). Ausgabe:" >&2
		printf '%s\n' "$ohne" >&2
		einordnen "make archive-welle im frischen Klon ($kennung)" "$ohne"
		exit 1
	fi
	if ! grep -qF -- 'der Traeger liegt nicht' <<<"$ohne_flach"; then
		echo "full-smoke: FEHLER — $kennung: ohne Traeger sagt make archive-welle im frischen Klon nicht, was fehlt — der Fall des frischen Klons bleibt dann unbemerkt. Ausgabe:" >&2
		printf '%s\n' "$ohne" >&2
		exit 1
	fi
	if grep -qF -- 'archive-welle ok:' <<<"$ohne_flach"; then
		echo "full-smoke: FEHLER — $kennung: ohne Traeger meldet der Aufruf einen Vollzug — dann lief ein Programm, das es nicht gibt." >&2
		exit 1
	fi
	if [ -n "$(git -C "$klon" status --porcelain)" ]; then
		echo "full-smoke: FEHLER — $kennung: der Fehlt-Fall hat in den Klon geschrieben — die Zusage 'schreibt nichts' haelt nicht (ADR-0033 Festlegung 4):" >&2
		git -C "$klon" status --porcelain >&2
		exit 1
	fi
	echo "full-smoke: ohne Traeger im frischen Klon ($kennung): make archive-welle meldet die Abwesenheit mit Exit 0 und schreibt nichts — der Fehlt-Fall ist unangetastet, der Fetch kein Prerequisite."

	# (b) DER FETCH LAEUFT REAL.
	local lauf="" lauf_rc=0 lauf_flach=""
	lauf="$( klon_traeger_fetch "$klon" 2>&1 )" || lauf_rc=$?
	lauf_flach="$(tr -s '[:space:]' ' ' <<<"$lauf")"
	if [ "$lauf_rc" -ne 0 ]; then
		echo "full-smoke: FEHLER — $kennung: make traeger-fetch endet im frischen Klon mit Exit $lauf_rc — der Fetch aus dem gepinnten Release ist im gebootstrappten Repo nicht erreichbar (ADR-0058 Festlegung 3). Ausgabe:" >&2
		printf '%s\n' "$lauf" >&2
		einordnen "make traeger-fetch im frischen Klon ($kennung)" "$lauf"
		exit 1
	fi
	if ! grep -qF -- 'Digest verifiziert' <<<"$lauf_flach"; then
		echo "full-smoke: FEHLER — $kennung: der Fetch endete mit 0, meldet aber keinen verifizierten Digest — die Verifizierung vor der Ablage ist dann nicht der Grund des Erfolgs (LH-QA-02). Ausgabe:" >&2
		printf '%s\n' "$lauf" >&2
		exit 1
	fi
	if [ ! -x "$klon/$carrier" ]; then
		echo "full-smoke: FEHLER — $kennung: der Fetch endete mit 0, aber der Traeger liegt nicht (oder nicht ausfuehrbar) — die Ablage ist nicht die zugesagte (ADR-0058 Festlegung 1, LH-QA-04). Ausgabe:" >&2
		printf '%s\n' "$lauf" >&2
		exit 1
	fi
	echo "full-smoke: Fetch im frischen Klon ($kennung): make traeger-fetch legt den Traeger aus dem gepinnten Release ab, ausfuehrbar, Digest vor der Ablage verifiziert — ohne Digest-Pin, gegen die SHA256SUMS des Release."

	# (c) DER NEGATIVE FALL BRICHT FAIL-CLOSED, OHNE DEN TRAEGER ZU LEGEN.
	local vor="" nach="" verdreht="" neg="" neg_rc=0 neg_flach=""
	vor="$(sha256sum "$klon/$carrier" | awk '{print $1}')"
	verdreht="0000000000000000000000000000000000000000000000000000000000000000"
	neg="$( klon_traeger_fetch "$klon" "$ts_pin_var=$verdreht" 2>&1 )" || neg_rc=$?
	neg_flach="$(tr -s '[:space:]' ' ' <<<"$neg")"
	if [ "$neg_rc" -eq 0 ]; then
		echo "full-smoke: FEHLER — $kennung: der verdrehte sha256-Pin endete mit 0 — die Digest-Verifizierung haelt den Pin nicht fail-closed (ADR-0058 Festlegung 1, LH-QA-02). Ausgabe:" >&2
		printf '%s\n' "$neg" >&2
		einordnen "make traeger-fetch mit verdrehtem sha256-Pin ($kennung)" "$neg"
		exit 1
	fi
	if ! grep -qF -- 'Digest-Abweichung' <<<"$neg_flach"; then
		echo "full-smoke: FEHLER — $kennung: der Bruch nennt nicht die Digest-Abweichung — die Meldung traegt nicht die behauptete Ursache (AGENTS.md 3.6). Ausgabe:" >&2
		printf '%s\n' "$neg" >&2
		exit 1
	fi
	if ! grep -qF -- 'aus Pin' <<<"$neg_flach"; then
		echo "full-smoke: FEHLER — $kennung: der Bruch nennt nicht den Pin als Quelle des erwarteten Digests — ein allein gesetzter Pin der Host-Plattform schlaegt dann das Manifest nicht, und der Pin-Kanal ist nicht gemessen (ADR-0059 Festlegung 3). Ausgabe:" >&2
		printf '%s\n' "$neg" >&2
		exit 1
	fi
	nach="$(sha256sum "$klon/$carrier" | awk '{print $1}')"
	if [ "$nach" != "$vor" ]; then
		echo "full-smoke: FEHLER — $kennung: der abgebrochene Negative-Fall hat den liegenden Traeger geaendert — die Abweichung bricht, aber der Traeger bleibt liegen, nicht anders (ADR-0058 Festlegung 1)." >&2
		exit 1
	fi
	echo "full-smoke: ohne den Traeger zu legen ($kennung): der verdrehte sha256-Pin der Host-Plattform schlaegt das Manifest, bricht den Fetch nach EINMAL Laden laut, nennt die Digest-Abweichung aus Pin, und der liegende Traeger bleibt unangetastet."

	# (d) DER GELINGENS-FALL DES KONSUMENTEN-AUFRUFS: der gefetchte Traeger fuehrt das
	# Unterkommando, das das Fragment ruft. Gemessen wird ein REALER Vollzug — dieselbe
	# Bauart wie die Archivierungs-Stufe oben: geschlossene Welle im Klon, dann der
	# Aufruf; er committet selbst, darum traegt der Klon eine Identitaet.
	local welle_fetch="welle-fetch"
	local done_fetch="$klon/docs/plan/planning/done"
	mkdir -p "$done_fetch"
	cat >"$done_fetch/$welle_fetch.md" <<'SMOKEEOF'
# Welle welle-fetch: E2E des Traeger-Fetch

**Verantwortlich:** full-smoke.

## 1. Welle-Ziel

Nur fuer den E2E des Traeger-Fetch angelegt.
SMOKEEOF
	cat >"$done_fetch/$welle_fetch-results.md" <<'SMOKEEOF'
# welle-fetch-results: E2E des Traeger-Fetch

**Abschluss:** 2026-01-01

## Geliefert

Nur fuer den E2E des Traeger-Fetch angelegt.
SMOKEEOF
	cat >"$done_fetch/slice-997-fetch-smoke.md" <<'SMOKEEOF'
# Slice slice-997: E2E des Traeger-Fetch

**Welle:** welle-fetch

## 1. Ziel

Nur fuer den E2E des Traeger-Fetch angelegt.
SMOKEEOF
	git -C "$klon" -c user.email=full-smoke@example.invalid -c user.name=full-smoke add -A
	git -C "$klon" -c user.email=full-smoke@example.invalid -c user.name=full-smoke \
		commit -q -m "Traeger-Fetch-Smoke: geschlossene Welle (full-smoke)"
	git -C "$klon" config user.email full-smoke@example.invalid
	git -C "$klon" config user.name full-smoke
	local gel="" gel_rc=0 gel_flach=""
	gel="$( make --no-print-directory -C "$klon" archive-welle WAVE="$welle_fetch" 2>&1 )" || gel_rc=$?
	gel_flach="$(tr -s '[:space:]' ' ' <<<"$gel")"
	if [ "$gel_rc" -ne 0 ]; then
		if grep -qE '\[(untergrenze|flacher-klon|unsauber|archiviert|haenger)\]' <<<"$gel_flach"; then
			echo "full-smoke: FEHLER — $kennung: der Konsumenten-Aufruf endet mit Exit $gel_rc an einer Sperre des gefetchten Traegers — der Pin dispatcht das Unterkommando, aber seine Fassung sperrt ueber dem Bestand des Klons (die Sperre steht unten); die Kopplung Pin zu Werkzeug-Fassung traegt der Release-Schnitt (ADR-0058 Festlegung 2, Folgepflicht 3). Ausgabe:" >&2
		else
			echo "full-smoke: FEHLER — $kennung: der Konsumenten-Aufruf endet mit Exit $gel_rc — der gefetchte Traeger aus dem gepinnten Release fuehrt das Unterkommando nicht, und der Aufruf faellt statt in den laut-Bruch (ADR-0058 Festlegung 2). Ausgabe:" >&2
		fi
		printf '%s\n' "$gel" >&2
		einordnen "make archive-welle mit dem gefetchten Traeger ($kennung)" "$gel"
		exit 1
	fi
	if ! grep -qF -- "archive-welle ok: $welle_fetch" <<<"$gel_flach"; then
		echo "full-smoke: FEHLER — $kennung: der Konsumenten-Aufruf endete mit 0, meldet aber keinen Vollzug — der gefetchte Traeger ist damit nicht gelaufen (rot aus falschem Grund?). Ausgabe:" >&2
		printf '%s\n' "$gel" >&2
		exit 1
	fi
	local fetch_grund=""
	if ! fetch_grund="$(archiv_gueltig "$done_fetch/$welle_fetch/archive.zip" \
		"docs/plan/planning/done/$welle_fetch/$welle_fetch.md" "docs/plan/planning/done/$welle_fetch/slice-997-fetch-smoke.md")"; then
		echo "full-smoke: FEHLER — $kennung: der Vollzug wird gemeldet, aber $welle_fetch/archive.zip ist nicht gelesen und vollstaendig: $fetch_grund — der gefetchte Traeger hat die Operation nicht abgelegt (ADR-0033 Festlegung 3)." >&2
		exit 1
	fi
	echo "full-smoke: Konsumenten-Aufruf ($kennung): make archive-welle archiviert $welle_fetch mit dem aus dem gepinnten Release gefetchten Traeger — Vollzug gemeldet, Archiv mit Stubs gelegt."

	# (e) DER LAUT-BRUCH: ein Aufruf, dessen Unterkommando der Traeger nicht fuehrt,
	# bricht mit einem Fehler statt still zu starten (ADR-0058 Festlegung 2). Der
	# vertippte Name trifft den Dispatch nicht und endet an der Sperre des Init-Pfads
	# — der Bootstrap-Versuch, den ein Traeger ohne die Sperre hier still laufen
	# liesse, passiert nicht.
	local bruch="" bruch_rc=0 bruch_flach=""
	bruch="$( "$klon/$carrier" archive-well "$welle_fetch" 2>&1 )" || bruch_rc=$?
	bruch_flach="$(tr -s '[:space:]' ' ' <<<"$bruch")"
	if [ "$bruch_rc" -eq 0 ]; then
		echo "full-smoke: FEHLER — $kennung: der Aufruf mit einem Unterkommando, das der Traeger nicht fuehrt, endete mit 0 — der laut-Bruch haelt nicht, der Init-Pfad startete still (ADR-0058 Festlegung 2). Ausgabe:" >&2
		printf '%s\n' "$bruch" >&2
		einordnen "Traeger-Aufruf mit unbekanntem Unterkommando ($kennung)" "$bruch"
		exit 1
	fi
	if ! grep -qF -- 'unbekanntes Argument' <<<"$bruch_flach"; then
		echo "full-smoke: FEHLER — $kennung: der Bruch nennt nicht das unbekannte Argument — die Meldung traegt nicht die behauptete Ursache (AGENTS.md 3.6). Ausgabe:" >&2
		printf '%s\n' "$bruch" >&2
		exit 1
	fi
	if [ -n "$(git -C "$klon" status --porcelain)" ]; then
		echo "full-smoke: FEHLER — $kennung: der laut-Bruch hat in den Klon geschrieben — die Sperre endet laut, ohne anzufassen (AGENTS.md 3.6):" >&2
		git -C "$klon" status --porcelain >&2
		exit 1
	fi
	echo "full-smoke: laut-Bruch ($kennung): ein Unterkommando, das der Traeger nicht fuehrt, bricht den Aufruf mit der Argument-Sperre statt still zu starten, und nichts ist geschrieben."
}

traeger_fetch_im_ziel "$tmprepo" "golang"

echo "full-smoke: Lifecycle-Wechsel im Ziel — make slice-mv ueber dem gebootstrappten Repo ..."
e2e_abdeckung "LH-FA-01 LH-QA-01" "Das Ziel bewegt Slices per make slice-mv: reiner Move-Commit getrennt vom Verweis-Nachzug, beide Richtungen, Sperre ueber unsauberem Baum, kein Gate, laut ohne Werkzeug — und der exakte Name gewinnt gegen einen laengeren Praefix-Treffer" "slice-smoke-praefix-lang"

# --- Lifecycle-Wechsel: das gebootstrappte Ziel erreicht das Werkzeug ---------------
#
# WAS DER HAPPY PATH NICHT SIEHT: `make gates` faehrt `slice-mv` nicht — es ist kein
# Gate, und keine Kette ruft es. Die Kette Aggregator -> Fragment -> abgelegtes Skript
# -> git entsteht erst im gebootstrappten Ziel; die Go-Stufe liest den TEXT von Fragment
# und Skript, nicht ihre Wirkung.
#
# DIE AUSSAGEN DIESES ABSCHNITTS, in der Reihenfolge, in der er sie faehrt:
#   (a) der Aufruf bewegt die Datei und legt GENAU ZWEI Commits an: den reinen Move
#       (0 insertions/0 deletions) und, getrennt davon, den Verweis-Nachzug,
#   (b) EINGEHEND: eine Nachbar-Datei mit Praefix-Verweis zeigt danach auf das neue
#       Verzeichnis,
#   (c) AUSGEHEND: ein praefixloses Geschwister-Ziel INNERHALB der bewegten Datei ist
#       auf ../<from>/ umgehaengt,
#   (d) die zwei Pfad-Ausnahmen WIRKEN: eine Datei unter docs/plan/adr/ behaelt ihren
#       Verweis auf den alten Ort,
#   (e) die VORAUSSETZUNG greift: ueber einem unsauberen Arbeitsbaum bricht der Aufruf
#       ab, nennt es und bewegt nichts,
#   (f) `slice-mv` ist KEIN Gate: die gates-Kette des Ziels nennt es nicht,
#   (g) ohne jeden Verweis bleibt es beim einen Move-Commit,
#   (h) ohne das Werkzeug bricht das Ziel laut ab und bewegt nichts,
#   (i) neben einem laengeren Praefix-Namen bewegt der exakte Name genau seinen Slice.
#
# EINE VARIANTE, und die Grenze steht hier: gefahren wird das --lang-go-Ziel. Fragment
# und Skript kommen aus enforceFiles() und liegen in BEIDEN Bootstrap-Varianten unter
# denselben Pfaden; dass beide auch sprachlos entstehen, misst
# TestSliceMvFragment_LiegtImZielUndHaengtNichtAnDerGatesKette ueber einen Emit ohne
# Sprache.
#
# NUR HIER MESSBAR: kein Go-Test faehrt `make`, und ein Lauf auf dem HOST findet das
# Werkzeug eines gebootstrappten Repos nicht.
slice_mv_im_ziel() {
	local repo="$1" kennung="$2"
	local plan="$repo/docs/plan/planning"
	local werkzeug="$repo/tools/harness/slice-mv.sh"
	local frag="$repo/harness/mk/slice-mv.mk"
	local adr="$repo/docs/plan/adr/0001-smoke.md"
	local name="slice-smoke-move"

	if [ ! -f "$frag" ]; then
		echo "full-smoke: FEHLER — $kennung: das Fragment des Lifecycle-Wechsels liegt nicht im Ziel (harness/mk/slice-mv.mk)." >&2
		exit 1
	fi
	if [ ! -x "$werkzeug" ]; then
		echo "full-smoke: FEHLER — $kennung: $werkzeug liegt nicht ausfuehrbar im Ziel — das Fragment zeigt damit auf ein Programm, das es nicht gibt." >&2
		exit 1
	fi
	if [ -n "$(git -C "$repo" status --porcelain)" ]; then
		echo "full-smoke: FEHLER — $kennung: der Arbeitsbaum des Ziels ist vor diesem Abschnitt nicht sauber — der Aufruf bricht an seiner eigenen Voraussetzung ab, und der Fall ist dann nicht der zugesagte:" >&2
		git -C "$repo" status --porcelain >&2
		exit 1
	fi
	# Der schreibende Lauf committet SELBST und braucht darum eine Identitaet im Repo:
	# die zwei git-Aufrufe des Werkzeugs rufen `git commit` ohne -c.
	git -C "$repo" config user.email full-smoke@example.invalid
	git -C "$repo" config user.name full-smoke

	# Der Ausgangsstand: eine Slice-Datei in open/, ein verbliebenes Geschwister
	# daneben (das praefixlose AUSGEHEND-Ziel), ein Nachbar in next/ (der
	# EINGEHEND-Verweis per Praefix-Form) und eine ADR, die nach der Repo-Politik des
	# Fragments unberuehrt bleibt.
	mkdir -p "$plan/open" "$plan/next" "$plan/in-progress" "$repo/docs/plan/adr"
	cat >"$plan/open/$name.md" <<'SMOKEEOF'
# Slice slice-smoke-move: E2E des Lifecycle-Wechsels

## 1. Ziel

Nur fuer den E2E des Lifecycle-Wechsels angelegt. Verweis auf ein verbliebenes
Geschwister im selben Verzeichnis: [bleibt](slice-smoke-bleibt.md)
SMOKEEOF
	cat >"$plan/open/slice-smoke-bleibt.md" <<'SMOKEEOF'
# Slice slice-smoke-bleibt: verbliebenes Geschwister

## 1. Ziel

Nur fuer den E2E des Lifecycle-Wechsels angelegt. Diese Datei bleibt liegen.
SMOKEEOF
	cat >"$plan/next/slice-smoke-nachbar.md" <<'SMOKEEOF'
# Nachbar-Datei des E2E

Sie verweist per Praefix-Form auf die bewegte Datei:
[slice-smoke-move](../open/slice-smoke-move.md)
SMOKEEOF
	cat >"$adr" <<'SMOKEEOF'
# ADR-0001: Smoke

Beleg: [Slice](../planning/open/slice-smoke-move.md)
SMOKEEOF
	git -C "$repo" -c user.email=full-smoke@example.invalid -c user.name=full-smoke add -A
	git -C "$repo" -c user.email=full-smoke@example.invalid -c user.name=full-smoke \
		commit -q -m "Lifecycle-Smoke: Ausgangsstand (full-smoke)"

	# (f) KEIN GATE. `make -n` druckt die Kette, ohne sie zu fahren. DIE VORBEDINGUNG
	# STEHT ZUERST: ueber einer leeren Kette waere "slice-mv steht nicht darin" still
	# gruen.
	local kette="" kette_rc=0 fehlt=""
	kette="$( make --no-print-directory -C "$repo" -n gates 2>&1 )" || kette_rc=$?
	if [ "$kette_rc" -ne 0 ]; then
		echo "full-smoke: FEHLER — $kennung: die gates-Kette des Ziels ist nicht lesbar (make -n gates, Exit $kette_rc):" >&2
		printf '%s\n' "$kette" >&2
		exit 1
	fi
	for noetig in 'record-gates.sh' 'baseline-verify.sh' 'state/bin/d-check'; do
		grep -qF -- "$noetig" <<<"$kette" || fehlt="$fehlt [$noetig]"
	done
	if [ -n "$fehlt" ]; then
		echo "full-smoke: FEHLER — $kennung: die gelesene gates-Kette traegt nicht, was sie tragen muss:$fehlt — der Nicht-Gate-Zahn misst dann einen leeren Pruefbereich." >&2
		printf '%s\n' "$kette" >&2
		exit 1
	fi
	if grep -qF -- 'slice-mv' <<<"$kette"; then
		echo "full-smoke: FEHLER — $kennung: die gates-Kette des Ziels nennt slice-mv — ein Move prueft nichts (LH-QA-01)." >&2
		grep -nF -- 'slice-mv' <<<"$kette" >&2
		exit 1
	fi

	# (a)-(d) DER MOVE, in einem Aufruf: er traegt beide Richtungen zugleich.
	local lauf="" lauf_rc=0 lauf_flach=""
	lauf="$( make --no-print-directory -C "$repo" slice-mv SLICE="$name" TO=next 2>&1 )" || lauf_rc=$?
	printf '%s\n' "$lauf"
	lauf_flach="$(tr -s '[:space:]' ' ' <<<"$lauf")"
	if [ "$lauf_rc" -ne 0 ]; then
		echo "full-smoke: FEHLER — $kennung: make slice-mv endet mit Exit $lauf_rc statt mit 0 — der Lifecycle-Wechsel ist im gebootstrappten Repo nicht erreichbar." >&2
		einordnen "make slice-mv im Ziel ($kennung)" "$lauf"
		exit 1
	fi
	if ! grep -qF -- "slice-mv ok: $name.md" <<<"$lauf_flach"; then
		echo "full-smoke: FEHLER — $kennung: der Lauf meldet den Vollzug nicht (rot aus falschem Grund?). Ausgabe:" >&2
		printf '%s\n' "$lauf" >&2
		exit 1
	fi
	if [ ! -f "$plan/next/$name.md" ]; then
		echo "full-smoke: FEHLER — $kennung: $name.md liegt nicht in next/ — der Aufruf meldet einen Vollzug, den er nicht getan hat." >&2
		exit 1
	fi
	if [ -e "$plan/open/$name.md" ]; then
		echo "full-smoke: FEHLER — $kennung: $name.md liegt noch in open/ — git mv hat die Quelle nicht bewegt." >&2
		exit 1
	fi

	# (b) EINGEHEND: der Praefix-Verweis aus der unbewegten Nachbar-Datei zeigt auf
	# das neue Verzeichnis.
	if ! grep -qF -- '../next/slice-smoke-move.md' "$plan/next/slice-smoke-nachbar.md"; then
		echo "full-smoke: FEHLER — $kennung: der eingehende Verweis in $plan/next/slice-smoke-nachbar.md zeigt nicht auf next/ — er ist nach dem Move tot." >&2
		cat "$plan/next/slice-smoke-nachbar.md" >&2
		exit 1
	fi

	# (c) AUSGEHEND: das praefixlose Ziel INNERHALB der bewegten Datei zeigt auf das
	# verbliebene Geschwister in open/.
	if ! grep -qF -- '](../open/slice-smoke-bleibt.md)' "$plan/next/$name.md"; then
		echo "full-smoke: FEHLER — $kennung: das praefixlose Ziel in der bewegten Datei zeigt nicht auf ../open/ — es zeigt nach dem Wechsel ins falsche Verzeichnis." >&2
		cat "$plan/next/$name.md" >&2
		exit 1
	fi

	# (d) DIE ZWEI AUSNAHMEN: die ADR behaelt ihren Verweis auf den alten Ort
	# (Repo-Politik des Fragments: eine Accepted-ADR bekommt keinen Byte-Nachzug).
	if ! grep -qF -- '../planning/open/slice-smoke-move.md' "$adr"; then
		echo "full-smoke: FEHLER — $kennung: die ADR wurde nachgezogen — sie steht in der Ausnahmeliste der Repo-Politik und darf keinen Byte-Nachzug bekommen." >&2
		cat "$adr" >&2
		exit 1
	fi

	# (a) DIE ZWEI COMMITS, und der erste ist ein REINER Move. `git show --numstat`
	# ueber dem Move-Commit traegt fuer einen Rename ohne Inhaltsaenderung genau eine
	# Zeile mit zwei Nullen; jede andere Zahl heisst, dass Move und Inhalt in einem
	# Commit liegen.
	local betreffe="" move_stat="" zeilen=0
	betreffe="$(git -C "$repo" log -2 --format=%s)"
	move_stat="$(git -C "$repo" show --numstat --format= HEAD~1)"
	zeilen="$(grep -c . <<<"$move_stat" || true)"
	if [ "$(printf '%s\n' "$betreffe" | grep -c '^slice-mv:' || true)" -ne 2 ]; then
		echo "full-smoke: FEHLER — $kennung: der Aufruf hat nicht genau zwei slice-mv-Commits angelegt. Message:" >&2
		printf '%s\n' "$betreffe" >&2
		exit 1
	fi
	if ! grep -qF -- '(reiner Move)' <<<"$(printf '%s\n' "$betreffe" | sed -n '2p')"; then
		echo "full-smoke: FEHLER — $kennung: der erste der zwei Commits ist nicht der reine Move (Hard Rule 3.3). Message:" >&2
		printf '%s\n' "$betreffe" >&2
		exit 1
	fi
	if [ "$zeilen" -ne 1 ] || ! grep -qE '^0[[:space:]]+0[[:space:]]' <<<"$move_stat"; then
		echo "full-smoke: FEHLER — $kennung: der Move-Commit traegt eine Inhaltsaenderung — Move und Verweis-Nachzug liegen in EINEM Commit ($zeilen Zeile(n) numstat; erwartet: eine mit 0 0)." >&2
		printf '%s\n' "$move_stat" >&2
		exit 1
	fi
	echo "full-smoke: Lifecycle-Wechsel im Ziel ($kennung): make slice-mv bewegt $name.md nach next/, legt den reinen Move als eigenen Commit an (0 insertions/0 deletions) und zieht den Verweis-Nachzug getrennt davon nach — eingehend die Nachbar-Datei, ausgehend das praefixlose Geschwister; die ADR bleibt nach der Repo-Politik des Fragments unberuehrt."

	# (e) DIE VORAUSSETZUNG: ueber einem unsauberen Arbeitsbaum bricht der Aufruf ab,
	# nennt es und bewegt nichts. Der Fall ist der einzige, der die Sperre ausloest.
	printf '\nNachtrag im Arbeitsbaum (full-smoke)\n' >>"$plan/open/slice-smoke-bleibt.md"
	local schmutzig="" schmutzig_rc=0 schmutzig_flach=""
	schmutzig="$( make --no-print-directory -C "$repo" slice-mv SLICE="$name" TO=done 2>&1 )" || schmutzig_rc=$?
	schmutzig_flach="$(tr -s '[:space:]' ' ' <<<"$schmutzig")"
	if [ "$schmutzig_rc" -eq 0 ]; then
		echo "full-smoke: FEHLER — $kennung: make slice-mv endet ueber einem unsauberen Arbeitsbaum mit Exit 0 — die Voraussetzung greift nicht, und der fremde Diff landet in einem der Commits." >&2
		printf '%s\n' "$schmutzig" >&2
		einordnen "make slice-mv ueber einem unsauberen Arbeitsbaum ($kennung)" "$schmutzig"
		exit 1
	fi
	if ! grep -qF -- 'Arbeitsbaum nicht sauber' <<<"$schmutzig_flach"; then
		echo "full-smoke: FEHLER — $kennung: der Abbruch nennt den unsauberen Arbeitsbaum nicht (rot aus falschem Grund?). Ausgabe:" >&2
		printf '%s\n' "$schmutzig" >&2
		exit 1
	fi
	if [ -e "$plan/done/$name.md" ]; then
		echo "full-smoke: FEHLER — $kennung: der abgebrochene Aufruf hat trotzdem bewegt — die Pruefung steht vor dem git mv, und der Move ist gefallen." >&2
		exit 1
	fi
	if [ ! -f "$plan/next/$name.md" ]; then
		echo "full-smoke: FEHLER — $kennung: der abgebrochene Aufruf hat die Datei aus next/ entfernt." >&2
		exit 1
	fi
	echo "full-smoke: Voraussetzung ($kennung): make slice-mv bricht ueber einem unsauberen Arbeitsbaum ab, nennt den Grund und bewegt nichts:"
	grep -F -- 'Arbeitsbaum nicht sauber' <<<"$schmutzig" | sed -n '1p' | sed 's/^/full-smoke:   /'
	git -C "$repo" checkout -- "$plan/open/slice-smoke-bleibt.md"

	# (g) OHNE VERWEISE BLEIBT ES BEIM EINEN COMMIT. Ein zweiter Slice, auf den
	# nichts zeigt und der auf nichts zeigt: der Nachtrag faellt aus, und der zweite
	# Commit entsteht nicht. Ohne diesen Zweig waere die Haelfte der Zusage gefahren —
	# dass eine Ersetzung anfiel, heisst nicht, dass die leere Menge denselben Weg
	# nimmt.
	cat >"$plan/open/slice-smoke-einsam.md" <<'SMOKEEOF'
# Slice slice-smoke-einsam: ohne Verweise

## 1. Ziel

Nur fuer den E2E des Lifecycle-Wechsels angelegt. Auf diese Datei zeigt nichts,
und sie zeigt auf nichts.
SMOKEEOF
	git -C "$repo" -c user.email=full-smoke@example.invalid -c user.name=full-smoke add -A
	git -C "$repo" -c user.email=full-smoke@example.invalid -c user.name=full-smoke \
		commit -q -m "Lifecycle-Smoke: einsamer Slice (full-smoke)"
	local einsam="" einsam_rc=0 einsam_flach="" einsam_spitze=""
	einsam="$( make --no-print-directory -C "$repo" slice-mv SLICE=slice-smoke-einsam TO=next 2>&1 )" || einsam_rc=$?
	einsam_flach="$(tr -s '[:space:]' ' ' <<<"$einsam")"
	if [ "$einsam_rc" -ne 0 ]; then
		echo "full-smoke: FEHLER — $kennung: make slice-mv endet ohne jeden Verweis mit Exit $einsam_rc statt mit 0." >&2
		printf '%s\n' "$einsam" >&2
		einordnen "make slice-mv ohne Verweise ($kennung)" "$einsam"
		exit 1
	fi
	if ! grep -qF -- 'Kein Verweis zu ziehen' <<<"$einsam_flach"; then
		echo "full-smoke: FEHLER — $kennung: ohne Verweis meldet der Aufruf den einen Commit nicht (rot aus falschem Grund?). Ausgabe:" >&2
		printf '%s\n' "$einsam" >&2
		exit 1
	fi
	einsam_spitze="$(git -C "$repo" log -1 --format=%s)"
	if [ "$einsam_spitze" != "slice-mv: slice-smoke-einsam.md  open/ -> next/ (reiner Move)" ]; then
		echo "full-smoke: FEHLER — $kennung: ohne Verweis steht ein zweiter Commit auf der Spitze — der Nachtrag entsteht dann auch ueber der leeren Menge. Letzte Message:" >&2
		printf '%s\n' "$einsam_spitze" >&2
		exit 1
	fi
	echo "full-smoke: ohne Verweise ($kennung): make slice-mv bewegt slice-smoke-einsam.md und laesst es beim einen Move-Commit — kein zweiter Commit ohne Inhaltsaenderung."

	# (i) DER EXAKTE NAME GEWINNT GEGEN EINEN LAENGEREN PRAEFIX-TREFFER. Zwei Slices,
	# deren einer Name Praefix des anderen ist (slice-smoke-praefix und
	# slice-smoke-praefix-lang): der Aufruf mit dem kuerzeren vollen Namen bewegt genau
	# ihn und laesst den laengeren liegen. Die Quellensuche der emittierten Fassung
	# (quelle_finden) laeuft hier ueber dem Ablageort, den das Fragment aufruft.
	local p
	for p in slice-smoke-praefix slice-smoke-praefix-lang; do
		printf '# Slice %s: Praefix-Paar\n\nNur fuer den E2E der Quellensuche angelegt.\n' "$p" >"$plan/open/$p.md"
	done
	git -C "$repo" -c user.email=full-smoke@example.invalid -c user.name=full-smoke add -A
	git -C "$repo" -c user.email=full-smoke@example.invalid -c user.name=full-smoke \
		commit -q -m "Lifecycle-Smoke: Praefix-Paar (full-smoke)"
	local praefix="" praefix_rc=0
	praefix="$( make --no-print-directory -C "$repo" slice-mv SLICE=slice-smoke-praefix TO=next 2>&1 )" || praefix_rc=$?
	if [ "$praefix_rc" -ne 0 ] || [ ! -e "$plan/next/slice-smoke-praefix.md" ] || [ ! -e "$plan/open/slice-smoke-praefix-lang.md" ]; then
		echo "full-smoke: FEHLER — $kennung: SLICE=slice-smoke-praefix bewegt nicht genau den exakt benannten Slice (Exit $praefix_rc; erwartet next/slice-smoke-praefix.md und open/slice-smoke-praefix-lang.md). Ausgabe:" >&2
		printf '%s\n' "$praefix" >&2
		einordnen "make slice-mv ueber einem Praefix-Paar ($kennung)" "$praefix"
		exit 1
	fi
	echo "full-smoke: Praefix-Paar ($kennung): make slice-mv SLICE=slice-smoke-praefix bewegt den exakt benannten Slice nach next/ und laesst slice-smoke-praefix-lang.md in open/ liegen."

	# (h) FEHLT DAS WERKZEUG, BRICHT DAS ZIEL LAUT AB, OHNE ZU BEWEGEN. Der Fall
	# entsteht im halben Zustand — das Fragment liegt, das Programm daneben nicht;
	# ohne diesen Schritt bliebe die fail-closed-Zusage des Fragments eine
	# Zeichenkette, die kein Lauf beruehrt.
	mv "$werkzeug" "$werkzeug.beiseite"
	local ohnewerk="" ohnewerk_rc=0 ohnewerk_flach=""
	ohnewerk="$( make --no-print-directory -C "$repo" slice-mv SLICE=slice-smoke-einsam TO=done 2>&1 )" || ohnewerk_rc=$?
	mv "$werkzeug.beiseite" "$werkzeug"
	ohnewerk_flach="$(tr -s '[:space:]' ' ' <<<"$ohnewerk")"
	if [ "$ohnewerk_rc" -eq 0 ]; then
		echo "full-smoke: FEHLER — $kennung: ohne Werkzeug endet make slice-mv mit Exit 0 — das Fragment zeigt dann still auf ein Programm, das es nicht gibt." >&2
		printf '%s\n' "$ohnewerk" >&2
		einordnen "make slice-mv ohne Werkzeug ($kennung)" "$ohnewerk"
		exit 1
	fi
	if ! grep -qF -- 'liegt nicht' <<<"$ohnewerk_flach"; then
		echo "full-smoke: FEHLER — $kennung: der Abbruch nennt das fehlende Werkzeug nicht (rot aus falschem Grund?). Ausgabe:" >&2
		printf '%s\n' "$ohnewerk" >&2
		exit 1
	fi
	if [ -e "$plan/done/slice-smoke-einsam.md" ]; then
		echo "full-smoke: FEHLER — $kennung: der abgebrochene Aufruf hat trotzdem bewegt." >&2
		exit 1
	fi
	echo "full-smoke: ohne Werkzeug ($kennung): make slice-mv bricht LAUT ab und nennt die fehlende Datei:"
	grep -F -- 'liegt nicht' <<<"$ohnewerk" | sed -n '1p' | sed 's/^/full-smoke:   /'
}

slice_mv_im_ziel "$tmprepo" "golang"

# slice-032 (LH-FA-06/LH-QA-03): der emittierte Command-Guard muss real greifen —
# nicht nur praesent sein. Wir fuettern ihn mit Hook-JSON: die go-Toolchain (BLOCKED-
# Set --lang go) wird geblockt, ein make-Target durchgelassen. Dieser full-smoke-Schritt
# faehrt zugleich den awk-Pfad (tools/harness/, relativ zu BASH_SOURCE aufgeloest) und
# zeigt, dass Guard + Extraktor mit bash + awk auskommen (kein node/jq). Guard laeuft mit set -e; ein
# Fehler/keine Ausgabe wo Block erwartet wird = rot.
guard="$tmprepo/.claude/hooks/pretooluse-command-guard.sh"
block_out="$(printf '%s' '{"tool_name":"Bash","tool_input":{"command":"go build ./..."}}' | bash "$guard" || true)"
if ! printf '%s' "$block_out" | grep -q '"decision": "block"'; then
	echo "full-smoke: FEHLER — emittierter Guard blockt 'go build' NICHT (BLOCKED-Set/awk-Pfad kaputt? slice-032). Ausgabe: [$block_out]" >&2
	exit 1
fi
pass_out="$(printf '%s' '{"tool_name":"Bash","tool_input":{"command":"make test"}}' | bash "$guard" || true)"
if [ -n "$pass_out" ]; then
	echo "full-smoke: FEHLER — emittierter Guard blockt 'make test' faelschlich (slice-032). Ausgabe: [$pass_out]" >&2
	exit 1
fi
# slice-036: der Guard traegt den universellen Boden GEBACKEN + vereinigt blocked/*. Mit
# --lang go blockt er go (via blocked/go, oben) UND pip (Boden).
pip_out="$(printf '%s' '{"tool_input":{"command":"pip install x"}}' | bash "$guard" || true)"
if ! printf '%s' "$pip_out" | grep -q '"decision": "block"'; then
	echo "full-smoke: FEHLER — emittierter Guard blockt 'pip' NICHT (gebackener Boden kaputt? slice-036). Ausgabe: [$pip_out]" >&2
	exit 1
fi
# FAIL-SAFE (ADR-0007 NEU-H1): der Guard darf NIE fail-open sein. Mit GELEERTEM blocked/
# blockt der gebackene Boden weiter — pip bleibt geblockt, auch ohne jedes Fragment.
rm -f "${tmprepo:?}/tools/harness/blocked/"* 2>/dev/null || true
failsafe_out="$(printf '%s' '{"tool_input":{"command":"pip install x"}}' | bash "$guard" || true)"
if ! printf '%s' "$failsafe_out" | grep -q '"decision": "block"'; then
	echo "full-smoke: FEHLER — Guard blockt pip NICHT mehr nach geleertem blocked/ (fail-OPEN! ADR-0007 NEU-H1). Ausgabe: [$failsafe_out]" >&2
	exit 1
fi

# slice-033 (LH-FA-08): die Workflow-Commands liegen im real gebootstrappten Ziel
# und tragen keine ai-harness-init-interne Referenz (adaptierbar, nicht 1:1 hart).
for rel in implement-slice plan-welle close-welle; do
	if [ ! -f "$tmprepo/.claude/commands/$rel.md" ]; then
		echo "full-smoke: FEHLER — Workflow-Command fehlt: .claude/commands/$rel.md (slice-033)" >&2
		exit 1
	fi
done
if grep -rqE 'ai-harness-init|make mutate|test/mutations' "$tmprepo/.claude/commands/"; then
	echo "full-smoke: FEHLER — emittierter Command traegt ai-harness-init-interne Referenz (slice-033)" >&2
	exit 1
fi

# slice-035 (LH-FA-01/ADR-0007): --lang ist OPTIONAL. Ein SPRACHLOSER Init emittiert die
# Harness + Aggregator + die sprach-agnostischen Fragmente (doc-gate/baseline/enforce) +
# Durchsetzung, OHNE Skelett — `make gates` ist doc-only gruen. Beweis in einem zweiten
# tmp-Repo (der --lang-go-Lauf oben bleibt der One-Shot).
echo "full-smoke: doc-only Bootstrap (OHNE --lang) in ein zweites tmp-Repo ..."
	e2e_abdeckung "LH-FA-01 LH-FA-10 LH-FA-13" "Dieselbe Harness ohne Sprachskelett; die zweite Bootstrap-Variante" "die Rollen-Typen sind sprach-agnostisch und UNBEDINGT"
( DCHECK_CARRIER="$dcheck_carrier" "$tmpbin/ai-harness-init" --name full-smoke-doc "$tmprepo_doc" )
# slice-097, zweite Variante: die Rollen-Typen sind sprach-agnostisch und UNBEDINGT —
# sie haengen an keinem Laufzeit-Ausgang. Auch hier vor dem Gate-Lauf.
baum_aussagen_im_ziel "$tmprepo_doc" "sprachlos"
rollen_typen_im_ziel "$tmprepo_doc" "sprachlos"
quellen_pointer_im_ziel "$tmprepo_doc" "sprachlos"
# slice-098, zweite Variante: die Feldliste beschreibt eine sprach-agnostische Erfassung
# und teilt darum keinen --lang-Zweig. Ein Zahn in nur einer Variante belegte das nicht.
feldliste_im_ziel "$tmprepo_doc" "sprachlos"
git init -q "$tmprepo_doc"
echo "full-smoke: doc-only im Ziel: make -j gates (docs-check + baseline-verify + record-gates, KEIN Code-Gate) ..."
	e2e_abdeckung "LH-FA-01 LH-FA-06 LH-FA-10 LH-FA-13 LH-FA-15 LH-FA-16 LH-FA-17 LH-QA-01" "Das sprachlose Ziel faehrt ein reines Doku-Gate, ohne Code-Gate; die Erfassung ist nur teilweise gemessen (FA-13: Pflichtfeld-Schluessel und Feldlisten-Abgleich; FA-15: Rolle besetzt und leer heisst unbekannt, nicht tool_response.agentType, nicht die Lesevorschrift; FA-16: Aufbewahrung und fail-open fuer einen gueltigen Payload; FA-17: nur Abdeckung zuerst)" "sprachloser make gates ist NICHT Exit 0"
doc_rc=0
doc_out="$( DCHECK_CARRIER="$dcheck_carrier" make -j -C "$tmprepo_doc" gates 2>&1 )" || doc_rc=$?
printf '%s\n' "$doc_out"
if [ "$doc_rc" -ne 0 ]; then
	echo "full-smoke: FEHLER — sprachloser make gates ist NICHT Exit 0 (doc-only-Gate verletzt, LH-FA-01/slice-035)." >&2
	einordnen "make -j gates im sprachlosen Ziel" "$doc_out"
	exit 1
fi
# Die sprach-agnostischen Checks MUESSEN laufen (docs-check + baseline-verify) ...
doc_missing=""
for marker in "geprüft" "Integritaet + Vollstaendigkeit"; do
	grep -qF -- "$marker" <<<"$doc_out" || doc_missing="$doc_missing [$marker]"
done
if [ -n "$doc_missing" ]; then
	echo "full-smoke: FEHLER — sprachloser make gates ohne Beleg fuer:$doc_missing — stilles Teilmengen-Gate? (LH-QA-01)" >&2
	exit 1
fi
# ... und die Code-Gates (lint/build/test) DUERFEN NICHT laufen (kein halluziniertes
# Code-Gate ohne Sprache): weder ein --target-Aufruf im Output noch ein Skelett am Ziel.
if printf '%s\n' "$doc_out" | grep -qE -- '--target (lint|build|test)'; then
	echo "full-smoke: FEHLER — sprachloser make gates faehrt ein Code-Gate (--target ...) OHNE Sprache (halluziniertes Gate, LH-QA-01)." >&2
	exit 1
fi
for skel in go.mod cmd/app/main.go harness/mk/go.mk Dockerfile; do
	if [ -e "$tmprepo_doc/$skel" ]; then
		echo "full-smoke: FEHLER — sprachloser Init legte ein Skelett-Artefakt an: $skel (soll nur mit --lang, slice-035)." >&2
		exit 1
	fi
done

# slice-036: der SPRACHLOSE emittierte Guard traegt den gebackenen Boden (blockt pip) —
# aber KEIN blocked/go (sprachlos wird kein Fragment emittiert), also blockt er go NICHT.
guard_doc="$tmprepo_doc/.claude/hooks/pretooluse-command-guard.sh"
docpip_out="$(printf '%s' '{"tool_input":{"command":"pip install x"}}' | bash "$guard_doc" || true)"
if ! printf '%s' "$docpip_out" | grep -q '"decision": "block"'; then
	echo "full-smoke: FEHLER — sprachloser Guard blockt 'pip' NICHT (gebackener Boden kaputt? slice-036). Ausgabe: [$docpip_out]" >&2
	exit 1
fi
docgo_out="$(printf '%s' '{"tool_input":{"command":"go build ./..."}}' | bash "$guard_doc" || true)"
if [ -n "$docgo_out" ]; then
	echo "full-smoke: FEHLER — sprachloser Guard blockt 'go' faelschlich (nur der Boden soll greifen, kein blocked/go; slice-036). Ausgabe: [$docgo_out]" >&2
	exit 1
fi
if [ -e "$tmprepo_doc/tools/harness/blocked" ]; then
	echo "full-smoke: FEHLER — sprachloser Init legte tools/harness/blocked/ an (soll nur mit --lang; slice-036)." >&2
	exit 1
fi

# slice-096, zweite Variante: die Erfassung ist SPRACH-AGNOSTISCH — sie beobachtet
# Werkzeug-Aufrufe, und die entstehen auch in einem Ziel ohne Skelett. Dieselbe Pruefung
# wie oben: ein Zahn in nur einer Variante liesse die andere ungemessen.
traeger_im_ziel "$tmprepo_doc" "sprachlos"

# slice-037 (LH-FA-04/ADR-0007): add-lang ergaenzt dem gebootstrappten (hier: sprachlosen)
# Repo ein Sprachmodul WIEDERHOLBAR (Mono-Repo). Zwei Aufrufe (apps/api + apps/web) am
# doc-only-Repo: das geteilte blocked/go wird beim zweiten NICHT als Kollision abgebrochen
# (skip-if-present), beide modul-scoped Code-Gate-Fragmente koexistieren, und `make -j gates`
# faehrt danach ZUSAETZLICH die modul-scoped Go-Gates BEIDER Module (Build-Kontext je <pfad>).
echo "full-smoke: add-lang go apps/api + apps/web ins doc-only-Repo (Mono-Repo, wiederholbar, slice-037) ..."
	e2e_abdeckung "LH-FA-04 LH-QA-01" "Zwei Sprachmodule in einem Ziel koexistieren, ihre Gates laufen beide" "Mono-Repo/Wiederholbarkeit kaputt"
( cd "$tmprepo_doc" && DCHECK_CARRIER="$dcheck_carrier" SKEL_GO_VERSION="$GO_VERSION" "$tmpbin/ai-harness-init" add-lang go apps/api )
( cd "$tmprepo_doc" && DCHECK_CARRIER="$dcheck_carrier" SKEL_GO_VERSION="$GO_VERSION" "$tmpbin/ai-harness-init" add-lang go apps/web )
for rel in apps/api/go.mod apps/api/Dockerfile apps/api/cmd/app/main.go harness/mk/apps-api.mk \
           apps/web/go.mod harness/mk/apps-web.mk tools/harness/blocked/go; do
	if [ ! -e "$tmprepo_doc/$rel" ]; then
		echo "full-smoke: FEHLER — add-lang dropte $rel nicht (Mono-Repo/Wiederholbarkeit kaputt, slice-037)." >&2
		exit 1
	fi
done
addlang_rc=0
addlang_out="$( DCHECK_CARRIER="$dcheck_carrier" make -j -C "$tmprepo_doc" gates 2>&1 )" || addlang_rc=$?
printf '%s\n' "$addlang_out"
if [ "$addlang_rc" -ne 0 ]; then
	echo "full-smoke: FEHLER — make gates nach add-lang ist NICHT Exit 0 (Mono-Repo-Modul kaputt, slice-037)." >&2
	einordnen "make -j gates nach add-lang go (apps/api + apps/web)" "$addlang_out"
	exit 1
fi
# Beide modul-scoped Go-Gates MUESSEN gelaufen sein: die Recipe-Echos der emittierten
# host-native Ziele (cd apps/<m> && golangci-lint/go test — der Marker "golangci-lint
# run" ist je Modul-Ziel gleich, die Kontexte stehen im cd-echo) UND beide
# Build-Kontexte (apps/api + apps/web) im Recipe-Echo — waere ein Target kollidiert
# (unscoped `test`), liefe nur EIN Modul, ein Kontext fehlte -> hier rot (LH-QA-01,
# Mono-Repo-Kollisionsfreiheit).
addlang_missing=""
for marker in "golangci-lint run" "go test ./" "apps/api" "apps/web"; do
	grep -qF -- "$marker" <<<"$addlang_out" || addlang_missing="$addlang_missing [$marker]"
done
if [ -n "$addlang_missing" ]; then
	echo "full-smoke: FEHLER — make gates nach add-lang ohne Beleg fuer:$addlang_missing — Modul-Gate/Kollision? (slice-037/LH-QA-01)." >&2
	exit 1
fi
# Der Guard blockt jetzt go (blocked/go via add-lang) — vorher (sprachlos) tat er das nicht.
addlanggo_out="$(printf '%s' '{"tool_input":{"command":"go build ./..."}}' | bash "$guard_doc" || true)"
if ! printf '%s' "$addlanggo_out" | grep -q '"decision": "block"'; then
	echo "full-smoke: FEHLER — Guard blockt 'go' nach add-lang NICHT (blocked/go via add-lang kaputt, slice-037). Ausgabe: [$addlanggo_out]" >&2
	exit 1
fi

# slice-039 (LH-FA-04/ADR-0007): add-lang ergaenzt eine ZWEITE SPRACHE (cpp) DEMSELBEN
# Mono-Repo — gemischte Sprachen koexistieren (go apps/api+apps/web, jetzt cpp apps/engine).
# `add-lang cpp apps/engine` dropt das cpp-Skelett (CMake/Dockerfile/.clang-tidy) + das
# modul-scoped Code-Gate-Fragment + blocked/cpp; danach faehrt `make -j gates` ZUSAETZLICH
# die REALEN C++-Gates (cmake build + ctest + clang-tidy am Host) — der reale Gate-Lauf
# ist der LH-QA-01-Beweis, dass die C++-Toolchain wirklich lief (kein halluziniertes Gate).
echo "full-smoke: add-lang cpp apps/engine ins Mono-Repo (zweite Sprache, slice-039) ..."
	e2e_abdeckung "LH-FA-04 LH-QA-01" "Eine zweite Sprache im selben Ziel, mit den realen C++-Gates" "zweite Sprache kaputt"
( cd "$tmprepo_doc" && "$tmpbin/ai-harness-init" add-lang cpp apps/engine )
for rel in apps/engine/CMakeLists.txt apps/engine/Dockerfile apps/engine/src/main.cpp \
           apps/engine/.clang-tidy apps/engine/tests/test_main.cpp \
           harness/mk/apps-engine.mk tools/harness/blocked/cpp; do
	if [ ! -e "$tmprepo_doc/$rel" ]; then
		echo "full-smoke: FEHLER — add-lang cpp dropte $rel nicht (zweite Sprache kaputt, slice-039)." >&2
		exit 1
	fi
done
cpp_rc=0
# -Otarget (Output-Sync pro Target): mit dem gemischten Mono-Repo laufen jetzt 9 Docker-
# Builds parallel (6 Go + 3 C++); der lange apt-Lauf des C++-Bildes flutet BuildKit-\r-
# Progress, der ohne Output-Sync die make-Recipe-Echo-Zeilen ANDERER Targets zerhackt
# (der Marker-Grep unten faende die Recipe-Zeile dann nicht). -Otarget puffert je Target
# und gibt sie zusammenhaengend aus — semantik-neutral, nur die Ausgabe-Reihenfolge.
cpp_out="$( DCHECK_CARRIER="$dcheck_carrier" A_CHECK_CARRIER="$acheck_carrier" make "${MAKE_JFLAGS[@]}" -C "$tmprepo_doc" gates 2>&1 )" || cpp_rc=$?
printf '%s\n' "$cpp_out"
if [ "$cpp_rc" -ne 0 ]; then
	echo "full-smoke: FEHLER — make gates nach add-lang cpp ist NICHT Exit 0 (C++-Gate kaputt, slice-039)." >&2
	einordnen "make -j gates nach add-lang cpp (apps/engine)" "$cpp_out"
	exit 1
fi
# Das cpp-Gate MUSS real gelaufen sein: je Rezept-Zweig die Recipe-Echo-Zeile —
# Build-Kontext apps/engine und Test-Ziel als Docker-Echo (Tag apps-engine:test)
# oder am Host als ctest-Aufruf (ADR-0109); fehlt beide, lief es nicht — hier rot (LH-QA-01).
cpp_missing=""
for marker in "apps/engine" "apps-engine:test|ctest --test-dir build"; do
	grep -qE -- "$marker" <<<"$cpp_out" || cpp_missing="$cpp_missing [$marker]"
done
if [ -n "$cpp_missing" ]; then
	echo "full-smoke: FEHLER — make gates nach add-lang cpp ohne Beleg fuer:$cpp_missing — C++-Gate lief nicht? (slice-039/LH-QA-01)." >&2
	exit 1
fi
# Der Guard blockt jetzt eine C++-Host-Toolchain (blocked/cpp via add-lang) — cmake geblockt.
cppguard_out="$(printf '%s' '{"tool_input":{"command":"cmake -B build"}}' | bash "$guard_doc" || true)"
if ! printf '%s' "$cppguard_out" | grep -q '"decision": "block"'; then
	echo "full-smoke: FEHLER — Guard blockt 'cmake' nach add-lang cpp NICHT (blocked/cpp kaputt, slice-039). Ausgabe: [$cppguard_out]" >&2
	exit 1
fi

# LH-FA-04/ADR-0088: add-lang kotlin ergaenzt eine DRITTE Sprache demselben Mono-Repo — das
# JVM-Gradle-Einzelmodul (settings.gradle.kts, build.gradle.kts, Dockerfile, detekt.yml) plus
# modul-scoped Code-Gate-Fragment und blocked/kotlin. Danach faehrt `make -j gates`
# zusaetzlich die realen Kotlin-Gates am Host (assemble, test, detekt); der reale
# Lauf ist der LH-QA-01-Beleg, dass die Stages existieren und das Skelett lint-sauber ist.
echo "full-smoke: add-lang kotlin apps/kt ins Mono-Repo (dritte Sprache, JVM-Gradle) ..."
	e2e_abdeckung "LH-FA-04 LH-FA-06 LH-QA-01" "Eine dritte Sprache (Kotlin, flat) im selben Ziel, mit den realen Gradle-Gates (assemble, test, detekt) und dem Guard, der gradle build blockt" "Kotlin-Gate kaputt"
( cd "$tmprepo_doc" && "$tmpbin/ai-harness-init" add-lang kotlin apps/kt )
for rel in apps/kt/settings.gradle.kts apps/kt/build.gradle.kts apps/kt/Dockerfile apps/kt/detekt.yml \
           apps/kt/src/main/kotlin/app/Main.kt apps/kt/src/test/kotlin/app/MainTest.kt \
           harness/mk/apps-kt.mk tools/harness/blocked/kotlin; do
	if [ ! -e "$tmprepo_doc/$rel" ]; then
		echo "full-smoke: FEHLER — add-lang kotlin dropte $rel nicht (dritte Sprache kaputt)." >&2
		exit 1
	fi
done
kt_rc=0
kt_out="$( DCHECK_CARRIER="$dcheck_carrier" A_CHECK_CARRIER="$acheck_carrier" make "${MAKE_JFLAGS[@]}" -C "$tmprepo_doc" gates 2>&1 )" || kt_rc=$?
printf '%s\n' "$kt_out"
if [ "$kt_rc" -ne 0 ]; then
	echo "full-smoke: FEHLER — make gates nach add-lang kotlin ist NICHT Exit 0 (Kotlin-Gate kaputt)." >&2
	einordnen "make -j gates nach add-lang kotlin (apps/kt)" "$kt_out"
	exit 1
fi
# Die drei Kotlin-Gates MUESSEN real gelaufen sein: je Ziel die Recipe-Zeile des
# modul-scoped Fragments (Kontext apps/kt) und der detekt-Schritt der lint-Stage im
# BuildKit-Protokoll — er steht dort auch, wenn die Schicht aus dem Cache kommt.
kt_missing=""
for marker in "gradle --no-daemon test" "gradle --no-daemon detekt" "gradle --no-daemon assemble"; do
	grep -qF -- "$marker" <<<"$kt_out" || kt_missing="$kt_missing [$marker]"
done
if [ -n "$kt_missing" ]; then
	echo "full-smoke: FEHLER — make gates nach add-lang kotlin ohne Beleg fuer:$kt_missing — Kotlin-Gate lief nicht?" >&2
	exit 1
fi
# Der Guard blockt jetzt die Kotlin-Host-Toolchain (blocked/kotlin via add-lang).
ktguard_out="$(printf '%s' '{"tool_input":{"command":"gradle build"}}' | bash "$guard_doc" || true)"
if ! grep -q '"decision": "block"' <<<"$ktguard_out"; then
	echo "full-smoke: FEHLER — Guard blockt 'gradle' nach add-lang kotlin NICHT (blocked/kotlin kaputt). Ausgabe: [$ktguard_out]" >&2
	exit 1
fi

# LH-FA-04/ADR-0094: add-lang java ergaenzt eine VIERTE Sprache demselben Mono-Repo — das
# JVM-Gradle-Einzelmodul (settings.gradle.kts, build.gradle.kts, config/checkstyle/checkstyle.xml,
# Dockerfile) plus modul-scoped Code-Gate-Fragment und blocked/java. Danach faehrt
# `make -j gates` zusaetzlich die realen Java-Gates am Host (assemble, test,
# checkstyle). Der Lint hat einen roten und einen gruenen Fall (test/mutations/683, 684): ein
# unbenutzter Import in Main.java faerbt lint-apps-java rot mit [UnusedImports] an dieser Datei,
# die zurueckgenommene Datei haelt ihn wieder gruen. Der Guard blockt mvn, das allein
# blocked/java fuehrt. `--arch hexagonal` ist nicht getragen und endet mit Exit 2 ohne Artefakt.
echo "full-smoke: add-lang java apps/java ins Mono-Repo (vierte Sprache, JVM-Gradle) ..."
	e2e_abdeckung "LH-FA-04 LH-FA-06 LH-QA-01" "Eine vierte Sprache (Java, flat) im selben Ziel, mit den realen Gradle-Gates (assemble, test, checkstyle), dem roten und dem gruenen Lint-Fall (unbenutzter Import faerbt lint rot mit UnusedImports) und dem Guard, der mvn blockt; add-lang java --arch hexagonal endet mit Exit 2 ohne Artefakt; NICHT gemessen: der Root-Bootstrap mit Gate-Lauf, ein gemischter Root mit Java" "Java-Gate kaputt"
java_start=$SECONDS
( cd "$tmprepo_doc" && "$tmpbin/ai-harness-init" add-lang java apps/java )
for rel in apps/java/settings.gradle.kts apps/java/build.gradle.kts apps/java/Dockerfile \
           apps/java/config/checkstyle/checkstyle.xml \
           apps/java/src/main/java/app/Main.java apps/java/src/test/java/app/MainTest.java \
           harness/mk/apps-java.mk tools/harness/blocked/java; do
	if [ ! -e "$tmprepo_doc/$rel" ]; then
		echo "full-smoke: FEHLER — add-lang java dropte $rel nicht (vierte Sprache kaputt)." >&2
		exit 1
	fi
done
java_rc=0
java_out="$( DCHECK_CARRIER="$dcheck_carrier" A_CHECK_CARRIER="$acheck_carrier" make "${MAKE_JFLAGS[@]}" -C "$tmprepo_doc" gates 2>&1 )" || java_rc=$?
printf '%s\n' "$java_out"
if [ "$java_rc" -ne 0 ]; then
	echo "full-smoke: FEHLER — make gates nach add-lang java ist NICHT Exit 0 (Java-Gate kaputt)." >&2
	einordnen "make -j gates nach add-lang java (apps/java)" "$java_out"
	exit 1
fi
# Die drei Java-Gates MUESSEN real gelaufen sein: je Ziel die Recipe-Zeile des modul-scoped
# Fragments (Kontext apps/java) und der checkstyle-Schritt der lint-Stage im BuildKit-Protokoll
# — er steht dort auch, wenn die Schicht aus dem Cache kommt.
java_missing=""
for marker in "gradle --no-daemon test" "gradle --no-daemon checkstyleMain checkstyleTest" \
              "gradle --no-daemon assemble"; do
	grep -qF -- "$marker" <<<"$java_out" || java_missing="$java_missing [$marker]"
done
if [ -n "$java_missing" ]; then
	echo "full-smoke: FEHLER — make gates nach add-lang java ohne Beleg fuer:$java_missing — Java-Gate lief nicht?" >&2
	exit 1
fi
# Der Guard blockt jetzt mvn (blocked/java via add-lang); mvn steht in keinem anderen Fragment.
javaguard_out="$(printf '%s' '{"tool_input":{"command":"mvn clean package"}}' | bash "$guard_doc" || true)"
if ! grep -q '"decision": "block"' <<<"$javaguard_out"; then
	echo "full-smoke: FEHLER — Guard blockt 'mvn' nach add-lang java NICHT (blocked/java kaputt). Ausgabe: [$javaguard_out]" >&2
	exit 1
fi
# Der rote Lint-Fall: ein unbenutzter Import in Main.java (Zeile 4, hinter der package-Zeile).
java_main="$tmprepo_doc/apps/java/src/main/java/app/Main.java"
cp "$java_main" "$java_main.orig"
psed_i 's|^package app;$|&\
\
import java.util.List;|' "$java_main"
javalint_rc=0
javalint_out="$( make -C "$tmprepo_doc" lint-apps-java 2>&1 )" || javalint_rc=$?
mv "$java_main.orig" "$java_main"
if [ "$javalint_rc" -eq 0 ]; then
	echo "full-smoke: FEHLER — das Java-Lint bleibt bei einem unbenutzten Import gruen (zahnloses Gate, AGENTS.md §3.6/LH-QA-01; Java-Gate kaputt)." >&2
	printf '%s\n' "$javalint_out" >&2
	exit 1
fi
if ! grep -qF -- 'Main.java:4:8: Unused import - java.util.List. [UnusedImports]' <<<"$javalint_out"; then
	echo "full-smoke: FEHLER — Java-Lint rot, aber nicht mit [UnusedImports] an Main.java (rot aus falschem Grund?). Ausgabe:" >&2
	printf '%s\n' "$javalint_out" >&2
	einordnen "make lint-apps-java (Lint-Zahn, java)" "$javalint_out"
	exit 1
fi
echo "full-smoke: Java-Lint-Zahn belegt (unbenutzter Import faerbt lint rot, danach zurueckgenommen):"
grep -F -- 'UnusedImports' <<<"$javalint_out" | sed -n '1,2s/^/full-smoke:   /p'
javalint2_rc=0
javalint2_out="$( make -C "$tmprepo_doc" lint-apps-java 2>&1 )" || javalint2_rc=$?
if [ "$javalint2_rc" -ne 0 ]; then
	echo "full-smoke: FEHLER — das Java-Lint ist nach der Ruecknahme des Imports NICHT gruen (Java-Gate kaputt)." >&2
	einordnen "make lint-apps-java (nach Ruecknahme)" "$javalint2_out"
	exit 1
fi
# hexagonal ist nicht getragen: add-lang endet mit Exit 2 und legt kein Modul an (hexslice: eigene Stufe).
javahex_rc=0
( cd "$tmprepo_doc" && "$tmpbin/ai-harness-init" add-lang java apps/javahex --arch hexagonal ) || javahex_rc=$?
if [ "$javahex_rc" -ne 2 ]; then
	echo "full-smoke: FEHLER — add-lang java --arch hexagonal rc=$javahex_rc, want 2 (nicht getragene Kombination wird nicht abgelehnt)." >&2
	exit 1
fi
if [ -e "$tmprepo_doc/apps/javahex/build.gradle.kts" ]; then
	echo "full-smoke: FEHLER — die nicht getragene Kombination java+hexagonal legte ein Geruestung-Artefakt an (still statt Exit 2)." >&2
	exit 1
fi
echo "full-smoke: Java-Stufe dauerte $(( SECONDS - java_start ))s (add-lang, make -j gates, Lint-Zahn, Exit-2-Fall)."

# LH-FA-04/ADR-0095: add-lang python ergaenzt eine FUENFTE Sprache demselben Mono-Repo — das
# Einzelprojekt im src-Layout (pyproject.toml, requirements-dev.txt, Dockerfile, src/app,
# tests) plus modul-scoped Code-Gate-Fragment und blocked/python. Danach faehrt
# `make -j gates` zusaetzlich die realen Python-Gates am Host (compileall, pytest,
# ruff, mypy). Der Lint hat zwei rote Faelle und einen gruenen (test/mutations/695 bis 697):
# ein unbenutzter Import in main.py faerbt lint-apps-python rot mit F401 an dieser Datei, ein
# relativer Import in rel.py faerbt es rot mit TID252 (ban-relative-imports = "all"), und die
# zurueckgenommenen Dateien halten es wieder gruen. Der Guard blockt pytest, das allein
# blocked/python fuehrt. `--arch hexagonal` ist nicht getragen und endet mit Exit 2 ohne
# Artefakt.
echo "full-smoke: add-lang python apps/python ins Mono-Repo (fuenfte Sprache, pip + pytest/ruff/mypy) ..."
e2e_abdeckung "LH-FA-04 LH-FA-06 LH-QA-01" "Eine fuenfte Sprache (Python, flat) im selben Ziel, mit den realen Gates (compileall, pytest, ruff, mypy strict), den roten Lint-Faellen (unbenutzter Import faerbt lint rot mit F401, ein relativer Import mit TID252), dem gruenen Fall nach der Ruecknahme und dem Guard, der pytest blockt; add-lang python --arch hexagonal endet mit Exit 2 ohne Artefakt; NICHT gemessen: der Root-Bootstrap mit Gate-Lauf, ein gemischter Root mit Python, die Reproduzierbarkeit zweier Bauten (transitive Abhaengigkeiten ungepinnt)" "Python-Gate kaputt"
python_start=$SECONDS
( cd "$tmprepo_doc" && "$tmpbin/ai-harness-init" add-lang python apps/python )
for rel in apps/python/pyproject.toml apps/python/requirements-dev.txt apps/python/Dockerfile \
           apps/python/src/app/__init__.py apps/python/src/app/main.py apps/python/tests/test_main.py \
           harness/mk/apps-python.mk tools/harness/blocked/python; do
	if [ ! -e "$tmprepo_doc/$rel" ]; then
		echo "full-smoke: FEHLER — add-lang python dropte $rel nicht (fuenfte Sprache kaputt)." >&2
		exit 1
	fi
done
python_rc=0
python_out="$( DCHECK_CARRIER="$dcheck_carrier" A_CHECK_CARRIER="$acheck_carrier" make "${MAKE_JFLAGS[@]}" -C "$tmprepo_doc" gates 2>&1 )" || python_rc=$?
printf '%s\n' "$python_out"
if [ "$python_rc" -ne 0 ]; then
	echo "full-smoke: FEHLER — make gates nach add-lang python ist NICHT Exit 0 (Python-Gate kaputt)." >&2
	einordnen "make -j gates nach add-lang python (apps/python)" "$python_out"
	exit 1
fi
# Die drei Python-Gates MUESSEN real gelaufen sein: je Ziel die Recipe-Zeile des modul-scoped
# Fragments (Kontext apps/python) im make-Echo — die Rezept-Zeile steht dort nur bei dem
# gelaufenen Rezept-Zweig, kein BuildKit-Lauf mehr, den der Cache-Eintrag ersetzt haette.
python_missing=""
for marker in "python3 -m pytest" "ruff check . && ruff format --check . && mypy" \
              "python3 -m compileall -q src"; do
	grep -qF -- "$marker" <<<"$python_out" || python_missing="$python_missing [$marker]"
done
if [ -n "$python_missing" ]; then
	echo "full-smoke: FEHLER — make gates nach add-lang python ohne Beleg fuer:$python_missing — Python-Gate lief nicht?" >&2
	exit 1
fi
# Der Guard blockt jetzt pytest (blocked/python via add-lang); pytest steht in keinem anderen Fragment.
pythonguard_out="$(printf '%s' '{"tool_input":{"command":"pytest -q"}}' | bash "$guard_doc" || true)"
if ! grep -q '"decision": "block"' <<<"$pythonguard_out"; then
	echo "full-smoke: FEHLER — Guard blockt 'pytest' nach add-lang python NICHT (blocked/python kaputt). Ausgabe: [$pythonguard_out]" >&2
	exit 1
fi
# Der rote Lint-Fall F401: ein unbenutzter Import in main.py (Zeile 3, hinter dem Docstring).
python_main="$tmprepo_doc/apps/python/src/app/main.py"
cp "$python_main" "$python_main.orig"
psed_i 's|^"""Command app.*$|&\
\
import os|' "$python_main"
pythonlint_rc=0
pythonlint_out="$( make -C "$tmprepo_doc" lint-apps-python 2>&1 )" || pythonlint_rc=$?
mv "$python_main.orig" "$python_main"
if [ "$pythonlint_rc" -eq 0 ]; then
	echo "full-smoke: FEHLER — das Python-Lint bleibt bei einem unbenutzten Import gruen (zahnloses Gate, AGENTS.md §3.6/LH-QA-01; Python-Gate kaputt)." >&2
	printf '%s\n' "$pythonlint_out" >&2
	exit 1
fi
if ! grep -qF -- 'F401 [*]' <<<"$pythonlint_out" || ! grep -qF -- 'imported but unused' <<<"$pythonlint_out" || ! grep -qF -- 'src/app/main.py:3:8' <<<"$pythonlint_out"; then
	echo "full-smoke: FEHLER — Python-Lint rot, aber nicht mit F401 an main.py (rot aus falschem Grund?). Ausgabe:" >&2
	printf '%s\n' "$pythonlint_out" >&2
	einordnen "make lint-apps-python (Lint-Zahn F401, python)" "$pythonlint_out"
	exit 1
fi
echo "full-smoke: Python-Lint-Zahn F401 belegt (unbenutzter Import faerbt lint rot, danach zurueckgenommen):"
grep -F -- 'F401' <<<"$pythonlint_out" | sed -n '1s/^/full-smoke:   /p'
# Der rote Lint-Fall TID252: ein Geschwister-Import `from . import main` in rel.py. Die Datei
# nutzt den Import, damit F401 nicht mitfaerbt — rot ist allein ban-relative-imports = "all".
python_rel="$tmprepo_doc/apps/python/src/app/rel.py"
printf '%s\n' '"""Relative-import probe."""' '' 'from . import main' '' '' 'def probe() -> str:' '    return main.greeting("x")' >"$python_rel"
pythonrel_rc=0
pythonrel_out="$( make -C "$tmprepo_doc" lint-apps-python 2>&1 )" || pythonrel_rc=$?
rm -f "$python_rel"
if [ "$pythonrel_rc" -eq 0 ]; then
	echo "full-smoke: FEHLER — das Python-Lint bleibt bei einem relativen Import gruen (ban-relative-imports wirkt nicht; Python-Gate kaputt)." >&2
	printf '%s\n' "$pythonrel_out" >&2
	exit 1
fi
if ! grep -qF -- 'TID252 Prefer absolute imports over relative imports' <<<"$pythonrel_out" || ! grep -qF -- 'src/app/rel.py:3:1' <<<"$pythonrel_out"; then
	echo "full-smoke: FEHLER — Python-Lint rot, aber nicht mit TID252 an rel.py (rot aus falschem Grund?). Ausgabe:" >&2
	printf '%s\n' "$pythonrel_out" >&2
	einordnen "make lint-apps-python (Lint-Zahn TID252, python)" "$pythonrel_out"
	exit 1
fi
echo "full-smoke: Python-Lint-Zahn TID252 belegt (relativer Import faerbt lint rot, danach zurueckgenommen):"
grep -F -- 'TID252' <<<"$pythonrel_out" | sed -n '1s/^/full-smoke:   /p'
pythonlint2_rc=0
pythonlint2_out="$( make -C "$tmprepo_doc" lint-apps-python 2>&1 )" || pythonlint2_rc=$?
if [ "$pythonlint2_rc" -ne 0 ]; then
	echo "full-smoke: FEHLER — das Python-Lint ist nach der Ruecknahme der Proben NICHT gruen (Python-Gate kaputt)." >&2
	einordnen "make lint-apps-python (nach Ruecknahme)" "$pythonlint2_out"
	exit 1
fi
# hexagonal ist nicht getragen: Exit 2 und kein Modul.
pythonhexagonal_rc=0
( cd "$tmprepo_doc" && "$tmpbin/ai-harness-init" add-lang python apps/pythonhexagonal --arch hexagonal ) || pythonhexagonal_rc=$?
if [ "$pythonhexagonal_rc" -ne 2 ]; then
	echo "full-smoke: FEHLER — add-lang python --arch hexagonal rc=$pythonhexagonal_rc, want 2 (nicht getragene Kombination wird nicht abgelehnt)." >&2
	exit 1
fi
if [ -e "$tmprepo_doc/apps/pythonhexagonal/pyproject.toml" ]; then
	echo "full-smoke: FEHLER — die nicht getragene Kombination python+hexagonal legte ein Geruestung-Artefakt an (still statt Exit 2)." >&2
	exit 1
fi
echo "full-smoke: Python-Stufe dauerte $(( SECONDS - python_start ))s (add-lang, make -j gates, Lint-Zaehne, Exit-2-Fall)."

# LH-FA-07/ADR-0095 Festlegung 5: dasselbe Schicht-Layout in Python. Die Schichten sind
# Verzeichnisse, der Dateipfad ist das Modul, a-check loest `from app.… import …` nur ueber den
# resolution-Block der emittierten .a-check.yml auf (fixed-root, Root src/app, package_base app).
# Loest kein Import auf, bleibt das Gate gruen und a-check gibt den Hinweis "0 von N
# Import-Symbolen" aus — darum prueft die Stufe dessen Abwesenheit im gruenen Lauf (in dem
# InMemoryRepository den Port erbt und importiert: die Kante driven_adapters -> ports_outbound)
# und danach den roten Fall: ein Import aus der Domain in einen Adapter faerbt das Arch-Gate mit
# core-impurity, an genau dieser Datei. Die Gates lint (ruff, mypy strict), test und build laufen
# im selben make gates ueber dem Skelett.
echo "full-smoke: add-lang python apps/pythonhexslice --arch hexslice (Arch-Achse, Python) ..."
e2e_abdeckung "LH-FA-04 LH-FA-07 LH-QA-01" "Das Schicht-Layout in Python (Verzeichnisse) mit Arch-Gate: make gates gruen ohne den Hinweis auf nicht aufloesende Import-Symbole (ein Adapter, der seinen Port erbt, ist gruen), ein Import aus der Domain in einen Adapter faerbt das Arch-Gate rot mit core-impurity; NICHT gemessen: die uebrigen Richtungs-Regeln, ein relativer Import (a-check extrahiert ihn nicht, ruff TID252 faerbt nur den Lint-Fall der flat-Stufe), ein voll qualifizierter Name ohne Import, ein dynamischer Import, ein Import in einem Paket-Marker __init__.py, dessen Ziel selbst in keiner Schicht liegt oder nicht aufloest (a-check meldet nur den Import in eine Schicht)" "Python-hexSlice-Gate kaputt"
pythonhexslice_start=$SECONDS
( cd "$tmprepo_doc" && A_CHECK_CARRIER="$acheck_carrier" "$tmpbin/ai-harness-init" add-lang python apps/pythonhexslice --arch hexslice )
for rel in apps/pythonhexslice/src/app/hexagon/domain/example/greeting.py \
           apps/pythonhexslice/src/app/hexagon/application/example/greet/handler.py \
           apps/pythonhexslice/src/app/adapters/driven/memory/example/in_memory_repository.py \
           apps/pythonhexslice/src/app/adapters/driven/notify/stdout_notifier.py \
           apps/pythonhexslice/src/app/main.py apps/pythonhexslice/tests/test_greet.py \
           apps/pythonhexslice/.a-check.yml harness/mk/apps-pythonhexslice.mk harness/mk/arch-apps-pythonhexslice.mk; do
	if [ ! -e "$tmprepo_doc/$rel" ]; then
		echo "full-smoke: FEHLER — add-lang python --arch hexslice dropte $rel nicht." >&2
		exit 1
	fi
done
pyhex_rc=0
pyhex_out="$( DCHECK_CARRIER="$dcheck_carrier" A_CHECK_CARRIER="$acheck_carrier" make "${MAKE_JFLAGS[@]}" -C "$tmprepo_doc" gates 2>&1 )" || pyhex_rc=$?
printf '%s\n' "$pyhex_out"
if [ "$pyhex_rc" -ne 0 ]; then
	if grep -qF -- 'wrong-direction: driven_adapters -> ports_outbound' <<<"$pyhex_out"; then
		echo "full-smoke: FEHLER — make gates nach add-lang python --arch hexslice faellt an wrong-direction driven_adapters -> ports_outbound: die Kante fehlt in der emittierten .a-check.yml, obwohl der Adapter seinen Port erbt." >&2
		grep -F -- 'wrong-direction' <<<"$pyhex_out" >&2
		exit 1
	fi
	echo "full-smoke: FEHLER — make gates nach add-lang python --arch hexslice ist NICHT Exit 0 (Python-hexSlice-Gate kaputt)." >&2
	einordnen "make -j gates nach add-lang python --arch hexslice (apps/pythonhexslice)" "$pyhex_out"
	exit 1
fi
pyhex_missing=""
for marker in "python3 -m pytest" "ruff check . && ruff format --check . && mypy" \
              "python3 -m compileall -q src"; do
	grep -qF -- "$marker" <<<"$pyhex_out" || pyhex_missing="$pyhex_missing [$marker]"
done
# Das Arch-Gate je Emit-Form im selben gates-Zug (arch_gate_belegt: Docker-Mount oder a-check-Träger-Fassung).
arch_gate_belegt "$pyhex_out" apps/pythonhexslice || pyhex_missing="$pyhex_missing [a-check apps/pythonhexslice]"
if [ -n "$pyhex_missing" ]; then
	echo "full-smoke: FEHLER — make gates ohne Beleg fuer:$pyhex_missing — Python-hexSlice-Gate oder sein Arch-Gate lief nicht?" >&2
	exit 1
fi
if grep -qF -- 'Import-Symbolen' <<<"$pyhex_out"; then
	echo "full-smoke: FEHLER — das Python-Arch-Gate ist gruen, loest aber keinen Import auf (resolution der emittierten .a-check.yml?):" >&2
	grep -F -- 'Import-Symbolen' <<<"$pyhex_out" >&2
	exit 1
fi
pyhex_layer="$tmprepo_doc/apps/pythonhexslice/src/app/hexagon/domain/example/greeting.py"
cp "$pyhex_layer" "$pyhex_layer.orig"
psed_i '1a\
\
from app.adapters.driven.notify.stdout_notifier import StdoutNotifier' "$pyhex_layer"
pyhexarch_rc=0
pyhexarch_out="$( A_CHECK_CARRIER="$acheck_carrier" make -C "$tmprepo_doc" a-check-apps-pythonhexslice 2>&1 )" || pyhexarch_rc=$?
mv "$pyhex_layer.orig" "$pyhex_layer"
if [ "$pyhexarch_rc" -eq 0 ]; then
	echo "full-smoke: FEHLER — das emittierte Python-Arch-Gate bleibt bei einem Import aus der Domain in einen Adapter gruen (zahnloses Gate, AGENTS.md §3.6/LH-QA-01)." >&2
	printf '%s\n' "$pyhexarch_out" >&2
	exit 1
fi
if ! grep -qF -- 'greeting.py:3: core-impurity: Kern importiert app.adapters.driven.notify.stdout_notifier' <<<"$pyhexarch_out"; then
	echo "full-smoke: FEHLER — Python-Arch-Gate rot, aber nicht mit core-impurity an der Domain-Datei (rot aus falschem Grund?). Ausgabe:" >&2
	printf '%s\n' "$pyhexarch_out" >&2
	einordnen "make a-check-apps-pythonhexslice (Arch-Gate-Zahn, python)" "$pyhexarch_out"
	exit 1
fi
echo "full-smoke: Python-Arch-Gate-Zaehne belegt (Import aus der Domain in einen Adapter faerbt a-check rot, danach zurueckgenommen):"
grep -F -- 'core-impurity' <<<"$pyhexarch_out" | sed -n '1,2s/^/full-smoke:   /p'
# Gegenprobe: nach der Ruecknahme ist das Arch-Gate wieder gruen.
pyhexarch2_rc=0
pyhexarch2_out="$( A_CHECK_CARRIER="$acheck_carrier" make -C "$tmprepo_doc" a-check-apps-pythonhexslice 2>&1 )" || pyhexarch2_rc=$?
if [ "$pyhexarch2_rc" -ne 0 ]; then
	echo "full-smoke: FEHLER — das Python-Arch-Gate ist nach der Ruecknahme des Imports NICHT gruen (Python-hexSlice-Gate kaputt)." >&2
	einordnen "make a-check-apps-pythonhexslice (nach Ruecknahme)" "$pyhexarch2_out"
	exit 1
fi
echo "full-smoke: Python-hexSlice-Stufe dauerte $(( SECONDS - pythonhexslice_start ))s (make -j gates samt add-lang, Arch-Zaehne und Gegenproben)."

# LH-FA-04/ADR-0096: add-lang csharp ergaenzt eine SECHSTE Sprache demselben Mono-Repo — zwei
# Projekte (src/App, tests/App.Tests) in einer klassischen Solution mit Directory.Build.props,
# .editorconfig und Dockerfile, plus modul-scoped Code-Gate-Fragment und blocked/csharp. Danach
# faehrt `make -j gates` zusaetzlich die realen C#-Gates am Host (dotnet build,
# dotnet test, dotnet format). Zwei rote Zaehne und ein gruener (test/mutations/716 bis 718): ein
# unbenutztes using in Program.cs faerbt lint-apps-csharp rot mit IDE0005, eine nicht-statische
# Methode ohne Instanzzugriff faerbt build-apps-csharp rot mit CA1822 (AnalysisLevel
# latest-recommended), und die zurueckgenommenen Dateien halten beide wieder gruen. Der Guard
# blockt dotnet, das allein blocked/csharp fuehrt. `--arch hexagonal` ist nicht getragen und endet
# mit Exit 2 ohne Artefakt, ebenso ein SDK-Tag ohne Major.Minor (SKEL_CSHARP_VERSION=latest).
echo "full-smoke: add-lang csharp apps/csharp ins Mono-Repo (sechste Sprache, dotnet build/test/format) ..."
e2e_abdeckung "LH-FA-04 LH-FA-06 LH-QA-01" "Eine sechste Sprache (C#, flat) im selben Ziel, mit den realen Gates (dotnet build, dotnet test mit xunit, dotnet format), den roten Zaehnen (ein unbenutztes using faerbt lint rot mit IDE0005, eine nicht-statische Methode ohne Instanzzugriff den build mit CA1822), dem gruenen Fall nach der Ruecknahme, dem Guard, der dotnet blockt, und dem Abbruch mit Exit 2 fuer einen SDK-Tag ohne Major.Minor und dem Abbruch mit Exit 2 fuer add-lang csharp --arch hexagonal ohne Artefakt; NICHT gemessen: hexslice und das Arch-Gate (misst die Stufe darunter), IDE0130 und TreatWarningsAsErrors am Ziel (nur der Text der Config ist gehalten), der Root-Bootstrap mit Gate-Lauf, ein gemischter Root mit C#, die Reproduzierbarkeit zweier Bauten (NuGet-Restore braucht Netz, transitive Pakete ungepinnt)" "C#-Gate kaputt"
csharp_start=$SECONDS
( cd "$tmprepo_doc" && "$tmpbin/ai-harness-init" add-lang csharp apps/csharp )
for rel in apps/csharp/app.sln apps/csharp/Directory.Build.props apps/csharp/.editorconfig apps/csharp/Dockerfile \
           apps/csharp/src/App/App.csproj apps/csharp/src/App/Program.cs \
           apps/csharp/tests/App.Tests/App.Tests.csproj apps/csharp/tests/App.Tests/ProgramTests.cs \
           harness/mk/apps-csharp.mk tools/harness/blocked/csharp; do
	if [ ! -e "$tmprepo_doc/$rel" ]; then
		echo "full-smoke: FEHLER — add-lang csharp dropte $rel nicht (sechste Sprache kaputt)." >&2
		exit 1
	fi
done
csharp_rc=0
csharp_out="$( DCHECK_CARRIER="$dcheck_carrier" A_CHECK_CARRIER="$acheck_carrier" make "${MAKE_JFLAGS[@]}" -C "$tmprepo_doc" gates 2>&1 )" || csharp_rc=$?
printf '%s\n' "$csharp_out"
if [ "$csharp_rc" -ne 0 ]; then
	echo "full-smoke: FEHLER — make gates nach add-lang csharp ist NICHT Exit 0 (C#-Gate kaputt)." >&2
	einordnen "make -j gates nach add-lang csharp (apps/csharp)" "$csharp_out"
	exit 1
fi
# Die drei C#-Gates MUESSEN real gelaufen sein: je Ziel die Recipe-Zeile des modul-scoped
# Fragments (Kontext apps/csharp) im make-Echo — die Rezept-Zeile steht dort nur bei dem
# gelaufenen Rezept-Zweig, kein BuildKit-Lauf mehr, den der Cache-Eintrag ersetzt haette.
csharp_missing=""
for marker in "dotnet test" "dotnet format --verify-no-changes" "dotnet build -c Release"; do
	grep -qF -- "$marker" <<<"$csharp_out" || csharp_missing="$csharp_missing [$marker]"
done
if [ -n "$csharp_missing" ]; then
	echo "full-smoke: FEHLER — make gates nach add-lang csharp ohne Beleg fuer:$csharp_missing — C#-Gate lief nicht?" >&2
	exit 1
fi
# Der Guard blockt jetzt dotnet (blocked/csharp via add-lang); dotnet steht in keinem anderen Fragment.
csharpguard_out="$(printf '%s' '{"tool_input":{"command":"dotnet build"}}' | bash "$guard_doc" || true)"
if ! grep -q '"decision": "block"' <<<"$csharpguard_out"; then
	echo "full-smoke: FEHLER — Guard blockt 'dotnet build' nach add-lang csharp NICHT (blocked/csharp kaputt). Ausgabe: [$csharpguard_out]" >&2
	exit 1
fi
# Der rote Lint-Fall IDE0005: ein unbenutztes using in Zeile 1 von Program.cs.
csharp_main="$tmprepo_doc/apps/csharp/src/App/Program.cs"
cp "$csharp_main" "$csharp_main.orig"
{ printf 'using System.Text;\n'; cat "$csharp_main.orig"; } >"$csharp_main"
csharplint_rc=0
csharplint_out="$( make -C "$tmprepo_doc" lint-apps-csharp 2>&1 )" || csharplint_rc=$?
mv "$csharp_main.orig" "$csharp_main"
if [ "$csharplint_rc" -eq 0 ]; then
	echo "full-smoke: FEHLER — das C#-Lint bleibt bei einem unbenutzten using gruen (zahnloses Gate, AGENTS.md §3.6/LH-QA-01; C#-Gate kaputt)." >&2
	printf '%s\n' "$csharplint_out" >&2
	exit 1
fi
if ! grep -qF -- 'src/App/Program.cs(1,1): error IDE0005: Using directive is unnecessary' <<<"$csharplint_out"; then
	echo "full-smoke: FEHLER — C#-Lint rot, aber nicht mit IDE0005 an Program.cs (rot aus falschem Grund?). Ausgabe:" >&2
	printf '%s\n' "$csharplint_out" >&2
	einordnen "make lint-apps-csharp (Lint-Zahn IDE0005, csharp)" "$csharplint_out"
	exit 1
fi
echo "full-smoke: C#-Lint-Zahn IDE0005 belegt (unbenutztes using faerbt lint rot, danach zurueckgenommen):"
grep -F -- 'IDE0005' <<<"$csharplint_out" | sed -n '1s/^/full-smoke:   /p'
# Der rote Build-Fall CA1822: eine nicht-statische Methode ohne Instanzzugriff am Ende von
# Program.cs. Rot ist allein AnalysisLevel latest-recommended; ohne die Zeile baut sie gruen.
cp "$csharp_main" "$csharp_main.orig"
printf '\npublic class Probe\n{\n    public int Bar() => 1;\n}\n' >>"$csharp_main"
csharpbuild_rc=0
csharpbuild_out="$( make -C "$tmprepo_doc" build-apps-csharp 2>&1 )" || csharpbuild_rc=$?
mv "$csharp_main.orig" "$csharp_main"
if [ "$csharpbuild_rc" -eq 0 ]; then
	echo "full-smoke: FEHLER — der C#-Build bleibt bei einer nicht-statischen Methode ohne Instanzzugriff gruen (AnalysisLevel wirkt nicht; C#-Gate kaputt)." >&2
	printf '%s\n' "$csharpbuild_out" >&2
	exit 1
fi
if ! grep -qF -- 'src/App/Program.cs(' <<<"$csharpbuild_out" || ! grep -qF -- 'error CA1822' <<<"$csharpbuild_out"; then
	echo "full-smoke: FEHLER — C#-Build rot, aber nicht mit CA1822 an Program.cs (rot aus falschem Grund?). Ausgabe:" >&2
	printf '%s\n' "$csharpbuild_out" >&2
	einordnen "make build-apps-csharp (Build-Zahn CA1822, csharp)" "$csharpbuild_out"
	exit 1
fi
echo "full-smoke: C#-Build-Zahn CA1822 belegt (nicht-statische Methode ohne Instanzzugriff faerbt build rot, danach zurueckgenommen):"
grep -F -- 'CA1822' <<<"$csharpbuild_out" | sed -n '1s/^/full-smoke:   /p'
csharpgreen_rc=0
csharpgreen_out="$( make -C "$tmprepo_doc" lint-apps-csharp build-apps-csharp 2>&1 )" || csharpgreen_rc=$?
if [ "$csharpgreen_rc" -ne 0 ]; then
	echo "full-smoke: FEHLER — lint und build sind nach der Ruecknahme der Proben NICHT gruen (C#-Gate kaputt)." >&2
	einordnen "make lint-apps-csharp build-apps-csharp (nach Ruecknahme)" "$csharpgreen_out"
	exit 1
fi
# hexagonal ist nicht getragen: Exit 2 und kein Modul.
csharphexagonal_rc=0
( cd "$tmprepo_doc" && "$tmpbin/ai-harness-init" add-lang csharp apps/csharphexagonal --arch hexagonal ) || csharphexagonal_rc=$?
if [ "$csharphexagonal_rc" -ne 2 ]; then
	echo "full-smoke: FEHLER — add-lang csharp --arch hexagonal rc=$csharphexagonal_rc, want 2 (nicht getragene Kombination wird nicht abgelehnt)." >&2
	exit 1
fi
if [ -e "$tmprepo_doc/apps/csharphexagonal/app.sln" ]; then
	echo "full-smoke: FEHLER — die nicht getragene Kombination csharp+hexagonal legte ein Geruestung-Artefakt an (still statt Exit 2)." >&2
	exit 1
fi
# Ein SDK-Tag ohne Major.Minor ist ein Aufruf-Fehler: Exit 2 und kein Modul, statt einer
# ungueltigen TFM, die erst im docker build rot wuerde.
csharptag_rc=0
( cd "$tmprepo_doc" && SKEL_CSHARP_VERSION=latest "$tmpbin/ai-harness-init" add-lang csharp apps/csharptag ) || csharptag_rc=$?
if [ "$csharptag_rc" -ne 2 ]; then
	echo "full-smoke: FEHLER — add-lang csharp mit SKEL_CSHARP_VERSION=latest rc=$csharptag_rc, want 2 (Tag ohne Major.Minor wird nicht abgelehnt)." >&2
	exit 1
fi
if [ -e "$tmprepo_doc/apps/csharptag/Directory.Build.props" ]; then
	echo "full-smoke: FEHLER — ein SDK-Tag ohne Major.Minor legte ein Geruestung-Artefakt an (still statt Exit 2)." >&2
	exit 1
fi
echo "full-smoke: C#-Stufe dauerte $(( SECONDS - csharp_start ))s (add-lang, make -j gates, Zaehne, Exit-2-Faelle)."

# LH-FA-07/ADR-0096 Festlegung 5, ADR-0097: dasselbe Schicht-Layout in C#. Die Schichten sind
# PascalCase-Verzeichnisse, die Richtungs-Ordner unter Ports heissen klein (inbound, outbound), der
# Namensraum ist der Pfad, a-check loest `using App.…;` nur ueber den resolution-Block der
# emittierten .a-check.yml auf (fixed-root, Root src/App, package_base App). Loest kein using auf,
# bleibt das Gate gruen und a-check gibt den Hinweis "0 von N Import-Symbolen" aus — darum prueft
# die Stufe dessen Abwesenheit im gruenen Lauf (in dem InMemoryRepository das Port-Interface
# implementiert und importiert: die Kante driven_adapters -> ports_outbound) und danach den roten
# Fall: ein using aus der Domain in einen Adapter faerbt das Arch-Gate mit core-impurity, an genau
# dieser Datei. Das Richtungs-Segment zieht a-check nur kleingeschrieben ab; ein grosses Segment
# laesst port-locality aus (Hinweis "erreichen den App-Baum nicht", Gate gruen) — darum legt die
# Stufe eine zweite Slice an und faerbt a-check mit einem fremden Port-using im Handler rot mit
# port-locality. Die Gates lint (dotnet format mit IDE0005 und IDE0130), test und build laufen im
# selben make gates ueber dem Skelett. Die Schreibweise der Richtungs-Ordner beim Adopter hat
# keinen Sensor; die Gegenrichtung (Verzeichnis klein, Namensraum gross) meldet a-check nur bei
# einem Adapter-Import in die Slice als wrong-direction, sonst bleibt sie still — gemessen ist das
# nur fuer das Richtungs-Segment, fuer ein anderes Verzeichnis nicht. Config-Kommentar,
# spec/architecture.md, diese Zeile und die Abdeckungs-Zeile sagen dasselbe, und kein Sensor
# haelt die Uebereinstimmung.
echo "full-smoke: add-lang csharp apps/csharphexslice --arch hexslice (Arch-Achse, C#) ..."
e2e_abdeckung "LH-FA-04 LH-FA-07 LH-QA-01" "Das Schicht-Layout in C# (PascalCase-Verzeichnisse, die Richtungs-Ordner unter Ports klein, Namensraum gleich Verzeichnis) mit Arch-Gate: make gates gruen ohne den Hinweis auf nicht aufloesende Import-Symbole (ein Adapter, der sein Port-Interface implementiert, ist gruen), ein using aus der Domain in einen Adapter faerbt das Arch-Gate rot mit core-impurity, eine zweite Slice nach der Vorschrift des Config-Kommentars und ein fremder Port-using im Handler faerben es rot mit port-locality an Handler.cs (auch im Lauf von make full-smoke im Workflow ci auf Linux), nach der Ruecknahme ist es gruen ohne den Hinweis auf Port-Globs, die den App-Baum nicht erreichen; NICHT gemessen: die uebrigen Richtungs-Regeln (app-impurity, wrong-direction, lateral-adapter als rote Faelle), die Schreibweise der Richtungs-Ordner beim Adopter (kein Sensor; ein Test haelt den Renderer, ein gross geschriebenes Segment laesst port-locality aus und gibt ein gruenes Gate), die Gegenrichtung nur fuer das Richtungs-Segment (Verzeichnis klein, Namensraum gross: rot mit wrong-direction nur, wenn ein Adapter den Port importiert), ein Namensraum ausserhalb seines Verzeichnisses und ein anderes Verzeichnis in abweichender Schreibweise, z. B. Hexagon (ein Test haelt den Renderer, im Ziel nicht gefahren), IDE1006, CA1707 und CS8981 einzeln (nur: das Geruest bleibt gruen), ein voll qualifizierter Name ohne using, ein <Using> in der .csproj, Reflection, exclude tests/** (an keiner Fixture gemessen), die Gesamt-Dauer der Stufe auf CI und ein kalter Cache" "C#-hexSlice-Gate kaputt"
csharphexslice_start=$SECONDS
( cd "$tmprepo_doc" && A_CHECK_CARRIER="$acheck_carrier" "$tmpbin/ai-harness-init" add-lang csharp apps/csharphexslice --arch hexslice )
for rel in apps/csharphexslice/src/App/Hexagon/Domain/Example/Greeting.cs \
           apps/csharphexslice/src/App/Hexagon/Application/Example/Greet/Handler.cs \
           apps/csharphexslice/src/App/Adapters/Driven/Memory/Example/InMemoryRepository.cs \
           apps/csharphexslice/src/App/Adapters/Driven/Notify/StdoutNotifier.cs \
           apps/csharphexslice/src/App/Program.cs apps/csharphexslice/tests/App.Tests/GreetTests.cs \
           apps/csharphexslice/.a-check.yml harness/mk/apps-csharphexslice.mk harness/mk/arch-apps-csharphexslice.mk; do
	if [ ! -e "$tmprepo_doc/$rel" ]; then
		echo "full-smoke: FEHLER — add-lang csharp --arch hexslice dropte $rel nicht." >&2
		exit 1
	fi
done
cshex_rc=0
cshex_out="$( DCHECK_CARRIER="$dcheck_carrier" A_CHECK_CARRIER="$acheck_carrier" make "${MAKE_JFLAGS[@]}" -C "$tmprepo_doc" gates 2>&1 )" || cshex_rc=$?
printf '%s\n' "$cshex_out"
if [ "$cshex_rc" -ne 0 ]; then
	if grep -qF -- 'wrong-direction: driven_adapters -> ports_outbound' <<<"$cshex_out"; then
		echo "full-smoke: FEHLER — make gates nach add-lang csharp --arch hexslice faellt an wrong-direction driven_adapters -> ports_outbound: die Kante fehlt in der emittierten .a-check.yml, obwohl der Adapter sein Port-Interface implementiert." >&2
		grep -F -- 'wrong-direction' <<<"$cshex_out" >&2
		exit 1
	fi
	echo "full-smoke: FEHLER — make gates nach add-lang csharp --arch hexslice ist NICHT Exit 0 (C#-hexSlice-Gate kaputt)." >&2
	einordnen "make -j gates nach add-lang csharp --arch hexslice (apps/csharphexslice)" "$cshex_out"
	exit 1
fi
cshex_missing=""
for marker in "dotnet test" "dotnet format --verify-no-changes" "dotnet build -c Release"; do
	grep -qF -- "$marker" <<<"$cshex_out" || cshex_missing="$cshex_missing [$marker]"
done
# Das Arch-Gate je Emit-Form im selben gates-Zug (arch_gate_belegt: Docker-Mount oder a-check-Träger-Fassung).
arch_gate_belegt "$cshex_out" apps/csharphexslice || cshex_missing="$cshex_missing [a-check apps/csharphexslice]"
if [ -n "$cshex_missing" ]; then
	echo "full-smoke: FEHLER — make gates ohne Beleg fuer:$cshex_missing — C#-hexSlice-Gate oder sein Arch-Gate lief nicht?" >&2
	exit 1
fi
if grep -qF -- 'Import-Symbolen' <<<"$cshex_out"; then
	echo "full-smoke: FEHLER — das C#-Arch-Gate ist gruen, loest aber kein using auf (resolution der emittierten .a-check.yml?):" >&2
	grep -F -- 'Import-Symbolen' <<<"$cshex_out" >&2
	exit 1
fi
cshex_layer="$tmprepo_doc/apps/csharphexslice/src/App/Hexagon/Domain/Example/Greeting.cs"
cp "$cshex_layer" "$cshex_layer.orig"
{ printf 'using App.Adapters.Driven.Notify;\n'; cat "$cshex_layer.orig"; } >"$cshex_layer"
cshexarch_rc=0
cshexarch_out="$( A_CHECK_CARRIER="$acheck_carrier" make -C "$tmprepo_doc" a-check-apps-csharphexslice 2>&1 )" || cshexarch_rc=$?
mv "$cshex_layer.orig" "$cshex_layer"
if [ "$cshexarch_rc" -eq 0 ]; then
	echo "full-smoke: FEHLER — das emittierte C#-Arch-Gate bleibt bei einem using aus der Domain in einen Adapter gruen (zahnloses Gate, AGENTS.md §3.6/LH-QA-01)." >&2
	printf '%s\n' "$cshexarch_out" >&2
	exit 1
fi
if ! grep -qF -- 'Greeting.cs:1: core-impurity: Kern importiert App.Adapters.Driven.Notify' <<<"$cshexarch_out"; then
	echo "full-smoke: FEHLER — C#-Arch-Gate rot, aber nicht mit core-impurity an der Domain-Datei (rot aus falschem Grund?). Ausgabe:" >&2
	printf '%s\n' "$cshexarch_out" >&2
	einordnen "make a-check-apps-csharphexslice (Arch-Gate-Zahn, csharp)" "$cshexarch_out"
	exit 1
fi
echo "full-smoke: C#-Arch-Gate-Zaehne belegt (using aus der Domain in einen Adapter faerbt a-check rot, danach zurueckgenommen):"
grep -F -- 'core-impurity' <<<"$cshexarch_out" | sed -n '1,2s/^/full-smoke:   /p'
# Gegenprobe: nach der Ruecknahme ist das Arch-Gate wieder gruen.
cshexarch2_rc=0
cshexarch2_out="$( A_CHECK_CARRIER="$acheck_carrier" make -C "$tmprepo_doc" a-check-apps-csharphexslice 2>&1 )" || cshexarch2_rc=$?
if [ "$cshexarch2_rc" -ne 0 ]; then
	echo "full-smoke: FEHLER — das C#-Arch-Gate ist nach der Ruecknahme des using NICHT gruen (C#-hexSlice-Gate kaputt)." >&2
	einordnen "make a-check-apps-csharphexslice (nach Ruecknahme)" "$cshexarch2_out"
	exit 1
fi
# Lauf-Zahn port-locality (ADR-0097): eine zweite Slice nach der Vorschrift des Config-Kommentars
# (Verzeichnis und Namensraum .../Other/Ports/<richtung>, app-Glob und Port-Glob der Richtung in
# die Config) und ein fremder Port-using im Handler der Greet-Slice faerben a-check rot mit
# port-locality an Handler.cs. Das Richtungs-Segment der neuen Slice folgt dem gerenderten
# Greet-Verzeichnis, der Port-Glob der Config-Zeile der Greet-Slice: eine gross geschriebene
# Richtung im Renderer oder in der Config bringt den Hinweis "erreichen den App-Baum nicht" und
# laesst die Regel aus. Nach der Ruecknahme ist das Gate gruen und traegt den Hinweis nicht.
cshex_app="$tmprepo_doc/apps/csharphexslice"
cshex_cfg="$cshex_app/.a-check.yml"
cshex_area="$cshex_app/src/App/Hexagon/Application/Example"
cshex_richt="$(basename "$(dirname "$(find "$cshex_area/Greet/Ports" -name INotifier.cs)")")"
# Ein Bind-Mount unter macOS (colima) zeigt eine eben geschriebene Datei verzoegert, mit der Groesse
# der vorigen Fassung; die Pausen nach jeder Aenderung halten a-check vor dieser veralteten Sicht.
cshex_pause=2
mkdir -p "$cshex_area/Other/Ports/$cshex_richt"
printf 'namespace App.Hexagon.Application.Example.Other.Ports.%s;\n\npublic interface IOther\n{\n    void Run();\n}\n' "$cshex_richt" >"$cshex_area/Other/Ports/$cshex_richt/IOther.cs"
cp "$cshex_cfg" "$cshex_cfg.orig"
sed -e '/Example\/Greet\/\*\*"/{p;s/Greet/Other/;}' -e '/Example\/Greet\/Ports\/[oO]utbound\/\*\*"/{p;s/Greet/Other/;}' "$cshex_cfg.orig" >"$cshex_cfg"
sleep "$cshex_pause"
cshex_handler="$cshex_area/Greet/Handler.cs"
cp "$cshex_handler" "$cshex_handler.orig"
{ printf 'using App.Hexagon.Application.Example.Other.Ports.%s;\n' "$cshex_richt"; cat "$cshex_handler.orig"; } >"$cshex_handler"
sleep "$cshex_pause"
cshexloc_rc=0
cshexloc_out="$( A_CHECK_CARRIER="$acheck_carrier" make -C "$tmprepo_doc" a-check-apps-csharphexslice 2>&1 )" || cshexloc_rc=$?
cat "$cshex_handler.orig" >"$cshex_handler"
rm "$cshex_handler.orig"
if [ "$cshexloc_rc" -eq 0 ]; then
	echo "full-smoke: FEHLER — das emittierte C#-Arch-Gate bleibt bei einem fremden Port-using im Handler gruen (port-locality an Handler.cs bleibt aus, AGENTS.md §3.6/LH-QA-01)." >&2
	printf '%s\n' "$cshexloc_out" >&2
	exit 1
fi
if ! grep -qF -- 'Handler.cs:1: port-locality: app außerhalb Port-Scope' <<<"$cshexloc_out" || ! grep -qF -- 'Example/Other' <<<"$cshexloc_out"; then
	echo "full-smoke: FEHLER — C#-Arch-Gate rot, aber nicht mit port-locality an Handler.cs gegen die Slice Other (rot aus falschem Grund?). Ausgabe:" >&2
	printf '%s\n' "$cshexloc_out" >&2
	einordnen "make a-check-apps-csharphexslice (port-locality-Zahn, csharp)" "$cshexloc_out"
	exit 1
fi
echo "full-smoke: C#-port-locality-Zahn belegt (zweite Slice Other, fremder Port-using im Handler faerbt a-check rot, danach zurueckgenommen):"
grep -F -- 'port-locality' <<<"$cshexloc_out" | sed -n '1,2s/^/full-smoke:   /p'
sleep "$cshex_pause"
cshexloc2_rc=0
cshexloc2_out="$( A_CHECK_CARRIER="$acheck_carrier" make -C "$tmprepo_doc" a-check-apps-csharphexslice 2>&1 )" || cshexloc2_rc=$?
if [ "$cshexloc2_rc" -ne 0 ]; then
	echo "full-smoke: FEHLER — das C#-Arch-Gate ist nach der Ruecknahme des fremden Port-using NICHT gruen (C#-hexSlice-Gate kaputt)." >&2
	einordnen "make a-check-apps-csharphexslice (nach Ruecknahme des Port-using)" "$cshexloc2_out"
	exit 1
fi
if grep -qF -- 'erreichen den App-Baum nicht' <<<"$cshexloc2_out"; then
	echo "full-smoke: FEHLER — das gruene C#-Arch-Gate meldet Port-Globs, die den App-Baum nicht erreichen (port-locality ungeprueft, Schreibweise des Richtungs-Segments?):" >&2
	grep -F -- 'erreichen den App-Baum nicht' -A 4 <<<"$cshexloc2_out" >&2
	exit 1
fi
cat "$cshex_cfg.orig" >"$cshex_cfg"
rm "$cshex_cfg.orig"
rm -rf "$cshex_area/Other"
echo "full-smoke: C#-hexSlice-Stufe dauerte $(( SECONDS - csharphexslice_start ))s (make -j gates samt add-lang, Arch-Zaehne und Gegenproben)."

# Der GEMISCHTE ROOT (LH-FA-04/LH-QA-01): zwei Sprach-Fragmente am selben Root
# (harness/mk/go.mk + harness/mk/cpp.mk). Die gemischte Fassung komponiert: ein Fragment
# traegt die unscoped Rezepte, das andere modul-scoped Targets plus Praezedenz-
# Erweiterung — ohne eigenen Rezept-Konflikt am selben Ziel-Namen. Der direkte Aufruf
# (`make <ziel>` OHNE --target, OHNE gates) bedient beide Sprach-Fragmente, und die
# Ueberschreibungsmeldung bleibt aus.
echo "full-smoke: gemischter Root — make test/lint/build direkt bedient beide Sprach-Fragmente ..."
	e2e_abdeckung "LH-FA-04 LH-QA-01" "Der direkte Aufruf am gemischten Root bedient beide Sprach-Kontexte" "ein Kontext fiel heraus"
mixedinit_rc=0
mixedinit_out="$( cd "$tmprepo_mixed" && "$tmpbin/ai-harness-init" --lang go --name full-smoke-mixed "$tmprepo_mixed" 2>&1 )" || mixedinit_rc=$?
if [ "$mixedinit_rc" -ne 0 ]; then
	echo "full-smoke: FEHLER — der Bootstrap ins gemischte Root-Ziel ist NICHT Exit 0 (Exit $mixedinit_rc). Ausgabe:" >&2
	printf '%s\n' "$mixedinit_out" >&2
	exit 1
fi
( cd "$tmprepo_mixed" && "$tmpbin/ai-harness-init" add-lang cpp . )
for rel in Dockerfile go.mod harness/mk/go.mk harness/mk/cpp.mk tools/harness/blocked/cpp; do
	if [ ! -e "$tmprepo_mixed/$rel" ]; then
		echo "full-smoke: FEHLER — das gemischte Root-Ziel traegt $rel nicht (add-lang cpp . kaputt)." >&2
		exit 1
	fi
done
for ziel in test lint build; do
	mixed_rc=0
	mixed_out="$( make -C "$tmprepo_mixed" "$ziel" 2>&1 )" || mixed_rc=$?
	printf '%s\n' "$mixed_out"
	if [ "$mixed_rc" -ne 0 ]; then
		echo "full-smoke: FEHLER — make $ziel am gemischten Root ist NICHT Exit 0 (Komposition kaputt)." >&2
		einordnen "make $ziel am gemischten Root (direkter Aufruf)" "$mixed_out"
		exit 1
	fi
	# Beide Sprach-Fragmente MUessen gelaufen sein: die Recipe-Echo-Zeile des Go-Kontexts
	# UND die des C++-Kontexts — waere ein Rezept wieder ueberschrieben, stuende nur
	# eins da (LH-QA-01, der direkte Aufruf verliert den zweiten Kontext nicht mehr).
	# Die Marker sind die Recipe-Echo-Zeilen; beide Kontexte fahren am Host (ADR-0109),
	# die Dockerfile-Stages bleiben opt-in (-image-Varianten).
	case "$ziel" in
		test) go_marker="go test ./..."; cpp_marker="ctest --test-dir build" ;;
		lint) go_marker="golangci-lint run"; cpp_marker="clang-tidy --warnings-as-errors" ;;
		build) go_marker="go build -trimpath"; cpp_marker="cmake --build build" ;;
	esac
	mixed_missing=""
	for marker in "$go_marker" "$cpp_marker"; do
		grep -qF -- "$marker" <<<"$mixed_out" || mixed_missing="$mixed_missing [$marker]"
	done
	if [ -n "$mixed_missing" ]; then
		echo "full-smoke: FEHLER — make $ziel am gemischten Root ohne Beleg fuer:$mixed_missing — ein Kontext fiel heraus." >&2
		exit 1
	fi
	# UND die Ueberschreibung ist weg: die make-Meldung erscheint in der Locale des Laufs —
	# beide Woertlichkeiten geprueft.
	if grep -qE 'overriding recipe for target|Rezept für das Ziel' <<<"$mixed_out"; then
		echo "full-smoke: FEHLER — make $ziel meldet am gemischten Root eine Rezept-Ueberschreibung (Komposition kaputt)." >&2
		exit 1
	fi
done

# Der GEMISCHTE ROOT mit DREI Sprach-Fragmenten (LH-FA-04, ADR-0088): add-lang kotlin . an
# einem Root, an dem go.mk und cpp.mk schon liegen, waehlt die gemischte Fassung; der direkte
# Aufruf bedient danach alle drei Kontexte ohne Rezept-Ueberschreibung. Gemessen sind die
# Recipe-Echo-Zeilen je Kontext (alle drei am Host, ADR-0109); das Dockerfile am Root
# gehoert dem ersten Modul (Skelett-Code skip-if-present) und traegt nur die opt-in
# -image-Varianten.
echo "full-smoke: gemischter Root go+cpp+kotlin — make test/lint/build direkt bedient drei Sprach-Fragmente ..."
	e2e_abdeckung "LH-FA-04 LH-QA-01" "Der direkte Aufruf am gemischten Root bedient drei Sprach-Kontexte (go, cpp, kotlin) ohne Rezept-Ueberschreibung; gemessen sind die Rezept-Zeilen der drei Kontexte, nicht das Kotlin-Geruest — das Dockerfile am Root ist das des ersten Moduls" "am gemischten Root mit Kotlin"
( cd "$tmprepo_mixed" && "$tmpbin/ai-harness-init" add-lang kotlin . )
for rel in harness/mk/go.mk harness/mk/cpp.mk harness/mk/kotlin.mk tools/harness/blocked/kotlin build.gradle.kts; do
	if [ ! -e "$tmprepo_mixed/$rel" ]; then
		echo "full-smoke: FEHLER — das gemischte Root-Ziel traegt $rel nicht (add-lang kotlin . kaputt)." >&2
		exit 1
	fi
done
for ziel in test lint build; do
	mixedkt_rc=0
	mixedkt_out="$( make -C "$tmprepo_mixed" "$ziel" 2>&1 )" || mixedkt_rc=$?
	printf '%s\n' "$mixedkt_out"
	if [ "$mixedkt_rc" -ne 0 ]; then
		echo "full-smoke: FEHLER — make $ziel am gemischten Root mit Kotlin ist NICHT Exit 0 (Komposition kaputt)." >&2
		einordnen "make $ziel am gemischten Root mit Kotlin (direkter Aufruf)" "$mixedkt_out"
		exit 1
	fi
	case "$ziel" in
		test) go_marker="go test ./..."; kt_marker="gradle --no-daemon test"; cpp_marker="ctest --test-dir build" ;;
		lint) go_marker="golangci-lint run"; kt_marker="gradle --no-daemon detekt"; cpp_marker="clang-tidy --warnings-as-errors" ;;
		build) go_marker="go build -trimpath"; kt_marker="gradle --no-daemon assemble"; cpp_marker="cmake --build build" ;;
	esac
	mixedkt_missing=""
	for marker in "$go_marker" "$cpp_marker" "$kt_marker"; do
		grep -qF -- "$marker" <<<"$mixedkt_out" || mixedkt_missing="$mixedkt_missing [$marker]"
	done
	if [ -n "$mixedkt_missing" ]; then
		echo "full-smoke: FEHLER — make $ziel am gemischten Root mit Kotlin ohne Beleg fuer:$mixedkt_missing — ein Kontext fiel heraus." >&2
		exit 1
	fi
	if grep -qE 'overriding recipe for target|Rezept für das Ziel' <<<"$mixedkt_out"; then
		echo "full-smoke: FEHLER — make $ziel meldet am gemischten Root mit Kotlin eine Rezept-Ueberschreibung (Komposition kaputt)." >&2
		exit 1
	fi
done

# slice-045b (LH-FA-04 Arch-Achse / ADR-0009): add-lang go apps/hex --arch hexslice dropt
# das GESCHICHTETE hexSlice-Skelett (domain/application/ports/adapters + cmd), und `make -j
# gates` faehrt danach das modul-scoped Go-Gate von apps/hex REAL — d. h. es UEBERSETZT und
# LINTET den generierten hexSlice-Code in Docker (build+lint+test-Stages). Das ist der
# end-to-end-Beweis, den der slice-045a-Compile-Test (nur go test) NICHT abdeckt: der
# emittierte .golangci.yml-Lint auf dem Schichten-Code. Ein flaches Modul (--arch flat)
# traegt hier KEINE hexagon-Schicht — die Achse wirkt.
echo "full-smoke: add-lang go apps/hex --arch hexslice ins Mono-Repo (Arch-Achse, slice-045b) ..."
	e2e_abdeckung "LH-FA-04 LH-FA-07 LH-QA-01" "Das geschichtete Modul uebersetzt, lintet und traegt sein Arch-Gate" "Arch-Achse kaputt"
# ERSTES --arch-MODUL und damit die erste Anfrage nach dem a-check-Bild: das Werkzeug
# erzeugt das Arch-Gate-Fragment aus dessen --print-mk-Ausgabe. Auf einem frischen
# Laeufer liegt das Bild nicht lokal.
hexadd_rc=0
hexadd_out="$( cd "$tmprepo_doc" && "$tmpbin/ai-harness-init" add-lang go apps/hex --arch hexslice 2>&1 )" || hexadd_rc=$?
printf '%s\n' "$hexadd_out"
if [ "$hexadd_rc" -ne 0 ]; then
	echo "full-smoke: FEHLER — add-lang go apps/hex --arch hexslice ist NICHT Exit 0 (Exit $hexadd_rc)." >&2
	einordnen "add-lang --arch hexslice (das Werkzeug holt a-check fuer --print-mk)" "$hexadd_out"
	exit 1
fi
for rel in apps/hex/internal/hexagon/domain/example/greeting.go \
           apps/hex/internal/hexagon/application/example/greet/handler.go \
           apps/hex/internal/adapters/driving/cli/example/cli.go \
           apps/hex/cmd/app/main.go harness/mk/apps-hex.mk; do
	if [ ! -e "$tmprepo_doc/$rel" ]; then
		echo "full-smoke: FEHLER — add-lang --arch hexslice dropte $rel nicht (Arch-Achse kaputt, slice-045b)." >&2
		exit 1
	fi
done
# slice-053: die Zusage "nicht getragene Kombination -> Exit 2" ist GEWANDERT, nicht
# entfallen. Bis slice-053 trug sie `cpp --arch hexslice`; seit der cpp-Renderer hexslice
# rendert, ist eine UNBEKANNTE Architektur der verbliebene reale Ablehnungs-Fall. Es darf
# NICHT still ein Geruestung-only-Modul entstehen (slice-045a-Review INFO-1).
onion_rc=0
( cd "$tmprepo_doc" && "$tmpbin/ai-harness-init" add-lang cpp apps/onion --arch onion ) || onion_rc=$?
if [ "$onion_rc" -ne 2 ]; then
	echo "full-smoke: FEHLER — add-lang cpp --arch onion rc=$onion_rc, want 2 (Arch-Validierung kaputt, slice-053)." >&2
	exit 1
fi
if [ -e "$tmprepo_doc/apps/onion/CMakeLists.txt" ]; then
	echo "full-smoke: FEHLER — unbekannte Architektur legte ein Geruestung-Artefakt an (still statt Exit 2)." >&2
	exit 1
fi
hex_rc=0
hex_out="$( DCHECK_CARRIER="$dcheck_carrier" A_CHECK_CARRIER="$acheck_carrier" make "${MAKE_JFLAGS[@]}" -C "$tmprepo_doc" gates 2>&1 )" || hex_rc=$?
printf '%s\n' "$hex_out"
if [ "$hex_rc" -ne 0 ]; then
	echo "full-smoke: FEHLER — make gates nach add-lang --arch hexslice ist NICHT Exit 0 (hexSlice-Code uebersetzt/lintet nicht, slice-045b)." >&2
	einordnen "make -j gates nach add-lang go --arch hexslice (apps/hex)" "$hex_out"
	exit 1
fi
# Die Marker sind die Recipe-Echo-Zeilen der drei hexslice-Gate-Ziele — der Host-Fassung
# je Emit-Form (ADR-0109: der Modul-Lauf faehrt am Host, die Dockerfile-Stages bleiben
# opt-in images); ein Marker je Zielform, sonst misst der Wächter einen leeren Prüfbereich.
hex_missing=""
for marker in "apps/hex" "cd apps/hex && CGO_ENABLED=0" "cd apps/hex && golangci-lint run --allow-parallel-runners"; do
	grep -qF -- "$marker" <<<"$hex_out" || hex_missing="$hex_missing [$marker]"
done
if [ -n "$hex_missing" ]; then
	echo "full-smoke: FEHLER — make gates nach --arch hexslice ohne Beleg fuer:$hex_missing — hexSlice-Gate (build/lint) lief nicht? (slice-045b/LH-QA-01)." >&2
	exit 1
fi

# slice-046 (LH-FA-07/ADR-0009): das hexSlice-Modul traegt sein ARCHITEKTUR-GATE — die
# Schicht-Config IM MODUL, das tool-generierte a-check.mk im Ziel-Root und das
# modul-scoped Gate-Fragment. Der Lauf oben hat es bereits mitgefahren; hier der Beleg,
# dass es (a) liegt, (b) im zusammengefuehrten `make gates` WIRKLICH lief.
for rel in apps/hex/.a-check.yml a-check.mk harness/mk/arch-apps-hex.mk; do
	if [ ! -e "$tmprepo_doc/$rel" ]; then
		echo "full-smoke: FEHLER — hexSlice-Modul ohne Arch-Gate-Artefakt: $rel (slice-046/LH-FA-07)." >&2
		exit 1
	fi
done
# Der Beleg ist die Recipe-Echo-Zeile des Arch-Gate-Laufs, nicht der Target-NAME: make
# echot die Recipe-Zeile, und die traegt den Namen `a-check-apps-hex` nirgends (anders als
# die Go-Gates, deren Recipe `-t apps-hex:lint` enthaelt). `apps/hex":/src:ro` ist die
# Docker-Mount-Form (a-check mountet nach /src, d-check nach /repo — damit eindeutig), und
# `arch_gate_belegt` misst daneben die Träger-Fassung der Rezept-Auswahl (`…/a-check"
# …/apps/hex"`, ADR-0109); beides je Form des Arch-Gate-Laufs im selben gates-Zug.
if ! arch_gate_belegt "$hex_out" apps/hex; then
	echo "full-smoke: FEHLER — make gates fuhr das Arch-Gate NICHT mit (kein a-check-Mount von apps/hex im Lauf; slice-046/LH-QA-01)." >&2
	exit 1
fi
# LH-QA-01 andersherum: die FLACHEN Module derselben Mono-Repo-Ziele bekommen KEIN
# Arch-Gate — kein Fragment, keine Config. Ein Gate ueber flachem (leerem) Pruefbereich
# waere genau der halluzinierte Gate, den die Welle ausschliesst.
for rel in harness/mk/arch-apps-api.mk harness/mk/arch-apps-web.mk apps/api/.a-check.yml .a-check.yml; do
	if [ -e "$tmprepo_doc/$rel" ]; then
		echo "full-smoke: FEHLER — flaches Modul bekam ein Arch-Gate-Artefakt: $rel (halluziniertes Gate, LH-QA-01/slice-046)." >&2
		exit 1
	fi
done
if [ -e "$tmprepo/a-check.mk" ] || [ -e "$tmprepo/.a-check.yml" ]; then
	echo "full-smoke: FEHLER — das FLACHE --lang-go-Ziel traegt ein Arch-Gate-Artefakt (LH-QA-01/slice-046)." >&2
	exit 1
fi

# ZAEHNE (AGENTS.md §3.6): ein gruen laufendes Gate belegt nicht, dass es greift. Ein
# verbotener Import (Domain -> Adapter, gegen die inward-only-Kanten) MUSS das emittierte
# Gate roetten. Danach zuruecknehmen — der Rest des Smokes laeuft auf dem heilen Stand.
hexdomain="$tmprepo_doc/apps/hex/internal/hexagon/domain/example/greeting.go"
cp "$hexdomain" "$hexdomain.orig"
# Import in die Adapter-Schicht einschmuggeln (blank import: kompiliert, verletzt aber die
# Richtung) — der sed haengt ihn an die vorhandene errors-Import-Zeile.
psed_i 's|^import "errors"$|import (\n\t"errors"\n\n\t_ "app/internal/adapters/driven/notify"\n)|' "$hexdomain"
teeth_rc=0
teeth_out="$( A_CHECK_CARRIER="$acheck_carrier" make -C "$tmprepo_doc" a-check-apps-hex 2>&1 )" || teeth_rc=$?
mv "$hexdomain.orig" "$hexdomain"
if [ "$teeth_rc" -eq 0 ]; then
	echo "full-smoke: FEHLER — das emittierte Arch-Gate bleibt bei einem VERBOTENEN Import gruen (zahnloses Gate, AGENTS.md §3.6/LH-QA-01)." >&2
	printf '%s\n' "$teeth_out" >&2
	exit 1
fi
if ! grep -qE 'core-impurity|wrong-direction' <<<"$teeth_out"; then
	echo "full-smoke: FEHLER — Arch-Gate rot, aber ohne Richtungs-Befund (rot aus falschem Grund? slice-046). Ausgabe:" >&2
	printf '%s\n' "$teeth_out" >&2
	einordnen "make a-check-apps-hex (Arch-Gate-Zahn, go)" "$teeth_out"
	exit 1
fi
echo "full-smoke: Arch-Gate-Zaehne belegt (verbotener Domain->Adapter-Import faerbt a-check rot, danach zurueckgenommen):"
# Den Befund SICHTBAR machen: ein „belegt"-Satz ohne die Zeile, die ihn belegt, ist
# genau die Behauptung ohne Beleg, die AGENTS.md §3.6 meint. Der Lauf-Output steht
# sonst nur im Erfolgsfall-Puffer und wuerde nie gedruckt.
# KEIN `| head -N`: head schliesst die Pipe nach N Zeilen, der Producer bekommt SIGPIPE,
# und unter `set -e` + pipefail bricht full-smoke daran ab — ohne Meldung, groessen-
# abhaengig. Dieselbe Klasse wie F-5 (die zweite Instanz im selben Slice, Review-Runde 2
# N-1). `sed -n 1,2p` liest weiter und drainiert, statt frueh zu schliessen.
grep -E 'core-impurity|wrong-direction' <<<"$teeth_out" | sed -n '1,2s/^/full-smoke:   /p'

# --- slice-053 (LH-FA-04 Arch-Achse, zweite Sprache): cpp x hexslice ---------------
# Bis hierher trug NUR go das Schicht-Layout. Jetzt dasselbe fuer C++ — und zwar mit den
# beiden Belegen, die der Slice verlangt: (a) das Modul wird real GEBAUT (nicht nur
# abgelegt), (b) der Build sieht die SCHICHTEN. (b) ist nicht selbstverstaendlich: die
# arch-invariante CMakeLists uebersetzt genau eine Uebersetzungseinheit (src/main.cpp),
# und eine Schicht-Datei, die keine erreicht, waere still tot bei gruenem Gate (die
# slice-024-Klasse "gruen ueber einer Teilmenge").
echo "full-smoke: add-lang cpp apps/cpphex --arch hexslice (Arch-Achse, zweite Sprache, slice-053) ..."
	e2e_abdeckung "LH-FA-04 LH-FA-07 LH-QA-01" "Dasselbe Schicht-Layout in der zweiten Sprache, mit Arch-Gate" "C++-hexSlice uebersetzt/lintet nicht"
( cd "$tmprepo_doc" && "$tmpbin/ai-harness-init" add-lang cpp apps/cpphex --arch hexslice )
for rel in apps/cpphex/src/hexagon/domain/example/greeting.hpp \
           apps/cpphex/src/hexagon/application/example/greet/handler.hpp \
           apps/cpphex/src/hexagon/application/example/ports/outbound/greeting_repository.hpp \
           apps/cpphex/src/adapters/driven/memory/example/repository.hpp \
           apps/cpphex/src/main.cpp apps/cpphex/tests/test_greet.cpp \
           apps/cpphex/.a-check.yml harness/mk/apps-cpphex.mk harness/mk/arch-apps-cpphex.mk; do
	if [ ! -e "$tmprepo_doc/$rel" ]; then
		echo "full-smoke: FEHLER — add-lang cpp --arch hexslice dropte $rel nicht (slice-053)." >&2
		exit 1
	fi
done
cpphex_rc=0
cpphex_out="$( DCHECK_CARRIER="$dcheck_carrier" A_CHECK_CARRIER="$acheck_carrier" make "${MAKE_JFLAGS[@]}" -C "$tmprepo_doc" gates 2>&1 )" || cpphex_rc=$?
printf '%s\n' "$cpphex_out"
if [ "$cpphex_rc" -ne 0 ]; then
	echo "full-smoke: FEHLER — make gates nach add-lang cpp --arch hexslice ist NICHT Exit 0 (C++-hexSlice uebersetzt/lintet nicht, slice-053)." >&2
	einordnen "make -j gates nach add-lang cpp --arch hexslice (apps/cpphex)" "$cpphex_out"
	exit 1
fi
cpphex_missing=""
for marker in "cmake --build build" "clang-tidy --warnings-as-errors"; do
	grep -qF -- "$marker" <<<"$cpphex_out" || cpphex_missing="$cpphex_missing [$marker]"
done
# Das Arch-Gate je Emit-Form im selben gates-Zug (arch_gate_belegt: Docker-Mount oder a-check-Träger-Fassung).
arch_gate_belegt "$cpphex_out" apps/cpphex || cpphex_missing="$cpphex_missing [a-check apps/cpphex]"
if [ -n "$cpphex_missing" ]; then
	echo "full-smoke: FEHLER — make gates ohne Beleg fuer:$cpphex_missing — C++-hexSlice-Gate oder sein Arch-Gate lief nicht? (slice-053/LH-QA-01)." >&2
	exit 1
fi
# ZAEHNE (AGENTS.md §3.6), Teil 1 — "der Build sieht die Schichten": ein Syntaxfehler in
# einem SCHICHT-Header MUSS den Modul-Build roetten. Bliebe er gruen, waere die Schicht
# nicht uebersetzt worden und das ganze Layout tote Ablage. Danach zuruecknehmen.
cpplayer="$tmprepo_doc/apps/cpphex/src/hexagon/domain/example/greeting.hpp"
cp "$cpplayer" "$cpplayer.orig"
printf '%s\n' 'static_assert(false, "full-smoke: absichtlicher Schicht-Fehler");' >> "$cpplayer"
cppteeth_rc=0
cppteeth_out="$( make -C "$tmprepo_doc" build-apps-cpphex 2>&1 )" || cppteeth_rc=$?
mv "$cpplayer.orig" "$cpplayer"
if [ "$cppteeth_rc" -eq 0 ]; then
	echo "full-smoke: FEHLER — ein Fehler in der Domain-SCHICHT laesst den C++-Build gruen: die Schichten werden nicht uebersetzt (tote Ablage, slice-024-Klasse/AGENTS.md §3.6)." >&2
	printf '%s\n' "$cppteeth_out" >&2
	exit 1
fi
if ! grep -qF -- 'full-smoke: absichtlicher Schicht-Fehler' <<<"$cppteeth_out"; then
	echo "full-smoke: FEHLER — C++-Build rot, aber nicht wegen der Schicht-Datei (rot aus falschem Grund?). Ausgabe:" >&2
	printf '%s\n' "$cppteeth_out" >&2
	einordnen "make build-apps-cpphex (C++-Schicht-Zahn)" "$cppteeth_out"
	exit 1
fi
echo "full-smoke: C++-Schicht-Zaehne belegt (Fehler in der Domain-Schicht faerbt den Modul-Build rot, danach zurueckgenommen):"
grep -F -- 'full-smoke: absichtlicher Schicht-Fehler' <<<"$cppteeth_out" | sed -n '1,2s/^/full-smoke:   /p'

# ZAEHNE, Teil 2 — "der LINT sieht die Schichten": ein Build-Fehler beweist nur, dass der
# Compiler sie erreicht. clang-tidy laeuft nur auf src/main.cpp; ob es die eingebundenen
# Schicht-Header mitprueft, entscheidet der HeaderFilterRegex — und ein am Zeilenanfang
# verankertes Muster traefe den absoluten Container-Pfad NIE (gemessen: der Gate blieb
# gruen). Also messen statt behaupten: ein bugprone-Verstoss IN der Domain-Schicht muss
# den Lint-Gate roetten.
cpplint_layer="$tmprepo_doc/apps/cpphex/src/hexagon/domain/example/greeting.hpp"
cp "$cpplint_layer" "$cpplint_layer.orig"
# if/else mit identischen Zweigen -> bugprone-branch-clone; die Datei bleibt UEBERSETZBAR,
# der Befund kommt also wirklich vom Linter und nicht vom Compiler. Eingefuegt vor der
# schliessenden Namensraum-Zeile — reines sed, kein python/jq (LH-QA-03: das Repo kommt
# mit bash + git + docker aus).
psed_i 's|^}  // namespace hexagon::domain::example$|inline bool full_smoke_probe(bool b) { if (b) { return true; } else { return true; } }\n\n}  // namespace hexagon::domain::example|' "$cpplint_layer"
cpplint_rc=0
cpplint_out="$( make -C "$tmprepo_doc" lint-apps-cpphex 2>&1 )" || cpplint_rc=$?
mv "$cpplint_layer.orig" "$cpplint_layer"
if [ "$cpplint_rc" -eq 0 ]; then
	echo "full-smoke: FEHLER — ein clang-tidy-Verstoss IN der Domain-Schicht laesst den Lint-Gate gruen: die Schicht-Header werden nicht gelintet (HeaderFilterRegex? AGENTS.md §3.6/LH-QA-01)." >&2
	printf '%s\n' "$cpplint_out" >&2
	exit 1
fi
if ! grep -qF -- 'bugprone-branch-clone' <<<"$cpplint_out"; then
	echo "full-smoke: FEHLER — Lint-Gate rot, aber ohne den erwarteten Schicht-Befund (rot aus falschem Grund?). Ausgabe:" >&2
	printf '%s\n' "$cpplint_out" >&2
	einordnen "make lint-apps-cpphex (C++-Lint-Zahn)" "$cpplint_out"
	exit 1
fi
echo "full-smoke: C++-Lint-Zaehne belegt (bugprone-Verstoss in der Domain-Schicht faerbt den Lint-Gate rot, danach zurueckgenommen):"
grep -F -- 'bugprone-branch-clone' <<<"$cpplint_out" | sed -n '1,2s/^/full-smoke:   /p'

# ZAEHNE, Teil 3 (slice-054) — "das ARCH-GATE sieht die Schichten": Build und Lint sagen
# nichts ueber die Schicht-RICHTUNG. Ein verbotener domain -> adapters Include muss das
# emittierte a-check-Gate roetten, und zwar MIT Richtungs-Befund: ein Include kann auch
# den Compiler roeten (fehlende Datei, Zyklus) — dann waere der Zahn rot aus falschem
# Grund. Dieselbe Form, die welle-07 fuer Go etabliert hat.
cpparch_layer="$tmprepo_doc/apps/cpphex/src/hexagon/domain/example/greeting.hpp"
cp "$cpparch_layer" "$cpparch_layer.orig"
# Der Include steht modul-root-relativ — nur diese Form loest a-check auf (slice-053).
# Backslash-Fortsetzungsform statt `1i text` — GNU-sed akzeptiert beides, BSD-sed
# (macOS) nur die klassische Form ("command i expects \ followed by text" sonst).
psed_i '1i\
#include "src/adapters/driven/notify/stdout.hpp"
' "$cpparch_layer"
cpparch_rc=0
cpparch_out="$( A_CHECK_CARRIER="$acheck_carrier" make -C "$tmprepo_doc" a-check-apps-cpphex 2>&1 )" || cpparch_rc=$?
mv "$cpparch_layer.orig" "$cpparch_layer"
if [ "$cpparch_rc" -eq 0 ]; then
	echo "full-smoke: FEHLER — das emittierte cpp-Arch-Gate bleibt bei einem VERBOTENEN Import gruen (zahnloses Gate, AGENTS.md §3.6/LH-QA-01)." >&2
	printf '%s\n' "$cpparch_out" >&2
	exit 1
fi
if ! grep -qE 'core-impurity|wrong-direction' <<<"$cpparch_out"; then
	echo "full-smoke: FEHLER — cpp-Arch-Gate rot, aber ohne Richtungs-Befund (rot aus falschem Grund? slice-054). Ausgabe:" >&2
	printf '%s\n' "$cpparch_out" >&2
	einordnen "make a-check-apps-cpphex (Arch-Gate-Zahn, cpp)" "$cpparch_out"
	exit 1
fi
echo "full-smoke: C++-Arch-Gate-Zaehne belegt (verbotener Domain->Adapter-Include faerbt a-check rot, danach zurueckgenommen):"
grep -E 'core-impurity|wrong-direction' <<<"$cpparch_out" | sed -n '1,2s/^/full-smoke:   /p'

# LH-FA-07/ADR-0088 Festlegung 4: dasselbe Schicht-Layout in Kotlin. Die Schichten sind
# Pakete, a-check loest `import app.…` nur ueber den resolution-Block der emittierten
# .a-check.yml auf (fixed-root, Root src/main/kotlin/app, package_base app). Loest kein
# Import auf, bleibt das Gate gruen und a-check gibt den Hinweis "0 von N
# Import-Symbolen" aus — darum prueft die Stufe dessen Abwesenheit im gruenen Lauf und
# danach den roten Fall: ein Import aus der Domain in einen Adapter faerbt das Arch-Gate
# mit core-impurity, an genau dieser Datei.
echo "full-smoke: add-lang kotlin apps/kthex --arch hexslice (Arch-Achse, Kotlin) ..."
	e2e_abdeckung "LH-FA-04 LH-FA-07 LH-QA-01" "Das Schicht-Layout in Kotlin (Pakete) mit Arch-Gate: make gates gruen ohne den Hinweis auf nicht aufloesende Import-Symbole, ein Import aus der Domain in einen Adapter faerbt das Arch-Gate rot mit core-impurity; NICHT gemessen: die uebrigen Richtungs-Regeln, Paket gleich Verzeichnis (haelt der Go-Test TestKotlinHexslice_PaketGleichVerzeichnis, nicht die Stufe), ein Paket ausserhalb seines Verzeichnisses" "Kotlin-hexSlice-Gate kaputt"
kthex_start=$SECONDS
( cd "$tmprepo_doc" && "$tmpbin/ai-harness-init" add-lang kotlin apps/kthex --arch hexslice )
for rel in apps/kthex/src/main/kotlin/app/hexagon/domain/example/Greeting.kt \
           apps/kthex/src/main/kotlin/app/hexagon/application/example/greet/Handler.kt \
           apps/kthex/src/main/kotlin/app/adapters/driven/notify/StdoutNotifier.kt \
           apps/kthex/src/main/kotlin/app/Main.kt apps/kthex/src/test/kotlin/app/GreetTest.kt \
           apps/kthex/.a-check.yml harness/mk/apps-kthex.mk harness/mk/arch-apps-kthex.mk; do
	if [ ! -e "$tmprepo_doc/$rel" ]; then
		echo "full-smoke: FEHLER — add-lang kotlin --arch hexslice dropte $rel nicht." >&2
		exit 1
	fi
done
kthex_rc=0
kthex_out="$( DCHECK_CARRIER="$dcheck_carrier" A_CHECK_CARRIER="$acheck_carrier" make "${MAKE_JFLAGS[@]}" -C "$tmprepo_doc" gates 2>&1 )" || kthex_rc=$?
printf '%s\n' "$kthex_out"
if [ "$kthex_rc" -ne 0 ]; then
	echo "full-smoke: FEHLER — make gates nach add-lang kotlin --arch hexslice ist NICHT Exit 0 (Kotlin-hexSlice-Gate kaputt)." >&2
	einordnen "make -j gates nach add-lang kotlin --arch hexslice (apps/kthex)" "$kthex_out"
	exit 1
fi
kthex_missing=""
for marker in "gradle --no-daemon test" "gradle --no-daemon detekt" "gradle --no-daemon assemble"; do
	grep -qF -- "$marker" <<<"$kthex_out" || kthex_missing="$kthex_missing [$marker]"
done
# Das Arch-Gate je Emit-Form im selben gates-Zug (arch_gate_belegt: Docker-Mount oder a-check-Träger-Fassung).
arch_gate_belegt "$kthex_out" apps/kthex || kthex_missing="$kthex_missing [a-check apps/kthex]"
if [ -n "$kthex_missing" ]; then
	echo "full-smoke: FEHLER — make gates ohne Beleg fuer:$kthex_missing — Kotlin-hexSlice-Gate oder sein Arch-Gate lief nicht?" >&2
	exit 1
fi
if grep -qF -- 'Import-Symbolen' <<<"$kthex_out"; then
	echo "full-smoke: FEHLER — das Kotlin-Arch-Gate ist gruen, loest aber keinen Import auf (resolution der emittierten .a-check.yml?):" >&2
	grep -F -- 'Import-Symbolen' <<<"$kthex_out" >&2
	exit 1
fi
kthex_layer="$tmprepo_doc/apps/kthex/src/main/kotlin/app/hexagon/domain/example/Greeting.kt"
cp "$kthex_layer" "$kthex_layer.orig"
psed_i 's|^package app.hexagon.domain.example$|&\
\
import app.adapters.driven.notify.StdoutNotifier|' "$kthex_layer"
kthexarch_rc=0
kthexarch_out="$( A_CHECK_CARRIER="$acheck_carrier" make -C "$tmprepo_doc" a-check-apps-kthex 2>&1 )" || kthexarch_rc=$?
mv "$kthex_layer.orig" "$kthex_layer"
if [ "$kthexarch_rc" -eq 0 ]; then
	echo "full-smoke: FEHLER — das emittierte Kotlin-Arch-Gate bleibt bei einem Import aus der Domain in einen Adapter gruen (zahnloses Gate, AGENTS.md §3.6/LH-QA-01)." >&2
	printf '%s\n' "$kthexarch_out" >&2
	exit 1
fi
if ! grep -qF -- 'Greeting.kt:4: core-impurity: Kern importiert app.adapters.driven.notify.StdoutNotifier' <<<"$kthexarch_out"; then
	echo "full-smoke: FEHLER — Kotlin-Arch-Gate rot, aber nicht mit core-impurity an der Domain-Datei (rot aus falschem Grund?). Ausgabe:" >&2
	printf '%s\n' "$kthexarch_out" >&2
	einordnen "make a-check-apps-kthex (Arch-Gate-Zahn, kotlin)" "$kthexarch_out"
	exit 1
fi
echo "full-smoke: Kotlin-Arch-Gate-Zaehne belegt (Import aus der Domain in einen Adapter faerbt a-check rot, danach zurueckgenommen):"
grep -F -- 'core-impurity' <<<"$kthexarch_out" | sed -n '1,2s/^/full-smoke:   /p'
echo "full-smoke: Kotlin-hexSlice-Stufe dauerte $(( SECONDS - kthex_start ))s (make -j gates samt add-lang und Arch-Zahn)."

# LH-FA-07/ADR-0094 Festlegung 4: dasselbe Schicht-Layout in Java. Die Schichten sind Pakete,
# a-check loest `import app.…;` nur ueber den resolution-Block der emittierten .a-check.yml
# auf (fixed-root, Root src/main/java/app, package_base app). Loest kein Import auf, bleibt
# das Gate gruen und a-check gibt den Hinweis "0 von N Import-Symbolen" aus — darum prueft
# die Stufe dessen Abwesenheit im gruenen Lauf (in dem InMemoryRepository den Port
# implementiert und importiert: die Kante driven_adapters -> ports_outbound) und danach den
# roten Fall: ein Import aus der Domain in einen Adapter faerbt das Arch-Gate mit
# core-impurity, an genau dieser Datei.
echo "full-smoke: add-lang java apps/javahex --arch hexslice (Arch-Achse, Java) ..."
	e2e_abdeckung "LH-FA-04 LH-FA-07 LH-QA-01" "Das Schicht-Layout in Java (Pakete) mit Arch-Gate: make gates gruen ohne den Hinweis auf nicht aufloesende Import-Symbole (ein Adapter, der seinen Port implementiert, ist gruen), ein Import aus der Domain in einen Adapter faerbt das Arch-Gate rot mit core-impurity; NICHT gemessen: die uebrigen Richtungs-Regeln, Paket gleich Verzeichnis (haelt der Go-Test TestJavaHexslice_PaketGleichVerzeichnis, nicht die Stufe), ein Paket ausserhalb seines Verzeichnisses, ein voll qualifizierter Name ohne import" "Java-hexSlice-Gate kaputt"
javahex_start=$SECONDS
( cd "$tmprepo_doc" && "$tmpbin/ai-harness-init" add-lang java apps/javahexslice --arch hexslice )
for rel in apps/javahexslice/src/main/java/app/hexagon/domain/example/Greeting.java \
           apps/javahexslice/src/main/java/app/hexagon/application/example/greet/Handler.java \
           apps/javahexslice/src/main/java/app/adapters/driven/memory/example/InMemoryRepository.java \
           apps/javahexslice/src/main/java/app/adapters/driven/notify/StdoutNotifier.java \
           apps/javahexslice/src/main/java/app/Main.java apps/javahexslice/src/test/java/app/GreetTest.java \
           apps/javahexslice/.a-check.yml harness/mk/apps-javahexslice.mk harness/mk/arch-apps-javahexslice.mk; do
	if [ ! -e "$tmprepo_doc/$rel" ]; then
		echo "full-smoke: FEHLER — add-lang java --arch hexslice dropte $rel nicht." >&2
		exit 1
	fi
done
jvhex_rc=0
jvhex_out="$( DCHECK_CARRIER="$dcheck_carrier" A_CHECK_CARRIER="$acheck_carrier" make "${MAKE_JFLAGS[@]}" -C "$tmprepo_doc" gates 2>&1 )" || jvhex_rc=$?
printf '%s\n' "$jvhex_out"
if [ "$jvhex_rc" -ne 0 ]; then
	echo "full-smoke: FEHLER — make gates nach add-lang java --arch hexslice ist NICHT Exit 0 (Java-hexSlice-Gate kaputt)." >&2
	einordnen "make -j gates nach add-lang java --arch hexslice (apps/javahexslice)" "$jvhex_out"
	exit 1
fi
jvhex_missing=""
for marker in "gradle --no-daemon test" "gradle --no-daemon checkstyleMain checkstyleTest" \
              "gradle --no-daemon assemble"; do
	grep -qF -- "$marker" <<<"$jvhex_out" || jvhex_missing="$jvhex_missing [$marker]"
done
# Das Arch-Gate je Emit-Form im selben gates-Zug (arch_gate_belegt: Docker-Mount oder a-check-Träger-Fassung).
arch_gate_belegt "$jvhex_out" apps/javahexslice || jvhex_missing="$jvhex_missing [a-check apps/javahexslice]"
if [ -n "$jvhex_missing" ]; then
	echo "full-smoke: FEHLER — make gates ohne Beleg fuer:$jvhex_missing — Java-hexSlice-Gate oder sein Arch-Gate lief nicht?" >&2
	exit 1
fi
if grep -qF -- 'Import-Symbolen' <<<"$jvhex_out"; then
	echo "full-smoke: FEHLER — das Java-Arch-Gate ist gruen, loest aber keinen Import auf (resolution der emittierten .a-check.yml?):" >&2
	grep -F -- 'Import-Symbolen' <<<"$jvhex_out" >&2
	exit 1
fi
jvhex_layer="$tmprepo_doc/apps/javahexslice/src/main/java/app/hexagon/domain/example/Greeting.java"
cp "$jvhex_layer" "$jvhex_layer.orig"
psed_i 's|^package app.hexagon.domain.example;$|&\
\
import app.adapters.driven.notify.StdoutNotifier;|' "$jvhex_layer"
jvhexarch_rc=0
jvhexarch_out="$( A_CHECK_CARRIER="$acheck_carrier" make -C "$tmprepo_doc" a-check-apps-javahexslice 2>&1 )" || jvhexarch_rc=$?
mv "$jvhex_layer.orig" "$jvhex_layer"
if [ "$jvhexarch_rc" -eq 0 ]; then
	echo "full-smoke: FEHLER — das emittierte Java-Arch-Gate bleibt bei einem Import aus der Domain in einen Adapter gruen (zahnloses Gate, AGENTS.md §3.6/LH-QA-01)." >&2
	printf '%s\n' "$jvhexarch_out" >&2
	exit 1
fi
if ! grep -qF -- 'Greeting.java:4: core-impurity: Kern importiert app.adapters.driven.notify.StdoutNotifier' <<<"$jvhexarch_out"; then
	echo "full-smoke: FEHLER — Java-Arch-Gate rot, aber nicht mit core-impurity an der Domain-Datei (rot aus falschem Grund?). Ausgabe:" >&2
	printf '%s\n' "$jvhexarch_out" >&2
	einordnen "make a-check-apps-javahexslice (Arch-Gate-Zahn, java)" "$jvhexarch_out"
	exit 1
fi
echo "full-smoke: Java-Arch-Gate-Zaehne belegt (Import aus der Domain in einen Adapter faerbt a-check rot, danach zurueckgenommen):"
grep -F -- 'core-impurity' <<<"$jvhexarch_out" | sed -n '1,2s/^/full-smoke:   /p'
# Gegenprobe: nach der Ruecknahme ist das Arch-Gate wieder gruen.
jvhexarch2_rc=0
jvhexarch2_out="$( A_CHECK_CARRIER="$acheck_carrier" make -C "$tmprepo_doc" a-check-apps-javahexslice 2>&1 )" || jvhexarch2_rc=$?
if [ "$jvhexarch2_rc" -ne 0 ]; then
	echo "full-smoke: FEHLER — das Java-Arch-Gate ist nach der Ruecknahme des Imports NICHT gruen (Java-hexSlice-Gate kaputt)." >&2
	einordnen "make a-check-apps-javahexslice (nach Ruecknahme)" "$jvhexarch2_out"
	exit 1
fi
echo "full-smoke: Java-hexSlice-Stufe dauerte $(( SECONDS - javahex_start ))s (make -j gates samt add-lang, Arch-Zaehne und Gegenproben)."

# slice-046, ROOT-Modul: der Init-One-Shot `--lang go --arch hexslice` verortet das Modul
# am Repo-Root — das Arch-Gate mountet dann das GANZE Ziel, samt der vendored Baseline.
# Genau hier schlug der 0700-Modus des <tag>-Verzeichnisses zu (a-check laeuft als
# Nicht-Root und kann es nicht traversieren -> Exit 2 „permission denied"). Der Fall ist
# eigenstaendig zu belegen; die Mono-Repo-Module oben mounten nur ihr Unterverzeichnis.
echo "full-smoke: Root-Modul-Bootstrap (--lang go --arch hexslice) in ein viertes tmp-Repo (slice-046) ..."
	e2e_abdeckung "LH-FA-07 LH-QA-01" "Das geschichtete Modul am Repo-Root statt unter einem Modulpfad" "Root-Modul (--arch hexslice) ohne"
( "$tmpbin/ai-harness-init" --lang go --arch hexslice --name full-smoke-hex "$tmprepo_hex" )
git init -q "$tmprepo_hex"
for rel in .a-check.yml a-check.mk harness/mk/arch-go.mk internal/hexagon/domain/example/greeting.go; do
	if [ ! -e "$tmprepo_hex/$rel" ]; then
		echo "full-smoke: FEHLER — Root-Modul (--arch hexslice) ohne $rel (slice-046)." >&2
		exit 1
	fi
done
roothex_rc=0
roothex_out="$( A_CHECK_CARRIER="$acheck_carrier" make -C "$tmprepo_hex" a-check 2>&1 )" || roothex_rc=$?
printf '%s\n' "$roothex_out"
if [ "$roothex_rc" -ne 0 ]; then
	echo "full-smoke: FEHLER — make a-check am Root-Modul ist NICHT Exit 0 (Schicht-Config falsch verortet oder Baseline-Verzeichnis nicht traversierbar? slice-046/LH-FA-07)." >&2
	einordnen "make a-check am go-Root-Modul" "$roothex_out"
	exit 1
fi
# Das Gate haengt auch WIRKLICH im Aggregator (nicht nur als Einzel-Target erreichbar):
# `make -n gates` zeigt die Recipes, ohne sie zu fahren. Erst in eine Variable, dann
# Here-String — NICHT `make -n … | grep -q`: unter pipefail schliesst grep beim ersten
# Treffer die Pipe, make bekommt EPIPE und pipefail propagiert dessen Nonzero (dieselbe
# Klasse, gegen die der Kopf dieses Skripts steuert; Review F-5). Der Marker ist die
# a-check-MOUNT-Form, nicht das blosse Wort "a-check" — letzteres steht auch in einem
# Kommentar oder Dateinamen (Verifier-LOW: unspezifischer Marker).
# `|| dryrun_rc=$?` statt nackter Zuweisung: sonst beendet `set -e` den Smoke ohne jede
# Diagnose, weil die make-Meldung in der verworfenen Variablen steckt (Runde 2, N-4).
dryrun_rc=0
dryrun_out="$( make -n -C "$tmprepo_hex" gates 2>&1 )" || dryrun_rc=$?
if [ "$dryrun_rc" -ne 0 ]; then
	echo "full-smoke: FEHLER — make -n gates am Root-Modul scheiterte (rc=$dryrun_rc):" >&2
	printf '%s\n' "$dryrun_out" >&2
	exit 1
fi
# Der Beleg misst den ausgefuehrten Rezept-Zweig, nicht eine Form: der Docker-Mount
# (`:/src:ro`) oder der Carrier-Zug (`"<a-check>" "<pfad>"`), je Umgebungs-Zug desselben
# emittierten Ziels.
if ! grep -qE '(:/src:ro|/a-check" ")' <<<"$dryrun_out"; then
	echo "full-smoke: FEHLER — das Root-Arch-Gate haengt nicht in make gates (GATE_CHECKS-Verdrahtung, slice-046)." >&2
	exit 1
fi

# slice-054 (Review-F-5 aus slice-053): der Root-One-Shot fuer C++. Am Repo-Root ist
# CMAKE_SOURCE_DIR der REPO-Root und nicht ein Modul-Verzeichnis — die modul-root-relativen
# Schicht-Includes muessen sich also gegen einen anderen Basis-Pfad aufloesen als im
# Mono-Repo-Fall. Der Pfad war plausibel korrekt und ungeprueft — dieser Block prueft ihn.
echo "full-smoke: Root-Modul-Bootstrap (--lang cpp --arch hexslice) in ein fuenftes tmp-Repo (slice-054) ..."
	e2e_abdeckung "LH-FA-07 LH-QA-02" "Dasselbe am Root in der zweiten Sprache, mit gesetztem Image-Override" "cpp-Root-Modul (--arch hexslice) ohne"
( "$tmpbin/ai-harness-init" --lang cpp --arch hexslice --name full-smoke-cpphex "$tmprepo_cpphex" )
git init -q "$tmprepo_cpphex"
for rel in .a-check.yml a-check.mk harness/mk/arch-cpp.mk src/hexagon/domain/example/greeting.hpp src/main.cpp; do
	if [ ! -e "$tmprepo_cpphex/$rel" ]; then
		echo "full-smoke: FEHLER — cpp-Root-Modul (--arch hexslice) ohne $rel (slice-054)." >&2
		exit 1
	fi
done
cpproot_rc=0
cpproot_out="$( DCHECK_CARRIER="$dcheck_carrier" A_CHECK_CARRIER="$acheck_carrier" make "${MAKE_JFLAGS[@]}" -C "$tmprepo_cpphex" gates 2>&1 )" || cpproot_rc=$?
printf '%s\n' "$cpproot_out"
if [ "$cpproot_rc" -ne 0 ]; then
	echo "full-smoke: FEHLER — make gates am cpp-Root-Modul ist NICHT Exit 0 (Include-Pfad am Root? Schicht-Config falsch verortet? slice-054)." >&2
	einordnen "make -j gates am cpp-Root-Modul" "$cpproot_out"
	exit 1
fi
# Der Beleg misst den ausgefuehrten Rezept-Zweig (Docker-Mount oder Carrier-Zug), nicht
# das blosse Wort a-check (das steht auch in Kommentaren und Dateinamen).
if ! grep -qE '(:/src:ro|/a-check" ")' <<<"$cpproot_out"; then
	echo "full-smoke: FEHLER — am cpp-Root-Modul lief das Arch-Gate nicht mit (GATE_CHECKS-Verdrahtung, slice-054)." >&2
	exit 1
fi
# Review F-1 / Verifier R-1, BEHAVIORAL: mit gesetztem A_CHECK_IMAGE (dem dokumentierten
# Adopter-Override) muss das Gate WEITER existieren und laufen. Keyte der include-once-
# Waechter auf diese Variable, entfiele der `include` und `GATE_CHECKS += a-check` zeigte
# auf ein undefiniertes Target ("No rule to make target 'a-check'"). Der Override traegt
# hier dieselbe Referenz, die der Bootstrap gepinnt hat — geprueft wird die Verdrahtung,
# nicht ein anderes Image.
override_ref="$( sed -n 's/^A_CHECK_IMAGE ?= //p' "$tmprepo_hex/a-check.mk" )"
if [ -z "$override_ref" ]; then
	echo "full-smoke: FEHLER — im emittierten a-check.mk steht kein A_CHECK_IMAGE-Pin (slice-046/LH-QA-02)." >&2
	exit 1
fi
override_rc=0
override_out="$( A_CHECK_IMAGE="$override_ref" A_CHECK_CARRIER="$acheck_carrier" make -C "$tmprepo_hex" a-check 2>&1 )" || override_rc=$?
# A_CHECK_IMAGE prueft hier die Verdrahtung; der Carrier-Zug traegt den Lauf im
# Gelingens-Fall am Host, A_CHECK_IMAGE bleibt in der Auswahl unbenutzt — der
# include-once-Waechter liest auf keine der beiden Formen.
if [ "$override_rc" -ne 0 ]; then
	echo "full-smoke: FEHLER — mit gesetztem A_CHECK_IMAGE ist das Arch-Gate weg oder rot (keyt der include-once-Waechter auf den Adopter-Override? Review F-1). rc=$override_rc" >&2
	printf '%s\n' "$override_out" >&2
	einordnen "make a-check mit gesetztem A_CHECK_IMAGE" "$override_out"
	exit 1
fi

# DIE ADAPTIERTEN FRAGMENTE TRAGEN KEINE FREMDE KENNUNG. d-check.mk und a-check.mk des Ziels
# entstehen aus der realen `--print-mk`-Ausgabe der gepinnten Images; deren Kommentare und
# `##`-Hilfetexte fuehren Kennungen aus den Registern der Werkzeuge (DC-…, slice-NNN), die im
# Ziel nicht aufloesen, und die Adaption entfernt sie. Der Go-Waechter
# (cmd/ai-harness-init/kennungen_test.go) sieht nur die Fixtures; hier steht die reale
# Ausgabe. Erkannt ist eine Kennung als ganzes Wort mit ausgeschriebener Grenze:
# Grossbuchstaben-Segmente mit Ziffern-Ende oder slice-/welle-Nummer.
# GRENZE: eine Kennung in anderer Gestalt (Kleinbuchstaben-Praefix, Namensform) erkennt die
# Stufe nicht; gelesen ist das Root-Modul-Ziel (--lang go --arch hexslice), dessen
# a-check.mk dieselbe Adaption traegt wie das eines add-lang-Moduls.
FREMDE_KENNUNG_RE='(^|[^A-Za-z0-9_-])([A-Z]{2,}(-[A-Z]+)*-[0-9]+|slice-[0-9]+|wave-[0-9]+)([^A-Za-z0-9_-]|$)'
fremde_kennungen_im_fragment() {
	local repo="$1" datei treffer funde=""
	for datei in d-check.mk a-check.mk; do
		if [ ! -f "$repo/$datei" ]; then
			echo "full-smoke: FEHLER — fremde Kennungen: $datei fehlt im Ziel — die Stufe misst nichts." >&2
			exit 1
		fi
		treffer="$(grep -nE "$FREMDE_KENNUNG_RE" "$repo/$datei" || true)"
		[ -z "$treffer" ] || funde="$funde"$'\n'"$datei:"$'\n'"$treffer"
	done
	if [ -n "$funde" ]; then
		echo "full-smoke: FEHLER — fremde Kennungen: die adaptierten --print-mk-Fragmente des Ziels tragen Kennungen aus einem Register, das im Ziel nicht aufloest (Adaption in internal/emit/emit.go bzw. archgate.go greift nicht):$funde" >&2
		exit 1
	fi
	echo "full-smoke: fremde Kennungen: d-check.mk und a-check.mk des Ziels tragen keine Kennung aus einem fremden Register."
}

echo "full-smoke: Fremde Kennungen in den adaptierten Fragmenten des Root-Modul-Ziels (d-check.mk, a-check.mk) ..."
	e2e_abdeckung "LH-QA-01" "Die realen --print-mk-Fragmente im Ziel tragen keine Kennung aus dem Register von d-check oder a-check (Root-Modul-Ziel go/hexslice)" "Stufe fremde Kennungen dauerte"
fk_start_ns="$(date +%s%N)"
fremde_kennungen_im_fragment "$tmprepo_hex"
echo "full-smoke: Stufe fremde Kennungen dauerte $(( ($(date +%s%N) - fk_start_ns) / 1000000 )) ms."


# LH-FA-04/ADR-0088: der One-Shot `--lang kotlin --arch hexslice` legt das Kotlin-Schicht-
# Skelett am Repo-Root ab. Das Kotlin-Dockerfile baut dann mit dem GANZEN Ziel als Kontext,
# und das Arch-Gate mountet das ganze Ziel; die .a-check.yml ist modul-relativ und das Modul
# ist der Root. Die Stufe misst make gates des Ziels gruen mit den drei Gradle-Gates und dem
# Arch-Gate am Root, ohne den Hinweis auf nicht aufloesende Import-Symbole, und danach den
# roten Fall: ein Import aus der Domain in einen Adapter faerbt das Arch-Gate am Root mit
# core-impurity, an genau dieser Datei.
echo "full-smoke: Root-Bootstrap (--lang kotlin --arch hexslice) in ein eigenes tmp-Repo ..."
	e2e_abdeckung "LH-FA-01 LH-FA-04 LH-FA-07 LH-QA-01" "Der One-Shot --lang kotlin --arch hexslice bootstrappt das Kotlin-Schicht-Skelett am Repo-Root: make gates gruen mit den Gradle-Gates (test, lint, build) und dem Arch-Gate ueber dem ganzen Ziel, ohne den Hinweis auf nicht aufloesende Import-Symbole; ein Import aus der Domain in einen Adapter faerbt das Arch-Gate am Root rot mit core-impurity; NICHT gemessen: --lang kotlin ohne --arch am Root, die uebrigen Richtungs-Regeln" "Kotlin-Root-Modul (--arch hexslice) ohne"
ktroot_start=$SECONDS
( "$tmpbin/ai-harness-init" --lang kotlin --arch hexslice --name full-smoke-kthexroot "$tmprepo_kthexroot" )
for rel in .a-check.yml a-check.mk harness/mk/arch-kotlin.mk harness/mk/kotlin.mk tools/harness/blocked/kotlin \
           settings.gradle.kts build.gradle.kts Dockerfile \
           src/main/kotlin/app/hexagon/domain/example/Greeting.kt src/main/kotlin/app/Main.kt; do
	if [ ! -e "$tmprepo_kthexroot/$rel" ]; then
		echo "full-smoke: FEHLER — Kotlin-Root-Modul (--arch hexslice) ohne $rel." >&2
		exit 1
	fi
done
ktroot_rc=0
ktroot_out="$( DCHECK_CARRIER="$dcheck_carrier" A_CHECK_CARRIER="$acheck_carrier" make "${MAKE_JFLAGS[@]}" -C "$tmprepo_kthexroot" gates 2>&1 )" || ktroot_rc=$?
printf '%s\n' "$ktroot_out"
if [ "$ktroot_rc" -ne 0 ]; then
	echo "full-smoke: FEHLER — make gates am Kotlin-Root-Modul ist NICHT Exit 0 (Gradle-Kontext am Root? Schicht-Config falsch verortet?)." >&2
	einordnen "make -j gates am Kotlin-Root-Modul" "$ktroot_out"
	exit 1
fi
ktroot_missing=""
for marker in "gradle --no-daemon test" "gradle --no-daemon detekt" "gradle --no-daemon assemble"; do
	grep -qF -- "$marker" <<<"$ktroot_out" || ktroot_missing="$ktroot_missing [$marker]"
done
if ! grep -qE '(apps/kthexroot":/src:ro|/a-check" "[^"]*apps/kthexroot)' <<<"$ktroot_out"; then
	ktroot_missing="$ktroot_missing [Arch-Gate-Zug am Root]"
fi
if [ -n "$ktroot_missing" ]; then
	echo "full-smoke: FEHLER — make gates am Kotlin-Root-Modul ohne Beleg fuer:$ktroot_missing — Gradle-Gate oder Arch-Gate lief nicht am Root?" >&2
	exit 1
fi
if grep -qF -- 'Import-Symbolen' <<<"$ktroot_out"; then
	echo "full-smoke: FEHLER — das Kotlin-Arch-Gate am Root ist gruen, loest aber keinen Import auf (resolution der .a-check.yml am Root?):" >&2
	grep -F -- 'Import-Symbolen' <<<"$ktroot_out" >&2
	exit 1
fi
ktroot_layer="$tmprepo_kthexroot/src/main/kotlin/app/hexagon/domain/example/Greeting.kt"
cp "$ktroot_layer" "$ktroot_layer.orig"
psed_i 's|^package app.hexagon.domain.example$|&\
\
import app.adapters.driven.notify.StdoutNotifier|' "$ktroot_layer"
ktrootarch_rc=0
ktrootarch_out="$( A_CHECK_CARRIER="$acheck_carrier" make -C "$tmprepo_kthexroot" a-check 2>&1 )" || ktrootarch_rc=$?
mv "$ktroot_layer.orig" "$ktroot_layer"
if [ "$ktrootarch_rc" -eq 0 ]; then
	echo "full-smoke: FEHLER — das Kotlin-Arch-Gate am Root bleibt bei einem Import aus der Domain in einen Adapter gruen (zahnloses Gate, AGENTS.md §3.6/LH-QA-01)." >&2
	printf '%s\n' "$ktrootarch_out" >&2
	exit 1
fi
if ! grep -qF -- 'Greeting.kt:4: core-impurity: Kern importiert app.adapters.driven.notify.StdoutNotifier' <<<"$ktrootarch_out"; then
	echo "full-smoke: FEHLER — Kotlin-Arch-Gate am Root rot, aber nicht mit core-impurity an der Domain-Datei (rot aus falschem Grund?). Ausgabe:" >&2
	printf '%s\n' "$ktrootarch_out" >&2
	einordnen "make a-check am Kotlin-Root-Modul (Arch-Gate-Zahn)" "$ktrootarch_out"
	exit 1
fi
echo "full-smoke: Kotlin-Arch-Gate-Zahn am Root belegt (Import aus der Domain in einen Adapter faerbt a-check rot, danach zurueckgenommen):"
grep -F -- 'core-impurity' <<<"$ktrootarch_out" | sed -n '1,2s/^/full-smoke:   /p'
echo "full-smoke: Kotlin-Root-Stufe dauerte $(( SECONDS - ktroot_start ))s (Bootstrap, make -j gates und Arch-Zahn)."

# slice-046 (Review F-2): ZWEI hexSlice-Module in einem Mono-Repo. Jedes bringt sein
# Arch-Gate-Fragment mit, und jedes Fragment will `include a-check.mk`. Ohne den
# include-once-Waechter definierte der zweite `include` dieselben Targets erneut — make
# meldet "overriding recipe" und das Verhalten haengt an der Include-Reihenfolge. Der
# Waechter war bis hierhin nur als Literal getestet; DIES ist sein Verhaltens-Beleg.
echo "full-smoke: zweites hexSlice-Modul (apps/hex2) ins Mono-Repo — include-once + Koexistenz (slice-046) ..."
	e2e_abdeckung "LH-FA-07 LH-QA-01" "Ein zweites geschichtetes Modul; das Arch-Gate wird nicht doppelt eingebunden" "zweites hexSlice-Modul ohne"
( cd "$tmprepo_doc" && "$tmpbin/ai-harness-init" add-lang go apps/hex2 --arch hexslice )
for rel in apps/hex2/.a-check.yml harness/mk/arch-apps-hex2.mk; do
	if [ ! -e "$tmprepo_doc/$rel" ]; then
		echo "full-smoke: FEHLER — zweites hexSlice-Modul ohne $rel (slice-046)." >&2
		exit 1
	fi
done
two_rc=0
two_out="$( DCHECK_CARRIER="$dcheck_carrier" A_CHECK_CARRIER="$acheck_carrier" make "${MAKE_JFLAGS[@]}" -C "$tmprepo_doc" gates 2>&1 )" || two_rc=$?
if [ "$two_rc" -ne 0 ]; then
	echo "full-smoke: FEHLER — make gates mit ZWEI hexSlice-Modulen ist NICHT Exit 0 (doppelter include? slice-046/Review F-2). rc=$two_rc" >&2
	printf '%s\n' "$two_out" >&2
	einordnen "make -j gates mit zwei hexSlice-Modulen" "$two_out"
	exit 1
fi
if grep -qF -- "overriding recipe" <<<"$two_out"; then
	echo "full-smoke: FEHLER — make meldet 'overriding recipe': a-check.mk wurde doppelt eingebunden (include-once-Waechter kaputt, Review F-2)." >&2
	exit 1
fi
two_missing=""
for marker in 'apps/hex' 'apps/hex2'; do
	arch_gate_belegt "$two_out" "$marker" || two_missing="$two_missing [a-check $marker]"
done
if [ -n "$two_missing" ]; then
	echo "full-smoke: FEHLER — mit zwei hexSlice-Modulen fehlt der Gate-Lauf fuer:$two_missing (ein Modul stillgelegt? slice-046/LH-QA-01)." >&2
	exit 1
fi
# Beide Lauf-Zeilen SICHTBAR machen (je Emit-Form des a-check-Laufs, arch_gate_belegt): die
# Assertion oben lebt im Puffer, und ein „beide liefen"-Satz ohne die zwei Zeilen ist eine
# Behauptung ohne Beleg (dieselbe Sichtbarkeits-Disziplin wie beim Zaehne-Beweis).
echo "full-smoke: beide Arch-Gates liefen im selben make-gates-Lauf:"
grep -oE 'apps/hex2?":/src:ro|/a-check" "[^"]*apps/hex2?"' <<<"$two_out" | sort -u | sed 's/^/full-smoke:   /'

# --- slice-058 (LH-FA-04 Arch-Achse / ADR-0010): go x hexagonal, das DRITTE Layout -----
# Nicht „hexslice mit weniger Regeln", sondern ein eigenes Layout mit eigenem Vokabular
# (core/port/adapter statt domain/application/ports/adapters). Belegt werden hier drei
# Dinge, die kein Unit-Test belegen kann: (a) das Modul entsteht mit den Pfaden der
# gelebten Familien-Konvention und NICHT mit dem `--print-config`-Geruest, (b) `make -j
# gates` UEBERSETZT und LINTET den Schichten-Code real, (c) die beiden TRAGENDEN Regeln
# dieses Layouts haben Zaehne — mit Regel-NAMEN, nicht nur Exit != 0.
echo "full-smoke: add-lang go apps/hexagonal --arch hexagonal (drittes Layout, slice-058/ADR-0010) ..."
	e2e_abdeckung "LH-FA-04 LH-FA-07 LH-QA-01" "Ein drittes Layout mit eigenem Vokabular, seine zwei Regeln greifen" "add-lang --arch hexagonal dropte"
( cd "$tmprepo_doc" && "$tmpbin/ai-harness-init" add-lang go apps/hexagonal --arch hexagonal )
for rel in apps/hexagonal/internal/hexagon/core/greet.go \
           apps/hexagonal/internal/hexagon/core/greeting.go \
           apps/hexagonal/internal/hexagon/port/greeting_repository.go \
           apps/hexagonal/internal/adapter/driven/memory/repository.go \
           apps/hexagonal/internal/adapter/driving/cli/cli.go \
           apps/hexagonal/cmd/app/main.go \
           apps/hexagonal/.a-check.yml harness/mk/apps-hexagonal.mk harness/mk/arch-apps-hexagonal.mk; do
	if [ ! -e "$tmprepo_doc/$rel" ]; then
		echo "full-smoke: FEHLER — add-lang --arch hexagonal dropte $rel nicht (slice-058/ADR-0010 Festlegung 1)." >&2
		exit 1
	fi
done
# ADR-0010 Festlegung 1, andersherum: emittiert wird die FAMILIEN-Konvention, nicht das
# `a-check --print-config`-Geruest. Entstuende dessen Form, waere die Entscheidung still
# gedreht — und niemand saehe es, weil beide Formen gruen durchs Gate gehen.
for rel in apps/hexagonal/internal/core apps/hexagonal/internal/ports apps/hexagonal/internal/adapters; do
	if [ -e "$tmprepo_doc/$rel" ]; then
		echo "full-smoke: FEHLER — hexagonal emittierte das --print-config-Geruest ($rel) statt der Familien-Konvention (ADR-0010 Festlegung 1)." >&2
		exit 1
	fi
done
# Zweite Stufe der Arch-Validierung, seit slice-058 wieder ERREICHBAR: hexagonal ist ein
# gueltiger Achsen-Wert, den der cpp-Renderer nicht traegt -> Exit 2, kein Artefakt
# (zwischen slice-053 und slice-058 war dieser Pfad von aussen nicht erreichbar).
cpphexagonal_rc=0
( cd "$tmprepo_doc" && "$tmpbin/ai-harness-init" add-lang cpp apps/cpphexagonal --arch hexagonal ) || cpphexagonal_rc=$?
if [ "$cpphexagonal_rc" -ne 2 ]; then
	echo "full-smoke: FEHLER — add-lang cpp --arch hexagonal rc=$cpphexagonal_rc, want 2 (sprach-spezifische Arch-Validierung kaputt, slice-058)." >&2
	exit 1
fi
if [ -e "$tmprepo_doc/apps/cpphexagonal/CMakeLists.txt" ]; then
	echo "full-smoke: FEHLER — die nicht getragene Kombination legte ein Geruestung-Artefakt an (still statt Exit 2)." >&2
	exit 1
fi
hexagonal_rc=0
hexagonal_out="$( DCHECK_CARRIER="$dcheck_carrier" A_CHECK_CARRIER="$acheck_carrier" make "${MAKE_JFLAGS[@]}" -C "$tmprepo_doc" gates 2>&1 )" || hexagonal_rc=$?
if [ "$hexagonal_rc" -ne 0 ]; then
	echo "full-smoke: FEHLER — make gates mit dem hexagonalen Modul ist NICHT Exit 0 (Schichten-Code uebersetzt/lintet nicht, slice-058)." >&2
	printf '%s\n' "$hexagonal_out" >&2
	einordnen "make -j gates mit dem hexagonalen Modul (apps/hexagonal)" "$hexagonal_out"
	exit 1
fi
# Die Marker sind die Recipe-Echo-Zeilen: build/lint je drei Host-Fassung (der Modul-Lauf
# faehrt am Host je Emit-Form, ADR-0109; die Dockerfile-Stages bleiben opt-in images) und
# das Arch-Gate je Form (Docker-Mount oder a-check-Träger-Fassung, arch_gate_belegt).
hexagonal_missing=""
for marker in "cd apps/hexagonal && CGO_ENABLED=0" "cd apps/hexagonal && golangci-lint run --allow-parallel-runners"; do
	grep -qF -- "$marker" <<<"$hexagonal_out" || hexagonal_missing="$hexagonal_missing [$marker]"
done
# Das Arch-Gate je Emit-Form im selben gates-Zug (arch_gate_belegt: Docker-Mount oder a-check-Träger-Fassung).
arch_gate_belegt "$hexagonal_out" apps/hexagonal || hexagonal_missing="$hexagonal_missing [a-check apps/hexagonal]"
if [ -n "$hexagonal_missing" ]; then
	echo "full-smoke: FEHLER — make gates ohne Beleg fuer:$hexagonal_missing — Code-Gate oder Arch-Gate des hexagonalen Moduls lief nicht? (slice-058/LH-QA-01)." >&2
	exit 1
fi

# ZAHN 1 (ADR-0010 Fitness-Function): der Kern traegt `role: app` und darf KEINEN Adapter
# sehen. Ein Import core -> driven muss als `app-impurity` rot werden — mit dem
# Regel-NAMEN, sonst waere „rot" auch aus einem Compile-Fehler erklaerbar.
hexcore="$tmprepo_doc/apps/hexagonal/internal/hexagon/core/greeting.go"
cp "$hexcore" "$hexcore.orig"
psed_i 's|^import "errors"$|import (\n\t"errors"\n\n\t_ "app/internal/adapter/driven/memory"\n)|' "$hexcore"
impurity_rc=0
impurity_out="$( A_CHECK_CARRIER="$acheck_carrier" make -C "$tmprepo_doc" a-check-apps-hexagonal 2>&1 )" || impurity_rc=$?
mv "$hexcore.orig" "$hexcore"
if [ "$impurity_rc" -eq 0 ]; then
	echo "full-smoke: FEHLER — core -> driven laesst das Arch-Gate GRUEN (zahnloses Gate, AGENTS.md 3.6/LH-QA-01)." >&2
	printf '%s\n' "$impurity_out" >&2
	exit 1
fi
if ! grep -qF -- 'app-impurity' <<<"$impurity_out"; then
	echo "full-smoke: FEHLER — Arch-Gate rot, aber NICHT als app-impurity (rot aus falschem Grund; traegt der Kern noch role: app? ADR-0010). Ausgabe:" >&2
	printf '%s\n' "$impurity_out" >&2
	einordnen "make a-check-apps-hexagonal (Zahn 1, app-impurity)" "$impurity_out"
	exit 1
fi
echo "full-smoke: hexagonal-Zahn 1 belegt (core -> driven faerbt a-check als app-impurity rot, danach zurueckgenommen):"
grep -F -- 'app-impurity' <<<"$impurity_out" | sed -n '1,2s/^/full-smoke:   /p'

# ZAHN 2 (ADR-0010 Folgepflicht 7): `driving` und `driven` tragen BEIDE role: adapter —
# ein Import zwischen ihnen ist `lateral-adapter`. Das ist die tragende Regel dieses
# Layouts und KEINE Kante: kein Kanten-Waechter faengt sie, eine Kante hoebe sie nicht auf.
hexdriving="$tmprepo_doc/apps/hexagonal/internal/adapter/driving/cli/cli.go"
cp "$hexdriving" "$hexdriving.orig"
psed_i 's|^\t"app/internal/hexagon/core"$|\t"app/internal/hexagon/core"\n\t_ "app/internal/adapter/driven/memory"|' "$hexdriving"
lateral_rc=0
lateral_out="$( A_CHECK_CARRIER="$acheck_carrier" make -C "$tmprepo_doc" a-check-apps-hexagonal 2>&1 )" || lateral_rc=$?
mv "$hexdriving.orig" "$hexdriving"
if [ "$lateral_rc" -eq 0 ]; then
	echo "full-smoke: FEHLER — driving -> driven laesst das Arch-Gate GRUEN (die tragende Regel dieses Layouts ist nur behauptet, ADR-0010 Folgepflicht 7)." >&2
	printf '%s\n' "$lateral_out" >&2
	exit 1
fi
if ! grep -qF -- 'lateral-adapter' <<<"$lateral_out"; then
	echo "full-smoke: FEHLER — Arch-Gate rot, aber NICHT als lateral-adapter (tragen beide Adapter-Schichten noch role: adapter? ADR-0010). Ausgabe:" >&2
	printf '%s\n' "$lateral_out" >&2
	einordnen "make a-check-apps-hexagonal (Zahn 2, lateral-adapter)" "$lateral_out"
	exit 1
fi
echo "full-smoke: hexagonal-Zahn 2 belegt (driving -> driven faerbt a-check als lateral-adapter rot, danach zurueckgenommen):"
grep -F -- 'lateral-adapter' <<<"$lateral_out" | sed -n '1,2s/^/full-smoke:   /p'

# DIE KENNUNGS-FORM DER EMITTIERTEN .d-check.yml LIEGT IM ZIEL (LH-FA-03, ADR-0065).
#
# Der Go-Test der Vorlage (internal/emit/emit_test.go) bindet die POSITIONEN — die Menge
# der Token und der Regeln der matrix, das ids-Muster, die Klasse adr. Ob ein frisch
# gebootstrapptes Ziel mit ihnen gruen startet und ob sie im Ziel rot faerben, entscheidet
# nur ein echter docs-check dort. Zwei Aussagen:
#   (a) DER GRUENE START je Sprache und Architektur, die das Werkzeug traegt (eine
#       Kombination, die die Sprache nicht traegt, endet mit Exit 2 und der Meldung
#       "unbekannte Architektur", deren Liste `verfuegbar:` sie nicht nennt, und ist kein Fall;
#       nennt die Liste sie, lehnt der Traeger eine getragene Kombination ab: Exit 1).
#       Die Kombinationen kommen aus dem Traeger selbst — die Sprachen und Architekturen, die
#       seine Fehlermeldungen nennen, jede gegen jede —:
#       eine neue Sprache oder Architektur wird gefahren, ohne dass die Stufe sich aendert.
#       Was der docs-check dort prueft:
#       docs-check des frischen Ziels meldet `0 Befund(e)`, und die emittierten Spec-Dateien
#       tragen keine Zeile mit `slice-` oder `welle-`.
#   (b) JE POSITION EIN ROTES GEGENBEISPIEL mit gelesener Meldung (die Regel benannt, nicht
#       irgendein Befund) UND seine GEGENPROBE: unter der Fassung der Position ohne die
#       Aenderung bleibt dasselbe Gegenbeispiel GRUEN — sonst belegte der Fall nur, dass
#       irgendein Befund entsteht, nicht dass erst die Position ihn findet.
# Die Ziele sind frisch und gehoeren diesem Abschnitt: er haengt an keinem Zustand, den eine
# fruehere Stufe hinterlaesst.
# kf_docs_check <ziel> [einordnen] — der EINE docs-check-Aufruf dieses Abschnitts. Wer Gruen
# erwartet, uebergibt `einordnen`: ein Rot nennt dann seinen Ausgang (LEITUNG oder BAUM). Wer
# Rot erwartet, uebergibt nichts — ein erwartetes Rot ist kein Ausfall und traegt keinen.
kf_docs_check() {
	kf_rc=0
	kf_out="$( make -C "$1" docs-check 2>&1 )" || kf_rc=$?
	if [ "${2:-}" = "einordnen" ] && [ "$kf_rc" -ne 0 ]; then
		einordnen "make docs-check im Ziel (Kennungs-Form)" "$kf_out"
	fi
}
kf_adr() {
	printf '# Probe\n\n**Status:** Accepted\n\n## Kontext\n\n%s\n' "$2" >"$1"
}
kf_gegenbeispiel() {
	local ziel="$1" name="$2" meldung="$3" schwaechung="$4"
	kf_docs_check "$ziel"
	if [ "$kf_rc" -eq 0 ]; then
		echo "full-smoke: FEHLER — Kennungs-Gegenbeispiel $name laesst docs-check im Ziel GRUEN: die Position der emittierten .d-check.yml ist nicht wirksam (ADR-0065/AGENTS.md §3.6)." >&2
		printf '%s\n' "$kf_out" >&2
		exit 1
	fi
	if ! grep -qE -- "$meldung" <<<"$kf_out"; then
		echo "full-smoke: FEHLER — Kennungs-Gegenbeispiel $name: docs-check im Ziel rot, aber ohne die Meldung [$meldung] (rot aus falschem Grund?). Ausgabe:" >&2
		printf '%s\n' "$kf_out" >&2
		exit 1
	fi
	echo "full-smoke: Kennungs-Gegenbeispiel $name belegt (faerbt docs-check im Ziel rot):"
	grep -E -- "$meldung" <<<"$kf_out" | sed -n '1,2s/^/full-smoke:   /p'
	cp "$ziel/.d-check.yml" "$ziel/.d-check.yml.kf-bak"
	psed_i "$schwaechung" "$ziel/.d-check.yml"
	if cmp -s "$ziel/.d-check.yml" "$ziel/.d-check.yml.kf-bak"; then
		rm -f "$ziel/.d-check.yml.kf-bak"
		echo "full-smoke: FEHLER — Kennungs-Gegenprobe $name: die Schwaechung [$schwaechung] aendert die .d-check.yml des Ziels nicht — die Gegenprobe wuerde die Position nicht abschalten." >&2
		exit 1
	fi
	kf_docs_check "$ziel" einordnen
	mv "$ziel/.d-check.yml.kf-bak" "$ziel/.d-check.yml"
	if [ "$kf_rc" -ne 0 ] || ! grep -qF -- ', 0 Befund(e)' <<<"$kf_out"; then
		echo "full-smoke: FEHLER — Kennungs-Gegenprobe $name: dasselbe Gegenbeispiel faerbt docs-check auch ohne die Position rot — der Fall belegt nicht, dass ERST die Position es findet (ADR-0065/AGENTS.md §3.6)." >&2
		printf '%s\n' "$kf_out" >&2
		exit 1
	fi
	echo "full-smoke: Kennungs-Gegenprobe $name belegt (ohne die Position bleibt dasselbe Gegenbeispiel gruen, danach zurueckgenommen)."
}
# kf_liste <Fehlerausgabe> — die Namen hinter `verfuegbar: ` in der Fehlermeldung des
# Traegers, ein Name je Zeile. Die Meldung ist die Quelle, die das Werkzeug selbst fuehrt
# (UnknownLangError, UnknownArchError in internal/gen/gen.go): eine neue Sprache oder
# Architektur erscheint dort, ohne dass diese Stufe geaendert wird.
kf_liste() {
	sed -n 's/.*verfuegbar: //p' <<<"$1" | tr ',' '\n' | tr -d ' ' | sed '/^$/d'
}
kennungs_form_im_ziel() {
	local eintrag sprache arch label dir n ziel="" out rc q="'"
	local probe sprachen archs lang_out arch_out gefahren=0 getragen="" namen="" verfuegbar
	local -a faelle=("|")
	# Die Kombinationen kommen aus dem Traeger: jede Sprache, die er nennt, gegen jede
	# Architektur, die er nennt. Eine Kombination, die die Sprache nicht traegt, endet mit
	# Exit 2 und der Meldung "unbekannte Architektur", deren Liste `verfuegbar:` die
	# Architektur nicht nennt, und ist kein Fall; die leere Sprache ist der sprachlose
	# Bootstrap.
	probe="$(mktemp -d -p "$tmprepo_kf")"
	git init -q "$probe"
	lang_out="$( "$tmpbin/ai-harness-init" --lang kf-unbekannt --name kf "$probe" 2>&1 )" || true
	arch_out="$( "$tmpbin/ai-harness-init" --lang go --arch kf-unbekannt --name kf "$probe" 2>&1 )" || true
	sprachen="$(kf_liste "$lang_out")"
	archs="$(kf_liste "$arch_out")"
	if [ -z "$sprachen" ] || [ -z "$archs" ]; then
		echo "full-smoke: FEHLER — Kennungs-Form: der Traeger nennt in seiner Fehlermeldung keine Sprachen oder keine Architekturen (Muster 'verfuegbar: ') — die Kombinationen des gruenen Starts sind nicht ableitbar. Sprachen: [$lang_out] Architekturen: [$arch_out]" >&2
		exit 1
	fi
	while IFS= read -r sprache; do
		while IFS= read -r arch; do
			faelle+=("$sprache|$arch")
		done <<<"$archs"
	done <<<"$sprachen"
	for eintrag in "${faelle[@]}"; do
		sprache="${eintrag%%|*}"
		arch="${eintrag#*|}"
		label="${sprache:-sprachlos}${arch:+ $arch}"
		dir="$(mktemp -d -p "$tmprepo_kf")"
		chmod 755 "$dir"
		git init -q "$dir"
		rc=0
		if [ -z "$sprache" ]; then
			out="$( "$tmpbin/ai-harness-init" --name kf "$dir" 2>&1 )" || rc=$?
		else
			out="$( "$tmpbin/ai-harness-init" --lang "$sprache" --arch "$arch" --name kf "$dir" 2>&1 )" || rc=$?
		fi
		if [ "$rc" -eq 2 ] && [ -n "$sprache" ] && grep -qF -- "unbekannte Architektur \"$arch\"" <<<"$out"; then
			# Die Meldung nennt in `verfuegbar:` die Architekturen, die der Traeger fuer diese
			# Sprache traegt: steht die abgelehnte Architektur dort, lehnt er eine getragene
			# Kombination ab, und das ist ein Fehler statt eines Nicht-Falls; ist die Liste
			# nicht lesbar, ist die Ablehnung nicht einzuordnen.
			verfuegbar="$(kf_liste "$out")"
			if [ -z "$verfuegbar" ] || grep -qxF -- "$arch" <<<"$verfuegbar"; then
				echo "full-smoke: FEHLER — Kennungs-Form ($label): der Traeger lehnt die Kombination mit Exit 2 und 'unbekannte Architektur' ab, obwohl seine Meldung die Architektur nicht als nicht getragen ausweist (Liste hinter 'verfuegbar: ' leer oder nennt sie selbst) — eine getragene Kombination waere sonst als kein Fall verschluckt. Ausgabe:" >&2
				printf '%s\n' "$out" >&2
				exit 1
			fi
			echo "full-smoke: Kennungs-Form ($label): vom Traeger nicht getragen (Exit 2, unbekannte Architektur, nicht in der Liste 'verfuegbar: ') — kein Fall."
			continue
		fi
		if [ "$rc" -ne 0 ]; then
			echo "full-smoke: FEHLER — gruener Start der Kennungs-Form ($label): der Bootstrap ist NICHT Exit 0 (Exit $rc)." >&2
			printf '%s\n' "$out" >&2
			exit 1
		fi
		gefahren=$((gefahren + 1))
		kf_docs_check "$dir" einordnen
		if [ "$kf_rc" -ne 0 ] || ! grep -qF -- ', 0 Befund(e)' <<<"$kf_out"; then
			echo "full-smoke: FEHLER — gruener Start der Kennungs-Form ($label): docs-check des frischen Ziels meldet nicht '0 Befund(e)' (Exit $kf_rc)." >&2
			printf '%s\n' "$kf_out" >&2
			exit 1
		fi
		n="$( cat "$dir"/spec/*.md | grep -cE '(slice|welle)-' || true )"
		if [ "$n" != "0" ]; then
			echo "full-smoke: FEHLER — gruener Start der Kennungs-Form ($label): die emittierten Spec-Dateien tragen $n Zeile(n) mit slice- oder welle-." >&2
			exit 1
		fi
		echo "full-smoke: gruener Start der Kennungs-Form ($label): docs-check '0 Befund(e)', Spec-Dateien ohne slice-/welle-."
		if [ -z "$ziel" ]; then ziel="$dir"; fi
		getragen+="${sprache:-sprachlos} "
		namen+="($label) "
	done
	# Jede Sprache, die der Traeger nennt, traegt mindestens eine Architektur: sonst hat die
	# Ableitung oben die Kombinationen verfehlt, statt sie zu fahren.
	while IFS= read -r sprache; do
		if ! grep -qF -- " $sprache " <<<" $getragen"; then
			echo "full-smoke: FEHLER — Kennungs-Form: fuer die Sprache $sprache lief keine Kombination gruen an — die Ableitung der Kombinationen aus dem Traeger ist verfehlt." >&2
			exit 1
		fi
	done <<<"$sprachen"
	echo "full-smoke: Kennungs-Form: $gefahren Kombinationen gefahren (sprachlos und je Sprache und Architektur, die der Traeger nennt und traegt): $namen"

	local adr="$ziel/docs/plan/adr/0001-probe.md" adr_bereich="$ziel/docs/plan/adr/IDX-0004-probe.md"
	local spec="$ziel/spec/lastenheft.md"
	cp "$spec" "$spec.kf-orig"
	# (1) ein benannter Slice-Name in einer ADR: das Praefix slice- auf der Klasse slice.
	kf_adr "$adr" "Verifiziert in slice-lokal-probe."
	kf_gegenbeispiel "$ziel" "slice-Name in einer ADR" 'matrix-forbidden.*adr → slice \(slice-\)' \
		"s/token: ${q}slice-${q}}/token: ${q}slice-\\\\d{3}${q}}/"
	# (2) ein Welle-Name in einer ADR: das Praefix wave- auf der Klasse wave.
	kf_adr "$adr" "Eingeplant in wave-cache-warmup."
	kf_gegenbeispiel "$ziel" "welle-Name in einer ADR" 'matrix-forbidden.*adr → wave \(wave-\)' \
		"s/token: ${q}wave-${q}}/token: ${q}wave-\\\\d{2}${q}}/"
	# (6) der Ausweg: dieselbe Zeile mit dem Marker nimmt Slice- UND Welle-Name aus.
	kf_adr "$adr" "Verifiziert in slice-lokal-probe, eingeplant in wave-cache-warmup. <!-- d-check:status-provenance -->"
	kf_docs_check "$ziel" einordnen
	if [ "$kf_rc" -ne 0 ] || ! grep -qF -- ', 0 Befund(e)' <<<"$kf_out"; then
		echo "full-smoke: FEHLER — Kennungs-Ausweg: der Zeilen-Marker nimmt die ADR-Zeile mit Slice- und Welle-Name nicht aus (Exit $kf_rc)." >&2
		printf '%s\n' "$kf_out" >&2
		exit 1
	fi
	echo "full-smoke: Kennungs-Ausweg belegt (dieselbe ADR-Zeile mit dem Marker: '0 Befund(e)' fuer Slice- und Welle-Name zugleich)."
	rm -f "$adr"
	# (3) ein Welle-Name in einer Spec-Datei: die Regel spec-straten -> wave.
	psed_i '5a\
\
Die Welle wave-cache-warmup nennt dies.
' "$spec"
	kf_gegenbeispiel "$ziel" "welle-Name in einer Spec-Datei" 'matrix-forbidden.*spec-straten → wave \(wave-\)' \
		"/{from: spec-straten, to: wave, allow: false}/d"
	cp "$spec.kf-orig" "$spec"
	# (4) ADR-<Bereich>-<NNNN> blank im Text: das segment-tolerante ids-Muster.
	psed_i '5a\
\
Siehe ADR-IDX-0004 fuer Kontext.
' "$spec"
	kf_gegenbeispiel "$ziel" "ADR-Kennung mit Bereichssegment" 'ADR-IDX-0004.*id-unlinked' \
		"s|regex: ${q}ADR-[^${q}]*${q}|regex: ${q}ADR-\\\\d{4}${q}|"
	cp "$spec.kf-orig" "$spec"
	# (5) eine Datei mit Bereichs-Praefix unter docs/plan/adr/: der Glob der Klasse adr.
	kf_adr "$adr_bereich" "Verifiziert in slice-lokal-probe."
	kf_gegenbeispiel "$ziel" "Bereichs-Datei unter docs/plan/adr/" 'IDX-0004-probe.md:[0-9]+.*matrix-forbidden.*adr → slice' \
		's|, "docs/plan/adr/\[A-Z\]\*-\[0-9\]\*.md"||'
	rm -f "$adr_bereich" "$spec.kf-orig"
}

# ADR-0065 Festlegung 6 (ii)/(iii): die Kennungs-Form der emittierten .d-check.yml im Ziel.
echo "full-smoke: Kennungs-Form der emittierten .d-check.yml — gruener Start je Sprache und Architektur, je Position ein rotes Gegenbeispiel samt Gegenprobe ..."
	e2e_abdeckung "LH-FA-01 LH-FA-03 LH-QA-01" "Die emittierte Doku-Gate-Konfiguration erkennt einen benannten Slice und eine Welle: gruener Start je Sprache und Architektur, je Position ein rotes Gegenbeispiel mit Gegenprobe" "kennungs_form_im_ziel"
kennungs_form_im_ziel

# Die Zellenlaenge der README-Tabellen im frischen Ziel (LH-QA-01): die emittierte
# .d-check.yml fuehrt structure mit einer Grenze je Zelle der Spalten Vertrag und Tut was
# unter "## Sensors (Feedback-Gates)". Gemessen werden (a) der gruene Start am frisch
# emittierten Ziel, (b) je Spalte ein Zellsatz ueber der Grenze, der docs-check mit der
# Meldung section-cell-oversized roetet, und (c) die Gegenprobe: ohne Modul und Block bleibt
# derselbe Zellsatz gruen. GRENZE: gemessen sind nur die zwei Spalten der Vorlagen-README an
# einem sprachlosen Ziel; ein Ziel mit eigener .d-check.yml (skip-if-present), die Spalte
# Bindung und Tabellen ausserhalb von "## Sensors" sind nicht gemessen.
zellenlaenge_im_ziel() {
	local dir spalte kopf n zeile lang meldung readme
	dir="$(mktemp -d -p "$tmprepo_kf")"
	chmod 755 "$dir"
	git init -q "$dir"
	"$tmpbin/ai-harness-init" --name zl "$dir" >/dev/null
	readme="$dir/harness/README.md"
	kf_docs_check "$dir" einordnen
	if [ "$kf_rc" -ne 0 ] || ! grep -qF -- ', 0 Befund(e)' <<<"$kf_out"; then
		echo "full-smoke: FEHLER — gruener Start der Zellenlaenge: docs-check des frischen Ziels meldet nicht '0 Befund(e)' (Exit $kf_rc)." >&2
		printf '%s\n' "$kf_out" >&2
		exit 1
	fi
	echo "full-smoke: gruener Start der Zellenlaenge: docs-check im frischen Ziel '0 Befund(e)'."
	lang="$(printf 'wort %.0s' $(seq 1 46))"
	for spalte in "Vertrag" "Tut was"; do
		kopf="$(grep -nF -- "| Target | $spalte |" "$readme" | head -n 1 | cut -d: -f1)"
		if [ -z "$kopf" ]; then
			echo "full-smoke: FEHLER — Zellenlaenge: die emittierte harness/README.md traegt keine Tabelle mit der Kopfzeile '| Target | $spalte |'." >&2
			exit 1
		fi
		cp "$readme" "$readme.zl-orig"
		zeile="| zellen-probe | $lang | — |"
		if [ "$spalte" = "Tut was" ]; then zeile="| zellen-probe | $lang | kein Gate |"; fi
		psed_i "$((kopf + 1))a\\
$zeile
" "$readme"
		kf_docs_check "$dir"
		meldung='section-cell-oversized'
		if [ "$kf_rc" -eq 0 ]; then
			echo "full-smoke: FEHLER — Zellenlaenge-Gegenbeispiel ($spalte): ein Zellsatz ueber der Grenze laesst docs-check im Ziel GRUEN: die structure-Regel der emittierten .d-check.yml ist nicht wirksam (AGENTS.md §3.6)." >&2
			printf '%s\n' "$kf_out" >&2
			exit 1
		fi
		if ! grep -qE -- "$meldung" <<<"$kf_out"; then
			echo "full-smoke: FEHLER — Zellenlaenge-Gegenbeispiel ($spalte): docs-check im Ziel rot, aber ohne die Meldung [$meldung] (rot aus falschem Grund?). Ausgabe:" >&2
			printf '%s\n' "$kf_out" >&2
			exit 1
		fi
		echo "full-smoke: Zellenlaenge-Gegenbeispiel ($spalte) belegt (faerbt docs-check im Ziel rot):"
		grep -E -- "$meldung" <<<"$kf_out" | sed -n '1,2s/^/full-smoke:   /p'
		cp "$dir/.d-check.yml" "$dir/.d-check.yml.zl-bak"
		psed_i -e 's/^\(modules: .*\), structure\(.*\)$/\1\2/' -e "/^structure:/,\$d" "$dir/.d-check.yml"
		if cmp -s "$dir/.d-check.yml" "$dir/.d-check.yml.zl-bak" || grep -qE '^(structure:|modules:.*structure)' "$dir/.d-check.yml"; then
			mv "$dir/.d-check.yml.zl-bak" "$dir/.d-check.yml"
			echo "full-smoke: FEHLER — Zellenlaenge-Gegenprobe ($spalte): die Schwaechung nimmt structure nicht aus der .d-check.yml des Ziels." >&2
			exit 1
		fi
		kf_docs_check "$dir" einordnen
		mv "$dir/.d-check.yml.zl-bak" "$dir/.d-check.yml"
		if [ "$kf_rc" -ne 0 ] || ! grep -qF -- ', 0 Befund(e)' <<<"$kf_out"; then
			echo "full-smoke: FEHLER — Zellenlaenge-Gegenprobe ($spalte): derselbe Zellsatz faerbt docs-check auch ohne structure rot — der Fall belegt nicht, dass ERST die Regel ihn findet (AGENTS.md §3.6)." >&2
			printf '%s\n' "$kf_out" >&2
			exit 1
		fi
		echo "full-smoke: Zellenlaenge-Gegenprobe ($spalte) belegt (ohne structure bleibt derselbe Zellsatz gruen, danach zurueckgenommen)."
		mv "$readme.zl-orig" "$readme"
	done
	kf_docs_check "$dir" einordnen
	if [ "$kf_rc" -ne 0 ] || ! grep -qF -- ', 0 Befund(e)' <<<"$kf_out"; then
		echo "full-smoke: FEHLER — Zellenlaenge: nach dem Zuruecknehmen ist docs-check im Ziel nicht wieder '0 Befund(e)' (Exit $kf_rc)." >&2
		printf '%s\n' "$kf_out" >&2
		exit 1
	fi
}

echo "full-smoke: Zellenlaenge der README-Tabellen im frischen Ziel — gruener Start, je Spalte ein Zellsatz ueber der Grenze mit Gegenprobe ..."
	e2e_abdeckung "LH-FA-01 LH-QA-01" "Die emittierte Doku-Gate-Konfiguration begrenzt die Zellen der Spalten Vertrag und Tut was unter ## Sensors der Vorlagen-README an einem frisch emittierten sprachlosen Ziel: gruener Start, je Spalte ein Zellsatz ueber der Grenze mit Gegenprobe; NICHT gemessen: ein Ziel mit eigener .d-check.yml (skip-if-present), die Spalte Bindung und Tabellen ausserhalb von ## Sensors" "zellenlaenge_im_ziel"
zellenlaenge_im_ziel

# Der Ruhe-Marker der Roadmap im frischen Ziel (LH-FA-02, LH-QA-01): die emittierte
# .d-check.yml fuehrt planning mit heading "## Offene Wellen" und marker "Nichts in Arbeit.",
# die emittierte Roadmap traegt den Marker. Gemessen werden (a) der gruene Start am frisch
# emittierten Ziel, (b) beide Richtungen der Invariante — ein Slice in in-progress/ neben
# stehendem Marker, und der fehlende Marker bei leerem in-progress/ —, je mit der Meldung
# planning-drift, und (c) je die Gegenprobe: ohne das Modul bleibt derselbe Zustand gruen.
# GRENZE: gemessen ist ein sprachloses Ziel; ein Ziel mit eigener .d-check.yml
# (skip-if-present) und die Faehigkeiten closure/waves des Moduls sind nicht gemessen.
planning_im_ziel() {
	local dir roadmap fall meldung='planning-drift'
	dir="$(mktemp -d -p "$tmprepo_kf")"
	chmod 755 "$dir"
	git init -q "$dir"
	"$tmpbin/ai-harness-init" --name pl "$dir" >/dev/null
	roadmap="$dir/docs/plan/planning/in-progress/roadmap.md"
	kf_docs_check "$dir" einordnen
	if [ "$kf_rc" -ne 0 ] || ! grep -qF -- ', 0 Befund(e)' <<<"$kf_out"; then
		echo "full-smoke: FEHLER — gruener Start des Ruhe-Markers: docs-check des frischen Ziels meldet nicht '0 Befund(e)' (Exit $kf_rc)." >&2
		printf '%s\n' "$kf_out" >&2
		exit 1
	fi
	# Ob planning in modules: steht, prueft hier keine Zeile: ohne das Modul bleiben die
	# Gegenbeispiele unten gruen, und die Stufe endet dort mit ihrer eigenen Meldung.
	if ! grep -qxF -- 'Nichts in Arbeit.' "$roadmap"; then
		echo "full-smoke: FEHLER — Ruhe-Marker: die Roadmap des frischen Ziels traegt die Zeile 'Nichts in Arbeit.' nicht." >&2
		exit 1
	fi
	echo "full-smoke: gruener Start des Ruhe-Markers: docs-check im frischen Ziel '0 Befund(e)', Marker in der Roadmap."
	cp "$roadmap" "$roadmap.pl-orig"
	for fall in "Slice in in-progress, Marker steht" "kein Slice, Marker fehlt"; do
		if [ "$fall" = "Slice in in-progress, Marker steht" ]; then
			printf '# Slice slice-planning-probe\n' >"$dir/docs/plan/planning/in-progress/slice-planning-probe.md"
		else
			psed_i '/^Nichts in Arbeit\.$/d' "$roadmap"
		fi
		kf_docs_check "$dir"
		if [ "$kf_rc" -eq 0 ]; then
			echo "full-smoke: FEHLER — planning-Gegenbeispiel ($fall) laesst docs-check im Ziel GRUEN: das Modul planning der emittierten .d-check.yml ist nicht wirksam (AGENTS.md §3.6)." >&2
			printf '%s\n' "$kf_out" >&2
			exit 1
		fi
		if ! grep -qE -- "roadmap\.md:[0-9]+.*$meldung" <<<"$kf_out"; then
			echo "full-smoke: FEHLER — planning-Gegenbeispiel ($fall): docs-check im Ziel rot, aber ohne die Meldung [$meldung] an der Roadmap (rot aus falschem Grund?). Ausgabe:" >&2
			printf '%s\n' "$kf_out" >&2
			exit 1
		fi
		echo "full-smoke: planning-Gegenbeispiel ($fall) belegt (faerbt docs-check im Ziel rot):"
		grep -E -- "$meldung" <<<"$kf_out" | sed -n '1s/^/full-smoke:   /p'
		cp "$dir/.d-check.yml" "$dir/.d-check.yml.pl-bak"
		psed_i -e 's/^\(modules: .*\), planning\(.*\)$/\1\2/' "$dir/.d-check.yml"
		if grep -qE '^modules: .*\bplanning\b' "$dir/.d-check.yml"; then
			mv "$dir/.d-check.yml.pl-bak" "$dir/.d-check.yml"
			echo "full-smoke: FEHLER — planning-Gegenprobe ($fall): die Schwaechung nimmt planning nicht aus modules: der .d-check.yml des Ziels." >&2
			exit 1
		fi
		kf_docs_check "$dir" einordnen
		mv "$dir/.d-check.yml.pl-bak" "$dir/.d-check.yml"
		if [ "$kf_rc" -ne 0 ] || ! grep -qF -- ', 0 Befund(e)' <<<"$kf_out"; then
			echo "full-smoke: FEHLER — planning-Gegenprobe ($fall): derselbe Zustand faerbt docs-check auch ohne planning rot — der Fall belegt nicht, dass ERST das Modul ihn findet (AGENTS.md §3.6)." >&2
			printf '%s\n' "$kf_out" >&2
			exit 1
		fi
		echo "full-smoke: planning-Gegenprobe ($fall) belegt (ohne planning bleibt derselbe Zustand gruen, danach zurueckgenommen)."
		rm -f "$dir/docs/plan/planning/in-progress/slice-planning-probe.md"
		cp "$roadmap.pl-orig" "$roadmap"
	done
	rm -f "$roadmap.pl-orig"
	kf_docs_check "$dir" einordnen
	if [ "$kf_rc" -ne 0 ] || ! grep -qF -- ', 0 Befund(e)' <<<"$kf_out"; then
		echo "full-smoke: FEHLER — Ruhe-Marker: nach dem Zuruecknehmen ist docs-check im Ziel nicht wieder '0 Befund(e)' (Exit $kf_rc)." >&2
		printf '%s\n' "$kf_out" >&2
		exit 1
	fi
}

echo "full-smoke: Ruhe-Marker der Roadmap im frischen Ziel — gruener Start, beide Richtungen der Invariante mit Gegenprobe ..."
	e2e_abdeckung "LH-FA-02 LH-QA-01" "Die emittierte Doku-Gate-Konfiguration haelt den Ruhe-Marker der Roadmap gegen in-progress/ an einem frisch emittierten sprachlosen Ziel: gruener Start, ein Slice neben stehendem Marker und ein fehlender Marker bei leerem in-progress/, je mit Gegenprobe; NICHT gemessen: ein Ziel mit eigener .d-check.yml (skip-if-present) und die Faehigkeiten closure/waves des Moduls" "planning_im_ziel"
planning_im_ziel

# Die zwei Stilllegungs-Kanten `open -> done` und `next -> done` des emittierten
# `make slice-mv` an einem frisch emittierten sprachlosen Ziel (LH-FA-01, LH-QA-01). Je Kante
# liegt die bewegte Datei mit einem praefixlosen Ziel auf ein Geschwister, das bleibt; das
# Geschwister zeigt in beiden Formen (praefixlos und mit Praefix) auf sie, und ein Nachbar
# unter done/ zeigt mit Praefix auf sie. Gemessen werden je Kante Exit 0, die Datei am neuen
# Ort, der vorletzte Commit als reiner Rename (eine numstat-Zeile 0 0) und das Doku-Gate des
# Ziels danach mit '0 Befund(e)' — vor dem ersten Wechsel ebenso, damit ein Befund danach dem
# Wechsel zuzuordnen ist. Dass das Doku-Gate die Planungsdateien sieht, haelt der Mutations-Fall
# test/mutations/591-slice-mv-emittiert-ruft-die-praefixlose-ersetzung-nicht.sh.
# GRENZE: Verweise aus docs/reviews/**, ein Unterverzeichnis und eine ungetrackte Datei im
# Ausgangsverzeichnis sowie die Zaehlzeile `eingehend:` misst diese Stufe nicht; sie haelt der
# Go-Test TestSliceMvEchtKanteOpenNachDone am Dogfood-Werkzeug harness/tools/slice-mv.sh,
# nicht an der emittierten Fassung. Ein Ziel mit Sprache ist nicht gemessen.
slice_mv_kanten_nach_done_im_ziel() {
	local dir plan from lauf lauf_rc move_stat betreff
	dir="$(mktemp -d -p "$tmprepo_kf")"
	chmod 755 "$dir"
	git init -q "$dir"
	"$tmpbin/ai-harness-init" --name kd "$dir" >/dev/null
	git -C "$dir" config user.email full-smoke@example.invalid
	git -C "$dir" config user.name full-smoke
	plan="$dir/docs/plan/planning"
	mkdir -p "$plan/open" "$plan/next" "$plan/done"
	for from in open next; do
		printf '# Slice slice-kante-%s\n\nGeschwister: [bleibt](slice-kante-%s-bleibt.md)\n' \
			"$from" "$from" >"$plan/$from/slice-kante-$from.md"
		printf '# Slice slice-kante-%s-bleibt\n\nPraefixlos: [kante](slice-kante-%s.md)\nMit Praefix: [kante](../%s/slice-kante-%s.md)\n' \
			"$from" "$from" "$from" "$from" >"$plan/$from/slice-kante-$from-bleibt.md"
		printf '# Nachbar unter done\n\n[kante](../%s/slice-kante-%s.md)\n' \
			"$from" "$from" >"$plan/done/slice-kante-$from-alt.md"
	done
	git -C "$dir" add -A
	git -C "$dir" commit -q -m "Kanten-Smoke: Ausgangsstand (full-smoke)"
	kf_docs_check "$dir" einordnen
	if [ "$kf_rc" -ne 0 ] || ! grep -qF -- ', 0 Befund(e)' <<<"$kf_out"; then
		echo "full-smoke: FEHLER — Kanten nach done: docs-check des Ausgangsstands meldet nicht '0 Befund(e)' (Exit $kf_rc) — ein Befund nach dem Wechsel liesse sich ihm dann nicht zuordnen." >&2
		printf '%s\n' "$kf_out" >&2
		exit 1
	fi
	for from in open next; do
		lauf_rc=0
		lauf="$( make --no-print-directory -C "$dir" slice-mv SLICE="slice-kante-$from" TO=done 2>&1 )" || lauf_rc=$?
		if [ "$lauf_rc" -ne 0 ] || ! grep -qF -- "slice-mv ok: slice-kante-$from.md" <<<"$lauf"; then
			echo "full-smoke: FEHLER — Kante $from -> done: make slice-mv endet mit Exit $lauf_rc oder ohne Vollzugsmeldung. Ausgabe:" >&2
			printf '%s\n' "$lauf" >&2
			einordnen "make slice-mv $from -> done im Ziel" "$lauf"
			exit 1
		fi
		if [ ! -f "$plan/done/slice-kante-$from.md" ] || [ -e "$plan/$from/slice-kante-$from.md" ]; then
			echo "full-smoke: FEHLER — Kante $from -> done: slice-kante-$from.md liegt nicht allein in done/." >&2
			exit 1
		fi
		betreff="$(git -C "$dir" log -1 --format=%s HEAD~1)"
		move_stat="$(git -C "$dir" show --numstat --format= -M HEAD~1)"
		if [ "${betreff%(reiner Move)}" = "$betreff" ] || [ "$(grep -c . <<<"$move_stat")" -ne 1 ] \
			|| ! grep -qE '^0[[:space:]]+0[[:space:]]' <<<"$move_stat"; then
			echo "full-smoke: FEHLER — Kante $from -> done: der vorletzte Commit ist nicht der reine Move (Betreff: $betreff; numstat: $move_stat)." >&2
			exit 1
		fi
		kf_docs_check "$dir" einordnen
		if [ "$kf_rc" -ne 0 ] || ! grep -qF -- ', 0 Befund(e)' <<<"$kf_out"; then
			echo "full-smoke: FEHLER — Kante $from -> done: docs-check des Ziels meldet nach dem Wechsel nicht '0 Befund(e)' (Exit $kf_rc) — ein Verweis auf die bewegte Datei loest nicht auf." >&2
			printf '%s\n' "$kf_out" >&2
			exit 1
		fi
		echo "full-smoke: Kante $from -> done im Ziel: make slice-mv bewegt slice-kante-$from.md mit reinem Move-Commit, und docs-check des Ziels bleibt bei '0 Befund(e)'."
	done
}

echo "full-smoke: Stilllegungs-Kanten open -> done und next -> done im frischen Ziel ..."
	e2e_abdeckung "LH-FA-01 LH-QA-01" "Das emittierte make slice-mv nimmt an einem frisch emittierten sprachlosen Ziel die Kanten open -> done und next -> done: je Exit 0, reiner Move-Commit, eingehende Verweise mit und ohne Praefix sowie das ausgehende Geschwister-Ziel loesen danach auf (docs-check des Ziels 0 Befund(e), auch vor dem ersten Wechsel); NICHT gemessen: Verweise aus docs/reviews/**, Unterverzeichnis und ungetrackte Datei im Ausgangsverzeichnis, die Zaehlzeile eingehend und ein Ziel mit Sprache" "slice_mv_kanten_nach_done_im_ziel"
slice_mv_kanten_nach_done_im_ziel

# ADR-0067 Festlegung 1 und 5: ein Klon mit core.autocrlf=true traegt in den Verzeichnissen der
# Emission, in denen ein Interpreter oder die Byte-Pruefung Dateien liest, kein CR. Gemessen
# wird an zwei echten Klonen desselben committeten Ziels; der Kontrollklon setzt
# core.autocrlf=false AUSDRUECKLICH, er erbt es nicht vom Runner.
#
# GRENZE: die Stufe liest git, nicht das Werkzeug. Sie faehrt den Smudge-Filter von git ueber
# den abgelegten Bytes und sagt nichts ueber einen Windows-Lauf (LH-QA-04, Grenze der
# Messmethode).
#
# DREI KONSUMENTEN, JE AN DEN REALEN BYTES: der git-eigene Traeger laeuft ueber seine
# Shebang-Zeile, die Byte-Pruefung des vendored Baums (baseline-verify) hat ihre Pruefsummen,
# und der Command-Guard liest seine Wortliste blocked/go — er trifft `staticcheck` als LETZTES
# Wort der Liste, das ein haftendes CR als erstes verliert. Im gewoehnlichen autocrlf-Klon
# faellt der Guard laut aus (Exit 2), weil er selbst CRLF traegt; ein Guard mit LF und eine
# Wortliste mit CRLF ist der Mischzustand, den nur ein Endungs-Glob erzeugt.
#
# Die RESTMENGE — Dateien mit CR ausserhalb der fuenf Verzeichnisse, im Ziel die Wurzel-Dateien
# des Adopters — wird ausgegeben und nicht zugesagt.
ZEILENENDEN_VERZEICHNISSE=(.harness .claude/hooks .githooks harness/mk tools/harness)

# zeilenenden_cr_dateien <klon> — die Pfade (relativ zum Klon) aller Textdateien mit CR.
zeilenenden_cr_dateien() {
	( cd "$1" && { grep -rlI $'\r' --exclude-dir=.git . || true; } | sed 's|^\./||' | sort )
}

# zeilenenden_konsumenten <klon> <label> <msg-dir> — faehrt die drei Konsumenten im Klon; jedes
# Rot nennt den Konsumenten und seine Ausgabe.
zeilenenden_konsumenten() {
	local klon="$1" label="$2" w="$3"
	local out="" rc=0 bad=0
	if out="$( cd "$klon" && ./.githooks/commit-msg "$w/msg-mit" 2>&1 )"; then rc=0; else rc=$?; fi
	if [ "$rc" -ne 0 ]; then
		echo "full-smoke: FEHLER — Zeilenenden ($label): .githooks/commit-msg laeuft nicht ueber seine Shebang-Zeile (Exit $rc) — die Datei traegt CR in der ersten Zeile. Ausgabe:" >&2
		printf '%s\n' "$out" >&2
		bad=1
	fi
	if out="$( cd "$klon" && ./.githooks/commit-msg "$w/msg-ohne" 2>&1 )"; then rc=0; else rc=$?; fi
	if [ "$rc" -ne 1 ] || ! grep -qF -- 'keine Traceability-Kennung' <<<"$out"; then
		echo "full-smoke: FEHLER — Zeilenenden ($label): .githooks/commit-msg lehnt eine Message ohne Kennung nicht mit der Meldung der Pruefung ab (Exit $rc) — sie lief nicht bis zu tools/harness/commit-msg-traceability.sh. Ausgabe:" >&2
		printf '%s\n' "$out" >&2
		bad=1
	fi
	if out="$( cd "$klon" && bash tools/harness/baseline-verify.sh 2>&1 )"; then rc=0; else rc=$?; fi
	if [ "$rc" -ne 0 ] || ! grep -qF -- ' OK ' <<<"$out"; then
		echo "full-smoke: FEHLER — Zeilenenden ($label): bash tools/harness/baseline-verify.sh endet nicht mit OK (Exit $rc) — die Byte-Pruefung des vendored Baums oder das Skript selbst traegt CR. Ausgabe:" >&2
		printf '%s\n' "$out" >&2
		bad=1
	fi
	if out="$( cd "$klon" && printf '%s' '{"tool_name":"Bash","tool_input":{"command":"staticcheck ./..."}}' | bash .claude/hooks/pretooluse-command-guard.sh 2>&1 )"; then rc=0; else rc=$?; fi
	if ! grep -qF -- '"decision": "block"' <<<"$out"; then
		echo "full-smoke: FEHLER — Zeilenenden ($label): der Command-Guard blockt 'staticcheck' (letztes Wort von tools/harness/blocked/go) nicht (Exit $rc) — Guard oder Wortliste tragen CR. Ausgabe:" >&2
		printf '%s\n' "$out" >&2
		bad=1
	fi
	return "$bad"
}

zeilenenden_im_klon() {
	local w="" repo="" kc="" kf="" d="" liste="" alle="" n="" rest="" wurzel="" out="" rot=0
	local git_id=(-c user.name=full-smoke -c user.email=full-smoke@example.invalid -c commit.gpgsign=false)
	w="$(mktemp -d -p "$tmprepo_kf")"
	chmod 755 "$w"
	repo="$w/ziel"
	kc="$w/autocrlf"
	kf="$w/kontrolle"
	git init -q "$repo"
	if ! out="$( "$tmpbin/ai-harness-init" --lang go --name zeilenenden "$repo" 2>&1 )"; then
		echo "full-smoke: FEHLER — Zeilenenden: der Bootstrap (--lang go) ist NICHT Exit 0." >&2
		printf '%s\n' "$out" >&2
		exit 1
	fi
	# Das Ziel wird mit LF committet: die Emission schreibt CR-frei, und der Bootstrap-Repo
	# selbst konvertiert nichts.
	git -C "$repo" config core.autocrlf false
	git -C "$repo" add -A
	git -C "$repo" "${git_id[@]}" commit -q --no-verify -m "Bootstrap fuer die Zeilenenden-Stufe"
	git clone -q --no-hardlinks -c core.autocrlf=false "$repo" "$kf"
	git clone -q --no-hardlinks -c core.autocrlf=true "$repo" "$kc"
	printf 'Bezug: ADR-0067\n' >"$w/msg-mit"
	printf 'Betreff ohne Kennung\n' >"$w/msg-ohne"

	# VORBEDINGUNG: der gesetzte Wert gilt im Klon, die fuenf Verzeichnisse tragen Dateien, und
	# der autocrlf-Klon traegt CR an einer Datei, die die Emission nicht deckt (Wurzel-Makefile).
	# Das Wurzel-Makefile traegt im autocrlf-Klon CR: der Klon bekommt CR, und "kein CR" in
	# den fuenf Verzeichnissen ist damit eine Aussage ueber die Emission.
	if [ "$(git -C "$kc" config --get core.autocrlf)" != "true" ] || [ "$(git -C "$kf" config --get core.autocrlf)" != "false" ]; then
		echo "full-smoke: FEHLER — Zeilenenden: core.autocrlf steht im Klon nicht wie gesetzt (autocrlf-Klon: $(git -C "$kc" config --get core.autocrlf), Kontrolle: $(git -C "$kf" config --get core.autocrlf))." >&2
		exit 1
	fi
	for d in "${ZEILENENDEN_VERZEICHNISSE[@]}"; do
		n="$(find "$kc/$d" -type f 2>/dev/null | wc -l)"
		if [ "$n" -eq 0 ]; then
			echo "full-smoke: FEHLER — Zeilenenden: $d traegt im Klon keine Datei — die Stufe misst dort nichts." >&2
			exit 1
		fi
	done
	wurzel="$(grep -c $'\r' "$kc/Makefile" || true)"
	if [ "$wurzel" -eq 0 ]; then
		echo "full-smoke: FEHLER — Zeilenenden: das Wurzel-Makefile traegt im autocrlf-Klon kein CR — der Klon bekommt nie CR, und ein Klon ohne CR in den fuenf Verzeichnissen sagt nichts ueber die Emission." >&2
		exit 1
	fi

	# (a) DIE KONTROLLE: kein CR in keinem Verzeichnis, und die drei Konsumenten laufen. Faellt sie,
	# liegt der Fehler im Fixture, nicht im Pruefgegenstand.
	alle="$(zeilenenden_cr_dateien "$kf")"
	if [ -n "$alle" ]; then
		echo "full-smoke: FEHLER — Zeilenenden: der Kontrollklon (core.autocrlf=false) traegt CR in:" >&2
		printf '%s\n' "$alle" >&2
		exit 1
	fi
	zeilenenden_konsumenten "$kf" "Kontrolle core.autocrlf=false" "$w" || exit 1

	# (b) DER AUTOCRLF-KLON: jede Datei mit CR wird genannt und die drei Konsumenten laufen; das
	# Rot sammelt beide Befunde, statt nach dem ersten zu enden.
	alle="$(zeilenenden_cr_dateien "$kc")"
	for d in "${ZEILENENDEN_VERZEICHNISSE[@]}"; do
		liste="$(awk -v p="$d/" 'index($0, p) == 1' <<<"$alle")"
		if [ -n "$liste" ]; then
			echo "full-smoke: FEHLER — Zeilenenden: der Klon mit core.autocrlf=true traegt CR in $d ($(wc -l <<<"$liste") Datei(en)); die Zeile '* text=auto eol=lf' fehlt dort oder traegt eol=crlf. Erste Dateien:" >&2
			sed -n '1,10p' <<<"$liste" | sed 's/^/full-smoke:   /' >&2
			rot=1
		fi
	done
	zeilenenden_konsumenten "$kc" "autocrlf-Klon core.autocrlf=true" "$w" || rot=1
	if [ "$rot" -ne 0 ]; then
		exit 1
	fi

	# (d) DIE RESTMENGE wird ausgegeben, nicht verschwiegen.
	rest="$(printf '%s\n' "$alle" | sed '/^$/d')"
	n="$(sed '/^$/d' <<<"$rest" | wc -l)"
	echo "full-smoke: Zeilenenden: in den fuenf Verzeichnissen ($(printf '%s ' "${ZEILENENDEN_VERZEICHNISSE[@]}")) kein CR im autocrlf-Klon, Kontrollklon (core.autocrlf=false) ebenso; Restmenge ausserhalb: $n Datei(en) mit CR (nicht zugesagt), je oberstem Pfad-Segment:"
	if [ "$n" -gt 0 ]; then
		cut -d/ -f1 <<<"$rest" | sort | uniq -c | sed 's/^ *//; s/^/full-smoke:   /'
	fi
}

echo "full-smoke: Zeilenenden — ein Klon mit core.autocrlf=true traegt in den Verzeichnissen der Emission kein CR (Skripte, Fragmente, Hooks, Pruefsummen), gemessen an zwei echten Klonen mit ausdruecklich gesetztem Kontrollklon ..."
	e2e_abdeckung "LH-FA-01 LH-FA-06" "Ein Klon mit core.autocrlf=true traegt in den Verzeichnissen der Emission kein CR: der git-eigene Traeger laeuft ueber seine Shebang-Zeile, die Byte-Pruefung des vendored Baums endet mit OK, der Command-Guard blockt das letzte Wort seiner Wortliste; die Kontrolle mit core.autocrlf=false traegt keines" "zeilenenden_im_klon"
zeilenenden_im_klon

# Der Ordner harness/sensors/ entsteht im Ziel (LH-FA-01, ADR-0054 Festlegung 1): die README
# des Ziels nennt harness/sensors/<target>.md, der Bootstrap legt den Ort an. Gemessen wird
# der Lauf, nicht der Ordner danach: .gitkeep liegt nach dem Bootstrap in git (git add ohne
# -f nimmt sie an, ist sie ignoriert, endet der Aufruf rot), und ein zweiter Lauf geht gegen
# eine vom Adopter belegte Datei an diesem Pfad; sie muss danach unveraendert stehen (diese
# Stufe von full-smoke). Nicht gemessen: dass der Ordner im Ziel bestehen bleibt — kein
# Waechter haelt seine Existenz (internal/emit/templates.go).
sensors_ordner_im_ziel() {
	local w="" repo="" out="" traeger="harness/sensors/.gitkeep"
	w="$(mktemp -d -p "$tmprepo_kf")"
	chmod 755 "$w"
	repo="$w/ziel"
	git init -q "$repo"
	if ! out="$( "$tmpbin/ai-harness-init" --lang go --name sensors-ordner "$repo" 2>&1 )"; then
		echo "full-smoke: FEHLER — Sensors-Ordner: der Bootstrap (--lang go) ist NICHT Exit 0." >&2
		printf '%s\n' "$out" >&2
		exit 1
	fi
	if [ ! -f "$repo/$traeger" ]; then
		echo "full-smoke: FEHLER — Sensors-Ordner: $traeger entsteht im Ziel NICHT — der Verweis harness/sensors/<target>.md der README des Ziels zeigt auf keinen Ort." >&2
		exit 1
	fi
	git -C "$repo" add -- "$traeger"
	if ! git -C "$repo" ls-files --error-unmatch -- "$traeger" >/dev/null 2>&1; then
		echo "full-smoke: FEHLER — Sensors-Ordner: $traeger steht nach dem Bootstrap NICHT in git ls-files (ignoriert?)." >&2
		exit 1
	fi
	printf 'adopter-eigen\n' >"$repo/$traeger"
	if ! out="$( "$tmpbin/ai-harness-init" --lang go --name sensors-ordner "$repo" 2>&1 )"; then
		echo "full-smoke: FEHLER — Sensors-Ordner: der zweite Bootstrap-Lauf ist NICHT Exit 0." >&2
		printf '%s\n' "$out" >&2
		exit 1
	fi
	if [ "$(cat "$repo/$traeger")" != "adopter-eigen" ]; then
		echo "full-smoke: FEHLER — Sensors-Ordner: der zweite Lauf ueberschrieb die vom Adopter belegte Datei $traeger (skip-if-present verletzt)." >&2
		exit 1
	fi
	echo "full-smoke: Sensors-Ordner: $traeger entsteht im Ziel, steht in git ls-files, und eine vom Adopter belegte Datei bleibt im zweiten Lauf unberuehrt; nicht gemessen: der Bestand des Ordners nach dem Bootstrap."
}

echo "full-smoke: Sensors-Ordner — harness/sensors/ entsteht im frischen Ziel, ein belegter Pfad bleibt im zweiten Lauf ..."
	e2e_abdeckung "LH-FA-01" "Der Bootstrap legt den Ordner harness/sensors/ an (.gitkeep in git ls-files) und laesst eine vom Adopter belegte Datei dort im zweiten Lauf unberuehrt; NICHT gemessen: dass der Ordner im Ziel bestehen bleibt, und ein Inhalt jenseits des Traegers" "sensors_ordner_im_ziel"
sensors_ordner_im_ziel

# repo.mk ist der Ort der Make-Targets des Ziel-Repos (ADR-0080 Fitness 1 und 2), gemessen an
# einem sprachlosen Ziel: ohne repo.mk laeuft `make gates` gruen, und der naechste Lauf legt den
# Startinhalt byte-gleich neu an; eine belegte repo.mk mit Target `eigen` und einem Gate ueber
# `GATE_CHECKS +=` ist nach dem Re-Lauf byte-gleich (cmp), `make eigen` laeuft, und das Gate
# laeuft in `make gates` mit. Nicht gemessen: ob das Gate VOR dem Gate-Nachweis laeuft (die
# Ordnungskante haelt TestMakefile_HasOrderEdge), eine Vorgabe ueber `=` gegen ein `?=` der
# Fragmente, und ein Ziel mit Sprache.
repo_mk_im_ziel() {
	local w="" repo="" out="" rc=0
	w="$(mktemp -d -p "$tmprepo_kf")"
	chmod 755 "$w"
	repo="$w/ziel"
	git init -q "$repo"
	if ! out="$( "$tmpbin/ai-harness-init" --name repo-mk "$repo" 2>&1 )"; then
		echo "full-smoke: FEHLER — repo.mk: der Bootstrap (sprachlos) ist NICHT Exit 0." >&2
		printf '%s\n' "$out" >&2
		exit 1
	fi
	if [ ! -f "$repo/repo.mk" ]; then
		echo "full-smoke: FEHLER — repo.mk: der Bootstrap legt repo.mk an freiem Pfad NICHT an (ADR-0080 Festlegung 2)." >&2
		exit 1
	fi
	cp "$repo/repo.mk" "$w/start.mk"

	rm "$repo/repo.mk"
	out="$( DCHECK_CARRIER="$dcheck_carrier" make -j -C "$repo" gates 2>&1 )" || rc=$?
	if [ "$rc" -ne 0 ]; then
		printf '%s\n' "$out" >&2
		echo "full-smoke: FEHLER — repo.mk: ohne repo.mk ist make gates im Ziel NICHT Exit 0 — der Aggregator bindet sie nicht optional ein (ADR-0080 Festlegung 3). rc=$rc" >&2
		einordnen "make -j gates im Ziel ohne repo.mk" "$out"
		exit 1
	fi
	if ! out="$( "$tmpbin/ai-harness-init" --name repo-mk "$repo" 2>&1 )"; then
		echo "full-smoke: FEHLER — repo.mk: der zweite Bootstrap-Lauf ist NICHT Exit 0." >&2
		printf '%s\n' "$out" >&2
		exit 1
	fi
	if ! cmp -s "$w/start.mk" "$repo/repo.mk"; then
		echo "full-smoke: FEHLER — repo.mk: nach dem Loeschen legt der naechste Lauf den Startinhalt NICHT byte-gleich neu an (ADR-0080 Festlegung 3)." >&2
		exit 1
	fi

	printf '%s\n' \
		'eigen:' \
		'	@echo "repo-mk: eigen laeuft"' \
		'eigen-gate:' \
		'	@echo "repo-mk: eigen-gate laeuft"' \
		'GATE_CHECKS += eigen-gate' >"$repo/repo.mk"
	cp "$repo/repo.mk" "$w/eigen.mk"
	# Jedes Target in repo.mk braucht seine Zeile in harness/README.md (Modul targets der
	# emittierten .d-check.yml); ohne sie faerbt docs-check das make gates unten rot. Der
	# Backtick steht als Variable: woertlich liest shellcheck ihn als Kommando-Substitution.
	local bt='`'
	psed_i -e "s/^| ${bt}make gates${bt} |/| ${bt}make eigen-gate${bt} | Probe-Gate aus repo.mk | — |\\
| ${bt}make gates${bt} |/" -e "s/^| ${bt}make <mover>${bt} |/| ${bt}make eigen${bt} | Probe-Ziel aus repo.mk | kein Gate |\\
| ${bt}make <mover>${bt} |/" "$repo/harness/README.md"
	if ! out="$( "$tmpbin/ai-harness-init" --name repo-mk "$repo" 2>&1 )"; then
		echo "full-smoke: FEHLER — repo.mk: der dritte Bootstrap-Lauf ist NICHT Exit 0." >&2
		printf '%s\n' "$out" >&2
		exit 1
	fi
	if ! cmp -s "$w/eigen.mk" "$repo/repo.mk"; then
		echo "full-smoke: FEHLER — repo.mk: der Re-Lauf ueberschrieb die belegte repo.mk (skip-if-present verletzt, ADR-0080 Festlegung 2)." >&2
		exit 1
	fi
	rc=0
	out="$( make -C "$repo" eigen 2>&1 )" || rc=$?
	if [ "$rc" -ne 0 ] || ! grep -qF -- 'repo-mk: eigen laeuft' <<<"$out"; then
		printf '%s\n' "$out" >&2
		echo "full-smoke: FEHLER — repo.mk: make eigen laeuft im Ziel NICHT — der Aggregator liest repo.mk nicht ein (ADR-0080 Festlegung 3). rc=$rc" >&2
		einordnen "make eigen im Ziel mit belegter repo.mk" "$out"
		exit 1
	fi
	rc=0
	out="$( DCHECK_CARRIER="$dcheck_carrier" make -j -C "$repo" gates 2>&1 )" || rc=$?
	if [ "$rc" -ne 0 ] || ! grep -qF -- 'repo-mk: eigen-gate laeuft' <<<"$out"; then
		printf '%s\n' "$out" >&2
		echo "full-smoke: FEHLER — repo.mk: das Gate aus repo.mk (GATE_CHECKS += eigen-gate) laeuft in make gates NICHT mit, oder make gates ist nicht Exit 0. rc=$rc" >&2
		einordnen "make -j gates im Ziel mit belegter repo.mk" "$out"
		exit 1
	fi
	echo "full-smoke: repo.mk: ohne die Datei ist make gates gruen und der Re-Lauf legt den Startinhalt neu an; eine belegte repo.mk bleibt byte-gleich, make eigen laeuft, ihr Gate laeuft in make gates mit."
}

echo "full-smoke: repo.mk — Ort der Repo-Targets im sprachlosen Ziel, belegt und geloescht ..."
	e2e_abdeckung "LH-FA-01 LH-QA-01" "Ein sprachloses Ziel fuehrt seine Targets in repo.mk: ohne die Datei ist make gates gruen und der Re-Lauf legt den Startinhalt neu an; eine belegte repo.mk bleibt byte-gleich, make eigen laeuft, ein Gate ueber GATE_CHECKS += laeuft in make gates mit; NICHT gemessen: die Reihenfolge vor dem Gate-Nachweis, eine Vorgabe ueber = gegen ein ?= der Fragmente, ein Ziel mit Sprache" "repo_mk_im_ziel"
repo_mk_im_ziel

# doppelzeile_setzen <dir> — legt in harness/README.md vor die Zeile `make gates` eine Zeile fuer
# das erste Target, das der Werkzeug-Teil harness/mk/ai-harness-init.md fuehrt (dz_target);
# das Original liegt als harness/README.md.dz-orig daneben.
doppelzeile_setzen() {
	local dir="$1" bt='`'
	dz_target="$(sed -n "s/^| \\[*${bt}make \\([a-z][a-z0-9-]*\\)${bt}.*/\\1/p" "$dir/harness/mk/ai-harness-init.md" | head -n 1)"
	if [ -z "$dz_target" ]; then
		echo "full-smoke: FEHLER — Doppelzeile: der Werkzeug-Teil harness/mk/ai-harness-init.md fuehrt keine Zeile | ${bt}make X${bt} |." >&2
		exit 1
	fi
	cp "$dir/harness/README.md" "$dir/harness/README.md.dz-orig"
	psed_i -e "s/^| ${bt}make gates${bt} |/| ${bt}make ${dz_target}${bt} | Doppelzeile | — |\\
| ${bt}make gates${bt} |/" "$dir/harness/README.md"
	if cmp -s "$dir/harness/README.md" "$dir/harness/README.md.dz-orig"; then
		echo "full-smoke: FEHLER — Doppelzeile: harness/README.md traegt keine Zeile | ${bt}make gates${bt} |." >&2
		exit 1
	fi
}
# Das Modul targets im frisch emittierten --lang go-Ziel (LH-QA-01): die emittierte .d-check.yml
# haelt jedes Make-Target gegen eine Tabellenzeile im Gate-Index aus zwei Teilen —
# harness/README.md (Repo) und harness/mk/ai-harness-init.md (Werkzeug, je Lauf neu geschrieben).
# Gemessen werden (a) der Werkzeug-Teil liegt, harness/README.md verlinkt ihn, und docs-check ist
# gruen; (b) ein Target in repo.mk ohne Zeile meldet gate-undocumented, Gegenprobe: ohne den
# Glob "*.mk" in makefiles: (also ohne repo.mk) bleibt dasselbe Target gruen; (c) eine Zeile ohne
# Target in harness/README.md meldet gate-phantom, Gegenprobe: ohne das Modul bleibt sie gruen;
# (d) eine Zeile in harness/README.md fuer ein Target des Werkzeug-Teils meldet gate-declared-twice,
# Gegenprobe: ohne authority-disjoint bleibt sie gruen.
# GRENZE: gemessen ist ein --lang go-Ziel ohne --arch; ein Ziel mit eigener .d-check.yml
# (skip-if-present; misst disjunktheit_im_v02x_ziel fuer eine Form) und der Nachzug durch add-lang sind hier
# nicht gemessen.
targets_im_ziel() {
	local dir meldung
	dir="$(mktemp -d -p "$tmprepo_kf")"
	chmod 755 "$dir"
	git init -q "$dir"
	"$tmpbin/ai-harness-init" --lang go --name targets "$dir" >/dev/null
	if [ ! -s "$dir/harness/mk/ai-harness-init.md" ] || ! grep -qF -- '](mk/ai-harness-init.md)' "$dir/harness/README.md" \
		|| ! grep -qE '^modules: .*targets' "$dir/.d-check.yml"; then
		echo "full-smoke: FEHLER — targets: Werkzeug-Teil harness/mk/ai-harness-init.md fehlt, harness/README.md verlinkt ihn nicht, oder die .d-check.yml fuehrt das Modul targets nicht." >&2
		exit 1
	fi
	kf_docs_check "$dir" einordnen
	if [ "$kf_rc" -ne 0 ] || ! grep -qF -- ', 0 Befund(e)' <<<"$kf_out"; then
		echo "full-smoke: FEHLER — gruener Start von targets: docs-check des frischen --lang go-Ziels meldet nicht '0 Befund(e)' (Exit $kf_rc)." >&2
		printf '%s\n' "$kf_out" >&2
		exit 1
	fi
	echo "full-smoke: gruener Start von targets: docs-check im frischen --lang go-Ziel '0 Befund(e)'."

	cp "$dir/repo.mk" "$dir/repo.mk.tg-orig"
	printf 'eigen-probe:\n\t@true\n' >>"$dir/repo.mk"
	kf_docs_check "$dir"
	meldung='eigen-probe[[:space:]]+gate-undocumented'
	if [ "$kf_rc" -eq 0 ] || ! grep -qE -- "^repo\.mk:[0-9]+[[:space:]]+$meldung" <<<"$kf_out"; then
		echo "full-smoke: FEHLER — targets-Gegenbeispiel (undocumented): ein Target in repo.mk ohne Zeile in harness/README.md meldet nicht [$meldung] (Exit $kf_rc, AGENTS.md §3.6). Ausgabe:" >&2
		printf '%s\n' "$kf_out" >&2
		exit 1
	fi
	echo "full-smoke: targets-Gegenbeispiel (undocumented) belegt (faerbt docs-check im Ziel rot):"
	grep -E -- "$meldung" <<<"$kf_out" | sed -n '1s/^/full-smoke:   /p'
	cp "$dir/.d-check.yml" "$dir/.d-check.yml.tg-bak"
	psed_i -e 's/^\(  makefiles: \[.*\), "\*\.mk"\]$/\1, d-check.mk]/' "$dir/.d-check.yml"
	if cmp -s "$dir/.d-check.yml" "$dir/.d-check.yml.tg-bak"; then
		mv "$dir/.d-check.yml.tg-bak" "$dir/.d-check.yml"
		echo "full-smoke: FEHLER — targets-Gegenprobe (undocumented): die Schwaechung nimmt den Glob \"*.mk\" nicht aus makefiles:." >&2
		exit 1
	fi
	kf_docs_check "$dir" einordnen
	mv "$dir/.d-check.yml.tg-bak" "$dir/.d-check.yml"
	if [ "$kf_rc" -ne 0 ] || ! grep -qF -- ', 0 Befund(e)' <<<"$kf_out"; then
		echo "full-smoke: FEHLER — targets-Gegenprobe (undocumented): ohne repo.mk in makefiles: bleibt das Target nicht gruen — der Fall belegt nicht, dass ERST repo.mk in makefiles: es findet (AGENTS.md §3.6)." >&2
		printf '%s\n' "$kf_out" >&2
		exit 1
	fi
	echo "full-smoke: targets-Gegenprobe (undocumented) belegt (ohne repo.mk in makefiles: bleibt dasselbe Target gruen, danach zurueckgenommen)."
	mv "$dir/repo.mk.tg-orig" "$dir/repo.mk"

	# Grenze aus dem Kopf von repo.mk und der .d-check.yml: eine per include eingebundene .mk im
	# Unterverzeichnis laeuft mit make und bleibt ungeprueft; dieselbe Datei an der Wurzel liest
	# der Glob "*.mk". Beide Seiten gemessen, damit die benannte Grenze nicht still veraltet.
	cp "$dir/repo.mk" "$dir/repo.mk.tg-orig"
	mkdir "$dir/mk"
	printf 'sub-probe:\n\t@true\n' >"$dir/mk/sub.mk"
	printf 'include mk/sub.mk\n' >>"$dir/repo.mk"
	if ! make -s -C "$dir" sub-probe >/dev/null 2>&1; then
		echo "full-smoke: FEHLER — targets-Grenze: das aus repo.mk eingebundene Target sub-probe laeuft nicht mit make." >&2
		exit 1
	fi
	kf_docs_check "$dir" einordnen
	if [ "$kf_rc" -ne 0 ] || ! grep -qF -- ', 0 Befund(e)' <<<"$kf_out"; then
		echo "full-smoke: FEHLER — targets-Grenze: eine eingebundene mk/sub.mk meldet etwas (Exit $kf_rc) — die benannte Grenze (Unterverzeichnis ungeprueft) stimmt nicht mehr; Kopf von repo.mk, .d-check.yml und Handbuch nachziehen." >&2
		printf '%s\n' "$kf_out" >&2
		exit 1
	fi
	mv "$dir/mk/sub.mk" "$dir/sub.mk"
	rmdir "$dir/mk"
	psed_i -e 's|^include mk/sub\.mk$|include sub.mk|' "$dir/repo.mk"
	kf_docs_check "$dir"
	meldung='sub-probe[[:space:]]+gate-undocumented'
	if [ "$kf_rc" -eq 0 ] || ! grep -qE -- "^sub\.mk:[0-9]+[[:space:]]+$meldung" <<<"$kf_out"; then
		echo "full-smoke: FEHLER — targets-Grenze: dieselbe Datei an der Wurzel meldet nicht [$meldung] (Exit $kf_rc). Ausgabe:" >&2
		printf '%s\n' "$kf_out" >&2
		exit 1
	fi
	echo "full-smoke: targets-Grenze belegt (mk/sub.mk eingebunden: 0 Befund(e); an der Wurzel rot):"
	grep -E -- "$meldung" <<<"$kf_out" | sed -n '1s/^/full-smoke:   /p'
	rm "$dir/sub.mk"
	mv "$dir/repo.mk.tg-orig" "$dir/repo.mk"

	cp "$dir/harness/README.md" "$dir/harness/README.md.tg-orig"
	# Der Backtick steht als Variable: woertlich liest shellcheck ihn als Kommando-Substitution.
	local bt='`'
	psed_i -e "s/^| ${bt}make gates${bt} |/| ${bt}make phantom-probe${bt} | Probe | — |\\
| ${bt}make gates${bt} |/" "$dir/harness/README.md"
	kf_docs_check "$dir"
	meldung='phantom-probe[[:space:]]+gate-phantom'
	if [ "$kf_rc" -eq 0 ] || ! grep -qE -- "^harness/README\.md:[0-9]+[[:space:]]+$meldung" <<<"$kf_out"; then
		echo "full-smoke: FEHLER — targets-Gegenbeispiel (phantom): eine Zeile ohne Target in harness/README.md meldet nicht [$meldung] (Exit $kf_rc, AGENTS.md §3.6). Ausgabe:" >&2
		printf '%s\n' "$kf_out" >&2
		exit 1
	fi
	echo "full-smoke: targets-Gegenbeispiel (phantom) belegt (faerbt docs-check im Ziel rot):"
	grep -E -- "$meldung" <<<"$kf_out" | sed -n '1s/^/full-smoke:   /p'
	cp "$dir/.d-check.yml" "$dir/.d-check.yml.tg-bak"
	psed_i -e 's/^\(modules: .*\), targets\(.*\)$/\1\2/' "$dir/.d-check.yml"
	kf_docs_check "$dir" einordnen
	mv "$dir/.d-check.yml.tg-bak" "$dir/.d-check.yml"
	if [ "$kf_rc" -ne 0 ] || ! grep -qF -- ', 0 Befund(e)' <<<"$kf_out"; then
		echo "full-smoke: FEHLER — targets-Gegenprobe (phantom): ohne das Modul targets bleibt dieselbe Zeile nicht gruen (AGENTS.md §3.6)." >&2
		printf '%s\n' "$kf_out" >&2
		exit 1
	fi
	echo "full-smoke: targets-Gegenprobe (phantom) belegt (ohne das Modul bleibt dieselbe Zeile gruen, danach zurueckgenommen)."
	mv "$dir/harness/README.md.tg-orig" "$dir/harness/README.md"
	kf_docs_check "$dir" einordnen
	if [ "$kf_rc" -ne 0 ] || ! grep -qF -- ', 0 Befund(e)' <<<"$kf_out"; then
		echo "full-smoke: FEHLER — targets: nach dem Zuruecknehmen ist docs-check im Ziel nicht wieder '0 Befund(e)' (Exit $kf_rc)." >&2
		printf '%s\n' "$kf_out" >&2
		exit 1
	fi

	# (d) Disjunktheit: eine Zeile in harness/README.md fuer ein Target, das der Werkzeug-Teil
	# schon fuehrt, meldet gate-declared-twice; Gegenprobe: ohne authority-disjoint bleibt sie gruen.
	doppelzeile_setzen "$dir"
	kf_docs_check "$dir"
	meldung="${dz_target}[[:space:]]+gate-declared-twice"
	if [ "$kf_rc" -eq 0 ] || ! grep -qE -- "$meldung" <<<"$kf_out"; then
		echo "full-smoke: FEHLER — targets-Gegenbeispiel (Doppelzeile): make $dz_target in harness/README.md und im Werkzeug-Teil meldet nicht [$meldung] (Exit $kf_rc, ADR-0082 §Fitness Function). Ausgabe:" >&2
		printf '%s\n' "$kf_out" >&2
		exit 1
	fi
	echo "full-smoke: targets-Gegenbeispiel (Doppelzeile) belegt (faerbt docs-check im Ziel rot):"
	grep -E -- "$meldung" <<<"$kf_out" | sed -n '1s/^/full-smoke:   /p'
	cp "$dir/.d-check.yml" "$dir/.d-check.yml.tg-bak"
	psed_i -e '/^  authority-disjoint: true$/d' "$dir/.d-check.yml"
	if cmp -s "$dir/.d-check.yml" "$dir/.d-check.yml.tg-bak"; then
		mv "$dir/.d-check.yml.tg-bak" "$dir/.d-check.yml"
		echo "full-smoke: FEHLER — targets-Gegenprobe (Doppelzeile): die emittierte .d-check.yml traegt keine Zeile 'authority-disjoint: true'." >&2
		exit 1
	fi
	kf_docs_check "$dir" einordnen
	mv "$dir/.d-check.yml.tg-bak" "$dir/.d-check.yml"
	if [ "$kf_rc" -ne 0 ] || ! grep -qF -- ', 0 Befund(e)' <<<"$kf_out"; then
		echo "full-smoke: FEHLER — targets-Gegenprobe (Doppelzeile): ohne authority-disjoint bleibt die Doppelzeile nicht gruen — der Fall belegt nicht, dass ERST der Schalter sie meldet (AGENTS.md §3.6)." >&2
		printf '%s\n' "$kf_out" >&2
		exit 1
	fi
	echo "full-smoke: targets-Gegenprobe (Doppelzeile) belegt (ohne den Schalter bleibt dieselbe Zeile gruen, danach zurueckgenommen)."
	mv "$dir/harness/README.md.dz-orig" "$dir/harness/README.md"
}

echo "full-smoke: Modul targets im frischen --lang go-Ziel — gruener Start, je Richtung ein Gegenbeispiel mit Gegenprobe ..."
	e2e_abdeckung "LH-QA-01" "Die emittierte Doku-Gate-Konfiguration haelt jedes Make-Target gegen eine Zeile im Gate-Index aus harness/README.md und dem Werkzeug-Teil harness/mk/ai-harness-init.md: gruener Start am frischen --lang go-Ziel, ein Target in repo.mk ohne Zeile meldet gate-undocumented, eine Zeile ohne Target gate-phantom, eine Zeile fuer ein Target des Werkzeug-Teils auch in harness/README.md gate-declared-twice, je mit Gegenprobe; als Grenze gemessen: eine aus repo.mk eingebundene .mk im Unterverzeichnis bleibt ungeprueft, an der Wurzel meldet sie gate-undocumented; NICHT gemessen: ein Ziel mit eigener .d-check.yml (skip-if-present), cpp und --arch, der Nachzug durch add-lang" "targets_im_ziel"
targets_im_ziel

# Ein Ziel in der Form vor dem Modul targets (v0.2.x: targets nicht in modules) mit gesetztem
# Schalter authority-disjoint (ADR-0082 §Fitness Function, Zeile 2): (a) die vorab gelegte
# .d-check.yml bleibt beim Bootstrap byte-gleich (skip-if-present); (b) dieselbe Doppelzeile wie
# in targets_im_ziel bleibt gruen — der Schalter allein prueft nichts, ohne targets in modules
# steht die Bedingung der Grenz-Zeile nicht; Gegenprobe: targets in modules eingetragen meldet
# gate-declared-twice. GRENZE: gemessen ist diese eine Form; die Formen, die den Wortlaut der
# Bedingung erfuellen und abweichen (zweites YAML-Dokument, ein Rezept mit --disable/--enable
# targets), misst die Stufe nicht.
disjunktheit_im_v02x_ziel() {
	local vorlage dir
	vorlage="$(mktemp -d -p "$tmprepo_kf")"
	git init -q "$vorlage"
	"$tmpbin/ai-harness-init" --lang go --name disjunkt "$vorlage" >/dev/null
	dir="$(mktemp -d -p "$tmprepo_kf")"
	chmod 755 "$dir"
	git init -q "$dir"
	sed -e 's/^\(modules: .*\), targets\(.*\)$/\1\2/' "$vorlage/.d-check.yml" >"$dir/.d-check.yml"
	if grep -qE '^modules: .*targets' "$dir/.d-check.yml" || ! grep -qx '  authority-disjoint: true' "$dir/.d-check.yml"; then
		echo "full-smoke: FEHLER — v0.2.x-Ziel: die vorab gelegte .d-check.yml fuehrt targets noch in modules oder den Schalter nicht." >&2
		exit 1
	fi
	cp "$dir/.d-check.yml" "$dir/.d-check.yml.v02x"
	"$tmpbin/ai-harness-init" --lang go --name disjunkt "$dir" >/dev/null
	if ! cmp -s "$dir/.d-check.yml" "$dir/.d-check.yml.v02x"; then
		echo "full-smoke: FEHLER — v0.2.x-Ziel: der Bootstrap hat die vorab gelegte .d-check.yml veraendert (skip-if-present)." >&2
		diff "$dir/.d-check.yml.v02x" "$dir/.d-check.yml" >&2 || true
		exit 1
	fi
	rm "$dir/.d-check.yml.v02x"
	doppelzeile_setzen "$dir"
	kf_docs_check "$dir" einordnen
	if [ "$kf_rc" -ne 0 ] || ! grep -qF -- ', 0 Befund(e)' <<<"$kf_out"; then
		echo "full-smoke: FEHLER — v0.2.x-Ziel: mit Schalter, ohne targets in modules ist die Doppelzeile make $dz_target nicht gruen (Exit $kf_rc) — der Satz der Grenz-Zeile ist neu zu fassen (ADR-0082, Rueckfuehrung (b))." >&2
		printf '%s\n' "$kf_out" >&2
		exit 1
	fi
	echo "full-smoke: v0.2.x-Ziel: .d-check.yml byte-gleich, Doppelzeile make $dz_target mit Schalter ohne targets in modules '0 Befund(e)'."
	psed_i -e 's/^\(modules: \[.*\)\]$/\1, targets]/' "$dir/.d-check.yml"
	kf_docs_check "$dir"
	if [ "$kf_rc" -eq 0 ] || ! grep -qE -- "${dz_target}[[:space:]]+gate-declared-twice" <<<"$kf_out"; then
		echo "full-smoke: FEHLER — v0.2.x-Gegenprobe: mit targets in modules meldet die Doppelzeile nicht gate-declared-twice (Exit $kf_rc) — die Stufe misst nicht die Bedingung. Ausgabe:" >&2
		printf '%s\n' "$kf_out" >&2
		exit 1
	fi
	echo "full-smoke: v0.2.x-Gegenprobe belegt (targets in modules eingetragen faerbt dieselbe Doppelzeile rot)."
}

echo "full-smoke: Ziel in v0.2.x-Form mit Schalter authority-disjoint — skip-if-present, Doppelzeile gruen, Gegenprobe ..."
	e2e_abdeckung "LH-QA-01" "Ein Ziel mit vorab gelegter .d-check.yml in der Form vor dem Modul targets (targets nicht in modules) und gesetztem authority-disjoint: die Datei bleibt beim Bootstrap byte-gleich, eine Zeile fuer ein Target des Werkzeug-Teils auch in harness/README.md bleibt gruen, mit targets in modules meldet sie gate-declared-twice; NICHT gemessen: Formen, die den Wortlaut der Bedingung erfuellen und abweichen (zweites YAML-Dokument, ein Rezept mit --disable oder --enable targets), cpp und --arch" "disjunktheit_im_v02x_ziel"
disjunktheit_im_v02x_ziel

# werkzeug_meldung_im_ziel <dir> — der Lauf nennt auf stdout jedes Target, das der neu
# geschriebene Werkzeug-Teil harness/mk/ai-harness-init.md gegenueber dem liegenden neu fuehrt;
# das Doku-Gate meldet ein solches Target nicht (Kurs v6.16.0, modul-13-quality-gates.md
# §Hard Rule). Gemessen an einem frischen sprachlosen Ziel: (a) der Erstlauf nennt die Zahlen
# und kein Einzel-Target; (b) add-lang go apps/api nennt je Gate des neuen Fragments eine Zeile
# mit der Marke NEUES GATE; (c) ein Re-Lauf des Bootstrap ueber einer belegten harness/mk/probe.mk
# nennt ihr Target ohne GATE_CHECKS als neues Target (kein Gate) und kein Gate; (d) docs-check
# bleibt danach bei '0 Befund(e)'; (e) ein Re-Lauf ohne Aenderung nennt nichts.
# GRENZE: die Gate-Eigenschaft ist die Klassifikation des Index (GATE_CHECKS und gates), nicht ein
# Lauf von make gates — make gates faehrt diese Stufe nicht; ein entfallenes Target nennt der Lauf
# nicht; cpp und --arch sind hier nicht gemessen.
werkzeug_meldung_im_ziel() {
	local dir="$1" aus fehlt n
	aus="$( "$tmpbin/ai-harness-init" --name meldung "$dir" )"
	if ! grep -qF -- 'harness/mk/ai-harness-init.md angelegt — ' <<<"$aus" || grep -qE -- 'NEUES GATE|neues Target' <<<"$aus"; then
		echo "full-smoke: FEHLER — Werkzeug-Meldung: der Erstlauf nennt nicht die Zahlen-Zeile oder nennt Einzel-Targets. stdout:" >&2
		printf '%s\n' "$aus" >&2
		exit 1
	fi
	echo "full-smoke: Werkzeug-Meldung (Erstlauf) gelesen:"
	grep -F -- 'ai-harness-init.md angelegt' <<<"$aus" | sed 's/^/full-smoke:   /'

	aus="$( cd "$dir" && "$tmpbin/ai-harness-init" add-lang go apps/api )"
	fehlt=""
	for n in lint-apps-api build-apps-api test-apps-api; do
		grep -qF -- ">>> NEUES GATE: make $n — " <<<"$aus" || fehlt="$fehlt $n"
	done
	if [ -n "$fehlt" ] || ! grep -qF -- 'das Doku-Gate meldet sie nicht' <<<"$aus"; then
		echo "full-smoke: FEHLER — Werkzeug-Meldung: add-lang go apps/api nennt die neuen Gates nicht:${fehlt:- (Satz zum Doku-Gate fehlt)}. stdout:" >&2
		printf '%s\n' "$aus" >&2
		exit 1
	fi
	echo "full-smoke: Werkzeug-Meldung (add-lang, neue Gates) gelesen:"
	grep -E -- 'NEUES GATE|Doku-Gate meldet' <<<"$aus" | sed 's/^/full-smoke:   /'

	printf 'probe-werkzeug: ## Probe ohne Gate-Anspruch\n\t@true\n' >"$dir/harness/mk/probe.mk"
	aus="$( "$tmpbin/ai-harness-init" --name meldung "$dir" )"
	if ! grep -qF -- 'neues Target: make probe-werkzeug (kein Gate) — ' <<<"$aus" || grep -qF -- 'NEUES GATE' <<<"$aus"; then
		echo "full-smoke: FEHLER — Werkzeug-Meldung: der Re-Lauf nennt probe-werkzeug nicht als neues Target ohne Gate, oder nennt ein Gate. stdout:" >&2
		printf '%s\n' "$aus" >&2
		exit 1
	fi
	echo "full-smoke: Werkzeug-Meldung (Re-Lauf, neues Werkzeug-Ziel) gelesen:"
	grep -F -- 'neues Target' <<<"$aus" | sed 's/^/full-smoke:   /'

	kf_docs_check "$dir" einordnen
	if [ "$kf_rc" -ne 0 ] || ! grep -qF -- ', 0 Befund(e)' <<<"$kf_out"; then
		echo "full-smoke: FEHLER — Werkzeug-Meldung: docs-check nach den neuen Targets meldet nicht '0 Befund(e)' (Exit $kf_rc)." >&2
		printf '%s\n' "$kf_out" >&2
		exit 1
	fi
	echo "full-smoke: Werkzeug-Meldung: docs-check bleibt bei '0 Befund(e)' — die neuen Targets traegt allein die Meldung des Laufs."

	aus="$( "$tmpbin/ai-harness-init" --name meldung "$dir" )"
	if grep -qE -- 'NEUES GATE|neues Target|angelegt — ' <<<"$aus"; then
		echo "full-smoke: FEHLER — Werkzeug-Meldung: ein Re-Lauf ohne Aenderung nennt ein Target. stdout:" >&2
		printf '%s\n' "$aus" >&2
		exit 1
	fi
	echo "full-smoke: Werkzeug-Meldung: Re-Lauf ohne Aenderung nennt kein Target."
}

echo "full-smoke: Werkzeug-Meldung im frischen sprachlosen Ziel — Erstlauf, add-lang mit neuen Gates, Re-Lauf mit neuem Werkzeug-Ziel ..."
	e2e_abdeckung "LH-QA-01 LH-FA-01" "Bootstrap und add-lang nennen auf stdout jedes Target, das der Werkzeug-Teil harness/mk/ai-harness-init.md neu fuehrt, ein neues Gate mit der Marke NEUES GATE, waehrend docs-check bei 0 Befund(e) bleibt; Erstlauf nur mit Zahlen, Re-Lauf ohne Aenderung ohne Nennung; NICHT gemessen: ob ein als Gate genanntes Target in make gates laeuft, ein entfallenes Target, cpp und --arch" "werkzeug_meldung_im_ziel"
wm_dir="$(mktemp -d -p "$tmprepo_kf")"
chmod 755 "$wm_dir"
git init -q "$wm_dir"
werkzeug_meldung_im_ziel "$wm_dir"

# slice-038 (ADR-0007 Idempotenz-Klassifikation): ein ZWEITER Init-Lauf ist IDEMPOTENT
# (Exit 0 statt Kollisions-Refuse). Konvergente Dateien (tool-Infra) werden kanonisch neu
# geschrieben (heilen Drift); skip-if-present-Dateien (Adopter-Boden) bleiben unberuehrt.
echo "full-smoke: Idempotenz — README + Rollen-Typ driften (skip-if-present) + Makefile + Feldliste driften (konvergent), dann 2. Init-Lauf ..."
	e2e_abdeckung "LH-FA-01 LH-FA-05 LH-FA-10" "Ein zweiter Lauf ueberschreibt Adopter-Inhalt nicht und heilt Doku-Drift" "2. Lauf heilte die Makefile-Drift NICHT"
printf '\n# adopter-gewachsen\n' >> "$tmprepo/README.md"   # skip-if-present: MUSS bleiben
readme_before="$(cat "$tmprepo/README.md")"
# slice-097 (ADR-0022 Festlegung 4, ADR-0007 Festlegung 3): ein Rollen-Typ ist ein Text,
# den der Adopter an sein Repo anpasst — dieselbe Klasse wie die Commands. Ein Re-Lauf,
# der ihn zurueckschriebe, naehme dem Adopter genau die Anpassung, fuer die die Klasse
# gewaehlt ist. Der eingefuegte Satz steht am Ort einer echten Adaption (unter dem
# ANPASSEN-Marker), nicht in einer Nebendatei.
printf '\nDeine Rolle liest zusaetzlich das Betriebshandbuch.\n' >> "$tmprepo/.claude/agents/planner.md"
agent_before="$(cat "$tmprepo/.claude/agents/planner.md")"
printf '\n# drift\n' >> "$tmprepo/Makefile"                # konvergent: MUSS geheilt werden
# Die PRUEFUNG des Commit-Kennungs-Waechters ist konvergent, der TRAEGER daneben
# skip-if-present (ADR-0054 Festlegung 1): die Drift der Pruefung muss dieser Lauf heilen —
# sie ist das Stueck des Paares, das sich mit der Fassung des Werkzeugs aendert.
printf '\n# adopter-drift\n' >> "$tmprepo/tools/harness/commit-msg-traceability.sh"  # konvergent: MUSS geheilt werden
# Die Feldliste ist konvergent wie das Makefile, und das Dokument sagt es selbst („Ein
# erneuter Lauf des Werkzeugs schreibt diese Datei kanonisch neu."). Hier steht der
# Beleg dafuer, dass der Satz im emittierten Text zutrifft.
printf '\n<!-- von Hand geaendert -->\n' >> "$tmprepo/$FELDLISTE_REL"  # konvergent: MUSS geheilt werden
idem_rc=0
( "$tmpbin/ai-harness-init" --lang go --name full-smoke "$tmprepo" ) || idem_rc=$?
if [ "$idem_rc" -ne 0 ]; then
	echo "full-smoke: FEHLER — 2. Init-Lauf ist NICHT Exit 0 (nicht idempotent, slice-038). rc=$idem_rc" >&2
	exit 1
fi
if [ "$(cat "$tmprepo/README.md")" != "$readme_before" ]; then
	echo "full-smoke: FEHLER — 2. Lauf clobberte README.md (skip-if-present verletzt, slice-038)." >&2
	exit 1
fi
if [ "$(cat "$tmprepo/.claude/agents/planner.md")" != "$agent_before" ]; then
	echo "full-smoke: FEHLER — 2. Lauf clobberte .claude/agents/planner.md (skip-if-present verletzt, slice-097)." >&2
	exit 1
fi
if grep -q '# drift' "$tmprepo/Makefile"; then
	echo "full-smoke: FEHLER — 2. Lauf heilte die Makefile-Drift NICHT (konvergent verletzt, slice-038)." >&2
	exit 1
fi
if grep -qF -- '<!-- von Hand geaendert -->' "$tmprepo/$FELDLISTE_REL"; then
	echo "full-smoke: FEHLER — 2. Lauf heilte die Drift in $FELDLISTE_REL NICHT: das Dokument sagt zu, dass ein erneuter Lauf es kanonisch neu schreibt, und dieser Lauf tat es nicht (konvergent verletzt)." >&2
	exit 1
fi
if grep -qF -- '# adopter-drift' "$tmprepo/tools/harness/commit-msg-traceability.sh"; then
	echo "full-smoke: FEHLER — 2. Lauf heilte die Drift der Traeger-Pruefung NICHT (konvergent verletzt): die Pruefung liegt unter der Wurzel tools/harness/* der Tabelle in ADR-0007 Festlegung 3 und wird bei jedem Lauf kanonisch neu geschrieben." >&2
	exit 1
fi

# --- Klasse des Commit-Traegers: der BELEGTE Pfad bleibt und wird gemeldet -------------
#
# DIE DRITTE RICHTUNG der Klasse aus ADR-0054 Festlegung 3, und sie wird hier im
# gebootstrappten Ziel gefahren statt in der Go-Stufe: `internal/emit/commitmsg_test.go` liest
# die Meldung aus dem notice-Kanal eines Enforce-Laufs, hier kommt sie aus einem echten
# Werkzeug-Aufruf heraus.
#
# DER PFAD GEHOERT DEM ADOPTER, nicht der Emission: der Name ist von git fixiert, das
# Verzeichnis das des Repos. Ein Lauf, der ihn konvergent schriebe, naehme einem Ziel, das
# seine Kennungs-Zusage dort schon fuehrt, seinen Traeger lautlos weg — es stuende danach
# schlechter da als vorher. Gepflanzt wird ein eigener Traeger mit einer Marke: er bleibt nur,
# wenn der Lauf ihn nicht anfasst, und gelesen wird der INHALT, nicht ein Exit-Code.
#
# DIE ZWEI ANDEREN RICHTUNGEN DESSELBEN DoD-PUNKTS in diesem Lauf: der FREIE Pfad hat den
# Traeger des Werkzeugs bekommen (die Init-Laeufe in ein leeres Ziel legen ihn an; der
# Abschnitt COMMIT-KENNUNG unten faehrt ihn und prueft dort, dass die liegende Datei an die
# Pruefung delegiert), und die PRUEFUNG daneben bleibt konvergent — ihre Drift heilte der
# zweite Init-Lauf im Idempotenz-Abschnitt oben.
echo "full-smoke: Klasse des Commit-Traegers — belegter Pfad in tmprepo_doc, dann der sprachlose Re-Lauf ..."
	e2e_abdeckung "LH-FA-06" "Ein belegter Pfad behaelt seinen Traeger, und der Lauf nennt ihn" "ADOPTER-EIGENER TRAEGER"
mkdir -p "$tmprepo_doc/.githooks"
# OHNE abschliessenden Zeilenumbruch: verglichen wird gegen `$(cat <datei>)` weiter unten,
# und die Kommando-Substitution nimmt den letzten Umbruch weg — mit ihm waere der Vergleich
# schon vor dem ersten Lauf falsch.
adopter_traeger='#!/usr/bin/env bash
# ADOPTER-EIGENER TRAEGER: dieser Pfad gehoert diesem Repo, nicht dem Werkzeug.
set -euo pipefail
exit 0'
printf '%s\n' "$adopter_traeger" > "$tmprepo_doc/.githooks/commit-msg"
chmod 755 "$tmprepo_doc/.githooks/commit-msg"

# slice-038 KEIN PRUNE: ein sprachloser 2. Init-Lauf am Mono-Repo-Ziel (tmprepo_doc, das per
# add-lang apps/api + apps/web + blocked/go traegt) darf diese Fragmente NICHT pruen — der
# Init emittiert sie nicht, aber loescht sie auch nicht (die H2-Clobber-Falle eine Ebene tiefer).
echo "full-smoke: kein Prune — sprachloser 2. Init-Lauf am Mono-Repo, add-lang-Fragmente muessen ueberleben ..."
	e2e_abdeckung "LH-FA-06 LH-QA-01" "Die Aktivierung greift: ein Commit ohne Kennung faellt, einer mit geht durch, ebenso einer mit benanntem Slice; gemessen ist EIN benannter Slice im Ziel, NICHT gemessen: andere Namens-Formen, das akzeptierte Negativ (slice-based im Fliesstext) und Welle-Kennungen" "sprachloser Re-Lauf ueberschrieb den liegenden Commit-Traeger"
prune_rc=0
prune_out="$( "$tmpbin/ai-harness-init" --name full-smoke-doc "$tmprepo_doc" 2>&1 )" || prune_rc=$?
printf '%s\n' "$prune_out"
if [ "$prune_rc" -ne 0 ]; then
	echo "full-smoke: FEHLER — sprachloser 2. Init-Lauf ist NICHT Exit 0 (nicht idempotent, slice-038). rc=$prune_rc" >&2
	exit 1
fi
for frag in harness/mk/apps-api.mk harness/mk/apps-web.mk tools/harness/blocked/go apps/api/go.mod \
            harness/mk/apps-engine.mk tools/harness/blocked/cpp apps/engine/CMakeLists.txt; do
	if [ ! -e "$tmprepo_doc/$frag" ]; then
		echo "full-smoke: FEHLER — sprachloser Re-Lauf prunte $frag (kein-Prune verletzt, slice-038)." >&2
		exit 1
	fi
done
if [ "$(cat "$tmprepo_doc/.githooks/commit-msg")" != "$adopter_traeger" ]; then
	echo "full-smoke: FEHLER — sprachloser Re-Lauf ueberschrieb den liegenden Commit-Traeger (skip-if-present verletzt, ADR-0054 Festlegung 1)." >&2
	exit 1
fi
if [ ! -f "$tmprepo_doc/tools/harness/commit-msg-traceability.sh" ]; then
	echo "full-smoke: FEHLER — die Pruefung des Traegers liegt im Ziel nicht (tools/harness/commit-msg-traceability.sh) — sie ist die Fassung, die sich mit dem Werkzeug aendert (ADR-0054 Festlegung 3)." >&2
	exit 1
fi
for satz in 'skip-if-present' '.githooks/commit-msg' 'tools/harness/commit-msg-traceability.sh'; do
	if ! grep -qF -- "$satz" <<<"$prune_out"; then
		echo "full-smoke: FEHLER — der Re-Lauf meldet den belegten Traeger-Pfad nicht (nennt '$satz' nicht): ein stilles Uebergehen liesse den Adopter mit einem Traeger zurueck, von dem er nicht weiss, wessen er ist (ADR-0054 Festlegung 3). Ausgabe:" >&2
		printf '%s\n' "$prune_out" >&2
		exit 1
	fi
done
echo "full-smoke: Klasse im Ziel: der belegte .githooks/commit-msg blieb unberuehrt, und der Lauf nennt ihn samt der mitgelieferten Pruefung:"
sed -n '/skip-if-present/{p;q;}' <<<"$prune_out" | sed 's/^/full-smoke:   /'

# --- Klasse der Reviewer-Skills: belegt bleibt und wird gemeldet, frei wird angelegt -----
#
# ADR-0084 Festlegungen 1 und 2 im gebootstrappten Ziel, aus einem echten Werkzeug-Aufruf
# heraus; die Go-Stufe (TestTemplates_SkillsSkipIfPresent) liest dieselbe Klasse aus dem
# notice-Kanal eines Templates-Laufs. Drei Faelle:
#   (1) UNVERAENDERT EMITTIERT -> keine Meldung: gelesen an der Ausgabe des sprachlosen
#       Re-Laufs der Stufe davor, vor dem die Skills unberuehrt lagen,
#   (2) GEFUELLT -> byte-gleich und gemeldet, samt Vorlage im vendored Baum,
#   (3) GELOESCHT -> neu angelegt, ohne Meldung.
# (2) und (3) faehrt ein weiterer sprachloser Re-Lauf ueber tmprepo_doc.
echo "full-smoke: Klasse der Reviewer-Skills — gefuellter, unveraenderter und geloeschter Skill im Re-Lauf ueber tmprepo_doc ..."
	e2e_abdeckung "LH-FA-02 LH-FA-01" "Ein gefuellter Reviewer-Skill bleibt im Re-Lauf byte-gleich und wird samt Vorlage gemeldet, ein unveraendert emittierter meldet nichts, ein geloeschter wird angelegt; NICHT gemessen: der Baseline-Sprung (die neue Vorlage heilt den Skill nicht) und ein Ziel mit Sprache" "ADOPTER-GEFUELLTER SKILL"
skill_rev=".harness/skills/reviewer.md"
skill_clo=".harness/skills/closure-note-reviewer.md"
for skill in "$skill_rev" "$skill_clo"; do
	if [ ! -s "$tmprepo_doc/$skill" ]; then
		echo "full-smoke: FEHLER — $skill liegt nach den Init-Laeufen nicht im Ziel (ein freier Pfad bekommt den Skill, ADR-0084 Festlegung 1)." >&2
		exit 1
	fi
	if grep -qF -- "$skill" <<<"$prune_out"; then
		echo "full-smoke: FEHLER — der Re-Lauf meldet den unveraendert emittierten $skill: eine unveraenderte Emission meldet nichts (ADR-0084 Festlegung 2). Ausgabe:" >&2
		printf '%s\n' "$prune_out" >&2
		exit 1
	fi
done
skill_emittiert="$(cat "$tmprepo_doc/$skill_clo")"
skill_gefuellt='# ADOPTER-GEFUELLTER SKILL: diese Fassung gehoert dem Repo, nicht dem Werkzeug.'
printf '%s\n' "$skill_gefuellt" > "$tmprepo_doc/$skill_rev"
rm -f "$tmprepo_doc/$skill_clo"
skill_rc=0
skill_out="$( "$tmpbin/ai-harness-init" --name full-smoke-doc "$tmprepo_doc" 2>&1 )" || skill_rc=$?
printf '%s\n' "$skill_out"
if [ "$skill_rc" -ne 0 ]; then
	echo "full-smoke: FEHLER — der Re-Lauf ueber den Skills ist NICHT Exit 0. rc=$skill_rc" >&2
	exit 1
fi
if [ "$(cat "$tmprepo_doc/$skill_rev")" != "$skill_gefuellt" ]; then
	echo "full-smoke: FEHLER — der Re-Lauf ueberschrieb den gefuellten $skill_rev (skip-if-present verletzt, ADR-0084 Festlegung 1)." >&2
	exit 1
fi
skill_vorlage="$(sed -n "s#^ai-harness-init: $skill_rev liegt bereits .* unter \(.*\)\.\$#\1#p" <<<"$skill_out")"
if [ -z "$skill_vorlage" ] || ! grep -qF -- 'skip-if-present' <<<"$skill_out"; then
	echo "full-smoke: FEHLER — der Re-Lauf meldet den gefuellten $skill_rev nicht samt Vorlage (ADR-0084 Festlegung 2). Ausgabe:" >&2
	printf '%s\n' "$skill_out" >&2
	exit 1
fi
case "$skill_vorlage" in
.harness/baseline/*/templates/.harness/skills/reviewer.template.md) ;;
*)
	echo "full-smoke: FEHLER — die gemeldete Vorlage hat nicht die Form .harness/baseline/<tag>/templates/.harness/skills/reviewer.template.md: [$skill_vorlage]" >&2
	exit 1
	;;
esac
if [ ! -f "$tmprepo_doc/$skill_vorlage" ]; then
	echo "full-smoke: FEHLER — die gemeldete Vorlage liegt nicht im Ziel ($skill_vorlage) — die Meldung nennt einen Pfad, den der Adopter nicht findet." >&2
	exit 1
fi
if [ ! -f "$tmprepo_doc/$skill_clo" ] || [ "$(cat "$tmprepo_doc/$skill_clo")" != "$skill_emittiert" ]; then
	echo "full-smoke: FEHLER — der geloeschte $skill_clo wurde nicht mit der Fassung des Laufs neu angelegt (ein freier Pfad bekommt den Skill, ADR-0084 Festlegung 1)." >&2
	exit 1
fi
if grep -qF -- "$skill_clo" <<<"$skill_out"; then
	echo "full-smoke: FEHLER — der Re-Lauf meldet den neu angelegten $skill_clo: gemeldet wird nur eine abweichend stehengelassene Fassung (ADR-0084 Festlegung 2)." >&2
	exit 1
fi
echo "full-smoke: Klasse der Skills im Ziel: der gefuellte $skill_rev blieb byte-gleich und wird mit $skill_vorlage gemeldet, der geloeschte $skill_clo liegt wieder, der unveraenderte meldete nichts."

# --- Commit-Kennung: das gebootstrappte Ziel erreicht seinen Traeger ------------------
#
# WAS DER HAPPY PATH NICHT SIEHT: `make gates` faehrt den Traeger nicht — er ist kein
# Gate, und keine Kette ruft ihn. Die Kette Aggregator -> Aktivierungs-Fragment -> git
# entsteht erst im gebootstrappten Ziel; die Go-Stufe liest den TEXT der drei Dateien,
# nicht ihre Wirkung.
#
# DIE AUSSAGEN DIESES ABSCHNITTS, in der Reihenfolge, in der er sie faehrt:
#   (a) die drei Dateien liegen, der Hook ist ausfuehrbar, und die Aktivierung ist
#       KEIN Gate: die gates-Kette des Ziels nennt sie nicht,
#   (b) `make hooks-install` setzt core.hooksPath und nennt den gesetzten Wert,
#   (c) ROT: eine Message OHNE Kennung faellt am Traeger, und es entsteht kein Commit
#       — gelesen werden Ausgabe und Exit-Code,
#   (d) GRUEN: eine Message MIT Kennung geht durch,
#   (e) DIE ERSTE GRENZE: `git commit --no-verify` geht durch — der Traeger ist ein
#       Stolperdraht, keine Sandbox,
#   (f) DIE REICHWEITE STEHT IM ZIEL: das Fragment nennt die zweite Haelfte der
#       Traceability-Zusage, die kein Commit-Waechter mechanisch pruefen kann.
#
# NUR HIER MESSBAR: kein Go-Test faehrt `git`, und ein Lauf auf dem HOST findet den
# Traeger eines gebootstrappten Repos nicht.
#
# ZULETZT IM LAUF, und das ist keine Ordnungsliebe: nach (b) prueft der Traeger JEDEN
# weiteren Commit dieses Klons. Die uebrigen Abschnitte legen ihre eigenen
# Smoke-Commits an, und die tragen keine Kennung — ein frueherer Ort risse sie in den
# Abbruch. Ein frischer Klon ist bis (b) ungeprueft; genau das liest (e).
#
# GRENZE dieses Abschnitts: gefahren wird die --lang-go-Variante des Bootstraps. Die
# drei Dateien kommen aus enforceFiles() und liegen in BEIDEN Bootstrap-Varianten;
# dass sie auch sprachlos entstehen, misst
# TestCommitMsgTraeger_LiegtImZielUndRuftDiePruefungDortAuf ueber einen Emit ohne
# Sprache.
kennungs_traeger_im_ziel() {
	local repo="$1" kennung="$2"
	local hook="$repo/.githooks/commit-msg"
	local pruefung="$repo/tools/harness/commit-msg-traceability.sh"
	local pruefung_rel="tools/harness/commit-msg-traceability.sh"
	local frag="$repo/harness/mk/hooks-install.mk"

	if [ ! -f "$frag" ]; then
		echo "full-smoke: FEHLER — $kennung: das Aktivierungs-Fragment des Commit-Kennungs-Waechters liegt nicht im Ziel (harness/mk/hooks-install.mk)." >&2
		exit 1
	fi
	if [ ! -f "$pruefung" ]; then
		echo "full-smoke: FEHLER — $kennung: die Pruefung des Traegers liegt nicht im Ziel (tools/harness/commit-msg-traceability.sh) — der Hook ruft damit ein Programm, das es nicht gibt (LH-QA-01)." >&2
		exit 1
	fi
	if [ ! -x "$hook" ]; then
		echo "full-smoke: FEHLER — $kennung: der Traeger liegt nicht ausfuehrbar ($hook) — git verwirft einen Hook ohne Ausfuehrungsrecht still, und das Ziel haette einen Waechter, der nur so aussieht." >&2
		exit 1
	fi
	# DER PFAD WAR FREI, ALSO LIEGT DER TRAEGER DES WERKZEUGS: die Init-Laeufe in ein leeres
	# Ziel haben ihn angelegt, und er delegiert an die Pruefung daneben. Die andere Richtung
	# derselben Klasse — ein Ziel, das an diesem Pfad schon seinen eigenen Traeger fuehrt —
	# liest der Abschnitt "Klasse des Commit-Traegers" oben im Ziel tmprepo_doc.
	if ! grep -qF -- "$pruefung_rel" "$hook"; then
		echo "full-smoke: FEHLER — $kennung: der Traeger im Ziel ruft $pruefung_rel nicht auf — er ist damit nicht der des Werkzeugs, wie es ein freier Pfad verlangt." >&2
		exit 1
	fi

	# (a) KEIN GATE. `make -n` druckt die Kette, ohne sie zu fahren. DIE VORBEDINGUNG
	# STEHT ZUERST: ueber einer leeren Kette waere "hooks-install steht nicht darin"
	# still gruen.
	local kette="" kette_rc=0 fehlt=""
	kette="$( make --no-print-directory -C "$repo" -n gates 2>&1 )" || kette_rc=$?
	if [ "$kette_rc" -ne 0 ]; then
		echo "full-smoke: FEHLER — $kennung: die gates-Kette des Ziels ist nicht lesbar (make -n gates, Exit $kette_rc):" >&2
		printf '%s\n' "$kette" >&2
		exit 1
	fi
	local noetig
	for noetig in 'record-gates.sh' 'baseline-verify.sh' 'state/bin/d-check'; do
		grep -qF -- "$noetig" <<<"$kette" || fehlt="$fehlt [$noetig]"
	done
	if [ -n "$fehlt" ]; then
		echo "full-smoke: FEHLER — $kennung: die gelesene gates-Kette traegt nicht, was sie tragen muss:$fehlt — der Nicht-Gate-Zahn misst dann einen leeren Pruefbereich." >&2
		printf '%s\n' "$kette" >&2
		exit 1
	fi
	if grep -qF -- 'hooks-install' <<<"$kette"; then
		echo "full-smoke: FEHLER — $kennung: die gates-Kette des Ziels nennt hooks-install — die Aktivierung schreibt lokale Konfiguration und prueft nichts (LH-QA-01)." >&2
		grep -nF -- 'hooks-install' <<<"$kette" >&2
		exit 1
	fi

	# (b) DIE AKTIVIERUNG. Der Traeger allein prueft nichts: `core.hooksPath` ist
	# lokale Konfiguration, und dieses Rezept ist der eine Schritt dazwischen. Gelesen
	# wird der Wert, den das Rezept selbst aus git zurueckliest — nicht die Absicht.
	local install_out="" install_rc=0 install_flach=""
	install_out="$( make --no-print-directory -C "$repo" hooks-install 2>&1 )" || install_rc=$?
	if [ "$install_rc" -ne 0 ]; then
		echo "full-smoke: FEHLER — $kennung: make hooks-install endet mit Exit $install_rc — der Traeger ist im gebootstrappten Repo nicht aktivierbar (LH-FA-06). Ausgabe:" >&2
		printf '%s\n' "$install_out" >&2
		einordnen "make hooks-install im Ziel ($kennung)" "$install_out"
		exit 1
	fi
	install_flach="$(tr -s '[:space:]' ' ' <<<"$install_out")"
	if ! grep -qF -- 'core.hooksPath=.githooks' <<<"$install_flach"; then
		echo "full-smoke: FEHLER — $kennung: make hooks-install meldet nicht den gesetzten core.hooksPath (rot aus falschem Grund?). Ausgabe:" >&2
		printf '%s\n' "$install_out" >&2
		exit 1
	fi

	# (c)-(e) DIE VIER COMMIT-VERSUCHE, je mit dem Exit-Code, den der Fall verlangt.
	# `--allow-empty` haelt jeden Versuch ohne Baum-Aenderung; die Form ist die
	# `-m`-Form, weil der Kommando-Zeilen-Matcher des Agenten-Kanals sie nicht
	# zuverlaessig erkennt und der Traeger am Commit sie darum mitfuehrt.
	local lauf="" erwartet="" msg="" extra=() out="" rc=0 rot_meldung=""
	for lauf in rot gruen benannt umgehung; do
		case "$lauf" in
			rot)      erwartet="" ; msg="Smoke ohne Kennung" ; extra=() ;;
			gruen)    erwartet="x"; msg="Smoke mit Kennung LH-FA-01" ; extra=() ;;
			benannt)  erwartet="x"; msg="Smoke mit benanntem Slice slice-smoke-benannt" ; extra=() ;;
			umgehung) erwartet="x"; msg="Smoke ohne Kennung (Umgehung)" ; extra=(--no-verify) ;;
		esac
		out=""
		if out="$( git -C "$repo" -c user.email=full-smoke@example.invalid -c user.name=full-smoke \
			commit -q --allow-empty ${extra[@]+"${extra[@]}"} -m "$msg" 2>&1 )"; then
			rc=0
		else
			rc=$?
		fi
		if [ -n "$erwartet" ] && [ "$rc" -ne 0 ]; then
			echo "full-smoke: FEHLER — $kennung: der Commit '$msg' faellt am Traeger (Exit $rc), erwartet war ein Durchgang. Ausgabe:" >&2
			printf '%s\n' "$out" >&2
			exit 1
		fi
		if [ -z "$erwartet" ] && [ "$rc" -eq 0 ]; then
			echo "full-smoke: FEHLER — $kennung: der Commit '$msg' geht durch — eine Message ohne Kennung faerbt den Traeger nicht rot (LH-QA-01)." >&2
			exit 1
		fi
		if [ "$lauf" = "rot" ]; then
			rot_meldung="$out"
			if ! grep -qF -- 'keine Traceability-Kennung' <<<"$rot_meldung"; then
				echo "full-smoke: FEHLER — $kennung: der Commit faellt, aber die Ausgabe nennt die Kennungs-Pruefung nicht (rot aus falschem Grund?). Ausgabe:" >&2
				printf '%s\n' "$rot_meldung" >&2
				exit 1
			fi
			# Der Commit darf nicht entstehen, wo er fallen soll: ohne diesen Schritt
			# liest der Zahn nur eine Ausgabe, nicht den Abbruch.
			local betreffe
			betreffe="$(git -C "$repo" log -1 --format=%s)"
			if [ "$betreffe" = "$msg" ]; then
				echo "full-smoke: FEHLER — $kennung: der Traeger meldet den Abbruch, der Commit ist aber entstanden (HEAD: '$betreffe')." >&2
				exit 1
			fi
		fi
	done
	echo "full-smoke: Traeger im Ziel ($kennung): make hooks-install setzt core.hooksPath; ein Commit OHNE Kennung faellt mit der Meldung der Pruefung und entsteht nicht, einer MIT Kennung geht durch, ebenso einer mit benanntem Slice, und --no-verify umgeht den Traeger:"
	grep -F -- 'keine Traceability-Kennung' <<<"$rot_meldung" | sed -n '1p' | sed 's/^/full-smoke:   /'

	# (f) DIE REICHWEITE STEHT IM ZIEL, in beiden Richtungen: die zwei Grenzen des
	# Traegers, die Haelfte der Traceability-Zusage, die kein Commit-Waechter
	# mechanisch pruefen kann, und die Commits der Repo-Werkzeuge, die er mitnimmt
	# und abbricht. Dass das dasteht, ist die Zusage, die der Traeger ueber sich
	# selbst traegt.
	local fragflach
	fragflach="$(tr -s '[:space:]' ' ' <"$frag")"
	for noetig in 'nicht mechanisch pruefbar' 'ANWESENHEIT einer Kennung, nicht ihre Wahrheit' '--no-verify' 'auch die Commits der Repo-Werkzeuge'; do
		if ! grep -qF -- "$noetig" <<<"$fragflach"; then
			echo "full-smoke: FEHLER — $kennung: das Aktivierungs-Fragment nennt '$noetig' nicht — die Reichweite des Traegers steht damit nicht neben der Zusage (LH-QA-01)." >&2
			exit 1
		fi
	done
	echo "full-smoke: Reichweite im Ziel ($kennung): das Fragment nennt die zwei Grenzen des Traegers (Umgehung und Anwesenheit-statt-Wahrheit), die Haelfte der Zusage, die kein Commit-Waechter pruefen kann, und die Commits der Repo-Werkzeuge, die er mitnimmt und abbricht."
}

kennungs_traeger_im_ziel "$tmprepo" "golang"

# --- Aktivierung im Klon: der unaktivierte Klon und die zwei negativen Faelle -----------
#
# DER ZAHN DIESER STUFE ist test/mutations/588-aktivierung-ohne-traeger-pruefung.sh: er
# nimmt dem emittierten Fragment die `test -f`-Zeile, und Fall (b) faellt darauf — ohne
# sie bricht das Rezept erst an `chmod` ab, und keine Zeile des Ziels nennt den Fall.
#
# ORT IM LAUF: hinter COMMIT-KENNUNG. Dort ist das Ziel aktiviert, und ein Klon derselben
# Quelle ist die einzige unaktivierte Instanz; die Stufe liest beides als Vorbedingung,
# statt es herzustellen. Dass der Traeger mit dem Klon reist und core.hooksPath dort leer
# ist, ist die Aussage der Selbstpruefung unten — hier sind es Vorbedingungen.
#
# GELESEN WIRD DER ZUSTAND AUS GIT, nicht aus der Meldung: core.hooksPath ueber
# `git config --get` (alle Ebenen, darum auch keine globale Aktivierung), der entstandene
# Commit ueber `git log`. Von der Abbruch-Meldung des Fragments liest die Stufe nur den
# Zielnamen am Zeilenanfang und den Pfad, den sie nennt — nicht ihren Satz.
#
# GRENZE: gefahren ist das Fragment des --lang-go-Ziels; die Dogfood-Fassung im Makefile
# dieses Repos ist eine andere Datei und hier nicht gemessen.
aktivierung_im_klon() {
	local repo="$1" kennung="$2"
	local klon="$tmpklon/aktivierung"
	local wert="" out="" rc=0 fall="" pfad="" hooks_arg=() msg="Smoke ohne Kennung im unaktivierten Klon"

	# VORBEDINGUNGEN, gelesen statt angenommen: sonst laese der Durchgang (a) nur, dass
	# niemand irgendwo aktiviert hat oder kein Traeger da ist.
	wert="$(git -C "$repo" config --get core.hooksPath || true)"
	if [ "$wert" != ".githooks" ]; then
		echo "full-smoke: FEHLER — $kennung: Vorbedingung der Aktivierung im Klon: das Ziel ist nicht aktiviert (core.hooksPath=[$wert], erwartet .githooks)." >&2
		exit 1
	fi
	if ! git clone -q "file://$repo" "$klon"; then
		echo "full-smoke: FEHLER — $kennung: der Klon fuer die Aktivierung ist nicht entstanden." >&2
		exit 1
	fi
	wert="$(git -C "$klon" config --get core.hooksPath || true)"
	if [ -n "$wert" ]; then
		echo "full-smoke: FEHLER — $kennung: Vorbedingung der Aktivierung im Klon: der frische Klon traegt core.hooksPath=[$wert] — er ist nicht unaktiviert." >&2
		exit 1
	fi
	if [ ! -f "$klon/.githooks/commit-msg" ] || [ ! -x "$klon/.githooks/commit-msg" ]; then
		echo "full-smoke: FEHLER — $kennung: Vorbedingung der Aktivierung im Klon: .githooks/commit-msg liegt im Klon nicht als ausfuehrbare Datei." >&2
		exit 1
	fi

	# (a) DER UNAKTIVIERTE KLON: ein Commit OHNE Kennung geht durch und entsteht.
	if out="$( git -C "$klon" -c user.email=full-smoke@example.invalid -c user.name=full-smoke \
		commit -q --allow-empty -m "$msg" 2>&1 )"; then
		rc=0
	else
		rc=$?
	fi
	if [ "$rc" -ne 0 ]; then
		echo "full-smoke: FEHLER — $kennung: im unaktivierten Klon faellt ein Commit ohne Kennung (Exit $rc) — der Traeger wirkt ohne Aktivierung. Ausgabe:" >&2
		printf '%s\n' "$out" >&2
		exit 1
	fi
	wert="$(git -C "$klon" log -1 --format=%s)"
	if [ "$wert" != "$msg" ]; then
		echo "full-smoke: FEHLER — $kennung: im unaktivierten Klon endet der Commit mit Exit 0, HEAD traegt aber [$wert] statt [$msg]." >&2
		exit 1
	fi

	# (b)-(d) DIE NEGATIVEN FAELLE DER AKTIVIERUNG: Exit != 0, eine Zeile des Ziels nennt
	# den Pfad, und core.hooksPath bleibt ungesetzt. (c) steht neben (b), weil `test -x`
	# fuer ein Verzeichnis wahr ist; (d) belegt, dass die Meldung den GESETZTEN Pfad nennt.
	for fall in fehlt verzeichnis hooks_dir; do
		case "$fall" in
			fehlt)       rm -f "$klon/.githooks/commit-msg"; pfad=".githooks/commit-msg"; hooks_arg=() ;;
			verzeichnis) mkdir "$klon/.githooks/commit-msg"; pfad=".githooks/commit-msg"; hooks_arg=() ;;
			hooks_dir)   mkdir "$klon/leer-hooks"; pfad="leer-hooks/commit-msg"; hooks_arg=(HOOKS_DIR=leer-hooks) ;;
		esac
		if out="$( make --no-print-directory -C "$klon" hooks-install ${hooks_arg[@]+"${hooks_arg[@]}"} 2>&1 )"; then
			rc=0
		else
			rc=$?
		fi
		wert="$(git -C "$klon" config --get core.hooksPath || true)"
		if [ "$rc" -eq 0 ] || [ -n "$wert" ]; then
			echo "full-smoke: FEHLER — $kennung: make hooks-install aktiviert ohne Traeger-Datei ($fall, Exit $rc, core.hooksPath=[$wert]) — die Konfiguration behauptet einen Waechter, unter dem nichts liegt (LH-QA-01). Ausgabe:" >&2
			printf '%s\n' "$out" >&2
			exit 1
		fi
		if ! grep -E '^hooks-install: ' <<<"$out" | grep -qF -- "$pfad"; then
			echo "full-smoke: FEHLER — $kennung: make hooks-install bricht ab ($fall, Exit $rc), aber keine Zeile des Ziels nennt $pfad — der Abbruch kommt nicht aus der Traeger-Pruefung. Ausgabe:" >&2
			printf '%s\n' "$out" >&2
			exit 1
		fi
		if [ "$fall" = "hooks_dir" ] && grep -qF -- '.githooks/commit-msg' <<<"$out"; then
			echo "full-smoke: FEHLER — $kennung: make hooks-install HOOKS_DIR=leer-hooks nennt .githooks statt des gesetzten Pfads. Ausgabe:" >&2
			printf '%s\n' "$out" >&2
			exit 1
		fi
	done
	echo "full-smoke: Aktivierung im Klon ($kennung): im unaktivierten Klon geht ein Commit OHNE Kennung durch und entsteht; make hooks-install endet ohne Traeger-Datei, ueber einem Verzeichnis an ihrer Stelle und mit HOOKS_DIR auf ein leeres Verzeichnis mit Exit != 0, nennt den jeweiligen Pfad und laesst core.hooksPath ungesetzt."
}

echo "full-smoke: Aktivierung im Klon — unaktivierter Klon, fehlender Traeger, Verzeichnis, HOOKS_DIR ..."
e2e_abdeckung "LH-FA-06 LH-QA-01" "Ein frischer Klon des aktivierten --lang-go-Ziels: vor der Aktivierung geht ein Commit ohne Kennung durch; make hooks-install endet ohne Traeger-Datei, ueber einem Verzeichnis und mit HOOKS_DIR auf ein leeres Verzeichnis mit Exit != 0, nennt den Pfad und laesst core.hooksPath ungesetzt; NICHT gemessen: dass der Traeger mit dem Klon reist (Vorbedingung, Aussage der Selbstpruefung), die Dogfood-Fassung des Rezepts, das nachgesetzte Ausfuehrrecht" "aktivierung_im_klon"
aktivierung_im_klon "$tmprepo" "golang"

# --- Selbstpruefung im Ziel: das Ziel faehrt sie auf einem Klon seiner selbst ----------
#
# DER ZAHN DIESER STUFE ist test/mutations/370-selbstpruefung-ohne-fallenden-commit.sh:
# er nimmt der emittierten Vorlage den fallenden Commit, und die Ausgabe-Pruefung unten
# faellt darauf.
#
# WAS NUR HIER MESSBAR IST: die Go-Stufe liest den TEXT der emittierten Vorlage und ihres
# Fragments. Ob das Ziel damit seine Durchsetzungsschicht BELEGEN kann, entsteht erst im
# gebootstrappten Repo — ein Klon, eine Aktivierung, zwei Commit-Versuche und ein
# Gate-Lauf. Der Abschnitt darueber misst dasselbe Ziel von aussen; hier faehrt das Ziel
# sich selbst.
#
# ZWEI LAEUFE, ZWEI AUSSAGEN:
#   (a) der DEFAULT-Lauf faehrt die Vorlage, wie sie im Ziel liegt. Gelesen wird seine
#       AUSGABE, nicht nur sein Exit-Code: beide Commit-Ausgaenge stehen darin, der
#       gefallene und der durchgelassene, in EINEM Lauf.
#   (b) der MARKER-Lauf setzt SELBSTPRUEFUNG_GATE am Aufruf. Gelesen wird, dass der Lauf
#       den GESETZTEN Wert nennt und dass das gesetzte Kommando wirklich lief — die
#       blosse Anwesenheit einer Variablen im Text waere die Form statt der Wirkung.
#
# NACH dem Abschnitt COMMIT-KENNUNG: dort ist tmprepo selbst aktiviert. Die Selbstpruefung
# legt ihren EIGENEN Klon an und ist von diesem Zustand unabhaengig; nacheinander gelesen
# bleibt im Output getrennt, was von aussen und was von innen gemessen wurde.
echo "full-smoke: Selbstpruefung im Ziel — das Ziel klont sich selbst, aktiviert den Traeger und faehrt beide Commit-Ausgaenge ..."
	e2e_abdeckung "LH-FA-11 LH-FA-02" "Das Ziel prueft seine eigene Durchsetzungsschicht auf einem frischen Klon seines Repos" "die Selbstpruefung im Ziel ist NICHT Exit 0"
# EIN EIGENES, FRISCH GEBOOTSTRAPPTES ZIEL — sprachlos, weil die Selbstpruefung im Klon
# die Gate-Kette des Ziels ein zweites Mal faehrt und das doku-only-Gate der billigste
# Vertreter dieser Kette ist. Der Stand, den der Klon sieht, ist der committete: er
# entsteht hier in einem Zug aus dem Bootstrap.
selbst_init_rc=0
selbst_init_out="$( "$tmpbin/ai-harness-init" --name full-smoke-selbst "$tmprepo_selbst" 2>&1 )" || selbst_init_rc=$?
if [ "$selbst_init_rc" -ne 0 ]; then
	echo "full-smoke: FEHLER — sprachlos: der Bootstrap des Selbstpruefungs-Ziels ist NICHT Exit 0 (Exit $selbst_init_rc)." >&2
	printf '%s\n' "$selbst_init_out" >&2
	exit 1
fi
git init -q "$tmprepo_selbst"
if ! git -C "$tmprepo_selbst" -c user.email=full-smoke@example.invalid -c user.name=full-smoke add -A ||
	! git -C "$tmprepo_selbst" -c user.email=full-smoke@example.invalid -c user.name=full-smoke \
		commit -q -m "Bootstrap (full-smoke) LH-FA-11"; then
	echo "full-smoke: FEHLER — sprachlos: der Bootstrap-Commit des Selbstpruefungs-Ziels ist nicht entstanden — ohne ihn hat der Klon keinen Baum." >&2
	exit 1
fi
if [ -n "$( git -C "$tmprepo_selbst" config --get --local core.hooksPath || true )" ]; then
	echo "full-smoke: FEHLER — sprachlos: das Selbstpruefungs-Ziel traegt schon einen core.hooksPath — dann misst der Lauf nicht, was die Aktivierung im Klon bewirkt." >&2
	exit 1
fi
# KEIN GATE, und die Vorbedingung steht zuerst: ueber einer leeren Kette waere
# "selbstpruefung steht nicht darin" still gruen.
selbst_kette=""
selbst_kette_rc=0
selbst_kette="$( make --no-print-directory -C "$tmprepo_selbst" -n gates 2>&1 )" || selbst_kette_rc=$?
if [ "$selbst_kette_rc" -ne 0 ]; then
	echo "full-smoke: FEHLER — sprachlos: die gates-Kette des Ziels ist nicht lesbar (make -n gates, Exit $selbst_kette_rc):" >&2
	printf '%s\n' "$selbst_kette" >&2
	exit 1
fi
if ! grep -qF -- 'record-gates.sh' <<<"$selbst_kette"; then
	echo "full-smoke: FEHLER — sprachlos: die gelesene gates-Kette traegt record-gates.sh nicht — der Nicht-Gate-Zahn misst dann einen leeren Pruefbereich." >&2
	printf '%s\n' "$selbst_kette" >&2
	exit 1
fi
if grep -qF -- 'selbstpruefung' <<<"$selbst_kette"; then
	echo "full-smoke: FEHLER — sprachlos: die gates-Kette des Ziels nennt selbstpruefung — die Pruefung legt einen eigenen Klon an und faehrt darin ein Gate; in der Kette waere jeder Gate-Lauf des Ziels ein doppelter, und ein rotes Ziel-Gate nicht mehr vom roten Klon-Lauf zu unterscheiden (LH-QA-01)." >&2
	grep -nF -- 'selbstpruefung' <<<"$selbst_kette" >&2
	exit 1
fi

# (a) DER DEFAULT-LAUF.
selbst_out=""
selbst_rc=0
selbst_out="$( make --no-print-directory -C "$tmprepo_selbst" selbstpruefung 2>&1 )" || selbst_rc=$?
printf '%s\n' "$selbst_out"
if [ "$selbst_rc" -ne 0 ]; then
	echo "full-smoke: FEHLER — sprachlos: die Selbstpruefung im Ziel ist NICHT Exit 0 (Exit $selbst_rc) — das gebootstrappte Repo kann seine Durchsetzungsschicht nicht an sich selbst belegen (LH-FA-11)." >&2
	einordnen "make selbstpruefung im sprachlosen Ziel" "$selbst_out"
	exit 1
fi
# DIE SAETZE SIND WIRKUNGEN, KEINE ANKUENDIGUNGEN: die zwei Commit-Ausgaenge und die drei
# Stop-Hook-Entscheidungen (ADR-0083: Turn-Ende ohne Commit frei, streng blockiert, Commit
# ohne Nachweis blockiert) entstehen aus git bzw. dem echten Hook im Klon,
# und `Datei(en) geprueft` schreibt das Doku-Gate im Klon — keine der
# Zeilen entsteht durch Interpolation eines Markers.
# DIE LETZTEN ZWEI HALTEN ZUSAMMEN EINE EIGENE ZUSAGE: die Vorlage druckt die GANZE
# Ausgabe des Gate-Schritts, nicht nur deren letzte Zeile. Die zwei Spuren stammen aus
# zwei Kommandos der Kette und stehen auf verschiedenen Zeilen — ein Rueckfall auf die
# letzte liesse eine von beiden fallen.
for satz in 'der frische Klon traegt lokal keinen core.hooksPath' \
            'selbstpruefung: ROT — die Message [' \
            'selbstpruefung: GRUEN — die Message [' \
            'selbstpruefung: STOP FREI — ' \
            'selbstpruefung: STOP STRENG — ' \
            'selbstpruefung: STOP BLOCK — ' \
            'Integritaet + Vollstaendigkeit' \
            'Datei(en) geprüft'; do
	if ! grep -qF -- "$satz" <<<"$selbst_out"; then
		echo "full-smoke: FEHLER — sprachlos: die Selbstpruefung belegt den Ausgang '$satz' nicht — gelesen wird die AUSGABE des Laufs: beide Commit-Ausgaenge und die drei Stop-Hook-Entscheidungen in EINEM Lauf, und beide Spuren der Gate-Kette, die zusammen belegen, dass die ganze Ausgabe des Gate-Schritts dasteht (LH-FA-11)." >&2
		printf '%s\n' "$selbst_out" >&2
		exit 1
	fi
done

# (b) DER MARKER-LAUF, GEMESSEN AN DER SPUR DES GEFAHRENEN KOMMANDOS. Die Vorlage druckt
# die AUSGABE des Gate-Schritts, nicht nur ihre eigene Ankuendigung. Eine Zusicherung, die
# die Zeile `Gate=[…]` liest, faende den gesetzten Wert auch dann, wenn die Vorlage ihn
# ignorierte: dort steht die Variable.
#
# ZWEI ZUSICHERUNGEN, UND IHRE REICHWEITEN SIND VERSCHIEDEN — die dritte, die hier stand
# (`record-gates`), fehlte auch der Belegung und konnte darum unter keiner Mutation rot
# werden:
#   `Integritaet + Vollstaendigkeit` steht in BEIDEN Kommandos, weil `make gates` das
#     `baseline-verify` mitfaehrt. Sie unterscheidet sie nicht; sie faengt den
#     uebersprungenen Gate-Schritt — eine Vorlage, die gar nichts faehrt.
#   `Datei(en) geprueft` schreibt allein das Doku-Gate, das nur in `make gates` haengt.
#     Sie ist die EINE unterscheidende Zusicherung.
#
# GRENZE: beide haengen am Wortlaut fremder Ausgaben (baseline-verify und d-check). Ein
# Sprung ihrer Fassungen nimmt der Stufe die Zaehne, ohne sie rot zu faerben; kein Sensor
# hier liest, ob diese zwei Zeichenketten noch entstehen.
marker_out=""
marker_rc=0
marker_out="$( make --no-print-directory -C "$tmprepo_selbst" selbstpruefung SELBSTPRUEFUNG_GATE='make baseline-verify' 2>&1 )" || marker_rc=$?
if [ "$marker_rc" -ne 0 ]; then
	echo "full-smoke: FEHLER — sprachlos: die Selbstpruefung mit gesetztem Marker ist NICHT Exit 0 (Exit $marker_rc) — ein Marker, der den Lauf abbrechen laesst, ist keine Adaption (LH-FA-02)." >&2
	printf '%s\n' "$marker_out" >&2
	einordnen "make selbstpruefung mit gesetztem Gate-Marker im Ziel" "$marker_out"
	exit 1
fi
if ! grep -qF -- 'Integritaet + Vollstaendigkeit' <<<"$marker_out"; then
	echo "full-smoke: FEHLER — sprachlos: der Lauf mit gesetztem Gate-Marker traegt die Spur von [make baseline-verify] nicht — das gesetzte Kommando lief dann nicht (LH-FA-02)." >&2
	printf '%s\n' "$marker_out" >&2
	exit 1
fi
if grep -qF -- 'Datei(en) geprüft' <<<"$marker_out"; then
	echo "full-smoke: FEHLER — sprachlos: der Lauf mit gesetztem Gate-Marker traegt weiter die Spur 'Datei(en) geprüft' der Belegung — das Doku-Gate haengt allein in make gates, der gesetzte Wert hat den Lauf also nicht gelenkt, sondern nur danebengestanden (LH-FA-02)." >&2
	printf '%s\n' "$marker_out" >&2
	exit 1
fi

# (c) DER TRAEGER-MARKER, GEGEN EINE ANDERE VORHANDENE DATEI GESETZT. Er nennt den Hook,
# der aufhaelt; zeigt er woandershin, waehrend der Aktivierungsschritt seinen eigenen in
# Betrieb nimmt, schriebe die Schluss-Zeile eine Wirkung der falschen Datei zu. Geprueft
# wird nicht nur der Abbruch, sondern SEIN GRUND — ein Abbruch aus einer anderen Ursache
# (etwa ein Bild, das nicht kommt) saehe sonst wie ein wirkender Marker aus.
traeger_out=""
traeger_rc=0
traeger_out="$( make --no-print-directory -C "$tmprepo_selbst" selbstpruefung SELBSTPRUEFUNG_TRAEGER=Makefile 2>&1 )" || traeger_rc=$?
if [ "$traeger_rc" -eq 0 ]; then
	echo "full-smoke: FEHLER — sprachlos: die Selbstpruefung laeuft mit SELBSTPRUEFUNG_TRAEGER=Makefile gruen — der Marker lenkt dann nur eine Existenzpruefung, waehrend .githooks/commit-msg aufhaelt, und die Schluss-Zeile nennt die falsche Datei (LH-FA-02)." >&2
	printf '%s\n' "$traeger_out" >&2
	exit 1
fi
if ! grep -qF -- 'ist nicht der Traeger, den der Aktivierungsschritt in Betrieb nimmt' <<<"$traeger_out"; then
	echo "full-smoke: FEHLER — sprachlos: der Lauf mit falsch gesetztem Traeger-Marker faellt (Exit $traeger_rc), nennt aber nicht den Marker als Grund — rot aus falschem Grund (LH-FA-02)." >&2
	printf '%s\n' "$traeger_out" >&2
	einordnen "make selbstpruefung mit falschem Traeger-Marker im Ziel" "$traeger_out"
	exit 1
fi

echo "full-smoke: Selbstpruefung im Ziel (sprachlos): beide Commit-Ausgaenge in einem Lauf, und die zwei gesetzten Marker lenken:"
grep -F -- 'selbstpruefung: ROT — die Message [' <<<"$selbst_out" | sed -n '1p' | sed 's/^/full-smoke:   /'
grep -F -- 'selbstpruefung: GRUEN — die Message [' <<<"$selbst_out" | sed -n '1p' | sed 's/^/full-smoke:   /'
grep -F -- 'Integritaet + Vollstaendigkeit' <<<"$marker_out" | sed -n '1p' | sed 's/^/full-smoke:   /'
grep -F -- 'ist nicht der Traeger, den der Aktivierungsschritt in Betrieb nimmt' <<<"$traeger_out" | sed -n '1p' | sed 's/^/full-smoke:   /'

echo "full-smoke: Das gebootstrappte Ziel erzeugt seine eigene E2E-Abdeckungs-Sicht ..."
e2e_abdeckung "LH-FA-12 LH-FA-02" "Das Ziel erzeugt die Sicht ueber seine eigenen E2E-Stufen aus deren Deklarationen" "Der Erzeuger urteilt ueber den QUELLTEXT des E2E-Skripts"

# Der Erzeuger urteilt ueber den QUELLTEXT des E2E-Skripts, nicht ueber den Zustand des
# Baums — an der Gate-Kette faerbte er rot, weil eine Deklaration fehlt (LH-QA-01).
if grep -qF -- 'e2e-abdeckung' <<<"$selbst_kette"; then
	echo "full-smoke: FEHLER — sprachlos: die gates-Kette des Ziels nennt e2e-abdeckung — der Erzeuger liest Quelltext und urteilt nicht ueber den Zustand des Baums (LH-QA-01)." >&2
	grep -nF -- 'e2e-abdeckung' <<<"$selbst_kette" >&2
	exit 1
fi

abd_ziel="$tmprepo_selbst/docs/user/e2e-abdeckung.md"
rm -f "$abd_ziel"
abd_out=""
abd_rc=0
abd_out="$( make --no-print-directory -C "$tmprepo_selbst" e2e-abdeckung 2>&1 )" || abd_rc=$?
printf '%s\n' "$abd_out"
if [ "$abd_rc" -ne 0 ]; then
	echo "full-smoke: FEHLER — sprachlos: make e2e-abdeckung im Ziel ist NICHT Exit 0 (Exit $abd_rc) — das gebootstrappte Repo kann die Sicht ueber seine eigenen E2E-Stufen nicht erzeugen." >&2
	exit 1
fi
if [ ! -f "$abd_ziel" ]; then
	echo "full-smoke: FEHLER — sprachlos: $abd_ziel ist nicht entstanden — der Lauf meldet Erfolg ohne einen zu haben." >&2
	exit 1
fi
# EINE ZEILE, NICHT NULL: die mitgelieferte Selbstpruefung traegt genau eine Stufe, und
# ihre Deklaration steht in ihrer Region. Null Zeilen waeren eine Sicht ohne Aussage.
abd_zeilen="$(grep -c '^| .* | Stufe [0-9]' "$abd_ziel" || true)"
if [ "$abd_zeilen" -ne 1 ]; then
	echo "full-smoke: FEHLER — sprachlos: die Sicht des Ziels traegt $abd_zeilen Zeilen statt einer — die emittierte Selbstpruefung fuehrt genau eine Stufe mit genau einer Deklaration (LH-FA-11)." >&2
	cat "$abd_ziel" >&2
	exit 1
fi
# DIE ZELLE TRAEGT DEN GEDANKENSTRICH, KEINE GERATENE KENNUNG: die Stufe kommt mit dem
# Werkzeug, und welche Anforderung DIESES Repos sie traegt, weiss das Werkzeug nicht.
# Der Backtick der Orts-Spalte steht als VARIABLE: woertlich im Muster liest shellcheck
# ihn als Kommando-Substitution (SC2016), und eine Inline-Suppression ist nach
# AGENTS.md §3.2 gesperrt.
abd_bt='`'
if ! grep -qE "^\| — \| .* \| Stufe 1 \| ${abd_bt}tools/harness/selbstpruefung\.sh:[0-9]+${abd_bt} \|" "$abd_ziel"; then
	echo "full-smoke: FEHLER — sprachlos: die eine Zeile der Sicht nennt nicht den Gedankenstrich und den Ort in tools/harness/selbstpruefung.sh — eine geratene Kennung behauptete eine Zuordnung, die niemand getroffen hat (LH-FA-02)." >&2
	cat "$abd_ziel" >&2
	exit 1
fi
if ! grep -qF -- '| Spec-Kennung | Kurzbeschreibung | Stufe | Ort |' "$abd_ziel"; then
	echo "full-smoke: FEHLER — sprachlos: die Sicht des Ziels traegt eine andere Spaltenfolge als die dieses Repos — zwei Fassungen desselben Erzeugers sind auseinandergelaufen." >&2
	cat "$abd_ziel" >&2
	exit 1
fi
# (a2) DAS KOMMANDO STEHT IM INDEX DES ZIELS. `make help` ist der eine Index, den ein
# gebootstrapptes Repo von sich aus fuehrt — ein Werkzeug, das dort nicht erscheint,
# findet niemand. Gelesen wird die AUSGABE des Ziels, nicht das Rezept: das Muster des
# Hilfe-Rezepts entscheidet, welche Ziele es trifft, und eine Ziffer im Namen hat es
# schon einmal fallen lassen. Der Schwester-Eintrag `selbstpruefung` steht daneben in
# derselben Pruefung — nicht gegen einen leeren Index (der fiele schon am ersten
# Eintrag), sondern als GEGENPROBE: er traegt keine Ziffer und stand auch vor der
# Verengung des Hilfe-Musters da. Faellt nur der eine, ist es genau die Ziffer.
hilfe_rc=0
hilfe_out="$( make --no-print-directory -C "$tmprepo_selbst" help 2>&1 )" || hilfe_rc=$?
if [ "$hilfe_rc" -ne 0 ]; then
	echo "full-smoke: FEHLER — sprachlos: make help des Ziels ist NICHT Exit 0 (Exit $hilfe_rc) — ohne Index gibt es keine Aussage ueber ihn." >&2
	printf '%s\n' "$hilfe_out" >&2
	exit 1
fi
for eintrag in e2e-abdeckung selbstpruefung; do
	if ! grep -qE "^[[:space:]]*${eintrag}[[:space:]]" <<<"$hilfe_out"; then
		echo "full-smoke: FEHLER — sprachlos: make help des Ziels fuehrt [$eintrag] nicht — ein Kommando, das in keinem Index des Ziels steht, findet der Adopter nicht." >&2
		printf '%s\n' "$hilfe_out" >&2
		exit 1
	fi
done

# (b) SCHREIBEN NUR BEI ABWEICHUNG.
abd2_rc=0
abd2_out="$( make --no-print-directory -C "$tmprepo_selbst" e2e-abdeckung 2>&1 )" || abd2_rc=$?
if [ "$abd2_rc" -ne 0 ] || ! grep -qF -- 'unveraendert' <<<"$abd2_out"; then
	echo "full-smoke: FEHLER — sprachlos: der zweite Lauf meldet nicht 'unveraendert' (Exit $abd2_rc) — der Erzeuger schriebe dann bei jedem Lauf und machte aus einer stabilen Deklaration ein Lauf-Artefakt." >&2
	printf '%s\n' "$abd2_out" >&2
	exit 1
fi
# (c) DER ZIEL-MARKER LENKT, GEMESSEN AN DER DATEI, DIE ENTSTEHT — nicht an der Zeile
# `Ziel=[…]`: dort steht die Variable, und sie stuende auch da, wenn die Vorlage sie
# ignorierte.
abdm_rc=0
abdm_out="$( make --no-print-directory -C "$tmprepo_selbst" e2e-abdeckung E2E_ABDECKUNG_ZIEL=docs/user/abdeckung-anderswo.md 2>&1 )" || abdm_rc=$?
if [ "$abdm_rc" -ne 0 ] || [ ! -f "$tmprepo_selbst/docs/user/abdeckung-anderswo.md" ]; then
	echo "full-smoke: FEHLER — sprachlos: der gesetzte Marker E2E_ABDECKUNG_ZIEL hat den Lauf nicht gelenkt (Exit $abdm_rc) — er stand nur daneben (LH-FA-02)." >&2
	printf '%s\n' "$abdm_out" >&2
	exit 1
fi
rm -f "$tmprepo_selbst/docs/user/abdeckung-anderswo.md"
# (d) DIE LUECKEN-RICHTUNG 'STUFE OHNE DEKLARATION' IM ZIEL. Der Stufe der emittierten
# Selbstpruefung ihre Deklaration nehmen: der Erzeuger muss laut werden, sonst schriebe
# er eine Sicht ohne die Stufe und behauptete Abdeckung, die niemand deklariert hat.
cp "$tmprepo_selbst/tools/harness/selbstpruefung.sh" "$tmprepo_selbst/selbstpruefung.sicherung"
grep -v '^e2e_abdeckung "' "$tmprepo_selbst/selbstpruefung.sicherung" >"$tmprepo_selbst/tools/harness/selbstpruefung.sh"
abdr_rc=0
abdr_out="$( make --no-print-directory -C "$tmprepo_selbst" e2e-abdeckung 2>&1 )" || abdr_rc=$?
cp "$tmprepo_selbst/selbstpruefung.sicherung" "$tmprepo_selbst/tools/harness/selbstpruefung.sh"
rm -f "$tmprepo_selbst/selbstpruefung.sicherung"
if [ "$abdr_rc" -eq 0 ]; then
	echo "full-smoke: FEHLER — sprachlos: der Erzeuger laeuft ueber einer Stufe OHNE Deklaration gruen — eine Stufe faellt dann still aus der Sicht (LH-QA-01)." >&2
	printf '%s\n' "$abdr_out" >&2
	exit 1
fi
if ! grep -qF -- 'Stufe ohne Deklaration' <<<"$abdr_out"; then
	echo "full-smoke: FEHLER — sprachlos: der Lauf ueber einer Stufe ohne Deklaration faellt (Exit $abdr_rc), nennt aber nicht die Luecken-Richtung als Grund — rot aus falschem Grund." >&2
	printf '%s\n' "$abdr_out" >&2
	exit 1
fi

echo "full-smoke: E2E-Abdeckungs-Sicht im Ziel (sprachlos): eine Zeile aus der einen Stufe der Selbstpruefung, und die Luecken-Richtung faerbt rot:"
grep -E '^\| — \| ' "$abd_ziel" | sed -n '1p' | sed 's/^/full-smoke:   /'
grep -F -- 'Stufe ohne Deklaration' <<<"$abdr_out" | sed -n '1p' | sed 's/^/full-smoke:   /'

echo "full-smoke: OK — frisch gebootstrapptes Repo faehrt make -j gates out-of-the-box gruen (lint/build/test + docs-check + baseline-verify via Fragment-Assembly, record-gates zuletzt), Exit 0 (LH-FA-01/LH-QA-01)."
echo "full-smoke: OK — sprachloser Init (ohne --lang) faehrt make -j gates doc-only gruen (docs-check + baseline-verify, KEIN Code-Gate, kein Skelett) — --lang optional (slice-035/LH-FA-01)."
echo "full-smoke: OK — Gate-Nachweis-Kreis geschlossen: record-gates stempelt, Hash stimmt, .harness/.gitignore greift (slice-031)."
echo "full-smoke: OK — emittierter Command-Guard greift: 'go build' geblockt, 'make test' durchgelassen (bash+awk, slice-032/LH-QA-03)."
echo "full-smoke: OK — Guard-Boden GEBACKEN + blocked/*-Union: --lang go blockt go+pip, sprachlos nur pip (Boden), fail-safe nach geleertem blocked/ (slice-036/ADR-0007 NEU-H1)."
echo "full-smoke: OK — add-lang WIEDERHOLBAR (Mono-Repo): apps/api + apps/web koexistieren, make -j gates faehrt beide modul-scoped Go-Gates, Guard blockt go danach (slice-037/LH-FA-04)."
echo "full-smoke: OK — ZWEITE SPRACHE (slice-039): add-lang cpp apps/engine koexistiert mit den Go-Modulen, make -j gates faehrt die REALEN C++-Gates (cmake/ctest/clang-tidy am Host), Guard blockt cmake danach (blocked/cpp)."
echo "full-smoke: OK — GEMISCHTER ROOT (unscoped-Ziele/LH-FA-04): make test/lint/build direkt am Root mit go.mk + cpp.mk bedient beide Sprach-Fragmente (Tag-Marker app: und cpp:), keine Rezept-Ueberschreibungsmeldung, und die drei Aufrufe sind Exit 0."
echo "full-smoke: OK — ARCH-ACHSE (slice-045b/ADR-0009): add-lang go apps/hex --arch hexslice dropt das hexSlice-Layout, make -j gates UEBERSETZT+LINTET den Schichten-Code real (apps-hex build/lint); cpp+hexslice ist fail-fast Exit 2 (sprach×arch-Support, INFO-1)."
echo "full-smoke: OK — ARCH-GATE KONDITIONAL (slice-046/LH-FA-07): --arch hexslice dropt .a-check.yml + a-check.mk + arch-Fragment und make gates FAEHRT a-check real (Modul-scoped apps/hex und am Root); flache Module bekommen keines (LH-QA-01); ein verbotener Domain->Adapter-Import faerbt das Gate rot (Zaehne belegt)."
echo "full-smoke: OK — ARCH-GATE ROBUST (slice-046, Review F-1/F-2): ZWEI hexSlice-Module koexistieren (kein doppelter include, kein 'overriding recipe', beide Gates laufen), und mit gesetztem A_CHECK_IMAGE (Adopter-Override) bleibt das Gate verdrahtet und gruen."
echo "full-smoke: OK — DRITTES LAYOUT (slice-058/ADR-0010): add-lang go apps/hexagonal --arch hexagonal dropt core/port/adapter{driven,driving} in den Pfaden der Familien-Konvention (nicht das --print-config-Geruest), make -j gates uebersetzt+lintet sie real und faehrt ihr a-check mit; cpp+hexagonal ist fail-fast Exit 2. ZAEHNE mit Regel-NAMEN: core->driven = app-impurity, driving->driven = lateral-adapter."
echo "full-smoke: OK — IDEMPOTENT (slice-038): 2. Init-Lauf Exit 0, README (skip-if-present) unberuehrt, Makefile-Drift (konvergent) geheilt; sprachloser Re-Lauf prunt kein add-lang-Fragment (kein Prune)."
echo "full-smoke: OK — ROLLEN-TYPEN (slice-097/LH-FA-10): 6 kanonische Typen unter .claude/agents/ in BEIDEN Bootstrap-Varianten, je mit ihrem Namen im Kopf; das make gates des Ziels laeuft ueber ihnen gruen; der 2. Init-Lauf laesst einen adopter-geaenderten Typ unberuehrt (skip-if-present)."
echo "full-smoke: OK — QUELLEN-POINTER (slice-rules-pointer-emission-v1/MR-035/LH-FA-01): die drei Symlinks unter .claude/rules/ stehen in BEIDEN Bootstrap-Varianten, je byte-gleich auf ihre Quelle aufgeloest (AGENTS, harness/README, Regelwerk-Index der Baseline, eindeutige <tag>-Ablage); gemessen sind Existenz und Aufloesung, an der Werkzeugschicht-Ladung und an der Bestands-Behandlung misst der Go-Waechter (internal/emit/rules_test.go)."
echo "full-smoke: OK — FELDLISTE (slice-098/LH-FA-13): $FELDLISTE_REL liegt in BEIDEN Bootstrap-Varianten im geprueften Doku-Bereich, fuehrt die drei stehenden Grenz-Saetze und deckt jeden Feldnamen der real geschriebenen Span-Zeile; ein toter Verweis darin faerbt das docs-check des Ziels rot (Ortswahl belegt); ein 2. Init-Lauf heilt eine von Hand geaenderte Fassung (konvergent, die einzige Zusage des Dokuments ueber sich selbst)."
echo "full-smoke: OK — ARCHIVIERUNG IM ZIEL (ADR-0033 Festlegung 4 und 5): make archive-welle ist kein Gate und steht in keiner gates-Kette; ein Name daneben, den kein Fragment fuehrt, endet laut statt still; die zwei Sperren [untergrenze] und [haenger] halten den Aufruf auf, ueber demselben Bestand ohne sie laeuft die Operation real (Archiv + Stubs aus der vendored Vorlage), und ohne Traeger meldet das Kommando die Abwesenheit mit Exit 0."
echo "full-smoke: OK — TRAEGER-FETCH IM ZIEL (ADR-0058): im frischen Klon eines gebootstrappten Repos bleibt der Fehlt-Fall der Konsumenten unangetastet (Exit 0, nennt das Fehlende, schreibt nichts — der Fetch ist kein Prerequisite); make traeger-fetch legt den Traeger per Fetch aus dem gepinnten Release real ab, ausfuehrbar, den Digest vor der Ablage gegen die SHA256SUMS des Release verifiziert (ohne geerbte Digest-Pins, der Kanal des Adopters) (Transport am Host-curl, Docker-los, kein Docker-Bild, LH-QA-03); ein allein gesetzter, verdrehter sha256-Pin der Host-Plattform schlaegt das Manifest und bricht denselben Aufruf nach einmal Laden laut mit der Digest-Abweichung und laesst den liegenden Traeger unangetastet; der gefetchte Traeger fuehrt den Konsumenten-Aufruf real — die Archivierung laeuft ueber einer geschlossenen Welle und meldet den Vollzug mit Archiv und Stubs; und ein Unterkommando, das der Traeger nicht fuehrt, bricht den Aufruf laut mit der Argument-Sperre statt still in den Init-Pfad zu starten (ADR-0058 Festlegung 2) — der v0.1.1-Stand ohne diese Sperren startete in derselben Lage still, die Kopplung Pin zu Werkzeug-Fassung traegt der Release-Schnitt (Festlegung 2, Folgepflicht 3)."
echo "full-smoke: OK — LIFECYCLE-WECHSEL IM ZIEL: make slice-mv ist kein Gate und steht in keiner gates-Kette; der Aufruf bewegt den Slice, legt den reinen Move als eigenen Commit an (0 insertions/0 deletions gegen den Verweis-Nachzug getrennt) und zieht beide Richtungen nach — den eingehenden Praefix-Verweis der Nachbar-Datei und das praefixlose Geschwister-Ziel in der bewegten Datei; eine ADR bleibt nach der Repo-Politik des Fragments unberuehrt; ueber einem unsauberen Arbeitsbaum bricht der Aufruf ab, nennt es und bewegt nichts; ohne jeden Verweis bleibt es beim einen Move-Commit; neben einem laengeren Praefix-Namen bewegt der exakte Name genau seinen Slice; und ohne das Werkzeug bricht das Ziel laut ab, statt still auf ein fehlendes Programm zu zeigen."
echo "full-smoke: OK — COMMIT-KENNUNG IM ZIEL: .githooks/commit-msg liegt ausfuehrbar im Ziel und reist mit dem Klon, seine Aktivierung nicht — make hooks-install setzt core.hooksPath und ist kein Gate (steht in keiner gates-Kette); danach faellt ein Commit OHNE Kennung mit der Meldung der Pruefung und entsteht nicht, einer MIT Kennung geht durch, und git commit --no-verify umgeht den Traeger; die Reichweite (Umgehung, Anwesenheit-statt-Wahrheit, die von keinem Commit-Waechter pruefbare zweite Haelfte der Zusage, die mitgenommenen Werkzeug-Commits) steht im Ziel geschrieben."
echo "full-smoke: OK — KLASSE DES COMMIT-TRAEGERS (ADR-0054 Festlegung 1 und 3): der Traeger liegt skip-if-present und die Pruefung daneben konvergent — ein FREIER Pfad bekommt den Traeger des Werkzeugs (er liegt ausfuehrbar im Ziel und ruft die Pruefung daneben), ein BELEGTER bleibt Byte fuer Byte unberuehrt und der Lauf nennt Pfad und mitgelieferte Pruefung; die Drift der Pruefung heilte der naechste Lauf, die des Traegers blieb stehen."
echo "full-smoke: OK — SELBSTPRUEFUNG IM ZIEL (LH-FA-11): das gebootstrappte Repo faehrt make selbstpruefung ueber einem frischen Klon seiner selbst — der Klon traegt keinen core.hooksPath, der Aktivierungsschritt setzt ihn, danach faellt ein Commit OHNE Kennung (HEAD unbewegt) und geht einer MIT Kennung durch, und das Gate-Kommando laeuft im Klon gruen; danach gibt der Stop-Hook im Klon ein Turn-Ende ohne Commit im Default frei, haelt es streng auf und haelt einen Commit ohne Nachweis auf (ADR-0083); die Ausgaenge stehen in EINEM Lauf, das Kommando haengt an keiner gates-Kette des Ziels, und ein am Aufruf gesetzter Marker lenkt den Gate-Schritt (LH-FA-02)."
echo "full-smoke: OK — E2E-ABDECKUNG IM ZIEL: das gebootstrappte Repo erzeugt mit make e2e-abdeckung die Sicht ueber seine eigenen E2E-Stufen — eine Zeile aus der einen Stufe der mitgelieferten Selbstpruefung, mit dem Gedankenstrich statt einer geratenen Kennung und dem Ort in tools/harness/selbstpruefung.sh; es steht in make help des Ziels (dem einen Index, den ein gebootstrapptes Repo von sich aus fuehrt) und haengt an keiner gates-Kette (LH-QA-01), der zweite Lauf meldet unveraendert, ein am Aufruf gesetzter Ziel-Marker lenkt die geschriebene Datei (LH-FA-02), und eine Stufe ohne Deklaration faerbt den Erzeuger rot."
echo "full-smoke: OK — ZEILENENDEN IM KLON (ADR-0067): ein Klon des committeten Ziels mit core.autocrlf=true traegt in .harness, .claude/hooks, .githooks, harness/mk und tools/harness kein CR — der git-eigene Traeger laeuft ueber seine Shebang-Zeile, bash tools/harness/baseline-verify.sh endet mit OK, und der Command-Guard blockt das letzte Wort seiner Wortliste; der Kontrollklon mit ausdruecklich gesetztem core.autocrlf=false traegt in denselben Verzeichnissen keines und laesst dieselben Konsumenten laufen; die Restmenge ausserhalb der fuenf Verzeichnisse wird ausgegeben, nicht zugesagt. Gemessen ist der Smudge-Filter von git unter Linux, kein Windows-Lauf (LH-QA-04, Grenze der Messmethode)."

# Der E2E-Stempel je Variante (ADR-0113 Festlegungen 1 und 4): sieben committete
# Dateien .harness/state/full-smoke-passed-<variante>.key, je zwei Zeilen,
# maschinengeschrieben nach dem gruenden Ende. Der mengen-hash ist der am Gruen-Ende
# frisch gerechnete Wert des Satzerzeugers (full-smoke-varianten.sh, Modus `alle`) —
# die tmp-Repos der E2E liegen ausserhalb des Baums; die committete Stempel-Klasse
# ist Hash-Ausnahme (working-tree-hash.sh HASH_AUSNAHMEN), der eigene Schreibzug
# rotiert also keinen getragenen Vergleichswert. Kein Baum-Hash-Feld (der Wert ist
# der Vorlagen-Menge, nicht dem Baum — ADR-0113 Festlegung 1), kein Commit-SHA-Feld
# (ADR-0111 Festlegung 3: zirkulaer), kein Datumsfeld (die Chronik traegt git), die
# `varianten`-Zeile des Ein-Schluessels tritt mit ihm aus. Make committiert nicht
# (ADR-0111 Festlegung 5) — der committende Zug traegt die sieben Dateien mit ihrem
# Inhalt.
mkdir -p .harness/state
stempel_ernte="$(bash "$HIER/full-smoke-varianten.sh" alle)"
if [ "$(printf '%s\n' "$stempel_ernte" | grep -c .)" -ne 7 ]; then
	echo "full-smoke: FEHLER — die Satzerzeuger-Ernte traegt nicht die sieben Varianten der Stempel-Klasse (ADR-0113 Festlegung 1):" >&2
	printf '%s\n' "$stempel_ernte" >&2
	exit 1
fi
printf '%s\n' "$stempel_ernte" | while IFS= read -r stempelzeile; do
	[ -n "$stempelzeile" ] || continue
	printf 'variante %s\nmengen-hash %s\n' "${stempelzeile%% *}" "${stempelzeile##* }" > ".harness/state/full-smoke-passed-${stempelzeile%% *}.key"
done
echo "full-smoke: E2E-Stempel geschrieben (sieben Dateien .harness/state/full-smoke-passed-<variante>.key, ADR-0113 Festlegungen 1/4, Frisch-Rechnung am Gruen-Ende ueber dem Satzerzeuger); der committende Zug traegt die sieben Dateien mit ihrem Inhalt (ADR-0111 Festlegung 5)."
