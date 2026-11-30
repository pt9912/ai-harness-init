# Slice mutations-full-smoke-faerbe-lauf: Die 65 full-smoke-Fälle färben — ein gültiger Treiber-Lauf ohne Daemon, Rot-Stempel je Fall

**Lifecycle:** Der Zustand dieses Slice ist das Verzeichnis, in dem diese
Datei liegt — eines von `open/`, `next/`, `in-progress/`, `done/`. Er
wechselt nur durch `git mv`, siehe
Baseline-Regelwerk `modul-05-planning-harness.md` §Lifecycle als State Machine.

**Welle:** ohne Welle — die Closure-Bedingung fällt mit der DoD zusammen; ein
Beleg, der über sie hinausgeht, fehlt (Baseline-Regelwerk
`modul-06-roadmap.md` §Wann Arbeit eine Welle braucht).

**Übernimmt:**
[slice-sprach-gates-host-wege-v1](../done/slice-sprach-gates-host-wege-v1.md)
— den **gültigen** Färbungs-Lauf über die 65 `# verify: full-smoke`-Fälle
(§2 dessen Liefer-Punkt 2, offen je §6 dessen Risiko-Ausgang „Die 65
full-smoke-Fälle färben erst nach LP2"). Der Mechanismus selbst (Entlassung
der `full-smoke`-Spur aus der Daemon-Vorbedingung) ist dort geliefert und
kein Teil hier.

**Bezug:**
[`LH-QA-01`](../../../../spec/lastenheft.md#lh-qa-01--keine-halluzinierten-gates-f4-f5-f6),
[`LH-QA-02`](../../../../spec/lastenheft.md#lh-qa-02--reproduzierbarkeit),
[`ADR-0109`](../../adr/0109-gates-lauefer-docker-los-image-weg-opt-in.md),
[`ADR-0116`](../../adr/0116-mutations-rot-stempel-je-fall.md),
[`MR-014`](../../../../harness/conventions.md#mr-014--ci-auf-frischem-klon-github-actions),
[`MR-071`](../../../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md),
[`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit)

**Berührte Spec-Stellen:**
[`LH-QA-01`](../../../../spec/lastenheft.md#lh-qa-01--keine-halluzinierten-gates-f4-f5-f6) —
die Färbung hält die Anlagen-Zusagen je Fall (die Mutations-Prüfmethode
„je Fall rot am benannten Wächter" schließt die
[`LH-QA-01`](../../../../spec/lastenheft.md#lh-qa-01--keine-halluzinierten-gates-f4-f5-f6)-Messmethode
„keine halluzinierten Gates" auf der Fall-Ebene); die Spec nennt den
Treiber und den CI-Branch nicht. Der Verweis zeigt **aufwärts**.

**Verantwortlich:** Implementer-Lauf (Rolle Implementation, Zweig
`slice-mutations-full-smoke-faerbe-lauf`, Arbeitsbaum
`/Development/ai-harness-init-faerbelauf`)

**Autor:** Planner (Rolle Planner, Closure-Lauf
slice-sprach-gates-host-wege-v1). **Datum:** 2026-11-30.

---

## 1. Ziel und Abgrenzung

**Ziel:** die 65 `# verify: full-smoke`-Fälle der Mutations-Anlage färben in
einem **gültigen** Treiber-Lauf ohne Docker-Daemon je am benannten Wächter
(Treiber-Lauf mit Befund am Fall-Ausgang), je Fall
[`MR-071`](../../../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md)/[`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit);
der Rot-Stempel reist je Fall je
[`ADR-0116`](../../adr/0116-mutations-rot-stempel-je-fall.md) Festlegung 4.
Basis der Lage: alle vier CI-Mutations-Zweige des Vorgänger-Slices fielen an
der Infrastruktur-Fallklasse — kein Fall der Menge färbte je in einem
gültigen Lauf
([Verifikations-Bericht](../../../reviews/2026-11-30-slice-sprach-gates-host-wege-v1-verify.md)).
Gültigkeit trägt der Carrier-Vorabzug
([`slice-mutations-vorabzug-carrier-30s`](../done/slice-mutations-vorabzug-carrier-30s.md)):
ein Lauf, der seine drei Formen passiert, ist gültig.

**Ausdrücklich NICHT in diesem Slice** — je Punkt mit Begründung:

- **Kein lokaler Vollauf über `MUTATE_FORCE=1`** — *Bestand bleibt bewusst
  stehen*: die Rezept-Sperre des Treibers lässt den lokalen Voll-Lauf nur
  mit Kraft, die Sperre sitzt am Treiber, nicht am Rezept
  ([`harness/sensors/mutate.md`](../../../../harness/sensors/mutate.md)
  §Sperren); die getragene Färbungs-Strecke ist der CI-Branch (§CI-Branch
  derselben Datei, [`MR-014`](../../../../harness/conventions.md#mr-014--ci-auf-frischem-klon-github-actions)).
  Ein Stunden-Vollauf fährt niemand.
- **Treiber- und Fall-Anlagen-Form-Züge** — übernehmen
  [`slice-mutations-einlad-je-fall`](../next/slice-mutations-einlad-je-fall.md) und
  [`slice-mutations-shard-last-balancing`](../next/slice-mutations-shard-last-balancing.md)
  (je `next/`); der Lauf hier misst Färbung über den unveränderten Bestand —
  keine Start-Verteilung, kein Anlagen-Umbau.
- **Kein Umbau der Vorabzüge oder der Isolation** — ein anderer Vorgang; der
  Carrier-Vorabzug trägt
  [`slice-mutations-vorabzug-carrier-30s`](../done/slice-mutations-vorabzug-carrier-30s.md)
  und wird an keiner Stelle angefasst.

## 2. Definition of Done

- [ ] **Liefer-Punkt 1:** ein gültiger Treiber-Lauf über die 65
  `# verify: full-smoke`-Fälle fährt am CI-Branch (je
  [`harness/sensors/mutate.md`](../../../../harness/sensors/mutate.md)
  §CI-Branch) und trägt je Fall den Rot-Stempel am benannten Wächter
  (`Urteil:` je
  [`ADR-0116`](../../adr/0116-mutations-rot-stempel-je-fall.md) Festlegung 4).
- [ ] **Liefer-Punkt 2:** der Konsum hält die je-Fall-Stempel
  (`make mutate-konsum` mit Fall-Menge): kein Fall der Menge skippt ohne
  gedeckten je-Check-Key (fail-closed je
  [`ADR-0116`](../../adr/0116-mutations-rot-stempel-je-fall.md) Festlegung 4).
- [ ] `make gates` grün.
- [ ] Review durchgeführt, Report unter `docs/reviews/` liegt vor
      (`.harness/skills/reviewer.md`) — kein Self-Review (Modul 8).
- [ ] Doku-Update, falls ein öffentlicher Vertrag berührt ist.
- [ ] Closure-Notiz mit Steering-Loop-Lerneintrag.
- [ ] Beobachtungs-Register (`../observations/`) fortgeschrieben — eine neue
      Beobachtung ist auch eine Antwort („keine angefallen" wird notiert).
- [ ] Jedes Risiko aus §6 trägt einen Ausgang.
- [ ] Die drei Paarungen (Anker · Folge-Slice · Register) sind getragen —
      hier geprüft (Repo ohne Wellen-Betrieb), nach dem `git mv`.

## 3. Plan (vor Code)

| Datei / Komponente | Änderungs-Art | Begründung |
|---|---|---|
| CI-Branch-Fahrt (`make mutate-branch` / `mutate-konsum` je Fall-Menge) | vorgang | die Färbung läuft über den Bestand; die Quell-Formen tragen [`slice-mutations-vorabzug-carrier-30s`](../done/slice-mutations-vorabzug-carrier-30s.md) (Vorabzug) und [`slice-sprach-gates-host-wege-v1`](../done/slice-sprach-gates-host-wege-v1.md) (Entlassung) |
| [`harness/sensors/mutate.md`](../../../../harness/sensors/mutate.md) | update | nur, wenn der Lauf eine benannte Grenze sichtbar macht — keine Anlagen- oder Treiber-Codeform |

## 4. Trigger

**Start** (`next` → `in-progress`): Implementer-Lauf übernimmt;
[`slice-sprach-gates-host-wege-v1`](../done/slice-sprach-gates-host-wege-v1.md)
liegt in `done/` und sein Carrier-Vorabzug-Träger trägt; die Fall-Menge wird
auf dem Bestand gelesen, `Verantwortlich:` wird am Übergang gesetzt.

**Rückführungen — vorab benennen:**

- `in-progress` → `next` (zu groß): färbt der Lauf Lücken, die je Fall eine
  Anlagen- oder Treiber-Änderung brauchen → die Züge in die Geschwister
  (§1), nicht in diesen Slice.
- `in-progress` → `open` (blockiert): der CI-Branch fällt erneut an der
  Infrastruktur-Fallklasse — Carveout-Klärung an der Vorabzug-Kette; kein
  stiller Stempel, kein lokaler Vollauf als Ausweg.
  *Grund (nachgetragen, Rückführung 2026-11-30):* der lokale Erstlauf
  (`MUTATE_FORCE=1 MUTATE_JOBS=10`) bricht je Treiber-Vorlauf in der
  Isolationskopie — `ISOLATION_EXCLUDES=(./.harness/state)`
  (`harness/tools/mutate.sh:352`) schließt Carrier-/Key-Ablage je Kopie aus,
  der Grüenvorlauf `make full-smoke` fällt je Kopie je „AUSGANG BAUM"
  (keine der fünf Netz-Artefakt-Formen), ohne dass ein Fall je färbt; die
  Direkt-Fassungen am selben Stand `09b408d3` sind zweimal grün
  (`make full-smoke-host` Exit 0, `make full-smoke` Exit 0 — beide je alle
  sieben Varianten, Keys je Ablage-Schlüssel-Commit auf dem Lauf-Zweig).
  65 von 65 Fällen des Slices sind `full-smoke` — die Fall-Strecke steht
  damit je Klasse still; kein stiller Stempel, kein Kraftzug an der Sperre.

## 5. Closure-Trigger

DoD (§2) vollständig — je-Fall-Rot-Stempel aus **gültigen** Läufen, Konsum
je Stempel — + Review-Schluss + Lerneintrag in §7.

## 6. Risiken und offene Punkte

- Der CI-Branch fällt erneut an der Infrastruktur-Fallklasse (Carrier,
  Netz, Runner-Last) — **Ausgang bei Closure:** eingetreten →
  Carveout-Klärung an der Vorabzug-Kette; die Vorabzüge benennen je Form,
  ein Fall urteilt über einer Umgebung, die nicht trägt, nicht.
- Ein `full-smoke`-Fall färbt nicht, weil sein Wächter keinen Fall-Zug
  trägt (Erstlauf-Klasse, Register
  [`BEO-ALL/full-smoke-fall-erstlauf-befund-ohne-ursache`](../observations/BEO-ALL/full-smoke-fall-erstlauf-befund-ohne-ursache/state.md))
  — **Ausgang bei Closure:** je Fall prüfen; ein Befund der Klasse benennt
  die Ursache ([`BEO-ALL/full-smoke-fall-expect-pinnt-nicht-die-ursache`](../observations/BEO-ALL/full-smoke-fall-expect-pinnt-nicht-die-ursache/state.md)),
  er wird nicht still verworfen.

## 7. Closure-Notiz

- *(wird bei dessen Closure gefüllt)*
- **Rückführung `in-progress` → `next`** — **Grund:** der Auswahl-Weg zu
  LP1 ist am Treiber blockiert, nicht am Bestand. Verifiziert (Planner,
  2026-11-30): `make mutate-auswahl SLICE=slice-mutations-full-smoke-faerbe-lauf`
  fällt auf **0 Fall/Faelle ueber a81e947c9556..HEAD** (Exit 0) — die 65
  `# verify: full-smoke`-Fälle tragen Produkt- und Doku-Pfade in `# files:`,
  der Claim-Diff berührt keinen; ein CI-Branch-Push würde Shards über die
  leere Menge fahren und grün vakuum-true je
  [`ADR-0116`](../../adr/0116-mutations-rot-stempel-je-fall.md) Festlegung 4
  schreiben. Die nötige Auswahl-Form (Fall-Menge über die `# verify:`-Klasse,
  diff-unabhängig) ist eine Treiber-Form, die §1 hier ausdrücklich ausschließt
  — sie trägt [`slice-mutations-auswahl-verify-klasse`](../done/slice-mutations-auswahl-verify-klasse.md)
  (liegt in `open/`). Die Bedingung der vorab benannten Rückführung in §4
  trat nicht ein — der Grund ist dieser Befund, nicht die Größe. **LP1 und
  LP2 stehen unverändert;** Bedingung für das erneute Übernehmen: die
  Klassen-Auswahl dieses Nachbars liegt im Bestand.

## 8. Sub-Area-Prüfungen und Modus-Begründung

**Vorgelagert — Sub-Area-Wahl prüfen:** berührt sind der Mutations-Treiber
(`harness/tools/`, Kürzel `TOOLS`) und der Fall-Bestand der Mutations-Anlage
(`test/mutations/`, Kürzel `ALL`) — beide erfüllen die Schwelle ≥ 2 von 3
Achsen (Anlagen-Konventionen je
[`MR-071`](../../../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md)/[`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit),
eigene Meldungs-Formen, Sensor-Text je
[`harness/sensors/mutate.md`](../../../../harness/sensors/mutate.md)).

**Vorgelagert — offene Beobachtungen sichten:** Register gemergt gelesen.
Treffer:

- [`BEO-ALL/full-smoke-fall-erstlauf-befund-ohne-ursache`](../observations/BEO-ALL/full-smoke-fall-erstlauf-befund-ohne-ursache/state.md)
  — **1×** (`ls evidence | wc -l`); der Färbungs-Lauf läuft jeden Fall der
  Klasse und berührt die Erstlauf-Kante; ein Befund dort zählt mit Beleg.
- [`BEO-ALL/full-smoke-fall-expect-pinnt-nicht-die-ursache`](../observations/BEO-ALL/full-smoke-fall-expect-pinnt-nicht-die-ursache/state.md)
  — **2×**; keine Anlagen-Änderung in diesem Slice — die `# expect:`-Form
  bleibt im Bestand und wir nicht gedrängt; ein dritter Treffer wäre eine
  Lücke und brauchte einen eigenen Folge-Slice.

**Modus-Begründungsblock — Umfang:** alle berührten Sub-Areas GF — der
Modus-Begründungsblock entfällt.
