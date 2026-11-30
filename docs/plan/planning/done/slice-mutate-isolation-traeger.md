# Slice slice-mutate-isolation-traeger: Die Isolation trägt den Carrier je Kopie — die je-Check-Keys bleiben draußen

**Lifecycle:** Der Zustand dieses Slice ist das Verzeichnis, in dem diese
Datei liegt — eines von `open/`, `next/`, `in-progress/`, `done/`. Er
wechselt nur durch `git mv`, siehe
Baseline-Regelwerk `modul-05-planning-harness.md` §Lifecycle als State Machine.
Übernimmt ein anderer Slice den Gegenstand oder entfällt er, geht diese Datei
aus `open/` oder `next/` nach `done/` — §7 nennt in der Zeile `Gegenstand:`
Kennung oder Grund, die Liefer-Punkte der DoD bleiben leer
(§Ein Slice, dessen Gegenstand ein anderer übernimmt).

**Welle:** ohne Welle ([`MR-016`](../../../../harness/conventions.md#mr-016--welle-oder-nicht-und-wo-wellenlose-arbeit-geführt-wird): **Bündel?** Nein — Treiber-Schritt, Wache und Sensor-Doku landen zusammen oder gar nicht, es gibt kein mitlandendes Stück. **Gemeinsames Closure-Kriterium?** Nein — jedes denkbare wäre die Abschrift der DoD. **Reaktiv oder gewollt?** Reaktiv — Auslöser ist der gemessene Erstlauf-Befund, kein Fähigkeits-Wunsch.)

**Bezug:** [`LH-QA-01`](../../../../spec/lastenheft.md#lh-qa-01--keine-halluzinierten-gates-f4-f5-f6) (die Fall-Ebene der Messmethode, deren Erstlauf an der Isolation blockiert ist),
[`LH-QA-02`](../../../../spec/lastenheft.md#lh-qa-02--reproduzierbarkeit) (der Carrier als docker-loser Host-Träger, [`ADR-0109`](../../adr/0109-gates-lauefer-docker-los-image-weg-opt-in.md)),
[`ADR-0035`](../../adr/0035-beleg-statt-lauf-und-die-bezugsmenge-des-schluessels.md) Festlegung 3 (kopierte Pfade ⇄ Beleg-Schlüssel),
[`ADR-0116`](../../adr/0116-mutations-rot-stempel-je-fall.md) (Rot-Stempel je Fall, je-Check-Keys),
[`MR-071`](../../../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md),
[`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit)

**Berührte Spec-Stellen:** `—` — der Treiber, seine Anlage und die Sensor-Doku tragen keine Spec-Kennung ([`spec/spezifikation.md`](../../../../spec/spezifikation.md) nennt `make mutate` nur an der RTM-Zeile; der Slice ändert keine ihrer Zusagen). Der Verweis zeigt **aufwärts**: Die Spec nennt diesen Slice nie — hier ist er nicht genannt.

**Verantwortlich:** pt9912 (Zweig slice-mutate-isolation-traeger)

**Autor:** Planner (Rolle Planner). **Datum:** 2026-11-30.

---

## 1. Ziel und Abgrenzung

**Ziel:** Die Mutations-Isolation legt die zwei Carrier-Pfade
(`.harness/state/bin/d-check` und `.harness/state/bin/a-check` — dieselben
Pfade, die der Carrier-Vorabzug des Treibers und je Stufe die Gates-/Stufen-Züge
lesen) **je Worker-Kopie** ab,
so dass der Basis-Zug und die Stufen-Züge der Kopie den Träger lesen, den ihr
die Isolation entzogen hat; die je-Check-Keys
([`ADR-0116`](../../adr/0116-mutations-rot-stempel-je-fall.md)) bleiben
ausgeschlossen.

**Herkunft (gemessener Befund, Erstlauf-Kanal des Claims
`slice-mutations-full-smoke-faerbe-lauf`, in-progress):**
`ISOLATION_EXCLUDES=(./.harness/state)` (`harness/tools/mutate.sh`, die
Ausschluss-Menge der Isolationskopie) schließt den ganzen Laufzustand aus —
die Kopien trugen weder Carrier noch je-Check-Key-Ablage. Die 65
`# verify: full-smoke`-Fälle fielen je Kopie am Gates-Zug („Kotlin-Gate
kaputt", Verdikt „AUSGANG BAUM"), während derselbe Baum direkt (`make
full-smoke`, `make full-smoke-host`) am Stand `09b408d3` zweimal Exit 0 fuhr —
Ursache kopie-seitig, nicht baum-seitig. Der Erstlauf (862 Fälle, 10 Worker)
kam nie über den Basis-Zug hinaus: 0 gefärbt, 0 Stempel.

**Getroffene Form-Wahl: (ii) — der Carrier wird je Kopie gesondert abgelegt.**

- *(i)* `.harness/state/bin` aus `ISOLATION_EXCLUDES` nehmen, wäre eine
  Ausnahme in der Ausschluss-Menge — aber tar kann ein Verzeichnis nicht
  teilweise ausschließen: die Keys kämen je Kopie mit (stempeln/entwerten
  dort, [`ADR-0116`](../../adr/0116-mutations-rot-stempel-je-fall.md)), und
  nach [`ADR-0035`](../../adr/0035-beleg-statt-lauf-und-die-bezugsmenge-des-schluessels.md)
  Festlegung 3 müsste der Carrier mit kopiert werden — er ist kein
  Repo-Quell-Pfad, sondern ein fetched Weg; im Beleg-Schlüssel entwärtete
  jeder `dcheck-fetch` den Schlüssel und feuerte die ganze Anlage ohne
  Baumbewegung.
- *(ii)* — gewählte Form: nach dem `tar`-Zug von `prepare_isolation` legt
  ein eigener Treiber-Schritt je Kopie nur `$REPO/.harness/state/bin`
  (zwei Carrier-Pfade) ab. `ISOLATION_EXCLUDES` bleibt unverändert, die
  Schlüssel-Zusagen von
  [`ADR-0035`](../../adr/0035-beleg-statt-lauf-und-die-bezugsmenge-des-schluessels.md)
  Festlegung 3 bleiben unberührt (der Schritt kopiert nicht über
  `prepare_isolation`), und die Keys bleiben draußen.

**Ausdrücklich NICHT in diesem Slice** — je Punkt mit Begründung:

- Die je-Fall-Stempel-Leseseite im Lauf (skippt deckende Fälle) — übernimmt
  [`slice-mutate-lauf-stempel-skip`](../in-progress/slice-mutate-lauf-stempel-skip.md) (je
  Claim in-progress, eigener Zug); dieser Slice berührt die Stempel-Semantik nicht.
- Der stamp-fields-Parser-Zug — anderer Werkzeug-Gegenstand (Parser über
  Stempel-Feldern, nicht Kopien-Isolation); er läuft als eigener Nachzug
  parallel.
- Der Färbungs-Nachweis der 65 `full-smoke`-Fälle **am erwarteten Grund** —
  übernimmt
  [`slice-mutations-faelle-ueber-full-smoke-faerben-am-erwarteten-grund`](../open/slice-mutations-faelle-ueber-full-smoke-faerben-am-erwarteten-grund.md)
  (`open/`); dieser Slice legt der Färbung die Träger-Vorbedingung, nicht die
  Erwartungs-Prüfung.
- Die KLASSE-Auswahl und die `mutate-auswahl`-/`mutate-konsum`-Semantik —
  es wäre ein anderer Vorgang: sie wählen Fälle aus und konsumieren Stempel;
  dieser Slice ändert, was die Kopie tragen.

## 2. Definition of Done

- [x] **LP1 — Träger je Kopie:** `harness/tools/mutate.sh` legt nach
      `prepare_isolation` je Worker-Kopie die zwei Carrier-Pfade ab (Form ii:
      `cp -a` aus `$REPO/.harness/state/bin`, nur `bin`); der Basis-Zug und
      die Stufen-Züge der Kopie lesen den Carrier. Wache je
      `test/mutate-driver.bats`: eine Kopie **ohne** Carrier-Ablage bricht
      mit dem Rezept-eigenen Carrier-Befund die Stufe. `ISOLATION_EXCLUDES`
      bleibt byte-identisch; die Messung belegt, dass die Kopie-Menge
      außerhalb des Schlüssels bleibt
      ([`ADR-0035`](../../adr/0035-beleg-statt-lauf-und-die-bezugsmenge-des-schluessels.md)
      Festlegung 3).
- [x] **LP2 — Fall-Anlage + Wache** je
      [`MR-071`](../../../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md)/[`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit):
      ein Fall in `test/mutations/` hebt die Carrier-Ablage je Kopie auf
      (sed-Anker am Ablage-Schritt, `# files:` nennt die Treiber-Datei) und
      färbt am benannten Wächter rot; der rot färbende Lauf ist **am Treiber
      gemessen** (je Teillauf-Verfahren, kein Fixture-Grün — die Messung
      ohne den Fix aus dem richtigen Grund rot lief, steht bei Closure).
      Grenze, am selben Ort benannt: der bats-Ort fährt keinen vollständigen
      `full-smoke` je Kopie — der Nachweis der 65 Fälle am erwarteten Grund
      kommt mit
      [`slice-mutations-faelle-ueber-full-smoke-faerben-am-erwarteten-grund`](../open/slice-mutations-faelle-ueber-full-smoke-faerben-am-erwarteten-grund.md).
- [x] **LP3 — Doku je [`AGENTS.md`](../../../../AGENTS.md) §3.7:**
      [`harness/sensors/mutate.md`](../../../../harness/sensors/mutate.md)
      nennt im Isolation-Abschnitt: was je Kopie liegt (die zwei
      Carrier-Pfade) und was nicht (je-Check-Keys, Beleg-Slot, Laufzustand
      — [`ADR-0116`](../../adr/0116-mutations-rot-stempel-je-fall.md)-Kohärenz:
      Stempel je Fall Host-seitig, kein Kopien-Verbrauch), die Grenze
      „Beleg-Schlüssel trägt den Carrier nicht“, und das Resultat der
      Klassen-Verifizierung (welche Fall-Klassen den Carrier je Kopie lesen
      — gemessen am Treiber-Zug, nicht geschätzt).
- [x] `make gates` grün.
- [x] Review durchgeführt, Report unter `docs/reviews/` liegt vor
      (`.harness/skills/reviewer.md`) — Rollenwechsel nach Schritt 8 des
      Minimal Agent Workflow (`AGENTS.md` §6), kein Self-Review (Modul 8).
- [x] Closure-Notiz mit Steering-Loop-Lerneintrag.
- [x] Beobachtungs-Register (`../observations/`) fortgeschrieben —
      `evidence/slice-mutate-isolation-traeger.md` in
      `BEO-ALL/neue-isolation-entzahnt-bestehende-waechter/`; kein Zähler
      wird gesetzt, er folgt aus den Dateien. Keine Beobachtung angefallen
      ist ebenfalls eine Antwort und wird in §7 notiert.
- [x] Jedes Risiko aus §6 trägt einen Ausgang (eingetreten / entfallen /
      weiter offen).
- [x] Die drei Paarungen (Anker · Folge-Slice · Register) sind getragen —
      im Repo **ohne** Wellen-Betrieb hier geprüft.

## 3. Plan (vor Code)

| Datei / Komponente | Änderungs-Art | Begründung |
|---|---|---|
| `harness/tools/mutate.sh` | update | Carrier-Ablage-Schritt je Worker-Kopie nach `prepare_isolation` (Form ii; nur `$REPO/.harness/state/bin`; `ISOLATION_EXCLUDES` unverändert) — LP1 |
| `test/mutate-driver.bats` | update | Wache zur Ablage: Happy — Kopie trägt Carrier, Basis-Zug/Stufe liest ihn; Negative — Kopie ohne Ablage bricht je Rezept-Befund — LP2 |
| `test/mutations/<N>-mutate-kopie-traegt-carrier.sh` (Nr je freies Slot) | neu | [`MR-071`](../../../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md)-Anlage: hebt die Ablage je Kopie auf; Erwartung rot am benannten bats-Wächter — LP2 |
| [`harness/sensors/mutate.md`](../../../../harness/sensors/mutate.md) | update | Isolation-Abschnitt: Kopie-Menge, Keys ausgeschlossen, Schlüssel-Grenze, Klassen-Resultat — LP3 |

**Ansatz:**

- Der Ablage-Schritt hängt an denselben Fork-Punkt wie `prepare_isolation`
  (je Worker vor dem Basis-Zug), damit der Basis-Zug der Kopie 1 den Carrier
  bereits liest; der Carrier-Vorabzug bleibt Host-seitig an `$REPO`-Pfaden
  wie gemessen.
- Die Klassen-Verifizierung (LP3) leitet aus der Treiber-Schaltung und den
  Stufen-Rezepten ab, welche Klassen den Carrier je Kopie lesen, und misst
  den abgeleiteten Satz am Treiber-Zug — der Satz steht im Sensor-Text,
  nicht als Erwartung.

## 4. Trigger

**Start** (`next` → `in-progress`): Auftrag — der gemessene Erstlauf-Befund
(862 Fälle, 0 gefärbt, 0 Stempel; Kopie-seitige Ursache,
`ISOLATION_EXCLUDES=(./.harness/state)`) blockiert die Färbung der
`full-smoke`-Fälle (Claim `slice-mutations-full-smoke-faerbe-lauf`, dessen
Zweig/Arbeitsbaum noch nicht auf `main` gemergt ist, und
[`slice-mutations-faelle-ueber-full-smoke-faerben-am-erwarteten-grund`](../open/slice-mutations-faelle-ueber-full-smoke-faerben-am-erwarteten-grund.md)
in `open/`). Kein Datum.

**Rückführungen — vorab benennen, nicht erst im Nachhinein begründen:**

- `in-progress` → `next` (zu groß, zurück zur Zerlegung): der Basis-Zug der
  Kopie meldet über die Carrier hinaus weitere fehlende
  `.harness/state`-Pfade (Verifizierung in LP1) — Zerlegung je Pfad-Klasse,
  nicht still weiterfahren.
- `in-progress` → `open` (blockiert — Carveout?): die Carrier-Ablage je
  Kopie läuft an einer Vorbedingungs-Klasse des Treibers (Modus-/Daemon-Abbruch
  der `full-smoke`-Spur) — Carveout-Frage mit Folge-Slice-Kennung, nicht
  still.

## 5. Closure-Trigger

DoD vollständig — LP1 und die rot färbende Fall-Anlage sind **am Treiber
gemessen** (je Teillauf-Verfahren, kein Fixture-Grün), der Review-Report
liegt unter `docs/reviews/`, die Closure-Notiz trägt den Lerneintrag; die
drei Paarungen prüfen die gerade entstandenen Register-Einträge.

## 6. Risiken und offene Punkte

- Keys geraten je Kopie (Form-(i)-Nähe) und stempeln/entwerten dort je
  [`ADR-0116`](../../adr/0116-mutations-rot-stempel-je-fall.md) —
  **Ausgang:** entfallen — die Ablage kopiert nur `$REPO/.harness/state/bin`
  (Wache 1 misst die Menge „nur bin“ je `test/mutate-driver.bats`) und
  `ISOLATION_EXCLUDES` bleibt byte-identisch (Review-Prüfschritt je
  `dfa30b57`↔`1f759c44`, `cmp` identisch); kein Key wandert je Kopie.
- Der Treiber attributiert einen Kopie-seitigen Stufen-Fehlschlag dem Baum
  („AUSGANG BAUM“) statt der Ursache „Kopie ohne Carrier“ — die
  Befund-Klasse trägt die Ursache nicht — **Ausgang:** eingetreten — die
  Klasse erreichte mit dem Beleg `evidence/slice-mutate-isolation-traeger.md`
  in `BEO-ALL/neue-isolation-entzahnt-bestehende-waechter` die 3×-Schwelle;
  Lücken-Folge-Slice
  [`slice-isolations-umbau-faehrt-waechter-neu-und-nennt-die-ursache`](../open/slice-isolations-umbau-faehrt-waechter-neu-und-nennt-die-ursache.md)
  trägt die Ursache-Nennung und die Klassen-Regel (Register-Stand „geplant“
  je dieser Kennung).
- Erstlauf-Übergang: der Beleg-Slot des Erstlaufs bleibt leer (0 gefärbt,
  0 Stempel) und würde einen grünen Stand behaupten, den es nicht gab —
  **Ausgang:** entfallen, Grund: leerer Beleg-Slot heißt alle Fälle fahren;
  kein je-Fall-Stempel existiert, [`make mutate-konsum`](../../../../harness/sensors/mutate.md)
  skippet nichts — kein entwerteter Stand, den der Träger-Slice korrigieren
  müsste.

## 7. Closure-Notiz

- **Was hat funktioniert:** Form ii am Fork-Punkt je Worker —
  `prepare_isolation` → `require_isolated` → `kopie_carrier` legt je Kopie
  `$REPO/.harness/state/bin` ab, und der Basis-Zug der Kopie 1 liest den
  Carrier vor der ersten Fall-Mutation; `ISOLATION_EXCLUDES` blieb
  byte-identisch. Die Messung kam vom echten Treiber: Basissuite 102 ok, je
  Form ein Teillauf, die Wachen rot aus dem richtigen Grund (890 entzieht der
  Kopie den Carrier → Wache 1 rot; 891 entzieht die laut-Form der
 Carrier-Quelle → Wache 3 rot), Anker je 1×, `mutate-greift` 867/867.
- **Was ging anders als geplant:** die Fall-Nummern kollidierten je Union
  (880/881 tragen dort die stamp-keys-Konsum-Formen) und wurde nach den
  Renames 890/891 je `AGENTS.md` §3.3 (Move + Verweis-Nachzug) freigehalten;
  Review-Nachzug `1e08f3f0` zog MEDIUM F1 (die laut-Form der Carrier-Quelle
  gebunden — Wache 3) und LOW F2 (Exit-Klasse je Aufruf-Stelle im
  Sensor-Text: make endet je Exit 2, die 127 trug die Rezept-Diagnose) nach;
  die Wache 2 misst Exec + Output statt des make-Exits — unter der im
  Suite-Kontext einmal beobachteten make-Exit-2-Anomalie (Review INFO F3,
  nicht reproduziert) flackt sie nicht; die je-Check-Keys zogen je
  [`ADR-0116`](../../adr/0116-mutations-rot-stempel-je-fall.md) über der
  Union und dem 891-Endstand jeweils frisch nach. INFO F3 trägt
  Register-Eintrag
  `BEO-ALL/make-meldet-exit-2-ohne-diagnose-nach-gelaufenem-rezept` (Beleg
  unter `evidence/`, Stand offen) — kein stiller Vorgang.
- **Steering-Loop-Eintrag:** die Klassen-Regel aus
  `BEO-ALL/neue-isolation-entzahnt-bestehende-waechter` („nach jedem
  Isolations-Umbau sind die Wächter der betroffenen Stelle gegen ihre
  Mutations-Fälle neu zu fahren, bevor ihr Grün als unverändert gelesen
  wird“) ist mit diesem Slice gezählt, nicht verkörpert — ihr Ausgang steht
  geplant je
  [`slice-isolations-umbau-faehrt-waechter-neu-und-nennt-die-ursache`](../open/slice-isolations-umbau-faehrt-waechter-neu-und-nennt-die-ursache.md);
  das Pflichtfeld `liegt in` entfällt (Anker-Paarung ohne Auslöser).
  Auslöser: `BEO-ALL/neue-isolation-entzahnt-bestehende-waechter`
  (slice-go-testlauf-bekommt-einen-ressourcendeckel,
  slice-mutations-faelle-305-und-171-bekommen-ihren-zahn-oder-nennen-die-luecke,
  slice-mutate-isolation-traeger — 3×).
- **Beobachtungs-Register (`../observations/`):**
  `evidence/slice-mutate-isolation-traeger.md` in
  `BEO-ALL/neue-isolation-entzahnt-bestehende-waechter/` ergänzt — der
  Zähler steht damit bei 3×, `state.md` trägt Stand **geplant** je Kennung
  des Folge-Slices. Neu angelegt:
  `BEO-ALL/make-meldet-exit-2-ohne-diagnose-nach-gelaufenem-rezept/`
  (Review INFO F3), Beleg unter `evidence/`, Stand offen (1×).
- **Folge-Slices:**
  [`slice-isolations-umbau-faehrt-waechter-neu-und-nennt-die-ursache`](../open/slice-isolations-umbau-faehrt-waechter-neu-und-nennt-die-ursache.md)
  (Ursache-Nennung statt dem Baum-Verdikt + Klassen-Regel am Zielort) — ist
  eine Datei in `open/`; der Lücken-Folge-Slice zur 3×-Klasse (Risiko 2).
- **Risiken aus §6:** Risiko 1 (Keys je Kopie) — entfallen (Ablage-Menge
  „nur bin“ je Wache 1, `ISOLATION_EXCLUDES` byte-identisch je Review);
  Risiko 2 (Attribution dem Baum statt der Ursache) — eingetreten,
  Folge-Slice je Kennung oben (Register-Stand „geplant“); Risiko 3 (leerer
  Beleg-Slot des Erstlaufs) — entfallen, Grund: leerer Beleg-Slot heißt alle
  Fälle fahren, kein je-Fall-Stempel existiert,
  [`make mutate-konsum`](../../../../harness/sensors/mutate.md) skippet
  nichts.
- **Drei Paarungen:** Anker — entfallen: mit diesem Slice wird nichts
  verkörpert, das Feld `liegt in` steht nicht, die Paarung hat keinen
  Auslöser (Sensor 1 löst nur am Feld aus); Folge-Slice — getragen: die
  Kennung liegt in `open/`, und die `state.md`-Zeile des 3×-Eintrags trägt
  sie; Register — getragen: Beleg ergänzt und Eintrag neu angelegt je
  Stand-Zeile (`make register-ausgang` über dem Bestand). Die
  „jede-Datei“-Hälfte wurde über dem vollen Bestand gemessen (Kommando je
  Register-README, keine Erwartungswerte): zwei Verzeichnisse ohne Beleg —
  `BEO-ALL/einstiegs-datei-weicht-von-der-pflichtgliederung-ab/`,
  `BEO-ALL/konsum-skizze-traegt-adresse-ohne-slice-datei/` — sind Bestand,
  nicht als getragen behauptet
  ([`ADR-0069`](../../adr/0069-beleglose-register-verzeichnisse-sind-ein-befund-der-paarung-keine-ausnahme.md)
  Festlegung 2).

## 8. Sub-Area-Prüfungen und Modus-Begründung

**Vorgelagert — Sub-Area-Wahl prüfen:** Zwei Sub-Areas — *Mutations-Treiber*
(`harness/tools/mutate.sh`, `test/mutate-driver.bats`, `test/mutations/`) und
*Harness-Sensor-Doku* (`harness/sensors/mutate.md`). Beide erfüllen die
Schwelle ≥ 2 von 3 Achsen: der Treiber über Konventionen-Dichte (die
Fall-Anlage-Ebene [MR-071](../../../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md)
und [MR-090](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit)
plus [`ADR-0035`](../../adr/0035-beleg-statt-lauf-und-die-bezugsmenge-des-schluessels.md)/[`ADR-0116`](../../adr/0116-mutations-rot-stempel-je-fall.md)
klammern genau diesen Änderungsort), Phase-Reife (Phase 5, in Betrieb) und
offene Beobachtung — drei Achsen; die Doku über Konventionen-Dichte
([`AGENTS.md`](../../../../AGENTS.md) §3.6/§3.7 binden die Sensor-Doku-Form)
und Phase-Reife (Phase 5, versioniert am Gate-Index) — zwei Achsen.

**Vorgelagert — offene Beobachtungen sichten:**
`BEO-ALL/neue-isolation-entzahnt-bestehende-waechter` (gemergter Stand:
**2 Belege** unter `evidence/`) — genau diese Klasse: eine Isolation-Änderung
entzahnt bestehende Wächter; dieser Slice berührt sie (Kopie trug keinen
Carrier, 0 Fälle gefärbt) und legt den dritten Beleg je Closure — die
3×-Schwelle wird mit diesem Beleg erreicht, dann Lücke mit Folge-Slice je
Risiko 2, nicht Zähler-Erhöhung. `BEO-TOOLS/nicht-gate-werkzeug-ohne-funktionalen-waechter`
(1 Beleg) trifft den Treiber am Rand; seine Klasse (*Werkzeug ohne
funktionalen Wächter*) wird hier nicht berührt — LP2 legt der Fall-Anlage
einen funktionalen Wächter. Keine Treffer für die Sub-Area
*Harness-Sensor-Doku*.

### Sub-Area: Mutations-Treiber

- **Modus:** BF
- **Konventionen-Dichte:** [`MR-071`](../../../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md)
  (Fall-Anlage misst ihr sed-Muster gegen den Quell-Bestand), [`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit)
  (Anker je Fall am Commit), [`ADR-0035`](../../adr/0035-beleg-statt-lauf-und-die-bezugsmenge-des-schluessels.md)
  (Schlüssel-Ausschlüsse deklariert am selben Ort), [`ADR-0116`](../../adr/0116-mutations-rot-stempel-je-fall.md)
  (Rot-Stempel je Fall) — der Änderungsort ist durch den Konventions-Block
  geklammert, nicht ungeschrieben.
- **Phase-Reife:** Phase 5 — Treiber und Anlage laufen in Betrieb
  (`make mutate`, Nacht-Workflow, je-Fall-Stempel); auf dem Isolations-Pfad
  ist keine Phase-0-Lücke sichtbar, nur die gemessene Kopie-Lücke.
- **Evidenz-/Diskrepanz-Risiko:** `BEO-ALL/neue-isolation-entzahnt-bestehende-waechter`,
  gemergter Stand 2 Belege — das Risiko, dass eine Treiber-Mechanik die
  Kopie-Sichtbarkeit still ändert, ist mit dem Erstlauf-Befund zum dritten
  Mal berührt; die Inventur macht genau diesen Unterschied sichtbar (Baum
  Exit 0, Kopie gefallen).
- **Reconciliation-Aufwand:** ein Treiber-Zug (LP1–LP3, ein Commit-Zug).
  Graduation-Trigger: die 3×-Schwelle der Klasse oben → Lücken-Folge-Slice
  je Closure.

### Sub-Area: Harness-Sensor-Doku

- **Modus:** GF
- **Konventionen-Dichte:** [`AGENTS.md`](../../../../AGENTS.md) §3.6
  (Sensor-Zusagen nennen, was sie halten und was nicht), §3.7
  (Kommentar-Klassen) — die Form der Sensor-Datei ist verankert;
  [`harness/README.md`](../../../../harness/README.md) führt `mutate` über
  den Sensor-Text.
- **Phase-Reife:** Phase 5 — versioniert, am Gate-Index gebunden.
- **Evidenz-/Diskrepanz-Risiko:** niedrig (GF) — der Text folgt der in LP1
  gemessenen Kopie-Menge; Inventur prüft nur Konformität.
- **Reconciliation-Aufwand:** keiner; Graduation-Trigger: keiner.
