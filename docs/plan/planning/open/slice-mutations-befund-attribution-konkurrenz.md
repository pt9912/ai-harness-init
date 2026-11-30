# Slice slice-mutations-befund-attribution-konkurrenz: Die Befund-Attribution des Mutations-Treibers liest die Konkurrenz-Klasse statt dem Baum-Verdikt

**Lifecycle:** Der Zustand dieses Slice ist das Verzeichnis, in dem diese
Datei liegt — eines von `open/`, `next/`, `in-progress/`, `done/`. Er
wechselt nur durch `git mv`, siehe
Baseline-Regelwerk `modul-05-planning-harness.md` §Lifecycle als State Machine.
Übernimmt ein anderer Slice den Gegenstand oder entfällt er, geht diese Datei
aus `open/` oder `next/` nach `done/` — §7 nennt in der Zeile `Gegenstand:`
Kennung oder Grund, die Liefer-Punkte der DoD bleiben leer
(§Ein Slice, dessen Gegenstand ein anderer übernimmt).

**Welle:** ohne Welle ([`MR-016`](../../../../harness/conventions.md#mr-016--welle-oder-nicht-und-wo-wellenlose-arbeit-geführt-wird): **Bündel?** Nein — Fingerprint-Zug, Attributions-Zug und Sensor-Doku landen zusammen oder gar nicht, es gibt kein mitlandendes Stück. **Gemeinsames Closure-Kriterium?** Nein — jedes denkbare wäre die Abschrift der DoD. **Reaktiv oder gewollt?** Reaktiv — Auslöser sind die drei gebrochenen Anläufe 3/4/5 je parallelem Nachbar-`mutate.sh`, kein Fähigkeits-Wunsch.)

**Bezug:** [`LH-QA-01`](../../../../spec/lastenheft.md#lh-qa-01--keine-halluzinierten-gates-f4-f5-f6) (ein Befund-Verdikt, das eine Aussage trägt, die die Meldung nicht misst — dasselbe Versagensmuster eine Ebene tiefer),
[`ADR-0116`](../../adr/0116-mutations-rot-stempel-je-fall.md) (Rot-Stempel je Fall — die Attribution ändert, wie ein Befund begründet liest, nicht, welcher Fall rot),
[`ADR-0120`](../../adr/0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md) (Basis-Zug/Stufen-Vorlauf — dort brachen die Anläufe je Kopie),
[`MR-071`](../../../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md),
[`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit)

**Berührte Spec-Stellen:** `—` — Treiber, Fall-Anlage und Sensor-Doku tragen keine Spec-Kennung ([`spec/spezifikation.md`](../../../../spec/spezifikation.md) nennt `make mutate` nur an der RTM-Zeile; der Slice ändert keine ihrer Zusagen). Der Verweis zeigt **aufwärts**: Die Spec nennt diesen Slice nie — hier ist er nicht genannt.

**Verantwortlich:** —

**Autor:** Planner (Rolle Planner). **Datum:** 2026-11-30.

---

## 1. Ziel und Abgrenzung

**Ziel:** Die Befund-Attribution des Mutations-Treibers liest die
Konkurrenz-Klasse — ein zeitgleicher zweiter `mutate.sh`-Lauf auf demselben
Host — als benannte Befund-Klasse: bei aktiver Konkurrenz trägt der Befund
eines `full-smoke`/`smoke`-Falls diese Klasse statt dem Baum-Verdikt
(„AUSGANG BAUM“).

**Herkunft (gemessener Beleg, Anläufe 3/4/5):** Drei Anläufe brachen je
Worker-Kopie am Grün-Vorlauf `make full-smoke` („Kotlin-Gate kaputt“, Verdikt
„AUSGANG BAUM“), während dieselbe Baum-Fassung in der Kopie an der echten
Treiber-Anatomie zweimal Exit 0 fuhr (`make full-smoke` grün je
`/tmp/hdiag/fsmoke.log`). Je gebrochenem Anlauf lief ein
Nachbar-`mutate.sh` parallel
(`/proc/<pid>/cwd` je belegt). Die Kopie-Träger-Hypothese ist je
`slice-mutate-isolation-traeger` (geschlossen) erschöpft — die Carrier liegen
je Kopie; der Befund ist damit weder kopie- noch Die Attribution liest heute nur die
fünf Netz-Artefakt-Formen des Vorabzugs (Inventar-Check ·
Docker-Daemon-Vorbedingung · Carrier fehlt · Carrier nicht ausführbar · Probe
schweigt — [`harness/sensors/mutate.md`](../../../../harness/sensors/mutate.md)
§Umgebungs-Vorbedingung, `harness/tools/mutate.sh`); alle fünf brechen **vor**
den Fällen, keiner liest einen Befund **während** eines Falls — jeder übrige
Befund fällt heute aufs Baum-Verdikt zurück.

**Ausdrücklich NICHT in diesem Slice** — je Punkt mit Begründung:

- Die je-Fall-Rot-Stempel-Lesung je Konsum (`mutate-konsum`-Zweig,
  [`ADR-0116`](../../adr/0116-mutations-rot-stempel-je-fall.md) Festlegung 4) —
  es wäre ein anderer Vorgang: der Konsum liest je-fall-Stempel; dieser Slice
  ändert, wie ein Lauf seinen Befund begründet, nicht, welche Stempel er
  schreibt oder konsumiert.
- Die Ursache des Kotlin-Befunds selbst ermitteln — Schicht-Abgrenzung: der
  Slice macht die Attribution ehrlich (Klasse benannt statt Baum-Verdikt); er
  löst nicht den Befund, den die Klasse benennt. Der Beleg gegen den Baum
  liegt je `slice-mutate-isolation-traeger` (zweimal Exit 0).
- Die Ursachen-Nennung des Treibers am Klassen-Regel-Zielort
  `.harness/skills/reviewer.md` — übernimmt
  `slice-isolations-umbau-faehrt-waechter-neu-und-nennt-die-ursache` (open/);
  die Kennung nimmt den Gegenstand je Register-Stand
  `BEO-ALL/neue-isolation-entzahnt-bestehende-waechter` (geplant).
- Konkurrenz über mehrere Hosts (CI-Zweige) — Schicht-Abgrenzung: die
  `/proc`-Probe deckt denselben Host; verteilte Läufe teilen weder
  Docker-Tag- noch Build-Cache-Verzeichnis — die Klasse dort zu benennen,
  behauptete eine Form ohne gemessenen Bestand
  ([`MR-071`](../../../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md)).

## 2. Definition of Done

- [ ] **LP1 — Konkurrenz-Fingerprint je Lauf-Start**, Wache referenziert: je
  Lauf-Start registriert der Treiber den Fingerabdruck aktiver Konkurrenz
  (`pgrep -f mutate.sh` außerhalb der eigenen PIDs) und meldet ihn je Warnung
  wie die Lock-Meldung — Wache-Block je
  [`test/mutate-driver.bats`](../../../../test/mutate-driver.bats); die
  Fall-Anlage misst ihr sed-Muster gegen den Quell-Bestand
  ([`MR-071`](../../../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md)).
- [ ] **LP2 — Befund-Attribution liest die Konkurrenz-Klasse**, Mutations-Fall
  referenziert: ein `full-smoke`/`smoke`-Befund liest bei aktiver Konkurrenz
  je benannter Konkurrenz-Form statt dem Baum-Verdikt („AUSGANG BAUM“) — der
  Mutations-Fall entzieht den Attributions-Zug und färbt am erwarteten
  Wächter rot (Konkurrenz je Form erzeugt je Befund-Attribution, rot je Form —
  [`MR-071`](../../../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md)).
- [ ] **LP3 — Sensor-Doku trägt je §Attribution je Form**, Doku-Update:
  [`harness/sensors/mutate.md`](../../../../harness/sensors/mutate.md) benennt
  die Konkurrenz-Klasse, ihre Grenze (die Klasse benennt die Umgebung, nicht
  die Ursache des Befunds) und den nicht gemessenen Rest (`/proc`-Fenster).
- [ ] `make gates` grün.
- [ ] Review durchgeführt, Report unter `docs/reviews/` liegt vor
      (`.harness/skills/reviewer.md`) — Rollenwechsel nach Schritt 8 des
      Minimal Agent Workflow (`AGENTS.md` §6), kein Self-Review (Modul 8).
- [ ] Doku-Update für `make mutate` — der öffentliche Vertrag des Sensors,
  geführt als LP3 in [`harness/sensors/mutate.md`](../../../../harness/sensors/mutate.md)
  und deren Sensoren-Zeile in [`harness/README.md`](../../../../harness/README.md),
  falls die Grenze ihre Form dort verschiebt.
- [ ] Closure-Notiz mit Steering-Loop-Lerneintrag.
- [ ] Beobachtungs-Register (`../observations/`) fortgeschrieben —
  `evidence/slice-mutations-befund-attribution-konkurrenz.md` in
  [`BEO-ALL/full-smoke-fall-erstlauf-befund-ohne-ursache/`](../observations/BEO-ALL/full-smoke-fall-erstlauf-befund-ohne-ursache/observation.md)
  ergänzt (zweiter Beleg: Anläufe 3/4/5 je Nachbar-Lauf); keine weitere
  Beobachtung angefallen ist ebenfalls eine Antwort und wird in §7 notiert.
- [ ] Jedes Risiko aus §6 trägt einen Ausgang (eingetreten / entfallen / weiter offen).
- [ ] Die drei Paarungen (Anker · Folge-Slice · Register) sind getragen — im Repo **ohne** Wellen-Betrieb hier geprüft, im Repo **mit** Wellen von der nächsten Welle-Closure (auch für Slices ohne Wellen-Zugehörigkeit).

## 3. Plan (vor Code)

| Datei / Komponente | Änderungs-Art | Begründung |
|---|---|---|
| `harness/tools/mutate.sh` | update | Fingerprint-Zug je Lauf-Start (Warnung je Lock-Meldungs-Form, kein Abbruch) und Attributions-Zug: Konkurrenz-Klasse je benannter Form statt Baum-Verdikt; je-fall-Stempel-Semantik unberührt ([`ADR-0116`](../../adr/0116-mutations-rot-stempel-je-fall.md)) |
| `test/mutate-driver.bats` | update | Wache-Block je Fingerprint- und je Attributions-Zug (Happy: Konkurrenz an → Meldung je Konkurrenz-Form; Negative: Konkurrenz ab → Baum-Verdikt unverändert; Markierung bricht nicht, die ABBRUCH-Klassen Exit 2/4 bleiben getrennt — je [`LH-QA-01`](../../../../spec/lastenheft.md#lh-qa-01--keine-halluzinierten-gates-f4-f5-f6)) |
| `test/mutations/<NN>-konkurrenz-attribution-entzug.sh` | neu | Fall-Anlage: Entzug des Attributions-Zugs färbt den Wache-Zug rot — Anker aus dem heutigen Quell-Bestand ([`MR-071`](../../../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md), Sensor [`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit)) |
| `harness/sensors/mutate.md` | update | je §Attribution je Form (LP3): Konkurrenz-Klasse, Grenze, `/proc`-Fenster als nicht gemessener Rest |

- Der Fingerprint-Zug sitzt je Lauf-Start neben den übrigen Vorabzügen
  (Inventar-Check, Carrier-Vorabzug) und **bricht nicht** — er markiert;
  die Attribution liest die Markierung. Meldungs-Form wie die
  Vollauf-Sperre-Warnung, getrennt von den ABBRUCH-Klassen (Exit 2/4),
  damit eine Konkurrenz-Markierung nicht als Umgebungs-Befund liest.

## 4. Trigger

**Start** (`next` → `in-progress`): Implementer übernimmt je eigenem
Arbeitsbaum (`git worktree` neben dem Repo) — **hinter** Anlauf 6, der als
Vollsweep je konkurrenz-freiem Fenster fährt; der Fingerprint je Lauf-Start
macht den Anspruch gegen einen Nachbar-Lauf prüfbar, statt ihn zu
behaupten.

**Rückführungen — vorab benennen, nicht erst im Nachhinein begründen:**

- `in-progress` → `next` (zu groß, zurück zur Zerlegung): die Attribution
  wächst über die benannte Konkurrenz-Klasse hinaus — etwa wenn sie
  Register- oder Stempel-Semantik je Befund mitzuschreiben beginnt — oder
  einer der drei Liefer-Punkte spaltet sich ab.
- `in-progress` → `open` (blockiert — Carveout?): Konkurrenz auf dem Host
  verhindert jeden reproduzierenden Lauf (ein Nachbar-Vollsweep fährt
  durchgehend); dann Carveout-Frage (Modul 7), nicht still weiterschieben.

## 5. Closure-Trigger

DoD vollständig — je Liefer-Punkt sein Beleg (Wache-Zug, Mutations-Fall greift
je `make mutate-greift`, Sensor-Doku) —, `make gates` grün, Review-Report
unter `docs/reviews/` und Closure-Notiz mit Lerneintrag. Die zwei
beobachtbaren Kriterien: der Wache-Block ist bei entzogener Konkurrenz-
Erkennung rot, und die Sensor-Doku nennt Konkurrenz-Klasse samt Grenze; der
Lerneintrag trägt die Klasse in die Sensor-Doku (LP3).

## 6. Risiken und offene Punkte

- Falsche Konkurrenz-Zurechnung: ein Fall-Befund liest die Konkurrenz-Klasse,
  obwohl der Fall sein eigener Befund ist („rot, aber … falscher Grund“) —
  die Konkurrenz-Markierung wäre zum Deckel-Verdikt geworden. Die Meldung
  trägt die Grenze am selben Ort (Sensor-Doku): die Klasse benennt die
  Umgebung, nicht die Ursache, und der Befund bleibt rot je Fall
  ([`ADR-0116`](../../adr/0116-mutations-rot-stempel-je-fall.md) bleibt
  unberührt). — **Ausgang:** bei Closure benannt.
- `/proc`-Fenster: ein zwischen `pgrep`-Lesung und Fall-Start endender
  Nachbar-Lauf wird gemeldet, ein zwischenzeitlich startender nicht — die
  Doku nennt das Fenster als nicht gemessenen Rest, ohne die Zusage zu
  verbreitern. — **Ausgang:** bei Closure benannt.

*(Form je Ausgang: eingetreten → Folge-Slice-Kennung oder Carveout |
entfallen → Grund | weiter offen → `BEO-<KUERZEL>/<slug>` im Register.)*

## 7. Closure-Notiz

*(Wird vor dem `git mv` nach `done/` gefüllt — §7 trägt dann die
Beobachtungs-Register-Zeilen, den Lerneintrag und je Risiko seinen Ausgang;
hier leer.)*

## 8. Sub-Area-Prüfungen und Modus-Begründung

**Vorgelagert — Sub-Area-Wahl prüfen:** zwei berührte Sub-Areas,
`harness/tools/` (Treiber-Schicht) und `test/mutations/` (Fall-Anlage). Beide
erfüllen die Schwelle ≥ 2 von 3 Achsen (Konventionen-Dichte — die Meldungs-
und Anlage-Formen sind je
[`MR-071`](../../../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md)/
[`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit)
verankert; Phase-Reife je Treiber-Kopf und Anlage-Konvention). Keine zu
grobe Achse — weder "Werkzeuge" noch "Tests" als Ganzes.

**Vorgelagert — offene Beobachtungen sichten:** Register gelesen (gemergter
Stand `d2b9dd3d` + Claims `ec05229f`, 2026-11-30):

- [`BEO-ALL/full-smoke-fall-erstlauf-befund-ohne-ursache`](../observations/BEO-ALL/full-smoke-fall-erstlauf-befund-ohne-ursache/observation.md) —
  Sub-Area `*`, 1 Beleg (slice-python-skelett), Stand **offen**. Dieser Slice
  trägt ihm den Beleg der Anläufe 3/4/5 nach (LP1–LP3); der Zähler stünde
  damit bei 2x — **unter der 3×-Schwelle**, kein Folge-Slice ausgelöst.
- [`BEO-ALL/neue-isolation-entzahnt-bestehende-waechter`](../observations/BEO-ALL/neue-isolation-entzahnt-bestehende-waechter/observation.md) —
  3 Belege, Stand **geplant** je
  `slice-isolations-umbau-faehrt-waechter-neu-und-nennt-die-ursache`
  (Übertritt je `slice-mutate-isolation-traeger` vollzogen). Dieser Slice
  berührt den Eintrag nicht: er entzahnt keinen Wächter, sein Befund lag
  hinter der Isolation des geschlossenen Slices.
- `BEO-ALL/mutate-auswahl-sieht-anlagen-vor-dem-claim-commit-nie` — 3 Belege,
  geplant je `slice-mutations-range-deckung-hat-einen-waechter`; berührt
  dieser Slice nicht (Anlage-Prüfung vor dem Claim-Commit, nicht
  Lauf-Attribution).
- Übrige Einträge der berührten Sub-Areas (u. a. `BEO-TOOLS/live-pipe`,
  `BEO-ALL/mutations-fall-an-zeilennummer-verankert`) — keine 3×-Klasse
  unter diesem Gegenstand; keine weiteren Treffer.

### Sub-Area: harness/tools/

- **Modus:** BF
- **Konventionen-Dichte:** der Treiber-Kopf trägt die Meldungs- und
  Form-Zusagen als Kommentar-Zeilen (ABBRUCH-Klassen, Exit-Mapping, BENANNTER
  REST); die Fall- und Anlage-Formen sind je
  [`MR-059`](../../harness/conventions.md#mr-059--die-adaptions-block-läuft-in-der-verzeichnis-form)/[`MR-071`](../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand)/[`MR-090`](../../harness/conventions.md#mr-090--der-mutations-bericht-traegt-die-erwartete-farbung-am-fall)
  verankert.
- **Phase-Reife:** Phase 4–5 — die Treiber-Formen sind gemessen
  (Wache-Blöcke je `test/mutate-driver.bats`), keine Bootstrap-Reife.
- **Evidenz-/Diskrepanz-Risiko:** mittel — eine neue Meldungs-Form lernt an
  bestehenden Klassen; eine an falscher Klasse sitzende Meldung liest
  `mutate-auswahl`/`mutate-konsum` als Fremd-Form und bricht fail-closed
  ([`MR-057`](../../harness/conventions.md#mr-057--die-kennungs-form-für-neue-slices-und-wellen-ist-der-name-nicht-die-nummer)/[`MR-059`](../../harness/conventions.md#mr-059--die-adaptions-block-läuft-in-der-verzeichnis-form) Formen) — sichtbar, nicht still.
- **Reconciliation-Aufwand:** ein Wache-Block, kein Inventur-Umfang; kein
  Graduation-Trigger.

### Sub-Area: test/mutations/

- **Modus:** BF
- **Konventionen-Dichte:** die Anlagen messen je
  [`MR-071`](../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand) ihr sed-Muster gegen
  den Quell-Bestand; der Anker je Fall ist je `make mutate-greift`
  gehalten ([`MR-090`](../../harness/conventions.md#mr-090--der-mutations-bericht-traegt-die-erwartete-farbung-am-fall), in `make gates`).
- **Phase-Reife:** Phase 3–5 — die Anlage-Prüfschicht hat einen Sensor, der
  Entzugs-Formen je rot färbt.
- **Evidenz-/Diskrepanz-Risiko:** niedrig — die Anlage bricht sichtbar an
  ihrer `# files:`-Zeile (Klasse der zwei Nachbar-Einträge von
  [MR-071](../../../../harness/conventions.md#mr-071)), und
  der Anker-Platz-Kandidat ist heute messbar; keine Divergenz zwischen
  Code und Doku zu erwarten.
- **Reconciliation-Aufwand:** ein Fall je Anlage; kein Graduation-Trigger.
