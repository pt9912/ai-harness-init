# Slice slice-stub-umbruch-kennungen-und-zeilenlaenge: Stub-Lesung liest den ganzen Listenpunkt und hält die Zeilenlänge

**Welle:** — ohne Welle.

**Bezug:** [ADR-0033](../../adr/0033-wellen-archivierung-als-unterkommando.md) *(Festlegung 3 —
Stub-Form aus der Vorlage, Träger)*,
[ADR-0061](../../adr/0061-review-report-bekommt-beim-archivieren-einen-stub.md) *(Grenze — nur der
Zustands-Feld-Ort, nicht die Report-Stub-Abweichung)*,
[MR-057](../../../../harness/conventions/MR-057-kennungs-form-fuer-neue-slices-und-wellen-ist-der-name.md),
[LH-FA-02](../../../../spec/lastenheft.md#lh-fa-02--zweiklassige-template-ablage-f3) *(Vorlagen-Fassung,
Grenze — der Fix ist am Träger, nicht an der Ablage)*.

**Berührte Spec-Stellen:** `—` — die Spec trägt keine Archivierungs-Stelle
(`grep -rn -i archiv spec/` → 0 Treffer); Träger ist `internal/archive/stub.go` gegen
[ADR-0033](../../adr/0033-wellen-archivierung-als-unterkommando.md) Festlegung 3.

**Verantwortlich:** Coordinator-Planner (Zweig stub-umbruch)

**Autor:** Planner (Lauf `ai-harness-init-w1`). **Datum:** 2026-11-30.

**Ausgang (Issue pt9912/ai-harness-init#2, Version v0.11.0, verifiziert an der Quelle):**
`ausgangsZeilen` (`internal/archive/stub.go` Zeile 396) hält nur die Zeilen, auf die
`ausgangsZeileRE` (Zeile 334) passt — die Mark-Zeilen `- **Beobachtungs-Register` und
`- **Folge-Slices`. Läuft der Listenpunkt über mehrere Zeilen, fallen die Kennungen der
eingerückten Folgezeilen aus dem `Hervorgegangen:`-Feld des Stubs weg, ohne Meldung. Die zwei
Schleifen der Lesung (`Hervorgegangen`, Zeile 356) lesen den `strings.Join(zeilen, "\n")` der
Mark-Zeilen allein — die Grenze ist am Code belegt, nicht übernommen.
**Zweite Klasse, aus dem Issue:** die erzeugten Stubs überschreiten 120 Zeichen je Zeile —
die Zeiger-Zeile (`unzip -p done/<wave-id>/archive.zip <pfad-im-archiv>`, aus den Stub-Vorlagen
mit `<pfad-im-archiv>` gefüllt) und das `Hervorgegangen:`-Feld (Kennungs-Kette, mit Links
verbunden). Ein Adopter mit Zeilen-Gate steht nach dem Lauf rot. Der 120-Wert selbst ist am
Adopter-Gate gemessen (Befund aus dem Issue), nicht hier — die Grenze macht den Stub unabhängig
davon tragbar; der Overflow ist arithmetisch belegt (langer Pfad/Kennungs-Kette übersteigt
120 Zeichen ohne Umbruch).

---

## 1. Ziel und Abgrenzung

**Ziel:** Der Träger liest den ganzen Ausgangs-Listenpunkt der Closure-Notiz — auch über
eingerückte Zeilen umbrochene Kennungen stehen im `Hervorgegangen:`-Feld des Stubs — und die
erzeugten Stub-Zeilen halten 120 Zeichen je Zeile, deterministisch umgebrochen; ein Ziel mit
Zeilen-Gate steht nach dem Lauf nicht mehr rot.

**Ausdrücklich NICHT in diesem Slice** — je Punkt mit Begründung:

- **Ein Folge-Slice übernimmt es** — die Report-Stub-Abweichung am Adopter (fehlende Vorlagen-
  Sperre, ADR-Verweis, MR-Mitlieferung): `slice-report-stub-adopter-abweichung`, der Slice
  nimmt die Klasse an (Kennung an zwei Stellen in seinem §2 genannt) — Issue #1.
- **Bestand bleibt bewusst stehen** — die dokumentierte GRENZE im Funktionskopf
  `Hervorgegangen` (Zeile 348): ein Fließtext-Token `slice-<x>` bleibt von einer echten
  benannten Kennung ohne aufgelöste Datei ununterscheidbar (Test bestätigt sie). Ein
  Existenz-Guard wäre ein eigener Sensor, kein Teil dieses Defekt-Fixes; die Vorlage
  `slice.template.md` §7 trägt die Pflicht-Feld-Form unverändert.
- **Bestand bleibt bewusst stehen** — bereits erzeugte Stubs unter `done/<wave-id>/` sind
  Zeitdokumente (eingefroren, AGENTS.md §3.11) und werden nicht umgebrochen; der Fix
  greift auf künftige Läufe.
- **Es wäre ein anderer Vorgang** — ein Zeilen-Gate (120-Zeichen-Sensor) für dieses Repo
  einzuführen: das Dogfood trägt keines, eine solche Schwellen-Setzung ist eine
  Schwelle-Änderung mit eigenem ADR (§3.5), nicht Teil des Defekt-Fixes.
- **Schicht-Abgrenzung** — die Stub-Form selbst behält ihre Merkmale (Archiv-/Umzugs-Zeiger,
  Zustand, keine Abschnitts-Überschriften — [ADR-0033](../../adr/0033-wellen-archivierung-als-unterkommando.md)
  Festlegung 3, `FormOK`/`FormOKUmzug`): der Umbruch löst sich in der Generierung, nicht am
  Form-Merkmal.

## 2. Definition of Done

- [x] **LP 1 — Die Lesung hält den ganzen Listenpunkt:** `ausgangsZeilen` liefert den
      eingerückten Punkt samt Folgezeilen der zwei Mark-Klassen (`- **Beobachtungs-Register`,
      `- **Folge-Slices`); Kennungen aus Umbruch-Zeilen stehen im `Hervorgegangen:`-Feld —
      belegt je Test mit mehrzeiligem Punkt; die Eins-Zeilen-Fassung (kein Umbruch) liefert
      byte-identisches Feld: beide Richtungen geprüft, die rot färbende Mutation liegt über der
      Lesung am echten Pfad (nicht über der Quellen-Regex allein).
- [x] **LP 2 — Erzeugte Stub-Zeilen halten je ≤ 120 Zeichen** — auch `Hervorgegangen:` mit
      Kennungs-Kette und die Zeiger-Zeile `unzip -p …` mit langem Pfad; der Umbruch folgt einer
      festgelegten Fortsetzungs-Form, die der Trägerkopf dokumentiert, und der Test hält die
      Grenze über den längsten generierten Fall je Stub-Art (Slice, Welle, Report, Umzug — je
      Vorlage mit Real-Werten).
- [x] **LP 3 — Doku trägt die Form:** der Trägerkopf dokumentiert die Fortsetzungs-Form und
      die Lesung; die `Hervorgegangen:`-GRENZE (Zeile 348) nennt die neue Lesung und ihre
      Grenze; die Stub-Vorlage-Hinweise (falls die Fortsetzungs-Form am Adopter
      nachzulesen ist) nennt sie bei der Quelle.
- [x] `make gates` grün.
- [x] Review durchgeführt, Report unter `docs/reviews/` liegt vor
      (`.harness/skills/reviewer.md`) — Rollenwechsel nach Schritt 8 des Minimal Agent
      Workflow (AGENTS.md §6), kein Self-Review (Modul 8).
- [x] Doku-Update für das `archive-welle`-Unterkommando falls öffentlicher Vertrag berührt —
      hier: keine Spec-Stelle betroffen, entfällt im Bericht aufgelistet.
- [x] Closure-Notiz mit Steering-Loop-Lerneintrag.
- [x] Beobachtungs-Register (`../observations/`) fortgeschrieben — oder „keine Beobachtung
      angefallen" in §7 notiert.
- [x] Jedes Risiko aus §6 trägt einen Ausgang (eingetreten / entfallen / weiter offen).
- [x] Die drei Paarungen (Anker · Folge-Slice · Register) sind getragen — hier geprüft, da
      ohne Welle.

## 3. Plan (vor Code)

| Datei / Komponente | Änderungs-Art | Begründung |
|---|---|---|
| `internal/archive/stub.go` | update | `ausgangsZeilen`: Listenpunkt samt eingerückter Folgezeilen lesen (Zeilen-Gruppe statt Mark-Zeilen); Umbruch-Form der erzeugten Felder (LP 1 und LP 2) |
| `internal/archive/stub_test.go` | update | mehrzeiliger Punkt (LP 1), 120-Grenze über den längsten Fall je Stub-Art (LP 2), byte-identisch ohne Umbruch (LP 1) — nach <Akzeptanzkriterien-ID> |
| `internal/archive/anwenden_test.go` | update | Stub-Form bleibt (Archiv-/Umzugs-FormOK-Verträge unberührt), Real-Werte der Vorlagen-Tests tragen die 120-Grenze |
| `cmd/ai-harness-init/`-Tests (Report-Vorlage) | update | der Report-Stub trägt die 120-Grenze am echten Emit-Pfad, falls die Zeile dort übersteigt — je LP 2 |
| `test/mutations/` | neu | Lesungs-Mutation (Folgezeilen-Fall weg) → Test rot; Umbruch-Fall geändert → Grenz-Test rot |

**Ansatz als Liste:**

- Die Fortsetzungs-Form der erzeugten Felder ist eine dokumentierte Zeichen-Konvention
  (z. B. eingerückte Folgezeile hinter der Feld-Marke) — nicht ein freier Join; sie steht im
  Trägerkopf und ist am Test festgelegt, nicht an der Implementierung.
- Die Lesung baut auf den Mark-Zeilen auf und sammelt die Folgezeilen bis zur nächsten
  Nicht-Einrückung — dieselbe Zeilen-Gruppe trägt die zwei Klassen; eine zweite Fassung der
  Lesung je Klasse hätte gedrift.

## 4. Trigger

**Start** (`next` → `in-progress`): Implementer-Lauf übernimmt, Abhängigkeiten gelöst (keine —
der Slice liegt allein am Produkt-Baum `internal/archive`), WIP-Slot frei.

**Rückführungen — vorab benennen:**

- `in-progress` → `next` (zu groß, zurück zur Zerlegung): Zeigt sich die Fortsetzungs-Form als
  konkurrierende Formen je Stub-Art (Slice/Welle/Report/Umzug mit verschiedenen Feld-Orten),
  zerlegt der Slice — LP 1 fällt als eigener Slice zurück in `next/`, LP 2/3 folgen.
- `in-progress` → `open` (blockiert — Carveout?): Die FormOK/Mutations-Kanten (Fall 239, 825)
  lassen sich nicht mit der Fortsetzungs-Form vertragen und kein Carveout trägt die
  Konflikte-Stücke zeitlich befristet.

## 5. Closure-Trigger

DoD vollständig + Review-Report unter `docs/reviews/` + die Lesungs-Mutation rot gesehen über den
echten Pfad + der Lerneintrag §7 trägt die geschärfte Regel (Listenpunkt-Lesung mit
Fortsetzungs-Form — Feld `liegt in` am Träger) oder die benannte Spec-Lücke.

## 6. Risiken und offene Punkte

- Die Fortsetzungs-Form der Felder trifft an den Stub-Vorlagen-Form-Kanten (`FormOK`, Mutations
  239/825) auf zwei andere Wächter — **Ausgang:** entfallen — die Kanten vertragen sich: die
  FormOK-Verträge der Stub-Arten blieben ohne Befund, die zwei neuen Fall-Anlagen färben an den
  benannten Wächtern (strukturelles Mitfärben je gemeinsamer Quelle, kein Redundanz-Befund);
  je Einzelfall trägt der nächtliche Mutations-Vollsweep (`make mutate`, Fall-Liste 239/825
  eingeschlossen) die Messung wiederholt.
- Der 120-Wert trägt am Adopter, nicht im Dogfood — der Nachweis bleibt über den eigenen Test
  (längster generierter Fall) geführt, nicht über ein Adopter-Gate; **Ausgang:** entfallen —
  die Grenze macht den Stub unabhängig vom Vorhandensein eines Adopter-Gates tragbar (Begründung
  im Issue verankert).
- Einzeilige Kennungs-Kette mit vielen Links im `Hervorgegangen:`-Feld kann unter Umbruch der
  Lesung die Link-Ziele brechen, wenn die Fortsetzungs-Form die Link-Zeilen zerlegt —
  **Ausgang:** eingetreten — die harte Token-Teilung zerfällt in das Link-Ziel des emittierten
  Stubs (Review F-1, MEDIUM, am echten Emit-Pfad deterministisch); Folge-Slice
  `slice-stub-linktoken-ueber-der-grenze` trägt die Link-Token-Form der Feld-Zeilen.

## 7. Closure-Notiz

**Closure-Kriterien (beobachtbar, je Beleg):**

- `make gates` grün je Stempel auf `main` (`65c67931` — Merge von `stub-umbruch`; Arbeitszug
  `21c2f763`, Ablagezug `ae4d5ef0`, F-2-Fassung `add77a9d`).
- Die zwei Fall-Anlagen färben an ihren benannten Wächtern rot: 892 an
  `TestHervorgegangenUmbruchLiestWieDieEinzeiligeFassung`, 893 an
  `TestStubZeilenFortsetzungsFormBrichtDeterministisch` samt den zwei FormOK-Wächtern
  (strukturelles Mitfärben je gemeinsamer Quelle) — Beleg Negativbefunde im Review-Report
  (`../../../reviews/2026-11-30-slice-stub-umbruch-kennungen-und-zeilenlaenge.md`),
  `make mutate-greift` grün.

- **DoD-Beleg:** LP 1–3 je Verifikations-Lauf bestätigt (`21c2f763` Lesung, `add77a9d`
  Runen-Messung); die Byte-Mutante der Runen-Messung ließ genau die zwei Wächter fallen
  (rot gesehen) — kuratiert ist sie nicht. `make gates` grün. Doku-Update: entfällt — der
  Kopf nennt keine berührte Spec-Stelle (`—`), der berührte Vertrag ist
  [ADR-0033](../../adr/0033-wellen-archivierung-als-unterkommando.md) Festlegung 3.
- **Was hat funktioniert:** Die Zeilen-Gruppe (§3 Ansatz) trägt beide Mark-Klassen über
  dieselbe Lesung; keine zweite Fassung je Klasse.
- **Was ging anders als geplant:** Der Plan §3 nennt keine Fall-Nummern — 892/893 sind
  Koordinator-Vergabe der Emission, keine Plan-Behauptung. Die Link-Teilung (F-1) liegt außer-
  halb der §3-Sicht: der Test hielt die Bruch-Form als benannte Grenze am Träger fest, der
  Trägerkopf nennt nur „ein Token wie ein Pfad" — die Link-Konsequenz stand an keiner Quelle.
- **Steering-Loop-Eintrag:** Träger-Regel geschärft: Die Lesung der Ausgangs-Listenpunkte liest
  den ganzen Punkt (Mark-Zeile samt eingerückter Folgezeilen, Ende an der nicht-eingerückten
  oder leeren Zeile), und erzeugte Stub-Zeilen halten die Grenze über die Fortsetzungs-Form
  (Leit-Prefix + Einrückung, Bruch am letzten Leerzeichen vor der Grenze, Messung in Runen) —
  liegt in `internal/archive/stub.go`. Der Träger trägt den Anker
  `seit slice-stub-umbruch-kennungen-und-zeilenlaenge`.
- **Runen-gegen-Bytes (F-2) — Ausgang als Register-Eintrag statt kuratiertem Fall:** Die
  Bindung der Runen-Messung trägt über die zwei am echten Emit-Pfad gebundenen Wächter
  (`add77a9d`, Byte-Mutante ließ genau diese zwei Wächter fallen); ein kuratierter Fall würde
  dasselbe Messmaß an denselben zwei Wächtern spiegeln und seine Köpfe an deren strukturelles
  Mitfärben binden. Die offene Klasse ist die Periodizität — kein periodischer Sensor fährt
  die Byte-Mutation —; sie zählt im Register, nicht als Fall.
- **Beobachtungs-Register (`../observations/`):** `BEO-ALL/runen-grenze-ohne-kuratieren-
  mutations-fall/` neu angelegt, Beleg `evidence/slice-stub-umbruch-kennungen-und-
  zeilenlaenge.md` — Zähler steht damit bei 1x. Die im §8 gesichteten Bestands-Einträge
  bekommen keine Belege von diesem Slice (keine Treffer); die einzige neue Beobachtung ist
  die Runen-Kante oben.
- **Folge-Slices:** `slice-stub-linktoken-ueber-der-grenze` (Umbruch teilt kein Link-Token
  über der Grenze) — ist eine Datei in `open/`.
- **Risiken aus §6:** jedes trägt in §6 seinen Ausgang (eingetreten 1x → Folge-Slice;
  entfallen 2x, je Begründung am Ort).
- **Drei Paarungen:** Anker — `liegt in` am Träger, Paarung deckt; Folge-Slice — Kennung in
  `open/`, dessen §1 nimmt die Sendung an; Register — neuer Eintrag mit Beleg von diesem
  Slice.

## 8. Sub-Area-Prüfungen und Modus-Begründung

**Vorgelagert — Sub-Area-Wahl prüfen:** die berührte Sub-Area — *Archivierungs-Träger*
(`internal/archive`) — erfüllt die Schwelle ≥ 2 (eigene Datei-Basis, eigene Konventionen-
Schnitt in [MR-072](../../../../harness/conventions/done/MR-072-review-report-bekommt-beim-archivieren-einen-stub.md)-Gruppe,
Form-Kanten als Wächter am Bestand).

**Vorgelagert — offene Beobachtungen sichten:** Register `../observations/` durchgegangen —
kein Eintrag trifft die Sub-Area (BEO-ALL trägt `amend-committet-fremde-…`, nicht
Archivierung). **Keine Treffer** — notiert.

**Modus-Begründungsblock:** alle berührten Sub-Areas GF — der Träger ist Doc-führend und
phasenreif (Phase 4–5): Konventionen-Dichte hoch (Trägerkopf trägt die GRENZE am Ort,
[MR-072](../../../../harness/conventions/done/MR-072-review-report-bekommt-beim-archivieren-einen-stub.md)
am Gegenstand), Evidenz-Risiko niedrig — der Code-Bestand ist die Quelle, das Defekt-Bild ist
dieses Slice selbst.

---

*Pfadangaben der Bezüge und Link-Ziele lösen vier Ebenen über `docs/plan/planning/open/` auf
(`../../../../` für `spec/` und `harness/`, zwei Ebenen für `docs/plan/adr/`) und lösen vom
Ruheort `done/` in derselben Tiefe auf — kein Nachzugs-Commit nach dem `git mv` nötig.*
