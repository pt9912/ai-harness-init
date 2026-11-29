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
  wenn die 1d-Restmenge trägt; danach färben die 63 `full-smoke`-Fälle der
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

- [ ] **Liefer-Punkt 1:** `make full-smoke` läuft auf einem Host **ohne**
      Docker-Daemon **vollgrün** (Exit 0) — die 1d-Stufen tragen je einen
      host-nativen Träger, die Stufen-Deklarationen bleiben unverändert.
- [ ] **Liefer-Punkt 2:** der Mutations-Treiber entlässt die
      `full-smoke`-Spur aus der Daemon-Vorbedingung; die 63 `full-smoke`-Fälle
      der Mutations-Anlage färben über einen Treiber-Lauf ohne Daemon
      (Treiber-Lauf mit Befund am Fall-Ausgang), je Fall
      [`MR-071`](../../../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md)/[MR-090](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit).
- [ ] **Liefer-Punkt 3:** der Beleg-Marker der hexslice-gates-Stufen misst den
      ausgeführten Rezept-Zweig, nicht die Quell-Form der Rezept-Zeile
      (Übergabe F-4 des Reviews 2026-11-29 an
      [`slice-full-smoke-gates-echt-gruen`](../done/slice-full-smoke-gates-echt-gruen.md)
      — `'apps/pythonhexslice":/src:ro'`, die Rezept-Zeilen `harness/tools/full-smoke.sh` (Rezept-Auswahl je Stufe, Zeilen ~3239–3243 je Ist je `--print-mk`-Form) <!-- d-check:ignore (Zellen-Anker-Pfad: die Stellen wandern je Stufe-Zug, die Zeilenform trägt die Ort-Zeile der Deklaration) -->).
- [ ] `make gates` grün.
- [ ] Review durchgeführt, Report unter `docs/reviews/` liegt vor
      (`.harness/skills/reviewer.md`) — kein Self-Review (Modul 8).
- [ ] Doku-Update, falls ein öffentlicher Vertrag berührt ist.
- [ ] Closure-Notiz mit Steering-Loop-Lerneintrag.
- [ ] Beobachtungs-Register (`../observations/`) fortgeschrieben.
- [ ] Jedes Risiko aus §6 trägt einen Ausgang.
- [ ] Die drei Paarungen (Anker · Folge-Slice · Register) sind von der
      nächsten Welle-Closure geprüft.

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
Closure-Notiz mit Lerneintrag.

## 6. Risiken und offene Punkte

- **F-4 (Übergabe des Reviews 2026-11-29, INFO): der Beleg-Marker misst die
  Quell-Form der Rezept-Zeile** (`'apps/pythonhexslice":/src:ro'`,
  die Rezept-Zeilen `harness/tools/full-smoke.sh` (Rezept-Auswahl je Stufe, Zeilen ~3239–3243 je Ist je `--print-mk`-Form) <!-- d-check:ignore (Zellen-Anker-Pfad: die Stellen wandern je Stufe-Zug, die Zeilenform trägt die Ort-Zeile der Deklaration) -->) — **Ausgang:** eingetreten →
  er wird mit LP1-Teil 1d gemessen (Liefer-Punkt 3 §2); bis dahin behaupten
  die `# expect:`-Zeilen der 1d-Stufen den docker-Form-Treffer.
- **Die 63 `full-smoke`-Fälle der Mutations-Anlage färben erst nach LP2** —
  **Ausgang:** bei Closure entscheiden (eingetreten je Kennung / entfallen
  mit Begründung / weiter offen ins Register).
- **Je Toolchain-Weg driftet das Inventar-Soll gegen die Skelett-Pins**
  (Freshness-Anlagen je Pin-Stelle) — **Ausgang:** bei Closure beachten; ein
  Pin-Sprung neutralisiert keinen Fall (Vorbild
  `TestGenerate_GoVersionThreaded`).

## 7. Closure-Notiz

- *(wird bei dessen Closure gefüllt)*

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
