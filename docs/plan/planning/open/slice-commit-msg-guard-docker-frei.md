# Slice commit-msg-guard-docker-frei: `make commit-msg-check` docker-frei (Host-Carrier statt d-check-Image)

**Lifecycle:** Der Zustand dieses Slice ist das Verzeichnis, in dem diese
Datei liegt — eines von `open/`, `next/`, `in-progress/`, `done/`. Er
wechselt nur durch `git mv`, siehe
Baseline-Regelwerk `modul-05-planning-harness.md` §Lifecycle als State Machine.
Übernimmt ein anderer Slice den Gegenstand oder entfällt er, geht diese Datei
aus `open/` oder `next/` nach `done/` — §7 nennt in der Zeile `Gegenstand:`
Kennung oder Grund, die Liefer-Punkte der DoD bleiben leer
(§Ein Slice, dessen Gegenstand ein anderer übernimmt).

**Welle:** ohne Welle — es gibt keine Closure-Bedingung, die von der DoD
dieses Slice verschieden ist.

**Bezug:**
[`ADR-0109`](../../adr/0109-gates-lauefer-docker-los-image-weg-opt-in.md)
(docker-los Pflicht-Weg — dieses Target ist der letzte Gates-Umweg über
`docker run`, den die Konversionen noch offen ließen),
[`LH-QA-03`](../../../../spec/lastenheft.md#lh-qa-03--minimale-abhängigkeiten)
(docker ist Weg, keine Pflicht — die Default-Prüf-Instanz des Message-Guards
braucht danach keinen Daemon),
[`LH-QA-02`](../../../../spec/lastenheft.md#lh-qa-02--reproduzierbarkeit)
(Fail-closed- und Abhilfe-Form folgen je `docs-check-host`-Muster),
[ADR-0004](../../adr/0004-durchsetzungs-emission.md)
(Stolperdraht-Charakter des Guards, kein Sandbox-Anspruch),
[`MR-071`](../../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand)
(Fall-Anlage je Transport-Form).

**Berührte Spec-Stellen:** — (das Makefile-Target, der Guard-Script-Kopf und
die Sensor-Doku tragen keine `SPEC-`/`ARC`-Kennung; der Verweis zeigt aufwärts).

**Verantwortlich:** —

**Autor:** pt9912 — Rolle Planner. **Datum:** 2026-11-30.

---

## 1. Ziel und Abgrenzung

<!-- BEDIENHINWEIS: Ziel = ein Satz, Liefer-Fokus, kein "wir machen
aufraeumen". Abgrenzung = je Punkt eine Begruendung, nicht nur eine Nennung:
ein Ausschluss ohne Grund ist eine Behauptung. Keine Mindestzahl — ein echter
Ausschluss ist besser als vier erfundene. -->

**Ziel:** das Target `make commit-msg-check` — die Default-Prüf-Instanz des
PreToolUse-Message-Guards
[`.claude/hooks/pretooluse-commit-msg-guard.sh`](../../../../.claude/hooks/pretooluse-commit-msg-guard.sh) —
fährt docker-frei: das gefetchte d-check-Binary am Host (`$(DCHECK_CARRIER)`,
`.harness/state/bin/d-check`) statt eines `docker run … $(DCHECK_REF)`, mit
byte-genau identischer Flag-Menge (`--enable commits` samt vollständiger
`--disable`-Liste — der Audit-Vergleich am Target-Kommentar hält die Paarung
gegen die `doc-commits`-Zeile von `d-check.mk`). Netz-frei und Daemon-frei;
fehlt der Carrier, bricht das Rezept fail-closed (Exit 2) mit benannter
Abhilfe (`make dcheck-fetch` — Netz an genau diesem Aufruf, je
`docs-check-host`-Muster). Die Doku-Stellen, die den docker-Transport dieses
Targets als Weg nennen, ziehen docker-los nach.

**Ausdrücklich NICHT in diesem Slice** — je Punkt mit Begründung:

- **Der Env-Knopf `PRETOOLUSE_COMMIT_MSG_CHECKER` bleibt unberührt** — er
  existiert für die Testbarkeit des Guards (gepinntes bats-Image fährt ohne
  Docker und ohne `git`, Guard-Skriptkopf); seine Semantik — Ersetzung hinter
  der Match-/Existenz-Prüfung — ändert sich nicht. Arbeit an einem zweiten
  Weg für die Prüf-Instanz wäre ein anderer Vorgang.
- **Die `.githooks/`-Träger bleiben bewusst stehen** — `.githooks/commit-msg`
  und `.githooks/pre-commit` rufen kein Docker (Makefile-Kommentar am
  `hooks-install`-Target) und tragen ihre Hälfte der Regel damit schon
  docker-los; die Sensor-Doku nennt Docker für sie nur in der Negation
  („setzt kein Docker voraus"), die korrekt bleibt.
- **Der `dcheck-fetch`-Träger und die Pins (`DCHECK_CARRIER`, `DCHECK_IMAGE`,
  `DCHECK_DIGEST`) werden nicht angetastet** — der docker-lose Transport mit
  Pin-Kette existiert; der Slice wechselt nur den Verbraucher. Transport-Arbeit
  wäre ein anderer Vorgang.
- **Die gepinnte Image-Fassung bleibt** — `make docs-check` und der
  `DCHECK_REF`-Pin bleiben opt-in Weg
  ([`ADR-0109`](../../adr/0109-gates-lauefer-docker-los-image-weg-opt-in.md));
  der docker-lose Weg kommt dazu, keiner wird gestrichen — dieselbe Linie wie
  die bisherigen [`ADR-0109`](../../adr/0109-gates-lauefer-docker-los-image-weg-opt-in.md)-Konversionen.

## 2. Definition of Done

<!-- BEDIENHINWEIS: je Zeile ein pruefbares Kriterium. -->

- [ ] **Liefer-Punkt 1:** das Rezept von `commit-msg-check` fährt
      `$(DCHECK_CARRIER)` statt `docker run … $(DCHECK_REF)`; die Flag-Menge
      (`--enable commits` + `--disable`-Liste) ist byte-genau identisch — der
      Audit-Vergleich gegen `d-check.mk` (Kommando im Target-Kommentar) liefert
      Exit 0; bei fehlendem Binary bricht das Rezept fail-closed (Exit 2) mit
      einer Meldung, die `make dcheck-fetch` als Abhilfe nennt.
      *Beleg:* grüner Target-Lauf mit Carrier (Kennungs-Message → Exit 0,
      Kennungs-freie → Exit 1), roter Lauf mit entzogenem Carrier
      (`DCHECK_CARRIER` auf einen nicht existierenden Pfad → Exit 2); je Form
      einmal rot an der Quelle besichtigt
      ([`AGENTS.md`](../../../../AGENTS.md) §3.6).
- [ ] **Liefer-Punkt 2:** die Doku-Stellen, die den docker-Transport dieses
      Targets als Weg nennen, tragen den Host-Carrier docker-los:
      [`harness/sensors/commit-msg-check.md`](../../../../harness/sensors/commit-msg-check.md)
      (Prüf-Instanz-Beschreibung im Träger-Abschnitt, Sperren-Abschnitt „bevor
      es das Bild startet"),
      [`.claude/hooks/pretooluse-commit-msg-guard.sh`](../../../../.claude/hooks/pretooluse-commit-msg-guard.sh)
      (Kopf-Kommentar, Zeile mit „(docker/d-check)"),
      [`harness/README.md`](../../../../harness/README.md) §Sensors — Zeile
      prüfen; sie nennt kein docker, ein Edit entfällt voraussichtlich.
      Je §3.7-Form: Transport-Beschreibung im Indikativ, adressiert an den,
      der die Stelle ändert. *Beleg:* kein Text behauptet einen Transport,
      den das Rezept nicht fährt; der Doc-Gate-Lauf ist befund-los.
- [ ] **Liefer-Punkt 3:** die hermetische Guards-Suite
      [`test/commit-msg-guard.bats`](../../../../test/commit-msg-guard.bats)
      bleibt grün (sie ruft die reale Instanz nie — ihr Kopf-Kommentar führt
      die docker-/d-check-Annahme nur als Beschreibung der nicht gerufenen
      Instanz; ihre Text-Anpassung gehört zu LP2), und je neue Transport-Form
      existiert eine Fall-Anlage je
      [`MR-071`](../../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand):
      fehlt die `test -x`-Probe oder nennt die Meldung die Abhilfe nicht,
      färben die Fälle rot. Fährt der Suite-Ort (gepinntes bats-Image ohne
      make und ohne Carrier) eine Form real nicht, steht die Grenze am selben
      Ort benannt und der Rot-Beleg zur realen Quelle trägt der Lauf am
      geänderten Rezept (LP1-Beleg). *Beleg:* `make test` grün; die Anlage
      nennt ihren roten Lauf oder die benannte Grenze im Slice.
- [ ] `make gates` grün.
- [ ] Review durchgeführt, Report unter `docs/reviews/` liegt vor
      (`.harness/skills/reviewer.md`) — Rollenwechsel nach Schritt 8 des
      Minimal Agent Workflow (`AGENTS.md` §6), kein Self-Review (Modul 8).
- [ ] Closure-Notiz mit Steering-Loop-Lerneintrag.
- [ ] Beobachtungs-Register (`../observations/`) fortgeschrieben — neues
      Verzeichnis `BEO-<KUERZEL>/<slug>/` oder eine weitere Datei in dessen
      `evidence/`; kein Zähler wird gesetzt, er folgt aus den Dateien. Keine
      Beobachtung angefallen ist ebenfalls eine Antwort und wird in §7 notiert.
- [ ] Jedes Risiko aus §6 trägt einen Ausgang (eingetreten / entfallen / weiter offen).
- [ ] Die drei Paarungen (Anker · Folge-Slice · Register) sind getragen — im Repo **ohne** Wellen-Betrieb hier geprüft, im Repo **mit** Wellen von der nächsten Welle-Closure (auch für Slices ohne Wellen-Zugehörigkeit).

## 3. Plan (vor Code)

| Datei / Komponente | Änderungs-Art | Begründung |
|---|---|---|
| `Makefile` (Rezept `commit-msg-check`, Kommentarblock darüber) | update | LP1: `test -x`-Probe fail-closed (Exit 2, Abhilfe-Meldung nennt `make dcheck-fetch`) + Carrier-Aufruf `"$(DCHECK_CARRIER)" --enable commits … --commit-msg "$(abspath $(MSG))"` statt `docker run`; die Flag-Menge bleibt unverändert, damit der Audit-Vergleich gegen `d-check.mk` Exit 0 bleibt; das `--network none`-Attribut entfällt mit dem Transport (Host-Aufruf hat kein Netz-Verhalten zu decken) |
| [`harness/sensors/commit-msg-check.md`](../../../../harness/sensors/commit-msg-check.md) | update | LP2: Prüf-Instanz- und Sperren-Beschreibung docker-los (§3.7-Form) |
| [`.claude/hooks/pretooluse-commit-msg-guard.sh`](../../../../.claude/hooks/pretooluse-commit-msg-guard.sh) | update | LP2: Kopf-Kommentar („(docker/d-check)") docker-los; der Code-Pfad der Ersetzungs-Stelle ist unberührt |
| [`harness/README.md`](../../../../harness/README.md) §Sensors | update | LP2: nur falls die Target-Zeile docker zum `make`-Weg nennt — voraussichtlich kein Edit |
| [`test/commit-msg-guard.bats`](../../../../test/commit-msg-guard.bats) | update | LP3: Kopf-Kommentar-Annahme docker-los + Fall-Anlage je Transport-Form (Form je [`MR-071`](../../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand)) |

- Ansatz: die Flag-Zeile wird als Ganzes umgestellt und einmal gegen
  `d-check.mk` diff-geprüft (Audit-Kommando am Target-Kommentar) — nie
  Teil-Umstellung mit gleichzeitigem Flag-Anfassen; der Audit-Vergleich ist
  der Wächter der Paarung und bleibt byte-genau. Die Meldung des
  fail-closed-Zweigs folgt der Form der bestehenden Sperren („commit-msg-check:
  …" nach stderr, Exit 2).

## 4. Trigger

<!-- BEDIENHINWEIS: Beispiele — "Wenn Welle X done." / "Wenn Carveout CO-NN
aufgeloest." -->

**Start** (`open` → `next`): Auftrag liegt vor — der Auftraggeber hat die
docker-frei-Entscheidung getroffen, der Architect-Befund aus der Vorabzug-Closure
(„Guard-Default-Check ist der einzige Gates-Umweg über docker, den
[ADR-0109](../../adr/0109-gates-lauefer-docker-los-image-weg-opt-in.md) nicht
konvertiert hat") benennt den Gegenstand.

**Start** (`next` → `in-progress`): Implementer übernimmt in einem eigenen
Arbeitsbaum — nicht im Haupt-Arbeitsbaum, der bereits den uncommitteten Hunk
aus §6 (Risiko 1) trägt; der Carrier ist am Arbeitsbaum beschaffbar
(`make dcheck-fetch`).

**Rückführungen — vorab benennen, nicht erst im Nachhinein begründen:**

- `in-progress` → `next` (zu groß, zurück zur Zerlegung): die Doku-Nachzüge
  öffnen einen zweiten Bauch — mehr Dokubäume nennen den Transport, als eine
  Review-Sitzung trägt.
- `in-progress` → `open` (blockiert — Carveout?): der Carrier ist am
  Arbeitsbaum nicht beschaffbar (`make dcheck-fetch` bricht) und der
  Rezept-Wechsel ist ohne realen Carrier-Lauf nicht einschätzbar.

## 5. Closure-Trigger

DoD vollständig mit den Belegen je Liefer-Punkt (grüner und roter Target-Lauf,
Paarungs-Diff Exit 0, befund-lose Doc-Gate-Läufe), Review-Report unter
`docs/reviews/`, Closure-Notiz mit Lerneintrag; `make gates` grün zum
Inhalts-Commit; danach `git mv` nach `done/` (Pfade in §7 stehen schon in der
Ruheort-Form).

## 6. Risiken und offene Punkte

<!-- BEDIENHINWEIS: Was koennte schief gehen? Welche Carveouts entstehen
ggf.? Die drei Ausgaenge stehen als Form in der Zeile darunter. Eine
Bedrohung an einer Vertrauensgrenze gehoert nicht hierher: Sie bekommt sofort
ihren eigenen Ausgang (Baseline-Regelwerk modul-04-adrs.md §Bedrohung, Grenze,
Ausgang). -->

- **Der Haupt-Arbeitsbaum trägt bereits einen uncommitteten Makefile-Hunk, der
  Liefer-Punkt 1 entspricht** — entstanden zwischen den Lektüren des
  planenden Laufs; kein Claim im Lifecycle (keine Slice-Datei unter
  `in-progress/`, Arbeitsbaum verändert nur `Makefile`). Der Implementer-Lauf
  prüft die Byte-Genauigkeit der Flag-Menge gegen `d-check.mk` und adoptiert
  oder verwirft den Hunk in seinem eigenen Arbeitsbaum — zwei Läufe in
  derselben Arbeitskopie bleiben verboten — **Ausgang:** <eingetreten:
  Adoptions-Entscheidung mit Beleg im Slice | entfallen: Grund | weiter offen:
  → Register>
- **Frischer Klon ohne Carrier:** das Binary liegt git-ignoriert unter
  `.harness/state/bin/`; der erste `git commit -F`-Aufruf am frischen Klon
  bricht durch den Guard fail-closed, bis `make dcheck-fetch` lief. Das
  Verhalten ist benannt (die LP1-Meldung nennt die Abhilfe), nicht still;
  beobachtet wird, ob die Meldung im Agenten-Kanal zur Abhilfe führt —
  **Ausgang:** <…>
- **Die fail-closed-Form ist am gepinnten bats-Ort kaum real fahrbar** (das
  Image fährt ohne Docker und ohne `git`): ein Fall über einen
  `DCHECK_CARRIER`-Override ist ein nachgebauter Aufruf, kein Bruch an der
  realen Quelle ([`AGENTS.md`](../../../../AGENTS.md) §3.6); ob er trägt,
  wird beim Zähne-Zeigen an der Rezept-Zeile entschieden, und wo kein reales
  Brechen fahrbar ist, trägt die benannte Grenze (LP3) statt stillen Grüns —
  **Ausgang:** <…>

## 7. Closure-Notiz

<!-- BEDIENHINWEIS — keine Norm; faellt beim Kopieren weg (README.md
§Verwendung, Schritt 5) und darf deshalb nichts Tragendes halten. Reihenfolge:
diese Sektion vor dem `git mv` nach done/ fuellen — einzige Ausnahme ist das
letzte DoD-Item in §2 (die Paarungen suchen in `done/`, also nach dem `git mv`).
Im Repo ohne Wellen-Betrieb braucht die Closure dadurch drei Commits: Inhalt,
`git mv`, Haekchen — das folgt aus der Hard Rule, es widerspricht ihr nicht. -->

Regeln dieser Sektion: Baseline-Regelwerk `modul-06-roadmap.md`
§Das Beobachtungs-Register (vorhandene `BEO-<KUERZEL>/<slug>` **zitieren** statt neu
formulieren — sonst zählt das Register zwei Namen getrennt) ·
`grundlagen-traceability.md` §Herkunfts-Anker für Steering-Loop-Regeln (das
Feld `liegt in` steht **nur**, wenn mit diesem Slice wirklich etwas verkörpert
wurde; Feld und Zielort auf **einer** Zeile, Sektionsangabe innerhalb der
Backticks). Ging der Gegenstand an einen anderen Slice oder entfiel er, trägt
diese Sektion die Zeile `Gegenstand:` mit Kennung oder Grund und jedes Risiko
aus §6 seinen Ausgang; die Liefer-Punkte der DoD bleiben leer
(`modul-05-planning-harness.md` §Ein Slice, dessen Gegenstand ein anderer
übernimmt).

- **Was hat funktioniert:** <…>
- **Was ging anders als geplant:** <…>
- **Steering-Loop-Eintrag:** <… oder entfällt — Eintrag gezählt, nicht
  verkörpert; Feld `liegt in` nur auf einer Zeile mit dem Zielort, falls mit
  diesem Slice etwas verkörpert wurde>
- **Beobachtungs-Register (`../observations/`):** zu prüfen:
  [`BEO-ALL/commit-message-datei-im-scratchpad-ist-fuer-den-docker-daemon-unsichtbar`](../observations/BEO-ALL/commit-message-datei-im-scratchpad-ist-fuer-den-docker-daemon-unsichtbar/observation.md)
  (Stand 2 Belege, Sub-Area `*`) — ihr Befund beruht auf docker im Pfad des
  Targets; trägt dieser Slice die Entfernung, kann die Beobachtung nicht mehr
  auftreten (`gestrichen` mit dieser Begründung in `state.md`, beim
  Lese-Schritt), ein neuer Befund am geänderten Rezept hob sie auf 3× (dann
  Lücke, eigener Folge-Slice). Kein Beleg ohne abgeschlossenen Vorgang.
- **Folge-Slices:** <… oder —>
- **Risiken aus §6:** <jedes mit genau einem Ausgang>
- **Drei Paarungen:** <Anker · Folge-Slice · Register — Ergebnis; im Repo mit
  Wellen-Betrieb prüft die nächste Welle-Closure erneut>

## 8. Sub-Area-Prüfungen und Modus-Begründung

**Vorgelagert — Sub-Area-Wahl prüfen:** berührt ist die Sub-Area `*`
(gesamtes Repo, Kürzel `ALL` — Deklaration in
[`harness/conventions.md`](../../../../harness/conventions.md#modus-deklaration-pro-sub-area)):
das Makefile-Target und die beiden Dokubäume tragen keine engere deklarierte
Sub-Area — `harness/tools/` wird nicht berührt, der Guard-Script liegt unter
`.claude/hooks/` (keine eigene Zeile der Deklaration). Die Schwelle ist durch
die Deklaration selbst erfüllt (Ganze-Repo-Klasse); eine Ausdifferenzierung
besteht nicht.

**Vorgelagert — offene Beobachtungen sichten:** Register durchgegangen
(gemergter Stand, `main` @ 1c344e52); alle `BEO-ALL`-Einträge tragen Sub-Area
`*`. Getroffen von diesem Gegenstand:
`BEO-ALL/commit-message-datei-im-scratchpad-ist-fuer-den-docker-daemon-unsichtbar`
(Zähler 2 für den Stand vor diesem Slice, `evidence/` trägt
`slice-java-skelett.md` und
`slice-traeger-pins-werden-nach-der-publikation-gegen-die-sha256sums-gehalten.md`)
— Behandlung in §7. Kein weiterer Treffer für diesen Gegenstand.

**Modus-Begründung:** alle berührten Sub-Areas GF.
