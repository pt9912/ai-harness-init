# Review-Report: slice-full-smoke-gates-echt-gruen — 2026-11-29

**Review-Art:** Code — *wogegen* geprüft wird: gegen den Slice-Plan
(`slice-full-smoke-gates-echt-gruen`, Rest-Schnitt je 1c-Fassung je Zweig), ADR-0109 und
die Hard Rules.

**Gegenstand:** die 13 Commits je `git log --oneline 68faad88~13..68faad88` (Zweig
`slice-full-smoke-gates-echt-gruen`; LP1-Teil 1c — a-check-Host-Carrier: Emission-Tore
`DocPrintMK`/`ArchPrintMK`, `make acheck-fetch`, carrier-wählende Arch-Gate-Rezepte,
Stufen-Anhang im `full-smoke`, ci-Naht, Fall-Anlage 841/842). Stand des Bestands:
`internal/emit/archgate.go`, `harness/tools/full-smoke.sh`, `harness/sensors/acheck-fetch.md`
je `68faad88` — byte-gleich `main` auf diesen Pfaden (geprüft über
`git diff --stat 68faad88 main`).

**Skill:** `.harness/skills/reviewer.md` @ 2.3.0 · <!-- d-check:ignore (Adopter-spezifischer Skill-Pfad, existiert im Ziel-Repo ggf. nicht) -->
**Modell:** GLM (Claude-Agent-SDK, Typ `reviewer`) · **Datum:** 2026-11-29

**Eingangs-Kontext** (die Verträge, gegen die geprüft wurde):

- `docs/plan/planning/in-progress/slice-full-smoke-gates-echt-gruen.md` (§4 Rückführung
  2026-11-28/29, LP1-Teil 1c als geliefert benannt)
- [`ADR-0109`](../plan/adr/0109-gates-lauefer-docker-los-image-weg-opt-in.md) (docker-los
  Pflicht-Weg, Image-Weg opt-in)
- [`LH-QA-01`](../../spec/lastenheft.md#lh-qa-01--keine-halluzinierten-gates-f4-f5-f6),
  [`LH-QA-02`](../../spec/lastenheft.md#lh-qa-02--reproduzierbarkeit),
  [`LH-FA-01`](../../spec/lastenheft.md#lh-fa-01--repo-bootstrappen) (Stufen-Bezug der Abdeckung)
- [`MR-071`](../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md),
  [`MR-090`](../../harness/conventions/MR-090-ein-sensor-haelt-den-anker-am-commit.md), MR-014, ADR-0059, ADR-0111
- [`AGENTS.md`](../../AGENTS.md) §3 (Hard Rules; §3.6, §3.7, §3.8, §3.9)

---

## Findings

| ID | Kategorie | Befund | Quelle | Pfad | Verifizierbar | Klasse |
|---|---|---|---|---|---|---|
| F-1 | HIGH | Die emittierte modul-scoped Rezept-Auswahl macht den Carrier zum unbedingten Default: hinter `A_CHECK_CARRIER ?= .harness/state/bin/a-check` (archgate.go:93) ist `$(if $(A_CHECK_CARRIER),…)` immer truthy — docker ist nur über eine **explizit leere** Umgebungsvariable erreichbar, eine fehlende Ablage am Default-Pfad bricht mit sh-Exit 127, statt auf das Bild zurückzufallen. | ADR-0109 · Plan §4 (LP1-Teil 1c „Geliefert — der Carrier-Weg trägt dort die Zähne und die Bootstrap-Print-MK-Wege") | `internal/emit/archgate.go:93,96` · Bruchprobe an einer Rezept-Kopie unter `/tmp`: ohne env `Error 127` (`.harness/state/bin/a-check: not found`), mit leer env der docker-Zweig — kein dritter Pfad | ja — `make full-smoke` am Ziel: die gates-Züge tragen die Umgebung nicht (`harness/tools/full-smoke.sh:3225,3438,3694,3799,3919,3987,4245` — nur `DCHECK_CARRIER` angesetzt) und der sechste Arch-Gate-Zahn ebenfalls (:3533); der erste `make full-smoke`-Lauf — mit wie ohne Daemon — bricht an der Python-hexSlice-gates-Stufe | Carrier-Default ohne Existenz-Rückfall (Rezept fragt die Variable, nicht die Ablage) |
| F-2 | HIGH | Der emittierte Arch-Gate-Kommentar und die Doku-Zusagen an denselben Stellen versprechen den Rückfall in der Form, die der Code nicht hält: „wenn die Umgebung A_CHECK_CARRIER (oder die Ablage am Default-Pfad …) sie trägt; sonst bleibt der docker-Lauf der Rueffall", „der Lauf faellt auf das Bild zurueck" (archgate.go:84–88), „Binary, wenn die Ablage liegt, sonst `docker run` als Rueffall" (acheck-fetch.md:29–30), „die Bootstraps (a-check --print-mk) … fahren am a-check-Carrier" (full-smoke.sh:24–25) und die `ci.yml`-Kommentar-Naht. Die Rezept-Form hält keinen dieser Sätze: der Träger ist der `?=`-Default, nicht eine Ablage-Abfrage; und von den hexslice-Bootstrap-Aufrufen trägt nur Python hexslice und C# hexslice die Umgebung, die Trakte cpp, kotlin, java und hex2 nicht. Die Naht 763a85d6 benennt „keine Besorgungs-Zusage, die das Ziel nicht hält" — ihre Wirkung trägt die Stelle nicht. | `AGENTS.md` §3.6/§3.7 (Zusage auf das einschränken, was der Code hält) | `internal/emit/archgate.go:83–90` · `harness/sensors/acheck-fetch.md:29–32` · `harness/tools/full-smoke.sh:24–29` · `.github/workflows/ci.yml` Kommentar-Naht | nein — kein Sensor liest Kommentar gegen Rezept; Träger ist dieser Review (F-1s Lauf bricht den ersten der zugesagten Sätze empirisch) | Kommentar- und Doku-Zusage über ein Verhalten, das der Code nicht hält (Carrier-Zug ohne Ablage-Abfrage) |
| F-3 | LOW | Die Fall-Nummern 841/842 sind doppelt vergeben: `841-archgate-carrier-auswahl.sh`/`842-archprintmk-carrier-name.sh` (dieser Zug) und `841-matrix-status-exempt-wave-form-verloren.sh`/`842-kennungs-guard-adr-wave-form-verloren.sh` (slice-wave-kennungs-mechanik-v1) liegen beide in `test/mutations/`. `make mutate MUTATE_CASES='841'` meldet „nennt einen unbekannten Fall: '841'" — die Nummer allein löst nicht mehr; die Treiber-Auflösung bleibt am vollen Fall-Namen hängen. | Maintainability | `test/mutations/841-archgate-carrier-auswahl.sh` neben `test/mutations/841-matrix-status-exempt-wave-form-verloren.sh` · Probe am `mutate`-Aufruf | nein — `make mutate-greift` misst Trifft/nicht-Trägt, keine Nummer-Eindeutigkeit; Träger ist dieser Review | Mutations-Fall-Nummer doppelt vergeben (latente Wartungsfalle: Referenz „Fall 841" ist mehrdeutig) |
| F-4 | INFO | Der Beleg-Marker der Python-hexSlice-gates-Stufe (`'apps/pythonhexslice":/src:ro'`, full-smoke.sh:3239–3243) misst weiterhin die docker-Form der Rezept-Zeile: auch nach dem Anhang der Umgebung an die gates-Züge druckt die Rezept-Auswahl den Carrier-Zweig (keine `:/src:ro`-Zeile) und der Marker fehlt — dieser Satz liegt auf dem Weg, den jede F-1-Lösung durchlaufen muss. | Maintainability | `harness/tools/full-smoke.sh:3239–3243` | ja — derselbe `make full-smoke`-Lauf | Beleg-Marker misst Quell-Form der Rezept-Zeile, nicht den ausgeführten Rezept-Zweig |

## Negativbefunde

| Bereich | Ergebnis |
|---|---|
| Emission-Tore (`internal/emit/emit.go` — `printMK(ctx, ref, carrierEnvName)`, `DocPrintMK` je `DCHECK_CARRIER`, `ArchPrintMK` je `A_CHECK_CARRIER`; `DockerPrintMK` entfallen je Form; Verdrahtung `cmd/ai-harness-init/main.go` archMK/docMK) | geprüft, ohne Befund — die Haupt-Test-Quellen binden beide Tore (a-check-Zahn am Arch-Fixture, d-check-Zahn an `DocPrintMK`); Fall-842-Muster trifft die Quelle (`internal/emit/emit.go`, 1 Treffer) |
| `harness/tools/acheck-fetch.sh` (neu) + `test/acheck-fetch.bats` (4 Fälle) — Pin-Form `sha256:<64-hex>`, fail-closed vor der Ablage, ghcr.io-Härtung, Kette Index↔Manifest↔Layer je Blob-Digest, tar-Member-Extraktion, ausführbare Ablage | geprüft, ohne Befund — `bats test/acheck-fetch.bats`: 4 ok, hermetisch; die rot-Gegenproben je Fall benannt, die Ablage bleibt bei jedem Fehlfall unberührt |
| Formen-Probe je Ablage-Regel (das Skript erkennt syntaktisch: Digest-Form, Registry-Präfix, Plattform-Menge, Member-Name) — gefahrene Formen: `sha256:<63-hex>` (abgelehnt), `nur-ein-wort` (abgelehnt, Bats-Fall 1), fremdes Registry-Präfix (fail-closed-Meldung), unbekannte `ACHECK_ARCH` (Meldung nennt amd64/arm64), tagless `A_CHECK_IMAGE` (Zug per Digest, Tag ungenutzt — harmlos, in keiner Aufzählung des Diffs verkürzt) | geprüft, ohne Befund — jede Form je Bats-Fall gemessen oder am Skripttext lesend gebunden |
| Makefile-Pin-Kette — `A_CHECK_IMAGE ?=`/`A_CHECK_DIGEST ?=` = `DefaultArchImage`/`DefaultArchDigest`; `TestArchPrintMK_PinKoppeltMakefile` hält die Kopplung; die Freshness-Anlagen bleiben bei fünf Pin-Stellen, die Makefile-Grenze trägt der acheck-fetch-Sensor-Text (LH-QA-02) | geprüft, ohne Befund — `make test-go` grün (kompletter Lauf, `internal/emit` 27.5 s ok) |
| Mutations-Fälle 841/842 — MR-071: `# files:`/sed-Muster gegen den Quell-Bestand (beide Muster bestätigt, geprüft am `68faad88`-Baum); MR-090: `make mutate-greift`-Anker am Commit — Fall 841 lokal über `make mutate` gefahren (28.5 s, rot am benannten Wächter) | geprüft, ohne Befund — Fall 842 nicht im Treiber geführt; sein Muster ist an derselben Stelle und Form wie 841 bestätigt |
| `docs/user/e2e-abdeckung.md` — 49 Zeilen geändert; normalisiert (`.sh:<Nummer>` → `NNN`) byte-gleich zum Vorstand; `bats test/e2e-abdeckung.bats` grün | geprüft, ohne Befund — keine still geänderte Stufen-Deklaration (§1 Abgrenzung) |
| `ci.yml` (acheck-fetch-Schritt je `make`-Aufruf, Kommentar-Naht reformuliert) — MR-014: CI ruft nur `make`-Targets | geprüft, ohne Befund je MR-014; der Kommentar-Text zählt zu F-2 |
| Commit-Zuschnitt der 13 Züge — die Keys-Züge berühren nur `.harness/state/`; die Freshness-Anlagen je eigener Zug (Sensor-Text / Skript-Rückzug), shell-lint-Nachzug nur Fall 841, e2e-Regenerat allein | geprüft, ohne Befund |
| `harness/tools/mutate.sh` — der Zug berührt nur Kommentar-/Meldungstext der Vorbedingung; keine env-Zug-Zeilen des Treibers (Leakt-Zug-Grenze je `slice-mutate-cases-leakt-nicht-am-teillauf` beachtet) | geprüft, ohne Befund |
| Shell-Lint eng — `shellcheck harness/tools/acheck-fetch.sh test/mutations/841-…sh test/mutations/842-…sh` exit 0; `BATS_HOST=1 bash harness/tools/bats-lint.sh`: 66 test/*.bats OK (inkl. des neuen Rumpfs) | geprüft, ohne Befund |
| `harness/README.md` Zelle acheck-fetch (Werkzeuge-Tabelle, Form am dcheck-fetch-Vorbild), `.d-check.yml` exempt-targets-Eintrag | geprüft, ohne Befund |

## Summary

| Kategorie | Anzahl |
|---|---|
| HIGH | 2 |
| MEDIUM | 0 |
| LOW | 1 |
| INFO | 1 |

**Finding-Klassen dieses Laufs:** Carrier-Default ohne Existenz-Rückfall (Rezept fragt die
Variable, nicht die Ablage) · Kommentar- und Doku-Zusage über ein Verhalten, das der Code
nicht hält (Carrier-Zug ohne Ablage-Abfrage) · Mutations-Fall-Nummer doppelt vergeben ·
Beleg-Marker misst Quell-Form der Rezept-Zeile, nicht den ausgeführten Rezept-Zweig

**Sensors dieses Laufs** (ausgeführte Belege, keine Erfolgsmeldung ohne Lauf):

- `make test-go` — grün (kompletter Go-Satz, `internal/emit` ok).
- `bats test/acheck-fetch.bats` — 4 ok (hermetisch, keine Ablage bei Fehlfällen).
- `bats test/e2e-abdeckung.bats` — 17 ok (Stufen-Deklarationen byte-stabil je Ort-Regenerat).
- `shellcheck` (drei neue/berührte Skripte) exit 0; `bats-lint` 66 ok.
- `MUTATE_CASES='841-archgate-carrier-auswahl' make mutate` — 1 ok, rot am benannten
  Wächter (`TestArchGateMk_ModuleTargetTraegtCarrierAuswahl`), Vorlauf grün, 0 Befund(e);
  Beleg-Slot unberührt (Teillauf 1 von 832).
- Bruchprobe (Kopie unter `/tmp`): Rezept-Fragment `A_CHECK_CARRIER ?= …` + `$(if …)`, make
  4.4.1 — ohne env exit 127 am fehlenden Ablagepfad; mit leer env der docker-Zweig; mit
  echtem Carrier exit 0.
- `make gates` läuft im Hauptkontext parallel; dieser Report fährt keinen zweiten Voll-Lauf.

## Verdikt

**Merge-blockierend:** ja — F-1 und F-2 stehen an demselben Rezept-Zug: der erste
`make full-smoke`-Lauf bricht an der ersten HexSlice-gates-Stufe, mit wie ohne Daemon; der
LP1-Teil 1c ist so nicht liefernd. Die Stufen-Deklarationen der Abdeckung und der
Freshness-/Pin-Teil der Lieferung sind sauber je F-3/F-4-Niveau — der Bruch liegt am
Rezept-Form des Carrier-Wegs und an den Doku-Zusagen dazu.

**Übergabe:** F-1/F-2 an den Implementer (der Rest-Schnitt je `in-progress`-Rückführung
braucht einen Nachzug am Rezept-Form, nicht nur am env-Anhang); die **Finding-Klassen**
gehen in die Slice-Closure §7 und von dort in den Beobachtungs-Register-Zähler. Der Report
ist ein Lauf-Beleg (Audit: dieser Diff-Range, dieser Skill-Stand, dieses Modell, dieses
Verdikt) — er ersetzt keine Verifikation: DoD-Konformität prüft der Verifier separat
(Modul 11).
