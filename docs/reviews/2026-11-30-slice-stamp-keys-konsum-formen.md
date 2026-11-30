# Review-Report: slice-stamp-keys-konsum-formen — 2026-11-30

**Review-Art:** Code — gegen Plan + Konventionen (Modul 10 §Drei Review-Arten).

**Gegenstand:** slice-stamp-keys-konsum-formen · Range `1c344e52..272245ba` ·
Tip `272245ba` im Arbeitsbaum `/Development/ai-harness-init-konsumfix`
(Zweig `slice-stamp-keys-konsum-formen`): Nachzug `43091a11` (Lesung + drei
Fall-Anlagen + drei Wachen + Lead-in-Räumung), je-Check-Keys `980aa436`,
Plan-Nachzug `4cb3a7fa` (retroaktiv, Ehrlichkeits-Block im Kopf),
docs-Key `272245ba`.

**Skill:** `.harness/skills/reviewer.md` @ 2.3.0 · <!-- d-check:ignore (Adopter-spezifischer Skill-Pfad, existiert im Ziel-Repo ggf. nicht) -->
**Modell:** GLM (glm-5.3-flash, Claude Agent SDK) · **Datum:** 2026-11-30

> **Zitier-Form** *(dieser Block bleibt stehen — er ist Norm, kein
> Ausfüll-Hinweis).* Dieser Report friert ein; was er zitiert, bewegt sich
> weiter. Deshalb: **Kennung, nicht Adresse** — `slice-<Kennung>` statt
> Lifecycle-Pfad, `make <target>` statt Link auf die Sensor-Datei, eine
> Baseline-Stelle als **Tag + Pfad in Inline-Code**.

**Eingangs-Kontext** (die Verträge, gegen die geprüft wurde):

- der Slice-Plan (retroaktiv, im Arbeitsbaum)
- [`ADR-0116`](../../docs/plan/adr/0116-mutations-rot-stempel-je-fall.md)
  Festlegungen 3 und 4 ·
  [`ADR-0111`](../../docs/plan/adr/0111-ci-stempel-eingecheckt-committed-je-check-keys.md) ·
  [`MR-071`](../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md) ·
  [`MR-090`](../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit) ·
  [`MR-017`](../../harness/conventions/MR-017-default-regel-fuer-emittierte-pruefbereiche-fail-closed.md)
- `LH-QA-01` (keine halluzinierten Gates)
- `AGENTS.md` (Hard Rules) — §3.6 (Zusage/rot gesehen), §3.7 (Kommentar-Klassen)
- Baseline `v7.0.0` · `regelwerk/modul-05-planning-harness.md` §Ziel-Form:
  Sub-Area-Modus-Begründung; `regelwerk/modul-10-review-harness.md`

---

## Findings

| ID | Kategorie | Befund | Quelle | Pfad | Verifizierbar | Klasse |
|---|---|---|---|---|---|---|
| F-1 | MEDIUM | Plan §8 liest den Eintrag `BEO-ALL/rot-stempel-zug-haelt-keinen-eigenen-waechter` mit „**1×**", der **gemergte** Stand trägt **2 Belege** (`evidence/slice-mutate-rot-stempel-v1.md`, `evidence/slice-stamp-keys-parser-nachzug.md`; letzterer kam mit der Closure des Vorgänger-Nachzugs `fc96f0c0`, die „auf 2 Belege fortgeschrieben", und `fc96f0c0` ist Vorgänger des Plan-Commits `4cb3a7fa`). Dieselbe Zähl-Basis wie die „21×"-Lesung des zweiten Eintrags (21 evidence-Dateien) — die „1×"-Zeile steht dazu im Widerspruch, und die plan-eigene Regel „ein zweiter Treffer über Konsum-Lesung wäre eine Lücke und brauchte einen eigenen Folge-Slice" ist am 2er-Stand bereits erreicht; die §8-Konsequenz (kein Folge-Slice) kann auf der falschen Zahl stehen. | `v7.0.0` · `regelwerk/modul-05-planning-harness.md` §Zwei Schritte vor der Modus-Begründung („Gelesen wird der **gemergte** Stand") | `docs/plan/planning/in-progress/slice-stamp-keys-konsum-formen.md` §8 · „1×; die Lesungs-Grenze dieses Slices …" | ja — Belegzahl je Register-Konvention (evidence-Zaehlung); ein Sensor liest die Zählung nicht, Träger sind Review (dieser) und die Closure-Lektüre | Plan-Sichtung liest Register-Stand ungemergt |
| F-2 | LOW | Die Grenz-Zusage „der zweispacige Rest bricht laut" (Plan §1/§6, Sensor §stamp-keys-Konsum) ist eine mehrteilige Regel-Zusage — die laut-Hälfte ist im Bestand **ungebundener Form**: die einzige laut-Wache (`test/mutate-keys.bats`, „fehlendes, leeres oder unlesbares Result-File …", Zeile 274-277) fährt die Unbekannt-Zeile nur **ohne Einrückung**; keine Wache fährt eine eingerückte Unbekannt-Zeile, und eine Verbreiterung eines Skip-Musters (etwa `re_zeit_vorlauf` auf `^  `) bliebe über der 32er-Suite grün. Das heutige Verhalten hält laut (Probe gefahren), gebunden ist es nicht. | `AGENTS.md` §3.6 (§Mehrteilige Regel-Zusage …) | `test/mutate-keys.bats:274` · `printf 'eine Zeile von keiner bekannten Form\n'` | ja — erste Zeile des Waches als eingerückte Unbekannt-Zeile; Träger bleibt der Fall-Anlagen-Zug | Mehrteilige Grenze ohne eingerückten Gegenfall |
| F-3 | LOW | `re_zeit_vorlauf` (`^  [0-9]+[[:space:]]`) liest breiter als sein Benennt: der Sensor-Text nennt „die tab-getrennte Gruen-Vorlauf-Bilanz", der Muster greift je eingerückte Ziffern-Zeile beliebigen Fortgangs (`  <zahl> <beliebig>` — Tab/kein Tab, drei Felder/nicht) und skippt sie still. Eine künftige eingerückte Ziffern-Meldung anderweitiger Herkunft liefe still statt laut — die fail-closed-Grenze des zweispacigen Rests ist an dieser Klasse ausgenommen, ohne dass der Sensor-Text die Breite benennt. | Maintainability (latente Wartungsfalle) | `harness/tools/mutate.sh:1468` · `local re_zeit_vorlauf='^  [0-9]+[[:space:]]'` | ja — Formen-Probe (eingerückte Ziffern-Zeile ohne tab-Form: still); Träger bleibt der Fall-Anlagen-Zug | Skip-Muster breiter als der benannte Vorgang |
| F-4 | INFO | Retroaktive Plan-Anlage — die State-Machine-Verletzung (Implementation vor Plan-Datei, Anspruch nachgetragen, kein `next→in-progress`-`git mv`) ist im Kopf des Plans benannt statt durch einen stillen Umbuchungs-Zug kaschiert; der Plan selbst markiert sie für den Lerneintrag §5 als zweiten Zug dieser Klasse (nach dem Vorgänger-Nachzug). Prozess-Verstoß dokumentiert, Lerneintrag steht aus (§7 leer je Vorlage). | `v7.0.0` · `regelwerk/modul-05-planning-harness.md` §Lifecycle als State Machine | `docs/plan/planning/in-progress/slice-stamp-keys-konsum-formen.md` Kopf-Nachtrag | nein — Prozess, kein Gate-Gegenstand | Plan steht der Implementation nach |

## Negativbefunde

| Bereich | Ergebnis |
|---|---|
| LP1: die drei zweispacigen Formen-Klassen gegen reale printf-Fassungen | geprüft, ohne Befund — je Form ein realer Zug: Sensor-Zeile (`  %-12s n=%-4d summe=%9.1f …`), je Fall (`  %8.2f s  %-42s %s`, auch rechtsbündig 1234.56 s), Vorlauf-Bilanz (`'%s\t%s\t%s'`-Zeile + `sed 's/^/  /'`) — alle drei Muster je MATCH |
| LP2: je Anlage der Teillauf-Rot-Zug (880/881/882, je frische Kopie unter dem Scratchpad) | geprüft, ohne Befund — je Anlage 31 ok / 1 not ok; rot ist **nur** der benannte Wache (Zeit-Tabelle · Betroffen · Vorabzug), kein Mitfärben |
| Suite frisch | geprüft, ohne Befund — `bats test/mutate-keys.bats` 32/32 ok (Implementer-Bericht 32/32 bestätigt) |
| MR-071 je neue Anlage | geprüft, ohne Befund — je sed-Anker (`re_zeit`-OR-Kette, `re_betroffen`-Zweig, `re_vorabzug`-Zweig) genau einmal im Quell-Bestand; Fall-Bestand 868 stimmt (`ls test/mutations/*.sh \| wc -l` → 868) |
| Die benannte Grenze: zweispaciger Rest bricht laut | geprüft, ohne Befund am Verhalten — Probe: eingerückte Unbekannt-Zeile `  Irgendwelche zweispacige Worte …` → `stamp-keys: ABBRUCH — unlesbare Result-File-Zeile`, Exit 1 (gebunden ist sie nicht — F-2) |
| LOW-Form (Naht): hängende Lead-in-Marken im Sensor | geprüft, ohne Befund — `**Der Lauf.**` trägt seit Zeile 455 den wahren Absatz (Push/KLASSE); grep je `^\*\*Der`- und `**…**`-Standalone-Marken: kein zweiter hängender Lead-in; die verbleibende Standalone-`**Grenze:**` (Zeile 409) trägt ihre Bullet-Liste |
| Plan-Form (§1-§8 je Vorlage) | geprüft, ohne Befund — Ausschlüsse vier Klassen je Begründung, §4 Rückführungen vorab benannt, §6 je Risiko Ausgang vorab, §7 leer je Vorlage, DoD auf Beleg-Form (Commits, Zahlen, Stempel) statt deskriptiv |
| F-5-artige `mutate-auswahl`-leere-Reihe | geprüft, ohne Befund — gelesen, nicht als Grün gelesen: Plan §6.2 benannt, `faelle` über Claim `4cb3a7fa..` → leer, Exit 0 gemessen; die drei Anlagen liegen dem Claim voraus und sind der Range unsichtbar (Grenze steht, Ausgang bei Closure offen) |
| Naht-Frage: geteilte Konsum-Lesung | geprüft, ohne Befund — der `--stamp-keys`-Leser der Result-File-Zeilen steht einmal (`mutate.sh`, Stamp-Keys-Zweig); `mutate-keys.sh` `konsum` liest die geschriebenen Stempel, keine zweite Lesungs-Implementierung; der parallele stamp-skip-Zweig trägt die Anlagen 885-889 noch nicht (nur Claim + `slice-mv`-Züge), kein Zuschnitt-Konflikt |
| Union-Wechsel-Züge | geprüft, ohne Befund — die zweispacigen Muster greifen je realem Zug je Form (siehe LP1); die OR-Verankerung an `^` hält die Spalten-0-Urteile von der Skip-Form getrennt |
| Sensoren am Lauf | `make comment-claims` → 114 Datei(en), 0 Befund(e) · `make shell-lint` → OK, 68 test/*.bats · `make docs-check-host` → 3230 Datei(en), 0 Befund(e) |
| je-Check-Keys | geprüft, ohne Befund am Ablageort — fünf Keys committet (`980aa436`), docs-Key-Nachzug (`272245ba`); die Key-Werte gegen den Endlauf prüft der Verifier |

## Summary

| Kategorie | Anzahl |
|---|---|
| HIGH | 0 |
| MEDIUM | 1 |
| LOW | 2 |
| INFO | 1 |

**Finding-Klassen dieses Laufs:** Plan-Sichtung liest Register-Stand ungemergt · Mehrteilige Grenze ohne eingerückten Gegenfall · Skip-Muster breiter als der benannte Vorgang · Plan steht der Implementation nach

## Verdikt

**Merge-blockierend:** ja — F-1 (MEDIUM) klärt sich vor Merge als Plan-Korrektur
(„1×" → „2×" je gemergtem Stand; die §8-Konsequenz gegen die korrigierte Zahl
neu lesen; kein Code-Zug liegt dahinter); F-2/F-3 sind nice-to-fix, F-4 geht in
den Lerneintrag der Closure. Der Code-Teil des Diffs (Lesung, Anlagen, Wachen,
Doku) trägt je Form ihre Wache und je Wache ihren Rot-Zug — je Anlage frisch
gefahren, kein Mitfärben, kein stiller Durchgriff; er ist nicht blockierend.

**Retrospektive Schwächen, doppelt festgehalten** (Plan steht der
Implementation nach): §3 ist als Tabelle über den vorgewiesenen Bestand
geschrieben und der Kopf benennt es — geprüft, ohne Zusatz-Befund. Was der
retrospektive Text schwaecher macht, steht als F-1 (die Register-Lektüre
behauptet eine Zahl, aber der gemergte Stand widerspricht) und F-4 (der
Prozess-Verstoß ist benannt, aber erst der ausstehende Lerneintrag §7 trägt
ihn — fehlt er, wäre das hier nachzutragen).

**Übergabe:** Findings an den Implementer → Plan-Korrektur (F-1) und
Fall-Anlagen-Zuege (F-2, F-3); die Finding-Klassen gehen zusätzlich in die
Slice-Closure §7 und von dort in den Zähler. Dieser Report ist Lauf-Beleg;
DoD-/Spec-Konformität prüft der Verifier separat.
