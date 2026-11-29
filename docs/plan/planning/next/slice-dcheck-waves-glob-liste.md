# Slice dcheck-waves-glob-liste: Die zweite Wellen-Fassung an den `waves`-Glob-Zeilen — je d-check-Pin-Bump, Listen-Form je Zeile (Zug 1) und Kennungs-Form-Ausweg je MR-059 (Zug 2)

**Welle:** ohne Welle — die Auslöser dieses Slice sind Releases des gepinnten
d-check ([ADR-0118](../../adr/0118-die-waves-glob-faehigkeit-baut-je-d-check-pin.md)
Re-Evaluierungs-Trigger 1 und 2), keine Closure-Bedingung, die von der DoD
verschieden wäre.

**Bezug:** [ADR-0118](../../adr/0118-die-waves-glob-faehigkeit-baut-je-d-check-pin.md) —
Festlegungen 1 und 5 (Scope), [ADR-0117](../../adr/0117-die-wellen-kennungs-fassung-kehrt-zur-baseline-fassung-wave-zurueck.md)
Festlegung 3 (der gebundene Gegenstand der Glob-Zeilen),
[ADR-0112](../../adr/0112-umzugs-stub-traegt-die-referenzen-die-der-nachzug-nicht-erreicht.md),
[`MR-096`](../../../../harness/conventions.md#mr-096--die-emittierte-planning-konfig-aktiviert-die-waves-fähigkeit-am-dogfood-tragen-die-glob-zeilen-die-bestandsform),
[`MR-010`](../../../../harness/conventions.md#mr-010--d-check-gate-fragment-tool-generiert),
[`MR-080`](../../../../harness/conventions.md#mr-080--d-check-pin-v0820-targetsauthority-nimmt-eine-liste),
[`MR-057`](../../../../harness/conventions.md#mr-057--die-kennungs-form-für-neue-slices-und-wellen-ist-der-name-nicht-die-nummer),
[`MR-059`](../../../../harness/conventions.md#mr-059--jede-kennungs-erkennung-trägt-die-zugelassenen-formen-die-fundliste-steht-im-vorgang),
[`MR-071`](../../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand),
[`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit),
[`LH-QA-01`](../../../../spec/lastenheft.md#lh-qa-01--keine-halluzinierten-gates-f4-f5-f6).

**Berührte Spec-Stellen:** `—` — die Spec nennt weder die Config-Form der
Doku-Gate-Konfiguration noch die Pin-Fassung des Werkzeugs
([ADR-0118](../../adr/0118-die-waves-glob-faehigkeit-baut-je-d-check-pin.md) Festlegung 7);
die Pin-Achse lebt an [`MR-010`](../../../../harness/conventions.md#mr-010--d-check-gate-fragment-tool-generiert),
die Glob-Form am Adaptions-Eintrag
[`MR-096`](../../../../harness/conventions.md#mr-096--die-emittierte-planning-konfig-aktiviert-die-waves-fähigkeit-am-dogfood-tragen-die-glob-zeilen-die-bestandsform) (Fork-Form).

**Verantwortlich:** — (der Auslöser steht in §4; der Claim folgt am Übergang
`next` → `in-progress`).

**Autor:** pt9912 (Rolle Planner). **Datum:** 2026-11-29.

---

## 1. Ziel und Abgrenzung

**Übernimmt:** `slice-wave-kennungs-mechanik-v1` — den geblockten Rest der
Glob-Hälfte (Zug 1 des Ziels); Zug 2 ist eigener Auslöser
([ADR-0118](../../adr/0118-die-waves-glob-faehigkeit-baut-je-d-check-pin.md)
Festlegung 5).

**Ziel:** Die zweite Wellen-Fassung `wave-`
([ADR-0117](../../adr/0117-die-wellen-kennungs-fassung-kehrt-zur-baseline-fassung-wave-zurueck.md)
Festlegung 1) kommt an die zwei Glob-Zeilen des
[`planning.waves`-Blocks](../../../../.d-check.yml) des Doku-Gate-Satzes — je
Fassung ein eigener Eintrag, keine Alternation ([ADR-0117](../../adr/0117-die-wellen-kennungs-fassung-kehrt-zur-baseline-fassung-wave-zurueck.md) Festlegung 3). Zwei
Züge je [ADR-0118](../../adr/0118-die-waves-glob-faehigkeit-baut-je-d-check-pin.md)
Festlegung 5: **Zug 1** trägt mit dem d-check-Pin-Bump die Listen-Form an
`glob`/`results-glob` (`welle-` Bestand bleibt, `wave-` kommt) samt Wächter-
und Fall-Anlage; **Zug 2** ordnet in der Kennungs-Extraction die Namens-Fassung
zu ([`MR-059`](../../../../harness/conventions.md#mr-059--jede-kennungs-erkennung-trägt-die-zugelassenen-formen-die-fundliste-steht-im-vorgang),
W2/W3/W4) und zieht die Grenze-Doku nach. Je Zug ein eigener Auslöser (§4);
Zug 1 baut auch ohne Zug 2 (Festlegung 5). Der Gegenstand ist der geblockte
Rest der Glob-Hälfte von `slice-wave-kennungs-mechanik-v1` — dort je
`GRENZE (Träger-Form)`-Kommentar am Block und je Sondierung im Kontext von
[ADR-0118](../../adr/0118-die-waves-glob-faehigkeit-baut-je-d-check-pin.md) dokumentiert.

**Ausdrücklich NICHT in diesem Slice** — je Punkt mit Begründung:

- **Die emittierte Vorlagenebene
  ([`internal/emit/templates/d-check.yml`](../../../../internal/emit/templates/d-check.yml))** —
  [ADR-0118](../../adr/0118-die-waves-glob-faehigkeit-baut-je-d-check-pin.md) Festlegung 5
  ([ADR-0117](../../adr/0117-die-wellen-kennungs-fassung-kehrt-zur-baseline-fassung-wave-zurueck.md)
  Festlegung 4): sie trägt die Baseline-Fassung allein und baut an diesem Zug
  nichts nach — ein frisches Ziel braucht die zweite Form nie. Der emittierte
  Default-Pin an `internal/emit/emit.go` (Festlegung 1) ist dagegen im Scope.
- **Umbenennen des `welle-`-Bestands** —
  [ADR-0117](../../adr/0117-die-wellen-kennungs-fassung-kehrt-zur-baseline-fassung-wave-zurueck.md)
  Festlegung 2: Bestand bleibt bewusst stehen; die eingefrorenen Referenzen
  trägt ein Rename nicht
  ([ADR-0112](../../adr/0112-umzugs-stub-traegt-die-referenzen-die-der-nachzug-nicht-erreicht.md)).
- **Der Retirement des Bestands-Eintrags (Ende der `welle-`-Klasse)** —
  [ADR-0118](../../adr/0118-die-waves-glob-faehigkeit-baut-je-d-check-pin.md)
  Re-Evaluierungs-Trigger 3: dieselbe Zug-Form wie der Retirement im Zug 1,
  aber ein eigener Auslöser; er fällt erst, wenn der Bestand endet.

## 2. Definition of Done

**Liefer-Punkte** (zwei, je
[ADR-0118](../../adr/0118-die-waves-glob-faehigkeit-baut-je-d-check-pin.md) Festlegung 5):

- [ ] **(a) Zug 1 — Listen-Form je Glob-Zeile je Pin-Bump:** der d-check-Pin-Bump je
  [`d-check.mk`](../../../../d-check.mk) (`DCHECK_IMAGE ?=`/`DCHECK_DIGEST ?=`) und
  [`internal/emit/emit.go`](../../../../internal/emit/emit.go) (emittierter Default-Pin —
  [`MR-080`](../../../../harness/conventions.md#mr-080--d-check-pin-v0820-targetsauthority-nimmt-eine-liste)-Muster,
  [`MR-010`](../../../../harness/conventions.md#mr-010--d-check-gate-fragment-tool-generiert)-Form);
  die zwei Glob-Zeilen in [`.d-check.yml`](../../../../.d-check.yml) tragen je Fassung
  einen eigenen Eintrag (`welle-*.md` bleibt, `wave-*.md` kommt — keine
  Alternation, [ADR-0117](../../adr/0117-die-wellen-kennungs-fassung-kehrt-zur-baseline-fassung-wave-zurueck.md)
  Festlegung 3); Wächter-Case je [`test/waves-modul-wiring.bats`](../../../../test/waves-modul-wiring.bats)
  je Form je Zeile samt Fall-Anlage
  ([`MR-071`](../../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand)/
  [`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit)),
  Rot-Beleg je Fall (die Fassung je Glob-Zeile entzogen → der Wächter fällt).
  Auslöser: [ADR-0118](../../adr/0118-die-waves-glob-faehigkeit-baut-je-d-check-pin.md)
  Re-Evaluierungs-Trigger 1.
- [ ] **(b) Zug 2 — Kennungs-Form-Ausweg je
  [`MR-059`](../../../../harness/conventions.md#mr-059--jede-kennungs-erkennung-trägt-die-zugelassenen-formen-die-fundliste-steht-im-vorgang):**
  ein d-check-Release mit Slug-Fassung in der Kennungs-Extraction (W2/W3/W4 —
  [ADR-0118](../../adr/0118-die-waves-glob-faehigkeit-baut-je-d-check-pin.md)
  Re-Evaluierungs-Trigger 2) liest die Namens-Fassung (`wave-<name>` je
  [`MR-057`](../../../../harness/conventions.md#mr-057--die-kennungs-form-für-neue-slices-und-wellen-ist-der-name-nicht-die-nummer))
  zu; die Grenze-Doku zieht nach
  ([`harness/sensors/docs-check.md`](../../../../harness/sensors/docs-check.md) §Grenze,
  der `GRENZE (Kennungs-Form)`-Kommentar am Block wird je entfallener Grenze
  zurückgenommen). Eigenständig lieferbar — Zug 1 hängt nicht an ihm
  ([ADR-0118](../../adr/0118-die-waves-glob-faehigkeit-baut-je-d-check-pin.md) Festlegung 5).

**Feste DoD-Reste:**

- [ ] `make gates` grün.
- [ ] Review durchgeführt, Report unter `docs/reviews/` liegt vor
      (`.harness/skills/reviewer.md`) — Rollenwechsel nach Schritt 8 des
      Minimal Agent Workflow (`AGENTS.md` §6), kein Self-Review (Modul 8).
- [ ] Doku-Update, falls ein öffentlicher Vertrag berührt ist: die
      `planning`-Zelle ihrer Module-Liste und die
      [`Grenze`](../../../../harness/sensors/docs-check.md)-Prosa des Sensor-Texts
      tragen die Fassung des Zugs — wächst die Form, zieht die Doku nach.
- [ ] Closure-Notiz mit Steering-Loop-Lerneintrag.
- [ ] Reconciliation-Register (`../reconciliation.md` <!-- d-check:ignore (Platzhalter-Pfad: existiert nur in einem Brownfield-Bootstrap, dieses Repos führt die Datei nicht) -->) fortgeschrieben, **falls dieser Slice einen Inventur-Fund auflöst** — Zeile mit Datum und auflösendem Artefakt nach *Aufgelöste Einträge* verschoben. Repos ohne Brownfield-Bootstrap haben die Datei nicht; dann entfällt das Item.
- [ ] Beobachtungs-Register (`../observations/`) fortgeschrieben — neues Verzeichnis `BEO-<KUERZEL>/<slug>/` oder eine weitere Datei in dessen `evidence/`; **kein Zaehler wird gesetzt**, er folgt aus den Dateien. Keine Beobachtung angefallen ist ebenfalls eine Antwort und wird in §7 notiert.
- [ ] Jedes Risiko aus §6 trägt einen Ausgang (eingetreten / entfallen / weiter offen).
- [ ] Die drei Paarungen (Anker · Folge-Slice · Register) sind getragen — im Repo **ohne** Wellen-Betrieb hier geprüft, im Repo **mit** Wellen von der nächsten Welle-Closure (auch für Slices ohne Wellen-Zugehörigkeit).

## 3. Plan (vor Code)

| Datei / Komponente | Änderungs-Art | Begründung |
|---|---|---|
| [`d-check.mk`](../../../../d-check.mk) (`DCHECK_IMAGE ?=`/`DCHECK_DIGEST ?=`) | update | Pin-Bump je [ADR-0118](../../adr/0118-die-waves-glob-faehigkeit-baut-je-d-check-pin.md) Festlegung 1 — LP (a), Auslöser Trigger 1 ([`MR-080`](../../../../harness/conventions.md#mr-080--d-check-pin-v0820-targetsauthority-nimmt-eine-liste)-Muster) |
| [`internal/emit/emit.go`](../../../../internal/emit/emit.go) (emittierter Default-Pin) | update | derselbe Bump an der Emit-Kante je Festlegung 1; der [`internal/emit/templates/d-check.yml`](../../../../internal/emit/templates/d-check.yml)-Block bleibt unverändert je Festlegung 5 — LP (a) |
| [`.d-check.yml`](../../../../.d-check.yml) (`planning.waves`) | update | je Fassung ein eigener Eintrag, Listen-Form je Zeile; der `GRENZE (Träger-Form)`-bzw. `- (Kennungs-Form)`-Kommentar entfällt je entfallener Grenze — LP (a)/(b) |
| [`test/waves-modul-wiring.bats`](../../../../test/waves-modul-wiring.bats) | update | Case je Fassung je Glob-Zeile samt rot färbender Stelle am Commit ([`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit)) — LP (a) |
| `test/mutations/` | neu | Fall-Anlage je Fall je Fassung ([`MR-071`](../../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand)/[`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit)) — LP (a)/(b) |
| [`harness/sensors/docs-check.md`](../../../../harness/sensors/docs-check.md) | update | Grenze-Doku je Form des Zugs — LP (b), LP (a) je berührter Prosa |

## 4. Trigger

**Start** (`next` → `in-progress`): Implementer übernimmt (WIP-Slot am Lauf
frei, eigener `git worktree`) und der Auslöser je
[ADR-0118](../../adr/0118-die-waves-glob-faehigkeit-baut-je-d-check-pin.md)
Re-Evaluierungs-Trigger steht: für Zug 1 **Trigger 1** — ein d-check-Release
trägt die Listen-Form an `planning.waves.glob`/`results-glob` (nachgewiesen an
derselben Sondierungs-Form wie im Kontext des ADRs, am realen Binary), für
Zug 2 **Trigger 2** — ein Release trägt die Slug-Fassung in der
Kennungs-Extraction.

**Rückführungen — vorab benennen, nicht erst im Nachhinein begründen:**

- `in-progress` → `next` (zu groß, zurück zur Zerlegung): einer der zwei
  Züge wächst über eine Review-Sitzung hinaus — typischerweise die
  Fall-Anlage je Zeile × Fassung × Gegenprobe; dann zerlegt der Zug je
  Ablage-Zug, und die Grenze dieses Plans wird je Teil-Plan neu gezogen.
- `in-progress` → `open` (blockiert): der Auslöser ist doch nicht
  eingetreten (das Release trägt die Form nicht) — der Blocker ist dann
  je Sondierungs-Form zu dokumentieren, und der Zug wartet, statt still
  eine Form zu emittieren, die das Werkzeug nicht liest
  ([`LH-QA-01`](../../../../spec/lastenheft.md#lh-qa-01--keine-halluzinierten-gates-f4-f5-f6)).

## 5. Closure-Trigger

DoD vollständig geprüft (der `waves-modul-wiring`-Wächter fällt je entzogener
Fassung-Zeile; `make mutate-greift` trägt die Fall-Anlage; der `pinsync`-Wächter
hält den Bump an beiden Pin-Stellen) + Review-Report unter `docs/reviews/`
vorliegt, danach Closure-Notiz mit Register-Zug.

## 6. Risiken und offene Punkte

- **Der Bump liest die Listen-Form am Dogfood, aber ein gebootstrapptes Ziel
  bricht am emittierten Default-Pin oder am Template-Block** — Ausgang: falls
  eingetreten, je Fix am Zug (`internal/emit/emit.go`); der Beleg der Form
  bleibt der Lauf am gebootstrappten Ziel (`make docs-check`/`full-smoke`),
  nicht die Config-Zeile selbst
  ([`LH-QA-01`](../../../../spec/lastenheft.md#lh-qa-01--keine-halluzinierten-gates-f4-f5-f6)).
- **Die Fall-Anlage je Zeile × Fassung × Gegenprobe übersteigt eine
  Review-Sitzung** — Ausgang: falls eingetreten, Rückführung §4
  (Zerlegung je Zug).
- **Doppelte Fall-Nummern in `test/mutations/`** — die Nummer allein löst
  nicht mehr, `make mutate MUTATE_CASES='<n>'` bricht (das Muster ist als
  `Review-Klasse der Fall-Nummer-Eindeutigkeit` im Review-Report des
  Parallel-Zugs unter `docs/reviews/2026-11-29-slice-full-smoke-gates-echt-gruen.md`
  benannt, Fund F-3) — Ausgang: falls eingetreten (der neue Fall kollidiert),
  der Fall je eindeutiger Nummer und je vollem Fall-Namen am Commit
  ([`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit));
  der Bestand der Doppelnamen ist nicht Gegenstand dieses Slice.

## 7. Closure-Notiz

<!-- §7 vor dem `git mv` nach done/ fuellen (Rolle Planner, AGENTS.md
§3.10); die Paarungen suchen in `done/`, also nach dem `git mv`. -->

- **Was hat funktioniert:** <…>
- **Was ging anders als geplant:** <…>
- **Gegenstand:** <übernommen von `slice-<Kennung>` | entfallen: <Grund>>
  *(nur beim Ausgang ohne Arbeit; sonst Zeile löschen)*
- **Steering-Loop-Eintrag:** <Guide oder Sensor> <geschärft/ergänzt>: <was genau>
  — liegt in `<AGENTS.md §X | Makefile:<target> | .harness/skills/…>`.
  Auslöser: `BEO-<KUERZEL>/<slug>` (<slice-kennung-a>, <slice-kennung-b>, <slice-kennung-c> — 3×).
  *(Wurde mit diesem Slice nichts verkörpert — der Normalfall —, entfällt die
  Teil-Zeile `— liegt in …` ersatzlos. Der Eintrag ist dann gezählt, nicht
  verkörpert.)*
- **Beobachtungs-Register (`../observations/`):** <`BEO-<KUERZEL>/<slug>/` neu angelegt, Beleg `evidence/slice-<Kennung>.md` | `evidence/slice-<Kennung>.md` in `BEO-<KUERZEL>/<slug>/` ergaenzt — Zaehler steht damit bei <N>x | keine Beobachtung angefallen>
- **Folge-Slices:** <slice-<Kennung> (<Titel>) — ist eine Datei in `open/`>
- **Risiken aus §6:** <jedes mit genau einem Ausgang — siehe §6>
- **Drei Paarungen:** <nur im Repo ohne Wellen-Betrieb — Anker · Folge-Slice · Register, Ergebnis>

## 8. Sub-Area-Prüfungen und Modus-Begründung

**Vorgelagert — Sub-Area-Wahl prüfen:** zwei berührte Sub-Areas, je drei
Achsen mit Schwellen ≥ 2 — (1) *Doku-Gate-Konfiguration (planning-Modul)*:
[`.d-check.yml`](../../../../.d-check.yml) +
[`test/waves-modul-wiring.bats`](../../../../test/waves-modul-wiring.bats),
verankert ([`MR-096`](../../../../harness/conventions.md#mr-096--die-emittierte-planning-konfig-aktiviert-die-waves-fähigkeit-am-dogfood-tragen-die-glob-zeilen-die-bestandsform),
[`MR-071`](../../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand)/
[`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit),
[`harness/sensors/docs-check.md`](../../../../harness/sensors/docs-check.md)) —
erfüllt; (2) *d-check-Pin-Achse ([`d-check.mk`](../../../../d-check.mk),
[`internal/emit/emit.go`](../../../../internal/emit/emit.go))*: verankert
([`MR-010`](../../../../harness/conventions.md#mr-010--d-check-gate-fragment-tool-generiert),
[`MR-080`](../../../../harness/conventions.md#mr-080--d-check-pin-v0820-targetsauthority-nimmt-eine-liste),
[`MR-084`](../../../../harness/conventions.md#mr-084--d-check-pin-v0840-multi-arch-index-prüfverhalten-unverändert)
je Bump-Form, `pinsync`-Wächter) — erfüllt. Keine zu grobe Sub-Area im Spiel.

**Vorgelagert — offene Beobachtungen sichten:** Register
(`docs/plan/planning/observations/`) durchgegangen, Beleg-Zählung je
berührter Sub-Area (2026-11-29): Doku-Gate-Konfiguration —
`BEO-ALL/zwei-fassungen-eines-waechters-ohne-vergleichenden-sensor`, **6
Belege**; die 3×-Schwelle ist überschritten, der Zug liegt als
`slice-zwei-fassungen-eines-waechters-bekommt-ihren-vergleichenden-sensor`
in `open/` (Adresse) — dieser Slice berührt denselben Gegenstand von der
Config-Seite; ferner `BEO-ALL/nachzug-raender-am-doku-gate-ohne-melder-oder-ohne-nennung`
— **1 Beleg**. d-check-Pin-Achse — keine Treffer zu dieser Sub-Area in der
Sichtung; im Bestand geplant stehend angetroffen
(`slice-162-versions-sensor-baseline-pins`, `open/`) — er berührt die
Baseline-Pin-Achse, nicht den d-check-Werkzeug-Pin; kein Gegenstand hier.

**Modus-Begründungsblock:** alle berührten Sub-Areas GF — beide sind an der
lebenden Konfiguration und an der MR/ADR-Kette geführt (Doku führt), die
Phase-Reife 3–4 je Sub-Area gegen die Phase × Modus-Matrix; der
Reconciliation-Aufwand ist 0 — keine Inventur-Lücke, weil der Pin-Wechsel
werkzeug-seitig ist und die Glob-Form im Adaptions-Block liegt
([`MR-096`](../../../../harness/conventions.md#mr-096--die-emittierte-planning-konfig-aktiviert-die-waves-fähigkeit-am-dogfood-tragen-die-glob-zeilen-die-bestandsform)).
