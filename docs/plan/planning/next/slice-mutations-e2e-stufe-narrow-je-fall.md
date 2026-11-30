# Slice mutations-e2e-stufe-narrow-je-fall: Je Fall die gezielte Stufe statt des vollen E2E — `# verify:`-Anlagen tragen den Stufen-Bezug (Nur-Stufe-Form, fail-closed; ADR-Zug)

**Welle:** ohne Welle — die Closure-Bedingung fällt mit der DoD zusammen; ein
Beleg über sie hinaus fehlt (Baseline-Regelwerk `modul-06-roadmap.md`
§Wann Arbeit eine Welle braucht).

**Bezug:** [`LH-QA-01`](../../../../spec/lastenheft.md#lh-qa-01--keine-halluzinierten-gates-f4-f5-f6), [`LH-QA-02`](../../../../spec/lastenheft.md#lh-qa-02--reproduzierbarkeit), [`ADR-0120`](../../adr/0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md), [`ADR-0116`](../../adr/0116-mutations-rot-stempel-je-fall.md), [`ADR-0109`](../../adr/0109-gates-lauefer-docker-los-image-weg-opt-in.md), [`MR-014`](../../../../harness/conventions.md#mr-014--ci-auf-frischem-klon-github-actions), [`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit), [`MR-071`](../../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand), [`MR-017`](../../../../harness/conventions.md#mr-017--default-regel-für-emittierte-prüfbereiche-fail-closed)

**Berührte Spec-Stellen:** [`LH-QA-01`](../../../../spec/lastenheft.md#lh-qa-01--keine-halluzinierten-gates-f4-f5-f6) · [`LH-QA-02`](../../../../spec/lastenheft.md#lh-qa-02--reproduzierbarkeit) — je Fall-Läufer muss
messen, was seine Anlage behauptet
([`AGENTS.md`](../../../../AGENTS.md) §3.6, Fall-Klasse
`zusage-im-doc-kommentar-ohne-zahn`-Verwandte): Ein Fall, der den vollen E2E
für eine Teilzusage fährt, misst mehr, aber den Wächter genauso; die
Nur-Stufe-Form nennt den gezielten Stufen-Bezug. Die Spec nennt die
Stufen-Form nicht.

**Verantwortlich:** —

**Autor:** Planner (NATS ai-harness-init-w1). **Datum:** 2026-11-30.

---

## 1. Ziel und Abgrenzung

**Ziel:** Ein Fall mit `# verify: full-smoke`-Anlage fährt **die gezielte
Stufe** von `harness/tools/full-smoke.sh` (Nur-Stufe-Form, fail-closed)
statt des vollen E2E je Fall. Der Treiber liest den Stufen-Bezug je Anlage
(`# verify:`-Wert, heute Literal `full-smoke`);
unbekannter Stufen-Bezug bricht den Lauf laut ab. Der **Architekt-Zug**
trägt die Festlegung: ein Proposal-ADR je Festlegung (Nur-Stufe-Form ·
Skip-Regel je Stellung je Stufen-Bezug) — die Annahme trägt der Architect.
Hebel-Messung: eine 220-Fall-Fähre von **> 30 min auf ~5–8 min**; je Fall
statt des vollen E2E der gezielte Stufen-Zug je ~10–30 s.

**Ausdrücklich NICHT in diesem Slice:**

- **Die je-Fall-Start-Form (Träger-Datei-Map)** — übernimmt
  `slice-mutations-einlad-je-fall` (liegt in `next/`); der Zug hier wählt
  je Fall, *welcher* Stufen-Zug läuft, nicht *wie* der Treiber ihn startet.
- **Die shard-Zuteilung** — übernimmt `slice-mutations-shard-last-balancing`
  (liegt in `next/`); die Verteilung der Fälle bleibt je Bestand.
- **Die Carrier-Vorabzug-Prüfung** — übernimmt
  `slice-mutations-vorabzug-carrier-30s` (liegt in `next/`); der Stufen-Zug
  liest die Carrier je Bestands-Form.
- **Die Annahme des ADRs** — *anderer Vorgang*: der
  Proposal-ADR-Entwurf ist Übergabe-Artefakt an die Architect-Rolle
  (Modul 8); der Implementer schreibt keine `Accepted`-ADR.

## 2. Definition of Done

- [ ] Der Treiber liest den Stufen-Bezug je `# verify:`-Anlage und fährt den
      gezielten Stufen-Zug von `full-smoke.sh`; unbekannter Stufen-Bezug
      bricht laut ab (fail-closed,
      [`MR-017`](../../../../harness/conventions.md#mr-017--default-regel-für-emittierte-prüfbereiche-fail-closed)) —
      je-Fall-Rot je je Stufe je Anlage: neue Fälle ab **877**
      (622/684/697/718-Klasse je gezielte Stufe je Fall je Anpassung), die
      ohne die Nur-Stufe-Form rot liefe ([`AGENTS.md`](../../../../AGENTS.md) §3.6).
- [ ] Die `# verify: full-smoke`-Anlagen des Bestands tragen je gezielte
      Stufe — Messung am Bestand: 65 Anlageträger je
      `grep -l 'verify: full-smoke' test/mutations/*.sh | wc -l` (`test/mutate-driver.bats` trägt die Anlagen-Form als je-Fall-Nachbau); je
      Stufe je Anlage deckt den Wächter, den der Fall prüft — die Messung
      gegen dem Ziel-Hebel (220-Fall-Fähre ~5–8 min) steht am Slice.
- [ ] Proposal-ADR-Entwurf als Übergabe-Artefakt an die Architect-Rolle
      übergeben (Festlegung 1: Nur-Stufe-Form; Festlegung 2: Skip-Regel je
      Stellung je Stufen-Bezug); `make gates` grün, Doku
      ([`harness/sensors/mutate.md`](../../../../harness/sensors/mutate.md)
      und die Stufen-Deklaration der
      [`e2e-abdeckung`](../../../../docs/user/e2e-abdeckung.md)-Deklaration)
      nennt die Nur-Stufe-Form und ihre Grenze.

## 3. Plan (vor Code)

| Datei / Komponente | Änderungs-Art | Begründung |
|---|---|---|
| `harness/tools/full-smoke.sh` | update | Nur-Stufe-Form: je benannter Stufe ein gezielter Zug (fail-closed je unbekannter Stufe); die Stufen-Deklaration bleibt dieselbe Achse (`e2e_abdeckung`-Anker) — kein Stufen-Kopf wird zweimal erklärt |
| `harness/tools/mutate.sh` | update | `# verify:`-Wert trägt den Stufen-Bezug (`full-smoke/<stufe>`); Treiber fährt den Stufen-Zug statt `make full-smoke`; unbekannter Stufen-Bezug je ABBRUCH (Bestand-Zweig um die Form erweitert) |
| `test/mutations/*.sh` (Bestand-Anlagen je Stufe) | update | je Anlage trägt den gezielten Stufen-Bezug (622/684/697/718-Klasse je Anpassung) — je Fall deckt dieselbe Wächter-Anlage ([`MR-071`](../../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand)) |
| `test/mutations/877-<slug>.sh` | neu | je-Fall-Rot ab über dem Bestand (877+) — je gezielte Stufe je Anlage je Fall; Anker am Commit ([`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit)) |
| `docs/plan/adr/` (Entwurf, unnummeriert oder Übergabe-Form) | neu | Proposal-ADR je Festlegung — Übergabe-Artefakt an den Architect (Modul 8), keine `Accepted`-Setzung der Implementer-Rolle |

## 4. Trigger

**Start** (`next` → `in-progress`): Implementer-Lauf übernimmt (Zug erst nach
den drei Treiber-Slices oben im Plan-Kopf — Reihenfolge 1/2/3, dann 4; nicht
hart blockiert, nur Vortrags-Bedeutung); `git mv` landet auf dem Hauptzweig,
vor der Arbeit.

**Rückführungen:**

- `in-progress` → `next` (zu groß): Die Skip-Regel verlangt einen
  ADR-Accept vor der Implementation (kein Implementer-Zug an einer
  ungesetzten Festlegung) — dann zurück mit dem Proposal-ADR als
  Architect-Übergabe.
- `in-progress` → `open` (blockiert): Die gezielten Stufen-Züge von
  `full-smoke.sh` sind je Stufe nicht einzeln lesbar (Stufen-Deklaration
  trägt keine Einzel-Zug-Form) — erst Stufen-Deklaration schärfen, dann Zug.

## 5. Closure-Trigger

DoD vollständig (inkl. Rot-Beleg je gezielter Stufe je Anlage) +
Review-Schluss (`docs/reviews/`) + Lerneintrag in §7.

## 6. Risiken und offene Punkte

- Die Nur-Stufe-Form deckt nicht jede Anlage gleich gut: Eine Anlage, deren
  Wächter mehr als eine Stufe trägt, misst enger als zuvor — der Stufen-Bezug
  muss am Fall benennen, was gedekt bleibt und was nicht
  (§3.6: die Zusage nennt, was der Lauf im Ziel misst) — **Ausgang:**
  bei Closure.
- Der Proposal-ADR wird vor der Implementation abgelehnt (Skip-Regel anders
  geschnitten) — **Ausgang:** bei Closure.
- Die je-Fall-Rot-Abdeckung des Treibers (Nur-Stufe-Form) trägt die
  Anlagen-Form des Bestands (877-Klasse) — die Anlagen-Adaption braucht
  denselben Treiber-Zug, sonst veraltet der Bestand — **Ausgang:** bei
  Closure.

## 7. Closure-Notiz

*(fällt bei Closure — Reihenfolge: vor dem `git mv` füllen, Paarungen danach.)*

- **Was hat funktioniert:**
- **Was ging anders als geplant:**
- **Steering-Loop-Eintrag:**
- **Beobachtungs-Register (`../observations/`):**
- **Folge-Slices:**
- **Risiken aus §6:**
- **Drei Paarungen:** (kein Wellen-Betrieb — Anker · Folge-Slice · Register)

## 8. Sub-Area-Prüfungen und Modus-Begründung

**Vorgelagert — Sub-Area-Wahl prüfen:** *E2E-Stufen / Fall-Anlagen* — (1)
Strukturregel je Anlage verankert ([`MR-071`](../../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand),
[`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit), e2e-abdeckung-Kante je
[`LH-FA-12`](../../../../spec/lastenheft.md#lh-fa-12--e2e-abdeckungs-sicht-emittieren));
(2) testbare Einheit (Stufen-Zug je Anlage und je Fall); (3) eigene
Befundform je Stufen-Bezug. Schwelle ≥ 2 erfüllt. *Mutations-Treiber* — wie
oben je Bestand verankert. Schwelle ≥ 2 erfüllt.

**Vorgelagert — offene Beobachtungen sichten:** keine Treffer zur
Stufen-Form — Lesung des Registers am 2026-11-30
(`docs/plan/planning/observations/`); die Docker-Vorlauf-Beobachtung trägt
der Vorabzug-Slice.

### Sub-Area: E2E-Stufen / Mutations-Treiber

- **Modus:** BF — der Bestand
  (`full-smoke.sh`-Stufen, `test/mutations/`-Anlagen) liegt in Phase 4;
  die Stufen-Deklaration
  ([`docs/user/e2e-abdeckung.md`](../../../../docs/user/e2e-abdeckung.md),
  erzeugt je [`make e2e-abdeckung`](../../../../harness/sensors/e2e-abdeckung.md))
  führt, der Treiber-Zug folgt.
- **Konventionen-Dichte:** [`ADR-0120`](../../adr/0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md) (Narrow-Bild am
  Treiber je Teilsupersede), [`ADR-0116`](../../adr/0116-mutations-rot-stempel-je-fall.md),
  [`MR-071`](../../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand),
  [`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit),
  [`MR-017`](../../../../harness/conventions.md#mr-017--default-regel-für-emittierte-prüfbereiche-fail-closed).
- **Phase-Reife:** Phase 4 — der Stufen-Bezug ist eine Schärfung der
  bestehenden Anlagen-Form, kein Neu-Aufbau; der ADR-Zug ist die
  Festlegung der Schärfung je Architect.
- **Evidenz-/Diskrepanz-Risiko:** mittel — die Stufen-Form ändert je Anlage,
  was der Fall im Ziel misst; jede Anlage muss am selben Zug ihren
  Deckungs-Satz tragen ([`MR-071`](../../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand) je `# files:`, enger
  je Stufen-Bezug), sonst verdeckt die Anlage die engere Messung.
- **Reconciliation-Aufwand:** gering — kein Inventur-Fund; Trigger: das
  Proposal-ADR-Accept (Architect) und die je-Fall-Rot-Anpassung (Bestand).
