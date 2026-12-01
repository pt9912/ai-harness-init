# Verify — slice-mutate-shard-vorlauf-serie-fuer-full-smoke-verifizierte

**Datum:** 2026-12-01 · **Verifier-Lauf**, frischer Kontext · Arbeitsbaum
`/Development/ai-harness-init-shard-vorlauf`, Zweig `shard-vorlauf`, HEAD `8cfa6e55`,
Basis `d9113ab0` · **Konsum-Branch:** `mutate/slice-mutate-shard-vorlauf-serie-fuer-full-smoke-verifizierte-de3d3e5d`
(gelesen per fetch; kein Push, kein Merge, Proben je /tmp-Kopie)

---

## Verdikte je DoD-Punkt (Plan §2)

### LP 1 — Treiber-Heal: **bestätigt**

- **Vorlauf am echten Treiber, vor der Fall-Färbung** — `make mutate
  MUTATE_CASES=305-rollenachse-ziel-verliert-rolle-fullsmoke` auf
  `git clone --no-hardlinks`-Kopie unter /tmp (`verifier-vorlauf`, HEAD `8cfa6e55`,
  Carrier `.harness/state/bin` aus dem Arbeitsbaum übertragen). Auszug:
  `mutate: Gruen-Vorlaeufe (Worker, Modus, Sekunden) … 1 full-smoke 455.24` — je
  Fall sein Voll-Vorlauf (455,24 s gemessen; Bericht nannte ~431 s, derselbe
  Größenordnungs-Befund), danach der Fall-Zug: `mutate: [w1] 305-…­ OK (2.47 s)`
  (Narrow-Zug am benannten Wächter, `-> FEHLER — Rollen-Typ fehlt rot` — der Zahn
  des Falls 305 färbt).
- **je-Fall-Form (nicht je Worker)** — `make test-bats
  BATS_TARGET=test/mutate-driver.bats` → **121 ok, 0 Fehlschläge**; darunter
  `ok 42 driver: der Voll-Vorlauf der full-smoke-Stufe faehrt JE FALL vor der
  Fall-Faerbe` (4 make-Züge über 2 Fälle, `prerun.times` je Fall) und
  `ok 43 driver: ein roter je-Fall-Vorlauf liest als Treiber-Befund dieses Falls,
  ohne den Lauf zu brechen`.
- **Konsum-Lesung selbst gelesen** (nicht übernommen): `ergebnis_schreiben`
  (`mutate-auswahl.sh:385-396`) greift `^mutate: BEFUND +$f( |$)` im Shard-Log —
  die `report_fail`-Zeile der Treiber-Klasse (`mutate.sh:787-790`) liest damit als
  Fall-BEFUND ins `mutate-ergebnis.txt`; `--stamp-keys` skippt die Treiber-Namen
  (`worker-N|vollstaendigkeit|…`) lautlos und bricht bei unlesbaren Formen
  fail-closed; `--stamp-records` stampft die Form `befund` je Fall. „BEFUND (kein
  Ergebnis im Log)" liest danach nur über `missing_n` (`merge_report`,
  `mutate.sh:2408-2450`) — ein Worker ohne Fall-Urteil.
- **Abbruch-Zahn unverändert** — `ok 41 driver: ein Worker BRICHT AB, wenn sein
  Gruen-Vorlauf in SEINER Kopie rot ist` im selben 121-Zug (Fall 192, Modus
  `test-go`, vom je-Fall-Zweig unberührt).

### LP 2 — Konsum-Nachbelegung (897/900): **nicht bestätigt — Konsum in Arbeit**

- `git fetch origin mutate/slice-…-de3d3e5d` → Branch zeigt auf `de3d3e5d`
  (identisch mit dem Keys-Zug), **`git show FETCH_HEAD:mutate-ergebnis.txt` →
  „path does not exist"**. Der Shard-Konsum läuft; das Urteil (66-Fallmenge je
  CI) steht noch nicht. Befund je Protokoll — nicht in einer Abfrage-Schleife
  gewartet.
- **Fallmenge je Code-Inhalt geprüft:** `grep -l '# files:
  harness/tools/mutate.sh' test/mutations/*.sh | wc -l` → **64**, plus die zwei
  neuen Wächter-Fälle 902/903 → **66** — deckt die behauptete Konsum-Fallmenge.

### `make gates` grün: **bestätigt**

`make gates` im Arbeitsbaum → `SKIP — der je-Check-Stempel deckt den
vollstaendigen Satz: environment-check … mutate-greift host-bin span-check` →
**Exit 0**. Darunter ist `mutate-greift` vom je-Check-Key des Endstands
(`8cfa6e55`) gedeckt — nicht erneut gefahren.

### Review + Report: **bestätigt**

Report liegt unter `docs/reviews/2026-12-01-….md` (0 HIGH / 1 MEDIUM / 1 LOW /
2 INFO; Commit `6602f44c`). Der Nachzug `51a62830` heilt MEDIUM-1 und LOW-1 am
Sensor-Text, gegen den Code geprüft:

- MEDIUM-1: der Absatz „Fälle ohne Narrow-Target" nennt die Stufe `full-smoke`
  jetzt als eigenen Absatz mit Stufen-Reichweite („der Treiber entscheidet an
  der Stufe, nicht am Narrow-Target") — die zwei Reichweiten im selben Text sind
  aufgelöst.
- LOW-1: der Absatz §stamp-records nennt die Treiber-Klasse und zieht die
  Trennung an den Konsum-Aufruf (`--qualifikator infra`). **Grenze:** die
  Option existiert (`mutate.sh:1416-1453`), aber **kein Aufrufer** im Repo
  übergibt sie heute (grep über Makefile/Workflows/docs → keine Treffer-Stelle);
  der Heal trägt die Zusage am Sensor-Text, einen Wächter auf den Konsum-Aufruf
  gibt es nicht — dieselbe Lage, die der Report beschreibt, jetzt benannt statt
  still.

### Doku-Update · Closure-Notiz · Register · Risiko-Ausgänge · Paarungen: **offen — Planner-Closure**

Plan §7 ist Platzhalter; die Closure ist Planner-Arbeit (§3.10) und steht aus.
Risiko-Ausgänge §6 sind nicht getragen. Plan-Fortschreibung siehe unten.

---

## Plan-vs-Code (beide Richtungen)

- **Plan §3 `mutate.sh`** („Vorlauf-Kante je Shard … je-Fall-Treiber-Zuordnung")
  ↔ Code: Deckung — je-Fall-Voll-Vorlauf vor der Färbe, Treiber-Befund je Fall,
  Satz ohne Ergebnis entfällt. ✓
- **Plan §3 `mutate-driver.bats` Negativ-Seite** — Plan: „Vorlauf fehlt →
  Konsum-Lauf bricht fail-closed, kein Urteil ‚BEFUND (kein Ergebnis)'". Code:
  ein **roter** Vorlauf liest als Treiber-Befund und der Lauf **fährt weiter**
  (903 entzieht genau dieses und der Wächter färbt); fail-closed bleibt am
  Konsum bei unlesbaren Formen. Die Abweichung vom Plan-Wortlaut trägt der
  Sensor-Text mit `· seit`-Anker — **am Plan steht sie nicht**.
- **Plan §3 `mutate-branch.yml`** — Plan skizziert getrennte Job-Anordnung;
  Diff trägt die Vorläufe im selben `make mutate`-Aufruf (nur Kommentar-Zeilen,
  7 Einfügungen `#`). Entspricht Review INFO-1; dokumentiert nur am Report, nicht
  am Plan.
- **Gebautes ohne Plan-Zeile:** die Zähne `test/mutations/902-…` / `903-…`
  stehen nicht in Plan §3 — sie tragen den Rot-Beleg der §3.6-Pflicht zu den
  zwei Wächtern; Grenze je Fall-Kopf benannt („geprueft ist der je-Fall-Zug,
  nicht der Konsum-Lauf-Kontext am CI").

---

## Prüfzug 2 — Zähne 902/903 rot je Anker (echter Treiber, zweite /tmp-Kopie)

`make mutate MUTATE_CASES='902-vorlauf-je-fall-stufe-inert
903-treiber-befund-bricht-den-lauf'` (je Fall eigene Kopie, je eigene Mutation):

- `mutate: ok 902-… -> driver: der Voll-Vorlauf der full-smoke-Stufe faehrt JE
  FALL vor der Fall-Faerbe rot`
- `mutate: ok 903-… -> driver: ein roter je-Fall-Vorlauf liest als
  Treiber-Befund dieses Falls, ohne den Lauf zu brechen rot`

Beide Mutationen je eigener Kopie — Attribution je Fall-Lauf, kein
Überfärben; `2 ok, 0 Befund(e)`, Vollständigkeit 2/2.

---

## Offene Punkte an Planner / Architect

1. **LP-2-Nachbelegung** — die Fälle 897/900 und die übrige je-kein-Ergebnis-Menge
   stehen je Konsum-Ende aus; ein Fall, der weiterhin „kein Ergebnis im Log"
   endet, ist §5/LP 2 namentlich zu benennen, nicht still. Der Konsum-Branch
   bleibt stehen, bis das Urteil gelesen ist.
2. **Branch-Löschung** — der Verifier-Aufruf enthält „kein Push (nur fetch)";
   die Ablage-Regel (§CI-Branch) verlangt die Löschung von
   `mutate/…-de3d3e5d` nach der Lesung. `git ls-remote` nennt **keine älteren**
   Branches desselben Slice; die Löschung des einen trifft der Folge-Lauf mit
   Push-Recht, nachdem `mutate-ergebnis.txt` gelesen ist.
3. **Plan-Fortschreibung je Closure-Übergabe** — Negativ-Seite §3 (Treiber-Befund
   statt fail-closed-Abbruch) und Job-Anordnung (Vorläufe im Konsum-Aufruf) sind
   am Plan noch nicht fortgeschrieben; beides trägt der Sensor-Text/Work­flow-
   Kommentar schon.
4. **Architect-Übergabe je ADR-0120** — Review INFO-2: die je-Fall-Stufen-Vorlauf-
   Verbreiterung ist am ADR-Schnitt deklariert, nicht still; die Annahme (Festlegung
   oder Folge-ADR) steht aus.
5. **Risiko-Ausgänge §6** — Laufzeit-Risiko jetzt **gemessen** (455,24 s je
   full-smoke-FallVorlauf, Teillauf mit 1 von 65 Stufen-Fällen); ob die
   Shard-Jobs die Grenze tragen, entscheidet der Konsum-Lauf selbst (66 Fälle,
   Shards) — Ausgang je Closure.
6. **LOW-1-Rest** — die `--qualifikator infra`-Kopplung trägt kein Wächter und
   kein heutiger Aufrufer; ein künftiger Konsum-Aufruf, der sie auslässt, liest
   weiterhin ohne Grund-Trennung am Record. Grenze ist am Sensor-Text benannt —
   ein Carveout wird nicht behauptet.

## Negativbefunde (geprüft, ohne Befund)

- §3.7 je neuen Kommentar-Block (Treiber, Wächter, Fall-Köpfe, Workflow):
  Zusage/Grenze mit Sensor-Verweis und `· seit`-Anker, kein Chronik-Träger.
- MR-071: beide Zähne griffen am echten Treiber — die Anker (= "full-smoke" ],
  10-space-`continue`) trafen den Quell-Bestand; Abbruch-Vorlauf-Zahn (Fall 192)
  grün im 121-Zug.
- Keys: 6 je-Check-Keys im Range (de3d3e5d, 8cfa6e55), Deckung je
  `make gates`-SKIP bestätigt; `mutate-greift` unter dem gedeckten Satz.
