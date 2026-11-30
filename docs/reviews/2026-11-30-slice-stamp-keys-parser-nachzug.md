# Review-Report: slice-stamp-keys-parser-nachzug — 2026-11-30

**Review-Art:** Code — geprüft gegen den nachgetragenen Slice-Plan
`docs/plan/planning/in-progress/slice-stamp-keys-parser-nachzug.md` (Commit
`8329126c` auf `main`, byte-identische Kopie `f7351ec2` im Arbeitsbaum),
ADR-0116 (Festlegungen 3/4/5), ADR-0111, MR-071, MR-090, `AGENTS.md` §3.

**Gegenstand:** Commit-Range `ae0350f1..db2a946f` auf Zweig
`slice-stamp-keys-parser-nachzug`, Arbeitsbaum
`/Development/ai-harness-init-stampkeyfix` — Parser-Skip in
`harness/tools/mutate.sh`, Anlagen
`test/mutations/877-stamp-keys-kopf-zeilen-skippen.sh`,
`878-stamp-keys-exzert-zeile-skippt.sh`, `879-stamp-keys-treiber-befund-skippt.sh`,
drei Wächter-Fälle in `test/mutate-keys.bats`, Doku-Nachzug in
`harness/sensors/mutate.md`, je-Check-Keys `376d10dd`/`db2a946f`.

**Skill:** `.harness/skills/reviewer.md` @ Version 2.3.0 ·
**Modell:** GLM (Claude-Code-Reviewer-Lauf) · **Datum:** 2026-11-30

**Eingangs-Kontext:** der oben genannte nachgetragene Plan; ADR-0116
(`.harness/baseline/v7.0.0` · `docs/plan/adr/0116-mutations-rot-stempel-je-fall.md`),
ADR-0111, ADR-0120, MR-071, MR-090; `AGENTS.md` §3; Regelwerk-Module 1/5/8/10
(`.harness/baseline/v7.0.0` · `regelwerk/*.md`).

**Besonderheit:** der Plan steht der Implementation nach (State-Machine-Verletzung
vom Kopf des Plans selbst benannt). Jede Plan-Zusage ist darum doppelt gegen das
Gemessene gehalten — die Findings unten nennen, wo der Plan nur beschreibt oder
das Gemessene falsch beschreibt.

---

## Findings

| ID | Kategorie | Befund | Quelle | Pfad | Verifizierbar | Klasse |
|---|---|---|---|---|---|---|
| F-1 | MEDIUM | LP3 verspricht im Sensor `§stamp-keys-Konsum` die Grenze „Fall-Datei mit Treiber-Stamm liest der Stempel nicht" — der Nachzug trägt dort nur Fall-Liste und den ohne-Urteil-Bruch; die Stamm-Grenze steht allein im Code-Kommentar und im Plan. `grep -n 'unentscheidbar\|Treiber-Stamm\|liest der Stempel nicht' harness/sensors/mutate.md` → 0 Treffer. | Slice-Plan §2 LP3 · `harness/conventions.md` (Sensor-Muster „Grenze ungenannt wäre die Zusage zu viel") | `harness/sensors/mutate.md` ~562–571 | ja — grep; kein Gate liest die Grenze (docs-check-host prüft nur Verweise) | Benannte Grenze fehlt in der Sensor-Doku (LP3-Teil-Zusage nicht erfüllt) |
| F-2 | MEDIUM | Der Exzert-Kommentar sagt, ohne den Zweig erzeuge die Zeile „eine doppelte Bestimmung aus dem Protokoll des Treibers"; Bruchprobe (Fall 878 aktiv) zeigt den tatsächlichen Bruch: `stamp-keys: ABBRUCH — unlesbare Result-File-Zeile:     \| mutate: ok …` — eine doppelte Bestimmung ist unerreichbar, `$re_host` ist an `^` verankert. Dieselbe unwirkliche Form trägt der Fall-878-Kopy-Kommentar („gelesen waere sie eine doppelte Bestimmung") und die Wächter-Kopfliste („die Worker-Exzert-Zeile schreibt statt zu skippen" — sie bricht laut, sie schreibt nicht). Die tatsächliche Funktion des Skips — keine laut-Brüche über echten Exzerpt-Zeilen — steht nirgends. | `AGENTS.md` §3.7 · §3.6 | `harness/tools/mutate.sh:1426` · `test/mutations/878-stamp-keys-exzert-zeile-skippt.sh:5` · `test/mutate-keys.bats:287` und `:40` | ja — Bruchprobe dokumentiert unten; kein Gate liest Kontrafakte | Kommentar trägt ein falsches Kontrafakt statt der tatsächlichen Wirkung |
| F-3 | LOW | Der Plan behauptet, den vorgewiesenen Bestand zu beschreiben (§3), nennt aber die Namen-Klasse `zeitschraenke` — der Treiber emittiert sie nicht; die Klasse heißt `zeitschranke` (`report_fail "zeitschranke"`). Code, Sensor und Fall-879 tragen den Singular; nur der Plan weicht. | Maintainability · Slice-Plan §1/§2-LP1 | `docs/plan/planning/in-progress/slice-stamp-keys-parser-nachzug.md:59` · `harness/tools/mutate.sh:1835` | ja — grep | Rückgefüllter Plan beschreibt den Bestand falsch (Namen-Klassen-Liste) |
| F-4 | LOW | Der Fix skippt Treiber-BEFUND-Zeilen vor der Auflösung, und der Test behält sein Fixture (`vollstaendigkeit`): sein Name sagt „eine BEFUND-Zeile, die keinen Fall loest, bricht", aber die Zeile erreicht die Auflösung nie — gemessen ist der ohne-Urteil-Bruch („trägt keine Fall-Urteil-Zeile"). Die Auflösungs-Zusage misst stattdessen die zweite Hälfte des Tests 16 (`999-fremd` → „loest nicht gegen test/mutations/ auf") — kein Deckungsloch; Name und Gemessenes sind dennoch auseinandergetreten (§3.6: der Name behauptet die Eigenschaft über einer anderen Messung). | `AGENTS.md` §3.6 | `test/mutate-keys.bats:272` | ja — Bruchprobe 879 zeigt den neuen Bruch-Ort vor der Auflösung | Test-Name behauptet überholte Mechanik nach Fixture-Umnutzung |
| F-5 | INFO | `make mutate-auswahl` sieht die drei Fall-Anlagen in seiner Range nie (sie liegen in `ae0350f1` vor dem Claim-Commit `8329126c`/f7351ec2; Auswahl lief Exit 0 mit „0 Fall/Faelle") — der automatisierte Teillauf-Rot-Zug nach ADR-0116 Festlegung 3 läuft für diesen Slice nicht, und der Plan nennt in §6 nur den fehlenden Claim-Commit/Abbruch-Zug, nicht die leere Auswahl. Der Rot-Beleg ist stattdessen handgefahren an dem Wächter. | ADR-0116 Festlegung 3 · Slice-Plan §6 (Risiko 3, unvollständig) | `test/mutations/877…879` vor `8329126c` | nein — kein Sensor hält die Range-Deckung; der Beleg liegt in diesem Report (Rot-Züge je Fall unten gefahren) | Mutations-Range eines Slice sieht die Anlagen, die dem Claim-Commit vorangehen, nicht |

## Bruchproben (Belege zu F-2, F-4, F-5 und den Rot-Zügen)

Alle Proben im Arbeitsbaum mit nachfolgendem `git checkout -- harness/tools/mutate.sh`;
Endstand clean.

1. **Je Fall rot am benannten Wächter** — Mutation aktiv, Einzellauf `bats test/mutate-keys.bats -f <Benannter>`:
   - 877: `not ok 1 … Kopf-, Fortschritts- und Summen-Zeilen des Vollaufs skippen…`
   - 878: `not ok 1 … die eingerueckte Worker-Exzert-Zeile skippt…`
   - 879: `not ok 1 … eine Treiber-BEFUND-Zeile mit einem Namen des Treibers skippt…`
   Positiv unmutiert: 29/29 ok.
2. **Parser-Bruchform je Mutation** (Probe-Fixtur unter `/tmp/stamp-probe`): 877 →
   `ABBRUCH — unlesbare Result-File-Zeile: mutate: 2 ok, 0 Befund(e)`; 878 →
   `ABBRUCH — unlesbare Result-File-Zeile:     | mutate: ok 7-ziel …` (Beleg F-2: laut-Bruch,
   nicht doppelte Bestimmung, nicht Schreiben); 879 → `ABBRUCH — die Fall-Kennung 'worker-1'
   loest nicht gegen test/mutations/ auf` (Beleg F-4: der Treiber-Name bricht — über die
   Lesung, nicht an der Auflösung ohne Skip).
3. **Exklusivitäts-Gegenprobe** (Skill: färbt die Mutation mehrere?): Vollauf-Datei je
   Mutation — 877 färbt benannten Test + Test „Exzert-Zeile skippt"; 878 färbt benannten
   Test + Test „fehlendes, leeres oder unlesbares Result-File"; 879 färbt benannten Test +
   Test „BEFUND-Zeile, die keinen Fall loest". Jeder neue Fall bindet seine eigene
   Zeilen-Form (877: Fortschritts-/Summen-/Kopf-Zeilen zwischen Urteilen; 878: eingerückte
   Urteils-Zeile; 879: Treiber-BEFUND-Zeilen unter Urteilen); kein Fall-Kopf behauptet
   Exklusivität — struktureller Nebeneffekt gemeinsamer Fixture-Formen, kein Befund.

## Negativbefunde

| Bereich | Ergebnis |
|---|---|
| Parser-Skip-Formen (LP1) | geprüft, ohne Befund — drei Klassen je Bruchprobe rot am richtigen Grund; laut bleibende Formen (unbekannte Zeile → „unlesbare", unresolvierbarer Fall-Name → „loest nicht auf") je Messung in Test 12 und Test 16 belegt; der Kopf-Bruch `fall: unbound variable` ist weg (Kopf-Zweig `continue` vor dem Urteils-Block; Zeilen ohne Form brechen laut im `else`) |
| MR-071-Fall-Anlagen (LP2) | geprüft, ohne Befund — `grep -cF` je sed-Anker gegen den Quell-Bestand: `^mutate: ]`, `== "    | "* ]`, `if [[ "$fall" =~ $re_treiber ]]; then` → je 1 Fund |
| Wächter-Bindung je Fall (LP2, Rot-Zug je ADR-0116 Festlegung 3) | geprüft, ohne Befund — je Teillauf-Rot-Zug rot belegt (Bruchprobe 1); Beleg form ist hier handgefahren (F-5) |
| Schreibverhalten (ADR-0116 Festlegung 5) | geprüft, ohne Befund — ok schreibt, BEFUND entzieht, Treiber-/Skip-Formen schreiben und entziehen nicht, Brüche vor dem Bestand (Test 10: „ohne den Bestand anzutasten") |
| Sensor-Zusage vs Code (LP3, Fall-Liste/ohne-Urteil-Bruch) | geprüft ohne Befund abgesehen von F-1 — die getragene Aussage deckt sich mit der Lesung; Testanzahl 29 der DoD bestätigt |
| `make gates` | Exit 0 — TEILDRIFT, `docs-check-host` frisch (3195 Dateien, 0 Befunde), übrige Checks je-Check-Key-gedeckt; Stempel `db2a946f` greift |
| ADR-0120-Bezug | geprüft, ohne Befund — der Grün-Vorlauf ist vom Diff unberührt; der `stamp-keys`-Zug liest nur Result-Files |
| Kommentar-Klassen der neuen Kommentar-Blöcke | geprüft ohne Befund abgesehen von F-2 — Kopf-Kommentar-BLOCK über der Lesung trägt Grenze/Zusage in Indikativ über den Zustand |

## Summary

| Kategorie | Anzahl |
|---|---|
| HIGH | 0 |
| MEDIUM | 2 |
| LOW | 2 |
| INFO | 1 |

**Finding-Klassen dieses Laufs:** Benannte Grenze fehlt in der Sensor-Doku
(LP3-Teil-Zusage nicht erfüllt) · Kommentar trägt ein falsches Kontrafakt statt
der tatsächlichen Wirkung · Rückgefüllter Plan beschreibt den Bestand falsch
(Namen-Klassen-Liste) · Test-Name behauptet überholte Mechanik nach
Fixture-Umnutzung · Mutations-Range eines Slice sieht die Anlagen, die dem
Claim-Commit vorangehen, nicht

## Verdikt

**Merge-blockierend:** nein — kein HIGH; die zwei MEDIUM sind vor dem Merge zu
klären (F-1: die LP3-Grenze in `§stamp-keys-Konsum` nachtragen; F-2: Kontrafakt
gegen die tatsächliche Wirkung berichtigen — drei Stellen, ein Muster). F-4 und
F-5 können in denselben Nachzug oder in die Closure §7.

**Retrospektiver Plan — Stellen, an denen er schwächer ist als ein vorab
geschriebener:**

1. **§1/DoD LP1 beschreiben falsch, was sie vorgeben zu beschreiben** — der Plan
   liest sich als Bestandsaufnahme, trägt aber eine Namen-Klasse
   (`zeitschraenke`), die der Bestand nicht hat (F-3): genau die Gefahr der
   Rückfüllung, nicht behoben durch den Ehrlichkeits-Block.
2. **LP3 verspricht eine Grenze, die der Diff nicht liefert** (F-1) — ein vorab
   geschriebener Plan hätte den nachziehenden Lauf an die Grenze gebunden, statt
   den Bestand nachträglich als erfüllt zu deklarieren.
3. **LP2's Rot-Zug hat keinen automatisierten Träger** (F-5) — die DoD verlangt
   den Teillauf-Rot-Zug je Fall, aber die Range-Mechanik sieht die Anlagen nie;
   ein vorab geschriebener Plan hätte die Anlagen vor oder im Claim-Commit
   angelegt. Die DoD-Zeile bleibt dadurch eine Behauptung, deren Beleg außerhalb
   jedes Sensors liegt — hier im Report nachgefahren.
4. **§4 Trigger/§3 Plan-Tabelle sind rein deskriptiv** („beschreibt den
   vorgewiesenen Bestand, nicht einen künftigen") — der Verifier sollte DoD
   gegen das Gemessene halten, nicht gegen die Tabelle; die Tabelle trägt keine
   Bindung, die ein vorab Plan hätte tragen können.

**Übergabe:** Findings an den Implementer (Rückkante Review → Plan bei F-3);
die Finding-Klassen gehen in die Slice-Closure §7 und von dort in den Zähler.
DoD-/Spec-Konformität prüft der Verifier separat — dieser Report ersetzt keine
Verifikation.
