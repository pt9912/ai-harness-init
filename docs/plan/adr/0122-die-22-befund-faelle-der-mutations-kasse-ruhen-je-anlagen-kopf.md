# ADR-0122: Die 22 Befund-Fälle der Mutations-Kasse ruhen je Anlagen-Kopf `# carveout: ausnahme22` — gelesen je beiden Betriebsarten, bis je Fall-Klasse ihre Ursachen-Heilung trägt

**Status:** Proposed

**Datum:** 2026-12-01

**Autor:** Architect (ai-harness-init-Team, pt9912)

**Carveout (Modul 7, je Auftraggeber-Beschluss vom 2026-12-01 — „die 22 bitte jetzt
abschalten"):** eine **befristete Ausnahme** je Fall-Tabelle unten — keine Senkung. Die
Schwelle bleibt ([`AGENTS.md`](../../../AGENTS.md) §3.5): der Fall-Bestand, der Treiber,
der Konsum des je-Fall-Rot-Stempels je je-Check-Key
([ADR-0116 Festlegung 4](0116-mutations-rot-stempel-je-fall.md)) und der ausdrückliche
Fall-Ziellauf bleiben unverändert; die Ausnahme lebt allein als Kopf-Zeile je Fall-Anlage
und verkleinert die Fall-Ordnung je Kopf-Lesung — laut, benannt, mit Trigger und
Folge-Slice-Adresse. Nach
[`AGENTS.md`](../../../AGENTS.md) §3.6 gilt der rot-Beleg je Fall unverändert weiter über
die Anlagen: die ausgeschlossenen Fälle sind nicht entzaubert, sie ruhen — je Fall trägt
`test/mutations/<fall>.sh` seinen Befund je Fall-Log der Kasse (Anlauf 7) als zweiter
Beleg am Bestand, und der ausdrückliche Ziellauf (Festlegung 2) misst ihn.

**Bezug:**
[`LH-QA-02`](../../../spec/lastenheft.md#lh-qa-02--reproduzierbarkeit)
(die je-Fall-Attribution am echten Treiber bleibt der Wächter — der Carveout entzieht
jeden Fall der Messung, die seine Klasse trägt, und die Wiederaufnahme ist
Trigger-förmig),
[ADR-0116](0116-mutations-rot-stempel-je-fall.md)
(Festlegung 2 — der Stempel trägt nur, was ein Lauf trug: ein Stempel über einer nicht
gelieferten Ursache wäre Lüge am Form-Satz; Festlegung 3 — der Befund entzieht je Stempel,
die nächste Kasse fährt den Fall wieder: genau der Kreis, den dieser Carveout bricht;
Festlegung 4 — der Nacht-Vollsweep konsultiert die je-Fall-Keys),
[ADR-0121](0121-der-voll-vorlauf-der-full-smoke-stufe-faehrt-je-fall.md)
(der je-Fall-Voll-Vorlauf der `full-smoke`-Stufe, Treiber-Befund-Form — der Preis je
Fall, den die e2e-Klasse je Nacht trägt),
[ADR-0107](0107-die-mutations-record-granularitaet-ist-je-fall.md)
(Record-Granularität je Fall, `befund`-Form),
[`MR-017`](../../../harness/conventions.md#mr-017--default-regel-für-emittierte-prüfbereiche-fail-closed)
(das Verkleinern eines Prüfbereichs trägt eine benannte Ausnahme und bricht fail-closed
an unbekannter Form — die Kopf-Form ist ihr Träger je Anlage),
[`MR-071`](../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand)/[`MR-090`](../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit)
(Anlagen-Form, Anker am Commit — der Kopf reiht sich in den bestehenden Kopf-Satz),
[`harness/sensors/mutate.md`](../../../harness/sensors/mutate.md) §CI-Branch
(Konsum- und Shard-Form der Fall-Zuteilung),
[`harness/tools/mutate.sh`](../../../harness/tools/mutate.sh)
(Fall-Selektion — je Betriebsart der gelesene Weg),
Beobachtungs-Register
[`BEO-ALL/full-smoke-fall-erstlauf-befund-ohne-ursache`](../planning/observations/BEO-ALL/full-smoke-fall-erstlauf-befund-ohne-ursache/observation.md)
(Zähler 2×, zwei Belege — der weiter-offene Ausgang dieser Klassen),
[`AGENTS.md`](../../../AGENTS.md) §3.5, §3.6, Baseline-Regelwerk `modul-07-carveouts.md`
(Werkzeug-Wahl und Carveout-Form)

**Schärft:** — Prozess-ADR ohne Spec-Stratum, dieselbe Lesart wie
[ADR-0121](0121-der-voll-vorlauf-der-full-smoke-stufe-faehrt-je-fall.md): der
Mutations-Treiber trägt keinen Gate-Vertrag
([`harness/sensors/mutate.md`](../../../harness/sensors/mutate.md); kein Gate); die
Ordnungskante `record-gates: <checks>` bleibt unberührt. Keine Gate-Schwelle senkt sich —
die Fall-Zuteilung verkleinert sich um zweiundzwanzig benannte Anlagen je Kopf-Lesung,
[§3.5](../../../AGENTS.md) liest das als Carveout (Ausnahme mit Trigger und Folge-Slice),
nicht als Senkung; kein Eintrag im Adaptions-Block folgt daraus
([`MR-000`](../../../harness/conventions.md#mr-000--baseline-aussage) — die Baseline
kennt keinen Mutations-Treiber).

---

## Kontext

Die Kasse las je Anlauf 7 je Fall einen Befund, statt ein Fall-Urteil über die Mutation zu
tragen: **22 Fälle je `BEFUND`** (Fall-Log der Kasse, Prüfgegenstand
`0d2380c40615344b9ef76860c1036d1124a6b7987d92b3a15d507041fb53f03c`, 22 Zeilen
`mutate: BEFUND …` — Lauf-Beleg, kein Rang; ein identischer zweiter Beleg liegt je
Anlage am Bestand, [`MR-090`](../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit)-Anker).
Zwei Klassen tragen die Befunde — dieselben zwei, die der Beobachtungs-Eintrag
[`BEO-ALL/full-smoke-fall-erstlauf-befund-ohne-ursache`](../planning/observations/BEO-ALL/full-smoke-fall-erstlauf-befund-ohne-ursache/observation.md)
seit zwei Belegen führt:

- **narrow-Klasse** — der Wächter-Zug (`test-bats-Narrow`) fällt in der Kopie **schon vor
  der Mutation** (der benannte Satz wäre der Mutation nicht zuzurechnen) oder bleibt
  grün ohne Zähne — je Erstlauf-Kante unter Runner/Host-Last.
- **e2e-Klasse** — der Ziel-Zug (`verify: full-smoke`) fällt **rot aus falschem Grund**
  (der benannte `# expect:`-Satz fiel nicht — Kotlin/Vorlauf-Kontext) oder bleibt grün
  ohne Zähne — je Runner-Last.

Der Treiber liest je Befund den Stempel-Entzug
([ADR-0116](0116-mutations-rot-stempel-je-fall.md) Festlegung 3) — **und genau das schließt
den Kreis zur Dauerlast**: entzogener Stempel → nächste Nacht fährt der Fall wieder →
nächster Befund je gleicher Klasse. Kein Lauf dieser zwei Klassen schritt fort; die
Konsum-Mechanik ([ADR-0116](0116-mutations-rot-stempel-je-fall.md) Festlegung 4) misst
ihren Preis je Nacht zu, statt ihn zu tragen. Der Auftraggeber beschloss darum je
2026-12-01, die 22 aus der Kasse zu nehmen — als **Ausnahme je Anlagen-Kopf**, nicht als
Stempel-Setzung (die wäre je
[ADR-0116](0116-mutations-rot-stempel-je-fall.md) Festlegung 2 eine Behauptung über eine
nicht gelieferte Messung) und nicht als Bestands-Abbau.

## Entscheidung

Wir wählen: **Die 22 Fall-Anlagen tragen je eine Kopf-Zeile `# carveout: ausnahme22`; je
beide Selektions-Wege — die Fall-Ordnung des Nacht-Vollsweeps und die Fall-Selektion des
lokalen Treibers — schließen je Kopf-Fall aus, mit Anzahl und Fall-Namen je Lauf-Meldung.**
Vier Festlegungen:

**1. Träger ist der Anlagen-Kopf, gelesen je beiden Betriebsarten.** Die Ausnahme gilt je
Nacht-Vollsweep (`mutate.yml`, Kasse nach
[ADR-0116](0116-mutations-rot-stempel-je-fall.md) Festlegung 4) **und** je lokalem
`make mutate`-Lauf desselben Bestands — beide Betriebsarten lesen denselben Träger. Nicht
eine Workflow-Liste, kein treiber-interner Code-Zweig trägt sie: die Kopf-Zeile
`# carveout: ausnahme22` je `test/mutations/<fall>.sh` ist die Deklaration, und beide Wege
lesen sie — die Fall-Ordnung der Shards (`mutate-auswahl.sh`, `SLICE=--alle`) und der
Default-Satz der Fall-Selektion (`mutate.sh`). Jede Lesung meldet je Lauf die Anzahl und
die Fall-Namen der Ausgeschlossenen — **niemals still**; eine Kopf-Form, die nicht die
deklarierte ist, bricht fail-closed
([`MR-017`](../../../harness/conventions.md#mr-017--default-regel-für-emittierte-prüfbereiche-fail-closed))
statt überlesen zu werden. Die Treiber-Integrität bleibt: der Befund-Satz, der
Stempel-Konsum und die Formen des Bestands tragen unverändert.
[ADR-0116](0116-mutations-rot-stempel-je-fall.md) Festlegungen 2 und 4 bleiben unberührt.

**2. Das ausdrückliche Nennen gewinnt über den Kopf — der Mess-Weg bleibt offen.** Ein
Lauf mit ausdrücklich genanntem Fall (`MUTATE_CASES=<fall>`, je Ziellauf je Fall) fährt
ihn ungeachtet des Kopfes: der Kopf schließt aus der **Ordnung** aus, verwehrt dem
genannten Fall seinen Lauf nicht. Darüber bleibt der Fall messbar — der mutierte Zustand
wird gegen den `# expect:`-Satz je Ziellauf gefahren, der Fall-Log-Befund bleibt am
Bestand, und die Heilungs-Kasse (Festlegung 4) ermittelt je Fall ihre Ursache am
ausdrücklichen Namen. Die Schwelle bleibt damit in voller Lesbarkeit
([`AGENTS.md`](../../../AGENTS.md) §3.6): ausgeschaltet ist der *unbeaufsichtigte*
Nacht- und Default-Lauf der 22, nicht die Messung der 22.

**3. Die Grenze der Ausnahme — was unberührt bleibt.** Der Fall-Bestand und die
Fall-Anlagen ([`MR-071`](../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand)/[`MR-090`](../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit))
bleiben; ihr Kopf-Satz (`# files:` / `# expect:` / `# verify:`) bleibt; der Konsum je
je-Fall-Rot-Stempel je je-Check-Key
([ADR-0116](0116-mutations-rot-stempel-je-fall.md) Festlegung 4) bleibt; die
Befund-Form (Treiber liest je Befund als benannten Treiber-Befund —
[ADR-0121](0121-der-voll-vorlauf-der-full-smoke-stufe-faehrt-je-fall.md) Festlegung 2)
bleibt für alle nicht-ausgeschlossenen Fälle. Die Ausnahme ist eine Subtraktion von der
Fall-Zuteilung je Kopf-Lesung — sie erzeugt keine zweite Fall-Menge im Treiber-Code und
ändert keine Schwelle.

**4. Der Trigger — die Auflösung ist je Fall-Klasse, nicht je Kalender.** Der Carveout
endet je Fall der Klasse, wenn die Klasse ihre **Ursachen-Heilung** trägt: Adresse ist
`slice-narrow-erstlauf-waechter-zug-und-e2e-ziel-zug-klassen-heilung` (geschnitten aber
**noch nicht** — der Carveout trägt seine Kennung als Verpflichtung; Modul 7 liest die
Adresse je Folge-Slice-Klasse). Je Fall entfällt der Kopf erst mit belegter
Ursachen-Heilung; für verbleibende Fälle mit unbehebarer Ursache trägt der Slice je Fall
seinen Ausgang — *entfallen* mit Grund (Kopf räumt ab) oder *weiter offen* je neuem
Übergabe-Artefakt (Modul 7: jede Verlängerung ist ein eigener Beschluss, kein
Stillstand je Frist). Die Befristung ist Trigger-förmig — der Carveout endet, wenn seine
Bedingung eintritt, und liest davor als offen.

### Die 22 — Kennung, Klasse, Grund-Kern je Fall-Log (Anlauf 7)

Quelle je Zeile: Fall-Log der Kasse, Prüfgegenstand
`0d2380c40615344b9ef76860c1036d1124a6b7987d92b3a15d507041fb53f03c`. Die Anführungsformen
sind Auszüge der Befund-Zeilen (ASCII-Form des Logs); der zweite Beleg je Fall steht an
seiner Anlage.

| Fall | Klasse | Grund-Kern |
|---|---|---|
| 80-release-default-plattform | narrow | Wächter-Zug blieb GRUEN — „der Default-Pfad reicht KEINE Zielplattform durch" hat keine Zähne mehr |
| 214-gate-nachweis-baseline-nicht-erster | narrow | Wächter-Zug fällt schon VOR der Mutation — „gate-nachweis: baseline-verify haengt als erster an der Kante" wäre der Mutation nicht zuzurechnen |
| 254-archive-welle-makefile-name-vertippt | narrow | Wächter-Zug fällt schon VOR der Mutation — „jedes Unterkommando hinter $(HOST_BIN) steht im Dispatch von main()" wäre der Mutation nicht zuzurechnen |
| 256-hostbin-zweite-nennung-in-derselben-zeile | narrow | dito — Wächter-Zug fällt schon VOR der Mutation, gleicher Satz |
| 259-hostbin-name-mit-ziffer | narrow | dito — Wächter-Zug fällt schon VOR der Mutation, gleicher Satz |
| 261-dispatch-marke-nur-im-kommentar | narrow | dito — Wächter-Zug fällt schon VOR der Mutation, gleicher Satz |
| 831-gates-keys-altbestand-rest-deklariert | narrow | Wächter-Zug blieb GRUEN — „keys: der Walk liegt ganz in der Tafel-Vereinigung …; ein undeklarierter Neuzugang faellt auf" hat keine Zähne mehr |
| 841-matrix-status-exempt-wave-form-verloren | narrow | Wächter-Zug fällt schon VOR der Mutation — „matrix: die status-Ausnahme traegt die Baseline-Fassung wave-*.md nicht" wäre der Mutation nicht zuzurechnen |
| 842-kennungs-guard-adr-wave-form-verloren | narrow | Wächter-Zug fällt schon VOR der Mutation — „kennungs-guard: die adr-Form traegt die Baseline-Fassung wave nicht" wäre der Mutation nicht zuzurechnen |
| 843-kennungs-guard-specstraten-wave-form-verloren | narrow | Wächter-Zug fällt schon VOR der Mutation — „kennungs-guard: die spec-straten-Form traegt die Baseline-Fassung wave nicht" wäre der Mutation nicht zuzurechnen |
| 844-kennungs-guard-ausweg-wave-form-verloren | narrow | Wächter-Zug fällt schon VOR der Mutation — „kennungs-guard: der Ausweg-Marker traegt die wave-Fassung nicht" wäre der Mutation nicht zuzurechnen |
| 189-emittierter-pin-nicht-aufloesbar | e2e | make full-smoke blieb GRUEN — „AUSGANG LEITUNG" hat keine Zähne mehr |
| 370-selbstpruefung-ohne-fallenden-commit | e2e | rot, aber „die Selbstpruefung belegt den Ausgang" fiel nicht — falscher Grund |
| 550-selbstpruefung-stop-hook-gibt-commit-frei | e2e | rot, aber „die Selbstpruefung im Ziel ist NICHT Exit 0" fiel nicht — falscher Grund |
| 591-slice-mv-emittiert-ruft-die-praefixlose-ersetzung-nicht | e2e | rot, aber „ein Verweis auf die bewegte Datei loest nicht auf" fiel nicht — falscher Grund |
| 622-kotlin-gemischter-root | e2e | rot, aber „make test am gemischten Root mit Kotlin ohne Beleg fuer [gradle --no-daemon test] — ein Kontext fiel heraus" fiel nicht — falscher Grund |
| 628-kotlin-root-gate-ohne-gradle-ziele | e2e | make full-smoke blieb GRUEN — „make gates am Kotlin-Root-Modul ohne Beleg fuer:" hat keine Zähne mehr |
| 684-java-lint-stage-ohne-checkstyle | e2e | make full-smoke blieb GRUEN — „make gates nach add-lang java ohne Beleg fuer" hat keine Zähne mehr |
| 697-python-lint-stage-ohne-ruff | e2e | rot, aber „make gates nach add-lang python ohne Beleg fuer" fiel nicht — falscher Grund |
| 716-csharp-lint-zahn-ide0005-im-ziel | e2e | rot, aber „das C#-Lint bleibt bei einem unbenutzten using gruen" fiel nicht — falscher Grund |
| 724-java-arch-zahn-im-ziel | e2e | rot, aber „Java-Arch-Gate rot, aber nicht mit core-impurity an der Domain-Datei (rot aus falschem Grund?)" fiel nicht — falscher Grund |
| 764-csharp-port-locality-zahn-im-ziel | e2e | rot, aber „das emittierte C#-Arch-Gate bleibt bei einem fremden Port-using im Handler gruen (port-locality an Handler.cs bleibt aus" fiel nicht — falscher Grund |

**Grenze der Tabelle — was sie nicht behauptet.** Aus den beiden „blieb GRUEN"-Formen
(narrow: 80, 831; e2e: 189, 628, 684) ist **nicht** lesbar, ob Run-Last-Maskierung oder
echter Zähne-Verlust vorliegt — die Befund-Zeile trägt die Form, nicht die Ursache. Die
Ursachen-Ermittlung je Fall ist die Arbeit der Heilungs-Kasse (Festlegung 4), am
ausdrücklichen Namen je Ziellauf (Festlegung 2); bis dahin liest die Tabelle nur den
gemessenen Grund, nie die geschlossene Diagnose.

## Verglichene Alternativen

| Option | Pro | Contra |
|---|---|---|
| A — nichts tun (Befund-Form nach [ADR-0116](0116-mutations-rot-stempel-je-fall.md) Festlegung 3 / [ADR-0121](0121-der-voll-vorlauf-der-full-smoke-stufe-faehrt-je-fall.md) trägt je Nacht) | keine Änderung am Bestand | der Kreis zur Dauerlast: je Befund entzieht je Stempel, die nächste Kasse fährt den Fall wieder — je Lauf ~1855 s der 22 (≈ 31 min je Spur, Anlauf 7, s. Konsequenzen) ohne Fortschritt je Fall |
| B — je Fall einen je-Fall-Rot-Stempel setzen | stillt die Kasse dauerhaft | Lüge am Form-Satz: der Stempel voucht je
[ADR-0116](0116-mutations-rot-stempel-je-fall.md) Festlegung 2 der Messung eines Laufs, der seine Ursache nicht lieferte — ein Stempel über nicht gelieferter Messung; abgelehnt |
| C — Ausschluss je Treiber-Code (Fall-Liste in `mutate.sh`) | kein Anlagen-Touch, kleinster Diff | zweite Fall-Menge im Treiber-Code, die gegen den Anlagen-Bestand driftet; verkleinert still je Form je [`MR-017`](../../../harness/conventions.md#mr-017--default-regel-für-emittierte-prüfbereiche-fail-closed); abgelehnt — die Ausnahme trägt die Anlage selbst, beide Wege lesen die Deklaration statt eine Kopie |
| D — die 22 Fall-Anlagen aus dem Bestand löschen | kleinster Fall-Bestand | verliert je Fall den Rot-Beleg je Anlage (§3.6,
[`MR-071`](../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand)/[`MR-090`](../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit))
— die Kennung bleibt Adresse je Ausgang der Heilungs-Kasse; ausgeschaltet heißt hier ruhen, nicht weg; abgelehnt |
| **E — Kopf `# carveout: ausnahme22` je Anlage, gelesen je beiden Selektions-Wegen, laut-SKIP (gewählt)** | Deklaration am Fall selbst — der Treiber liest statt führt; [`MR-017`](../../../harness/conventions.md#mr-017--default-regel-für-emittierte-prüfbereiche-fail-closed) laut-Form; je Betriebsart derselbe Träger, keine Kopie | der Kopf ist eine Zeile mehr je Anlage — Preis: je Lesung ein Muster mehr je beiden Wegen; unbekannte Kopf-Form bricht fail-closed |

## Konsequenzen

- **Positiv — je Kasse entfällt der Zeit-Anteil der 22.** Summe je Anlauf 7:
  **1855 s ≈ 31 min je Spur** — die e2e-Klasse trug davon **1783 s** (je Fall je
  Voll-Vorlauf, [ADR-0121](0121-der-voll-vorlauf-der-full-smoke-stufe-faehrt-je-fall.md)
  misst die Kante je Fall bei 455,24 s), die narrow-Klasse **72 s** je Narrow-Zug.
  Gemessen je Fall-Log der Kasse (Zeit je `BEFUND`-Zeile), ein zweiter Beleg läge je
  Anlage am Bestand; **ein Wächter existiert nicht** für die Zeit-Klasse — Träger bleibt
  der Lauf der Kasse, die Klasse wiederkehrend am Register-Eintrag geführt.
- **Positiv — die Befund-Klasse liest als bearbeitet statt als still.** Beide
  Selektions-Wege melden je Kopf-Lesung Anzahl und Fall-Namen; die Kasse liest die 22 als
  benannte Ausnahme, nicht als fehlende Zähne.
- **Negativ — je Nacht bleibt die Ursache unerhebt.** Die Klasse kehrt in der Kasse nicht
  wieder, aber keines der 22 ist geheilt: der Register-Eintrag
  [`BEO-ALL/full-smoke-fall-erstlauf-befund-ohne-ursache`](../planning/observations/BEO-ALL/full-smoke-fall-erstlauf-befund-ohne-ursache/observation.md)
  bleibt **offen** (Zähler 2×). Sein Ausgang liest doppelt: diese ADR als
  Betriebsart-Ausnahme (je Klasse je Nacht je laufendem Bestand) und der Folge-Slice
  (Festlegung 4) als Ursachen-Adresse. **Die Register-Datei selbst berührt dieser Zug
  nicht** — den Register-Ausgang-Eintrag trägt der Abschluss der Heilungs-Kasse, nicht
  diese ADR; erreicht der Zähler die 3×-Schwelle davor, liest Modul 5 die Lücke statt der
  Verlängerung.
- **Negativ — Mess-Lücke in beiden Betriebsarten.** Die 22 fährt unmittelbar kein
  reguläres Signal mehr; ihre Mess-Aufenthalte sind je Ziellauf (Festlegung 2) und je
  Heilungs-Kasse. Ein stiller Grün-Pfad existiert nicht in der Ordnung — die Meldung
  nennt die Ausgeschlossenen je Lauf; ein Stillstand der Heilung hingegen liest nur am
  Trigger (Re-Evaluierung 1).
- Setzung nach dem Vollzug: die Kopf-Zeilen und die zwei Lesungen sind Implementation des
  Parallel-Baums — der `seit`-Anker der Treiber-Fassung und des Sensor-Texts löst auf
  diese ADR als Norm-Quelle, Form wie in
  [ADR-0121](0121-der-voll-vorlauf-der-full-smoke-stufe-faehrt-je-fall.md) Festlegung 4.

## Fitness Function

| Tooling | Regel | Make-Target |
|---|---|---|
| Lücke — Kopf-Lesung je beiden Selektions-Wegen | kein Wächter im Bestand, bis der Parallel-Baum liefert: die Kopf-Zeile je Anlage und die zwei Lesungen sind die Lieferung des Heilungs-Implementer-Laufs; Träger ist dieser Lauf und der Commit-Treffen der Kennungen je Fall je Kopf-Form — die Grenze hier benannt, kein stiller Grün-Pfad | — |
| Rot-Beleg der zwei Klassen | je Fall die Befund-Zeile der Kasse (Anlauf 7, 22 Zeilen, Prüfgegenstand `0d2380c4…`) je Anlage `test/mutations/<fall>.sh` — der Beleg bleibt je Bestand; der Fall-Test der Heilungs-Kasse fährt je ausdrücklichen Namen gegen ihn | [`make mutate`](../../../harness/sensors/mutate.md) `MUTATE_CASES=<fall>` (Festlegung 2) |
| Lücke — der Ausgang der „blieb GRUEN"-Fälle | kein Wächter; Run-Last-Maskierung vs. echter Zähne-Verlust ist aus der Befund-Zeile nicht lesbar (Grenze der Tabelle) — Träger ist der Ursachen-Befund der Heilungs-Kasse je ausdrücklichem Ziellauf | — |

## Re-Evaluierungs-Trigger

Nicht permanent — an die Heilung gebunden. Vier beobachtbare Bedingungen, jede einzeln
auslösend:

1. **Die Heilungs-Kasse schneidet und trägt je Klasse die Ursachen-Heilung** — der Kopf
   entfällt je belegtem Fall, der Carveout endet je Fall; für verbleibende Fälle mit
   unbehebarer Ursache liest der Ausgang je neuem Übergabe-Artefakt (Modul 7), nie als
   Stillstand dieser ADR.
2. **Der Register-Zähler von
   [`BEO-ALL/full-smoke-fall-erstlauf-befund-ohne-ursache`](../planning/observations/BEO-ALL/full-smoke-fall-erstlauf-befund-ohne-ursache/observation.md)
   erreicht die 3×-Schwelle**, bevor der Heilungs-Slice schneidet — dann ist die Klasse
   eine Lücke und braucht einen eigenen Schnitt statt eine Carveout-Verlängerung
   (Modul 5 §Offene Beobachtungen sichten).
3. **Die Kasse liest je der Klassen nicht mehr die zwei benannten Kerne** — eine neue
   Befund-Form über denselben Anlagen-Kopf wäre eine still erweiterte Ausnahme; jede neue
   Klasse braucht je Fall je Kopf-Anpassung der Deklaration oder einen eigenen Beschluss.
4. **Die Konsum-Mechanik ändert sich**
   ([ADR-0116](0116-mutations-rot-stempel-je-fall.md) Festlegung 4 — je-Fall-Rot-Stempel
   je je-Check-Key; [ADR-0113](0113-der-e2e-stempel-wird-je-variante-gestempelt.md)
   Festlegung 3) — dann ist die Ausnahme-Form je Kasse neu zu zeigen, bevor sie weiter
   läuft.

## Offene Entscheidungen des Auftraggebers

- **Annahme dieser ADR.** Empfehlung: annehmen — der Geltungsbereich ist eng (22 benannte
  Anlagen je Kopf, je beiden Betriebsarten), die Ausnahme ist laut gelesen, die Schwelle
  bleibt, und der Trigger trägt seine Adresse als Verpflichtung.
- **Der Ausgang der „blieb GRUEN"-Fälle** (narrow: 80, 831; e2e: 189, 628, 684):
  Run-Last-Maskierung oder echter Zähne-Verlust — erwartet je Heilungs-Kasse am
  ausdrücklichen Ziellauf. Von der Antwort abhängt, ob der Kopf je dieser Fälle entfällt
  (*entfallen*) oder der Fall je Ausgang ruhend bleibt (*weiter offen* mit Grund).

## Geschichte

| Datum | Ereignis | Verweis |
|---|---|---|
| 2026-12-01 | Proposed — Carveout je Auftraggeber-Beschluss („die 22 bitte jetzt abschalten"), Mess-Beleg je Fall-Log der Kasse je Anlauf 7 (Prüfgegenstand `0d2380c4…`); die Kopf-Zeilen je Anlage und die zwei Lesungen setzt der Implementer-Lauf des Parallel-Baums, die Kennungen treffen sich je Fall je Kopf-Form beim Merge | diese Datei; Beobachtungs-Eintrag [`BEO-ALL/full-smoke-fall-erstlauf-befund-ohne-ursache`](../planning/observations/BEO-ALL/full-smoke-fall-erstlauf-befund-ohne-ursache/observation.md) (Zähler 2×) |

Nach `Accepted` wird diese Datei **nicht mehr inhaltlich überschrieben**.
Spätere Korrekturen oder Schärfungen entstehen als neue ADR mit
`Supersedes ADR-0122` (Baseline-Regelwerk `modul-04-adrs.md`
§Hard Rule für Accepted-ADRs).
