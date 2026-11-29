# Review-Report: slice-mutate-cases-leakt-nicht-am-teillauf — 2026-11-29

**Review-Art:** Code — geprüft gegen den Slice-Plan und die im Bezug genannten ADRs/Konventionen (Modul 10 §Drei Review-Arten).

**Gegenstand:** Diff-Range `8042cfa6..8ffcae2a` — vier Züge: LP1 `cf64d5ce` (Suite-Einstieg in `test/mutate-driver.bats`), LP2 `d14d2f88` (Fall 825 + Wächter-Teillauf), Vertrags-Zug `25640d43`, Lesart-Nachzug `8ffcae2a`.

**Skill:** `.harness/skills/reviewer.md` @ 2.3.0 ·
**Modell:** Claude (glm-5.3-flash) · **Datum:** 2026-11-29

**Eingangs-Kontext** (die Verträge, gegen die geprüft wurde):

- `docs/plan/planning/in-progress/slice-mutate-cases-leakt-nicht-am-teillauf.md` (Slice-Plan, DoD-LP1–LP3)
- [ADR-0114](../../docs/plan/adr/0114-mutations-gruen-vorlauf-je-driftfaecher.md) (Festlegung 2: env-Auszug an jedem inneren make-Zug; Festlegung 6: Konsum-Skizze), [ADR-0107](../../docs/plan/adr/0107-die-mutations-record-granularitaet-ist-je-fall.md), [ADR-0103](../../docs/plan/adr/0103-mutations-records-nach-harness-stamp-mutate-und-die-hash-ausnahme.md), [ADR-0116](../../docs/plan/adr/0116-mutations-rot-stempel-je-fall.md) (nur als Naht-Sichtung)
- `MR-071` · `MR-090` · `MR-059` ([harness/conventions.md](../../harness/conventions.md))
- `LH-QA-01` ([spec/lastenheft.md](../../spec/lastenheft.md))
- `AGENTS.md` §3 (Hard Rules)

---

## Findings

| ID | Kategorie | Befund | Quelle | Pfad | Verifizierbar | Klasse |
|---|---|---|---|---|---|---|
| F-1 | LOW | Mehrteilige Zusage ohne Mutations-Deckung je Teil: die neue Vertrags-Fassung zusagt „Vorlauf- **und** Fall-Sensor-Zug laufen ohne eine treiber-eigene Lauf-Variable" und nennt den Fall 825 als Träger; der Fall bindet nur die **Vorlauf**-Hälfte — der Wächter bleibt grün, wenn allein der Auszug am Fall-Sensor-Zug entzogen wird (Bruchprobe an Kopie: 841-Einzel-Entzug → `ok 1`, 1219-Einzel-Entzug → `not ok`, Bestand → `ok`). Eine berechtigte Änderung an der Sensor-Zug-Zeile fiele ohne jedes rot. | [ADR-0114](../../docs/plan/adr/0114-mutations-gruen-vorlauf-je-driftfaecher.md) Festlegung 2 · MR-071 | `harness/sensors/mutate.md:141` · „Vorlauf- und Fall-Sensor-Zug" | nein — kein Gate fängt das; Träger ist dieser Review (`make mutate` über Fall 825 bleibt grün bei Einzel-Entzug an der zweiten Hälfte) | Teil-Grenze einer Mehrteil-Zusage ohne eigenen bindenden Fall (Fall-Sensor-Zug-Auszug) |
| F-2 | LOW | Fall-Nummer doppelt vergeben: der neue Fall trägt Nummer 825, die im Bestand am Range-Basis-Stand bereits an `825-archive-welle-go-umzug-stub-form-verdrahtung.sh` vergeben ist; die reine Nummern-Form `825` ist damit mehrdeutig (Resolver `mutate.sh:1026` bricht dort fail-closed ab — keine stille Grün, aber die Nummern-Form ist für beide Fälle fortan unbrauchbar). Die Nummern-Vergabe „nach dem Bestand" (ADR-0114 Festlegung 6 (b)) wurde umgangen. | ADR-0114 Festlegung 6 (b) · MR-059 | `test/mutations/825-teillauf-selektor-erreicht-den-inneren-make-zug-nicht.sh` · d14d2f88 | ja — Stamp-Records-Resolver: eine Kennung `825` bricht mehrdeutig; `git ls-tree 8042cfa6 test/mutations/` nennt beide | Fall-Nummer doppelt vergeben (Nummern-Form mehrdeutig, Resolver fail-closed) |
| F-3 | INFO | ADR-0114 Festlegung 2 trägt diesen Slice als „gegenstandslos" und Festlegung 6 (c) seinen Ausgang als `Gegenstand: entfallen:`; der Slice liefert stattdessen LP1–LP3 in den vier Zügen der Range (die Fächer-Ablösung aus Festlegung 1 liegt noch nicht vor — dementsprechend lebt die Befund-Klasse B-1 am Teillauf fort). Die Naht ist an der Slice-Closure aufzulösen: die `Gegenstand:`-Zeile in §7 ist Planner-Arbeit (`AGENTS.md` §3.10) und darf nicht still von der immutable ADR-Setzung abweichen. | [ADR-0114](../../docs/plan/adr/0114-mutations-gruen-vorlauf-je-driftfaecher.md) Festlegung 2/6 | `docs/plan/planning/in-progress/slice-mutate-cases-leakt-nicht-am-teillauf.md` §7 · ADR-0114 Festlegung 6 (c) | nein — kein Gate liest die Plan-vs-ADR-Naht | ADR-Festlegung trägt den Slice-Ausgang abweichend von der gelieferten Fassung |

## Negativbefunde

| Bereich | Ergebnis |
|---|---|
| LP1 je Form (Suite-Einstieg `test/mutate-driver.bats:26`, je Wrapper-Fälle je Richtung) | geprüft, ohne Befund — beide Richtungen an Kopie gefahren: `MUTATE_CASES='810-stamp-records-konsum-bricht-mit-meldung' bats -f 'greift: ein Pfad, der Praefix'` → `ok 1` über dem Bestand; dieselbe Zeile mit entzogener `unset`-Zeile → `not ok 1` („nennt einen unbekannten Fall"). Der Commit-Message-Rot-Beleg (78/81) gilt je Richtung; dass die `unset`-Zeile **keinen Wächter im Bestand** trägt, ist am selben Ort benannt (Sensor-Text „Grenze: … der Treiber-Zug misst das nicht"; LP1-Kommentar „hält der Fall über dem env-Auszug …, nicht diese Zeile") — die ehrliche Lücken-Form, kein Befund |
| LP2 je MR-071 (sed-Anker gegen Quell-Bestand) | geprüft, ohne Befund — der sed des Falls 825 an Kopie von `harness/tools/mutate.sh` trifft genau die zwei `env -u MUTATE_*`-Züge (Zeile 841 und 1219), keine dritte Zeile, Rest-Bestand unverändert |
| LP2 je `# expect:`/`# files:`/`# verify:`-Köpfe und MR-090 | geprüft, ohne Befund — `# expect:` nennt den `@test`-Namen wörtlich, `# files:` löst auf genau eine Datei, Fall-Datei ausführbar (100755), Greift-Mode-Zug läuft in `make gates` |
| LP2 je Wächter-Substanz (REALEM make, reale Quelle je §3.6) | geprüft, ohne Befund — das Fixture kopiert den echten `harness/tools/mutate.sh`-Stand zur Laufzeit („der Zug misst also den Stand der realen Quelle"), `test-bats`-Ziel ist reales `make` mit einer Leack-Probe in drei Zügen, kein Stub; der Wächter-Test selbst fuhr an Kopie grün (`ok 1`) |
| Vertrags-Zug (`25640d43`) und Lesart-Nachzug (`8ffcae2a`) je `AGENTS.md` §3.7 | geprüft, ohne Befund — Indikativ über den Zustand, Träger und Grenze am selben Ort benannt; die Berichtigung löst die Genitiv-Konstruktion („den Wrapper-Fällen … trägt" → „die Wrapper-Fälle … trägt"), kein Drift des Inhalts |
| `AGENTS.md` §3.8 je Commit-Zuschnitt je Zug | geprüft, ohne Befund — die vier Züge berühren je Implementation-Artefakte; Hard Rules und Adaptions-Block unberührt |
| ADR-0116-Naht je leakt-Zügen (keine Stamp-Zeilen) | geprüft, ohne Befund — keine der vier Messages benennt einen Stamp-Konsum-Zug; die Stempel-Mechanik wird nicht berührt |
| `make mutate-greift`-Anlage des Falls (Anker in Gates) | geprüft, ohne Befund — der Fall ändert seine Zieldatei messbar, der Greift-Modus meldet kein „hat nicht gegriffen" |

## Summary

| Kategorie | Anzahl |
|---|---|
| HIGH | 0 |
| MEDIUM | 0 |
| LOW | 2 |
| INFO | 1 |

**Finding-Klassen dieses Laufs:** Teil-Grenze einer Mehrteil-Zusage ohne eigenen bindenden Fall (Fall-Sensor-Zug-Auszug) · Fall-Nummer doppelt vergeben (Nummern-Form mehrdeutig, Resolver fail-closed) · ADR-Festlegung trägt den Slice-Ausgang abweichend von der gelieferten Fassung

## Verdikt

**Merge-blockierend:** nein — kein HIGH, kein MEDIUM. Die zwei LOW tragen ihre Konsequenzen in der Nachlesung: F-1 verlangt einen eigenen bindenden Fall oder eine Zusage-Verknappung je Teil (die Sensor-Zug-Hälfte der env-Auszug-Zusage), F-2 eine Umnummerierung auf eine freie Nummer des Bestands. F-3 ist Übergabe an den Planner für die Closure.

## Bruchproben (an Kopien unter `/tmp`, kein Rest im Baum)

- `sed -i -E 's/env( -u MUTATE_[A-Z_]+)+ make/make/'` (exakt Fall 825) auf Kopie von `harness/tools/mutate.sh` → genau zwei Diffs (Zeile ~841, ~1219).
- LP1 je Richtung: Kopie mit `test/mutate-driver.bats` + `harness/tools/mutate.sh`; `(a)` Bestand + `MUTATE_CASES` gesetzt → `ok 1`; `(b)` `unset`-Zeile entzogen → `not ok 1`.
- Fall-825-Wächter je Teil: `(a)` Bestand → `ok 1`; `(b)` Auszug nur am Fall-Sensor-Zug entzogen → `ok 1` (F-1-Beleg); `(c)` Auszug nur am Vorlauf-Zug entzogen → `not ok` (bindende Hälfte).
- Alle Kopien gelöscht; der Repo-Baum trägt nur diesen Report.
