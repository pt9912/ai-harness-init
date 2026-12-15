# ai-harness-init

## Was ist ai-harness-init?

`ai-harness-init` ist ein Kommandozeilen-Werkzeug, das ein bestehendes Git-Repo mit dem
**AI-Harness-Prozess** aufsetzt — ein festes Set aus Prozess-Regeln, Dokument-Vorlagen und
automatischen Prüfungen (**Gates**), das die Zusammenarbeit von Mensch und KI-Agenten in einem
Projekt geordnet hält. Nach einem Aufruf laufen die Prüfungen im Repo sofort grün, ohne
Nacharbeit. Für Teams, die den Prozess nicht von Hand zusammenkopieren wollen.

## Was kann ich heute tun?

**Nötig:** git und GNU make — und beim allerersten Lauf einmal Internet (danach arbeitet das
Repo netzunabhängig). Docker ist der Weg, keine Pflicht: die Doku-Prüfung läuft per
`make dcheck-fetch` am Host-Carrier (Host-curl), die gepinnten Image-Ziele bleiben der opt-in
Weg. Eine Go-Installation ist nicht nötig. Die ausführliche
Schritt-für-Schritt-Anleitung steht im [Benutzerhandbuch](docs/user/benutzerhandbuch.md).

**Ein Repo aufsetzen** — der Zielordner als Argument benennt das frisch mit `git init`
angelegte Verzeichnis; der Aufruf läuft aus jedem Verzeichnis:

```bash
ai-harness-init --lang go --name "Mein Projekt" <zielordner>
```

Ohne Zielordner bricht der Aufruf mit dem Usage-Text ab, statt still das Verzeichnis
einzurichten, in dem er steht.

Danach läuft dort `make gates` **out-of-the-box grün**: Prozess-Regeln, Vorlagen, Prüfungen und ein
lauffähiges Go-Grundgerüst sind eingerichtet, nichts ist nachzuarbeiten. Dazu kommen für Claude Code
je ein Rollen-Typ für die sechs Prozess-Rollen und, wo das Aufsetzen seine Programmdatei ablegen
kann, eine lokale Erfassung, die je Werkzeug-Aufruf
eines Agenten eine Zeile schreibt — [was sie aufzeichnet](docs/user/benutzerhandbuch.md#was-die-erfassung-aufzeichnet).
Ohne `--lang` entsteht ein
rein dokumentgeführtes Repo — die Sprache kommt später per `add-lang` dazu.

**Eine Sprache oder ein Modul nachziehen:**

```bash
ai-harness-init add-lang go apps/api
```

Wiederholbar — mehrere Aufrufe mit verschiedenen Pfaden ergeben ein **Mono-Repo**, auch mit
gemischten Sprachen. Unterstützt sind heute `go`, `cpp` (C++, per CMake + clang-tidy), `kotlin` (JVM, per Gradle + detekt), `java` (JVM, per Gradle + Checkstyle; die Layouts `flat` und `hexslice`), `python` (Pip-Werkzeuge pytest, ruff und mypy; die Layouts `flat` und `hexslice`) und `csharp` (.NET-SDK, xunit und `dotnet format`; die Layouts `flat` und `hexslice`).

**Die Bauform wählen** — neben der Sprache entscheidet `--arch`, wie das Grundgerüst *geschnitten*
ist:

```bash
ai-harness-init add-lang go apps/api --arch hexagonal
```

Drei Bauformen: `flat` (Standard — ein Einstiegspunkt, keine Schichten), `hexagonal` (die drei
klassischen Schichten: Kern, Ports, Adapter) und `hexslice` (dieselben Schichten **plus** vertikale
Use-Case-Schnitte). Die beiden geschichteten bringen ein **Architektur-Gate** mit, das die
Schichtung im fertigen Repo wirklich prüft — ein verbotener Import lässt `make gates` rot werden,
mit Regel-Name, Datei und Zeile. Bei `flat` wird keines angelegt: dort gäbe es nichts zu prüfen.
`hexagonal` und `hexslice` sind **eigene** Layouts, keine zwei Strenge-Grade desselben. Details im
[Benutzerhandbuch](docs/user/benutzerhandbuch.md).

**Denselben Aufruf gefahrlos wiederholen.** Ein zweiter Lauf ist idempotent: die **kanonischen
Teile** der Infrastruktur (Regelwerk, `Makefile` mit Bausteinen, Skripte) schreibt das Werkzeug auf
den Stand neu, den es **selbst mitbringt** (repariert Abweichungen); alles Übrige legt es nur an,
wo die Datei fehlt — Ihre gefüllten Dateien (Dokumente, `README.md`, Quellcode) und anpassbare
mitgelieferte wie die Prüf-Konfiguration `.d-check.yml` bleiben unberührt. Kein `--force`, kein
Abbruch bei vorhandenen Dateien. Die Aufteilung Datei für Datei steht im
[Benutzerhandbuch](docs/user/benutzerhandbuch.md#ein-repository-erneut-aufsetzen-idempotent). Ein
**neuerer** Regelwerks-Stand kommt nicht durch den
Re-Lauf, sondern mit einem neueren Programm (oder bewusst über `COURSE_TAG`) — die Kurs-Version ist
im Programm gepinnt.

**Das Werkzeug beschaffen.** Fertige Programme für sechs Plattformen
(linux · macos · windows × amd64 · arm64) liegen am
[GitHub-Release](https://github.com/pt9912/ai-harness-init/releases/latest) — herunterladen,
ausführbar machen, fertig. Wer einen Stand **ohne** Versions-Kennzeichnung braucht, baut einmalig
aus dem Quellcode; das geschieht am Host (go build):

```bash
make build
# -> .harness/state/bin/ai-harness-init.build  (opt-in Bild-Weg: make artifact DEST=./bin)
```

Beide Wege Schritt für Schritt im [Benutzerhandbuch](docs/user/benutzerhandbuch.md).

**Was heute noch fehlt:** weitere Sprachen über `go`, `cpp`, `kotlin`, `java`, `python` und `csharp` hinaus.

## Warum ai-harness-init?

Den Harness von Hand aufzusetzen ist mechanisch und fehleranfällig — vor allem bei den
automatischen Prüfungen (den **Gates**). Schnell baut man versehentlich eine Prüfung ein, die
zwar dasteht, aber nichts wirklich prüft: eine trügerische Sicherheit. `ai-harness-init` richtet
stattdessen nur Prüfungen ein, die im fertigen Repo **wirklich laufen** — und legt lieber gar
nichts an als etwas, das es nicht belegen kann.

## Kerngedanke

**Nichts entsteht aus dem Nichts.** Den *Inhalt* — Prozess-Regeln, Dokument-Vorlagen, die
Durchsetzungs-Skripte — holt das Werkzeug aus einer festgelegten, geprüften Quelle (dem Kurs-Stand)
und denkt ihn sich nicht aus. Nur das rein *Mechanische* — Verzeichnis-Struktur, Sprach-Grundgerüst,
die Prüf-Bausteine — erzeugt es selbst, und zwar reproduzierbar: gleiche Eingabe, gleiches Ergebnis.
Und es richtet nur ein, was auch **wirklich läuft** — lieber gar keine Prüfung als eine, die bloß
dasteht.

## Was macht es vertrauenswürdig?

- **Prozess:** [`AGENTS.md`](AGENTS.md) (Hard Rules), [`harness/README.md`](harness/README.md) (Source Precedence, Sensors).
- **Verträge:** [`spec/lastenheft.md`](spec/lastenheft.md) (`LH-*`-IDs mit Akzeptanzkriterien).
- **Entscheidungen:** [`docs/plan/adr/`](docs/plan/adr/) — z. B. [`ADR-0005`](docs/plan/adr/0005-ziel-repo-distribution.md) (Ziel-Repo-Distributionsmodell).
- **Gates:** `make gates` bündelt die Kante mit `make environment-check` als erstem Check (ein Umgebungs-Befund endet dem Lauf vor den Gates — Bindung und Kanten-Index: [`harness/README.md`](harness/README.md) §Sensors) → `baseline-verify` → `docs-check-host` (links/anchors/ids/codepaths, fetched Binary) → `lint`/`build`/`test` (Go am Host, Command-Guard bats) → `shell-lint` → `ci-lint` → weiter bis `span-check`. Das Architektur-Gate a-check ist **nicht** dabei: es wird in Zielrepos mit geschichtetem Grundgerüst **emittiert**, hier hätte es einen leeren Prüfbereich.
- **Absicherung + Herkunft:** `make gates` läuft docker-los am Host ([`ADR-0109`](docs/plan/adr/0109-gates-lauefer-docker-los-image-weg-opt-in.md)); CI fährt ihn pro Push auf einem frischen Klon. Regelwerk und Vorlagen liegen committet vendored unter `.harness/baseline/` (netzunabhängig, reproduzierbar). Der Voll-E2E-Smoke `make full-smoke` bootstrappt real in ein Wegwerf-Repo und lässt dort `make gates` grün laufen.

## Lizenz

[MIT](LICENSE) © 2026 pt9912. `ai-harness-init --licenses` zeigt den Lizenzhinweis des eingebundenen CommonMark-Parsers. [Goldmark-Lizenz](cmd/ai-harness-init/goldmark.LICENSE)
