# ADR-0119: Der Grün-Vorlauf-Leack-Slice ist geliefert, nicht gegenstandslos (Teil-Supersede von [ADR-0114](0114-mutations-gruen-vorlauf-je-driftfaecher.md) Festlegung 2 und Festlegung 6 (c))

**Status:** Accepted

**Datum:** 2026-11-29

**Autor:** Architect (ai-harness-init-Team, pt9912)

**Revidiert (Teil-Supersede):** die Festlegung 2 von
[ADR-0114](0114-mutations-gruen-vorlauf-je-driftfaecher.md) in ihrem
Schluss-Satz — *„Der Slice mit der Kennung `slice-mutate-cases-leakt-nicht-am-teillauf`
… ist damit gegenstandslos; sein Ausgang steht in Festlegung 6."* — und die
Position *(c)* der Konsum-Skizze, Festlegung 6 — *„(c) der Ausgang des
Leack-Slices `slice-mutate-cases-leakt-nicht-am-teillauf` — §7 trägt
`Gegenstand: entfallen:` mit dem Grund aus Festlegung 2 …"*. Die übrigen
Festlegungen von [ADR-0114](0114-mutations-gruen-vorlauf-je-driftfaecher.md)
bleiben **Accepted** und unberührt — insbesondere der env-Auszug-Satz der
Festlegung 2 in den Sätzen davor: **der env-Auszug an jedem inneren `make`-Zug
ist in Kraft und ist realisiert** — der Leack-Slice hat ihn realisiert, nicht
aufgehoben. Unberührt bleiben ebenso die Festlegungen von
[ADR-0116](0116-mutations-rot-stempel-je-fall.md) (Festlegung 4, davor durch
diesen ADR unverändert) und die konsumierten Setzungen von
[ADR-0111](0111-ci-stempel-eingecheckt-committed-je-check-keys.md),
[ADR-0035](0035-beleg-statt-lauf-und-die-bezugsmenge-des-schluessels.md),
[ADR-0103](0103-mutations-records-nach-harness-stamp-mutate-und-die-hash-ausnahme.md)
und [ADR-0107](0107-die-mutations-record-granularitaet-ist-je-fall.md). Keine
Gate-Schwelle senkt sich — die Revision setzt zwei Sätze einer `Accepted`-ADR
auf die gelieferte Fassung, Verfahren je [`AGENTS.md`](../../../AGENTS.md)
§3.4.

**Bezug:**
[`LH-QA-01`](../../../spec/lastenheft.md#lh-qa-01--keine-halluzinierten-gates-f4-f5-f6)
(eine Setzung, die den Ausgang eines gelieferten Slices abweichend von seiner
eigenen §7 behauptet, ist dieselbe Klasse wie eine Zusage ohne Deckung — hier
am Artefakt ADR statt am Gate),
[ADR-0114](0114-mutations-gruen-vorlauf-je-driftfaecher.md) (die revidierte
ADR),
[ADR-0116](0116-mutations-rot-stempel-je-fall.md) (die Form des
Teil-Supersedes, erste Anwendung an derselben ADR),
[`MR-057`](../../../harness/conventions.md#mr-057--die-kennungs-form-für-neue-slices-und-wellen-ist-der-name-nicht-die-nummer)
(die Kennungs-Form, unter der die Kennung auflöst),
[`MR-090`](../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit)
(der Anker des Wächter-Falls 849),
[`AGENTS.md`](../../../AGENTS.md) §3.10 (der Slice-Ausgang ist Planner-Arbeit
und wandert nicht still von der ADR-Setzung ab), §3.11 (die Kennung, nicht der
Pfad).

**Schärft:** — Prozess-ADR ohne Spec-Stratum. Geändert werden zwei Sätze
einer `Accepted`-ADR auf die gelieferte Fassung; der Mutations-Treiber trägt
keinen Gate-Vertrag ([`harness/sensors/mutate.md`](../../../harness/sensors/mutate.md)),
keine Schwelle senkt sich.

---

## Kontext

[ADR-0114](0114-mutations-gruen-vorlauf-je-driftfaecher.md) wurde am
2026-11-28 `Accepted` und trägt in Festlegung 2 den
`slice-mutate-cases-leakt-nicht-am-teillauf` als „gegenstandslos" — gesetzt,
bevor der Slice lief. Zu dem Zeitpunkt stand die Wirklichkeit bereits fest:
Der Verify-Befund B-1 der `slice-stamp-records-konsum-v1`-Kette hatte den
Slice erzeugt; er lieferte LP1–LP3 in vier Zügen
(`git log --oneline 8042cfa6..8ffcae2a | wc -l` → **4** — Suite-Einstieg
`cf64d5ce`, Wächter-Fall `d14d2f88` (nummeriert
`849-teillauf-selektor-erreicht-den-inneren-make-zug-nicht`, Anker je
[`MR-090`](../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit)),
Vertrags- und Grenz-Nachzug `25640d43`/`8ffcae2a`), landete mit seiner §7 in
`done/` — der Kennung, nicht dem Pfad, [`AGENTS.md`](../../../AGENTS.md)
§3.11 — und schloss `Gegenstand: geliefert — LP1–LP3`, die Risiko-Ausgänge in
§6. Sein Review trägt den Befund F-3 (`docs/reviews/2026-11-29-slice-mutate-cases-leakt-nicht-am-teillauf.md`;
Zeitdokument — der Verweis verfällt, wenn sein Ziel archiviert ist, siehe
Baseline-Regelwerk `modul-04-adrs.md` §Nachzug ist keine Überschreibung):
ADR-0114 Festlegung 2 und Festlegung 6 (c) tragen den Slice-Ausgang abweichend
von der gelieferten Fassung, und kein Gate liest die Plan-vs-ADR-Naht. Die
Slice-Closure hat ihre Hälfte der Naht getragen — §7 der Kennung benennt die
Abweichung, gibt den Ausgleich als Übergabe an den Architekten
([`AGENTS.md`](../../../AGENTS.md) §3.10: der Planner überschreibt keine
`Accepted`-ADR). Diese ADR ist die zweite Hälfte: Sie richtet die zwei Sätze
auf die gelieferte Fassung, ohne [ADR-0114](0114-mutations-gruen-vorlauf-je-driftfaecher.md)
selbst zu berühren.

## Entscheidung

Drei Festlegungen:

**1. Der Schluss-Satz der Festlegung 2 trägt die gelieferte Fassung.** Ab
diesem ADR trifft auf die Kennung `slice-mutate-cases-leakt-nicht-am-teillauf`
zu: Sie ist **realisiert** — der Slice ist der implementierende Träger des
env-Auszug-Satzes der Festlegung 2 (Suite-Einstieg, env-Auszug an jedem
inneren `make`-Zug, Wächter-Fall 849 über dem realen Werkzeug), nicht ein
gegenstandsloser; sein Ausgang steht in §7 seiner eigenen Datei, nicht in der
Konsum-Skizze der Festlegung 6. Die Festlegung 2 bleibt in den Sätzen davor
unverändert regierend: Der env-Auszug an jedem inneren `make`-Zug ist
Festlegung-2-Zusage und bleibt in Kraft. Offen an ihr bleibt die
Fächer-Ablösung der Festlegung 1 — sie liegt bis zum Review nicht vor; den
Konsum-Zug tragen die Positionen (a) und (b) der Festlegung 6, ein Gegenstand
dieses Teil-Supersedes ist er nicht.

**2. Die Position (c) der Konsum-Skizze trägt den Ausgang, wie er steht.** Der
Ausgang des Leack-Slices steht, wo der Lifecycle ihn trägt — §7 der Kennung:
`Gegenstand: geliefert — LP1–LP3 in vier Zügen` mit Risiko-Ausgängen in §6
(Risiko 1 `entfallen` mit Grund; Risiko 2 `eingetreten` →
`slice-mutate-rot-stempel-v1`, je §7 der Kennung). Die vorab gesetzte Lesart
`Gegenstand: entfallen:` ist damit zurückgenommen. Die Konsum-Skizze der
Festlegung 6 trägt ab diesem ADR zwei Liefer-Punkte — (a) der Treiber-Zug je
Form und (b) die Wächter — je Kennung `slice-mutate-vorlauf-je-driftfaecher-v1`;
die *(c)*-Position entfällt als Liefer-Punkt, nicht als Sorgfalt: die
Rollen-Grenze aus ihrem Wortlaut (Closure mit Risiko-Ausgängen ist
Planner-Arbeit, [`AGENTS.md`](../../../AGENTS.md) §3.10) ist durch die
gelieferte Closure der Kennung bereits erfüllt.

**3. Die Index-Zelle der ADR-0114 nennt die zweite Teil-Revision.** Der
Status-Zusatz der ADR-0114 im
[ADR-Index](../../plan/adr/README.md) — heute der Festlegung-4-Zusatz von
[ADR-0116](0116-mutations-rot-stempel-je-fall.md) — erhält die zweite Kante:
Schluss-Satz der Festlegung 2 und Position (c) der Festlegung 6 revidiert
durch diesen ADR. Diese ADR ändert außer sich nur diese Zelle; kein drittes
Artefakt braucht einen Nachzug — die gelieferte Lesart trägt der Bestand
bereits (§7 der Kennung, die Anker in
[`harness/sensors/mutate.md`](../../../harness/sensors/mutate.md) samt
Herkunfts-Anker, die Observation). Gezählt am Stand vor diesem ADR:
`git grep -n 'mutate-cases-leakt-nicht-am-teillauf' -- ':!docs/plan/planning' ':!docs/reviews' ':!docs/plan/adr/0119*'`
→ **3** Treffer, zwei in [ADR-0114](0114-mutations-gruen-vorlauf-je-driftfaecher.md)
(die hier gerichtet werden, in ihr unveränderbar — §3.4), einer in
[`harness/sensors/mutate.md`](../../../harness/sensors/mutate.md)
(Herkunfts-Anker, Neutralität).

## Grenze (was dieser ADR nicht trägt)

- **Kein Wächter existiert** für die Naht: kein Sensor liest eine
  Plan-vs-ADR-Konsistenz (Review-Report F-3, Spalte Merge-blockierend:
  „nein"). Der Träger der Ausrichtung ist die Übergabe-Kette — Review-Befund,
  Closure-Übergabe, dieser Architekt-Zug —, getragen von den drei
  ursprünglichen Belegen (Fall 849, die vier Züge, die Index-Zelle). Das ist
  ein akzeptiertes Negativ mit seinem Grund, kein stiller Rest.
- Der Konsum-Zug der Festlegung 1 — Vorzug über der unmutierten Kopie,
  Fall-Fächer post mutationem — ist durch diesen ADR nicht verändert und
  bleibt so gesetzt, wie Positionen (a) und (b) der Festlegung 6 ihn tragen.

## Verglichene Alternativen

| Option | Pro | Contra |
|---|---|---|
| A — die Naht im Bestand stehen lassen (ADR-0114 liest „gegenstandslos" weiter) | keine neue ADR | die Kennung widerspricht einer `Accepted`-ADR dauerhaft; der nächste Lauf ordnet den gelieferten Slice am falschen Ausgang ein — dieselbe Naht, jede weitere Lesung an ihr wiederholt sie; §3.6-Klasse: Zusage ohne Deckung am Artefakt |
| B — Nachzug in ADR-0114 in place | kleinster Änderungs-Radius | verboten — Kern-Änderung einer `Accepted`-ADR ([`AGENTS.md`](../../../AGENTS.md) §3.4); seine Wirkung ist belegt im Kontext von [ADR-0105](0105-die-verweis-form-der-supersedes-zeilen-ist-ab-accept-eingefroren.md) |
| **C — Teil-Supersede der zwei Sätze (gewählt)** | Form der [ADR-0116](0116-mutations-rot-stempel-je-fall.md), zweite Anwendung an derselben ADR; der Bestand außerhalb der zwei Sätze trägt die gelieferte Lesart bereits | Preis: eine ADR und eine Index-Zelle — die zwei Sätze sind die einzigen, an denen [ADR-0114](0114-mutations-gruen-vorlauf-je-driftfaecher.md) der Lieferung widerspricht |

## Fitness Function

| Ziel | Regel | Make-Target |
|---|---|---|
| **Lücke** | Kein Rot herstellbar an den zwei revidierten Sätzen: kein Sensor liest die Plan-vs-ADR-Naht (Review-Report F-3, „Merge-blockierend: nein") — die Ausrichtung ist Architekt-Arbeit am Artefakt, ihre Haltbarkeit trägt §3.4 selbst (Kennung in `done/`, Index-Zelle), kein Gate | — |

## Re-Evaluierungs-Trigger

Nicht permanent. Zwei beobachtbare Bedingungen:

1. **Die Befund-Klasse B-1 kehrt an einem neuen Ort zurück** — der env-Auszug
   oder der Suite-Einstieg entzieht sich unter dem Treiber (Fall 849 rot über
   dem realen Werkzeug, je
   [`MR-090`](../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit))
   — dann ist der env-Auszug-Satz der Festlegung 2 neu zu fassen; die Form ist
   die dieses ADR, mit [ADR-0116](0116-mutations-rot-stempel-je-fall.md) im
   Supersede-Zug.
2. **Eine Folge-ADR supersediert [ADR-0114](0114-mutations-gruen-vorlauf-je-driftfaecher.md)
   vollständig** (etwa der Konsum-Zug der Festlegung 1) — dann wandert die
   gelieferte Lesart in sie, und dieser ADR wird Teil von deren Supersede-Historie.

## Geschichte

| Datum | Ereignis | Verweis |
|---|---|---|
| 2026-11-29 | **Accepted** | Übergabe-Artefakt der Slice-Closure der Kennung `slice-mutate-cases-leakt-nicht-am-teillauf` (Review F-3): der Architekt-Zug richtet Schluss-Satz der Festlegung 2 und Position (c) der Festlegung 6 auf die gelieferte Fassung; Annahme durch den Auftraggeber im Auftrag dieses Laufs. Teil-Supersede der [ADR-0114](0114-mutations-gruen-vorlauf-je-driftfaecher.md) — die zweite Anwendung der Form von [ADR-0116](0116-mutations-rot-stempel-je-fall.md) an derselben ADR |

Nach `Accepted` wird diese Datei **nicht mehr inhaltlich überschrieben**.
Spätere Korrekturen oder Schärfungen entstehen als neue ADR mit
`Supersedes ADR-0119` (Baseline-Regelwerk `modul-04-adrs.md`
§Hard Rule für Accepted-ADRs).
