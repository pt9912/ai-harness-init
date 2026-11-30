# Slice slice-report-stub-adopter-abweichung: Report-Stub am Adopter — Abweichung tragbar, Vorlage auffindbar, Vorschau ehrlich

**Welle:** — ohne Welle.

**Bezug:** [ADR-0061](../../adr/0061-review-report-bekommt-beim-archivieren-einen-stub.md),
[ADR-0033](../../adr/0033-wellen-archivierung-als-unterkommando.md),
[ADR-0112](../../adr/0112-umzugs-stub-traegt-die-referenzen-die-der-nachzug-nicht-erreicht.md) *(Umzugs-Stub, Grenze — nicht Gegenstand)*,
[MR-072](../../../../harness/conventions/MR-072-review-report-bekommt-beim-archivieren-einen-stub.md),
[LH-FA-01](../../../../spec/lastenheft.md#lh-fa-01--repo-bootstrappen),
[LH-FA-02](../../../../spec/lastenheft.md#lh-fa-02--zweiklassige-template-ablage-f3).

**Berührte Spec-Stellen:** `—` — die Spec trägt keine Archivierungs-Stelle
(`grep -rn -i archiv spec/` → 0 Treffer); Träger des Verhaltens ist
[ADR-0061](../../adr/0061-review-report-bekommt-beim-archivieren-einen-stub.md) Festlegungen 1/2
gegen [ADR-0033](../../adr/0033-wellen-archivierung-als-unterkommando.md) Festlegung 3.

**Verantwortlich:** Coordinator-Planner (Zweig report-stub)

**Autor:** Planner (Lauf `ai-harness-init-w1`). **Datum:** 2026-11-30.

**Ausgang (Issue pt9912/ai-harness-init#1, Version v0.11.0, verifiziert):**
Baseline Modul 6 Schritt 4: „Review-Reports bekommen keinen Stub"
(`.harness/baseline/v7.0.0/regelwerk/modul-06-roadmap.md` Zeile 306);
[ADR-0061](../../adr/0061-review-report-bekommt-beim-archivieren-einen-stub.md) dieses Repos
entscheidet gleichwohl einen Report-Stub ([MR-072](../../../../harness/conventions/MR-072-review-report-bekommt-beim-archivieren-einen-stub.md)
trägt die Abweichung — **in diesem Repo**).
Am Adopter: die Vorlage `archive-stub-report.template.md` wird als Singleton emittiert
(`internal/emit/templates.go`, `reportStubVorlageTarget`), trägt in der Ziel-Fassung den Verweis
[ADR-0061](../../adr/0061-review-report-bekommt-beim-archivieren-einen-stub.md) (gezählt in `cmd/ai-harness-init/kennungen_test.go`, Zeile 136) — eine Kennung, die im
Ziel nichts trägt; ein Ziel, das den Emit **vor** dieser Vorlage erhielt, bricht im schreibenden
Lauf erst nach Commit 1 mit „Vorlage fehlt" (`internal/archive/anwenden.go:517` →
`stub.go:102`), und `--vorschau` meldet vorher „Sperren: keine"
(`cmd/ai-harness-init/archive_welle.go` — die Sperren stehen in `grenzSperren`, die Stub-Vorlage
liest nur `Anwenden`); und der Bootstrap liefert keinen Adaptions-Eintrag in die emittierte
`harness/conventions/`.

---

## 1. Ziel und Abgrenzung

**Ziel:** Ein Adopter, der `archive-welle` fährt, trägt die Report-Stub-Abweichung von der
Baseline als sichtbar entschiedene, dokumentierte Abweichung: die Vorlage verweist auf ihren
Adopter-Träger statt auf eine fremde ADR-Kennung, der Bootstrap liefert den Adaptions-Eintrag
mit, der Adopter kann die Abweichung tragen oder konform (Baseline) stellen, und die `--vorschau`
meldet eine fehlende Stub-Vorlage als Sperre, bevor der Lauf etwas anfasst.

**Ausdrücklich NICHT in diesem Slice** — je Punkt mit Begründung:

- **Bestand bleibt bewusst stehen** — [MR-072](../../../../harness/conventions/MR-072-review-report-bekommt-beim-archivieren-einen-stub.md)
  als Abweichung von der Baseline bleibt bestehen; der Slice macht sie am Adopter sichtbar und
  tragbar, er baut sie nicht zurück. Begründung:
  [ADR-0061](../../adr/0061-review-report-bekommt-beim-archivieren-einen-stub.md) trägt sie als
  bewusste Entscheidung dieses Repos; ihr Rückbau wäre die Upstream-Alternative.
- **Es wäre ein anderer Vorgang** — die Baseline (Kurs) um die Report-Stub-Form zu ergänzen
  (= Issue-Alternative „Upstream-Änderung"). Vermerkt aus dem Issue, aber außerhalb dieses
  Repos: ein Upstream-Lauf am Kurs trägt sie, nicht dieser Slice; eine Annahme würde
  [MR-072](../../../../harness/conventions/MR-072-review-report-bekommt-beim-archivieren-einen-stub.md)
  zur Konformität machen (Abweichung entfiele), nicht diese Plan-Änderung.
- **Schicht-Abgrenzung** — der Zeilenlängen-/Umbruch-Defekt der generierten Stubs bleibt
  außen: er ist eine andere Defekt-Klasse desselben Vorgangs und hat einen eigenen Slice
  (Kennung im Folge-Slice-Verweis). Keine Änderung an den zwei vendored Stub-Vorlagen und an
  der Stub-Form selbst ([ADR-0033](../../adr/0033-wellen-archivierung-als-unterkommando.md)
  Festlegung 3 unberührt), keine Änderung an den Gates.
- **Schicht-Abgrenzung** — der Umzugs-Stub ([ADR-0112](../../adr/0112-umzugs-stub-traegt-die-referenzen-die-der-nachzug-nicht-erreicht.md))
  und die Altbestand-Archivierung ([ADR-0041](../../adr/0041-wellenloser-altbestand-geht-in-ein-sammel-archiv.md))
  werden nicht umgebaut; der Slice berührt höchstens den Pfad, auf dem ihre Vorlagen den
  Report-Vorlagen-Fehlweg teilen, und nur dort, wo die `--vorschau`-Sperre alle drei
  repo-eigenen Stub-Vorlagen gemeinsam misst.

## 2. Definition of Done

- [ ] **LP 1 — `--vorschau` meldet die fehlende Report-Stub-Vorlage als Sperre** (Sperren-Block
      im Bericht, Exit 3), bevor der schreibende Lauf Commit 1 anfasst; belegt je Test über die
      echten Pfade, nicht über einen nachgebauten Vorlagen-Standort. Fehlt die Vorlage, meldet
      sie der Bericht namentlich; liegt sie, bleibt die Sperre still — beide Richtungen
      geprüft, die rot färbende Mutation benannt.
- [ ] **LP 2 — Die emittierte Report-Stub-Vorlage trägt ihren Adopter-Verweis, nicht den
      ADR-Verweis:** die [ADR-0061](../../adr/0061-review-report-bekommt-beim-archivieren-einen-stub.md)-Stelle in der Vorlagen-Fassung ist ersetzt durch einen
      Verweis auf den Adaptions-Eintrag, der mit dem Bootstrap ins Ziel reist;
      `cmd/ai-harness-init/kennungen_test.go` hält die neue Kennungs-Menge der Vorlagen — der
      Bestands-Satz [`{"ADR-0061"}`](../../adr/0061-review-report-bekommt-beim-archivieren-einen-stub.md) wird geändert und als rot gesehen belegt, kein Test
      behauptet die neue Form über die Quelle, während das Ziel die alte trägt.
- [ ] **LP 3 — Die Abweichung ist am Adopter dokumentiert tragbar:** der Bootstrap liefert den
      Adaptions-Eintrag (MR-Form, Adopter-Fassung des
      [MR-072](../../../../harness/conventions/MR-072-review-report-bekommt-beim-archivieren-einen-stub.md))
      in die emittierte `harness/conventions/` mit, und der Träger fährt die Wahl —
      kein Report-Stub (Baseline-Konformität) oder Report-Stub ([ADR-0061](../../adr/0061-review-report-bekommt-beim-archivieren-einen-stub.md)-Fassung) — mit einem
      dokumentierten Default; die Wahl ist als Träger-Entscheidung dem Architect zur
      Folge-ADR übergeben (Übergabe-Artefakt aus der Sequenz), nicht in diesem Slice still
      entschieden.
- [ ] `make gates` grün.
- [ ] Review durchgeführt, Report unter `docs/reviews/` liegt vor
      (`.harness/skills/reviewer.md`) — Rollenwechsel nach Schritt 8 des Minimal Agent
      Workflow (AGENTS.md §6), kein Self-Review (Modul 8).
- [ ] Doku-Update, falls ein öffentlicher Vertrag berührt: die Wahl fließt in die
      Command-Doku des Ziels ein, wenn LP 3 sie dort trägt; sonst nennt der Review-Report die
      Lücke.
- [ ] Closure-Notiz mit Steering-Loop-Lerneintrag.
- [ ] Beobachtungs-Register (`../observations/`) fortgeschrieben — oder „keine Beobachtung
      angefallen" in §7 notiert.
- [ ] Jedes Risiko aus §6 trägt einen Ausgang (eingetreten / entfallen / weiter offen).
- [ ] Die drei Paarungen (Anker · Folge-Slice · Register) sind getragen — ausdrücklich hier
      geprüft, da ohne Welle.

## 3. Plan (vor Code)

| Datei / Komponente | Änderungs-Art | Begründung |
|---|---|---|
| `internal/archive/grenze.go` | update | Sperren-Klasse der Vorlagen-Suche: fehlende repo-eigene Stub-Vorlage bei der Vorschau melden (je `VorlagenVerzeichnis`/`planningVorlagePfad` geprüft); die Fehl-Setzung von `AusVorlage` bleibt |
| `internal/archive/stub_test.go` | update | Happy (Vorlage da → keine Sperre) und Negativ (fehlend → Sperre namentlich, Exit 3) über echten Pfad nach <Akzeptanzkriterien-ID LP 1> |
| `internal/emit/templates/planning/archive-stub-report.template.md` | update | ADR-Verweis raus, Adopter-Verweis (Adaptions-Eintrag) rein — Form bleibt Stub-Form ([ADR-0033](../../adr/0033-wellen-archivierung-als-unterkommando.md) Festlegung 3) |
| `cmd/ai-harness-init/kennungen_test.go` | update | Kennungs-Menge der Vorlagen auf die neue Form (LP 2), rot-gesehen-Beleg |
| `internal/emit/` (conventions-Zweig) | update | Adaptions-Eintrag (MR-Adopter-Fassung) in die emittierte `harness/conventions/` legen; [ADR-0037](../../adr/0037-bootstrap-stellt-den-tag-0-zustand-her.md)-Bedingungen einhalten |
| `internal/archive/anwenden.go` | update | Wahl am Träger: kein Report-Stub (Baseline) vs. Report-Stub ([ADR-0061](../../adr/0061-review-report-bekommt-beim-archivieren-einen-stub.md)-Fassung), Default dokumentiert |
| `test/mutations/` | neu | je neuem Wächter ein Fall (Vorlage-Sperre weg → Test rot; Wahl-Verdrahtung) |

**Ansatz als Liste:**

- Die Sperre hängt an der Vorschau-Phase (`Vorschau`/Bericht-Aufbau) und misst dieselben Pfade,
  die später `Anwenden` liest — keine zweite Quellen-Fassung des Vorlagen-Pfads, sonst driftet
  die Meldung gegen den Fehlschlag-Ort.
- Die Wahl wird als Träger-Schalter (Flag/Konfig) entworfen, nicht als Emit-Parameter bei
  Bootstrap: der Adopter entscheidet je Lauf, der Emit bleibt zweiklassig
  ([LH-FA-02](../../../../spec/lastenheft.md#lh-fa-02--zweiklassige-template-ablage-f3)).

## 4. Trigger

**Start** (`next` → `in-progress`): Implementer-Lauf übernimmt, Abhängigkeiten gelöst
(keine — der Slice liegt auf dem Produkt-Baum `cmd`/`internal/archive`/`internal/emit`),
WIP-Slot frei.

**Rückführungen — vorab benennen:**

- `in-progress` → `next` (zu groß, zurück zur Zerlegung): Ließe sich die Wahl (LP 3) nicht am
  Träger ohne eigene Folge-ADR-Verhandlung bis zur Review-Sitzung abschließen, zerlegt der
  Slice — LP 1/2 bleiben, LP 3 geht als eigener Slice zurück in `next/`.
- `in-progress` → `open` (blockiert — Carveout?): Der MR-Emissions-Weg der emittierten
  `harness/conventions/` verlangt eine Architect-Entscheidung, die nicht fällt
  ([ADR-0037](../../adr/0037-bootstrap-stellt-den-tag-0-zustand-her.md) kumulative Bedingungen
  im Konflikt mit LP 3), und kein Carveout trägt die Lücke zeitlich befristet.

## 5. Closure-Trigger

DoD vollständig + Review-Report unter `docs/reviews/` + beide LP 1/2 an echten Pfaden rot gesehen
(Mutation benannt) + der Lerneintrag §7 trägt entweder die geschärfte Regel (Sperren-Klasse der
Stub-Vorlagen) oder die benannte Spec-Lücke (die Spec trägt keine Archivierungs-Stelle — der
Befund landet im Register).

## 6. Risiken und offene Punkte

- Die Wahl (LP 3) ändert Träger-Verhalten und braucht eine Folge-ADR — **Ausgang:** Übergabe an
  den Architect in der Sequenz (Übergabe-Artefakt aus dem Planning); lehnt er ab, trägt der
  Bestand unverändert ([MR-072](../../../../harness/conventions/MR-072-review-report-bekommt-beim-archivieren-einen-stub.md)
  dokumentiert weiter) und LP 3 fällt auf die MR-Mitlieferung zurück.
- Der emittierte conventions-Weg trägt drei kumulative Bedingungen
  ([ADR-0037](../../adr/0037-bootstrap-stellt-den-tag-0-zustand-her.md)), die der MR-Eintrag
  erweisen muss — **Ausgang:** offen; fällt der Weg, geht LP 3 in eine Architektur-Übergabe
  statt in die Lieferung.
- Die Bestands-Kennung [ADR-0061](../../adr/0061-review-report-bekommt-beim-archivieren-einen-stub.md) bleibt in der *Repo-eigenen* Vorlagen-Quelle des Dogfoods
  tragbar (`docs/plan/planning/archive-stub-report.template.md` dieses Repos bleibt unter [MR-072](../../../../harness/conventions/MR-072-review-report-bekommt-beim-archivieren-einen-stub.md))
  — nur die *emittierte* Fassung wechselt; ein Verständnis-Fehler in der
  Kennungs-Test-Logik würde den Bestand fälschlich melden — **Ausgang:** entfallen, wenn
  der geänderte `kennungen_test`-Satz die zwei Fassungen getrennt hält (Implementer prüft,
  Reviewer kontrolliert).

## 7. Closure-Notiz

*(wird beim Übergang nach `done/` gefüllt — §6 je Risiko ein Ausgang, §7 trägt den
Steering-Loop-Eintrag der drei Formen.)*

## 8. Sub-Area-Prüfungen und Modus-Begründung

**Vorgelagert — Sub-Area-Wahl prüfen:** die berührten Sub-Areas — *Archivierungs-Träger*
(`internal/archive` + `cmd/ai-harness-init`) und *Emit-Layer* (`internal/emit`) — sind
ausdifferenziert; beide erfüllen die Schwelle ≥ 2 (eigene Datei-Basis, eigene Konventionen-
Schnitt im Plan §3, Diskrepanz-Risiko an der Emit-Form gegen das Ziel-Verhalten).

**Vorgelagert — offene Beobachtungen sichten:** Register `../observations/` durchgegangen —
kein Eintrag trifft eine der beiden Sub-Areas (BEO-ALL trägt `amend-committet-fremde-…`,
nicht Archivierung, nicht Emit). **Keine Treffer** — notiert.

**Modus-Begründungsblock:** alle berührten Sub-Areas GF — der Emit-Layer und der
Archivierungs-Träger sind Doc-führende, phasenreife Sektionen (Phase 4–5): Konventionen-Dichte
hoch ([MR-072](../../../../harness/conventions/MR-072-review-report-bekommt-beim-archivieren-einen-stub.md)
am Gegenstand, [ADR-0061](../../adr/0061-review-report-bekommt-beim-archivieren-einen-stub.md)
am Verhalten), Evidenz-Risiko niedrig — der Code-Bestand ist die Quelle, die Doku-Differenz ist
dieses Slice selbst.

---

*Pfadangaben der Bezüge und Link-Ziele lösen vier Ebenen über `docs/plan/planning/open/` auf
(`../../../../` für `spec/` und `harness/`, zwei Ebenen für `docs/plan/adr/`) und lösen vom
Ruheort `done/` in derselben Tiefe auf — kein Nachzugs-Commit nach dem `git mv` nötig.*
