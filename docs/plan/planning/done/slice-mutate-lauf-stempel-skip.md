# Slice mutate-lauf-stempel-skip: Der Mutations-Lauf liest die je-Fall-Rot-Stempel — deckende Fälle skippen

**Lifecycle:** Der Zustand dieses Slice ist das Verzeichnis, in dem diese
Datei liegt — eines von `open/`, `next/`, `in-progress/`, `done/`. Er
wechselt nur durch `git mv`, siehe
Baseline-Regelwerk `modul-05-planning-harness.md` §Lifecycle als State Machine.
Übernimmt ein anderer Slice den Gegenstand oder entfällt er, geht diese Datei
aus `open/` oder `next/` nach `done/` — §7 nennt in der Zeile `Gegenstand:`
Kennung oder Grund, die Liefer-Punkte der DoD bleiben leer
(§Ein Slice, dessen Gegenstand ein anderer übernimmt).

**Welle:** ohne Welle — die Closure-Bedingung fällt mit der DoD zusammen; ein
repo-weiter Beleg, der über sie hinausgeht, fehlt
([ADR-0035](../../adr/0035-beleg-statt-lauf-und-die-bezugsmenge-des-schluessels.md)
ist Werkzeug-ADR, kein Closure-Mehrwert).

**Bezug:**
[`LH-QA-01`](../../../../spec/lastenheft.md#lh-qa-01--keine-halluzinierten-gates-f4-f5-f6) (Scope),
[`ADR-0116`](../../adr/0116-mutations-rot-stempel-je-fall.md) (Festlegungen 3–5 — Schreiber,
Konsum-Paarung, Erstbestand),
[`ADR-0111`](../../adr/0111-ci-stempel-eingecheckt-committed-je-check-keys.md) (je-Check-Keys,
Lesart *ein Stempel deckt sich nicht selbst*),
[`ADR-0035`](../../adr/0035-beleg-statt-lauf-und-die-bezugsmenge-des-schluessels.md) (Beleg statt
Lauf — der Skip ist ein Grad daneben: je Fall statt je Baum),
[`MR-071`](../../../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md),
[`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit).

**Berührte Spec-Stellen:**
[`LH-QA-01`](../../../../spec/lastenheft.md#lh-qa-01--keine-halluzinierten-gates-f4-f5-f6) —
die Messmethode „keine halluzinierten Gates" misst je Fall; der Skip darf keine gemessene
Aussage schrumpfen, seine Meldung nennt darum, was er **nicht** misst. Die Spec nennt weder
Treiber noch Skip; die Prosa trägt
[`harness/sensors/mutate.md`](../../../../harness/sensors/mutate.md).
Der Verweis zeigt **aufwärts**.

**Verantwortlich:** pt9912 (Zweig `slice-mutate-lauf-stempel-skip`).
Der Implementer-Lauf fährt in
einem **eigenen** Arbeitsbaum — parallel zum Erstlauf
`slice-mutations-full-smoke-faerbe-lauf` in `/Development/ai-harness-init-faerbelauf`.

**Autor:** Planner (Rolle Planner). **Datum:** 2026-11-30.

---

## 1. Ziel und Abgrenzung

**Ziel:** `make mutate` bekommt eine Leseseite für die je-Fall-Rot-Stempel: Bei
der Fall-Auswahl des Laufs skippen deckende Fälle (Stempel
`.harness/state/mutate-rot-<fall>.key` **und** gedeckter je-Check-Key seiner
`# verify:`-Prüf-Klasse), nicht deckende Fälle fahren je Teil fail-closed —
ein wiederholter Lauf zahlt den Stempel-Bestands-Zeitgewinn nicht mehr doppelt
([ADR-0116](../../adr/0116-mutations-rot-stempel-je-fall.md) Festlegung 3
schreibt die Form, Festlegung 4 trägt ihre Konsum-Lesung; hier schließt die
fehlende Lauf-Lesung).

**Übernimmt:** —.

**Ausdrücklich NICHT in diesem Slice** — je Punkt mit Begründung:

- **Der Nacht-Vollsweep wird nicht umgebaut** (`make mutate-konsum` als
  Aufrufer, seine Lesung von `harness/tools/mutate-keys.sh konsum`) —
  Schicht-Abgrenzung: seine Paarung trägt
  [ADR-0116](../../adr/0116-mutations-rot-stempel-je-fall.md) Festlegung 4
  unverändert. Der Skip ruft die je-Fall-Deckung über dieselbe Lesung ab
  statt eine zweite zu bauen; die Auswertung des Ergebnisses (was fährt,
  was skippt) trägt je Aufrufer.
- **Kein Wächter für den Schreiber-Zug** — Folge-Lücke:
  [`BEO-ALL/rot-stempel-zug-haelt-keinen-eigenen-waechter`](../observations/BEO-ALL/rot-stempel-zug-haelt-keinen-eigenen-waechter/observation.md)
  (2×) erfüllt mit diesem Slice die 3×-Schwelle (Schreiber, Konsum, Lesung —
  drei Member derselben Stempel-Klasse); Verkörperung ist Steering-Loop-
  Gegenstand der §7, nicht ein vierter Liefer-Punkt, sonst wird der Slice
  nicht in einer Review-Sitzung prüfbar.
- **`harness/tools/mutate-auswahl.sh` und der CI-Branch-Lauf
  (`make mutate-branch`, `mutate-branch.yml`) bleiben unberührt** — ein
  anderer Vorgang: deren Auswahl hängt an `MUTATE_CASES`/Fall-Anlagen, nicht
  am Beleg/Sperre-Vertrag des lokalen Laufs; ihre Semantik folgt erst, wenn
  dieser Skip steht.
- **Keine Änderung an der je-Check-Key-Erzeugung** — Bestand bleibt stehen:
  die Key-Form und ihr Parser sind seit
  `slice-stamp-keys-parser-nachzug` committet und gemessen; der Skip liest
  sie, er formt sie nicht um.

**Getroffene Entscheidung — Knopf-Semantik (2026-11-30, Züge `d609f497`
und `e3ba5654` je Zweig `slice-mutate-lauf-stempel-skip`):** Der
Default-Vorschlag steht in der erweiterten Form: `MUTATE_FORCE=1` re-färbt
alles — der FORCE-Sinn erweitert sich: er bleibt die Zustimmung zum vollen
Lauf (Sperre frei, Schreiber-Zug erlaubt, Beleg-Übersprung aus) und
überschreibt zusätzlich den Skip. Ohne FORCE fährt der Lauf, deckende
genannte Fälle springen. Die Reichweite der Lesung: der Beleg-Ausgang und
die Vollauf-Sperre stehen **vor** der Lesung — sie trägt Teilläufe und
CI-Shards, nie den Vollauf; die Vollauf-Sperre behält ihren Rand, wo der
Stempel-Bestand leer ist (Erstbestand-Übergang). Die verworfene Alternative
(Skip nur an `MUTATE_CASES`-Teillaufern, Vollauf immer FORCE-gebunden ohne
Skip-Gewinn) trägt der Ist-Vertrag je
[`harness/sensors/mutate.md`](../../../../harness/sensors/mutate.md)
§Skip-Lesung. Die Beleg-Verfall-Grenze des Vollaufs
([`BEO-ALL/mutate-beleg-verfaellt-mit-jedem-commit-und-jedem-nachsehen-lauf`](../observations/BEO-ALL/mutate-beleg-verfaellt-mit-jedem-commit-und-jedem-nachsehen-lauf/observation.md))
bleibt — der Zeitgewinn der Lesung trägt die Teilläufe und CI-Shards.

Die getroffene Entscheidung trägt dieselbe leere-Bestand-Lesart: ein leerer
Stempel-Bestand ist kein Fehler — der Erstbestand-Übergang fährt
(`# verify:`-Klassen ohne Satz fahren, kein Abbruch); sie ist die inverse
Lesart zur Konsum-Lesung ([ADR-0116](../../adr/0116-mutations-rot-stempel-je-fall.md)
Festlegung 5) und steht darum in der Doku statt in Code-Rückfällen (§2,
Liefer-Punkt 3).

## 2. Definition of Done

- [x] **Skip-Zug im Treiber:** `harness/tools/mutate.sh` liest die je-Fall-Deckung
      über die Konsum-Lesung (`harness/tools/mutate-keys.sh`) statt einer zweiten
      Implementierung; je Fall skippen bei Stempel + gedecktem je-Check-Key seiner
      `# verify:`-Prüf-Klasse, fehlt ein Teil → fährt; leere-Bestand-Lesart und
      Knopf je §1-Entscheidung; die Skip-Meldung nennt Zahl der gesprungenen Fälle
      und was der Lauf damit **nicht** misst
      ([LH-QA-01](../../../../spec/lastenheft.md#lh-qa-01--keine-halluzinierten-gates-f4-f5-f6)).
      Nachweis: Wache je Form am
      realen Treiber, Teillaufer-Verfahren (Liefer-Punkt 2).
- [x] **Wachen je Skip-Form — fünf Formen:** (1) deckend (Stempel + Key) skippt ·
      (2) Stempel ohne gedeckten Key fährt · (3) fehlender Stempel fährt ·
      (4) `MUTATE_FORCE=1` re-färbt · (5) leerer Bestand fährt. Je Form eine
      [MR-071](../../../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md)-Fall-Anlage,
      deren `# files:` die jeweilige Treiber-Stelle misst; je Form ein Rot am
      realen Treiber, von der Teillaufer-Seite her gesehen (`test/mutations/`,
      [MR-090](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit)).
- [x] **Doku:** [`harness/sensors/mutate.md`](../../../../harness/sensors/mutate.md)
      neuer Abschnitt — was skippt und was fährt, der FORCE-Sinn je getroffener
      Entscheidung, die leere-Bestand-Lesart mit ihrem Unterschied zur
      Konsum-Lesung ([ADR-0116](../../adr/0116-mutations-rot-stempel-je-fall.md)
      Festlegung 5, Koherenz-Klausel: der Deckungs-Satz steht einmal — hier steht
      die Lauf-Auswertung, die Konsum-Auswertung bleibt in ihrer ADR; keine zweite
      Form-Definition. Die Gate-Index-Zelle von
      [`make mutate`](../../../../harness/README.md) trägt die Skip-Lesung je
      Ist-Zellenform — `MUTATE_CASES` fährt genannte Fälle, deckende skippen
      ohne `MUTATE_FORCE`, `MUTATE_FORCE=1` re-färbt alles (Zug `e3ba5654`,
      erweitert je Review-Report 2026-11-30 LOW) — sie bleibt nicht beim
      bloßen Zeiger.
- [x] `make gates` grün.
- [x] Review durchgeführt, Report unter `docs/reviews/` liegt vor
      (`.harness/skills/reviewer.md`) — Rollenwechsel nach Schritt 8 des
      Minimal Agent Workflow (`AGENTS.md` §6), kein Self-Review (Modul 8).
- [x] Beobachtungs-Register (`../observations/`) fortgeschrieben — neues Verzeichnis `BEO-<KUERZEL>/<slug>/` oder eine weitere Datei in dessen `evidence/`; **kein Zaehler wird gesetzt**, er folgt aus den Dateien. Keine Beobachtung angefallen ist ebenfalls eine Antwort und wird in §7 notiert.
- [x] Jedes Risiko aus §6 trägt einen Ausgang (eingetreten / entfallen / weiter offen).
- [x] Die drei Paarungen (Anker · Folge-Slice · Register) sind getragen — im Repo **ohne** Wellen-Betrieb hier geprüft, im Repo **mit** Wellen von der nächsten Welle-Closure (auch für Slices ohne Wellen-Zugehörigkeit).

## 3. Plan (vor Code)

| Datei / Komponente | Änderungs-Art | Begründung |
|---|---|---|
| `harness/tools/mutate.sh` | update | Fall-Auswahl des Laufs liest je-Fall-Deckung, skippt deckende Fälle; Knopf und leere-Bestand-Lesart je §1; Skip-Meldung nennt, was sie nicht misst |
| `harness/tools/mutate-keys.sh` | update | Fall-Deckungs-Lesung wird für beide Aufrufer (Konsum, Lauf) lieferfähig — dieselbe Stelle antwortet die je-Fall-Frage, keine zweite Deckungs-Implementierung |
| `test/mutate-driver.bats` | update | Happy/Boundary/Negative je Skip-Form (§2, LP 2) — rot am realen Treiber, Teillaufer-Verfahren, kein Stub des Deckungs-Pfads |
| `test/mutations/…` (je Form eine Anlage) | neu | [MR-071](../../../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md)-Fall-Anlagen + Wachen: jede der fünf Formen hat ihren Rot am erwarteten Grund |
| `harness/sensors/mutate.md` | update | neuer Abschnitt zum Skip-Vertrag (was skippt/was fährt, FORCE, leere-Bestand-Lesart, Zeiger zum Konsum) |

**Ansatz:** Die Auswahl liest die Deckung **einmal** je Fall-Satz (nicht je
Fall einzeln): aus der Fallmenge und der Deckungs-Antwort entstehen zwei
Züge — fahrend (wie heute) und springend (Meldung „SKIP <n>"; der Beleg-Slot
und die Schreib-/Entzugs-Züge des Schreibers bleiben unberührt). Der
Schreiber-Zug (`--stamp-keys`) bleibt FORCE-gebunden wie heute
([ADR-0116](../../adr/0116-mutations-rot-stempel-je-fall.md) Festlegung 3) —
der Skip ist ein Lesen-Zug, er schreibt und entzieht nichts. Ein
unterbrochener Vollsweep hinterlässt Teilstempel
([`BEO-ALL/stamp-abbruch-hinterlaesst-teilbestand`](../observations/BEO-ALL/stamp-abbruch-hinterlaesst-teilbestand/observation.md));
die Formen (2) und (3) tragen genau diesen Teilbestand.

## 4. Trigger

**Start** (`open` → `next` → `in-progress`): der Auftrag steht — der Mensch
hat den Leseseiten-Befund zur Schließung entschieden (2026-11-30); beim
Übergang setzt `Verantwortlich:` Person und Zweig, der Lauf nimmt seinen
**eigenen** Arbeitsbaum (`git worktree` neben dem Repo — parallel zum
Erstlauf in `/Development/ai-harness-init-faerbelauf`), und der
`open→next`-Move landet auf dem Hauptzweig, vor der Arbeit.

**Rückführungen — vorab benennen, nicht erst im Nachhinein begründen:**

- `in-progress` → `next` (zu groß, zurück zur Zerlegung): der Skip-Zug
  verlangt ein Refactoring der Deckungs-Lesung (`mutate-keys.sh`), das deren
  Antwort je Aufrufer ändert — dann ist die Lesung ein eigener
  Liefer-Gegenstand und wird zu einem Folge-Slice abgespalten; dieser Slice
  schneidet auf Skip + Wachen + Doku zurück.
- `in-progress` → `open` (blockiert): der Erstlauf
  (`slice-mutations-full-smoke-faerbe-lauf`) driftet die Stempel- oder
  je-Check-Key-Form ([ADR-0116](../../adr/0116-mutations-rot-stempel-je-fall.md)
  Festlegungen 1–3), sodass die Lesung gegen ein Format gebaut würde, das sie
  am Merge nicht mehr findet — bis dessen Merge auf `main`.

## 5. Closure-Trigger

DoD vollständig (jede der fünf Skip-Formen einmal **rot am realen Treiber**
gesehen — der Rot-Beleg je Testfall steht im Übergabe-Bericht, nicht nur die
grüne Suite) + `make gates` grün + Review-Report unter `docs/reviews/` +
Closure-Notiz mit Lerneintrag; jedes Risiko aus §6 mit Ausgang. Wellenlos:
die drei Paarungen trägt die §7 selbst.

## 6. Risiken und offene Punkte

- **Prädikat-Differenz zum Konsum:** eine zweite Deckungs-Implementierung im
  Treiber driftet gegen `mutate-keys.sh konsum` — Konsum und Lauf antworten
  je Fall verschieden, das Splitting aus
  [ADR-0116](../../adr/0116-mutations-rot-stempel-je-fall.md) Festlegung 4
  verliert seine Paarung — **Ausgang:**
  entfallen — die Deckung läuft über die geteilte Konsum-Lesung
  (`harness/tools/mutate-keys.sh`), eine Implementierung je Fall-Frage; die
  Paarung Konsum↔Lauf trägt je Wache am realen Treiber (Anlagen 885–889,
  Rot-Fahrten je Frisch-Rotation 5/5).
- **FORCE-Semantik-Kollision:** `MUTATE_FORCE` bedeutet heute *
  Zustimmung zum vollen Lauf* (Sperre frei, Schreiber-Zug, Beleg-Übersprung
  aus); der Default-Vorschlag aus §1 legt zusätzlich „re-färbt alles" hinein,
  und die leere-Bestand-Lesart kann dem Vollauf ohne FORCE einen vollen Lauf
  gestatten — die heutige Sperre-Bedeutung wird unterlaufen — **Ausgang:**
  entfallen — die getroffene §1-Entscheidung (2026-11-30, Zug `d609f497`)
  trägt die Lesart: deckende genannte Fälle skippen ohne `MUTATE_FORCE`,
  `MUTATE_FORCE=1` re-färbt alles, und die Reichweite steht — Beleg-Ausgang
  und Vollauf-Sperre vor der Lesung, sie trägt Teilläufe und CI-Shards, nie
  den Vollauf; die SKIP-Meldung nennt, was der Lauf nicht misst (Zug
  `e3ba5654`, je
  [`harness/sensors/mutate.md`](../../../../harness/sensors/mutate.md)
  §Skip-Lesung). Eine Sperre wird damit nicht unterlaufen — der Vollauf fährt
  je Sperre; ein beobachteter Einbruch ist eine neue Beobachtung.
- **Leerer Bestand (Erstbestand-Übergang):** die Leer-Lesart schlägt in einen
  Fehler um — jeder Lauf bricht, bis der erste Vollauf schreibt — **Ausgang:**
  entfallen — die Leer-Lesart fährt je reale Probe am leeren Bestand (Exit 0,
  kein Abbruch); Form (5) trägt sie je Anlage
  `889-stempel-skip-leerer-bestand-faehrt`, rot am realen Treiber.
- **Teilbestand:** ein unterbrochener Vollsweep lässt Teilstempel stehen
  ([`BEO-ALL/stamp-abbruch-hinterlaesst-teilbestand`](../observations/BEO-ALL/stamp-abbruch-hinterlaesst-teilbestand/observation.md),
  1×); skippt der Lauf über Teilbestand einen nicht deckenden Fall, schluckt
  er einen Befund — **Ausgang:**
  entfallen — die Wachen (2) und (3) tragen je fehlendem Teil „fahrt" (Anlagen
  `886-stempel-skip-key-ohne-deckung-faehrt` und
  `887-stempel-skip-stempel-fehlt-faehrt`, rot am realen Treiber), und die
  SKIP-Meldung nennt, was der Lauf nicht misst — der Befund wird nicht
  geschluckt.
- **3×-Übertritt der Stempel-Klasse:**
  [`BEO-ALL/rot-stempel-zug-haelt-keinen-eigenen-waechter`](../observations/BEO-ALL/rot-stempel-zug-haelt-keinen-eigenen-waechter/observation.md)
  (2×) erfüllt mit der Lesung die Schwelle — die Schreiber-Pflicht bleibt
  wächterlos — **Ausgang:**
  weiter offen → die Reihung Schreiber · Konsum-Lesung · Lauf-Lesung trägt je
  Member keinen eigenen Wächter; die Antwort ist als Folge-Slice geplant —
  `slice-rot-stempel-satz-aktualitaet-waechter` je Register-Stand (*geplant*
  je konsum-Closure), Vermerke je §7.

## 7. Closure-Notiz

- **Was hat funktioniert:** die geteilte Konsum-Lesung trägt die Deckung des
  Laufs — keine zweite Deckungs-Implementierung; alle fünf Skip-Formen
  trugen ihren Rot am realen Treiber (Anlagen 885–889, je Frisch-Rotation
  5/5, „5 ok, 0 Befund", TEILLAUF 5 von 870, Beleg-Slot unberührt, kein
  Basis-Zug); `mutate-greift` 870/870 frisch — kein Wächter der
  Fall-Anlagen entzahnte sich durch den Skip-Zug. Review 8f3fb9e2: 0 HIGH,
  0 MEDIUM.
- **Was ging anders als geplant:** die Gate-Index-Zelle von `make mutate`
  trägt mehr als der Plan versprach (Review-LOW, Nachzüge je `e3ba5654`) —
  §2 DoD-3 ist je Begründung auf die erweiterte Zellenform korrigiert. Die
  Knopf-Entscheidung fiel mit dem Code-Zug `d609f497` statt vor der Arbeit
  am Menschen; sie steht je §1. Die Anlagen-Doppelung der zwei
  Nachbar-Zweige (Review-INFO 880) tragen dieser Zweig und main nicht —
  weder eine 880- noch eine 881-Anlage in `test/mutations/` (`ls` → leer);
  die Lösung liegt je isolation-Zweig (`07514499`, in diesem Stand nicht
  abrufbar) und kommt mit dessen Merge.
- **Steering-Loop-Eintrag:** die Lauf-Lesung ist die dritte Member-Ausprägung
  der je-Fall-Rot-Stempel-Klasse ohne eigenen Wächter — gezählt, **geplant,
  nicht verkörpert** (kein `liegt in`): die Antwort ist
  `slice-rot-stempel-satz-aktualitaet-waechter`, geöffnet je konsum-Closure
  (Zweig `slice-stamp-keys-konsum-formen`, Züge `4f0b76b7`/`9d87a5e1`,
  Register-Stand *geplant* je 3. Beleg) — die Datei kommt mit dessen Merge;
  hier kein doppelter Kennungs-Zug. Auslöser:
  [`BEO-ALL/rot-stempel-zug-haelt-keinen-eigenen-waechter`](../observations/BEO-ALL/rot-stempel-zug-haelt-keinen-eigenen-waechter/observation.md)
  (Schreiber, Konsum-Lesung, Lauf-Lesung — 3×).
- **Beobachtungs-Register (`../observations/`):**
  `evidence/slice-mutate-lauf-stempel-skip.md` ergänzt in
  [`BEO-ALL/mutate-auswahl-sieht-anlagen-vor-dem-claim-commit-nie`](../observations/BEO-ALL/mutate-auswahl-sieht-anlagen-vor-dem-claim-commit-nie/observation.md)
  — Zähler steht damit bei 3×, Stand *geplant*, Folge-Slice s. u.; keine
  weitere Beobachtung angefallen (Antwort je Plan-Vorgabe).
- **Folge-Slices:**
  [`slice-mutations-range-deckung-hat-einen-waechter`](../open/slice-mutations-range-deckung-hat-einen-waechter.md)
  (Ein Wächter hält die Range-Deckung der Fall-Auswahl) — ist eine Datei in
  `open/`; `slice-rot-stempel-satz-aktualitaet-waechter` je konsum-Closure —
  siehe oben.
- **Risiken aus §6:** 1 entfallen (geteilte Konsum-Lesung, Paarung je Wache)
  · 2 entfallen (getroffene §1-Entscheidung, Reichweite je SKIP-Lesung, SKIP-
  Meldung nennt die Nicht-Messung) · 3 entfallen (reale Leere-Bestand-Probe,
  Form 5 je Anlage 889) · 4 entfallen (Wachen 2/3 fahren je fehlendem Teil,
  SKIP-Meldung nennt die Nicht-Messung) · 5 weiter offen → Folge-Slice
  `slice-rot-stempel-satz-aktualitaet-waechter` (s. o.).
- **Drei Paarungen:** Anker — die verkörperte Form trägt der SKIP-Lesungs-
  Abschnitt je
  [`harness/sensors/mutate.md`](../../../../harness/sensors/mutate.md)
  (`seit slice-mutate-lauf-stempel-skip`, Anlagen 885–889 je benannt) ·
  Folge-Slices — beide Kennungen oben; die Datei des einen reist je Merge ·
  Register — der mutate-auswahl-Eintrag trägt Stand *geplant* über der
  Schwelle (`make register-ausgang`); der rot-stempel-Eintrag trägt ihn je
  konsum-Closure-Stand.

## 8. Sub-Area-Prüfungen und Modus-Begründung

**Vorgelagert — Sub-Area-Wahl prüfen:** Eine Sub-Area, „Mutations-Laufwerkzeuge"
(`harness/tools/mutate.sh` + `harness/tools/mutate-keys.sh`,
`harness/sensors/mutate.md`, `test/mutations/` und `test/mutate*.bats` — die
Selektions-/Zuteilungs-Seite eines Werkzeugs samt Fall-Anlagen und Sensor-Doku;
nicht der CI-Branch-Lauf, der eine eigene Werkzeug-Datei und eigene Konventionen
trägt). Drei Achsen: Konventionen-Dichte ([MR-071](../../../../harness/conventions.md),
[MR-090](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit),
[MR-025](../../../../harness/conventions.md#mr-025--eine-zahl-im-text-steht-neben-dem-kommando-das-sie-liefert)),
Phase-Reife (Phase 5 — Night-Sweep in CI, `make mutate-greift` in `make gates`),
Evidenz-Risiko (Register-Treffer, unten) — Schwelle ≥ 2 erfüllt; zu grob ist sie
nicht: alle Pfade tragen denselben Treiber-Vertrag und dieselbe Fall-Anlage-Form.

**Vorgelagert — offene Beobachtungen sichten:** Register durchgegangen
(gemergter Stand, `main` auf `1c344e52`, alle Treffer unter
`BEO-ALL/` und `BEO-TOOLS/` geprüft — Treffer je Zähler-Stand):

- [`BEO-ALL/rot-stempel-zug-haelt-keinen-eigenen-waechter`](../observations/BEO-ALL/rot-stempel-zug-haelt-keinen-eigenen-waechter/observation.md)
  — **2×**, direkt getroffen: der Slice baut das dritte Member derselben
  Stempel-Klasse (Schreiber, Konsum-Lesung, Lauf-Lesung) → **3×-Übertritt mit
  diesem Slice**; Lücke, nicht Note — Verkörperung/Folge-Slice in §7.
- [`BEO-ALL/mutate-beleg-verfaellt-mit-jedem-commit-und-jedem-nachsehen-lauf`](../observations/BEO-ALL/mutate-beleg-verfaellt-mit-jedem-commit-und-jedem-nachsehen-lauf/observation.md)
  — **4×**, die Sub-Area `*` trifft jede; der Skip ist die Schließrichtung
  dieses Preises (Nachsehen-Lauf ohne Beleg-Verfall), löst den Eintrag aber
  nicht: der Baum-Schlüssel verfällt weiter.
- [`BEO-ALL/stamp-abbruch-hinterlaesst-teilbestand`](../observations/BEO-ALL/stamp-abbruch-hinterlaesst-teilbestand/observation.md)
  — **1×**, Teilbestand → je fehlendem Teil fahren (Formen 2/3).
- [`BEO-TOOLS/nicht-gate-werkzeug-ohne-funktionalen-waechter`](../observations/BEO-TOOLS/nicht-gate-werkzeug-ohne-funktionalen-waechter/observation.md)
  — **1×**, neue Skip-Wachen bekommen je
  [MR-071](../../../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md)-Fall-Anlagen.
- `BEO-ALL/konsum-skizze-traegt-adresse-ohne-slice-datei` — 0 Belege, hier nur
  Rand-Bezug (Konsum-Adressform, kein Treffer dieser Sub-Area).

### Sub-Area: Mutations-Laufwerkzeuge

- **Modus:** BF — der Code trägt den Vertrag, die Doku folgt
  (`harness/sensors/mutate.md` dokumentiert den Ist-Vertrag des Treibers; der
  Skip-Abschnitt folgt der Implementation je §3.7, Code führt).
- **Konventionen-Dichte:** hoch —
  [MR-071](../../../../harness/conventions.md) (Fall-Anlage misst ihre
  `sed`-Muster),
  [MR-090](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit)
  (Fall-Anker am Commit),
  [MR-025](../../../../harness/conventions.md#mr-025--eine-zahl-im-text-steht-neben-dem-kommando-das-sie-liefert)
  (Zahl neben ihrem Kommando); dazu die ADRs
  [ADR-0116](../../adr/0116-mutations-rot-stempel-je-fall.md),
  [ADR-0111](../../adr/0111-ci-stempel-eingecheckt-committed-je-check-keys.md),
  [ADR-0035](../../adr/0035-beleg-statt-lauf-und-die-bezugsmenge-des-schluessels.md).
- **Phase-Reife:** Phase 5 — der Treiber fährt produktiv als Night-Sweep
  (`mutate.yml`) und über `make mutate-greift` in `make gates`; die
  Stempel-Klasse ist seit `slice-stamp-keys-parser-nachzug` committet und
  gemessen.
- **Evidenz-/Diskrepanz-Risiko:** hoch genug, um zu zählen — drei Treffer in
  dieser Sub-Area (oben mit Zähler-Ständen); der 3×-Übertritt von
  `rot-stempel-zug-haelt-keinen-eigenen-waechter` macht den Eintrag zur Lücke
  und braucht seinen eigenen Folge-Slice bzw. Verkörperung.
- **Reconciliation-Aufwand:** gering — kein Inventur-Fund, keine
  Graduation; einziger Folge-Trigger ist der 3×-Übertritt (§7).
