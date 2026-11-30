# Slice slice-stub-linktoken-ueber-der-grenze: Stub-Umbruch teilt kein Link-Token über der Grenze

**Welle:** — ohne Welle.

**Bezug:** [ADR-0033](../../adr/0033-wellen-archivierung-als-unterkommando.md) *(Festlegung 3 —
Stub-Form aus der Vorlage, Träger)*, [ADR-0061](../../adr/0061-review-report-bekommt-beim-archivieren-einen-stub.md) *(Grenze)*,
[LH-FA-02](../../../../spec/lastenheft.md#lh-fa-02--zweiklassige-template-ablage-f3) *(Vorlagen-Fassung,
Grenze — der Fix bleibt am Träger, nicht an der Ablage)*.

**Berührte Spec-Stellen:** `—` — die Spec trägt keine Archivierungs-Stelle; Träger ist
`internal/archive/stub.go` gegen [ADR-0033](../../adr/0033-wellen-archivierung-als-unterkommando.md)
Festlegung 3 (Form aus der Vorlage, Träger-Eigenschaft).

**Verantwortlich:** —

**Autor:** Planner (Closure-Lauf, Kennung `slice-stub-umbruch-kennungen-und-zeilenlaenge`).
**Datum:** 2026-11-30.

## 1. Ziel und Abgrenzung

**Ziel:** Der Umbruch der erzeugten Stub-Zeilen behandelt das Ziel-Stück eines
Markdown-Links (`](…)`— die Fortsetzungs-Form teilt es nicht über Zeilen: ein emittierter
Stub trägt keine Link-Destination, deren Token über einen Zeilenumbruch fällt. Für ein
Ziel-Stück, das mit Leit-Prefix und Einrückung die Grenze allein übersteigt, trägt der
Trägerkopf eine benannte Form — die Abwägung zwischen Bruch vor dem Link-Stück, Zeilen-Teilung
mit Lesefassung und hartem Bruch gehört der Implementation und wird am Träger festgelegt,
nicht an der Zeit-Ablage.

**Übernimmt:** `slice-stub-umbruch-kennungen-und-zeilenlaenge` — Risiko §6 „Link-Ziele" ist
als **eingetreten** geschlossen (Review F-1, MEDIUM): die harte Token-Teilung zerfällt in das
Link-Ziel des emittierten Stubs; der Test hielt die Bruch-Form byte-exakt als benannte Grenze,
der Träger nannt die Link-Konsequenz nicht. Dieser Slice führt die Sendung: die Link-Token-Form
der Feld- und Zeiger-Zeilen am Träger.

**Ausdrücklich NICHT in diesem Slice** — je Punkt mit Begründung:

- **Bestand bleibt bewusst stehen** — hart geteilte Token **ohne** Link-Stück (ein Pfad- oder
  Kennungs-Token, das die Grenze allein übersteigt und von keinem `](…)` umschlossen ist):
  die benannte Grenze der Fortsetzungs-Form trägt dafür unverändert; der Zug schärft sie nur
  am Link-Stück.
- **Bestand bleibt bewusst stehen** — bereits erzeugte Stubs unter `done/<wave-id>/` sind
  eingefroren (AGENTS.md §3.11) und werden nicht nachgebessert; der Zug greift auf künftige
  Läufe.
- **Es wäre ein anderer Vorgang** — ein Ziel-Gate, das die Link-Auflösung emittierter Stubs
  misst (das Review nennt sie als ungemessene Ziel-Klasse): eine Schwellen-/Modul-Setzung ist
  ein eigener Gegenstand (AGENTS.md §3.5), nicht Teil der Form-Änderung.
- **Schicht-Abgrenzung** — die Lesung (`ausgangsZeilen`) und die Runen-Messung der Grenze
  bleiben unberührt; der Zug rührt allein die Fortsetzungs-Form (`umbrocheneStubZeilen`) und
  ihre Doku am Trägerkopf.

## 2. Definition of Done

- [ ] **LP 1 — Link-Token-Form am Träger:** `umbrocheneStubZeilen` behandelt das Ziel-Stück
      `](…)` nach einer festgelegten Form — kein Ziel-Stück steht über einer Zeilenteilung;
      belegt je Test am echten Emit-Pfad mit der realistischen Kette (BEO-Anker-Token,
      136 Runen) und byte-identischen Bestands-Fassungen ohne Link; Zeilen halten je ≤ 120
      Runen.
- [ ] **LP 2 — Doku am Träger:** der Trägerkopf nennt die Link-Form samt der Benennung für
      Ziel-Stücke über der Grenze — die Link-Konsequenz steht am Träger, nicht allein an der
      Zeit-Ablage.
- [ ] **LP 3 — Fall-Anlage:** eine Mutations-Fall-Anlage (Link-Form entzogen → Test rot) je
      [MR-071](../../../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md)/
      [MR-090](../../../../harness/conventions/MR-090-ein-sensor-haelt-den-anker-am-commit.md)-Form;
      `make mutate-greift` grün.
- [ ] `make gates` grün.
- [ ] Review durchgeführt, Report unter `docs/reviews/` liegt vor
      (`.harness/skills/reviewer.md`) — Rollenwechsel nach Schritt 8 des Minimal Agent
      Workflow (AGENTS.md §6), kein Self-Review (Modul 8).
- [ ] Doku-Update falls ein öffentlicher Vertrag berührt — hier: keine Spec-Stelle betroffen,
      entfällt im Bericht aufgelistet.
- [ ] Closure-Notiz mit Steering-Loop-Lerneintrag.
- [ ] Beobachtungs-Register (`../observations/`) fortgeschrieben — oder „keine Beobachtung
      angefallen" in §7 notiert.
- [ ] Jedes Risiko aus §6 trägt einen Ausgang (eingetreten / entfallen / weiter offen).
- [ ] Die drei Paarungen (Anker · Folge-Slice · Register) sind getragen — hier geprüft, da
      ohne Welle.

## 3. Plan (vor Code)

| Datei / Komponente | Änderungs-Art | Begründung |
|---|---|---|
| `internal/archive/stub.go` | update | `umbrocheneStubZeilen`: Ziel-Stück `](…)` erkennt und nach festgelegter Form behandeln (LP 1); Trägerkopf dokumentiert die Form samt der ≥-Grenze-Benennung (LP 2) |
| `internal/archive/stub_test.go`, `internal/archive/anwenden_test.go` | update | Test je realistischer Kette am Emit-Pfad, byte-identische Fassungen ohne Link (LP 1) |
| `test/mutations/` | neu | Link-Form entzogen → Test rot (LP 3) |

## 4. Trigger

**Start** (`next` → `in-progress`): Implementer-Lauf übernimmt (Priorisierung `open` →
`next`), Abhängigkeiten gelöst — der Slice liegt allein am Produkt-Baum `internal/archive`.

**Rückführungen — vorab benennen, nicht erst im Nachhinein begründen:**

- `in-progress` → `next` (zu groß, zurück zur Zerlegung): Zeigt sich die Abwägung als
  konkurrierende Lesefassungen je Stub-Art (die Link-Kontexte der Zeiger- und Feld-Zeilen sind
  je Stub-Art verschieden), zerlegt der Slice — die Form fällt als eigener Slice zurück in
  `next/`.
- `in-progress` → `open` (blockiert): Die FormOK-Kanten der Stub-Arten vertragen die
  Link-Form nicht, und kein Carveout trägt die Konflikte-Stücke zeitlich befristet.

## 5. Closure-Trigger

DoD vollständig + Review-Report unter `docs/reviews/` + die Link-Form-Anlage rot über den
echten Emit-Pfad gesehen + der Lerneintrag §7 trägt die geschärfte Regel mit Feld `liegt in`
am Träger oder die benannte Spec-Lücke.

## 6. Risiken und offene Punkte

- Ein Ziel-Stück, das mit Leit-Prefix und Einrückung die Grenze allein übersteigt, hat keinen
  Bruch-Punkt vor der Grenze — der Träger kann nur eine der verbleibenden Formen binden und
  muss die Wahl am Test festlegen — **Ausgang:** offen; die Implementation mißt die Kante
  zuerst und trägt sie an den Plan zurück, falls keine Form sie trägt.
- Die Link-Form verschiebt Umbruch-Punkte der byte-genauen Fassungen der Stub-Arten (die
  Fall-Anlagen 892/893 des Geber-Slices binden sie) — **Ausgang:** offen; die Implementation
  hält die Fassungen je Test und trägt eine Unverträglichkeit an den Plan zurück.

## 7. Closure-Notiz

*(wird beim Übergang nach `done/` gefüllt — §6 je Risiko ein Ausgang, §7 trägt den
Steering-Loop-Eintrag der drei Formen.)*

## 8. Sub-Area-Prüfungen und Modus-Begründung

**Vorgelagert — Sub-Area-Wahl prüfen:** die berührte Sub-Area — *Archivierungs-Träger*
(`internal/archive`) — erfüllt die Schwelle ≥ 2 (eigene Datei-Basis, Form-Kanten als Wächter
am Bestand, Konventionen-Schnitt am Trägerkopf).

**Vorgelagert — offene Beobachtungen sichten:** Register `../observations/` durchgegangen —
`BEO-ALL/runen-grenze-ohne-kuratieren-mutations-fall/` trifft die Sub-Area über das
Umbruch-Messmaß; Zähler-Stand 1x — unter Schwelle, notiert.

**Modus-Begründungsblock:** alle berührten Sub-Areas GF — der Träger ist Doc-führend und
phasenreif (Phase 4–5); Konventionen-Dichte hoch (Trägerkopf trägt die Fortsetzungs-Form am
Ort), Evidenz-Risiko niedrig — der Code-Bestand ist die Quelle, der Befund (Reviewer F-1) ist
am Emit-Pfad deterministisch reproduzierbar.

---

*Pfadangaben der Bezüge und Link-Ziele lösen vier Ebenen über `docs/plan/planning/open/` auf
(`../../../../` für `spec/` und `harness/`, zwei Ebenen für `docs/plan/adr/`) und lösen vom
Ruheort `done/` in derselben Tiefe auf — kein Nachzugs-Commit nach dem `git mv` nötig.*
