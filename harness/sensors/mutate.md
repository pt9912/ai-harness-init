# `make mutate` — Mutations-Sensor zu AGENTS.md §3.6

## Vertrag

Wendet ein kuratiertes Set von Mutationen an (Mutation → erwartet rot färbender Test) und
meldet jeden Wächter, der dabei **grün** bleibt — die Regel ist sonst nur im
Feedforward-Quadranten. Kein Gate ([`LH-QA-01`](../../spec/lastenheft.md#lh-qa-01--keine-halluzinierten-gates-f4-f5-f6));
der Grund ist die Laufzeit: je Fall ein voller Sensor-Lauf.

Ohne `MUTATE_CASES` bricht der Lauf ab, bevor Entwertung, Isolationskopie oder ein Fall
läuft — ausgenommen der Beleg-Übersprung: ein gültiger Beleg entlastet den Aufruf, bevor
die Sperre fragt (§Grenze). Der lokale Vollauf braucht `MUTATE_FORCE=1` als ausdrückliche
Zustimmung, und der regelmäßige Vollsweep läuft als CI-Workflow (`gh workflow run
mutate.yml`), der `MUTATE_CASES` je Shard setzt.

## Grenze — was das Grün nicht abdeckt

**Vor dem Fall-Satz prüft der Lauf einen Beleg**
([`ADR-0035`](../../docs/plan/adr/0035-beleg-statt-lauf-und-die-bezugsmenge-des-schluessels.md)):
war der letzte Lauf über demselben Prüfgegenstand vollständig grün, gibt dieser Lauf diesen
Beleg aus statt den Fall-Satz erneut zu fahren — `MUTATE_FORCE=1` erzwingt den vollen Lauf.
Die Fälle laufen auf mehrere, dynamisch zugeteilte Worker verteilt (`MUTATE_JOBS`), jeder mit
einer eigenen isolierten Kopie außerhalb des Repos; das Verdikt hängt nicht an der
Worker-Zahl (Zeit-, keine Verdikt-Stellschraube). Der Lauf begrenzt seine eigene Stille
(`MUTATE_STALL_SECONDS`) und wird rot, wenn kein Worker mehr zieht oder abschließt.

**Was er nicht deckt, steht im Treiber:** beendet wird der Worker, nicht dessen Kinder, und
ein Hänger im Vorwärmlauf vor dem Fork liegt außerhalb. Ein Abbruch lässt im Arbeitsbaum kein
Residuum zurück; außerhalb bleiben ein Temp-Verzeichnis und, nach hartem Kill, das
Lock-Verzeichnis liegen (bewusst fail-closed). Isolation, Beleg-Mechanik, Bezugsmenge des
Schlüssels (`isolation_key_files`, **nicht** `harness/tools/working-tree-hash.sh`) und jede
weitere Bedingung stehen im Kopf von `harness/tools/mutate.sh`.

**Eine `# files:`-Angabe wird aufgelöst, nicht gelesen** (`resolve_file_spec` in
`harness/tools/mutate.sh`, benutzt sowohl von `mutation_targets`/`target_fingerprint` als auch
von `run_case`): ein Bash-Glob wie `.harness/baseline/*/templates/…` trifft gegen den jeweils
einen vendored Baum, ohne dessen Tag im Fall zu nennen — ein Baseline-Sprung zieht keinen
Nachzug nach sich, solange die Vorlage im neuen Satz unter demselben relativen Pfad liegt. Löst
die Angabe **nicht genau eine** Datei auf (kein Treffer, mehr als einer), nennt die Meldung den
Fall — `mutation_targets` bricht darauf den **ganzen** Lauf ab (vor jeder Isolationskopie),
`run_case` meldet einen Befund für **diesen** Fall, während die übrigen weiterlaufen. **Was die
Auflösung nicht deckt:** eine Angabe, die auf die **falsche**, aber existierende Datei zeigt,
bleibt still grün — Existenz und Eindeutigkeit sind geprüft, Richtigkeit ist es nicht.

## Ausgabe und Ausgänge

| Exit | Bedeutung |
|---|---|
| 0 | jeder Fall färbte seinen Wächter rot (`mutate: <n> ok, 0 Befund(e)`), oder ein Beleg über demselben Prüfgegenstand lag vor und kein Fall lief (`mutate: Beleg fuer Pruefgegenstand … liegt vor`), oder jeder gewählte Fall eines Teillaufs färbte seinen Wächter rot (`mutate: TEILLAUF <n> von <total> — kein Beleg …`), oder alle gewählten Fälle decken über der je-Fall-Rot-Stempel-Lesung und kein Fall lief (`mutate: SKIP <n> von <n> — alle genannten Faelle decken; kein Fall-Lauf.` — §Skip-Lesung) |
| 1 | mindestens ein Befund (`mutate: BEFUND  <fall>  <grund>` je Fund, Summe in `mutate: <n> ok, <m> Befund(e)`), oder eine Sperre griff |
| 4 | ein Umgebungs-Befund endete den Lauf vor Beleg-Lesung, Beleg-Entwertung und Isolationskopie (§Umgebungs-Vorbedingung) — keine Fall-Zahl behauptet |
| 130 | ein Signal beendete den Lauf; berichtet ist, was bis dahin gemessen war, gekennzeichnet `ABGEBROCHEN` |

Die Tabelle nennt den Exit des Skripts. Über `make mutate` endet ein Lauf, den das Skript mit 1
beendet, mit 2.

## Sperren

- `mutate: ABBRUCH — ein Lauf ist bereits aktiv (…)` — das Lock-Verzeichnis unter
  `.harness/state/` besteht → den anderen Lauf abwarten; ein verwaistes Lock von Hand entfernen.
- `mutate: ABBRUCH — ohne MUTATE_CASES faehrt hier kein Vollauf.` — der Lauf startet ohne
  Fall-Filter → gezielter Teillauf (`MUTATE_CASES='<fall> …'`), Vollsweep als CI-Workflow
  (`gh workflow run mutate.yml`) oder lokaler Vollauf mit `MUTATE_FORCE=1`.
- `mutate: ABBRUCH — MUTATE_JOBS ist keine Worker-Zahl >= 1` → eine ganze Zahl ab 1 setzen.
- `mutate: ABBRUCH — MUTATE_STALL_SECONDS ist keine Sekundenzahl >= 1` → eine ganze Zahl ab 1
  setzen.
- `mutate: ABBRUCH — MUTATE_CASES …` — ein leerer Wert (gesetzt, ohne Namen), ein unbekannter
  oder ein doppelt genannter Name → die Namen berichtigen (§Teillauf).
- `mutate: … fehlt` bzw. `mutate: keine Faelle in …` — `test/mutations/` fehlt oder ist leer; ein
  leeres Set ist kein grüner Lauf.
- `mutate: ABBRUCH — Fingerabdruck der Mutations-Ziele nicht berechenbar.` — unter anderem, wenn
  eine `# files:`-Angabe nicht genau eine Datei auflöst (§Grenze) → die Angabe berichtigen.
- `mutate: ABBRUCH — unbekannter '# verify: …'` — ein Fall nennt eine Prüfart ohne bekanntes
  Fehlschlag-Muster → den Fall berichtigen.
- `mutate: ABBRUCH — Umgebungs-Befund: die Werkzeuge dieses Hosts tragen ihr Inventar-Soll nicht; kein Fall laeuft.` — der Inventar-Check des Hosts fiel §Umgebungs-Vorbedingung; seine `umgebung: <werkzeug> · Soll: … · Ist: …`-Zeilen stehen über der Meldung.
- `mutate: ABBRUCH — Umgebungs-Befund: docker · Soll: erreichbarer Docker-Daemon · Ist: …` — der Fall-Satz faßt einen der daemon-gebundenen Modi (§Umgebungs-Vorbedingung).
- `mutate: ABBRUCH — WORK …` — die Isolations-Wurzel ist leer, liegt im Repo oder ist kein
  Verzeichnis; ohne Isolation wird nicht mutiert.

Diese Sperren enden beim Direktaufruf mit 1, über `make mutate` mit 2, bevor ein Fall läuft
(`harness/tools/mutate.sh`, `main`); die zwei Umgebungs-Vorbedingungs-Abbrüche enden
beim Direktaufruf mit 4 (§Umgebungs-Vorbedingung). Die
folgende greift während des Laufs:

- Stille über `MUTATE_STALL_SECONDS` hinweg (kein Worker zieht oder schließt einen Fall ab) → Lauf
  bricht selbst ab und wird rot; ein hängender Sensor ist sonst von einem langsamen nicht zu
  unterscheiden.

**Die Sperre sitzt am Treiber, nicht am Rezept.** Die Rezept-Zeile von `make mutate` setzt
weder `MUTATE_CASES` noch `MUTATE_FORCE`; träte sie eines davon bei, disarmierte das die
Sperre für den Rezept-Weg lautlos — benannte Grenze, kein Wächter hält sie.

## Umgebungs-Vorbedingung

Der Treiber fährt Basis-Zug, Stufen-Vorläufe und Fall-Sensor-Lauf über die host-Rezepte
(`make <modus>` in der Isolationskopie,
[`LH-QA-03`](../../spec/lastenheft.md#lh-qa-03--minimale-abhängigkeiten)); der Fall-Zug der
Fälle mit benanntem Wächter ruft `bats -f <filter> test/` bzw. `go test -count=1 -run <filter>
./...` direkt — mit denselben env-Auszug-Zusagen (§Der Grün-Vorlauf in zwei Zügen). Sein
erster Zug ist deshalb der Inventar-Check wie in den Gates: `make environment-check` im
Host-Baum, dieselbe Zusage wie der erste Check der Kante ([`SPEC-099`](../../spec/spezifikation.md#7-festlegungen-der-harness-werkzeuge));
die `umgebung: <werkzeug> · Soll: … · Ist: …`-Zeilen trägt der echte Check. Fehlt ein Werkzeug
oder weicht es ab, bricht der Lauf **vor** Beleg-Lesung, Beleg-Entwertung und Isolationskopie ab
(`mutate: ABBRUCH — Umgebungs-Befund: …; kein Fall laeuft.`), **kein Fall läuft, keine
Isolationskopie entsteht, der Beleg-Slot bleibt unberührt** — auch bei einem stehenden Beleg:
der Beleg deckt Host-Werkzeuge ausdrücklich nicht ([`ADR-0035`](../../docs/plan/adr/0035-beleg-statt-lauf-und-die-bezugsmenge-des-schluessels.md)
Festlegung 4), der Check steht darum vor dem Beleg-Übersprung. Die Abbruch-Klasse ist von den
Test-Ausgängen getrennt: beim Direktaufruf **Exit 4**, über `make` mit 2, mit eigener Meldung —
eine Werkzeug-Abwesenheit liest sich damit nicht als Test-Fehlschlag und ein Fall-Urteil nicht
als Umgebungs-Fehler. Gehalten wird das von `test/mutate-driver.bats` (Blöcke
„Umgebungs-Vorbedingung (host-Rezepte)“); der Abbruch-Zug wird dort am **realen** Inventar-Check
über einer Fixture-Inventar-Zeile gemessen.

Zweite Vorbedingung derselben Klasse, modus-gebunden: faßt der Fall-Satz einen `# verify: full-smoke`,
prüft der Treiber den Docker-Daemon und bricht vor der Isolationskopie mit
`mutate: ABBRUCH — Umgebungs-Befund: docker · Soll: erreichbarer Docker-Daemon · Ist: …`
(Exit 4) ab — die Vorbedingung ist mechanismisch noch angedrahtet und gemessen; ihre
Modus-Liste `daemon_gebundene_modi` ist **leer** · seit
[`slice-sprach-gates-host-wege-v1`](../../docs/plan/planning/done/slice-sprach-gates-host-wege-v1.md)
(Entlassung der `full-smoke`-Spur aus der Daemon-Vorbedingung), der Abbruch läuft damit über
keinen Modus mehr: die Stufen der Spur fahren host-native (die Code-Gate-Rezepte rufen keinen
docker-Aufruf; der a-check-/docs-check-Anteil fährt am Carrier,
[`ADR-0109`](../../docs/plan/adr/0109-gates-lauefer-docker-los-image-weg-opt-in.md)). Der Mutations-Fall,
der die Liste wieder füllt, färbt den Daemon-Wächter der Fake-Belebung
(`test/mutate-driver.bats`) rot. `smoke` ist aus
dieser Prüfung raus: sein Rezept fährt host-native (Träger aus `make host-bin`, print-mk und
docs-check am d-check-Carrier) — der Abbruch, den sein Rezept selbst am Carrier-losen Host
macht, liest sich dort als `smoke:`-Umgebungs-Befund, nicht als Fall-Ausgang.

Dritte Vorbedingung derselben Klasse, schaltungs-gebunden: der **Carrier-Vorabzug** hält
die zwei Carrier-Pfade der Treiber-Schaltung (`.harness/state/bin/d-check` und
`.harness/state/bin/a-check` — dieselben Pfade, die `sensor_lauf` und der make-Zug an jedem
ihrer Zuege setzen, [`ADR-0109`](../../docs/plan/adr/0109-gates-lauefer-docker-los-image-weg-opt-in.md))
an jedem Lauf: je Carrier Existenz · Ausführbarkeit · Probe-Instanz (`--help` — die Form, die
die Binaries tragen; `--version` kennen sie nicht) · seit
slice-mutations-vorabzug-carrier-30s. Je Form bricht er mit benannter Form ab — fehlt · nicht
ausführbar · Probe schweigt, jeweils mit Carrier-Pfad bzw. Probe-Ausgang,
`mutate: ABBRUCH — Umgebungs-Befund: Carrier '<name>' …` (Exit 4) — **vor** Beleg-Lesung,
Beleg-Entwertung, Isolationskopie und Basis-Vorlauf; der Beleg-Slot bleibt unberührt (dieselbe
Ortsregel wie der Inventar-Check oben, der die Carrier-Abwesenheit als seine eigene
Befund-Klasse nennt). **Grenze:** die Probe misst, dass das Binary ein Zeugnis schreibt —
nicht, welche Fassung es trägt: ein veraltetes Binary am richtigen Pfad geht durch; die
Fassung trägt der Fetch mit seiner Digest-Kette
([`harness/tools/dcheck-fetch.sh`](../../harness/tools/dcheck-fetch.sh)). Die drei Form-Fälle
und der Ordnungs-Zug (bei totem Carrier ruft der Basis-Vorlauf kein `make`) stehen in der
Block-Gruppe „Carrier-Vorabzug" von [`test/mutate-driver.bats`](../../test/mutate-driver.bats);
der Mutations-Fall
[`877-carrier-vorabzug-entzug-basis-vorlauf`](../../test/mutations/877-carrier-vorabzug-entzug-basis-vorlauf.sh)
entzieht den Vorabzug-Zug und färbt sie rot.

**Spur-Grenze:** die Seriell-Klassifikation (`plan_self_contained`) verlangt, dass jede Zeile
des Trockenplans aus `docker build`/`docker run` besteht; das Kriterium ist die Delegation
(fremde Skripte sind nicht gelesenes Urteil) — kein Modus trägt heute einen solche Plan
(`full-smoke` delegiert an sein Rezept), jeder Fall läuft in der seriellen Spur (Worker 1), und
`MUTATE_JOBS` verteilt keinen Fall — benannte Grenze bis ein Treiber-Schnitt die
Spur-Klassifikation an die host-Rezept-Pläne nachzieht, gemessen an den Trockenplänen von
`test-go`, `test-bats`, `ci-lint` und `full-smoke`.

## Attribution bei aktiver Konkurrenz

Ein zeitgleicher zweiter `mutate.sh`-Lauf auf demselben **Host** liegt nicht an diesem
Laufs Lock — der Lock serialisiert denselben Repo-Weg, nicht den Host —, teilt aber die
Ressourcen, die je Host gelten: Docker-Image-Tags, Build-Cache und das `TMPDIR` der
E2E-Modi. Diese Lage ist die **Konkurrenz-Klasse**, und sie trägt zwei Meldungs-Formen:

1. **Die Warnung je Lauf-Start** (`konkurrenz_pruefen` in `harness/tools/mutate.sh`,
   hinter den brechenden Vorabzügen Inventar-Check und Carrier-Vorabzug): der
   Fingerprint liest `/proc/<pid>/cmdline` und nimmt von jedem Treffer nur die Prozesse,
   deren vorderstes argv-Element auf `harness/tools/mutate.sh` zeigt und deren Ahnenkette
   nicht zum eigenen Lauf führt — die eigenen Worker und Forks tragen dieselbe
   Kommandozeile wie der Lauf selbst. Sie meldet `mutate: Warnung — aktive
   Konkurrenz …` (jede Zeile mit dem `mutate:`-Präfix, das die Konsum-Lesung als
   Kopf-Klasse skippt) und **bricht nicht**: kein ABBRUCH und keine
   Umgebungs-Vorbedingung — die Exit-Klassen (1/2/4/130) bleiben unberührt, die
   Markierung liest der Attributions-Zug, nicht `main()`.
2. **Der Attributions-Zug je Fall-Befund** (`konkurrenz_attribution`, gelesen am
   falscher-Grund-Zweig von `run_case`): trägt ein Fall `# verify: smoke` oder
   `# verify: full-smoke` (die zwei ressourcenschweren Modi) und der Fingerprint
   markierte Konkurrenz, liest der Befund-Grund die Konkurrenz-Klasse statt dem
   Baum-Verdikt („AUSGANG BAUM“): `… falscher Grund — Konkurrenz-Klasse: ein zweiter
   Mutations-Treiber war bei Lauf-Start auf diesem Host aktiv …`. Er bleibt ein
   Fall-Befund — das Rot am benannten Wächter, der Exit und der je-fall-Rot-Stempel
   ([`ADR-0116`](../../docs/plan/adr/0116-mutations-rot-stempel-je-fall.md)
   Festlegung 4) ändern sich nicht; ein Befund an einer Test-Stufe (`test`, `test-go`,
   `test-bats`) liest die Klasse nicht mit.

**Grenze — die Klasse benennt die Umgebung, nicht die Ursache.** Die Meldung sagt,
dass bei Lauf-Start ein zweiter Treiber auf dem Host fuhr; sie sagt nicht, dass er
diesen Fall verursachte. Ein Fall-Befund unter Konkurrenz bleibt rot je Fall, und die
Ursachen-Messung — was der Tail und der zweite Lauf über demselben Prüfgegenstand
sagen — bleibt bei dem, was sie heute trägt (§Grenze, §Zwei Läufe, eine Aussage). Sie
ist kein Deckel-Verdikt und entlastet keinen Fall.

**Grenze — das /proc-Fenster.** Die Lesung misst einmal je Lauf-Start: ein Nachbar,
der zwischen dieser Lesung und dem Fall-Start endet, wird gemeldet, ohne dass er den
Fall noch traf; ein Nachbar, der zwischenzeitlich startet, wird nicht gemeldet, obwohl
er den Fall trägt. Der Rest bleibt ungemessen — die Form behauptet keine
laufzeitnahe Präsenz.

**Grenze — die argv-Grenze des Fingerprints.** Treiber ist ein lebender Prozess,
dessen vorderstes argv-Element auf `harness/tools/mutate.sh` zeigt, gemessen am
Pfad-Ende auf den Dateinamen (`mutate.sh` exakt oder mit `/` davor): argv[1] liest die
make-Aufruf-Form (`bash harness/tools/mutate.sh`), argv[0] die direkte; ein Prozess,
der `mutate.sh` nur als späteres Argument oder als Teilzeichenkette trägt — ein
`tail -f` auf eine Datei namens `mutate.sh`, ein Warteschleifen-Beobachter im
`bash -c`-String — liest der Fingerprint nicht, ein Editor, der das Skript als erstes
Argument offen hält, bleibt Rest-Form. Und die Reichweite der Klasse endet am
Fall-Befund: der Grün-Vorlauf-Abbruch der Herkunft liest die Markierung nicht — unter
Konkurrenz wiederholt sich der Herkunfts-Anlauf in der Baum-Form („AUSGANG BAUM“), die
Konkurrenz-Klasse trägt der Fall-Befund allein.

**Wachen:** die Block-Gruppe „Konkurrenz-Fingerprint und -Attribution" in
[`test/mutate-driver.bats`](../../test/mutate-driver.bats) — der Fingerprint am echten
/proc-argv-Zug gegen einen realen Treiber-Prozess je Aufruf-Form (Happy: Meldung mit
PID und Lauf bricht nicht), die Nicht-Treiber-Grenze je Kommandozeile (die Markierung
nennt die Nicht-Treiber-PIDs nicht), die Reihenfolge hinter den Vorabzügen
(gebrochener Carrier endet an Exit 4 ohne Markierung) und die Attribution je
Marker-Zustand (Happy smoke/full-smoke; Baum-Verdikt unverändert ohne Markierung;
Reichweite nur smoke/full-smoke). Zahn
des Attributions-Zugs:
[`895-konkurrenz-attribution-entzug`](../../test/mutations/895-konkurrenz-attribution-entzug.sh)
(entzieht den Aufruf, die beiden Befund-Fälle färben rot). **Was kein Wächter hält:**
die Abwesenheits-Seite des Fingerprints am realen Host-State — ein zeitgleicher
entfernter Lauf liest der /proc-argv-Zug mit, so dass eine „keine Konkurrenz“-Aussage
über dem lebenden Host umspringen kann; die Negative-Seite mißt die Marker-Leerlauf-
Seite der Attribution, nicht den Host-State.

## Gültige Färbungs-Läufe (seit slice-sprach-gates-host-wege-v1)

Ein Färbungs-Beleg der Fall-Anlage trägt nur aus einem Lauf, der die Vorabzüge
passiert hat (Inventar-Check, Carrier-Vorabzug): fällt ein Mutations-Lauf an der
Infrastruktur-Fallklasse, trägt kein Fall der Menge einen gültigen Beleg — der
Stempel eines solchen Laufs belegt keine Färbung, und die Fälle wiederholen an
der Vorabzug-gesicherten Fassung, nicht über dem Stempel des ungültigen Laufs
(Klasse der vier CI-Zweige von
[slice-sprach-gates-host-wege-v1](../../docs/plan/planning/done/slice-sprach-gates-host-wege-v1.md),
Verifikations-Bericht 2026-11-30).

Ein Wächter über der Gültigkeits-Klasse existiert nicht — die Vorabzüge tragen
ihre Zahn-Prüfung je Form (§Umgebungs-Vorbedingung), die Gültigkeits-Seite
selbst liest kein Gate; Träger ist diese Prosa und der je-Fall-Rot-Stempel des
gültigen Laufs.

## Der Grün-Vorlauf in zwei Zügen

Der Vorlauf spaltet in zwei Züge
([`ADR-0120`](../../docs/plan/adr/0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md)
Festlegungen 1–2) · seit slice-mutations-vorlauf-split-v1:

1. **Der Basis-Zug — einmal je Lauf, fail-closed.** Unmittelbar nach den Isolationskopien,
   vor dem ersten Fall, fährt der Treiber an der Kopie 1 die Basis-Suite — `make test-bats`
   und `make test-go` ganz, je Stufe, die ein Modus des Laufs trägt: der Modus `test`
   trägt beide, jeder Einzelmodus seine, und ein Mix aus Einzeltokens (`test-go` neben
   `test-bats`) fährt JEDE vorkommende Stufe. Ein Token, für das `failure_form` kein
   Fehlschlag-Muster kennt, bricht am Fächer ab (`mutate: ABBRUCH — Basis-Zug:
   unbekannter Modus …`).
   Rot dort bricht den Lauf **vor der ersten Mutation** ab
   (`mutate: ABBRUCH — make <stufe> ist in der isolierten Kopie ohne Mutation rot.`),
   mit derselben Meldungs-Form wie der Stufen-Vorlauf unten. Der Beweis gilt über dem
   Basis-Baum, aus dem alle Kopien isolieren; er schreibt nichts.
2. **Der Fall-Zug — der benannte Wächter, vor grün, nach rot.** Ein Fall, dessen
   `# expect:`-Zeile einen einzelnen Wächter-Namen trägt, fährt vor der Mutation das
   Narrow-Target in seiner Kopie und nach ihr dasselbe Target: Bats über
   `bats -f <filter> test/` (Wortlaut-Filter, ERE-Metazeichen entkoppelt), Go über
   `go test -count=1 -v -run <filter> ./...` (das `-v` ist das Treffer-Kennzeichen: ohne
   es trägt ein Filter ohne jeden Treffer dasselbe Protokoll-Bild wie ein Treffer-Set).
   Grün vor der Mutation ist Zusage — rot dort
   meldet den Fall laut als Befund („faellt schon VOR der Mutation …"), statt den Ausgang
   der Mutation zuzurechnen; nach der Mutation gilt die Rot-Form wie bisher
   (`form_matched` am selben `# expect:`-Text). Ein Filter, der NULL Tests fährt, bricht
   schon im Vorlauf laut („kein Test je Filter: der Narrow-Zug … fuhr NULL Tests“ —
   `narrow_leer` zählt die ok/not-ok-TAP-Zeile in bats, die `=== RUN`-Zeile in Go); ein
   Filter, der einen ANDEREN Namen trifft, trägt `form_matched` nach der Mutation
   („rot, aber … falscher Grund“). Den env-Auszug trägt auch dieser
   Direktaufruf (`env -u MUTATE_CASES …`, Carrier-Pfad wie beim `make`-Zug).

**Fälle ohne Narrow-Target** bleiben bei der heutigen Form:
`# verify:`-Stufen oberhalb der beiden Test-Stufen (`smoke`, `ci-lint`, `shell-lint`)
und Erwartungen, die keinen einzelnen Namen tragen (leer, mehrzeilig) — für sie fährt der
Stufen-Vorlauf weiter faul je Worker und Modus in dessen Kopie, und
der Fall-Sensor-Lauf bleibt `make <modus>`.

**Die Stufe `full-smoke` fährt ihren Voll-Vorlauf je Fall der Stufe** · seit
slice-mutate-shard-vorlauf-serie-fuer-full-smoke-verifizierte: für jeden Fall mit
`# verify: full-smoke`, unmittelbar vor der
Fall-Färbe — der Treiber entscheidet an der Stufe, nicht am Narrow-Target
(`mutate.sh`, `if [ "$mode" = "full-smoke" ]`); der Narrow-Kontext der Fall-Züge bleibt in der
Herkunfts-Form von
[ADR-0120](../../docs/plan/adr/0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md)
Festlegungen 1–2 stehen und trägt die Reichweite dieser Stufe nicht. Nach dem Voll-Vorlauf fährt
der Fall seine bisherige Form — Narrow-Zug am benannten Wächter, wo einer ableitbar ist, sonst
`make full-smoke` (rot erwartet). Ein roter Vorlauf liest als benannter Treiber-Befund dieses
Falls („Treiber: der Voll-Vorlauf 'make full-smoke' ist in der Kopie rot …"), ohne den Lauf zu
brechen — ihr Fall-Satz trägt je Fall ein Urteil statt ohne Ergebnis zu stehen. Die
Abbruch-Meldung des Basis-Zugs nennt die Stufe; die eines
Narrow-Vorlaufs steht am Fall-Namen im Bericht mit dem Tail des Logs. Das Reichweiten-Negativ
trägt die ADR Festlegung 3: ein Fall, dessen Scheitern zwischen Basis-Zug und
Wächter-Zug liegt (Fixtur, Träger-Ablage der Kopie, Umfeld-Befund), hat keinen je-Fall-
Suite-Beweis mehr.

## Teillauf

`make mutate MUTATE_CASES='<fall> <fall> …'` fährt nur die genannten Fälle. Ein Name ist der
Fall-Name, wie ihn `mutate: BEFUND  <fall>` nennt, mehrere sind durch Leerzeichen getrennt; die
Reihenfolge der Ausgabe ist die sortierte des Verzeichnisses. Das Gegenstück ohne Filter — der
volle Lauf — ist lokal an `MUTATE_FORCE=1` gebunden; ohne beides bricht der Lauf an der
Vollauf-Sperre ab (§Sperren), sofern kein Beleg ihn entlastet. Ein leerer Wert (gesetzt, ohne
Namen), ein unbekannter und ein doppelt genannter Name enden mit
`mutate: ABBRUCH — MUTATE_CASES …` und dem Namen, bevor eine Isolationskopie entsteht
(Skript 1, über `make` 2; `select_cases` in `harness/tools/mutate.sh`). Die Vollständigkeits-Prüfung
gilt über der gewählten Menge.

**Die Auswahl erreicht nur die Fall-Wahl.** Vorlauf- und Fall-Sensor-Zug laufen ohne eine
treiber-eigene Lauf-Variable (`MUTATE_CASES`, `MUTATE_FORCE`, `MUTATE_JOBS`,
`MUTATE_STALL_SECONDS`): der env-Auszug an jedem inneren Zug — make-Zug wie
Narrow-Direktaufruf (bats/go)
([`ADR-0114`](../../docs/plan/adr/0114-mutations-gruen-vorlauf-je-driftfaecher.md) Festlegung 2),
und die geschachtelten greift-Züge der bats-Suite lesen die Auswahl nicht still aus der
Umgebung — sie tritt in `test/mutate-driver.bats` nur, wo ein Fall sie ausdrücklich setzt.
Gehalten wird der Zug vom Fall
`849-teillauf-selektor-erreicht-den-inneren-make-zug-nicht` (seine Mutation entzieht den
Auszug; der Teillauf bricht dann am Grün-Vorlauf der Leack-Probe im Wächter) und von den
Blöcken „Teillauf: MUTATE_CASES". **Grenze:** die Wrapper-Fälle dieser bats-Datei trägt der
Suite-Einstieg; ein bats-Aufruf über eine Suite ohne solchen Einstieg nimmt ihre
Umgebungs-Variablen ungehindert auf, und der Treiber-Zug misst das nicht — er kann es nicht,
seine make-Züge führen den Auszug schon im Bestand. Die zweite Hälfte trägt der Wächter nicht:
die Fall 825/849-Mutation entzieht den Auszug an **beiden** make-Zügen (Vorlauf und
Fall-Sensor-Zug zugleich), und messbar färbt allein die Vorlauf-Hälfte — eine
Auszug-Entziehung **nur** am Fall-Sensor-Zug (`run_case`-verify) färbt nichts, weil kein
Prüfbereich der Suite die Anfrage-Variable am inneren Sensor-Zug liest; ein Sensor, der
diese Zeile isoliert hält, existiert nicht (je Form der Review 6159ee88 F-1).
· seit slice-mutate-cases-leakt-nicht-am-teillauf (Paarung (a) je §7 des Slices).

**Der Beleg-Slot bleibt unberührt.** Der Slot trägt die Aussage „der letzte **volle** Lauf über
diesem Prüfgegenstand war grün"; nur ein voller Lauf schreibt sie, nur ein voller Lauf löscht sie.
Ein Teillauf fährt auch dann, wenn ein Beleg zum aktuellen Schlüssel steht (der Filter ist eine
ausdrückliche Anfrage), schreibt den Slot nie — auch bei grünem Ausgang nicht —, löscht ihn nie —
auch bei einem Befund nicht — und führt die Sofort-Entwertung nicht aus. Ein Befund im Teillauf
widerlegt den Slot nicht von selbst; er steht im Exit und in der Ausgabe dieses Laufs.

**Die Ausgabe sagt, was der Lauf nicht ist:** die Zeile `mutate: TEILLAUF <n> von <total> — kein
Beleg …` (auch bei einem Befund), der Prüfgegenstand-Schlüssel (`mutate: Pruefgegenstand <hash>`,
oder `nicht berechenbar`) und die Namen der `ok`-Fälle. Die Kosten des Teillaufs nennt sein eigener
Bericht (`report_times`); Isolationskopie und Grün-Vorlauf fallen je Worker an, gespart wird der
Fall-Anteil. Gehalten wird das von `test/mutate-driver.bats` (Blöcke „Teillauf: MUTATE_CASES") und
den Fällen 453 bis 458 in `test/mutations/`.

## Skip-Lesung — deckende je-Fall-Rot-Stempel springen (ohne `MUTATE_FORCE`)

Ohne `MUTATE_FORCE` liest die Fall-Auswahl des Laufs je Fall die Deckung über die **geteilte
Konsum-Lesung** (`harness/tools/mutate-keys.sh konsum` — dieselbe Lesung, die der Nacht-Vollsweep
je Shard über [`make mutate-konsum`](../../harness/README.md) liest; die Auswertung des Ergebnisses
trägt je Aufrufer). Ein Fall springt nur, wenn sein Stempel `.harness/state/mutate-rot-<fall>.key`
([`ADR-0116`](../../docs/plan/adr/0116-mutations-rot-stempel-je-fall.md) Festlegung 1) **und** der
gedeckte je-Check-Key seiner `# verify:`-Prüf-Klasse decken (Festlegung 4); fehlt ein Teil, fährt
der Fall (fail-closed,
[`MR-017`](../../harness/conventions.md#mr-017--default-regel-für-emittierte-prüfbereiche-fail-closed)),
und das liest er je Fall aus demselben Satzerzeuger — der Satz eines Falls, dessen Anlage bricht
oder einen Modus ohne baum-abgeleiteten Schlüssel trägt (`narrow_sensor`, `smoke`), fährt ebenso.
Brach die Lesung selbst (der Satzerzeuger führt am Ort nicht), fahren **alle** genannten Fälle,
laut: `mutate: Deckungs-Lesung brach — alle genannten Faelle fahren (fail-closed, …)` —
fail-closed je
[`MR-017`](../../harness/conventions.md#mr-017--default-regel-für-emittierte-prüfbereiche-fail-closed).
Die
Auswahl liest die Deckung einmal je Fall-Satz (nicht je Fall einzeln); der Skip ist ein Lesen-Zug —
er schreibt und entzieht keinen Stempel und berührt den Beleg-Slot nicht.

**Reichweite der Lesung.** Sie sitzt NACH dem Beleg-Ausgang und der Vollauf-Sperre: ein Beleg
entlastet den Aufruf, die Sperre bricht, bevor ein Fall decken liest — die Lesung trägt die
Teilläufe und CI-Shards (`MUTATE_CASES` ohne `MUTATE_FORCE`); der lokale Vollauf läuft nur über
`MUTATE_FORCE=1` und umgeht sie, ihn erreicht der Skip nicht.

**`MUTATE_FORCE=1` re-färbt alles.** Der FORCE-Sinn erweitert sich: er bleibt die Zustimmung zum
vollen Lauf (Sperre frei, Beleg-Übersprung aus) und überschreibt zusätzlich den Skip — kein
deckender Fall springt. Ohne FORCE springt er; die Vollauf-Sperre behält ihren Rand.

**Leerer-Bestand-Lesart.** Ein leerer Stempel-Bestand ist kein Fehler: die Lesung antwortet je
Fall „fährt“, wenn sein Stempel fehlt — der Erstbestand-Übergang fährt
([`ADR-0116`](../../docs/plan/adr/0116-mutations-rot-stempel-je-fall.md) Festlegung 5, Erstbestand
leer). Sie ist die inverse Lesart zur Ausgabe-Konvention des Konsum-Modus: dessen **leere Ausgabe**
heißt „keiner der genannten Fälle fährt“ (leere Anfrage), während der Lauf die Abwesenheit von
Stempeln als alles-fahrend liest — ein gelesener Satz, kein Code-Rückfall in einen Fehler.

**Die SKIP-Meldung nennt, was der Lauf nicht misst:** `mutate: SKIP <n> von <m> — deckende
je-Fall-Rot-Stempel (Stempel + gedeckter je-Check-Key, geteilte Konsum-Lesung): <fälle>` samt der
Zeile `Die geskippeten Faelle misst dieser Lauf NICHT — keine Rot-Fahrt am benannten Waechter; die
Rot-Aussage steht im Stempel-Bestand (.harness/state/mutate-rot-<fall>.key, ADR-0116), nicht in
diesem Lauf.` Die Fall-Zahlen des Laufs zählen ihn nicht mit: die `TEILLAUF <n> von <total>`- und
`ok`/`Befund`-Zeilen lesen über den fahrenden Fällen. Decken alle genannten Fälle, endet der Lauf
**ohne Fall-Lauf** mit Exit 0 — `mutate: SKIP <n> von <n> — alle genannten Faelle decken; kein
Fall-Lauf.` — und behauptet kein Grün über nichts gemessenes: die Meldung trägt die Nicht-Messung.

**Koherenz-Klausel:** der Deckungs-Satz steht einmal — in
[`ADR-0116`](../../docs/plan/adr/0116-mutations-rot-stempel-je-fall.md) Festlegung 4; dieser
Abschnitt trägt die Lauf-Auswertung, keine zweite Form-Definition.

**Wachen:** die Blöcke „SKIP-Lesung“ in `test/mutate-driver.bats` (deckend · Stempel ohne
gedeckten Key · fehlender Stempel · FORCE · leerer Bestand · Lesung brach · Alle decken) und die
Fall-Anlagen `885-stempel-skip-deckend-skippt`, `886-stempel-skip-key-ohne-deckung-faehrt`,
`887-stempel-skip-stempel-fehlt-faehrt`, `888-stempel-skip-force-refaerbt`,
`889-stempel-skip-leerer-bestand-faehrt` in `test/mutations/` (je Form ein Rot am realen Treiber)
· seit slice-mutate-lauf-stempel-skip. **Was kein Wächter hält:** der konsultierte Bestand am
Konsum-Schritt der CI und die Lesung des Treibers laufen zwei make-Züge über denselben Stand —
kein Sensor hält beide gegen denselben Commit; ein Fall, dessen Anlage zwischen den beiden Zügen
wechselt, liest der konsum-Schritt und die Treiber-Lesung je für sich, jeder fail-closed.

**Der Vorlauf-Modus-Satz leitet sich je Skip-Lesung der Fall-Auswahl ab.** Die Lesung steht in
`main()` vor der `used_modes`-Ableitung: der Basis-Zug
([`ADR-0120`](../../docs/plan/adr/0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md)
Festlegung 1) trägt nur die Modi der fahrenden Fälle — die deckenden Fälle eines Skip tragen den
Vorlauf nicht. Messstelle ist die Meldung `mutate: Basis-Zug einmal vor dem Fork (Kopie 1) —
<stufen>, keine Mutation …`. Die Rand-Formen am selben Ort: mit `MUTATE_FORCE=1` liest der Lauf
die Lesung nicht — die vollen Auswahl-Modi tragen den Vorlauf; decken alle genannten Fälle, endet
der Lauf je Exit 0 vor der Isolationskopie — es steht kein Vorlauf.

Gehalten wird die Kopplung von drei Fällen der Blöcke „SKIP-Lesung“ in `test/mutate-driver.bats`
(die Meldung nennt nur die Stufe des fahrenden Falls · Filter-Entzug · Block hinter die
`used_modes`-Ableitung versetzt) und von der Fall-Anlage `894-vorlauf-modi-nur-fahrende` in
`test/mutations/` (Filter-Entzug am echten Quell-Bestand, Rot am echten Treiber)
· seit slice-mutations-vorlauf-je-faehrenden-modi. **Grenze:** die Kopplung misst an der Meldung.
Stufen ohne Vorlauf-Anteil (`smoke`, `full-smoke`, `ci-lint`, `shell-lint`, der Pseudo-Modus `-`)
tragen keinen Basis-Zug und keinen Kopplungs-Beweis; die Versetz-Form hält der Fixture-Fall — der
Mess-Fall bewegt den Block am je Lauf aus dem Quell-Bestand kopierten Treiber, ein eigener
Anlage-Fall am Host-Baum existiert dafür nicht. Und die exakte Meldung des Happy-Falls bindet an
die heutige Stufen-Zuordnung des Fächers: eine legitime Änderung an ihr färbt den Wächter mit und
braucht den Fall-Zug nach, gegen die Kopplung richtet er sich weiter.

## Lokaler Weg für `# verify: full-smoke`-Fälle auf macOS

**Eine Hilfe ohne Anspruch.** Host dieses Sensors (`make mutate`, ebenso `make mutate-auswahl` und
`make mutate-greift`) ist Linux; macOS ist dafür nicht getragen, Beleg-Ort ist CI auf frischem Klon
(`AGENTS.md` §3.9). Der Weg unten ist ein Umweg: ein Lauf darüber ist kein Beleg. Die Aussage
betrifft die Dogfood-Läufer dieses Repos, nicht das Produkt-Binary — dessen Anforderungen
([`LH-QA-03`](../../spec/lastenheft.md#lh-qa-03--minimale-abhängigkeiten),
[`LH-QA-04`](../../spec/lastenheft.md#lh-qa-04--plattform-matrix)) bleiben unberührt. Ein Wächter für
diese Deklaration existiert nicht: kein Test weist den Lauf auf einem Nicht-Linux-Host ab.

Gemessen ist dieser Weg auf macOS (Docker über Colima). Auf einem solchen Host läuft ein Fall mit
`# verify: full-smoke` so:

```sh
SMOKE_ARTIFACT_TARGET=artifact-host MUTATE_CASES=<voller Fallname> make mutate
```

**Voraussetzung: GNU-`sed` vor dem BSD-`sed` im `PATH`.** Gemessen ist Homebrew `gnu-sed`:

```sh
PATH=/opt/homebrew/opt/gnu-sed/libexec/gnubin:$PATH SMOKE_ARTIFACT_TARGET=artifact-host MUTATE_CASES=<voller Fallname> make mutate
```

Ohne GNU-`sed` scheitert das Fall-Skript, und der Treiber meldet `BEFUND … Mutations-Skript
scheiterte: sed: 1: "internal/span/emit.go ": command i expects \ followed by text` mit
`0 ok, 1 Befund(e)`; auch `make mutate-greift` und damit `make gates` sind rot
(`mutate-greift: 653 Fall/Faelle, 7 greifen, 646 Befund(e)`; mit GNU-`sed`: `653 greifen, 0
Befund(e)`). Ob ein anderer Installationsweg für GNU-`sed` dasselbe leistet, ist ungemessen. Zu den
übrigen GNU-Werkzeugen steht der Absatz „Der Modus braucht GNU-Werkzeuge auf dem Host“ weiter unten.
Die Aufrufe unten setzen den `PATH` voraus und nennen ihn der Kürze halber nicht mehr.

Die Variable wählt, wie bei `make full-smoke-host`, das Make-Ziel `artifact-host` (Träger für den
Host cross-kompiliert) statt `artifact`. **Ohne sie** bootstrappt `full-smoke` mit dem
Linux-Binary des Containers auf dem Host und endet mit `cannot execute binary file: Exec format
error` und `full-smoke: FEHLER — der Bootstrap (sprachlos) … ist NICHT Exit 0 (Exit 126)`; der
Treiber meldet dann `BEFUND  worker-1 …` und der Lauf endet über `make` mit 2.

Grenzen, gemessen am Fall `171-feldliste-ausserhalb-des-geprueften-bereichs` (macOS, `make mutate`
mit der Variable: `mutate: 1 ok, 0 Befund(e)`, 194 s Wanduhr, davon Grün-Vorlauf 157 s, der Fall
selbst 16,6 s; ohne die Variable endet derselbe Aufruf nach 20 s mit Exit 2 und der Meldung oben):

- Der Rahmen ist macOS mit Colima. Für Linux/arm64 und Windows ist die Variable weder gemessen
  noch ausgeschlossen. Dass ein Linux/amd64-Host sie nicht braucht, folgt aus der Plattform des
  im Container gebauten Binaries und ist nicht gemessen.
- Gemessen sind Einzel-Fälle. Eine Kollision paralleler Worker an der Docker-Tag-Vergabe ist
  übernommen, nicht neu gemessen: beobachtet am Tag `ai-harness-init:test` im Grün-Vorlauf
  (`make test-go`) eines gemischten Mehr-Fall-Laufs (Fälle 111, 501, 502, 608, 609;
  `No such image: sha256:…`). `full-smoke`-Fälle laufen laut Treiber in der seriellen Spur; ob
  ein Mehr-Fall-Lauf nur aus `full-smoke`-Fällen kollidiert, ist ungemessen. Ein Mehr-Fall-Lauf
  ist nicht zugesagt.
- `MUTATE_CASES` verlangt den vollen Fallnamen (ohne `.sh`); mehrere Namen trennt ein Leerzeichen,
  kein Komma.
- Den Grün-Vorlauf zahlt jeder Aufruf neu; die Messung (157 s; eine zweite Einzelmessung
  auf demselben Host-Typ: 111 s) ist ein Einzelwert, kein Erwartungswert — die Größenordnung liegt bei mehreren Minuten je Aufruf.
- Kein Wächter hält diese Aussage: keine Prüfung liest den Aufruf dieses Abschnitts gegen den
  Treiber oder das `Makefile`. Träger ist der Lauf, der sie schreibt.

## Meldung eines roten Grün-Vorlaufs

Ist `make <modus>` in der Isolationskopie ohne Mutation rot (`green_prerun`), nennt die Meldung
auf stderr zuerst die Fehlschläge des Logs — jedes bats-`not ok` samt seinen folgenden
`#`-Diagnose-Zeilen und jede Go-Zeile `--- FAIL`, nicht auf eine Zeilenzahl begrenzt (nur, wenn
das Log eine solche Zeile trägt) — und danach die letzten zwölf Zeilen des Logs. Die Diagnose
gilt nur für bats; bei Go zeigt die Meldung allein die `--- FAIL`-Zeile, die Ursache steht in den
eingerückten Folgezeilen und bleibt dem Tail. Ein Absturz ohne TAP-Zeile (hart beendeter Prozess),
ein Sensor ohne TAP und ein Go-Build-Fehler (`FAIL pkg [build failed]` ohne `--- FAIL`) tragen
keine Fehlschlag-Zeile; dann bleibt nur der Tail. Gehalten wird bats-seitig das `not ok` samt
Diagnose und Go-seitig die `--- FAIL`-Zeile (je ein Fall in `test/mutate-driver.bats`), nicht die
Go-Folgezeilen.
Gehalten wird das von `test/mutate-driver.bats`, Fall „der abgebrochene Gruen-Vorlauf nennt ein
fruehes not ok trotz spaeterer ok-Zeilen". Die Meldung nennt nicht die Ursache der Fehlschläge,
und sie unterscheidet einen Umgebungsfehler (Docker-Aussetzer) nicht von einem Test-Fehlschlag.

## Zwei Läufe, eine Aussage

Ein voller Lauf, der Bilder baut und Container startet, kann an der Infrastruktur enden
(Registry-Zeitüberschreitung, Daemon-Zustand), bevor der Fall urteilt. Ein Bericht darf dann die
Vereinigung der `ok`-Mengen zweier Läufe als Aussage tragen — Hauptlauf und Teillauf, oder zwei
volle Läufe am identischen Baum —, **nur wenn** alle drei Bedingungen gelten:

1. **Beide Läufe nennen denselben Prüfgegenstand-Schlüssel** (`mutate: Pruefgegenstand <hash>`).
   Ein Teillauf nennt die Zeile in seiner Ausgabe, ein voller Lauf nach seinem Bericht — auch
   mit Befund und auch dann, wenn ein Worker wegen eines roten Grün-Vorlaufs in seiner Kopie
   abbricht (`main` läuft danach bis zum Bericht weiter; kein Test hält die Zeile für diesen
   Zweig). Endet der volle Lauf vor seinem Bericht, steht keine Zeile da, und es gibt keinen
   Hauptlauf im Sinne dieser Regel: bei einer Sperre, beim Grün-Vorlauf vor dem Fork
   (`make test-go`) und bei einem Signal (der `ABGEBROCHEN`-Bericht nennt keinen Schlüssel; im
   Code gelesen, nicht gefahren). Nennt einer der Läufe keinen oder einen anderen Schlüssel,
   sind es zwei Aussagen über zwei Bäume.
2. **Jeder Fall, der in einem der beiden Läufe nicht `ok` ist, trägt dort eine gelesene Ursache,
   die nicht dem Fall entstammt, und ist im anderen Lauf `ok`.** Rot aus dem falschen Grund: die
   Fehler-Form passt nicht zum erwarteten Wächter, die Meldung nennt die Infrastruktur. Ein Fall,
   dessen Befund sein eigener ist (`blieb GRUEN`, `rot, aber … falscher Grund` am Wächter selbst,
   Mutation griff nicht), und ein Fall, der in keinem der beiden Läufe `ok` ist, gehören nicht in
   die Vereinigung.
3. **Die Aussage steht im Bericht, nie im Slot.** Der Slot bleibt ein Beleg des vollen Laufs;
   die Vereinigung schreibt ihn nicht.

**Grenze:** die Vereinigung sagt etwas über den Ausschnitt jedes der zwei Läufe und über die
Vereinigung ihrer `ok`-Mengen, nicht über einen einzelnen grünen Vollauf. Der Docker-Cache-Rest aus
[`ADR-0035`](../../docs/plan/adr/0035-beleg-statt-lauf-und-die-bezugsmenge-des-schluessels.md)
Festlegung 4 gilt weiter (Cache-Zustand und Host-Werkzeuge deckt kein Schlüssel). Kein Doku-Modul
hält den Inhalt dieser Regel — sie ist Prosa; der Träger ist die Rolle, die den Beleg liest
(Verifier), und sie liest die Ausgabe beider Läufe, nicht den Slot.

## Greift-Modus (`make mutate-greift`, in `make gates`)

**Vertrag:** `harness/tools/mutate.sh --greift` fährt je Fall allein Bedingung 2 des Treibers
(*„Mutation hat nicht gegriffen"*): die Dateien aus `# files:` werden einzeln in ein frisches
Verzeichnis außerhalb des Repos kopiert, das Fall-Skript läuft dort, und jede Datei muss danach
einen anderen Inhalts-Hash tragen. Fehlt das bei einem Fall — oder löst seine `# files:`-Angabe
nicht auf genau eine Datei auf, oder scheitert sein Skript in der Kopie —, meldet eine Zeile
`mutate-greift: BEFUND <fall> — …`, und der Lauf endet mit Exit 1. Kein Grün-Vorlauf, kein
Sensor-Lauf, kein Lock, kein Beleg-Slot, kein Docker. Beim Direktaufruf
`bash harness/tools/mutate.sh --greift` engt `MUTATE_CASES` ein wie beim vollen Lauf; das Rezept
`make mutate-greift` — der Weg in `make gates` — nimmt es aus der Umgebung heraus, dort läuft
jeder Fall. Vorher- und Nachher-Hash werden je exaktem Pfad verglichen; ein Pfad, der Präfix
eines anderen ist, liest nur seinen eigenen Wert. Ein leeres Fall-Set ist ein Befund. Damit fällt ein Anker, den eine berechtigte Änderung
am Quellbestand verschoben hat, am Commit statt im Nacht-Lauf.

**Sensor:** `test/mutate-driver.bats`, Fälle „greift: …" — rot an den Fall-Fassungen 29 und 247
aus dem Stand `98bfab0b^` (Fixtures unter `test/fixtures/mutate-greift/`, byte-gleich zu
`git show 98bfab0b^:test/mutations/<fall>.sh`), grün an denselben Fällen im Bestand. Diese zwei
Fälle rufen `greift_main` über `source`; den Pfadvergleich hält der Fall „greift: ein Pfad, der
Praefix eines anderen in # files: ist, …". **Die Verdrahtung hält zwei Tests, je eine Hälfte:**
`test/gate-nachweis-kante.bats` hält, dass `mutate-greift` an der Kante von `record-gates` hängt
— nicht, was sein Rezept tut. Das Rezept hält der Fall „greift: das Rezept von make mutate-greift
faehrt mutate.sh --greift als Prozess …": er liest das Rezept aus dem gelebten `Makefile`, fährt
es als Prozess in einer Kopie (Treiber, Fixtures 29/247 als Fall-Set, ihre zwei Quelldateien) mit
`MUTATE_CASES` in der Umgebung und verlangt beide Befunde über das ganze Set. Zähne:
`test/mutations/635-greift-modus-uebersieht-ungegriffenen-anker.sh` (der Modus sammelt keine
ungegriffene Datei), `636-greift-einstieg-faehrt-den-modus-nicht.sh` (`--greift` ruft
`greift_main` nicht) und `637-greift-rezept-laesst-mutate-cases-durch.sh` (das Rezept lässt
`MUTATE_CASES` durch).

**Laufzeit:** Der Zuwachs von `make gates` ist die Differenz zweier Läufe in derselben Lage, einmal
mit dem Rezept `@true` an Stelle des Modus und einmal mit dem Modus:
`a0=$(date +%s.%N); make gates; a1=$(date +%s.%N)`, gemessen am 2026-10-09 auf einem Host mit 20
Kernen (`nproc`) bei warmem Docker-Cache. Ergebnis: 175,8 s gegen 194,0 s, also **18,2 s** Zuwachs.
Der Modus allein brauchte 18,2 s für 622 Fälle (`time bash harness/tools/mutate.sh --greift`,
user 7,1 s, sys 14,8 s). Den Preis trägt der Host-Kern, das heißt Prozessstarts und Dateisystem
für eine Kopie je Fall; Docker ist nicht beteiligt. **Kein Erwartungswert:** Die Zahl wächst mit
dem Fall-Bestand. Nicht gemessen ist die Laufzeit auf dem CI-Runner und bei kaltem Seiten-Cache.

**Grenze:**

- Grün heißt *der Anker trifft*, nicht *der Wächter wird rot* — das bleibt Sache des vollen
  Laufs (Nacht-Workflow). Ein Anker, der die falsche Stelle trifft — eine Zeilennummer, ein zu
  breites Muster —, geht durch.
- Ein Fall-Skript, das außer seinen `# files:` weitere Dateien liest, scheitert in der Kopie und
  wird als Befund gemeldet; der Modus setzt voraus, dass der Patch allein über die `# files:`
  wirkt.
- Die `# expect:`-Zeile liest der Modus nicht.
- Dass die Fixtures den Stand `98bfab0b^` tragen, hält kein Sensor — der bats-Container trägt
  kein git; Träger ist der Lauf, der sie anlegt.
- **Der Modus braucht GNU-Werkzeuge auf dem Host.** Er läuft ohne Container, also mit dem `sed`,
  `mktemp` und `sha256sum` des Hosts. Die Fall-Skripte nutzen `sed -i` ohne Suffix-Argument
  (`grep -l 'sed -i' test/mutations/*.sh | wc -l`) und `\t` im Muster
  (`grep -lF '\t' test/mutations/*.sh | wc -l`), der Treiber `mktemp -d -p`. Das sind GNU-Formen;
  `AGENTS.md` §3.9 nennt als Host-Bedarf `git`, GNU `make` und die Inventar-Werkzeuge
  (`docker` ist Werkzeug-Weg, keine Gate-Pflicht), nicht GNU `sed`. Auf
  macOS mit BSD-`sed` scheitern die Fall-Skripte (`sed: 1: "…": command i expects \ followed by
  text`; `make mutate-greift`: `7 greifen, 646 Befund(e)`), mit Homebrew `gnu-sed` vor dem BSD-`sed`
  im `PATH` greifen alle (`653 greifen, 0 Befund(e)`). Für `mktemp` und `sha256sum` auf einem Host
  mit BSD-Werkzeugen ist das Verhalten nicht gemessen. Mit `make comment-claims`
  teilt der Modus nur die Ausführung ohne Container; `harness/tools/comment-claims.sh` nutzt
  keine dieser Formen (`grep -cE 'sed -i|mktemp -d -p' harness/tools/comment-claims.sh` → 0).
  Die CI läuft auf einem GNU-Runner; das deckt den Lauf dort, nicht einen anderen Host.

## CI-Branch (`make mutate-auswahl`, `make mutate-branch`)

**Welcher Weg.** `make mutate-auswahl SLICE=<kennung>` berechnet die Fallmenge eines Slice über
`<Claim-Commit>..HEAD` — der Claim-Commit ist der Commit, der
`docs/plan/planning/in-progress/<kennung>.md` anlegt; fehlt er, bricht das Werkzeug mit Exit 2 ab.
Gewählt ist jeder Fall unter `test/mutations/`, dessen `# files:`-Angabe eine geänderte Datei
trifft, und jeder geänderte oder neue Fall selbst. Gelesen wird die Menge diff-geleitet: eine
Einleserunde über den Bestand baut den Muster-Index (`muster_zu_regex`, `*` über `/` hinweg),
dann geht jeder geänderte Pfad gegen diesen Index — die Ausgabe (Fallmenge, Sortierung)
bleibt dieselbe wie bei der je-Pfad-Einlese-Form, und die Gleichheit beider Formen hält
`test/mutate-auswahl.bats` über einem Pfad-Satz der Vorgang-Größe · seit
slice-mutations-vorlauf-split-v1. Das Werkzeug fällt das Urteil, die Schwelle
steht allein in `harness/tools/mutate-auswahl.sh` (`SCHWELLE`): bis dahin Exit 0 mit der Zeile
für den lokalen Lauf, darüber Exit 10 mit dem Push
`git push origin HEAD:refs/heads/mutate/<kennung>-<sha8>` — `<sha8>` sind die ersten acht Zeichen von
`HEAD`. Die Exit-Codes sind die des Skripts: Das `make`-Ziel reicht sie nicht durch, es meldet
„Fehler 10“ bzw. „Fehler 2“ und endet in beiden Fällen mit Exit 2. Am `make`-Aufruf erkennt man
den CI-Weg deshalb an der Meldung „Fehler 10“ und an der ausgegebenen `git push`-Zeile. Jeder Lauf ist damit ein neuer Ref, und kein Push braucht `--force`; das Werkzeug gibt
keinen aus. Die verschachtelte Form `mutate/<kennung>/<sha8>` lehnt git ab, solange ein Ref
`mutate/<kennung>` besteht.

**Der Lauf.** Der Push startet `.github/workflows/mutate-branch.yml`: Schritt `lauf` prüft den
Form `mutate/<kennung>-<sha8>` — `<kennung>` aus `[a-z0-9-]`, sonst Exit 2 — samt `<sha8>` gegen den
Tip, überspringt einen Tip, der allein `mutate-ergebnis.txt` ändert, und gibt Shard-Zahl und
Matrix aus `CI_SHARDS` (`harness/tools/mutate-auswahl.sh`) aus; Job `shard` und Job `ergebnis` lesen
beide diesen Output, keine Shard-Zahl steht im Workflow. Die Shards fahren je `make mutate` über ihren Teil (Zuteilung wie im Nacht-Workflow: schwere Fälle — die
Modi der seriellen Spur von `mutate.sh` — reihum, leichte nach Last aus angenommenen Gewichten je
Sensor-Modus) · seit slice-mutate-shard-vorlauf-serie-fuer-full-smoke-verifizierte: je Fall der
`verify:`-Stufe `full-smoke` trägt der Lauf seinen Voll-Vorlauf unmittelbar vor der Fall-Färbe; ein
roter Vorlauf liest als benannter Treiber-Befund dieses Falls, und der Fall-Satz des Shards trägt
je Fall ein Urteil — „BEFUND (kein Ergebnis im Log)" liest nur, wenn ein Worker ohne Fall-Urteil
endete · Schritt `ergebnis` schreibt die Datei, committet sie über dem geprüften Commit und
pusht ohne `--force` nach genau `refs/heads/<ref>`. Allein dieser Job trägt `contents: write`.
Die `concurrency`-Gruppe ist der Ref: Läufe zu verschiedenen Commits desselben Slice brechen
einander nicht ab.
`ci.yml` läuft auf `mutate/**` nicht.

**Die Klassen-Auswahl (`KLASSE=`) — die Menge ohne Diff-Anker**
(seit slice-mutations-auswahl-verify-klasse). Neben der Diff-Auswahl trägt das
Werkzeug je benannter `# verify:`-Stufe eine Klassen-Form: `KLASSE=<stufe>` in der
Umgebung wählt von `make mutate-auswahl SLICE=<kennung>` **alle Anlagen** unter
`test/mutations/`, deren `# verify:`-Zeile die Stufe trägt — diff-unabhängig, der
Claim-Commit bleibt unberührt. Bekannt ist eine Stufe nur, wenn der Treiber sie
kennt: `failure_form` in `harness/tools/mutate.sh` führt je Stufe ihr
Fehlschlag-Muster, und die Klassen-Form hält **keine zweite Stufenliste** — ein
unbekannter Wert und eine **leere** Ergebnis-Menge brechen den Lauf laut ab
(fail-closed, Exit 2,
[`MR-017`](../../harness/conventions.md#mr-017--default-regel-für-emittierte-prüfbereiche-fail-closed)),
kein „kein Lauf nötig" über einer leeren Klasse und kein vakuum-`gruen`
Ergebnis-File über ihr. Über der Schwelle trägt der Push-Ref die Stufe:
`mutate/<kennung>--klasse-<stufe>-<sha8>` — die `mutate-branch`-Schritte (`lauf`,
`shard`, `ergebnis`) lösen den Klassen-Anteil der Adresse auf
(`adresse_lesen` in `harness/tools/mutate-auswahl.sh`) und der CI-Branch fährt
denselben Fall-Satz, den die lokale Urteils-Form nennt; das Ergebnis-File nennt
die schlichte Kennung, kein `--klasse`-Anhang — das Header-Feld wird vom
Fall-Urteil-Konsum gelesen, nicht der Ref.

**Grenze gegenüber dem Diff-Anker.** Die Diff-Form bleibt voreingestellt
(ohne `KLASSE=`) und bleibt die Anspruchs-Form des
[`MR-090`](../../harness/conventions/MR-090-ein-sensor-haelt-den-anker-am-commit.md):
am diff-getriebenen Pfad hält der Anker den Fall an dem Commit, der die
`# files:`-Menge tatsächlich bewegte. Die Klassen-Form hat **keinen
Anspruchs-Anker** über der Menge — sie wählt Fälle nach der Stufe, ohne dass der
Claim sie geändert hat, und Fälle ohne Anspruch-Nähe fahren je Lauf der Klasse.
Sie ist darum nur im Anspruchs-Kontext zu nennen (ein Slice, dessen Gegenstand
die Klasse ist), und die Fall-Records je Fall bleiben der Beleg der gelaufenen
Läufe ([`ADR-0107`](../../docs/plan/adr/0107-die-mutations-record-granularitaet-ist-je-fall.md)).

**Ergebnisform.** `mutate-ergebnis.txt` an der Branch-Wurzel: Kennung, geprüfter Commit, Basis,
je Shard Exit, Sekunden und Fälle, je Fall `ok` oder `BEFUND` mit Shard, je Fall der Fallmenge des
Slice ohne Beleg `FEHLT`, je gelaufener Fall außerhalb von ihr `UNERWARTET`, Fallmenge, Wanduhr
gesamt (erster Shard-Start bis letztes Shard-Ende) und `Urteil: gruen` oder `Urteil: BEFUND`.
`gruen` heißt: jeder Shard hat einen Beleg mit Exit 0, jeder Fall `ok`, und die gelaufenen Fälle
sind genau die Fallmenge, die das Werkzeug für den Slice berechnet.
Gelesen wird ohne `gh`: `git fetch origin mutate/<kennung>-<sha8> && git show FETCH_HEAD:mutate-ergebnis.txt`.
Der Verifier liest einmal, gleicht den Commit ab und löscht danach diesen Branch und die älteren
desselben Slice (`git ls-remote origin 'refs/heads/mutate/<kennung>*'`, Ablauf in
`.claude/agents/verifier.md`).

**Die Ergebnis-Fassung landet eingecheckt** ([ADR-0103](../../docs/plan/adr/0103-mutations-records-nach-harness-stamp-mutate-und-die-hash-ausnahme.md),
supersedes `ADR-0102` <!-- d-check:ignore (Supersedes-Lineage: der Status-Uebergang entsteht im Architect-Sub-Zug, ADR-0103 Supersedes-Feld) --> in vollem Umfang — Ergebnis-Form, Konsum-Reihenfolge, Granularität und Namensform bleiben,
nur der Ort wechselt):
je abgeschlossenem Lauf-Urteil schreibt die konsumierende Rolle (Implementer am Claim oder
Verifier am Verifikations-Übergang) die Fassung als Beleg-Datei nach
`.harness/stamp/mutate/<slice-kennung>-<sha8-des-geprüften-commits>-<form>.txt` — `gruen` oder
`befund` mit optionalem Qualifikator (`infra`/`last`) für die Klasse aus dem
Beobachtungs-Register —, Kopf mit Run-Id, Attempt, geprüftem Commit und dem Lesekommando ihres
Ausgabe-Kanals ([`MR-051`](../../harness/conventions/MR-051-zahl-beleg-bindet-commit-message-und-register-zaehler.md)-Form)
darunter byte-gleich die Fassung. Die Konsum-Reihenfolge ist lesen → committen (auf `main`)
→ **dann räumen** ([ADR-0083](../../docs/plan/adr/0083-handoff-gate-bindet-an-den-commit-nicht-an-jedes-turn-ende.md):
kein zweiter Träger des Handoff-Gate-Zustands); der Workflow pusht unverändert nicht auf
`main`, und nur der `ergebnis`-Job trägt `contents: write` — auf seinen Branch. Der Records-Baum
ist die committete Stempel-Klasse neben dem nicht-committeten Nachweis-Stempel in
`.harness/state/` ([ADR-0103](../../docs/plan/adr/0103-mutations-records-nach-harness-stamp-mutate-und-die-hash-ausnahme.md)
Festlegungen 1/2, Namens-Kontrast-Zeile); der Working-Tree-Hash nimmt `.harness/stamp/mutate` aus, übriger Inhalt unter `.harness/stamp/` beendet den Lauf fail-closed (Festlegung 2) —
eine Änderung allein unter den Records bewegt den Hash nicht und hält den Nachweis gültig.
**Grenze (ungenannt wäre die Zusage zu viel):** kein Wächter hält diese Ablage-Form —
die Form-Zeile hier wird von keinem Modul des Doku-Gates gelesen, und `.harness/stamp/**`
nimmt der Scan aus ([ADR-0103](../../docs/plan/adr/0103-mutations-records-nach-harness-stamp-mutate-und-die-hash-ausnahme.md)
Festlegung 3, `scan.ignore`); erzwingen kann sie nur der Vorgang, der sie schreibt.
Ein ausgelassener Konsum-Schritt trägt sein Urteil weiter nur an den zwei Kanälen,
die verfallen bzw. überschrieben werden.

**Die Fall-Granularität** ([ADR-0107](../../docs/plan/adr/0107-die-mutations-record-granularitaet-ist-je-fall.md)
Festlegungen 1–5) steht neben dem Lauf-Urteil-File der
[`ADR-0103`](../../docs/plan/adr/0103-mutations-records-nach-harness-stamp-mutate-und-die-hash-ausnahme.md)
— die Lauf-Form bleibt
für den Altbestand, die Fall-Form trägt **neue** Läufe (Festlegung 4, Erstbestand):
je Fall des `mutate-ergebnis.txt` eine Urteils-Zeile in
`.harness/stamp/mutate/<fall-kennung>.txt`, das der Fall-File-Name ist die Fall-Kennung —
sie löst gegen genau eine Datei unter `test/mutations/` auf (zugelassene Formen:
der volle Fall-Name, die Slug-Form hinter dem Anker-Präfix, die reine Nummern-Form —
[`MR-059`](../../harness/conventions/MR-059-kennungs-erkennung-traegt-die-zugelassenen-formen.md);
unbekannt oder mehrdeutig bricht der Lauf fail-closed). Das Unterkommando übernimmt
den Anhang:

```sh
bash harness/tools/mutate.sh --stamp-records <result-file> --run <id> --attempt <n> [--qualifikator infra|last]
```

Es liest das Result-File **einmal vollständig**, prüft **vor** jedem Anhang und hängt
dann je Fall eine Zeile an. `--wurzel <dir>` trägt allein die hermetische
Fixture-Lesart (`test/stamp-records-mechanik.bats`); im Konsum-Aufruf am Repo entfällt
sie:

```
<datum> · commit <sha8> · form ok|befund[ · qualifikator infra|last] · run <id> attempt <n>
```

Je neuem Fall-File steht vor der ersten Urteils-Zeile der Kopf mit Run, Attempt und
geprüftem Commit — Run und Attempt als Argumente des Konsum-Laufs, der geprüfte Commit
aus der `gepruefter Commit:`-Zeile des Result-Files
([`MR-051`](../../harness/conventions/MR-051-zahl-beleg-bindet-commit-message-und-register-zaehler.md)-Form:
je Zahl ein Kommando). Die fail-closed-Grenzen: fehlendes, leeres oder unlesbares
Result-File · doppelte Bestimmung (derselbe Fall zweimal im Result-File, oder das Paar
`(fall, run, attempt)` steht bereits im Fall-File) · unbekannte oder mehrdeutige
Fall-Kennung. KEIN Anhängen für die Zeilen ohne Fall-Urteil: `FEHLT`, `UNERWARTET` und
Fall-Zeilen der Form `BEFUND (kein Ergebnis im Log)` tragen keinen Fall-Ausgang, und
ein Anhang behauptete ein Verdikt, das der Kanal nicht trägt (Festlegung 1: ein
`FEHLT`-Ergebnis wird nicht angehängt). Eine Fall-Zeile der Treiber-Klasse
(`mutate: BEFUND  <fall>  Treiber: der Voll-Vorlauf …`) liest an `--stamp-records` mit der
gleichen `befund`-Form wie ein Fall-Befund; die Trennung am Record trägt allein der
Konsum-Aufruf seines Nachzugs — `--qualifikator infra` —, der Treiber schreibt keinen
Qualifikator. Der Konsum **urteilt nicht** — der Exit meldet
nur die Transformation — und **committe nicht und räumt nicht**: lesen → stampen →
committen → dann räumen bleibt der Aufrufer-Reihenfolge (Festlegung 3/4). Wächter am
Konsum: `test/stamp-records-mechanik.bats` (Happy: je Fall eine Zeile, Kopf je neuem
File; die Grenzen je mit behaupteter Meldung, Bestand byte-gleich) und der
Mutations-Fall `test/mutations/810-stamp-records-konsum-bricht-mit-meldung.sh`, Anlage
nach [`MR-071`](../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md)
/ [`MR-090`](../../harness/conventions/MR-090-ein-sensor-haelt-den-anker-am-commit.md).

**Die je-Fall-Rot-Stempel** ([ADR-0116](../../docs/plan/adr/0116-mutations-rot-stempel-je-fall.md)
Festlegungen 1–5) stehen neben den Fall-Records: `.harness/state/mutate-rot-<fall>.key`, je Fall
eine committete Datei mit drei Zeilen —

```
fall <stamm>
waechter <modus>
pruefgegenstand <64-hex>
```

— kein Datums- und kein Commit-Feld (die Chronik tragen `git` und die Fall-Records); der
`waechter`-Wert ist der `# verify:`-Wert der Fall-Anlage, sonst `narrow_sensor` — dieselbe Lesung
an beiden Enden des Feldes: der Schreiber (`--stamp-keys`) schreibt sie (Fall
`858-stamp-keys-narrow-feld-literal` hält das Literal gegen eine spätere Derivation), der Konsum
(`mutate-keys.sh` `menge_fall`) liest sie. Sie behaupten
eine Rot-Fahrt, nie ein Grün — der Schreiber schreibt nur aus `ok` und entzieht aus `BEFUND`.
Das Unterkommando läuft am Host-Vollauf:

```sh
MUTATE_FORCE=1 bash harness/tools/mutate.sh --stamp-keys <result-file>
```

mit `MUTATE_FORCE=1` gesetzt und `MUTATE_CASES` ungesetzt — der Teillauf schreibt und entzieht nie
([ADR-0035](../../docs/plan/adr/0035-beleg-statt-lauf-und-die-bezugsmenge-des-schluessels.md)
Festlegung 5); der Satzerzeuger der Prüfgegenstände ist `harness/tools/mutate-keys.sh`
(`hash <fall>` über der `# files:`-Anlage samt der Fall-Datei selbst — ein Fall-Edit dreht den
eigenen Stempel). Kein make-Target committiert und die CI stempelt nicht zurück: der Commit
gehört dem aufrufenden Host-Zug, Reihenfolge Result-File lesen → `--stamp-keys` → committen →
räumen, und der Erstbestand bleibt leer bis zum ersten gelaufenen Vollauf — kein Key wird
nachgestempelt ([ADR-0116](../../docs/plan/adr/0116-mutations-rot-stempel-je-fall.md)
Festlegung 5). Grenze: ein verpasster Stempel-Zug oder verpasster Entzug hält kein Wächter — der
Träger ist die Aufrufer-Reihenfolge und der Re-Evaluierungs-Trigger 3.

**Der Konsum** ([ADR-0116](../../docs/plan/adr/0116-mutations-rot-stempel-je-fall.md)
Festlegung 4) sitzt im Nacht-Workflow als Schritt-Folge `shard` → `konsum` → `mutate`
([`.github/workflows/mutate.yml`](../../.github/workflows/mutate.yml)): der Shard-Schritt bleibt
die Zuteilungs-Stelle, `make mutate-konsum FALLLISTE=<zuteilung>` räumt je Fall die gedeckten
heraus — die Ausgabe ist mehrzeilig (je fahrendem Fall eine Zeile) und der Konsum-Schritt
übergibt sie über die begrenzte `GITHUB_OUTPUT`-Form (`cases<<…`), nicht über ein einfaches
`echo`: die einfache Form registriert nur die erste Zeile als Wert — ein Shard liefe still über
einem Ausschnitt — und übergibt die Fahrenden an `MUTATE_CASES` — ein Shard, über dem kein Fall fährt, läuft
nicht. Ein Fall skippt nur, wenn Stempel-Form deckt **und** der je-Check-Key seiner Prüf-Klasse
den Baum nach der Frisch-Rechnung deckt: `test`, `test-go` und `test-bats` lesen den `test`-Key
(grob — ein Drift in einem Teil fährt die verifizierten Fälle alle wieder, nie weniger),
`ci-lint`/`shell-lint` ihren je-Check-Key (Fall `859-mutate-keys-klasse-je-check-key`),
`full-smoke` den je-Variante-Griff (`harness/tools/full-smoke-skip.sh --entscheide`, Fall
`860-mutate-keys-full-smoke-griff-skip`). Fail-closed: Stempel fehlt, unformal, fremd,
Prüfgegenstand driftet, je-Check-Key fehlt oder driftet, Satzerzeuger bricht — oder der Fall
trägt `narrow_sensor` (kein baum-abgeleiteter Schlüssel seiner Klasse, er skippt nichts) — der
Fall fährt immer; fehlt eines der zwei Klassen-Skripte in der Wurzel, liest laut jede Klasse
fahrend (Fall `861-mutate-keys-klassen-fail-closed`). Wächter: `test/mutate-keys.bats`
(hermetisch über `--wurzel`-Fixtures und
Fall-Anlagen) und die Mutations-Fälle `853-mutate-keys-menge-stempelausschluss`,
`854-stamp-keys-befund-entzug`, `850-mutate-konsum-unformal-stempel-still-weg`,
`851-mutate-konsum-narrow-sensor-skip`, `852-mutate-rot-key-gitignore-ausnahme` (Anlage nach
[`MR-071`](../../harness/conventions/MR-071-die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand.md));
die Lesung des Result-Files liest nur Fall-Urteil-Zeilen — die Kopf-, Fortschritts-,
Summen- und eingerückten Worker-Exzert-Zeilen, die Treiber-BEFUND-Zeilen mit ihren
Namen-Klassen (`worker-<N>`, `vollstaendigkeit`, `zeitschranke`, `host-baum`,
`zeit-bilanz`), die zweispacigen Ausgabe-Zeilen des echten Host-Laufs (die Zeit-Tabelle
des Lauf-Endes: je Sensor mit `n=… summe=…`, je Fall mit Dauer und die Gruen-Vorlauf-Bilanz —
Fall `880-stamp-keys-zeit-tabelle-skippt`; die `  Betroffen:`-Fortsetzung des
Host-Baum-Abbruchs — Fall `881-stamp-keys-betroffen-fortsetzung-skippt`; die
`  Der Vorabzug `-Fortsetzung des Carrier-Befunds — Fall
`882-stamp-keys-vorabzug-fortsetzung-skippt`) skippen, ein Result-File ohne
Fall-Urteil-Zeile bricht vor dem ersten Zug (Fälle `877-stamp-keys-kopf-zeilen-skippen`,
`878-stamp-keys-exzert-zeile-skippt`, `879-stamp-keys-treiber-befund-skippt`).
**Grenze:** die Skip-Formen sind benannt, nicht der zweispacige Rest — jede weitere
eingerückte Ausgabe-Zeile, die keines der genannten Muster trifft, bricht an der unlesbaren
Zeile laut; und ein Result-File aus TEILLAUF-Ausgabe trägt die Summen-Klassen in der
`mutate:`-Form, die der Kopf-Zweig liest. **Grenze:** der Treiber-Skip hält nur die Form
der Zeile, nicht den Vorgang dahinter — eine Fall-Urteils-Zeile, deren Fall-Stamm einer
der Treiber-Namen-Klassen gleicht (`worker-<N>`, `vollstaendigkeit`, `zeitschranke`,
`host-baum`, `zeit-bilanz`), liest der Stempel mit derselben Regel und schreibt für sie
keinen roten Key; ein Fall mit solchem Stamm ist am Datenträger nicht von der
Treiber-Befund-Zeile unterscheidbar, und der Konsum stempelt nichts, was er nicht
unterscheidet.
Die Nacht-Verdrahtung belegt der reale Nacht-Lauf, nicht ein lokaler Wächter;
[`ADR-0116`](../../docs/plan/adr/0116-mutations-rot-stempel-je-fall.md) §Fitness Function
„Was hier nicht behauptet wird". **Grenze (ungenannt wäre die Zusage zu viel):** kein Wächter
hält die Form-Zeilen dieser Sektion — dieselbe Grenze wie die Ablage-Form oben; erzwingen kann
sie nur der Vorgang, der sie schreibt.

**Grenze.** Gewählt wird über `# files:`: ein Fall, dessen Wächter-Test sich änderte, dessen
`# files:` aber keine geänderte Datei nennt, läuft nicht; zeigt `# files:` auf die falsche
Datei, fehlt der Fall. Das lokale Urteil misst `HEAD`, nicht den Arbeitsbaum. Die Gewichte sind
eine Annahme; die Messung je Sensor gibt `make mutate` selbst aus (Zeit je Sensor). Kein
Wächter
meldet liegen gebliebene `mutate/*`-Branches oder eine Ergebnisdatei, die nach `main` gelangt; das
Aufräumen ist Arbeit des Verifiers. Den Push des Ergebnis-Schritts und das Überspringen des
Ergebnis-Tips hält der Test über einem `git`-Stub (Argumente des Push, Antwort auf
`diff HEAD^ HEAD`), nicht über einem realen Remote. Der Job `plan` fährt nach `lauf` als
eigenen Schritt `make release-warten` (einmal, vor den Shards; urteilt nicht, Exit 0 auch nach
der Grenze); `test/mutate-auswahl.bats` hält diese Verdrahtung über der Workflow-Datei als Text,
nicht die Wirkung gegen ein später veröffentlichtes Release — ein Tag-Push nach Ablauf der Grenze
fällt im Grün-Vorlauf weiter mit 404 (Zeilen dazu: `docs/user/releasing.md`, Schritt 6).

**Grenze — Range-Deckung eines rekonstruktiven Nachzugs:** Fall-Anlagen, die dem
Claim-Commit vorangehen, erreicht die Range `<Claim-Commit>..HEAD` nicht — die
Auswahl läuft über der leeren Menge laut (Exit 0, „0 Fall/Faelle"), und der
automatisierte Teillauf-Rot-Zug je
[`ADR-0116`](../../docs/plan/adr/0116-mutations-rot-stempel-je-fall.md)
Festlegung 3 läuft nicht; fehlt der Claim-Commit (Slice ohne Plan-Datei in
`in-progress/`), bricht der Aufruf fail-closed (Exit 2). Kein Wächter hält die
Range-Deckung; Träger ist der Lauf, der die je-Fall-Rot-Züge handfahrt
(`AGENTS.md` §3.6-Form: Review-Report und Verifikations-Bericht).
· seit slice-stamp-keys-parser-nachzug (Paarung (a) je §7 des Slices).

**Die Basis ist der Claim-Commit, nicht der Slice.** `git diff <Claim-Commit> HEAD` umfasst jeden
Commit nach dem Claim, auch die anderer Rollen und Slices auf `main`. Die Fallmenge kann dadurch
nur wachsen — kein Fall des Slice fällt heraus, fremde kommen hinzu und können die Schwelle
überschreiten.

**Eingaben, und wer den Workflow bestimmt.** Ref, Kennung, Shard-Zahl und Verzeichnis gibt der
Workflow über `env:` an `make`; das Rezept reicht sie als Umgebungswert (`"$$REF"`) weiter, nie als
Literal im Shelltext, und das Skript prüft Ref und Kennung gegen `[a-z0-9-]`, bevor sie `git`, einen
Pfad oder `GITHUB_OUTPUT` erreichen. Ein gültiger Branch-Name mit Anführungszeichen, `$` oder `;`
bricht damit mit Exit 2 ab, ohne dass ein Teil von ihm als Shell-Code läuft
(`test/mutate-auswahl.bats`, Fälle `rezept: …` und `lauf: ein Ref mit Shell-Zeichen …`). Der
Rezept-Test führt den Rezepttext unter nachgebildeter Make-Expansion aus, nicht unter make — das
bats-Image führt kein make. Und der Workflow läuft in der Fassung des gepushten Branch: wer auf
`mutate/**` pushen darf, bestimmt auch `.github/workflows/mutate-branch.yml` und damit, was der Job
mit `contents: write` tut. Die Prüfung schützt vor einem Ref-Namen, nicht vor dem Inhalt des Branch. Wächter der Auswahl: `test/mutate-auswahl.bats`.

## Bindung

[`AGENTS.md`](../../AGENTS.md) §3.6; slice-026; kein Gate-Versprechen. Mechanischer Auslöser
ist der **Nacht-Workflow** `mutate.yml` (`schedule` + `workflow_dispatch`), der den Fall-Satz
als **Matrix aus 10 parallelen Shard-Jobs** fährt (deterministische, gewichtete Zuteilung aus `make mutate-auswahl` über
`MUTATE_CASES`, `fail-fast: false`) statt eines Einzel-Jobs — die Klassifikation des Regelwerks
ordnet die Mutationstests der Stufe **Post-integration** zu (`grundlagen-klassifikation.md`
§Klassifikation: *„nach Merge : Mutation Tests"*, *„teurer, aber tolerierbar"*); die
Kostenmessung `49m54s` von `49m58s` eines Pushes
(`gh api "repos/pt9912/ai-harness-init/actions/jobs/<job-id>/logs"`) stammt aus der Zeit vor
der Matrix und begründet weiterhin, warum der Lauf nicht im Push-Pfad steht. Der erste reale
Matrix-Lauf deckte den vollen Fall-Satz in **~36 Minuten** Wall-Clock ab, fünf Shards zwischen
21 und 37 Minuten je Shard
(`gh run view 36375725927 --json jobs --jq '.jobs[] | {name,startedAt,completedAt}'`,
`workflow_dispatch`, 2026-09-28) — außerhalb des im Slice-Plan angepeilten Zielkorridors ~20–25
Minuten; Ursache ist die ungleiche Verteilung teurer `full-smoke`-Fälle über die Shards bei
reinem Index-Modulo-Round-Robin
(`docs/plan/planning/observations/BEO-ALL/mutate-shard-kosten-ungleich-verfehlt-zielkorridor/`).
