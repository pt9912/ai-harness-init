# Slice slice-full-smoke-gates-echt-gruen: `full-smoke` läuft ohne Docker vollgrün

**Lifecycle:** Der Zustand dieses Slice ist das Verzeichnis, in dem diese
Datei liegt — eines von `open/`, `next/`, `in-progress/`, `done/`. Er
wechselt nur durch `git mv`, siehe
Baseline-Regelwerk `modul-05-planning-harness.md` §Lifecycle als State Machine.

**Welle:** [welle-ohne-docker](../done/welle-ohne-docker.md) — die Restmenge der
LP2/LP3-Lieferpunkte von
[`slice-smoke-und-full-smoke-ohne-docker`](../done/slice-smoke-und-full-smoke-ohne-docker.md)
(Baseline-Regelwerk `modul-06-roadmap.md` §Wann Arbeit eine Welle braucht).

**Bezug:**
[`LH-QA-01`](../../../../spec/lastenheft.md#lh-qa-01--keine-halluzinierten-gates-f4-f5-f6)
(die Messmethode „`make gates` grün out-of-the-box" — der volle Nachweis),
[`LH-QA-03`](../../../../spec/lastenheft.md#lh-qa-03--minimale-abhängigkeiten),
[`ADR-0109`](../../adr/0109-gates-lauefer-docker-los-image-weg-opt-in.md),
[`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit)
(Anlage-Disziplin je neuem Fall).

**Berührte Spec-Stellen:** `spec/spezifikation.md` — die E2E-Stufen-Deklarationen
im Umfang der Rest-Stufen. Der Verweis zeigt **aufwärts**.

**Verantwortlich:** pt9912 (Zweig slice-full-smoke-gates-echt-gruen, Arbeitsbaum ../ai-harness-init-fullsmoke-rest; der Rest-Schnitt je Rückführung trägt 1c + 1d + LP2)

**Autor:** pt9912 (Rolle Planner, Closure-Lauf slice-smoke-und-full-smoke-ohne-docker). **Datum:** 2026-11-27.

---

## 1. Ziel und Abgrenzung

**Ziel:** die Restmenge des docker-losen `full-smoke` trägt den Host-Weg —
Vorbild: die Slice-Datei
[`done/slice-smoke-und-full-smoke-ohne-docker.md`](../done/slice-smoke-und-full-smoke-ohne-docker.md)
§1, deren reale Lauf-Kette an der **ersten** Daemon-gebundenen Stufe brach
(belegt am Register
[`BEO-ALL/docker-aussetzer-im-vorlauf-wird-als-falscher-grund-gemeldet`](../observations/BEO-ALL/docker-aussetzer-im-vorlauf-wird-als-falscher-grund-gemeldet/state.md)).
Die vier Rest-Klassen, je eine Stufe-Gruppe des `full-smoke`-Skripts:

- **1a — Vorlauf-Wächter-/Doku-Zahn-Stufen** über dem emittierten
  `d-check.mk` (`doc-commits`, `doc-immutable`): Docker-getriebene Module des
  emittierten Doc-Gates — der host-native Weg trägt dieselben Module am Host
  (dieselbe Form wie der Labor-`docs-check-host`-Rezept),
- **1b — Archiv-Leseprobe** (`unzip` am Inventar),
- **1c — hexslice-/hexagonal-Bootstraps** (`a-check --print-mk` ohne
  Host-Carrier),
- **1d — die carrier-gebundenen `make gates`-Läufe** des Mono-Repos.

**Ausdrücklich NICHT in diesem Slice** — je Punkt mit Begründung:

- **Die Stufen-Deklarationen der E2E-Abdeckung** — sie werden nicht still
  geändert ([`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit));
  ein Wegfall einer Deklaration ist eine Senkung mit ADR (§3.5), kein Teil
  dieses Slices.
- **Die Mutations-Fälle der `smoke`-Spur** — die sind entlassen und tragen
  (Bestand bleibt bewusst stehen).
- **Der Release-Schnitt am Tag** ([`LH-QA-04`](../../../../spec/lastenheft.md#lh-qa-04--plattform-matrix))
  — ein anderer Vorgang.

## 2. Definition of Done

- [ ] **Liefer-Punkt 1:** `make full-smoke` läuft auf einem Host **ohne**
      Docker-Daemon **vollgrün** (Exit 0) — die vier Stufen-Gruppen 1a–1d
      tragen je einen host-nativen Träger, die Stufen-Deklarationen bleiben
      unverändert.
      **Gegenstand:** geteilt — 1a, 1b und LP1-Teil 1c über die Kennung dieses
      Slices geliefert (§4 Rückführungen 2026-11-28/29; CI 3× vollgrün je
      96476565); LP1-Teil 1d ist
      [übernommen von slice-sprach-gates-host-wege-v1](../in-progress/slice-sprach-gates-host-wege-v1.md)
      (§7).
- [ ] **Liefer-Punkt 2:** ein `# verify: full-smoke`-Fall färbt docker-los
      (Treiber-Lauf mit Befund am Fall-Ausgang, nicht mehr an der
      Daemon-Vorbedingung; die Vorbedingung entlässt die
      full-smoke-Spur des Treibers, wenn die Restmenge trägt).
      **Gegenstand:** übernommen von
      [slice-sprach-gates-host-wege-v1](../in-progress/slice-sprach-gates-host-wege-v1.md)
      (LP2; §7).
- [ ] `make gates` grün. *(Gegenstand: offen — der Gate-Lauf auf dem
      Closure-Stand liegt im Hauptkontext; letzter grüner Stempel je
      ad306c3a, CI 3× vollgrün je 96476565.)*
- [x] Review durchgeführt, Report unter `docs/reviews/` liegt vor
      (`.harness/skills/reviewer.md`) — kein Self-Review (Modul 8)
      (`docs/reviews/2026-11-29-slice-full-smoke-gates-echt-gruen.md`; je HIGH
      je Nachzug 390bff5d/ad306c3a, F-3 je a3dd333a/588494cc).
- [x] Doku-Update, falls ein öffentlicher Vertrag berührt ist —
      e2e-Abdeckung-Regenerat, acheck-fetch-Sensor-Zelle,
      harness-README-Zelle, ci.yml-Kommentar-Naht.
- [x] Closure-Notiz mit Steering-Loop-Lerneintrag.
- [x] Beobachtungs-Register (`../observations/`) fortgeschrieben — Belege je
      Vorgang, kein Zähler gesetzt; der Zeiger in
      BEO-ALL/docker-aussetzer-im-vorlauf-wird-als-falscher-grund-gemeldet/state.md
      auf den Nachfolger gezogen.
- [x] Jedes Risiko aus §6 trägt einen Ausgang (§6 je Ausgang notiert).
- [x] Die drei Paarungen (Anker · Folge-Slice · Register) sind von der
      nächsten Welle-Closure geprüft — der Nachzug nach dem Move trägt sie
      je Ablage (§7).

## 3. Plan (vor Code)

| Datei / Komponente | Änderungs-Art | Begründung |
|---|---|---|
| `harness/tools/full-smoke.sh` | update | die Stufen-Gruppen 1a–1d je Host-Form |
| `harness/tools/mutate.sh` | update | Entlassung der full-smoke-Spur aus der Daemon-Vorbedingung, wenn die Restmenge trägt |
| `Makefile` / emittierte `d-check.mk`-Vorlage | update | host-native Module je Stufe |
| `test/mutations/` (je Fall) | neu | Färbung-Nachweis je neuem Fall ([`MR-071`](../../../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md)/[`MR-090`](../../../../harness/conventions/MR-090-ein-sensor-haelt-den-anker-am-commit.md)) |

## 4. Trigger

**Start** (`next` → `in-progress`):
[`slice-smoke-und-full-smoke-ohne-docker`](../done/slice-smoke-und-full-smoke-ohne-docker.md)
liegt in `done/` und [`slice-ci-runner-ohne-docker`](../done/slice-ci-runner-ohne-docker.md)
sind abgelöst — die reale Lauf-Kette steht mit ihrem exakten
Abbruchpunkt.

**Rückführungen — vorab benennen:**

- `in-progress` → `next`: mehr als drei Liefer-Punkte — etwa, wenn eine
  Stufe-Gruppe je Bootstrap-Layout re-slicen braucht → re-slicen je Gruppe.
- `in-progress` → `open`: eine Stufe-Gruppe hat keinen host-nativen Träger,
  den der Host-Vorrat trägt — dann Carveout-Klärung an der [`ADR-0109`](../../adr/0109-gates-lauefer-docker-los-image-weg-opt-in.md)-Fassung
  und die Stufen-Deklaration wird neu formuliert, nicht still geändert.

**Nachgetragen beim Übergang (Rückführung, 2026-11-28, Rolle Planner) —
`in-progress` → `next`:** der vorab benannte `in-progress` → `next`-Trigger
trat ein. Zustand des Bestands am Übergang:

- **Geliefert über die Kennung dieses Slices** — die Stufen-Gruppen 1a und 1b
  tragen am Host: die Vorlauf-Wächter-/Doku-Zahn-Stufen fahren mit env
  `DCHECK_CARRIER` an ihren Rezept-führenden Aufrufen, und die
  Archiv-Leseprobe liest durch das Träger-Unterkommando `archive-lesen`; der
  docker-Lauf der Leseprobe ist entfallen. Die zwei Änderungs-Arten der
  `harness/tools/full-smoke.sh`-Zeile in §3 sind damit verbaut.

**Nachgetragen beim Übergang (Rückführung, 2026-11-29, Umsetzungslauf
Implementer) — `in-progress` → `next`:** der vorab benannte
`in-progress` → `next`-Trigger trat ein (re-Slice je Rest-Gruppe). Zustand des
Bestands am Übergang:

- **Geliefert über die Kennung dieses Slices — LP1-Teil 1c** (a-check-
  Host-Carrier): die zwei Tore der Emission tragen je ihren Carrier
  (`internal/emit`, `DocPrintMK` · `ArchPrintMK` — `DCHECK_CARRIER` ·
  `A_CHECK_CARRIER`); `make acheck-fetch` legt die a-check-Binary docker-los
  ab (anonymer OCI-Pull nach dem `A_CHECK_DIGEST`-Makefile-Pin, gegen den
  Tool-Default gekoppelt per `TestArchPrintMK_PinKoppeltMakefile`); die
  emittierten modul-scoped Arch-Gate-Rezepte wählen am Carrier
  (`A_CHECK_CARRIER ?= .harness/state/bin/a-check`, docker-Rueffall am opt-in
  Weg); die hexslice-Bootstraps und Arch-Gate-Zaehne des `full-smoke` haengen
  die env an ihre Aufrufe. Nicht umgehangen: die `make gates`-Stufen der
  hexslice-Module — ihnen bleiben die Docker-Builds der Code-Gates
  daemongebunden (siehe 1d), und ihr Marker-Grep misst die docker-Form
  (`apps/pythonhexslice":/src:ro`); der Carrier-Weg trägt dort die Zähne und
  die Bootstrap-Print-MK-Wege. Grenze: das tool-generierte `a-check.mk` des
  Modul-Roots bleibt mit seinen `$(DOCKER)`-Rezepten am opt-in Weg (die
  Adaption hängt am Print-MK-Ausgang nur den Pin um) — in `full-smoke` läuft
  kein Root-Target; Grenze benannt im
  [`acheck-fetch`-Sensor](../../../../harness/sensors/acheck-fetch.md).
- **Nicht getragen — LP1-Teil 1d** (die Docker-Builds der Code-Gates des
  Mono-Repos): die Inventar-Ableitung der Emission liefert je Sprach-Skelett
  `nil` (Entscheidung
  [`slice-emittierte-gates-host-pfad`](../done/slice-emittierte-gates-host-pfad.md)
  §6). Host-native Sprach-Code-Gates wären fünf Toolchain-Wegs (cmake,
  gradle, pytest/mypy, dotnet, JVM-checkstyle) — größer, als der Plan trägt;
  der `full-smoke`-Job der ci.yml bleibt die daemon-gebundene Rest-Spur
  dafür. Der Nachzug-Posten der vorigen Rückführung ist gezogen: die
  ci.yml-Kommentar-Naht nennt die Archiv-Leseprobe und den hexslice-Bootstrap
  nicht mehr unter den daemon-gebundenen Rest-Stufen — die Leseprobe liest am
  Host, der hexslice-Trakt trägt den a-check-Carrier; der Rest ist neu
  formuliert.
- **Nicht getragen — LP2** (Mutate-Spur): die Vorbedingung entlässt die
  `full-smoke`-Spur des Treibers, **wenn die Restmenge trägt** — bräche der
  Grün-Vorlauf weiter an einem Docker-Aussetzer (Docker-Builds der Code-Gates
  des Mono-Repos), läse sich dessen Ursache als Test-Fehlschlag.
  `harness/tools/mutate.sh` bleibt in der daemon-abhängigen Modi-Liste; am
  Skript ist nur der Ursachen-Kommentar nachgezogen — die env-Zug-Zeilen des
  Treibers und sein Sensor-Abschnitt §Teillauf trägt der Leakt-Lauf
  `slice-mutate-cases-leakt-nicht-am-teillauf`, nicht dieser.
- **Schnitt des Folge-Slices:** 1d je Sprach-Toolchain-Weg (ein Skelett je
  Teil, Form der Rückführung von
  [`slice-emittierte-gates-host-pfad`](../done/slice-emittierte-gates-host-pfad.md)
  §4) und die LP2-Entlassung als dessen Abschlusszahn; der Folge-Slice nimmt
  den Lieferstand oben (1c) als Voraussetzung und prüft je §8 die offenen
  Beobachtungen neu.

## 5. Closure-Trigger

DoD (§2) vollständig; der reale Lauf `make full-smoke` (vollgrün, Exit 0)
und der Färbungs-Lauf eines `# verify: full-smoke`-Falles im
Verifikations-Bericht. Closure-Notiz mit Lerneintrag.

## 6. Risiken und offene Punkte

- **F-7 des Reviews 2026-11-27 (INFO): die `SKEL_GO_VERSION`-Ableitung trägt
  die Tool-Ebene des Pins, die Profil-Prüfung die Repo-Dockerfile-Ebene** —
  die zwei Formen drifteten in der Vorbestand-Klasse
  `TestGoProfile_PinsMatchRepo` (1.27.3 generiert vs 1.27.4 im
  Repo-Dockerfile). **Ausgang:** entfallen — die zwei Formen sind gekoppelt,
  die Kopplung trägt der Vorbestand, kein Mikroposten anfiel: der
  `SKEL_GO_VERSION`-Knopf (cmd) fädelt über `TestGenerate_GoVersionThreaded`
  ins Skelett (`ARG GO_VERSION` exakt, go.mod je major.minor), und
  `TestGoProfile_PinsMatchRepo` hält die Kopplung je Dockerfile-ARG/go.mod
  an den kanonischen Repo-Pin (`GO_VERSION ?= 1.27.4`) — jede Richtung liefe
  rot. Die Lücke ist damit am Ort benannt, kein stiller Bestand
  (`internal/gen/gen_test.go`).
- **Die 63 `full-smoke`-Fälle der Mutations-Anlage laufen erst nach der
  Entlassung** — **Ausgang:** eingetreten — die Vorbedingungs-Entlassung der
  `full-smoke`-Spur ist Teil von
  [slice-sprach-gates-host-wege-v1](../in-progress/slice-sprach-gates-host-wege-v1.md)
  (LP2, §7); bis dahin bleibt dieselbe Vorbedingungs-Form wie die smoke-Spur
  ([`slice-mutate-treiber-host-modi`](../done/slice-mutate-treiber-host-modi.md))
  und benennt die Ursache, nicht einen Fall-Ausgang.

## 7. Closure-Notiz

**Gegenstand:** geteilt — die Stufen-Gruppen 1a, 1b und LP1-Teil 1c (der
a-check-Host-Carrier je Emit: `DocPrintMK`/`ArchPrintMK`-Tore, `make
acheck-fetch` je Pin, carrier-wählende Arch-Gate-Rezepte, Fall 847 je
Mono-Repo-Fassung, ci.yml-Naht) über die Kennung dieses Slices geliefert;
LP1-Teil 1d (die Docker-Builds der Code-Gates des Mono-Repos — fünf
Sprach-Toolchain-Wegs) und LP2 (die Entlassung der `full-smoke`-Spur der
Mutate-Anlage) sind
[übernommen von slice-sprach-gates-host-wege-v1](../in-progress/slice-sprach-gates-host-wege-v1.md)
(§4-Rückführung 2026-11-29 §*Schnitt des Folge-Slices*; Zustand 2026-11-29 je
§4). Offene §2-Items in der Gegenstand-Form: Liefer-Punkt 1 (Teil 1d),
Liefer-Punkt 2 (LP2), `make gates` grün — der Gate-Lauf auf dem Closure-Stand
liegt im Hauptkontext (letzte grüne Stempel-Kette je ad306c3a; CI 3×
vollgrün je 96476565). Die drei Paarungen (Anker · Folge-Slice · Register)
laufen im Nachzug nach dem `git mv` nach `done/` (Rolle Planner).

Regeln dieser Sektion: Baseline-Regelwerk `modul-06-roadmap.md`
§Das Beobachtungs-Register (vorhandene `BEO-<KUERZEL>/<slug>` **zitieren**
statt neu formulieren — sonst zählt das Register zwei Namen getrennt) ·
`grundlagen-traceability.md` §Herkunfts-Anker für Steering-Loop-Regeln.

**Lerneintrag** (Steering Loop, Modul 5 — Form: gezählt am Beobachtungs-Register,
Verkörperung steht unter der 3×-Schwelle, kein `liegt in`-Feld): die
Finding-Klassen des Reviews 2026-11-29 sind an bestehenden BEO-Einträgen
gezählt, nichts neu benannt —

- F-1 (HIGH), Klasse *Carrier-Default ohne Existenz-Rückfall — das Rezept
  fragt die Variable, nicht die Ablage*: gezählt unter
  [`BEO-ALL/bootstrap-braucht-den-carrier-von-aussen`](../observations/BEO-ALL/bootstrap-braucht-den-carrier-von-aussen/state.md)
  (Belege 1 → 2).
- F-2 (HIGH), Klasse *Kommentar- und Doku-Zusage über ein Verhalten, das der
  Code nicht hält*: gezählt unter
  [`BEO-ALL/zusage-im-doc-kommentar-ohne-zahn-fuer-eine-haelfte-der-regel`](../observations/BEO-ALL/zusage-im-doc-kommentar-ohne-zahn-fuer-eine-haelfte-der-regel/state.md)
  (Belege 10 → 11).
- F-3 (LOW), Klasse *Mutations-Fall-Nummer doppelt vergeben*: **benannt,
  nicht gezählt** — kein Eintrag des Registers trägt sie und neu benannt
  wird hier ausgeschlossen; die Behebung (die zwei Rest-Fälle tragen die
  freien Nummern 845/846 je ac7129da) trägt der Bestand.
- F-4 (INFO), Klasse *Beleg-Marker misst Quell-Form der Rezept-Zeile, nicht
  den ausgeführten Rezept-Zweig*: **Übergabe** an
  [slice-sprach-gates-host-wege-v1](../in-progress/slice-sprach-gates-host-wege-v1.md)
  (Liefer-Punkt 3 deren §2, Risiko §6) — der Marker liegt auf dem Weg, den
  jede 1d-Lösung durchlaufen muss.

**Register:** Belege je Vorgang ergänzt (obige zwei; „Ein Vorgang zählt
einmal" je Finding-Klasse je Eintrag), kein Zähler gesetzt; ein anfielender
Zeiger-Zug in
[`BEO-ALL/docker-aussetzer-im-vorlauf-wird-als-falscher-grund-gemeldet/state.md`](../observations/BEO-ALL/docker-aussetzer-im-vorlauf-wird-als-falscher-grund-gemeldet/state.md) —
die Entlassung deckt Archiv-Leseprobe und hexslice-Trakt (a-check-Carrier)
ab, der Rest der daemon-gebundenen Stufen geht an den Folge-Slice; kein
3×-Übertritt (Stand 3×, verkörpert, unverändert). Paarung (c) über das ganze
Register (Kommando je README der Ablage): ein Verzeichnis ohne
`evidence/`-Datei wird namentlich benannt —
`BEO-ALL/einstiegs-datei-weicht-von-der-pflichtgliederung-ab` (Stand
gestrichen, Vorbestand dieses Laufs, kein Beleg erfunden) — getragen wird die
Hälfte dafür nicht.


## 8. Sub-Area-Prüfungen und Modus-Begründung

**Vorgelagert — Sub-Area-Wahl prüfen:** berührt sind `harness/tools/`
(Kürzel `TOOLS`) und `*` (Kürzel `ALL`); beide erfüllen die Schwelle ≥ 2
von 3 Achsen.

**Vorgelagert — offene Beobachtungen sichten:** Register gemergt gelesen.
Treffer:

- [`BEO-ALL/docker-aussetzer-im-vorlauf-wird-als-falscher-grund-gemeldet`](../observations/BEO-ALL/docker-aussetzer-im-vorlauf-wird-als-falscher-grund-gemeldet/state.md)
  — Stand verkörpert (Treiber-Vorbedingung); dieser Slice ist die Adresse
  seines `full-smoke`-Rests — kein weiterer Übertritt.
- [`BEO-ALL/full-smoke-fall-expect-pinnt-nicht-die-ursache`](../observations/BEO-ALL/full-smoke-fall-expect-pinnt-nicht-die-ursache/state.md)
  — 2 Vorgänge (< 3×): die Stufen-Deklarationen werden nicht umgeschrieben;
  bei der LP-2-Färbung die `# expect:`-Form je neuem Fall nach
  [`MR-071`](../../../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md)/[`MR-090`](../../../../harness/conventions/MR-090-ein-sensor-haelt-den-anker-am-commit.md) führen.

**Modus-Begründungsblock — Umfang:** alle berührten Sub-Areas GF — der
Modus-Begründungsblock entfällt.
