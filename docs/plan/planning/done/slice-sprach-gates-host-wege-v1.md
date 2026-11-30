# Slice slice-sprach-gates-host-wege-v1: die Sprach-Toolchain-Gates tragen je einen Host-Weg

**Lifecycle:** Der Zustand dieses Slice ist das Verzeichnis, in dem diese
Datei liegt — eines von `open/`, `next/`, `in-progress/`, `done/`. Er
wechselt nur durch `git mv`, siehe
Baseline-Regelwerk `modul-05-planning-harness.md` §Lifecycle als State Machine.
Übernimmt ein anderer Slice den Gegenstand oder entfällt er, geht diese Datei
aus `next/` nach `done/` — §7 nennt in der Zeile `Gegenstand:` Kennung oder
Grund, die Liefer-Punkte der DoD bleiben leer.

**Welle:** — wellenlose Lieferung (Namens-Form je
[`MR-057`](../../../../harness/conventions.md#mr-057--die-kennungs-form-für-neue-slices-und-wellen-ist-der-name-nicht-die-nummer));
die vorige Wellen-Zugehörigkeit des Gegenstands
([welle-ohne-docker](../done/welle-ohne-docker.md)) ist geschlossen — die
Umplanung trägt das Drift-Log der Roadmap, hier steht sie als `Gegenstand:`-Übernahme.

**Übernimmt:** [slice-full-smoke-gates-echt-gruen](../done/slice-full-smoke-gates-echt-gruen.md)
— LP1-Teil 1d und LP2 (§4 dessen Rückführung 2026-11-29
§*Schnitt des Folge-Slices*, §7 dessen Closure-Notiz). Der 1c-Lieferstand
(a-check-Hol-Carrier der Emission-Tore, `make acheck-fetch` je Pin) ist
Voraussetzung, nicht Arbeit dieses Slices.

**Bezug:**
[`LH-QA-01`](../../../../spec/lastenheft.md#lh-qa-01--keine-halluzinierten-gates-f4-f5-f6)
(die Messmethode „`make gates` grün out-of-the-box" — die 1d-Restmenge des
vollen Nachweises),
[`LH-QA-03`](../../../../spec/lastenheft.md#lh-qa-03--minimale-abhängigkeiten),
[`ADR-0109`](../../adr/0109-gates-lauefer-docker-los-image-weg-opt-in.md),
[`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit)
(Anlage-Disziplin je neuem Fall).

**Berührte Spec-Stellen:** `spec/spezifikation.md` — die E2E-Stufen-Deklarationen
im Umfang der 1d-Rest-Stufen. Der Verweis zeigt **aufwärts**; die Deklarationen
werden nicht still geändert.

**Verantwortlich:** pt9912 (Zweig slice-sprach-gates-host-wege-v1)

**Autor:** pt9912 (Rolle Planner, Closure-Lauf slice-full-smoke-gates-echt-gruen). **Datum:** 2026-11-29.

---

## 1. Ziel und Abgrenzung

**Ziel:** die daemon-gebundene Rest-Spur des `full-smoke` trägt den Host-Weg.
Zwei Gegenstände je §4 der Rückführung des Gebers:

- **1d — die Docker-Builds der Code-Gates des Mono-Repos:** fünf
  Sprach-Toolchain-Wegs (cmake, gradle, pytest/mypy, dotnet,
  JVM-checkstyle — ein Skelett je Teil, Form der Rückführung von
  [`slice-emittierte-gates-host-pfad`](../done/slice-emittierte-gates-host-pfad.md)
  §4: die Inventar-Ableitung liefert je Sprach-Skelett `nil`); die
  hexslice-gates-Stufen des `full-smoke` tragen danach je einen host-nativen
  Träger an ihren `make gates`-Aufrufen.
- **LP2 — die Mutate-Spur:** der Mutations-Treiber entlässt die
  `full-smoke`-Spur aus der Daemon-Vorbedingung in derselben Form wie die
  `smoke`-Spur
  ([`slice-mutate-treiber-host-modi`](../done/slice-mutate-treiber-host-modi.md)),
  wenn die 1d-Restmenge trägt; danach färben die 65 `full-smoke`-Fälle der
  Mutations-Anlage über einen Treiber-Lauf ohne Docker-Daemon.

**Ausdrücklich NICHT in diesem Slice** — je Punkt mit Begründung:

- **Die Carrier-Besorgung im Bootstrap-Lauf** — ein anderer Vorgang; sie ist
  als Ausgang des Eintrags
  [`BEO-ALL/bootstrap-braucht-den-carrier-von-aussen`](../observations/BEO-ALL/bootstrap-braucht-den-carrier-von-aussen/state.md)
  adressiert (Mikroposten je dessen §Ausgangs-Vorschlag) und bleibt dort
  hängen, wenn sie hier nichts trägt.
- **Die Stufen-Deklarationen der E2E-Abdeckung** — sie werden nicht still
  geändert ([`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit));
  ein Wegfall einer Deklaration ist eine Senkung mit ADR (§3.5), kein Teil
  dieses Slices.
- ~~**Das tool-generierte `a-check.mk` des Modul-Roots** — Bestand bleibt
  bewusst stehen~~ **in den Lieferstand gezogen (Entscheidung je Lauf,
  2026-11-29, vorgelegt vom Auftraggeber):** die Adaption (`AdaptArchMK`)
  trägt dem Root-`a-check.mk` dieselbe Carrier-Auswahl-Form an, die das
  modul-scoped Fragment und die d-check-Emission tragen — die Rezepte fahren
  am Carrier (`A_CHECK_CARRIER`), wenn die Ablage liegt, sonst bleibt der
  docker-Lauf der Rückfall am opt-in Weg. Gemessen ist LP1 (vollgrün ohne
  Daemon): der bisherige Ausschluss machte sie unerreichbar — die Root-Stufen
  27–29 fahren das tool-generierte Target. Die Grenze im
  [`acheck-fetch`-Sensor](../../../../harness/sensors/acheck-fetch.md) zieht
  den Text nach.

## 2. Definition of Done

- [x] **Liefer-Punkt 1:** `make full-smoke` läuft auf einem Host **ohne**
      Docker-Daemon **vollgrün** (Exit 0) — die 1d-Stufen tragen je einen
      host-nativen Träger, die Stufen-Deklarationen bleiben unverändert.
      **Beleg:** Stempel-gebunden — sieben `full-smoke-passed`-Keys je Variante
      je Sprache auf main, je
      [`ADR-0113`](../../adr/0113-der-e2e-stempel-wird-je-variante-gestempelt.md)
      Festlegung 4; kein Voll-Lauf wiederholt (Stunden-Kosten) —
      [Verifikations-Bericht](../../../reviews/2026-11-30-slice-sprach-gates-host-wege-v1-verify.md).
- [ ] **Liefer-Punkt 2:** der Mutations-Treiber entlässt die
      `full-smoke`-Spur aus der Daemon-Vorbedingung; die 65 `full-smoke`-Fälle
      der Mutations-Anlage färben über einen Treiber-Lauf ohne Daemon
      (Treiber-Lauf mit Befund am Fall-Ausgang), je Fall
      [`MR-071`](../../../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md)/[MR-090](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit).
      **Offen:** der Mechanismus ist bestätigt (Liste `daemon_gebundene_modi`
      leer, Wache frisch ok, rot je Zurücksetzen der Liste), aber kein Fall
      der 65 färbte je in einem **gültigen** Lauf — die vier CI-Mutations-Zweige
      fielen an der Infrastruktur-Fallklasse (je
      [Verifikations-Bericht](../../../reviews/2026-11-30-slice-sprach-gates-host-wege-v1-verify.md)).
      Ausgang je §6 →
      [slice-mutations-full-smoke-faerbe-lauf](../in-progress/slice-mutations-full-smoke-faerbe-lauf.md).
- [x] **Liefer-Punkt 3:** der Beleg-Marker der hexslice-gates-Stufen misst den
      ausgeführten Rezept-Zweig, nicht die Quell-Form der Rezept-Zeile
      (Übergabe F-4 des Reviews 2026-11-29 an
      [`slice-full-smoke-gates-echt-gruen`](../done/slice-full-smoke-gates-echt-gruen.md)
      — `'apps/pythonhexslice":/src:ro'`, die Rezept-Zeilen `harness/tools/full-smoke.sh` (Rezept-Auswahl je Stufe, Zeilen ~3239–3243 je Ist je `--print-mk`-Form) <!-- d-check:ignore (Zellen-Anker-Pfad: die Stellen wandern je Stufe-Zug, die Zeilenform trägt die Ort-Zeile der Deklaration) -->).
      **Beleg:** bestätigt am Code — die Marker messen das Echo des gelaufenen
      Rezept-Zweigs — je
      [Verifikations-Bericht](../../../reviews/2026-11-30-slice-sprach-gates-host-wege-v1-verify.md);
      der Rot-Beleg der Anlage (Fall 622 et al.) hängt am selben ungültigen
      Treiber-Lauf wie LP2 — benannt, nicht verdeckt.
- [x] `make gates` grün (**Beleg:** je Stempel `0e558f80` / `0878fd4f`,
      Teildrift je Deckung frisch, Rest gedeckt je
      [`ADR-0108`](../../adr/0108-stempel-synthese-je-check-pruefgegenstand.md)
      Festlegung 3).
- [x] Review durchgeführt, Report unter `docs/reviews/` liegt vor
      (`.harness/skills/reviewer.md`) — kein Self-Review (Modul 8):
      [docs/reviews/2026-11-29-slice-sprach-gates-host-wege-v1.md](../../../reviews/2026-11-29-slice-sprach-gates-host-wege-v1.md)
      (0 HIGH · 1 MEDIUM F-1 · 4 LOW · 1 INFO; F-1 je Verifikation nachgezogen).
- [x] Doku-Update, falls ein öffentlicher Vertrag berührt ist — der
      F-1-Nachzug je drei Stellen ist geleistet (Makefile-Kommentar,
      [`harness/sensors/mutate.md`](../../../../harness/sensors/mutate.md) §Umgebungs-Vorbedingung,
      [`harness/sensors/full-smoke.md`](../../../../harness/sensors/full-smoke.md));
      die Rest-Mention `mutate.md:76` ist als korrekt geurteilt (Sperre
      mechanisch angedrahtet, Zustand trägt die Vorbedingungs-Sektion) je
      [Verifikations-Bericht](../../../reviews/2026-11-30-slice-sprach-gates-host-wege-v1-verify.md).
- [x] Closure-Notiz mit Steering-Loop-Lerneintrag (§7).
- [x] Beobachtungs-Register (`../observations/`) fortgeschrieben —
      F-6 (Kotlin-Root-Race) als Neuanlage, §7.
- [x] Jedes Risiko aus §6 trägt einen Ausgang.
- [x] Die drei Paarungen (Anker · Folge-Slice · Register) sind getragen —
      im Repo ohne Wellen-Betrieb hier geprüft, **nach dem `git mv`**
      (je Commit dieses Nachzugs, geprüft am 2026-11-30).

## 3. Plan (vor Code)

| Datei / Komponente | Änderungs-Art | Begründung |
|---|---|---|
| `internal/gen/` Inventar-Ableitung je Sprach-Skelett | update | je Toolchain-Weg ein Inventar-Soll an der Stelle der `nil`-Ableitung (Form der Rückführung von [`slice-emittierte-gates-host-pfad`](../done/slice-emittierte-gates-host-pfad.md) §4) |
| `Makefile` / emittierte Gate-Fragmente je Skelett | update | host-native Rezept-Form je Toolchain-Weg (`A_CHECK_CARRIER`-Vorbild je Carrier-Wahl) |
| `harness/tools/full-smoke.sh` | update | die 1d-Stufen hängen je Weg an ihre `make gates`-Aufrufe; der Beleg-Marker (LP3) folgt dem ausgeführten Rezept-Zweig |
| `harness/tools/mutate.sh` | update | Entlassung der `full-smoke`-Spur aus der Daemon-Vorbedingung, wenn 1d trägt |
| `test/mutations/` (je Fall) | neu/update | Färbung-Nachweis je `# verify: full-smoke`-Fall; die `# expect:`-Form je Fall führen ([`MR-071`](../../../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md)/[MR-090](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit)) |

## 4. Trigger

**Start** (`next` → `in-progress`):
[`slice-full-smoke-gates-echt-gruen`](../done/slice-full-smoke-gates-echt-gruen.md)
liegt in `done/` und sein 1c-Lieferstand trägt (§7 dessen Closure-Notiz);
Priorisierung setzt `Verantwortlich:`.

**Rückführungen — vorab benennen:**

- `in-progress` → `next`: mehr als drei Liefer-Punkte — etwa, wenn ein
  Toolchain-Weg eine eigene Emittierungs-Ebene braucht und je Skelett
  re-slicen will → re-slicen je Weg.
- `in-progress` → `open`: ein Toolchain-Weg hat keinen Träger, den der
  Host-Vorrat trägt — dann Carveout-Klärung an der
  [`ADR-0109`](../../adr/0109-gates-lauefer-docker-los-image-weg-opt-in.md)-Fassung;
  die Stufen-Deklaration wird neu formuliert, nicht still geändert.

## 5. Closure-Trigger

DoD (§2) vollständig; der reale Lauf `make full-smoke` (vollgrün, Exit 0, ohne
Docker-Daemon — nun inklusive der 1d-Stufen) und der Färbungs-Lauf eines
Treiber-Laufs über die entlassene `full-smoke`-Spur im Verifikations-Bericht.
Closure-Notiz mit Lerneintrag. *(Der Färbungs-Lauf trägt kein gültiges
Ergebnis — sein Ausgang steht je §6; die Closure fällt mit dem
Verifikations-Bericht, nicht mit einem wiederholten Voll-Lauf.)*

## 6. Risiken und offene Punkte

- **F-4 (Übergabe des Reviews 2026-11-29, INFO): der Beleg-Marker misst die
  Quell-Form der Rezept-Zeile** (`'apps/pythonhexslice":/src:ro'`,
  die Rezept-Zeilen `harness/tools/full-smoke.sh` (Rezept-Auswahl je Stufe, Zeilen ~3239–3243 je Ist je `--print-mk`-Form) <!-- d-check:ignore (Zellen-Anker-Pfad: die Stellen wandern je Stufe-Zug, die Zeilenform trägt die Ort-Zeile der Deklaration) -->) — **Ausgang:**
  entfallen — der Marker misst den ausgeführten Rezept-Zweig je Stufe
  (LP3, je
  [Verifikations-Bericht](../../../reviews/2026-11-30-slice-sprach-gates-host-wege-v1-verify.md) am Code);
  der Rot-Beleg der Anlagen 622/684/697/718 hängt am selben ungültigen
  Treiber-Lauf wie LP2 — benannt, nicht verdeckt.
- **Die 65 `full-smoke`-Fälle der Mutations-Anlage färben erst nach LP2** —
  **Ausgang:** eingetreten →
  [slice-mutations-full-smoke-faerbe-lauf](../in-progress/slice-mutations-full-smoke-faerbe-lauf.md):
  kein Fall der Menge färbte je in einem gültigen Lauf — die vier
  CI-Mutations-Zweige fielen an der Infrastruktur-Fallklasse (je
  [Verifikations-Bericht](../../../reviews/2026-11-30-slice-sprach-gates-host-wege-v1-verify.md));
  mit dem Carrier-Vorabzug aus
  [`slice-mutations-vorabzug-carrier-30s`](../done/slice-mutations-vorabzug-carrier-30s.md)
  (`53a125c4`) trägt der Nachzug-Lauf die je-Fall-Rot-Stempel. (Der
  Plan-Wortlaut sagte 63 — gegen den Bestand von 65 korrigiert in diesem
  Commit, je Verifikations-Bericht.)
- **Je Toolchain-Weg driftet das Inventar-Soll gegen die Skelett-Pins**
  (Freshness-Anlagen je Pin-Stelle) — **Ausgang:** entfallen — der
  LP1-Vollgrün-Lauf ohne Daemon trägt die Ableitung gegen die Pins
  (Stempel je Variante je Sprache); Pin-Sprünge bleiben nächtlich je
  Freshness-Anlage sichtbar (`freshness-kotlin`/`freshness-java`), ein
  Pin-Sprung neutralisiert keinen Fall (Vorbild
  `TestGenerate_GoVersionThreaded`).

## 7. Closure-Notiz

Gefüllt vor dem `git mv` (Rolle Planner, 2026-11-30); die drei Paarungen
fahren in einem eigenen Commit nach dem Move. Quellen: der
[Verifikations-Bericht](../../../reviews/2026-11-30-slice-sprach-gates-host-wege-v1-verify.md)
(Zweig-Tip `0878fd4f`, je-Check-Keys `0e558f80`) und der
[Review-Report](../../../reviews/2026-11-29-slice-sprach-gates-host-wege-v1.md)
(0 HIGH · 1 MEDIUM F-1 · 4 LOW · 1 INFO — F-1 je Verifikation nachgezogen).

- **Was hat funktioniert:** LP1 — `make full-smoke` ohne Docker-Daemon
  vollgrün (Exit 0), Stempel-gebunden über sieben `full-smoke-passed`-Keys je
  Variante je Sprache (je
  [`ADR-0113`](../../adr/0113-der-e2e-stempel-wird-je-variante-gestempelt.md)
  Festlegung 4); LP3 — der Beleg-Marker misst den ausgeführten Rezept-Zweig
  je Stufe; die Daemon-Vorbedingung ist aus der Mutations-Spur entlassen
  (`daemon_gebundene_modi` leer, Wache frisch ok, rot je Zurücksetzen der
  Liste); die Root-a-check-Adaption trägt dem tool-generierten
  `a-check.mk` des Modul-Roots die Carrier-Auswahl-Form an (Root-Stufen 27–29
  am Carrier); der F-1-Doku-Nachzug je drei Stellen.
- **Was ging anders als geplant:** (1) kein gültiger Färbungs-Lauf — die vier
  CI-Mutations-Zweige des Slices fielen an der Infrastruktur-Fallklasse,
  kein Fall der 65 färbte je; LP2 bleibt offen mit Adresse (unten).
  (2) Zahl-Drift 63→65 im Plan-Wortlaut (Bestand 65 `# verify: full-smoke`,
  je Verifikations-Bericht; hier im Wortlaut korrigiert). (3) Das
  tool-generierte `a-check.mk` des Modul-Roots kam nachträglich in den
  Lieferstand (Entscheidung je Auftraggeber, 2026-11-29) — §1 trägt die
  Grenz-Änderung, nicht einen stillen Wegfall. (4) F-1 (MEDIUM) wurde je
  Verifikation nachgezogen — Verhalten entlassen, Prosa fährt das alte Soll,
  drei Stellen nachgezogen.
**Gegenstand:** die offene LP2-Hälfte (Färbung der 65 `full-smoke`-Fälle) —
übernommen von
[slice-mutations-full-smoke-faerbe-lauf](../in-progress/slice-mutations-full-smoke-faerbe-lauf.md);
LP1/LP3 bleiben hier geliefert, die DoD-Zeile LP2 steht bewusst offen je
Beleg — diese Zeile trägt die Marken-Form je Struktur-Regel
(open-tasks-require-marker), keine Stilllegung des Slices.

- **Steering-Loop-Eintrag:** geschärfte Regel — **ein Färbungs-Beleg der
  Mutations-Anlage trägt nur aus einem Lauf, der die Vorabzüge passiert hat;
  fällt ein Mutations-Lauf an der Infrastruktur-Fallklasse, trägt kein Fall
  der Menge einen gültigen Beleg, und der Stempel eines solchen Laufs belegt
  keine Färbung** — Pflichtfeld: `liegt in harness/sensors/mutate.md §Gültige
  Färbungs-Läufe`, der Anker `seit slice-sprach-gates-host-wege-v1` steht an
  dessen Überschrift. Auslöser: die eigene Beobachtung dieser Closure (die
  vier Infrastruktur-Fälle der CI-Mutations-Zweige, je Verifikations-Bericht).
- **Beobachtungs-Register (`../observations/`):**
  [`BEO-ALL/kotlin-root-incremental-race-einmalig-ohne-verdikt-wirkung`](../observations/BEO-ALL/kotlin-root-incremental-race-einmalig-ohne-verdikt-wirkung/observation.md)
  neu angelegt (Review F-6, INFO), Beleg
  [`evidence/slice-sprach-gates-host-wege-v1.md`](../observations/BEO-ALL/kotlin-root-incremental-race-einmalig-ohne-verdikt-wirkung/evidence/slice-sprach-gates-host-wege-v1.md),
  Zähler 1, unter der Schwelle.
- **Folge-Slice:**
  [slice-mutations-full-smoke-faerbe-lauf](../in-progress/slice-mutations-full-smoke-faerbe-lauf.md)
  — nimmt den gültigen Färbungs-Lauf an (Übernimmt je dessen §1) und trägt
  den LP2-Ausgang aus §6.
- **Risiken aus §6:** je drei Ausgänge, je Zeile in §6 — F-4 entfallen (LP3
  trägt) · Färbungs-Lauf eingetreten (→ Folge-Slice) · Inventar-Pins
  entfallen (LP1-Vollgrün je Stempel; Freshness-Anlagen nächtlich).
- **Drei Paarungen:** (kein Wellen-Betrieb — Anker · Folge-Slice · Register)
  **geprüft am 2026-11-30, nach dem `git mv`** — Anker: `harness/sensors/mutate.md` existiert ab Repo-Wurzel und trägt den Anker `seit slice-sprach-gates-host-wege-v1` je Überschrift §Gültige Färbungs-Läufe (grep → 1) · Folge-Slice: `slice-mutations-full-smoke-faerbe-lauf` existiert je als Datei unter `next/` · Register: `BEO-ALL/kotlin-root-incremental-race-einmalig-ohne-verdikt-wirkung` trägt ein nicht leeres `evidence/` (1 Beleg) — zweite Hälfte über das ganze Register: 2 Verzeichnisse ohne Beleg, namentlich `BEO-ALL/einstiegs-datei-weicht-von-der-pflichtgliederung-ab` und `BEO-ALL/konsum-skizze-traegt-adresse-ohne-slice-datei`; nicht als getragen behauptet.

## 8. Sub-Area-Prüfungen und Modus-Begründung

**Vorgelagert — Sub-Area-Wahl prüfen:** berührt sind `harness/tools/`
(Kürzel `TOOLS`) und `*` (Kürzel `ALL`); beide erfüllen die Schwelle ≥ 2
von 3 Achsen.

**Vorgelagert — offene Beobachtungen sichten:** Register gemergt gelesen.
Treffer:

- [`BEO-ALL/bootstrap-braucht-den-carrier-von-aussen`](../observations/BEO-ALL/bootstrap-braucht-den-carrier-von-aussen/state.md)
  — **2×** (je Belege dieses Registers; der zweite Beleg aus der Closure des
  Gebers 2026-11-29, Klasse *Rezept fragt die Variable, nicht die Ablage*).
  Kein Übertritt in diesem Slice — der Carrier-Besorgungs-Weg ist hier
  ausgeschlossen (§1); ein dritter Treffer wäre eine Lücke und brauchte
  einen eigenen Folge-Slice.
- [`BEO-ALL/full-smoke-fall-expect-pinnt-nicht-die-ursache`](../observations/BEO-ALL/full-smoke-fall-expect-pinnt-nicht-die-ursache/state.md)
  — 2×: bei LP2 die `# expect:`-Form je Fall
  ([`MR-071`](../../../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md)/[MR-090](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit))
  führen.

**Modus-Begründungsblock — Umfang:** alle berührten Sub-Areas GF — der
Modus-Begründungsblock entfällt.
