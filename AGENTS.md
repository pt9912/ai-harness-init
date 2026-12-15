# AGENTS.md — Briefing für AI-Coding-Agenten

## 1. Was diese Datei ist

Onboarding-Briefing für jede AI-Session, die in diesem Repo Code oder
Doku ändert. Verweist auf die kanonischen Quellen und formuliert die
Hard Rules. Bei Konflikt zwischen dieser Datei und einer kanonischen
Quelle gilt die kanonische Quelle (Source Precedence, §2).

Strukturregeln leben in [`harness/conventions.md`](harness/conventions.md); die Adaptionen selbst
liegen daneben, eine Datei je Eintrag, unter [`harness/conventions/`](harness/conventions/) — die
Datei ist ihr Index ([`MR-045`](harness/conventions.md#mr-045--der-adaptions-block-läuft-in-der-verzeichnis-form)).

**Betriebsregelwerk der adoptierten Baseline — committet vendored, netzlos.**
Regelwerk **und** Templates liegen unter `.harness/baseline/<tag>/{regelwerk,templates}/`
(+ `SHA256SUMS`), auf **jedem Checkout präsent** — kein Fetch pro Lauf, kein
Netz. Der Baum ist eine **derivative Sicht** auf den Kurs; bei Konflikt gilt die
kanonische Quelle (§2 und der Kurs selbst, den `regelwerk/README.md` nennt).
**Lektüre vor dem Workflow (§6): der Index** (`.harness/baseline/<tag>/regelwerk/README.md`)
**+ das relevante Modul on-demand**, **nicht** der Volltext am Stück — der `regelwerk/`-Baum
misst am adoptierten Stand `v6.18.1` mehr als das Doppelte von Claudes
150k-Zeichen-Memory-Limit (`cat .harness/baseline/v6.18.1/regelwerk/*.md | wc -c` → **385300**;
**kein Erwartungswert**, die Zahl wandert mit dem Tag. Das Limit selbst ist eine
Werkzeug-Eigenschaft und hier nicht messbar — erhoben in
[`MR-004`](harness/conventions.md#mr-004--sessionstart-regelwerk-injektor)).

**Zugriff (pro Agent verschieden) — und sieben Module sind davon ausgenommen.** **Codex**
injiziert via SessionStart-Hook nur den **Index** (`.codex/hooks.json` →
`harness/tools/sessionstart-inject-regelwerk.sh`) und liest jedes Modul **on-demand**.
**Claude** liest ebenso on-demand (Pointer: `CLAUDE.md`-Direktive + Source Precedence) —
**außer** den Modulen unter `.claude/rules/`, die als Symlink in den vendored Baum zeigen
und dadurch in **jedem** Claude-Lauf im Kontext stehen, ohne gelesen worden zu sein
(`readlink .claude/rules/*.md | grep -c '\.harness/baseline/'` → **7** von **26**,
`ls .harness/baseline/v6.18.1/regelwerk/*.md | wc -l`; beide **keine Erwartungswerte**).
Gezählt sind die Zeiger **in den vendored Baum**; daneben trägt das Verzeichnis
Zeiger auf repo-eigene Quellen, die keine Baseline-Module sind.
Ein `@`-Auto-Import besteht nicht — Träger ist das Verzeichnis. Die Menge ist
**geschlossen**, ihre Präsenz **erzwingt nichts**, und für jedes übrige Modul gilt die
On-demand-Pflicht unverändert:
[`MR-035`](harness/conventions.md#mr-035--der-automatische-claude-kontext-trägt-eine-benannte-geschlossene-modul-auswahl).
Die `../templates/…`-Ziel-Form-Verweise des Regelwerks lösen netzlos lokal auf,
weil beide Bäume Geschwister sind (12 eindeutige Ziele, 0 tot — gemessen; roh-`grep`
zählt je nach Muster mehr, s. [`MR-007`](harness/conventions.md#mr-007--baseline-committet-vendored-statt-gefetchter-cache)). Fehlt die Baseline, ist der **Checkout kaputt**
(sie ist committet) — `make baseline-verify` meldet Details; sie **nicht** als
geladen voraussetzen. Mechanik: [`MR-007`](harness/conventions.md#mr-007--baseline-committet-vendored-statt-gefetchter-cache) (löst den gefetchten Cache aus
[`MR-004`](harness/conventions.md#mr-004--sessionstart-regelwerk-injektor)/[`MR-006`](harness/conventions.md#mr-006--regelwerk-cache-als-split-modul-verzeichnis) ab).

**Skelett-Vorlagen der Baseline** liegen im selben vendored Baum
(`.harness/baseline/<tag>/templates/`) — sie kommen **nicht** aus einem zweiten
Asset.

## 2. Kanonische Quellen (Source Precedence)

3-Strata-Spec (Vertrag → Technik → Sicht, [`MR-019`](harness/conventions.md#mr-019--technik-stratum-als-rang-2-der-source-precedence)).
In dieser Reihenfolge:

1. [`spec/lastenheft.md`](spec/lastenheft.md) — vertraglich abnahmebindend.
2. [`spec/spezifikation.md`](spec/spezifikation.md) — technisch verbindlich, ohne Vertragsänderung fortschreibbar.
3. [`spec/architecture.md`](spec/architecture.md) — Komponenten- und Sequenzsicht.
4. [`docs/plan/adr/`](docs/plan/adr/) — Architekturentscheidungen.
5. [`docs/plan/planning/in-progress/roadmap.md`](docs/plan/planning/in-progress/roadmap.md) — aktuelle Welle.
6. [`docs/user/`](docs/user/) *(falls vorhanden)* — Operations, Quality, Releasing.
7. [`README.md`](README.md) — Projekt-Überblick.
8. **AGENTS.md (diese Datei).**
9. [`harness/README.md`](harness/README.md) — Harness-Einstieg.

## 3. Harte Regeln

### 3.1 Keine halluzinierten Gates

Jeder in AGENTS.md, harness/README.md oder im Makefile genannte Gate
muss auf frischem Checkout laufen. Der Gate-Config wächst mit den
Artefakten — `ids`/`codepaths` nur mit existierenden Targets/roots
aktivieren ([`LH-QA-01`](spec/lastenheft.md#lh-qa-01--keine-halluzinierten-gates-f4-f5-f6)).

### 3.2 Lint-Suppression-Verbot

Kein `//nolint` (golangci-lint) und kein `# shellcheck disable` ohne
begründeten, zentralen Eintrag in der jeweiligen Lint-Config. Inline-Suppression
bricht den `lint`- bzw. `shell-lint`-Gate.

### 3.3 git mv + Inhaltsänderung = zwei Commits

Move und Rewrite getrennt committen, sonst fällt die Rename-Detection
unter die Similarity-Schwelle.

### 3.4 ADRs sind nach Accepted immutable

Inhaltliche Korrekturen entstehen als neue ADR mit `Supersedes`.
Bei einer bytegleichen Git-Umbenennung darf das Ziel eines vorhandenen
Markdown-Links nachgezogen werden. Linktext, Anker und Entscheidung bleiben
dabei gleich. Das Verfahren und seine Grenzen stehen in
[ADR-0124](docs/plan/adr/0124-reine-linknachzuege-in-accepted-adrs.md).

### 3.5 Gates nicht ohne ADR lockern

Jede Schwellen-Senkung (Modul-Aktivierung, Strenge) ist ein ADR, kein
PR-Kommentar. Eine befristete Ausnahme für einen Teil (einen Layer, einen
Pfad) ist keine Senkung, sondern ein Carveout mit Trigger und Folge-Slice;
die Schwelle selbst bleibt.

**Eine Ausnahme nennt ihren ganzen Gegenstand.** Die Begründung neben einem Ausnahme-Eintrag einer
Gate-Konfiguration — in der [`.d-check.yml`](.d-check.yml) dieses Repos und in der Vorlage, die das
Werkzeug ins Ziel schreibt — nennt jeden Baum, den ihr Schlüssel stumm schaltet, gemessen am
Ist-Bestand und nicht an einer notierten Liste. Nennt sie weniger, liest der nächste Lauf einen
Ausschnitt als den Bestand · seit slice-ausnahme-grund-nennt-seinen-ganzen-gegenstand.
**Wächter:** die Go-Tests in `internal/ausnahmegrund/` (Konfiguration dieses Repos) und
`cmd/ai-harness-init/ausnahmegrund_test.go` (emittierte Konfiguration, über dem realen Bootstrap),
beide in `make test`. **Grenze:** sie prüfen, ob die Begründung die getroffenen Bäume *nennt*, nicht
ob sie *stimmt*; welche Schlüssel und Schreibformen erfasst sind, welche nicht, und dass der
emittierte Fall die Baseline-Fixture statt des realen Kurs-Satzes misst, steht im Kopf von
`internal/ausnahmegrund/ausnahmegrund.go` — dort und nicht hier, damit es nicht in zwei Fassungen
driftet. Auflösungs-Trigger: *permanent*.

### 3.6 Keine Zusage ohne rot gesehenes Gegenbeispiel

Eine Zusage — Doc-Kommentar, Test-Name, DoD-Punkt, Commit-Message — ist erst
fertig, wenn benannt ist, **was passieren müsste, damit sie bricht**, und das
einmal **rot gesehen** wurde. Ein Test, dessen Name eine Eigenschaft behauptet,
muss die Eigenschaft messen, nicht ihre heutige Implementierung.

**Falsch:** ein Test `…AusserScopeNichtEmittiert`, der die **Quell**-Namen
prüft, während der Code **transformierte Ziel**-Namen schreibt — er kann unter
keiner Mutation rot werden.
**Richtig:** den **vollständigen Ist-Bestand** gegen die erwartete Liste prüfen
und die Regel einmal aufheben, bis der Test fällt.

**Falsch:** „Byte-Gleichheit belegt `make smoke`", ohne `smoke` gelesen zu haben.
**Richtig:** benennen, was wirklich deckt — oder dass nichts deckt.

**Falsch:** ein Doc-Kommentar, der „bei jedem Fehler bleibt das Ziel
unverändert" zusagt, während ein `MkdirAll` davor läuft.
**Richtig:** die Zusage auf das einschränken, was der Code hält.

**Falsch:** ein Wächter, dessen Fall-Satz vollständig wirkt und der grün bleibt, weil er
über einer nachgebauten Eingabe läuft — einer Fixture, einem Stub, einem injizierten
synthetischen Wert —, während die reale Quelle unbeobachtet bleibt, die die Zusage
eigentlich trägt: ein Makefile-Pin, eine externe Schnittstelle, ein vendored Fremdtext.
**Richtig:** das bewusste Brechen an der realen Quelle selbst vollziehen — einen echten
Pin-Wert verfälschen, nicht nur seinen injizierten Stellvertreter —, oder, wo sie für den
Fall-Satz nicht erreichbar ist, die Lücke benennen statt sie durch den Fixture-Erfolg zu
verdecken. Kein Sensor hält eine Fixture gegen ihre reale Quelle; Träger bleibt der Lauf,
der den Wächter schreibt · seit slice-release-schnitt-v025-bereitet-vor.

**Falsch:** eine emittierte Abdeckungs-Aussage — etwa eine Spec-Kennung in
`docs/user/e2e-abdeckung.md` —, die die ganze Anforderung nennt, während der Lauf im Ziel
nur einen Teil misst; die RTM liest sie als „E2E ok".
**Richtig:** die Aussage nennt, was der Lauf im Ziel misst, und bei Teilmessung die Grenze
am selben Ort. Der Fall in `test/e2e-abdeckung.bats` hält allein die Gleichheit der erzeugten Datei mit der
Deklaration (byte-gleich), nicht deren Inhalt: wird die Teilabdeckung in der Deklaration gestrichen und die Datei neu erzeugt, bleibt er grün. **Ein Wächter existiert nicht** für den Rest: kein Sensor
liest die Kurzbeschreibung gegen den Körper ihrer Stufe, und eine Stufe, die ihre Teilmessung
nie benannt hat, bleibt unbemerkt. Träger ist der Lauf, der die Deklaration schreibt, und
der Test, der die erzeugte Datei hält · seit slice-emittierte-zusage-nennt-was-der-lauf-im-ziel-misst.

**Falsch:** ein Wächter, der eine an das gebootstrappte Ziel gebundene Konfigurationszeile als
Text hält — ein Go-Test über den emittierten Text, ein Mutations-Fall auf den Quelltext der
Zeile —, während sein Name oder seine Zusage die **Wirkung im Ziel** behauptet. Er bleibt
grün, wenn das Ziel die Zeile nicht durchsetzt.
**Richtig:** die Zusage nennt, was der Text-Wächter hält und was nicht. Behauptet sie eine
Wirkung im Ziel, kommt der **Lauf-Zahn im Ziel** in derselben Lieferung: der echte Lauf im
gebootstrappten Ziel wird rot, wenn die Zeile fehlt oder verfälscht ist (im Bestand die Fälle
`test/mutations/695`, `696`, `716`, `717`, `724`, `725`, `727`, `739`, `740`, `742`). Wo er
fehlt, steht die Lücke am selben Ort benannt — in der Abdeckungs-Kurzbeschreibung als „NICHT
gemessen", im Config-Kommentar —, statt durch den Text-Wächter verdeckt zu werden.
**Ein Wächter existiert nicht:** kein Sensor liest die Zusage gegen den Lauf. `make comment-claims`
prüft, ob ein genannter Sensor existiert, nicht ob er die Wirkung misst, und `make mutate-greift`
meldet, ob ein Patch Dateien ändert, nicht ob ein Wächter rot wird. Träger ist der Lauf, der den
Wächter schreibt · seit slice-python-hexslice-layout.

**Falsch:** eine Zeile zu `make <ziel>`, die „Exit 1" oder „Exit 10" zusagt, gemessen am
direkten Aufruf des Skripts.
**Richtig:** die Zusage nennt den Aufruf, an dem sie gemessen ist. Über `make` endet jeder
Fehlschlag eines Rezepts mit Exit 2, und der Exit des Skripts steht nur als `Fehler <n>` in der
Meldung von GNU Make; wer die Klasse des Skripts zusagt, sagt sie für das Skript zu. Das rote
Gegenbeispiel läuft über `make`. **Ein Wächter existiert nicht:** keine Prüfung hält einen
Exit-Satz einer Doku-Zeile gegen den Aufruf, den sie nennt. Träger ist der Lauf, der den Satz
schreibt · seit slice-mutate-laeuft-ueber-einen-ci-branch.

**Falsch:** ein grüner Wächter über einem nachgebauten Pin — einer erfundenen `SHA256SUMS`, einem
Stub-`docker`, einem Pin aus der Umgebung des Tests —, dessen Name oder Zeile zusagt, das reale
`Makefile` trage nach der Publikation die Digests des Release.
**Richtig:** die Zusage nennt, was `make traeger-pins-check` hält: je Plattform der Matrix (alle
sechs) der `TRAEGER_SHA256_*`-Pin gegen den `SHA256SUMS`-Eintrag des Tags, gepaart nach dem Namen
des Assets, nicht nach der Zeilenposition. Die Paarungs-Logik und die Exit-Klassen halten
`test/traeger-pins-check.bats` und der Fall `test/mutations/774-traeger-pins-paarung-nach-position.sh`
über einer nachgebauten Fixture. **Grenze:** Pin gegen Publikation, nicht Bau gegen Bau — ob ein
Neubau die Digests des Workflows trifft, und die Menge der Assets, hält der Sensor nicht. Den
**realen** Pin gegen das **reale** Release hält allein der Lauf am Release-Schnitt; **ein Wächter
existiert nicht**, der Schnitt kann ihn auslassen, und `make comment-claims` prüft nur, dass der
Sensor existiert. Der Exit-Satz ist an `make` gemessen: die Klasse des Skripts steht in der Zeile
`traeger-pins-check: Exit <N>`, der Exit von `make` ist bei jedem Fehlschlag 2. Träger ist der Lauf,
der den Release-Schnitt fährt · seit slice-traeger-pins-werden-nach-der-publikation-gegen-die-sha256sums-gehalten.

**Feedback:** `make mutate` (kein Gate; geführt in
[`harness/README.md`](harness/README.md) §Werkzeuge) fährt ein kuratiertes Set aus
*(Mutation → erwartet rot färbender Test)* und meldet jeden **gelisteten** Wächter,
der seine Zähne verloren hat — gelistet heißt: wer keinen Fall in `test/mutations/`
hat, ist unbewacht. Es prüft die **Haltbarkeit** vorhandener Zähne, nicht die
**Entstehung** neuer — letztere hängt an der Pre-completion-Checkliste, die zu
jeder Zusage die rot färbende Mutation verlangt.

Ein Test, der eine Eigenschaft im Namen führt und ein Implementierungsdetail
prüft, ist ein stilles Grün im Gate — §3.1 eine Ebene tiefer. Die Regel ist eine
**Verschärfung** und braucht darum kein ADR (§3.5 gilt für Senkungen; vgl.
[`MR-001`](harness/conventions.md#mr-001--doc-gate-schärfung-matrix--link-pflicht--anker-ids) „Gate-*Anheben* → Steering-Loop").

**Die Deckung ist in beide Richtungen unvollständig, und beide Richtungen stehen
hier.** Diese Sektion trägt darüber hinaus die drei übrigen Zusage-Klassen, die
Pflicht **ohne** Kritikalitäts-Filter und beim Zusagenden statt beim Verifier,
und die Sensor-Hälfte `make mutate`, die das Regelwerk nicht kennt
(`grep -rl 'make mutate' .harness/baseline/v6.18.1/regelwerk/ | wc -l` → **0**).
Die Baseline trägt umgekehrt zwei Dinge, die hier nicht stehen: Das Rot muss die
**behauptete** Ursache tragen, nicht irgendeine; und fehlt der Rot-Beleg bei
einem sicherheits- oder korrektheitskritischen DoD-Punkt, trägt ihn der
**Verifier** nach, statt die grüne Suite ungeprüft zu übernehmen
(`grep -c 'sicherheits- oder korrektheitskritischen' .harness/baseline/v6.18.1/regelwerk/modul-11-verification.md`
→ **1**). Beides bindet über die Baseline und wird hier **nicht** abgeschrieben —
zwei Fassungen derselben Regel driften.

**Kein Eintrag im Adaptions-Block folgt daraus.** Eine Ergänzung ohne
Einschränkung ist keine Adaption — dieselbe Einordnung, die
[`MR-031`](harness/conventions.md#mr-031--die-kommentar-regel-steht-in-der-adoptierten-baseline)
für §3.7 ausspricht; und ein Rückbau wie dort hat hier kein Objekt, solange die
Baseline die übrigen Zusage-Klassen nicht erreicht
([`MR-000`](harness/conventions.md#mr-000--baseline-aussage)). Neu zu prüfen ist
der Gegenstand, sobald ein künftiger Stand eine weitere Klasse aufnimmt oder den
Kritikalitäts-Filter streicht.

### 3.7 Ein Kommentar beschreibt, was da ist

Gilt für Code, Konfiguration und Skripte — und für **Zustandsfelder** (unten). Ein
Kommentar trägt eine der fünf Klassen — **Zusage · Kopplung · Abgrenzung ·
Rang-Zeiger · Grenze** — und schreibt an den, der die Stelle *ändert*, nicht an
den, der die Entscheidung *trifft*. Ausgeschrieben — Leser-Modell, Adressaten- und
Zeitform-Test, die drei Klassen, die herausfallen — steht die Regel im
Baseline-Regelwerk `grundlagen-harness-dateien.md` §Was ein Kommentar trägt.

**Beschrieben wird die Stelle, nicht der Vorgang, der sie erzeugt hat.** Die
Source Precedence (§2) ist geschlossen —
`sed -n '/^## 2\. Kanonische Quellen/,/^## 3\. Harte Regeln/p' AGENTS.md | grep -cE '^[0-9]+\. '`
→ **9** Ränge —, und ein Kommentar sitzt in keinem davon. Trägt er trotzdem den
*Grund* einer Entscheidung — eine Befund-Kennung, eine Slice-Nummer als Erzählung,
das Protokoll eines Laufs —, dann liest der nächste Lauf ihn als Beleg und beruft
sich auf eine Quelle, die kein Rang deckt. Herkunft steht darum als **ein**
auflösbares Feld in den Formen der Begründung unten und sonst gar nicht. **Ein
Sensor-Name ist keine Herkunft:** er nennt etwas, das jetzt läuft, und gehört zur
Zusage — das Protokoll seines Laufs gehört nicht dazu.

**Falsch:** „Ohne dieses Feld behauptete die Ausgabe eine Verteilung, die nicht
stattgefunden hat" — Konjunktiv über die verworfene Alternative.
**Richtig:** „Verteilt ist wahr, wenn die Splitting-Regel angewendet werden
konnte" — Indikativ über den Zustand.

**Falsch:** „die frühere Fassung prüfte nur die Länge" — beschreibt abwesenden
Text.
**Richtig:** die geltende Zusage nennen; die vorige hält `git`.

**Falsch:** „… gebrochen, Review-Befund slice-022b N-4. Die Prüfung fällt darum
auf den Satz zurück" — eine Befund-Kennung als Grund. Sie löst nach
`docs/reviews/**` auf, einem Zeitdokument in keinem Rang.
**Richtig:** die Zusage nennen und den Sensor, der sie hält; wer sie ausgelöst
hat, hält `git`.

**Falsch:** „Was hier und heute REAL rot gesehen wurde, ist `core-impurity`" — das
Protokoll eines Laufs, im Perfekt und an ein Datum gebunden.
**Richtig:** „`core-impurity` deckt diesen Fall" — der Sensor im Indikativ; dass
er einmal rot gesehen wurde, verlangt §3.6 als **Handlung**, nicht als Kommentar.

**Zustandsfelder ebenso.** Eine `Stand`- oder `Status`-Zelle — Roadmap-Faden,
Meilenstein-Tabelle, ADR-Index, Register — nennt den **Zustand** und den Beleg als
auflösbaren Anker, nicht die Chronik, wie er zustande kam. Eine Begründung des
Zustands (*gestrichen — tritt nicht mehr auf, weil …*) ist Zustand, keine Chronik.
Das Drift-Log der Roadmap (§Historische Trigger-Verschiebungen) trägt nur
Umplanungen; eine Schließung trägt das Closure-Log (§Abgeschlossene Wellen), und
zwei Logs derselben Sache driften.

**Begründung:** Die Abwägung gehört in die ADR, die Historie in `git`, die
Herkunft in **ein** auflösbares Feld ([`LH-*`](spec/lastenheft.md),
[`ADR-*`](docs/plan/adr/), `· seit wave-<Kennung>`, wellenlos `· seit slice-<Kennung>`).
Was daneben steht, liest jeder Lauf mit und bezahlt es zweifach: mit Kontext, und
mit dem Risiko, als Quelle gelesen zu werden, die in keinem Rang steht.

**Geltungsbereich:** Code, Konfiguration, Skripte **und die Zustandsfelder der
lebenden Register**, soweit **dieses Repo sie besitzt**. Ausgenommen ist
`.harness/baseline/` — ein committet vendored Fremd-Blob, den
[`MR-007`](harness/conventions.md#mr-007--baseline-committet-vendored-statt-gefetchter-cache) nicht anfasst und den das Doc-Gate aus demselben Grund
per `scan.ignore` ausnimmt. **Lebend** ist ein Register, das der Prozess
fortschreibt; ein Zeitdokument (`docs/reviews/**`, `docs/plan/planning/done/**`)
ist Chronik von Beruf und keines. Was ein **emittiertes** Repo an Regeln bekommt,
entscheidet der Slice, der die Tool-Ebene entscheidet — nicht diese Sektion.

**Cutoff — ab Einführung, kein Nachrüsten; für die Quellen-Klausel oben ab dem
2026-08-30.** Gebunden ist der Kommentar, der geschrieben oder geändert wird; der
**Bestand ist kein Arbeitsauftrag dieser Sektion**: Wer eine solche Zeile ohnehin
anfasst, zieht sie nach; wer sie stehen lässt, bricht nichts. Ob der Bestand
darüber hinaus geräumt wird, entscheidet ein Planungs-Schnitt und nicht diese
Sektion: die vier Klassen überlappen in derselben Zeile, und wer eine Zeile
räumt, muss sie lesen.

**Für die Zustandsfeld-Hälfte gilt derselbe Cutoff, ab dem 2026-08-29.** Gebunden
ist die Zelle, die geschrieben oder geändert wird.

**Welche Kennungs-Form dieses Repo führt, deklariert**
[`MR-057`](harness/conventions.md#mr-057--die-kennungs-form-für-neue-slices-und-wellen-ist-der-name-nicht-die-nummer):
Namens-Form für jede neu vergebene Slice- und Welle-Kennung, der Bestand behält
seine Nummer — der Platzhalter `<Kennung>` in den Anker-Formen oben trägt beides,
eine Nummer ist eine Kennung.
**Ein Wächter existiert nicht:** `make comment-claims` prüft, ob ein genannter
Sensor existiert, nicht, worüber ein Kommentar spricht — und keine Markdown-Datei
liegt in seinem Prüfbereich, also auch kein Zustandsfeld. Für die zwei zählbaren
Klassen wäre ein Sensor **baubar**, gebaut ist er nicht; ihn hier zu behaupten wäre §3.1 eine Ebene tiefer. Den
zweiten Träger, den die Baseline nennt, führt
[`MR-031`](harness/conventions.md#mr-031--die-kommentar-regel-steht-in-der-adoptierten-baseline)
als gemessene Lücke.

### 3.8 Hard Rules und Adaptions-Block schreibt der Architect

Die Hard Rules dieser Datei (§3) und der Adaptions-Block — die Index-Datei
[`harness/conventions.md`](harness/conventions.md) samt dem Eintrags-Verzeichnis
[`harness/conventions/`](harness/conventions/) daneben — werden vom **Architect** geschrieben. Eine
Änderung an ihnen landet in einem **eigenen Commit**, der ausschließlich Artefakte derselben
schreibenden Rolle berührt — ADRs, diese Datei und den Konventionsspeicher — und die Rolle in
seiner Message nennt.
Gebunden ist das **Schreiben**; **gelesen** werden beide von jeder Rolle uneingeschränkt.

**Über andere Norm-Artefakte sagt diese Regel nichts.** Wo eine Quelle die schreibende Rolle
benennt, gilt sie unverändert; wo keine sie benennt, bleibt die Frage offen. Eine Übersicht, die
fremde Zuordnungen abschriebe, wäre eine zweite Fassung, die driftet.

**Eine dieser offenen Fragen ist beantwortet, und zwar nicht hier:** ein derivatives Register
gehört der Rolle, die seine Originale schreibt — [ADR-0024](docs/plan/adr/0024-derivatives-register-gehoert-der-rolle-seines-originals.md).
Für den ADR-Index ([`docs/plan/adr/README.md`](docs/plan/adr/README.md)) ist das der **Architect**;
er ist damit eines der *Artefakte derselben schreibenden Rolle*, die der Commit-Zuschnitt oben
verlangt, auch wenn dessen Aufzählung ihn nicht nennt. Wo die Ableitung endet und was sie offen
lässt, steht in der Entscheidung — hier steht der Zeiger, nicht ihr Text.

**Eine zweite ist es ebenso:** ein Rollen-Anweisungssatz — ein Command oder eine Skill-Datei, die
den Ablauf **einer** Rolle distilliert — gehört der Rolle, die ihn **ausführt**
([ADR-0028](docs/plan/adr/0028-anweisungssatz-gehoert-der-ausfuehrenden-rolle.md)). Was sie
ausnimmt (`.claude/agents/*.md`) und was sie offen lässt (eine Norm-Aussage ohne Original), steht
dort; hier steht der Zeiger, nicht ihr Text.

**Falsch:** eine Anweisung im laufenden Implementations-Kontext dadurch erfüllen, dass derselbe
Lauf die Hard Rule und den Adaptions-Eintrag schreibt.
**Richtig:** die Anweisung ist die **Quelle**; was der laufende Kontext liefert, ist ein
**Übergabe-Artefakt**, und der Norm-Text entsteht im Architect-Lauf.

**Falsch:** die Norm-Änderung im Commit des Slice mitnehmen, der sie ausgelöst hat.
**Richtig:** eigener Commit, nur Architect-Artefakte, Rolle in der Message — nachträglich an
`git log --stat` ablesbar.

**Warum diese zwei, und warum der Architect.** Der Adaptions-Block ist das
Abweichungs-Register — ob eine Abweichung von der Baseline **besteht**, ist eine
Architektur-Frage —, die Hard Rules sind derselbe Gegenstand eine Ebene allgemeiner;
beide sind normativ wie eine ADR, nur ohne deren Immutabilität (§3.4). Dass für
diese zwei **keine** Quelle eine schreibende Rolle benennt, trägt
[ADR-0015](docs/plan/adr/0015-rollen-eigentum-an-norm-artefakten.md) §Kontext, die
auch die Abwägung führt. Die Regel füllt damit eine Lücke, statt von der Baseline
abzuweichen — deshalb steht zu ihr **kein** Eintrag im Adaptions-Block
([`MR-000`](harness/conventions.md#mr-000--baseline-aussage)).

**Cutoff — ab der Annahme von [ADR-0015](docs/plan/adr/0015-rollen-eigentum-an-norm-artefakten.md),
kein Nachrüsten.** Gebunden ist die Norm-Änderung, die geschrieben wird; der **Bestand
ist kein Arbeitsauftrag**, und ein Maßstab über ihn wäre dauerhaft rot. **Obergrenze,
mit Absicht:** `git` sieht Dateien, nicht Abschnitte — ein Commit, der allein §6 dieser
Datei berührt, zählt mit, obwohl die Regel ihn nicht bindet.

**Geltungsbereich: dieses Repo.** Was ein **emittiertes** Repo an Eigentums-Aussagen bekommt,
entscheidet der Slice, der die Tool-Ebene entscheidet — nicht diese Sektion.

**Ein Wächter existiert nicht.** Keines der Module, die das Doku-Gate fährt, liest die git-Historie
(`grep -n '^modules:' .d-check.yml`). Der gepinnte d-check führt zwei Module, die sie lesen; beide
stehen nicht in dieser Liste, das Rezept des Doku-Gates schaltet keines zu
(`sed -n '/^docs-check:/,+1p' d-check.mk`), und keines hält die Dateien eines Commits gegen seine
Message: `commits` prüft die Message auf eine Kennung, `vcs` den Kern einer Datei zwischen zwei
Ständen. Gemessen am Stand `v0.76.3`, `D` ein maschinen-lokaler Klon des Werkzeugs —
`git -C "$D" grep -l 'driven\.VCS' v0.76.3 -- internal/hexagon/core/rules/ ':!*_test.go'` nennt
neben dem Verteiler `run.go` genau `commits.go` und `vcs.go`. Und `make mutate` lässt einen Fall
nur für eine Stufe zu, für die `failure_form()` ein Fehlschlag-Muster führt
(`sed -n '/^failure_form()/,/^}/p' harness/tools/mutate.sh`). Keine dieser Stufen hält die Dateien
eines Commits gegen die Rolle, die ihn schreibt. `full-smoke` liest sie, um den Move-Commit von
`make slice-mv` auf die Form aus §3.3 zu prüfen (`grep -n 'show --numstat' harness/tools/full-smoke.sh`).
Die Regel liegt im Feedforward-Quadranten: benannt, nicht geschlossen; ihr Träger ist der
Rollen-Wechsel vor der Änderung, nicht ein Gate danach.

### 3.9 Gates docker-los (Pflicht-Weg) — Rezepte laufen über make, der Image-Weg bleibt opt-in

Checks und Builds laufen über `make`. Die Dogfood-Gates und Lab-Läufer fahren
**docker-los am Host** — [`ADR-0109`](docs/plan/adr/0109-gates-lauefer-docker-los-image-weg-opt-in.md)
setzt den docker-los Weg als **Pflicht-Weg**, die gepinnten Image-Rezepte
bleiben als **opt-in Weg** gepinnt und ungestrichen. Der Host braucht `git`,
GNU `make` und die Inventar-Werkzeuge der Gates; `docker` ist Werkzeug-Weg,
nicht Gate-Pflicht ([`LH-QA-03`](spec/lastenheft.md#lh-qa-03--minimale-abhängigkeiten):
docker ist Weg, keine Pflicht). Die Rezept-Umstellung — Inventar,
Tool-/Versions-Check, Host-Ziele der Lab-Läufer, CI-Jobs — schreibt die
Implementation; bis sie liegt, fahren die gepinnten Image-Rezepte weiter.

**Falsch:** die Go-Toolchain, `pip`, `npm`, `cargo`, `apt` oder `brew` in der
Befehlsposition — auch in einer Sub-Shell, auch nur lesend.
**Richtig:** das `make`-Ziel, das den Schritt fährt. Fehlt eines, ist **das** der
Befund; der Host ist nicht der Ausweg.

**Begründung:** Reproduzierbar ist ein Lauf je Weg
([`LH-QA-02`](spec/lastenheft.md#lh-qa-02--reproduzierbarkeit)) — der Image-Weg
über den Digest, der docker-los Weg über Inventar-Pin und Tool-/Versions-Check.
Ein Host-Lauf ohne Beleg liefert ein Ergebnis, das CI nicht wiederholt, und
verlegt das Debugging auf den Unterschied statt auf den Fehler.

**Umgebungs-Zusage:** Mischform — Soll-Form und Ausführungsort stehen als
Adaption im Adaptions-Block
([`MR-098`](harness/conventions.md#mr-098--die-umgebungs-zusage-trägt-mischform-die-dogfood-gates-und-lab-läufer-fahren-am-host),
Baseline-Regelwerk `modul-14-docker-harness.md` §Der zweite Träger: Tool-Pin und
Tool-/Versions-Check): ableiten, wo eine maschinen-lesbare Pin-Stelle existiert
(die `GO_VERSION`-Stelle, die Image-Digests), Manifest je übriges Werkzeug. Der
Check ist feststellend — Pin legt fest, Check belegt; wo Docker nicht trägt, ist
der Check selbst der Träger, und er steht als erster Check in `make gates`. Der
d-check-Stellen-Abgleich (Modul `pinsync`) hält Manifest gegen Pin-Stellen; die
Inventar-Anbindung schreibt die Implementation — der Tool-/Versions-Check kehrt
damit als Träger der Zusage zu den Gates zurück. Bis dahin ist die Zusage am
Dogfood trägerfrei wie zuvor: die Fassung, die
`harness/sensors/environment-check.md` <!-- d-check:ignore (Platzhalter-Pfad: kein Träger im Dogfood, bis die Implementation die Datei legt) --> keinen Träger
gab — ihre Abwägung steht in
[`slice-c4-environment-check-v7-0-0`](docs/plan/planning/done/welle-baseline-sprung-v7-0-0/slice-c4-environment-check-v7-0-0.md)
(Weg B entfallen) — ist durch [`ADR-0109`](docs/plan/adr/0109-gates-lauefer-docker-los-image-weg-opt-in.md)
**überholt, nicht gelöscht.** Für den Image-Weg bleiben der Docker-only-Deckel
mit den gepinnten Image-Digests und `make traeger-pins-check` /
`make traeger-fetch` je eigener Index-Zeile ([`harness/README.md`](harness/README.md)
§Sensors).

**Host der Host-Läufer ist Linux; macOS ist dafür nicht getragen.** Die Host-Läufer dieses
Repos — `make mutate`, `make mutate-auswahl`, `make mutate-greift`, `make full-smoke` — laufen auf
einem Linux-Host; Beleg-Ort ist CI auf frischem Klon
([`MR-014`](harness/conventions.md#mr-014--ci-auf-frischem-klon-github-actions)). Auf macOS
stößt ihr Lauf auf die Variante der Host-Werkzeuge (BSD- statt GNU-`sed`); das ist
**kein** Anspruch, den dieses Repo trägt. Die Umwege — GNU-`sed` vorn im `PATH`,
`make artifact-host` / `make full-smoke-host` — sind Hilfen **ohne Anspruch**: ein Lauf darüber
ist kein Beleg. **Die Aussage liegt unter dem Vertrag:** sie betrifft die Dogfood-Läufer dieses
Repos, nicht das Produkt — [`LH-QA-03`](spec/lastenheft.md#lh-qa-03--minimale-abhängigkeiten)
(Bootstrap-Laufzeit braucht git; docker ist Weg, keine Pflicht) und
[`LH-QA-04`](spec/lastenheft.md#lh-qa-04--plattform-matrix) (Binary erstklassig auf macOS) gelten
unverändert; kein Change Request. **Auflösungs-Trigger:** macOS wird für diese Läufer getragen,
sobald eine macOS-CI sie hält oder der Auftraggeber es entscheidet; dann entfällt dieser Absatz
(DoD-Punkt des auslösenden Slice) · seit slice-macos-als-host-plattform-wird-entschieden-und-vollzogen.
**Ein Wächter existiert nicht:** die Aussage ist eine Plattform-Deklaration; `git grep -n 'uname'
-- harness/tools test Makefile` nennt Plattform-Abfragen (Träger-Fetch, `HOST_OS` im `Makefile`),
aber keinen Test, der einen Läufer auf einem Nicht-Linux-Host abweist oder die Deklaration hält —
ein rotes Gegenbeispiel gibt es nicht. Träger ist die Doku der Läufer, die auf diese Norm zeigt.

**Grenze des Feedback-Quadranten, und sie ist zweifach.** Durchgesetzt wird die Regel
vom PreToolUse-Guard, den `.claude/settings.json` verdrahtet: er prüft die
Befehlsposition jedes Kommando-Segments und schlägt bei Parse-Zweifel fail-closed zu.
Er deckt Paketmanager und Host-Toolchains und benennt seine Grenze selbst — *„Bewusst
NICHT geprueft: andere Interpreter …; der Guard ist ein Stolperdraht …, KEINE
Sandbox"*. Und er hängt an einem Agenten: `.codex/hooks.json` führt allein den
SessionStart-Injektor. Wo der Guard nicht läuft oder nicht greift, trägt allein
dieser Abschnitt.

### 3.10 Den Slice schließt der Planner, nicht der Lauf, der ihn gebaut hat

Der Abschluss eines Slice ist **Planner-Arbeit** und läuft nicht in dem Kontext, der die Arbeit
ausgeführt hat — weder im Implementations- noch im Architect- noch im Reviewer-Kontext. Gebunden
ist der ganze Abschluss: die Closure-Notiz mit dem Lerneintrag, die Ausgänge der offenen Risiken,
die DoD-Häkchen, die Fortschreibung des Beobachtungs-Registers, ein berührter Welle-Plan und der
`git mv` nach `done/`.

**Das Feld `Verantwortlich:` überträgt sie nicht.** Es benennt den Rolleninhaber der
**ausführenden** Rolle; wer die Arbeit hält, hält damit nicht ihre Abnahme.

**Eigener Commit, wie in §3.8.** Der Abschluss landet in einem Commit, der ausschließlich
Closure-Artefakte berührt und die Rolle in seiner Message nennt — nachträglich an
`git log --stat` ablesbar. Fällt im ausführenden Lauf eine Änderung an, die die **Abnahme selbst**
verschiebt (ein DoD-Punkt, ein Closure-Trigger, eine Out-of-Scope-Grenze), ist sie kein
Closure-Schritt, sondern ein **Übergabe-Artefakt** an den Planner: die ausführende Rolle schreibt
ihr eigenes Abnahmekriterium nicht um.

**Falsch:** die Closure-Notiz §7, die Risiko-Ausgänge §6 und die Register-Belege in demselben
Commit setzen, der die Arbeit des Slice trägt.
**Richtig:** die Arbeit committen, an Review und Verifikation übergeben, den Abschluss in frischem
Kontext schreiben.

**Warum der Planner — und was diese Sektion hinzufügt.** Neu ist der **Commit-Zuschnitt**,
den §3.8 für die zwei Architect-Artefakte führt und den für den Abschluss keine Quelle
führt — ohne ihn ist die Rollen-Grenze im Nachhinein an nichts ablesbar. Die Sektion
füllt damit eine Lücke, statt von der Baseline abzuweichen; deshalb steht zu ihr **kein**
Eintrag im Adaptions-Block ([`MR-000`](harness/conventions.md#mr-000--baseline-aussage)).

**Cutoff — ab dieser Sektion, kein Nachrüsten.** Gebunden ist der Abschluss, der geschrieben wird;
der Bestand ist kein Arbeitsauftrag. **Geltungsbereich: dieses Repo.** Was ein emittiertes Repo an
Eigentums-Aussagen bekommt, entscheidet der Slice, der die Tool-Ebene entscheidet.

**Ein Wächter existiert nicht.** Keines der Module, die das Doku-Gate fährt, liest die git-Historie
(`grep -n '^modules:' .d-check.yml`), und keine Stufe, für die `make mutate` einen Fall zulässt,
hält die Dateien eines Commits gegen die Rolle, die ihn schreibt — dieselbe Lage, die §3.8 für
sich selbst feststellt. Träger ist der Rollen-Wechsel vor dem Abschluss, nicht ein Gate
danach · seit welle-15.

### 3.11 Eine Adresse, die der Prozess bewegt, steht nicht in einem einfrierenden Artefakt

Ein Artefakt, das unveränderlich wird — eine ADR ab `Accepted`, ein Rollen-Report, eine
Closure-Notiz, jedes Artefakt, das nach Abschluss nicht mehr angefasst wird (§3.4) —, nennt ein
Artefakt, dessen Ort der Prozess bewegt, bei seiner **Kennung**. Der sichtbare Text bleibt, die
Pfad-Adresse entfällt. **Gebunden ist, was wandert, nicht der Baum, in dem es liegt:** ein
Verzeichnis, ein Glob, eine stehende Ablage und eine Datei, die ihren Lifecycle bereits verlassen
hat, sind ortsfest und bleiben als Pfad zulässig.

**Und der Ortswechsel wird entschieden, bevor er vollzogen wird.** Vor einem vom Prozess
vorgeschriebenen Ortswechsel — dem `git mv` des Lifecycle, der Auflösung eines Carveouts, dem
Formwechsel einer Ablage — misst der bewegende Lauf über **beide** Adress-Formen, Code-Span und
Markdown-Link, ob ein eingefrorenes Artefakt das bewegte als Pfad nennt; die zwei fallen auf
verschiedene Module des Doku-Gates. Findet er einen, gehört die Entscheidung **vor** den Move.

**Was diese Sektion ist.** Die **Verallgemeinerung** von vier Entscheidungen, die dieselbe Linie
je für einen Baum ziehen: [ADR-0027](docs/plan/adr/0027-tote-adresse-in-eingefrorener-adr.md)
Festlegung 3 (Carveouts),
[ADR-0030](docs/plan/adr/0030-eingefrorene-adresse-auf-den-planning-lifecycle.md) Festlegung 3
(Planning-Lifecycle) und Festlegung 4 (die Entscheidung vor dem Move),
[ADR-0034](docs/plan/adr/0034-register-verzeichnis-form-und-die-ortsfestigkeit-der-register-datei.md)
Festlegung 5 (die Ablage des Beobachtungs-Registers). Ihren Text schreibt sie **nicht** ab, und
bei Konflikt gilt die ADR (§2). Sie fügt eine Aussage hinzu: die Linie hängt an der Eigenschaft
*wandert auf Anweisung* und nicht an der Aufzählung der Bäume — ein Baum, den keine der vier
nennt, braucht deshalb keine fünfte Runde.

**Was sie nicht erweitert.** Keine der Aufnahme-Grenzen für die `ignore-refs`-Paare in
[`.d-check.yml`](.d-check.yml): jedes weitere Paar bleibt eine Senkung nach §3.5 mit eigener ADR.
Und in **änderbaren** Artefakten bleibt der Pfad der richtige Zeiger; der Move zieht ihn nach.

**Cutoff — ab dieser Sektion, kein Nachrüsten.** Gebunden ist die Adresse, die geschrieben wird,
und der Move, der geplant wird; der Bestand ist kein Arbeitsauftrag, und er ist ohnehin
eingefroren. **Geltungsbereich: dieses Repo.**

**Ein Wächter existiert nicht.** Kein Modul des Doku-Gates hält Status und Adress-Form zusammen,
und die Reihenfolge zweier Commits liest keines — beide Lücken benennt
[ADR-0030](docs/plan/adr/0030-eingefrorene-adresse-auf-den-planning-lifecycle.md) §Fitness Function
für ihre eigenen Festlegungen. Träger ist der Accept-Übergang und der Lauf, der den Move plant
· seit welle-15.

## 4. Quality Gates

Regeln dieser Sektion: Baseline-Regelwerk `grundlagen-harness-dateien.md`
§harness/README.md als Einstiegspunkt.

Der Gate-Index steht **einmal**, in [`harness/README.md`](harness/README.md)
§Sensors — dort steht auch die *Bindung* jedes Targets. Diese Datei führt die
Liste nicht.

Kein Target nennen, das im Makefile nicht existiert — auch nicht in Prosa.

**Was daran maschinell hängt, und wo es endet.** Das Modul `targets` des
Doku-Gates (`grep -n '^modules:' .d-check.yml`) hält beide Richtungen: seine
`authority` nennt `harness/README.md` als die **eine** Datei, gegen die
Vollständigkeit misst, und seine `doc-tables` führen diese Datei daneben, damit
eine `make X`-Zeile ohne Rezept auch hier rot färbt. Beide Richtungen greifen
nur an **Tabellenzeilen**; die Prosa-Hälfte des Satzes darüber trägt kein Gate
([`harness/sensors/docs-check.md`](harness/sensors/docs-check.md), Abschnitt zum
Modul `targets`).

## 5. Dokumentations-Regeln

- Requirement- und ADR-IDs in PRs/Commits referenzieren (als Link oder Inline-Code).
- Neue ADRs aktualisieren den ADR-Index.
- Der Gate-Config wächst mit den Artefakten — keine halluzinierten Gates.

## 6. Minimal Agent Workflow

1. [`harness/README.md`](harness/README.md) lesen.
2. Relevante kanonische Quelle lesen (Source Precedence beachten).
3. Betroffene Requirement-/ADR-IDs identifizieren.
4. Kleinste sinnvolle Änderung planen.
5. Engsten nützlichen Sensor laufen lassen.
6. Repo-weiten Gate-Lauf vor Handoff (`make gates`).
7. Doku/Indizes aktualisieren, falls ein öffentlicher Vertrag berührt.
8. Ausgeführte Sensors und Risiken berichten — keine Erfolgsmeldung ohne Gate-Lauf.

**Parallele Läufe.** Das WIP-Limit zählt pro Lauf — je Lauf ein `git worktree`
(oder ein weiterer Klon) und ein Zweig. Läuft dieser Workflow parallel zu einem
anderen, bekommt er nach dem Anspruchs-Commit auf dem Hauptzweig seinen eigenen
Zweig **und** Arbeitsbaum —
`git worktree add ../<repo>-<lauf> -b <branch-name>` oder ein weiterer Klon —,
und `Verantwortlich:` nennt Person und Zweig. Nie zwei Läufe in derselben
Arbeitskopie: Der zweite überschreibt den ersten still. Der Arbeitsbaum liegt
neben dem Repo, nicht darin, sonst sehen die Gates ihn als zweite Kopie. Ein
`.gitignore`-Eintrag hilft dem Gate nicht, für git gehört der Pfad trotzdem
hinein; legt ein Werkzeug ihn ins Repo (etwa Claude Code unter
`.claude/worktrees/`), steht der Pfad im `ignore` der `.d-check.yml`. Ein Slice
gehört einem Implementer-Lauf (Baseline-Regelwerk
`modul-05-planning-harness.md` §Lifecycle als State Machine).

Dieser Workflow deckt ausschließlich die Implementer-Rolle ab. Schritt 8
ist der Rollenwechsel, kein Abschluss: Bericht → Handoff an Reviewer
(`.harness/skills/reviewer.md`, siehe [`harness/README.md`](harness/README.md)
§Guides) → Verifier. Kein Self-Review — anderer Kontext findet andere
Findings, derselbe Kontext dieselben blinden Flecken (Baseline-Regelwerk
`modul-08-agentenrollen.md`).
