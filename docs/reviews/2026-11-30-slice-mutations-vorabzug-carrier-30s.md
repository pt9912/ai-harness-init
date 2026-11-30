# Review-Report: slice-mutations-vorabzug-carrier-30s — 2026-11-30

**Review-Art:** Code — geprüft wird der Diff gegen Slice-Plan, ADRs und Hard Rules.

**Gegenstand:** Range `a0f3020b..2c32ec79` · Commits `53a125c4` (Carrier-Vorabzug,
Fall-Anlage 877, Wachen, CI-Carrier) und `2c32ec79` (je-Check-Keys je
ADR-0111-Muster). Arbeitsbaum `/Development/ai-harness-init-vorabzug`, Zweig
`slice-mutations-vorabzug-carrier-30s`, HEAD = `2c32ec79`.

**Skill:** `.harness/skills/reviewer.md` @ 2.3.0 ·
**Modell:** Claude Code (claude-opus-4-6) · **Datum:** 2026-11-30

**Eingangs-Kontext** (die Verträge, gegen die geprüft wurde):

- Slice-Plan `docs/plan/planning/in-progress/slice-mutations-vorabzug-carrier-30s.md`
- ADR-0109 (Carrier docker-los), ADR-0116 (je-Fall-Rot-Stempel), ADR-0111
  (committed je-Check-Keys), ADR-0120 (Basis-Zug je Lauf)
- LH-QA-01, LH-QA-02 · MR-017, MR-071, MR-090
- `AGENTS.md` §3 (Hard Rules) ·
  `v7.0.0` · `regelwerk/modul-05-planning-harness.md`,
  `regelwerk/modul-08-agentenrollen.md`, `regelwerk/modul-10-review-harness.md`

---

## Findings

| ID | Kategorie | Befund | Quelle | Pfad | Verifizierbar | Klasse |
|---|---|---|---|---|---|---|
| F-1 | LOW | Plan §1 und §3 nennen die Probe-Instanz der Carrier als `--version`-Form; der Code und die Sensor-Doku messen `--help` (Begründung im Code-Kommentar: die Binaries kennen `--version` nicht — am realen Binary nachgemessen, beide antworten auf `--help` mit Exit 0). Der Plan-Text bleibt unstreichbar ungeändert und friert bei der Closure mit einer Probe-Form ein, die der Lauf nicht fährt. | Slice-Plan §1/§3 | `docs/plan/planning/in-progress/slice-mutations-vorabzug-carrier-30s.md` gegen `harness/tools/mutate.sh` (Kommentar über `carrier_vorabzug`) | nein — kein Gate liest Plan gegen Code | Plan-Wortlaut und Code-Messform auseinander |
| F-2 | LOW | Der Kommentar über der Vorabzug-Funktion zitiert als Sensor „driver: der Carrier-Vorabzug bricht je Form ab (fehlt · nicht ausfuehrbar · Probe schweigt), bevor der Basis-Vorlauf make ruft" — dieser Name trägt wörtlich keinen Test in `test/mutate-driver.bats` (`grep -c 'der Carrier-Vorabzug bricht je Form ab'` → 0); die Form-Wachen heißen „… bricht an 'fehlt' ab, bevor Beleg-Entwertung …", der Ordnungs-Zug heißt „… bricht ab, BEVOR der Basis-Vorlauf make ruft". Ein Leser, der dem Zitat folgt, findet keinen Test. | `AGENTS.md` §3.7 (Sensor-Anker am Zitat) | `harness/tools/mutate.sh`, Kommentar über `carrier_vorabzug` | nein — `make comment-claims` Check (b) hält genannte Testnamen nur in Blöcken mit Behauptungs-Schlüsselwort; dieser Block trägt keins | zitierter Sensor-Name ohne wörtliches Ziel |
| F-3 | LOW | Der Slice-Plan liegt in `in-progress/` mit aktivem Zweig, `Verantwortlich:` steht unverändert auf `—`. Modul 5 setzt das Feld am Übergang `open→next` — für einen parallelen Lauf Person und Zweig — sonst kann die Ablage den Lauf der Arbeit nicht zuordnen. | `v7.0.0` · `regelwerk/modul-05-planning-harness.md` §Lifecycle als State Machine | `docs/plan/planning/in-progress/slice-mutations-vorabzug-carrier-30s.md` | nein — „Ein Sensor prüft das Feld nicht; es ist Deklaration" (Bestand der Baseline) | Verantwortlich-Feld nicht gesetzt beim in-progress-Übergang |
| F-4 | INFO | Die neuen Leer-Mengen-Zusicherungen der drei Form-Fälle binden nur mittelbar: unter Fall 877 scheitert jeder von ihnen schon an der Status-Assertion, bevor die Leermann-Mengen (leeres `$TL_ROOT/tmp`, leerer `probe.log`) geprüft werden — kein Fall im Bestand kippt die Stationen-Reihenfolge isoliert, sodass nur diese Assertion rot färbt. Die Positiv-Sonde (mktemp/tar-Zeilen in `probe.log`) trägt der Grün-Pfad-Test derselben Block-Gruppe, nicht derselbe Test. | `AGENTS.md` §3.6 | `test/mutate-driver.bats`, Tests 1–4 der Block-Gruppe „Carrier-Vorabzug" | ja — ein Mutations-Fall, der die Stations-Reihenfolge isoliert kippt (Isolationskopie vor dem Abbruch, ohne Entzug des Aufruf-Zugs), würde die tmp-Assertion selbst rot färben; er liegt im Bestand nicht | Leer-Mengen-Zusicherung mit Sonde im Nebenlauf |
| F-5 | INFO | ADR-0120 trägt `Status: Accepted` im Kopf; die Geschichte-Tabelle zeichnet allein die Proposed-Zeile vom 2026-11-29 — der Accept-Zustand hat dort keinen Träger. Bestand aus der Merge-Welle, von diesem Diff nur referenziert; §3.4 verbietet das Nachrüsten der Datei, die Lücke ist damit dauerhaft (Korrektur nur als neue ADR). | `AGENTS.md` §3.7 (Zustandsfeld) | `docs/plan/adr/0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md` §Geschichte | nein | Accept-Zustand ohne Geschichte-Zeile |

## Bruchproben (in Kopien am Arbeitsbaum, zurückgesetzt, `git status` danach sauber)

- **Sed-Anker von Fall 877** (`^  carrier_vorabzug$`): trifft die Quell-Zeile in
  `harness/tools/mutate.sh:2365` — MR-071-Anlage bestätigt.
- **Grün-Nachbau:** `bats --filter 'Carrier-Vorabzug' test/mutate-driver.bats`
  → 5/5 ok im unmutierten Baum.
- **Entzug (Fall-877-Form):** dieselbe Filter-Auswahl nach `sed -i` → Tests 1–4
  rot (`[ "$status" -eq 4 ] failed`), Test 5 rot an der ausgebliebenen
  ok-Zeile — der benannte `# expect:`-Sensor von Fall 877 (Test 4) färbert
  rot; Fall 877 trägt.
- **Exklusivitäts-Gegenprobe (Skill-Zeile „Mutations-Fall nennt einen Test,
  die Mutation färbt mehrere"):** `skip` ausschließlich in Test 4, Mutation
  weiter angewandt → Tests 1–3 und 5 bleiben rot (struktureller Nebeneffekt
  der gemeinsamen Quelle). Test 4 bindet etwas Eigenes, was die mitgefärbten
  nicht tragen: die make.log-Assertion (der Basis-Vorlauf sieht bei totem
  Carrier kein `make`). Der Fall-Kopf behauptet keine Exklusivität — kein
  Befund nach der Skill-Zeile.
- **Real-Binaries:** `d-check --help` (Exit 0, 2855 Zeichen) und
  `a-check --help` (Exit 0, 768 Zeichen) — der fail-closed Vorabzug greift
  nicht gegen einen gesunden Host-Lauf.

## Negativbefunde

| Bereich | Ergebnis |
|---|---|
| `harness/tools/mutate.sh` — Vorabzug-Funktion (Existenz · Ausführbarkeit · Probe, Exit-4-Klasse getrennt, Stationen-Reihenfolge vor Beleg-Lesung/Entwertung/Isolationskopie/Basis-Vorlauf, Position vor Fall-Selektion und Beleg-Übersprung) | geprüft, ohne Befund |
| `test/mutate-driver.bats` — die fünf neuen Tests (drei Form-Fälle, Ordnungs-Zug, Grün-Pfad) samt `carrier_stubs`-Nachzug an den vier Treiber-Fixturen | geprüft, ohne Befund — 5/5 grün nachgemessen |
| `test/mutations/877-…` — Anlage (MR-071-Sed-Anker, `# files:`-Menge, `# verify: test-bats`, Ordnung im Fall-Kopf) | geprüft, ohne Befund — Entzug färbt rot (Bruchprobe oben) |
| CI-Verdrahtung — `mutate.yml` legt beide Carrier (`dcheck-fetch`, `acheck-fetch`) vor dem einzigen `make mutate`-Schritt ab und setzt beide Carrier-Env-Zeilen; `mutate-branch.yml` legt beide Carrier bereits (Bestand). Treiber-Züge 842/844/1021/1584 setzen beide Pfade je Zug | geprüft, ohne Befund |
| Grenze als Grenze — die Fassungs-Grenze („veraltetes Binary am richtigen Pfad geht durch"; ADR-0109-Fetch trägt die Digest-Kette) in `harness/sensors/mutate.md` und der Isolationskopie-Ortsregel (Färbung am Nachbau, „Der Lauf im ZIEL … trägt der reale Mutations-Lauf … nicht dieser Fall" im Fall-Kopf, „`make <modus>` in der Isolationskopie" im Sensor-Text) | geprüft, ohne Befund — beide sind als Grenze benannt, nicht verdeckt |
| DoD-2 (Grün-Pfad schaltet keinen Zahn um) — Test 5 misst ok-Ausgang UND die mktemp/tar-Isolationsspur weiter | geprüft, ohne Befund |
| Push-Status — Zweig nur lokal, `origin/main` bleibt auf `078a37de`, kein `push` der Slice-Arbeit | geprüft, ohne Befund |
| `make gates` am Ende des Laufs — Fast-Pfad SKIP über den je-Check-Keys, der Satz deckt 12/12 Checks (ADR-0108 Festlegung 3); die sechs frischen Keys stammen aus `2c32ec79` selbst (TEILDRIFT je ADR-0108) | geprüft, ohne Befund |

## Summary

| Kategorie | Anzahl |
|---|---|
| HIGH | 0 |
| MEDIUM | 0 |
| LOW | 3 |
| INFO | 2 |

**Finding-Klassen dieses Laufs:** Plan-Wortlaut und Code-Messform auseinander ·
zitierter Sensor-Name ohne wörtliches Ziel · Verantwortlich-Feld nicht gesetzt
beim in-progress-Übergang · Leer-Mengen-Zusicherung mit Sonde im Nebenlauf ·
Accept-Zustand ohne Geschichte-Zeile

## Verifikations-Status des Implementer-Berichts

- **`make gates` Exit 0 / TEILDRIFT je ADR-0108** — am Fast-Pfad bestätigt
  (SKIP über den Key-Satz von `2c32ec79`); der volle Frisch-Lauf selbst
  fährt vom Reviewer nicht wieder — Verifier-Scope (Modul 11).
- **Fall 877 rot gesehen** — selbst geführt und bestätigt (Bruchproben oben).
- **Bats 794/794, Go-Unit grün, mutate-greift 862/862** — als je-Check-Key-
  Stempel übernommen, nicht frisch wiederholt; die neue Block-Gruppe ist
  5/5 grün nachgemessen und der Sed-Anker direkt gegen den Quell-Bestand
  bestätigt.
- **`make mutate-auswahl` Fehler 10 (CI-Branch), nicht gepusht** — Zweig
  nachgewiesen nur lokal; konsistent.
- **Benannte Grenze** — als Grenze korrekt benannt, kein Befund verdeckt
  (Negativbefund-Zeile Grenze).

## Verdikt

**Merge-blockierend:** nein — kein HIGH, kein MEDIUM. Die drei LOW-Findings
(F-1 Plan-Wortlaut, F-2 Zitat-Name, F-3 `Verantwortlich:`) tragen ihre
Nachzugs-Pflicht an die Slice-Closure: F-1 und F-3 sind am Plan zu richten,
bevor er nach `done/` wandert (Planner-Seite); F-2 am Kommentar, sofern der
Implementer-Nachzug sie fährt.
