# Benutzerhandbuch: ai-harness-init

**Software-Stand:** `v0.10.0` — vorgefertigte Programme für sechs Plattformen (linux · macos · windows × amd64 · arm64). Siehe [Aufgaben](#4-aufgaben) (Bootstrap, `--lang`, `add-lang`), [`--arch`](#ein-geschichtetes-grundgerüst-wählen---arch) und [Betriebs-Operationen](#betriebs-operationen).
**Stand:** 2026-10-19
**Verantwortlich:** ai-harness-init-Team (pt9912)

---

`ai-harness-init` ist ein Kommandozeilen-Werkzeug. Dieses Handbuch beschreibt, **wie Sie damit ein Projekt-Repository aufsetzen** — nicht, wie das Werkzeug intern funktioniert. Sie kommen ans Ziel, ohne den Quellcode zu verstehen.

## Inhalt

1. [Einleitung](#1-einleitung)
2. [Installation und Zugriff](#2-installation-und-zugriff)
3. [Erste Schritte](#3-erste-schritte)
4. [Aufgaben](#4-aufgaben)
5. [Konfiguration](#5-konfiguration)
6. [Was wird angelegt](#6-was-wird-angelegt)
7. [Fehlerbehebung](#7-fehlerbehebung)
8. [Häufige Fragen (FAQ)](#8-häufige-fragen-faq)
9. [Glossar](#9-glossar)
10. [Anhang](#10-anhang)

---

## 1. Einleitung

### Zweck der Software

`ai-harness-init` richtet ein bestehendes Verzeichnis (typischerweise ein frisch angelegtes Git-Repository) so ein, dass es dem **AI-Harness-Prozess** folgt: ein festes Set aus Prozess-Regeln, Vorlagen und automatischen Prüfungen (**Gates**), das die Zusammenarbeit von Mensch und KI-Agenten in einem Software-Projekt geordnet hält.

Von Hand ist dieses Aufsetzen mechanisch, aber fehleranfällig. `ai-harness-init` nimmt Ihnen das ab: Nach einem Aufruf haben Sie ein Repository, in dem die Qualitäts-Prüfungen **sofort grün laufen** (`make gates`), ohne dass Sie etwas nacharbeiten müssen.

### Zielgruppe dieses Handbuchs

Entwicklerinnen, Entwickler und Teams, die ein neues Projekt mit dem AI-Harness-Prozess starten wollen. Sie sollten mit der Kommandozeile und mit `git` umgehen können. **Kein** Vorwissen über den internen Aufbau des Werkzeugs ist nötig.

### Voraussetzungen

Auf dem Rechner, der `ai-harness-init` ausführt, brauchen Sie:

* **git** — für das Projekt-Repository.
* **GNU `make`** — um das aufgesetzte Repository anschließend zu prüfen.
* **Docker oder das d-check-Programm** — das Werkzeug ruft die Doku-Prüfung auf dem Standard-Weg im Container auf; ohne Docker genügt eine d-check-Programmdatei am Host (`DCHECK_CARRIER`, siehe Fehlerbehebung unten). Docker ist damit der Weg, keine Pflicht.
* **Netzwerk-Zugang** — **einmalig** beim ersten Aufruf. `ai-harness-init` lädt das Regelwerk vom festgelegten Kurs-Stand. Danach ist Ihr Repository netzunabhängig.

Für die Gates im aufgesetzten Go-Repository brauchen Sie danach die Host-Werkzeuge (Go-Toolchain und golangci-lint) — `environment-check` prüft sie gegen das Inventar und meldet ein Fehlen als Umgebungs-Befund; die gepinnten Bild-Wege (`lint-image`, `build-image`, `test-image`) stehen daneben als opt-in Weg. Für die übrigen Sprachen bleibt der Bild-Weg der Träger der Prüf-Stufen.

---

## 2. Installation und Zugriff

### Systemanforderungen

* Ein Betriebssystem — Linux, macOS oder Windows (was auf welcher Plattform geprüft wird, steht im Kasten unten); auf dem Gates-Weg des Ziels sind es die Host-Werkzeuge gegen das Inventar, nicht ein Docker-Daemon.
* `git` und GNU `make` auf dem Pfad; Docker nur für den Standard-Weg der Doku-Prüfung im Werkzeug oder die opt-in Bild-Wege.
* Beim ersten Aufruf: Internet-Zugang.

> **Was wo geprüft wird — damit Sie wissen, worauf Sie sich stützen.** Zwei verschiedene Prüfungen,
> und sie decken nicht dasselbe:
>
> * **Bei jeder Änderung am Quellcode** läuft der **vollständige Durchlauf** (Repo aufsetzen,
>   Prüfungen grün) — auf **Linux/Intel-AMD**, auf einer Maschine.
> * **Beim Erstellen eines Release** wird auf **allen sechs** ausgelieferten Dateien geprüft, dass
>   das Programm auf seiner Plattform **startet**. Mehr nicht.
>
> Für **macOS**, **Windows** und **Linux/ARM** ist damit belegt, dass das Programm dort **läuft** —
> **nicht**, dass ein kompletter Durchlauf dort durchläuft. Grund für macOS und Windows: die
> gehosteten Prüf-Maschinen können die benötigten Linux-Container nicht fahren.
>
> **Das Image der Dokumentations-Prüfung** und, bei einer geschichteten Bauform,
> **das der Architektur-Prüfung** sind je auf einen Digest festgelegt, unter dem das Image für
> **`linux/amd64` und `linux/arm64`** vorliegt; Docker zieht die Variante Ihres Rechners selbst,
> auf ARM (auch Apple Silicon) ohne Emulation. Nachsehen lässt sich das mit
> `docker manifest inspect <image>@<digest>` (Referenz und Digest stehen in `d-check.mk` bzw.
> `a-check.mk` Ihres Repositorys). Gefahren wird der vollständige Durchlauf auch hier nur mit der
> `linux/amd64`-Variante.

### Das Werkzeug bereitstellen

Es gibt **drei Wege**. Empfohlen ist der **Download** — fertige Programme für sechs Plattformen; **aktuell ausgeliefert wird `v0.10.0`**. Den Bau aus dem Quellcode brauchen Sie nur, wenn Sie einen Stand **ohne** Versions-Kennzeichnung verwenden wollen. Für macOS und Linux steht der dritte Weg über das **Homebrew-Tap** bereit (siehe [Weg C](#weg-c--über-ein-homebrew-tap-macos-linux)).

#### Weg A — fertiges Programm herunterladen (empfohlen)

**Vorgehen**

1. Öffnen Sie die [Release-Seite](https://github.com/pt9912/ai-harness-init/releases/latest) und laden Sie die Datei für Ihr System herunter:

   | System | Datei |
   |---|---|
   | Linux, Intel/AMD | `ai-harness-init-linux-amd64` |
   | Linux, ARM | `ai-harness-init-linux-arm64` |
   | macOS, Intel | `ai-harness-init-darwin-amd64` |
   | macOS, Apple Silicon | `ai-harness-init-darwin-arm64` |
   | Windows, Intel/AMD | `ai-harness-init-windows-amd64.exe` |
   | Windows, ARM | `ai-harness-init-windows-arm64.exe` |

2. Machen Sie die Datei ausführbar und legen Sie sie unter dem kurzen Namen in einen Ordner Ihres Suchpfads (Linux/macOS; das Beispiel nimmt Linux/Intel und den Ordner `~/.local/bin`):

   ```bash
   chmod +x ai-harness-init-linux-amd64
   mkdir -p ~/.local/bin
   mv ai-harness-init-linux-amd64 ~/.local/bin/ai-harness-init
   ```

   **Prüfen Sie, ob dieser Ordner in Ihrem Suchpfad liegt** (`echo $PATH`) — auf macOS ist `~/.local/bin` standardmäßig **nicht** enthalten. Falls nicht, nehmen Sie einen Ordner, der drin ist, oder ergänzen Sie den Pfad in Ihrer Shell-Konfiguration.

   Unter Windows genügt es, die `.exe`-Datei in einen Ordner Ihres Suchpfads zu legen.

3. Prüfen Sie, dass es läuft:

   ```bash
   ai-harness-init --help
   ```

> **Hinweis für macOS:** Lädt ein Browser die Datei herunter, versieht macOS sie mit einem Quarantäne-Vermerk und verweigert den Start. `xattr -d com.apple.quarantine <datei>` entfernt ihn.

> **Hinweis für Windows:** Die Programme werden **nicht signiert** — der Release-Lauf hat keinen Signier-Schritt. Windows kann den ersten Start deshalb mit einer Warnung unterbrechen. Was genau angezeigt wird, hängt von Ihrer Windows-Version und Ihren Sicherheitseinstellungen ab; hier läuft kein Windows, also steht hier auch kein Dialog-Wortlaut, den niemand nachgeprüft hat.

**Ergebnis**

Liegt der Ordner in Ihrem Suchpfad, ist das Programm unter dem kurzen Namen `ai-harness-init` aufrufbar. **Das Handbuch verwendet ab hier diesen kurzen Aufruf** — das gilt für beide Wege.

Welche Fassung das Programm trägt, meldet `ai-harness-init --version` — die Fassung des Releases, aus dem Sie geladen haben; der Digest bleibt der eindeutige Beleg gegen die `SHA256SUMS` desselben Releases.

Trägt ein Programm keine Fassung — etwa ein Bau ohne Release-Injektion —, meldet `ai-harness-init --version` `ai-harness-init: keine Fassung injiziert — dieser Bau traegt keinen geschnittenen Tag; die Fassung kommt nur mit einem Release-Bau.` und bricht mit **Exit 2** ab.

#### Weg B — aus dem Quellcode bauen

Sie bauen das Programm einmalig selbst — `make build` kompiliert am Host (Go-Toolchain nötig); der Baustein im gepinnten Bild (`make artifact`) ist der opt-in Weg.

**Vorgehen**

1. Holen Sie den Quellcode:

   ```bash
   git clone https://github.com/pt9912/ai-harness-init.git
   cd ai-harness-init
   ```

2. Bauen Sie das Programm und legen Sie es in einen Ordner Ihrer Wahl (im Beispiel den Ordner **bin**):

   ```bash
   make build
   mkdir -p ./bin && cp .harness/state/bin/ai-harness-init.build ./bin/ai-harness-init
   # opt-in Bild-Weg: make artifact DEST=./bin
   ```

3. Prüfen Sie, dass es läuft:

   ```bash
   ./bin/ai-harness-init --help
   ```

**Ergebnis**

Im Ordner **bin** liegt das ausführbare Programm `ai-harness-init`. Kopieren Sie es bei Bedarf an eine Stelle auf Ihrem Pfad (zum Beispiel nach `~/.local/bin`), damit Sie es überall unter dem kurzen Namen aufrufen können.

> **Hinweis:** Weg B baut den Stand, den Sie geklont haben (Schritt 1 holt den aktuellen Entwicklungsstand, nicht die veröffentlichte Version) — die Angaben hier beziehen sich darauf. `make build` legt das Binary am Pfad `.harness/state/bin/ai-harness-init.build` ab; der opt-in Bild-Weg `make artifact DEST=./bin` verlangt die Angabe `DEST` und bricht ohne sie mit einer klaren Meldung ab. Den Zielordner müssen Sie **nicht** vorher anlegen — er wird erstellt, falls er fehlt.

> **Hinweis:** Dieser Bau trägt **keine** Fassung: `ai-harness-init --version` meldet `ai-harness-init: keine Fassung injiziert — dieser Bau traegt keinen geschnittenen Tag; die Fassung kommt nur mit einem Release-Bau.` und bricht mit **Exit 2** ab. Die Fassungs-Kennzeichnung gehört zum Release-Bau (Weg A und Weg C) — am Quell-Bau ist der Fehlt-Fall der dokumentierte Zustand.

#### Weg C — über ein Homebrew-Tap (macOS, Linux)

Das Tap-Repository [`pt9912/homebrew-ai-harness-init`](https://github.com/pt9912/homebrew-ai-harness-init) trägt die Formel `ai-harness-init`; sie wird je Release-Schnitt aus dem Formel-Asset desselben Schnitts nachgezogen — ihr Skeleton liegt versioniert im Quellcode unter `harness/tools/homebrew-formula.rb.tmpl` und wird je Schnitt mit dessen Version und den vier dafür relevanten Plattform-Prüfsummen befüllt (Linux/macOS × Intel-AMD/ARM).

Homebrew lädt das fertige Programm desselben Releases herunter und installiert es — die Fassung reist mit: `ai-harness-init --version` meldet sie; der Digest bleibt der eindeutige Beleg gegen die `SHA256SUMS` desselben Releases.

```sh
brew tap pt9912/ai-harness-init https://github.com/pt9912/homebrew-ai-harness-init
brew trust pt9912/ai-harness-init
brew install pt9912/ai-harness-init/ai-harness-init
```

Homebrew lädt Formeln aus einem Fremd-Tap nur nach ausdrücklicher Freigabe: fehlt die Freigabe, bricht der Laden mit *„Refusing to load formula … from untrusted tap"* ab — `brew trust pt9912/ai-harness-init` gibt sie.

Windows trägt dieser Weg nicht — Homebrew kennt keine Windows-Pakete.

---

## 3. Erste Schritte

### Schnelleinstieg

So setzen Sie ein neues Projekt in unter einer Minute auf:

```bash
mkdir mein-projekt && cd mein-projekt
git init
ai-harness-init --lang go --name "Mein Projekt" <zielordner>
```

Anschließend prüfen Sie, dass alles grün ist:

```bash
make gates
```

### Beispielablauf

Während des Aufsetzens sehen Sie eine Abschluss-Zeile wie:

```text
ai-harness-init: Bootstrap (Baseline v6.18.1 vendored + Doc-Gate + Aggregator + Durchsetzung + Template-Baseline) — --lang=go (Skelett verdrahtet).
```

Das bedeutet: Regelwerk und Vorlagen liegen im Repository, die Prüfungen sind verdrahtet, und ein lauffähiges Go-Grundgerüst ist eingebaut. `make gates` läuft danach ohne Fehler durch. (Ohne `--lang` steht statt „Skelett verdrahtet“ die Meldung „sprach-agnostisch (doc-only Gate)“ — siehe [Ohne Sprache aufsetzen](#ohne-sprache-aufsetzen-doc-only).)

### Wichtigstes Bedienkonzept

`ai-harness-init` arbeitet in **getrennten Schritten** und ist **idempotent**. Getrennt heißt: **Init** legt die sprach-agnostische Harness an, das **Sprachmodul** kommt als eigener Schritt dazu (`add-lang`, wiederholbar). `--lang` beim Init ist die **Kurzform**, die beide Schritte in einem Aufruf erledigt — nicht ein einziger, unteilbarer Vorgang.

Idempotent heißt: Sie können denselben Aufruf gefahrlos wiederholen. Bei einem zweiten Lauf werden die **kanonischen Teile** der Infrastruktur — das Regelwerk samt Vorlagen, die zentrale `Makefile` mit ihren Bausteinen, die Hook-Skripte unter `.claude/hooks/` — auf den Soll-Stand neu geschrieben, den **dieses Programm mitbringt**; das heilt Abweichungen. Es **hebt Sie nicht auf einen neueren Kurs-Stand**: die Kurs-Version ist im Programm fest eingebaut, ein zweiter Lauf desselben Programms holt denselben Stand. Einen neueren Stand bekommen Sie mit einem **neueren Programm** — oder bewusst über [eine andere Kurs-Version](#eine-andere-kurs-version-verwenden). **Was Sie anpassen dürfen oder füllen** — die Prüf-Konfiguration `.d-check.yml`, die Rollen-Anweisungen unter `.claude/agents/` und `.claude/commands/`, Ihre Projekt-Dokumente, `README.md`, Ihr Quellcode — schreibt der Lauf nur, wenn es **fehlt**, und lässt es sonst **unangetastet** (die vollständige Aufteilung steht unter [Ein Repository erneut aufsetzen](#ein-repository-erneut-aufsetzen-idempotent)). Es gibt **keinen** Kollisions-Abbruch und **kein** `--force` — der Re-Lauf ist der normale, sichere Weg, ein Repository zu **reparieren**.

---

## 4. Aufgaben

Dieser Abschnitt beschreibt die häufigsten Aufgaben Schritt für Schritt.

### Ein neues Projekt aufsetzen

**Voraussetzung:** Ein leeres oder frisch mit `git init` angelegtes Verzeichnis, Netzwerk ist erreichbar — und für die Doku-Prüfung Docker (Standard-Weg) oder eine d-check-Programmdatei am Host (`DCHECK_CARRIER`).

**Vorgehen**

1. Führen Sie das Werkzeug mit Zielordner, Sprache und Projektnamen aus — der
   Zielordner als Argument benennt das zu einrichtende Git-Repo, der Aufruf läuft
   darum aus jedem Verzeichnis:

   ```bash
   ai-harness-init --lang go --name "Mein Projekt" <zielordner>
   ```

**Ergebnis:** Das Verzeichnis enthält jetzt Regelwerk, Vorlagen, Prüf-Konfiguration und ein Go-Grundgerüst (siehe [Was wird angelegt](#6-was-wird-angelegt)). Der Platzhalter für den Projektnamen ist durch „Mein Projekt“ ersetzt.

**Hinweise:** Der Aufruf braucht **einmalig** Netzwerk (Regelwerk-Download). `<zielordner>` ist **Pflicht** — ohne ihn bricht der Aufruf mit dem Usage-Text ab, statt still das Verzeichnis einzurichten, in dem er steht; das Ziel muss ein bestehendes Git-Repo sein (`.git` vorhanden), sonst bricht er ebenfalls ab. **Eine vorhandene `Makefile` im Wurzelverzeichnis wird ersetzt** — auch beim ersten Lauf in einem bestehenden Projekt, ohne Meldung; eigene Targets darin gehen verloren. Eigene Targets gehören in `repo.mk` im Wurzelverzeichnis: das Aufsetzen legt die Datei einmal an, wenn sie fehlt, und überschreibt sie nie; die `Makefile` liest sie ein. Ein Target darin rufen Sie mit `make <target>`; ein eigenes Gate hängen Sie mit der Zeile `GATE_CHECKS += <target>` in `make gates` ein. Jedes Target darin braucht eine Zeile in `harness/README.md` unter `## Sensors (Feedback-Gates)`, sonst färbt `make docs-check` rot (siehe [Zeilenenden und Kennungs-Form der Prüf-Konfiguration](#zeilenenden-und-kennungs-form-der-prüf-konfiguration), Absatz „Jedes Target hat eine Zeile im Gate-Index"). Übertragen Sie Targets aus einer alten `Makefile` vor dem Aufsetzen dorthin. <!-- d-check:ignore (der Pfad entsteht erst im aufgesetzten Repository) --> `--lang` ist **optional** — ohne Sprache setzt das Werkzeug ein rein dokumentgeführtes Repository auf (siehe [Ohne Sprache aufsetzen](#ohne-sprache-aufsetzen-doc-only)). Den Aufruf können Sie gefahrlos wiederholen (siehe [Ein Repository erneut aufsetzen](#ein-repository-erneut-aufsetzen-idempotent)).

### Ohne Projektnamen aufsetzen

**Voraussetzung:** wie oben.

**Vorgehen**

```bash
ai-harness-init --lang go <zielordner>
```

**Ergebnis:** Das Repository wird aufgesetzt, aber der Platzhalter `<Projektname>` bleibt in den Vorlagen stehen. Sie können ihn später von Hand ersetzen. `--name` ist optional.

### Ohne Sprache aufsetzen (doc-only)

**Voraussetzung:** Sie wollen zuerst die Prozess- und Architektur-Dokumente aufsetzen und die Zielsprache **später** entscheiden (empfohlen: „doc führt“ — die Sprache ist eine Architektur-Entscheidung, kein Startargument).

**Vorgehen**

```bash
ai-harness-init --name "Mein Projekt" <zielordner>
```

**Ergebnis:** Das Repository erhält Regelwerk, Vorlagen, Prüf-Konfiguration und die automatischen Schutz-Hooks (Command-Guard) — **aber kein Sprach-Grundgerüst**. `make gates` läuft dokument-only grün (Dokumentations-Prüfung + Regelwerk-Verifikation), ohne Kompilier-/Test-/Linter-Schritt. Ein Sprachmodul fügen Sie später mit `add-lang` hinzu (siehe unten).

### Ein Sprachmodul hinzufügen (`add-lang`)

**Voraussetzung:** Ein bereits aufgesetztes Repository (die zentrale `Makefile` existiert).

**Vorgehen**

```bash
ai-harness-init add-lang go .
```

`<pfad>` ist der Zielort des Moduls; `.` verortet es am Repository-Wurzelverzeichnis. Für ein **Mono-Repo** rufen Sie `add-lang` mehrfach mit verschiedenen Pfaden auf:

```bash
ai-harness-init add-lang go apps/api
ai-harness-init add-lang go apps/web
```

**Ergebnis:** Je Aufruf entstehen das Sprach-Grundgerüst unter `<pfad>`, seine Prüf-Bausteine (`harness/mk/<modul>.mk`) und ein Schutz-Eintrag (`tools/harness/blocked/<sprache>`). Danach fährt `make gates` zusätzlich die Prüfungen des neuen Moduls. Die Abschluss-Zeile lautet z. B.:

```text
ai-harness-init: add-lang go nach apps/api — Skelett + harness/mk/apps-api.mk + tools/harness/blocked/go.
```

**Hinweise:** `--lang <sprache>` beim Aufsetzen ist die Kurzform für „aufsetzen **und** ein `add-lang(<sprache>, .)`“. Der `<pfad>` muss innerhalb des Repositorys liegen (kein absoluter Pfad, kein `..`).

### Ein geschichtetes Grundgerüst wählen (`--arch`)

**Voraussetzung:** wie bei `add-lang`.

Standardmäßig entsteht ein **flaches** Grundgerüst: ein Einstiegspunkt, keine Schichten. Es gibt zwei geschichtete Bauformen, und sie sind **keine zwei Strenge-Grade derselben Sache**, sondern eigene Layouts mit eigenen Verzeichnisnamen:

| `--arch` | Bauform | wann |
|---|---|---|
| `flat` (Standard) | ein Einstiegspunkt, keine Schichten | kleine Werkzeuge; Sie wollen die Struktur selbst wählen |
| `hexagonal` | die drei klassischen Schichten: Kern, Ports, Adapter (getrieben/treibend) | der übliche Fall für eine Anwendung mit Fachlogik |
| `hexslice` | dasselbe **plus** vertikale Use-Case-Schnitte (jeder Schnitt mit eigenen Ports) | viele fachlich getrennte Anwendungsfälle, die nebeneinander wachsen sollen |

```bash
ai-harness-init add-lang go apps/api --arch hexagonal
```

**Ergebnis — zusätzlich zum flachen Fall:**

- der Code liegt in Schichten. Bei `hexagonal`: `internal/hexagon/core/…` (Fachlogik **und** Anwendungsfall), `internal/hexagon/port/…` (die Schnittstellen nach außen — bewusst **ohne** eigene Importe), `internal/adapter/driven/…` (was der Kern benutzt: Datenbank, Datei, Fremdsystem), `internal/adapter/driving/…` (was den Kern antreibt: CLI, HTTP), dazu `cmd/<binary>/main.go` als Verdrahtungs-Punkt. Bei `hexslice`: `internal/hexagon/domain/…`, `internal/hexagon/application/<bereich>/<use-case>/…` (mit eigenen `ports/`, gegliedert nach `inbound`/`outbound`), `internal/adapters/{driving,driven}/…`, ebenfalls mit `cmd/<binary>/main.go`;
- **das Architektur-Gate wird mitgeliefert**: `<pfad>/.a-check.yml` (die Schicht-Regeln) und `a-check.mk` (der Prüf-Baustein). `make gates` fährt es mit.

Das Architektur-Gate prüft die **Abhängigkeitsrichtung**: Importe zeigen nur nach innen. Ein Verstoß — etwa ein Import aus der Domain in einen Adapter — lässt `make gates` **rot** werden, mit Datei und Zeile:

```text
internal/hexagon/domain/example/greeting.go:8: core-impurity: Kern importiert app/internal/adapters/driven/notify
```

Bei `hexagonal` greifen zwei Regeln, die **unabhängig von den erlaubten Richtungen** gelten und darum auch von keiner zusätzlichen Kante aufgehoben werden. Beide sind an einem echten Lauf gemessen, nicht behauptet:

```text
internal/hexagon/core/greeting.go:9: app-impurity: Application importiert app/internal/adapter/driven/memory
internal/adapter/driving/cli/cli.go:11: lateral-adapter: Adapter importiert anderen Adapter app/internal/adapter/driven/memory
```

Die erste sagt: der **Kern** sieht keinen Adapter — er kennt nur seine Ports. Die zweite: die beiden **Adapter-Seiten sehen einander nie** — was den Kern antreibt, greift nicht selbst auf Datenbank oder Fremdsystem zu. Zusammengesteckt wird ausschließlich in `cmd/<binary>/main.go`: dort entsteht der getriebene Adapter, wird dem Anwendungsfall übergeben und dieser an die treibende Seite.

**Bei `--arch flat` (dem Standard) wird kein Architektur-Gate angelegt** — es gäbe dort keine Schichten zu prüfen, und ein Gate ohne Prüfbereich wäre eine leere Zusage.

**Die treibende Seite wird bei `hexagonal` bewusst mitgeprüft** — strenger, als es verbreitete Vorlagen tun, die sie als reinen Verdrahtungs-Bereich freistellen. Der Grund: ein zu strenger Standard meldet sich beim **ersten** Lauf und kostet Sie eine Zeile; ein zu lascher meldet sich **nie** und lässt einen Bereich still ungeprüft. Wollen Sie die Freistellung, tragen Sie in **Ihrer** `.a-check.yml` `"internal/adapter/driving/**"` unter `composition_root` ein — eine Zeile, in einer Datei, die das Werkzeug nie überschreibt.

**Wichtig für die Pflege:** `.a-check.yml` gehört Ihnen — ein erneutes Aufsetzen überschreibt sie nicht. Bei `hexslice` gilt: legen Sie einen **weiteren** Use-Case-Schnitt an, tragen Sie ihn dort nach (je ein Eintrag unter `app` und, falls er eigene Ports hat, unter `ports_inbound` bzw. `ports_outbound` — je nach Richtung, mit eigenem `direction:`). Vergessen Sie es, fällt der neue Code unter keine Schicht: importiert er eine, meldet das Gate `wrong-direction` — importiert er keine, bleibt er unbemerkt ungeprüft. Bei `hexagonal` wachsen neue Dateien in die bestehenden vier Schichten hinein; nachzutragen ist erst, wenn Sie ein **neues** Schicht-Verzeichnis anlegen.

**Grenzen:** `--arch hexslice` liefern alle sechs Sprachen (`go`, `cpp`, `kotlin`, `java`, `python`, `csharp`), `--arch hexagonal` nur der **Go**-Renderer. Eine Sprache, deren Renderer die gewählte Bauform nicht kennt (`cpp`, `kotlin`, `java`, `python` oder `csharp` mit `hexagonal`), endet mit Exit 2 und nennt die Bauformen, die **diese** Sprache kann — statt still ein Grundgerüst ohne Schichten anzulegen; eine unbekannte Bauform ebenso, mit Nennung der verfügbaren Werte. Die Meldung für `--lang python --arch hexagonal` lautet `Fehler: unbekannte Architektur "hexagonal"; verfuegbar: flat, hexslice`.

### Das aufgesetzte Repository prüfen

**Voraussetzung:** Der Aufsetz-Lauf war erfolgreich; die Host-Werkzeuge tragen das Inventar-Soll (der erste Check meldet ein Fehlen als Umgebungs-Befund) und das d-check-Programm liegt an seiner Ablage — `make dcheck-fetch` holt es einmalig (Netz an diesem Aufruf).

**Vorgehen**

```bash
make gates
```

**Ergebnis:** Alle Prüfungen laufen durch (Exit-Code 0). Dazu gehören die Dokumentations-Prüfung und die Go-Prüfungen (Kompilieren, Test, Linter). Ein grüner Lauf bestätigt: Das Repository ist aufsetzbereit und korrekt verdrahtet.

**Hinweise:** `make gates` fährt am Host — docker-los. Der erste Check (`environment-check`) prüft die Werkzeuge der Umgebung gegen das Inventar (`tools/harness/environment-inventory.txt`); die Dokumentations-Prüfung fährt das d-check-Programm, das `make dcheck-fetch` einmalig aus dem gepinnten Release-Programm ablgt (dieser Aufruf braucht Netz). Wer den gepinnten Bild-Weg fahren will (`docs-check`, die `-image`-Ziele), braucht Docker — das ist der Weg, keine Pflicht.

**Ein bereits aufgesetztes Repository geklont — kein eigener `ai-harness-init`-Lauf.** Haben Sie ein Repository geklont, das jemand anderes (oder eine CI) bereits aufgesetzt hat, brauchen Sie keinen eigenen Lauf: `make gates` funktioniert unverändert, denn die Gates prüfen die Host-Werkzeuge (environment-check) und den versionierten Inhalt. **Grenze der diagnose-Form:** wenn die d-check-Ablage (`.harness/state/bin/d-check`) an diesem Klon nicht liegt, bricht `docs-check-host` mit der Diagnose ab (Exit 2) — der Schritt ist `make dcheck-fetch` (einmalig Netz), danach läuft `make gates` wieder.

**Was dabei fehlt:** Der **Träger** — die `ai-harness-init`-Programmdatei selbst, die das Repository für zwei der fünf [Betriebs-Operationen](#betriebs-operationen) (`archive-welle`, `span-report`) braucht — liegt in einem **gitignorierten** Zustands-Bereich (`.harness/state/bin/`) und reist deshalb **nicht** mit einem Klon. `make gates` bleibt davon unberührt, ebenso `make span-clean`, das den Träger gar nicht anfasst. `make archive-welle`/`make span-report` melden nach einem frischen Klon: *„der Traeger liegt nicht … dieses Repo … nicht"* — kein Fehler, kein rotes Gate, nur eine Aussage über den fehlenden Träger.

**Wie der Träger zurückkommt:** `make traeger-fetch` holt ihn aus dem gepinnten Release nach — **einmalig** Netzwerk für diesen Aufruf, danach funktionieren `archive-welle` und `span-report` ebenfalls.

### Der Stop-Hook am Ende einer Claude-Code-Antwort

Das aufgesetzte Repository bringt den Hook `.claude/hooks/stop-require-gates.sh` mit. Er läuft, wenn Claude Code eine Antwort beenden will, und prüft, ob der Stand von einem grünen `make gates` gedeckt ist. Ein grüner Lauf schreibt dafür zwei Stempel unter `.harness/state/`: den Inhalts-Hash des Arbeitsbaums und den damaligen HEAD. <!-- d-check:ignore (die Pfade entstehen erst im aufgesetzten Repository) -->

- **Normalfall:** Ist HEAD derselbe wie beim letzten grünen Lauf, gibt der Hook frei. Ist seitdem ein neuer Commit entstanden, blockiert er, sobald der Arbeitsbaum vom Nachweis abweicht — die Antwort endet erst nach einem erneuten grünen `make gates`.
- **Streng:** Jedes Antwort-Ende, dessen Inhalt nicht gedeckt ist, blockiert — auch ohne neuen Commit. Einschalten lässt sich das für alle mit der versionierten Datei `.harness/stop-gate-streng` (Inhalt beliebig) oder lokal mit `STOP_GATE_STRENG=1`. Streng gilt außerdem, solange noch kein grüner Lauf einen HEAD-Stempel geschrieben hat. <!-- d-check:ignore (der Pfad entsteht erst im aufgesetzten Repository) -->
- **Fehler und Wiederholung:** Ein unerwarteter Fehler im Hook blockiert. Ein frischer Klon ohne Stempel und ohne lokale Änderung geht frei. Beim zweiten Stop derselben Antwort gibt der Hook frei, damit ein dauerhaft rotes Gate keine Endlosschleife erzeugt.

**Grenze:** Eine „fertig"-Meldung ohne neuen Commit geht im Normalfall ohne Gate-Lauf durch; das Netz dafür ist die CI auf dem Push.

### Die Arbeitsabläufe des Agenten aufrufen (Slash-Commands)

**Voraussetzung:** Ein aufgesetztes Repository, in dem Sie mit Claude Code arbeiten.

**Vorgehen:** Das Aufsetzen legt unter `.claude/commands/` drei Arbeitsabläufe an. Claude Code bietet jede Datei dort als **Slash-Command** an: Sie tippen in der Eingabe einen Schrägstrich und den Dateinamen ohne `.md`; was Sie dahinter schreiben, bekommt der Agent als Argument.

| Command | Wofür |
|---|---|
| `/implement-slice` | setzt einen Slice um — eine Arbeitseinheit mit Plan unter `docs/plan/planning/`. Der Agent liest den Plan, setzt ihn um, lässt `make gates` laufen und übergibt an Review und Verifikation. Argument ist die Slice-Datei. |
| `/plan-welle` | plant eine Welle — ein Bündel von Slices, das gemeinsam geplant und geschlossen wird — und legt ihre Plan-Datei unter `docs/plan/planning/` an. |
| `/close-welle` | schließt eine Welle in sechs Schritten: Abschluss-Bedingung prüfen, Trigger-Audit, Abschluss-Notiz schreiben, Zeitdokumente archivieren, Abschluss-Commit, Roadmap fortschreiben. |

**Hinweise:** Die drei Dateien sind **Anleitungen**, keine Prüfungen — sie beschreiben dem Agenten den Ablauf, erzwingen ihn aber nicht; erzwingen tun die Gates und die Hooks unter `.claude/hooks/`. Jede trägt einen mit `ANPASSEN` markierten Abschnitt für die Besonderheiten Ihres Repositorys, den Sie selbst füllen. Ein erneutes Aufsetzen schreibt eine vorhandene Datei dort nicht neu (siehe [Ein Repository erneut aufsetzen](#ein-repository-erneut-aufsetzen-idempotent)).

### Ein Repository erneut aufsetzen (idempotent)

**Voraussetzung:** Sie wollen ein bereits aufgesetztes Verzeichnis reparieren — etwa nach einem abgebrochenen Lauf oder nachdem eine mitgelieferte Datei fehlt oder versehentlich verändert wurde. (Auf einen **neueren Kurs-Stand** hebt Sie dieser Lauf **nicht**; dafür siehe [Eine andere Kurs-Version verwenden](#eine-andere-kurs-version-verwenden).)

**Vorgehen** — einfach denselben Aufruf wiederholen:

```bash
ai-harness-init --lang go --name "Mein Projekt" <zielordner>
```

**Ergebnis:** Der Lauf ist **idempotent** (Exit-Code 0). Er behandelt die Dateien in zwei Klassen; beide holen **denselben** Kurs-Stand wie beim ersten Lauf:

| Klasse | Dateien | Beim erneuten Aufsetzen |
|---|---|---|
| **kanonisch** | das Regelwerk samt Vorlagen unter `.harness/baseline/`; `Makefile`, `d-check.mk` (bei einer geschichteten Bauform auch `a-check.mk`) und die `.mk`-Bausteine unter `harness/mk/` samt `harness/mk/ai-harness-init.md`, dem Teil des Gate-Index, der die Targets dieser Dateien führt; die Skripte unter `tools/harness/`; `.claude/settings.json` und die Skripte unter `.claude/hooks/`; `harness/erfassung-feldliste.md`, `.harness/.gitignore` sowie die `.gitattributes` unter `.harness/` und `tools/harness/` | wird jedes Mal auf den Soll-Stand neu geschrieben, den dieses Programm mitbringt — eine von Hand geänderte Datei ist danach wieder die mitgelieferte <!-- d-check:ignore (die Pfade entstehen erst im aufgesetzten Repository) --> |
| **nur bei fehlender Datei** | **jede andere** Datei, die das Aufsetzen anlegt — die Prüf-Konfiguration `.d-check.yml` (bei einer geschichteten Bauform auch `.a-check.yml`), `.golangci.yml`, das `Dockerfile`, die Rollen-Anweisungen unter `.claude/agents/` und `.claude/commands/`, `repo.mk` für Ihre eigenen Targets (angelegt mit einem Kopfkommentar, ohne Targets), `harness/sensors/.gitkeep`, die Vorlagendatei `harness/sensors/environment-check.md`, die Skills unter `.harness/skills/`, `.githooks/commit-msg` und die drei `.gitattributes` unter `harness/mk/`, `.claude/hooks/` und `.githooks/`; dazu **Ihre gefüllten Dateien** — die Dokumente unter `spec/` und `docs/plan/planning/`, `README.md`, `AGENTS.md`, `harness/README.md`, `harness/conventions.md`, Ihr Quellcode im Grundgerüst (`go.mod`, `cmd/app/main.go` …) | wird nur an einem freien Pfad geschrieben; eine vorhandene Datei bleibt **unangetastet** <!-- d-check:ignore (die Pfade entstehen erst im aufgesetzten Repository) --> |

Liegen sie bereits, meldet der Lauf bei jedem Re-Lauf `repo.mk`, `harness/sensors/.gitkeep`, `.githooks/commit-msg` und die drei `.gitattributes` mit dem Satz, dass die Datei unberührt bleibt; bei `.githooks/commit-msg` und den drei `.gitattributes` nennt er zusätzlich die Folge (siehe [Zeilenenden und Kennungs-Form der Prüf-Konfiguration](#zeilenenden-und-kennungs-form-der-prüf-konfiguration)). <!-- d-check:ignore (die Pfade entstehen erst im aufgesetzten Repository) --> Einen Skill unter `.harness/skills/` meldet er nur, wenn Ihre Fassung von der mitgelieferten abweicht, zusammen mit dem Pfad der mitgelieferten Vorlage unter `.harness/baseline/` zum Abgleich; ein unveränderter Skill bleibt ungemeldet, und eine neuere Vorlage nach einem Wechsel der Kurs-Version übernehmen Sie von Hand. Für die übrigen Dateien der zweiten Klasse bleibt er still. Die zweite Klasse ist damit durch die erste bestimmt: was dort nicht steht, wird nur bei fehlender Datei geschrieben.

**Hinweise:** Es gibt **kein** `--force` und **keinen** Kollisions-Abbruch. Wollen Sie eine Datei der zweiten Klasse — etwa Ihre angepasste `.d-check.yml` — bewusst auf den Ausgangsstand zurücksetzen, löschen Sie sie vor dem Re-Lauf; dann wird sie neu geschrieben. Bei einer Datei der ersten Klasse ist das nicht nötig.

### Eine andere Kurs-Version verwenden

**Voraussetzung:** Sie möchten das Regelwerk von einem anderen als dem voreingestellten Kurs-Stand beziehen.

**Vorgehen**

```bash
COURSE_TAG=v3.5.2 ai-harness-init --lang go --name "Mein Projekt" <zielordner>
```

**Ergebnis:** Das Regelwerk wird vom angegebenen Kurs-Stand geholt. Ohne die Variable wird der im Werkzeug festgelegte, geprüfte Stand verwendet.

**Hinweise:** Voreingestellte Werte sind bewusst festgelegt (reproduzierbar). Ändern Sie sie nur, wenn Sie einen bestimmten Stand brauchen. Siehe [Konfiguration](#5-konfiguration).

### Die Go-Version des Grundgerüsts festlegen

**Voraussetzung:** Das erzeugte Go-Grundgerüst soll eine bestimmte Go-Version verwenden.

**Vorgehen**

```bash
SKEL_GO_VERSION=1.26.4 ai-harness-init --lang go --name "Mein Projekt" <zielordner>
```

**Ergebnis:** Das erzeugte Grundgerüst (`Dockerfile`, `go.mod`) verwendet die angegebene Go-Version. Ohne die Variable gilt die festgelegte Standard-Version.

### Was die Erfassung aufzeichnet

**Voraussetzung:** Ein aufgesetztes Repository, in dem Agenten mit Claude Code arbeiten, und die Programmdatei unter `.harness/state/bin/` (siehe [Betriebs-Operationen](#betriebs-operationen)). <!-- d-check:ignore (der Pfad entsteht erst im aufgesetzten Repository) -->

**Was geschieht:** `.claude/settings.json` bindet den Hook `.claude/hooks/span-emit.sh` an drei Ereignisse: nach jedem Werkzeug-Aufruf eines Agenten, nach einem fehlgeschlagenen und beim Start eines Subagenten. Je Ereignis schreibt er eine Zeile JSON — einen **Span** — unter `.harness/state/spans/`, getrennt nach Sitzung und Agent in eigene Dateien. Der Hook hält keinen Aufruf auf. Fehlt die Programmdatei, schreibt er nichts; ein frischer Klon erfasst darum nichts, bis `make traeger-fetch` oder ein erneutes Aufsetzen sie ablegt. <!-- d-check:ignore (die Pfade entstehen erst im aufgesetzten Repository) -->

**Was eine Zeile trägt:** Abschließend nennt es `harness/erfassung-feldliste.md` im aufgesetzten Repository, mit seinen Grenzen. Darunter: Zeitpunkt, Ereignis, Werkzeug und Status; Sitzung, Agent, Agenten-Typ und Rolle; die Slices unter `docs/plan/planning/in-progress/` und die Anforderungen und Architektur-Entscheidungen aus deren Bezug; Zweig und Commit. Von den Argumenten eines Aufrufs steht nie der Inhalt in der Zeile, sondern eine Ableitung — der Pfad einer Datei, ihre Größe, ein Fingerabdruck-Präfix, das aufgerufene Programm, die Zahl der Argumente. Token-Zähler trägt nur der Span eines Subagenten-Aufrufs im Vordergrund. <!-- d-check:ignore (die Pfade entstehen erst im aufgesetzten Repository) -->

**Die Rollen-Typen.** Unter `.claude/agents/` liegt je ein **Rollen-Typ** für die sechs Rollen des Prozesses: `planner`, `architect`, `implementer`, `reviewer`, `verifier`, `validator`. Läuft ein Subagent unter einem dieser Typen, trägt das Feld `agent_role` seiner Spans die Rolle; unter jedem anderen Typ steht dort `nicht bekannt: agent_type`. Kein Hook und kein Gate erzwingt, dass Rollen-Arbeit unter ihrem Rollen-Typ läuft. Ein erneutes Aufsetzen schreibt eine vorhandene Datei unter `.claude/agents/` nicht neu. <!-- d-check:ignore (die Pfade entstehen erst im aufgesetzten Repository) -->

**Auslesen und aufräumen:** `make span-report` zeigt die Token-Bilanz je Rolle, `make span-clean` entfernt den Bestand (siehe [Betriebs-Operationen](#betriebs-operationen)). Von selbst räumt nichts auf; ohne `make span-clean` wächst der Bestand unbegrenzt.

**Hinweise:** Einen eigenen Schalter zum Abschalten bringt das Aufsetzen nicht mit; `.claude/settings.json` gehört zu den Dateien, die jeder Lauf neu schreibt (siehe [Ein Repository erneut aufsetzen](#ein-repository-erneut-aufsetzen-idempotent)). Der Bestand ist von `git` ausgenommen, aber nicht verschlüsselt; seine Dateien sind nur für den Eigentümer lesbar, das Verzeichnis selbst bleibt für andere auflistbar. Die Pfade der gelesenen und geschriebenen Dateien stehen in ihm — wer ihn weitergibt, gibt sie mit.

### Betriebs-Operationen

**Voraussetzung:** Ein aufgesetztes Repository. Docker braucht keiner der fünf — `traeger-fetch` läuft docker-los am Host (Host-curl + HTTPS + Prüfsumme, Netz an diesem Aufruf); der Transport im gepinnten Bild ist der opt-in Weg (`traeger-fetch-image`). Von den vier übrigen rufen `archive-welle` und `span-report` den bereits abgelegten **Träger** (die `ai-harness-init`-Programmdatei im gitignorierten Zustands-Bereich `.harness/state/bin/`) direkt auf; `span-clean` braucht weder den Träger noch Docker, es räumt nur den lokalen Erfassungs-Bestand weg; `slice-mv` braucht weder den Träger noch Docker, es arbeitet mit `git` auf dem versionierten Baum.

Alle fünf sind **keine Gates**: `make gates` fährt keine von ihnen mit. `archive-welle` und `span-report` melden fehlenden Träger, statt rot zu färben (siehe [Ein bereits aufgesetztes Repository geklont](#das-aufgesetzte-repository-prüfen)); `traeger-fetch` legt ihn bei Bedarf erst ab; `span-clean` prüft den Träger gar nicht — sein Rezept löscht bedingungslos.

| Kommando | Tut was |
|---|---|
| `make traeger-fetch` | Holt den Träger aus dem gepinnten Release nach und legt ihn im Zustands-Bereich ab. Braucht **einmalig** Netzwerk für diesen Aufruf; danach nicht mehr. `archive-welle` und `span-report` setzen ihn voraus. |
| `make archive-welle WAVE=<wave-id>` | Archiviert die Zeitdokumente einer geschlossenen Welle (Slice-Dateien, Welle-Plan, Review-Reports) und committet den Vorgang im versionierten Baum. `WAVE=altbestand` archiviert die wellenlosen Slices samt ihren Review-Reports unter `done/altbestand/`; er ist die Untergrenze vor der ersten Wellen-Archivierung. `KENNUNG=<K>` nennt eine Kennung Ihres Repositorys, die beide Commits am Ende ihrer Nachricht tragen und die Ihr `commit-msg`-Träger annimmt; das Werkzeug prüft sie nicht. Für `WAVE=altbestand` ist sie **Pflicht** — ohne sie bricht das Programm mit Exit 2 ab, bevor es etwas bewegt, und eine Voreinstellung gibt es nicht —, für eine `<wave-id>` optional. Liegt eine Ergebnisnotiz in `done/`, nimmt ein Lauf nur die wellenlosen Slices, die vor einer Welle-Closure geschlossen wurden — gemessen an der Commit-Abstammung, nicht am Datum: `altbestand` die vor irgendeiner Closure, `WAVE=<wave-id>` die, deren früheste Closure diese Welle ist; später geschlossene bleiben flach liegen und stehen in der Vorprüfung unter *„bleibt liegen (nach der Grenze)"*. Liegt eine Ergebnisnotiz in `done/`, bricht der Lauf in einem flachen Klon (`git clone --depth 1`) mit der Sperre `flacher-klon` ab; ohne Ergebnisnotiz greift diese Sperre nicht, ein Pfad ohne Add-Commit mit `add-commit`. Fehlt dem Repository eine Stub-Vorlage, die ein Lauf liest, meldet die Vorprüfung das vor jedem Commit als Sperre `vorlage` und nennt die fehlenden Pfade — je Vorlage nach der Bedingung ihres Lesens: die Slice-Vorlage bei jedem eigenen Slice (der Welle-Plan allein liest sie nicht), die Welle-Vorlage erst mit Welle-Plan (der `altbestand`-Lauf hat keinen und liest sie nicht), die Report-Vorlage ab Baseline v7.2.0 bei einem bleibenden Link auf einen eingesammelten Report, die Umzugs-Vorlage erst mit einem Umzugs-Verweis. Ohne die Sperre bräche der Lauf erst nach dem ersten Commit am Schreibzugriff mit *„Vorlage fehlt"* ab. Fehlt der Träger, schreibt das Kommando nichts und sagt das. |
| `make span-report` | Zeigt eine Token-Bilanz je Rolle aus dem lokalen Erfassungs-Bestand — ein reiner, netzloser Bericht — und nennt je Fassung der Erfassungsregel, wie viele Zeilen sie trägt; eine Zeile ohne Fassungs-Angabe zählt als *Fassung nicht bekannt*. Fehlt der Träger, meldet das Kommando das als Aussage über den Leser, nicht über den Bestand. |
| `make span-clean` | Entfernt den lokalen Erfassungs-Bestand. Läuft nur auf **ausdrücklichen** Aufruf; kein Automatismus räumt ihn sonst auf. |
| `make slice-mv SLICE=slice-<Kennung> TO=<open\|next\|in-progress\|done>` | Wechselt den Lifecycle-Zustand eines Slice: verschiebt die Datei per `git mv`, committet den reinen Move als eigenen Commit und zieht danach die Verweise auf die Datei und in ihr nach — als zweiten Commit, falls einer anfällt. Verlangt einen sauberen Arbeitsbaum. `SLICE` ist der Dateiname mit oder ohne `.md`; der exakte Name gewinnt, auch wenn ein anderer Slice mit ihm beginnt. Nur ohne exakten Treffer gilt ein Präfix, und er endet an einer Bindestrich-Grenze (`slice-y` trifft `slice-y-z.md`, nicht `slice-yz.md`); zwei Treffer brechen ab, statt zu raten. |

Ab Regelwerk v7.2.0 erhält ein archivierter Review-Report am bisherigen Pfad einen Stub, wenn ein Markdown-Link aus einer verbleibenden versionierten Datei auf den Report zeigt. Das ZIP enthält jeden eingesammelten Volltext. Absatzanker des ursprünglichen Reports sind über den Stub nur erreichbar, soweit seine Form sie enthält. Die Vorschau zählt archivierte Reports und benötigte Stubs separat. Repositories mit Baselines vor v7.2.0 verwenden ihre vorhandene lokale Report-Stub-Vorlage. Falls die Vorlage fehlt, meldet die Vorschau die Vorlagensperre vor dem ersten Move.

**Ergebnis:** Ein frischer Klon hat den Träger nicht (er ist gitignoriert); `make traeger-fetch` legt ihn ab, danach funktionieren `archive-welle` und `span-report` ohne weiteres Netzwerk. `span-clean` funktioniert unabhängig davon, mit oder ohne Träger.

---

## 5. Konfiguration

### Aufruf-Optionen (Aufsetzen)

| Option | Pflicht | Bedeutung |
|---|---|---|
| `--lang <sprache>` | nein | Zielsprache des Grundgerüsts (Kurzform für „aufsetzen + `add-lang(<sprache>, .)`“). Ohne sie: dokument-only. Unterstützt: `go`, `cpp` (C++ per CMake + clang-tidy), `kotlin` (JVM per Gradle + detekt), `java` (JVM per Gradle + checkstyle), `python` (pytest, ruff, mypy) und `csharp` (.NET-SDK, `dotnet format`). |
| `--arch <arch>` | nein | Bauform des Grundgerüsts: `flat` (Standard), `hexagonal` (drei Schichten) oder `hexslice` (Schichten plus Use-Case-Schnitte); die beiden geschichteten bringen das Architektur-Gate mit. Wirkt nur zusammen mit `--lang`. Siehe [Ein geschichtetes Grundgerüst wählen](#ein-geschichtetes-grundgerüst-wählen---arch). |
| `--name <name>` | nein | Projektname; ersetzt den Platzhalter `<Projektname>` in den Vorlagen. |
| `-h`, `--help` | nein | Hilfe anzeigen und beenden. |

Ein `--force` gibt es **nicht** — der Re-Lauf ist idempotent (siehe [Ein Repository erneut aufsetzen](#ein-repository-erneut-aufsetzen-idempotent)).

### Subkommando `add-lang`

```bash
ai-harness-init add-lang <sprache> <pfad>
```

Fügt einem bereits aufgesetzten Repository ein Sprachmodul hinzu — **wiederholbar** (Mono-Repo), auch mit gemischten Sprachen. Beide Positions-Argumente sind Pflicht: `<sprache>`, `<pfad>` (Zielort im Repository; `.` = Wurzel). Optional folgt **nach** ihnen `--arch <arch>` (`flat`, `hexagonal` oder `hexslice`); die Bauform ist je Modul frei wählbar, ein Mono-Repo darf sie mischen. Siehe [Ein Sprachmodul hinzufügen](#ein-sprachmodul-hinzufügen-add-lang) und [Ein geschichtetes Grundgerüst wählen](#ein-geschichtetes-grundgerüst-wählen---arch).

### Umgebungsvariablen

Alle Umgebungsvariablen sind **optional**. Ohne sie gelten festgelegte, reproduzierbare Standardwerte — Sie brauchen sie nur, um bewusst abzuweichen.

| Variable | Bedeutung |
|---|---|
| `COURSE_TAG` | Kurs-Version für das Regelwerk und die Vorlagen. |
| `SKEL_GO_VERSION` | Go-Version des erzeugten Go-Grundgerüsts. |
| `SKEL_CPP_VERSION` | Ubuntu-Basis-Tag des erzeugten C++-Grundgerüsts (bestimmt Compiler/CMake/clang-tidy). Allgemein: `SKEL_<SPRACHE>_VERSION` setzt die Toolchain-Version je Sprache. |
| `SKEL_KOTLIN_VERSION` | Tag des `gradle`-Images des erzeugten Kotlin-Grundgerüsts (`<gradle-version>-jdk<NN>`; bestimmt Gradle und JDK der Prüf-Stufen; Standard `9.9.2-jdk21`). |
| `SKEL_JAVA_VERSION` | Tag des `gradle`-Images des erzeugten Java-Grundgerüsts (`<gradle-version>-jdk<NN>`; bestimmt Gradle und JDK der Prüf-Stufen; Standard `9.9.2-jdk21`); unabhängig von `SKEL_KOTLIN_VERSION`. |
| `SKEL_PYTHON_VERSION` | Tag des `python`-Images des erzeugten Python-Grundgerüsts (`<version>-slim`; bestimmt den Interpreter der Prüf-Stufen; Standard `3.14.8-slim`). |
| `SKEL_CSHARP_VERSION` | Tag des `dotnet-sdk`-Images des erzeugten C#-Grundgerüsts (`<major>.<minor>[.<patch>]`; bestimmt das SDK der Prüf-Stufen und das Ziel-Framework; Standard `10.0.402`). |
| `BASELINE_SHA256` | Erwartete Prüfsumme des heruntergeladenen Regelwerk-Pakets. |
| `DCHECK_IMAGE` | Abweichende Referenz für das Dokumentations-Prüf-Image. |
| `DCHECK_DIGEST` | Abweichende Prüfsumme (Digest) des Prüf-Images; sticht die Referenz. |
| `A_CHECK_IMAGE` | Abweichende Referenz für das Architektur-Prüf-Image (nur bei einer geschichteten Bauform genutzt). |
| `A_CHECK_DIGEST` | Abweichende Prüfsumme (Digest) des Architektur-Prüf-Images; sticht die Referenz. |
| `AI_HARNESS_INIT_BASELINE_URL_BASE` | Basis-URL des Baseline-Fetches, statt des gepinnten GitHub-Release-Pfads. Nur für Tests/Entwicklung gedacht. Ändert **nicht** die Prüfsumme: `BASELINE_SHA256` wird unbedingt geprüft, unabhängig von der Fetch-Quelle. |

Beispiel mit mehreren Variablen:

```bash
COURSE_TAG=v3.5.2 SKEL_GO_VERSION=1.26.4 ai-harness-init --lang go --name "Mein Projekt" <zielordner>
```

---

## 6. Was wird angelegt

Der Bootstrap läuft in **Phasen**: Ein **Aufsetzen ohne Sprache** legt die dokument-geführte Basis an; ein **Sprachmodul** kommt danach per `--lang <sprache>` (Kurzform beim Aufsetzen) oder jederzeit per `add-lang <sprache> <pfad>` dazu — wiederholbar zu einem Mono-Repo. Entsprechend zeigen wir beide Fälle.

### Phase 1 — Aufsetzen ohne Sprache (dokument-only)

`ai-harness-init --name "Mein Projekt" <zielordner>` (ohne `--lang`) legt die sprach-unabhängige Basis an. Der Baum nennt jede Datei und jedes Verzeichnis, das der Lauf anlegt; leere Prozess-Ordner hält eine `.gitkeep`-Datei, damit `git` sie behält.

**Eine Ausnahme ist zusammengefasst:** `.harness/baseline/` steht als **ein** Eintrag. Darunter liegt das mitgelieferte Regelwerk samt Vorlagen und Prüfsummen, ein Unterordner je Stand; seine Dateien zählt, im aufgesetzten Repository ausgeführt:

```bash
find .harness/baseline -type f | wc -l    # 59
```

**Drei Einträge hängen an der Erfassungsschicht** und sind im Baum mit *(Erfassung)* markiert: das Programm selbst unter `.harness/state/bin/`, der Hook, der bei Werkzeug-Aufrufen eines Agenten einen Span schreibt, und die Feldliste darüber. Das Aufsetzen legt sie gemeinsam an, wenn es die Programmdatei ablegen kann, und sonst keinen der drei; es meldet dann den Grund und endet trotzdem erfolgreich. Der Baum zeigt den Fall, in dem die Ablage gelingt. `.harness/state/` ist von `git` ausgenommen (`.harness/.gitignore`) und reist darum nicht mit einem Klon. Was die Erfassung aufzeichnet und wie Sie sie auslesen, steht unter [Was die Erfassung aufzeichnet](#was-die-erfassung-aufzeichnet).

<!-- baum: dokument-only -->
```text
mein-projekt/
├── AGENTS.md                          Regeln und Verweise für KI-Agenten (Vorlage, ausfüllen)
├── README.md                          Projekt-Überblick (Vorlage)
├── Makefile                           Einstiegspunkt: make gates, make help
├── repo.mk                            Ihre eigenen Targets (einmal angelegt, nie überschrieben)
├── .d-check.yml                       Konfiguration der Dokumentations-Prüfung
├── d-check.mk                         Prüf-Ziele der Dokumentations-Prüfung (make docs-check …)
├── spec/                              Anforderungen und Architektur (Vorlagen)
│   ├── lastenheft.md                  was das Projekt vertraglich liefert
│   ├── specification.md               technische Festlegungen
│   └── architecture.md                Komponenten und Abläufe
├── harness/                           Einstiegs- und Konventions-Dokumente
│   ├── README.md                      Einstieg: Rangfolge der Quellen, Gate-Index (Ihr Teil)
│   ├── conventions.md                 Abweichungen vom Regelwerk, Modus je Bereich
│   ├── conventions/                   ein Eintrag je Abweichung
│   │   └── .gitkeep
│   ├── erfassung-feldliste.md         welche Felder ein Span trägt (Erfassung)
│   ├── sensors/                       Prosa zu einem Prüf-Ziel, die nicht in eine Tabellenzelle passt
│   │   ├── .gitkeep
│   │   └── environment-check.md       Muster für Ihren Tool-/Versions-Check (ausfüllen)
│   └── mk/                            make-Bausteine, vom Makefile eingebunden — Prüfungen und Kommandos
│       ├── .gitattributes             Zeilenenden LF
│       ├── ai-harness-init.md         Gate-Index (Teil des Werkzeugs, jeder Lauf schreibt ihn neu)
│       ├── archivierung.mk            make archive-welle
│       ├── baseline.mk                make baseline-verify
│       ├── doc-gate.mk                make history-range-guard, doc-immutable, doc-commits
│       ├── e2e-abdeckung.mk           make e2e-abdeckung
│       ├── enforce.mk                 make record-gates
│       ├── environment.mk             make environment-check (erster Check der Kette)
│       ├── erfassung.mk               make span-report, span-clean
│       ├── hooks-install.mk           make hooks-install
│       ├── selbstpruefung.mk          make selbstpruefung
│       ├── slice-mv.mk                make slice-mv
│       └── traeger.mk                 make traeger-fetch
├── docs/
│   ├── plan/                          Planung
│   │   ├── adr/                       Architektur-Entscheidungen (anfangs leer)
│   │   │   └── .gitkeep
│   │   ├── carveouts/                 befristete Ausnahmen (anfangs leer)
│   │   │   └── .gitkeep
│   │   └── planning/
│   │       ├── README.md              wie Slices ihren Zustand wechseln
│   │       ├── archive-stub-umzug.template.md   Vorlage der Umzugs-Stubs bei bewegten Slices
│   │       ├── open/                  Slices, noch nicht eingeplant
│   │       │   └── .gitkeep
│   │       ├── next/                  Slices, eingeplant
│   │       │   └── .gitkeep
│   │       ├── in-progress/           Slices in Arbeit
│   │       │   └── roadmap.md         Roadmap
│   │       ├── done/                  abgeschlossene Slices
│   │       │   └── .gitkeep
│   │       └── observations/          Beobachtungs-Register
│   │           └── README.md
│   └── reviews/                       Review-Berichte (anfangs leer)
│       └── .gitkeep
├── tools/
│   └── harness/                       Hilfsskripte, von den Prüf-Bausteinen gerufen
│       ├── .gitattributes             Zeilenenden LF
│       ├── baseline-verify.sh         prüft das mitgelieferte Regelwerk gegen seine Prüfsummen
│       ├── commit-msg-traceability.sh prüft eine Commit-Message auf eine Kennung
│       ├── dcheck-fetch.sh            holt das d-check-Programm nach der Ablage (Netz an diesem Aufruf)
│       ├── e2e-abdeckung.sh           erzeugt die Abdeckungs-Sicht
│       ├── environment-check.sh       prüft die Werkzeuge der Umgebung gegen das Inventar
│       ├── environment-inventory.txt  das Inventar des Tool-/Versions-Checks
│       ├── extract-command.awk        zerlegt einen Befehl für den Command-Guard
│       ├── history-range-guard.sh     prüft eine Commit-Range vor einem history-lesenden Lauf
│       ├── record-gates.sh            schreibt den Nachweis eines grünen make gates
│       ├── selbstpruefung.sh          prüft die Schutz-Hooks selbst
│       ├── slice-mv.sh                bewegt einen Slice samt seinen Verweisen
│       ├── traeger-fetch.sh           holt das Programm aus dem gepinnten Release
│       └── working-tree-hash.sh       Hash über den Arbeitsbaum, für Nachweis und Stop-Hook
├── .githooks/
│   ├── .gitattributes                 Zeilenenden LF
│   └── commit-msg                     ruft die Kennungs-Prüfung (aktiv nach make hooks-install)
├── .claude/
│   ├── settings.json                  verdrahtet die Hooks
│   ├── hooks/
│   │   ├── .gitattributes             Zeilenenden LF
│   │   ├── pretooluse-command-guard.sh  blockt Host-Werkzeuge in Agenten-Befehlen
│   │   ├── stop-require-gates.sh      hält ein Turn-Ende ohne grünes make gates auf
│   │   └── span-emit.sh               schreibt einen Span je Werkzeug-Aufruf (Erfassung)
│   ├── rules/                         Kontext-Pointer, je Quelle aufgelöst
│   │   ├── AGENTS.md -> ../../AGENTS.md
│   │   ├── harness-README.md -> ../../harness/README.md
│   │   └── regelwerk-README.md -> ../../.harness/baseline/v7.2.0/regelwerk/README.md
│   ├── commands/                      Arbeitsabläufe für Agenten
│   │   ├── plan-welle.md
│   │   ├── implement-slice.md
│   │   └── close-welle.md
│   └── agents/                        je ein Agenten-Typ für die sechs Rollen
│       ├── planner.md
│       ├── architect.md
│       ├── implementer.md
│       ├── reviewer.md
│       ├── verifier.md
│       └── validator.md
└── .harness/
    ├── .gitattributes                 Zeilenenden LF
    ├── .gitignore                     nimmt state/ von git aus
    ├── baseline/                      Mitgeliefertes Regelwerk und Vorlagen (netzunabhängig, ein Eintrag)
    ├── skills/                        Urteilsgrundlage der Review-Rolle (Vorlagen)
    │   ├── reviewer.md
    │   └── closure-note-reviewer.md
    └── state/                         lokaler Zustand, nicht versioniert
        └── bin/
            └── ai-harness-init        das Programm selbst (Erfassung)
```

Schon hier läuft `make gates` **grün** — dokument-only (Dokumentations-Prüfung + Regelwerk-Integrität), **ohne** Code-Gate und **ohne** Sprach-Grundgerüst.

### Phase 2 — ein Sprachmodul hinzufügen

`--lang <sprache>` (beim Aufsetzen) oder `add-lang <sprache> <pfad>` (jederzeit danach) legt **zusätzlich** die Sprach-Dateien an, samt Prüf-Baustein unter `harness/mk/` <!-- d-check:ignore (der Pfad entsteht erst im aufgesetzten Repository) --> und einer Liste der Werkzeuge, die der Command-Guard für diese Sprache blockt. Alles aus Phase 1 bleibt; die Bäume nennen nur, was dazukommt, und die schon vorhandenen Verzeichnisse, unter denen es liegt. Für `--lang go`:

<!-- baum: go -->
```text
mein-projekt/
├── Dockerfile                         Bau und Prüfung in Docker (lint, build, test)
├── go.mod                             Go-Modul
├── .golangci.yml                      Lint-Konfiguration
├── cmd/
│   └── app/
│       └── main.go                    Einstiegspunkt
├── harness/
│   └── mk/
│       └── go.mk                      Code-Gates der Sprache
└── tools/
    └── harness/
        └── blocked/
            └── go                     vom Command-Guard geblockte Go-Werkzeuge
```

Für `--lang cpp`:

<!-- baum: cpp -->
```text
mein-projekt/
├── Dockerfile                         Bau und Prüfung in Docker (lint, build, test)
├── CMakeLists.txt                     Build-Beschreibung
├── .clang-tidy                        Lint-Konfiguration
├── src/
│   └── main.cpp                       Einstiegspunkt
├── tests/                             netzloser CTest
│   ├── CMakeLists.txt
│   └── test_main.cpp
├── harness/
│   └── mk/
│       └── cpp.mk                     Code-Gates der Sprache
└── tools/
    └── harness/
        └── blocked/
            └── cpp                    vom Command-Guard geblockte C++-Werkzeuge
```

Für `--lang kotlin`:

<!-- baum: kotlin -->
```text
mein-projekt/
├── Dockerfile                         Bau und Prüfung in Docker (lint, build, test)
├── settings.gradle.kts                Gradle-Einstellungen (ein Modul)
├── build.gradle.kts                   Build-Beschreibung (Kotlin/JVM, detekt)
├── detekt.yml                         Lint-Konfiguration
├── src/
│   ├── main/
│   │   └── kotlin/
│   │       └── app/
│   │           └── Main.kt            Einstiegspunkt
│   └── test/
│       └── kotlin/
│           └── app/
│               └── MainTest.kt
├── harness/
│   └── mk/
│       └── kotlin.mk                  Code-Gates der Sprache
└── tools/
    └── harness/
        └── blocked/
            └── kotlin                 vom Command-Guard geblockte JVM-Werkzeuge
```

Das Kotlin-Grundgerüst ist ein einzelnes JVM-Gradle-Modul ohne Gradle-Wrapper; die Prüf-Stufen (`lint`, `build`, `test`) laufen im `Dockerfile` auf dem `gradle`-Image, dessen Tag `SKEL_KOTLIN_VERSION` bestimmt.

Für `--lang java`:

<!-- baum: java -->
```text
mein-projekt/
├── Dockerfile                         Bau und Prüfung in Docker (lint, build, test)
├── settings.gradle.kts                Gradle-Einstellungen (ein Modul)
├── build.gradle.kts                   Build-Beschreibung (Java, checkstyle)
├── config/
│   └── checkstyle/
│       └── checkstyle.xml             Lint-Konfiguration
├── src/
│   ├── main/
│   │   └── java/
│   │       └── app/
│   │           └── Main.java          Einstiegspunkt
│   └── test/
│       └── java/
│           └── app/
│               └── MainTest.java
├── harness/
│   └── mk/
│       └── java.mk                    Code-Gates der Sprache
└── tools/
    └── harness/
        └── blocked/
            └── java                   vom Command-Guard geblockte JVM-Werkzeuge
```

Das Java-Grundgerüst ist wie das Kotlin-Grundgerüst ein einzelnes JVM-Gradle-Modul ohne Gradle-Wrapper; die Prüf-Stufen (`lint`, `build`, `test`) laufen im `Dockerfile` auf dem `gradle`-Image, dessen Tag `SKEL_JAVA_VERSION` bestimmt — unabhängig von `SKEL_KOTLIN_VERSION`.

Für `--lang python`:

<!-- baum: python -->
```text
mein-projekt/
├── Dockerfile                         Bau und Prüfung in Docker (lint, build, test)
├── pyproject.toml                     Werkzeug-Konfiguration (pytest, ruff, mypy)
├── requirements-dev.txt               die drei Entwicklungs-Werkzeuge, exakt gepinnt
├── src/
│   └── app/
│       ├── __init__.py
│       └── main.py                    Einstiegspunkt
├── tests/
│   └── test_main.py
├── harness/
│   └── mk/
│       └── python.mk                  Code-Gates der Sprache
└── tools/
    └── harness/
        └── blocked/
            └── python                 vom Command-Guard geblockte Python-Werkzeuge
```

Das Python-Grundgerüst trägt keinen `[project]`-Abschnitt und kein Build-Backend (`pyproject.toml` enthält nur Werkzeug-Konfiguration); die Prüf-Stufen (`lint`, `build`, `test`) laufen im `Dockerfile` auf dem `python`-Image, dessen Tag `SKEL_PYTHON_VERSION` bestimmt.

Für `--lang csharp`:

<!-- baum: csharp -->
```text
mein-projekt/
├── Dockerfile                         Bau und Prüfung in Docker (lint, build, test)
├── app.sln                            Lösungsdatei
├── Directory.Build.props              gemeinsame Projekt-Eigenschaften (Ziel-Framework)
├── .editorconfig                      Lint-Konfiguration
├── src/
│   └── App/
│       ├── App.csproj
│       └── Program.cs                 Einstiegspunkt
├── tests/
│   └── App.Tests/
│       ├── App.Tests.csproj
│       └── ProgramTests.cs
├── harness/
│   └── mk/
│       └── csharp.mk                  Code-Gates der Sprache
└── tools/
    └── harness/
        └── blocked/
            └── csharp                 vom Command-Guard geblockte .NET-Werkzeuge
```

Das C#-Grundgerüst liegt in einer Lösung mit einem Projekt und einem Testprojekt; die Prüf-Stufen (`lint`, `build`, `test`) laufen im `Dockerfile` auf dem `dotnet-sdk`-Image, dessen Tag `SKEL_CSHARP_VERSION` bestimmt; aus Haupt- und Nebenversion dieses Tags leitet das Werkzeug das Ziel-Framework in `Directory.Build.props` ab.

Am Wurzelverzeichnis (`--lang go` bzw. `add-lang go .`) liegen sie neben den Basis-Dateien; in einem **Mono-Repo** (mehrere `add-lang`-Läufe mit verschiedenen `<pfad>`) je Modul ein solcher Satz unter seinem `<pfad>`, auch mit gemischten Sprachen. Erst mit einem Sprachmodul fährt `make gates` **zusätzlich** die Code-Gates (`lint`, `build`, `test`) — beim Go-Modul mit den Host-Werkzeugen (`go test`, `golangci-lint run`, `go build`); die Docker-Stage-Wege stehen daneben als `test-image`/`lint-image`/`build-image` (opt-in).

Mit einer geschichteten Bauform sieht der Code-Teil anders aus (die Bau-Dateien bleiben gleich): statt eines einzelnen Einstiegspunkts entstehen Schichten — bei `hexslice` `internal/hexagon/{domain,application}` und `internal/adapters/{driving,driven}`, bei `hexagonal` `internal/hexagon/{core,port}` und `internal/adapter/{driven,driving}` —, dazu `cmd/<binary>/main.go` (bei `kotlin`: Pakete unter `src/main/kotlin/app/` — `hexagon/{domain,application}` und `adapters/{driving,driven}` —, der Composition Root `Main.kt` und der Test `src/test/kotlin/app/GreetTest.kt`; bei `java` dieselbe Form unter `src/main/java/app/` mit `Main.java` und dem Test `src/test/java/app/GreetTest.java`; bei `python` Verzeichnisse unter `src/app/` — `hexagon/{domain,application}` und `adapters/{driving,driven}`, jedes mit einer `__init__.py` —, der Composition Root `src/app/main.py` und der Test `tests/test_greet.py`; bei `csharp` PascalCase-Verzeichnisse unter `src/App/` — `Hexagon/{Domain,Application}` und `Adapters/{Driving,Driven}`, die Richtungs-Ordner der Ports klein, `Ports/inbound` und `Ports/outbound` —, der Composition Root `src/App/Program.cs` und der Test `tests/App.Tests/GreetTests.cs`; der Namensraum einer C#-Datei ist ihr Verzeichnispfad ab `App`) und **plus** das Architektur-Gate `<pfad>/.a-check.yml` und `a-check.mk`. Bei `flat` (dem Standard) entsteht keines von beidem. Siehe [Ein geschichtetes Grundgerüst wählen](#ein-geschichtetes-grundgerüst-wählen---arch).

### Review-Skills und der Verweis-Abschnitt der README

**Die Review-Skills unter `.harness/skills/`.** Zwei Dateien, `reviewer.md` und `closure-note-reviewer.md`, halten die Urteilsgrundlage der Review-Rolle fest: was ein Reviewer — Mensch oder Agent — vor dem Diff liest, welche Befunde in Ihrem Repository als HIGH, MEDIUM oder LOW zählen und in welcher Form er berichtet. `reviewer.md` gilt für das Review eines Pull Requests — sein Eingang ist der Diff, dazu Lastenheft, die genannten Architektur-Entscheidungen und die festen Regeln aus `AGENTS.md` —, `closure-note-reviewer.md` eng für die Abschluss-Notiz eines Slices: trägt sie Inhalt oder nur eine Floskel? Unter den Rollen des Prozesses ist Review die einzige, die eine solche Datei bekommt — ohne festgehaltene Grundlage fiele dieselbe Prüfung von Lauf zu Lauf anders aus. `/implement-slice` übergibt an `reviewer.md`. Beide kommen als Vorlage mit Platzhaltern wie `<Repo-Name>`, die Sie für Ihr Repository füllen; `--name` füllt sie nicht.

**Der Abschnitt „Was macht es vertrauenswürdig?" der `README.md`.** Die angelegte `README.md` ist eine Vorlage, deren Abschnitte Sie ausfüllen. Dieser eine kommt schon gefüllt: er verweist **vorwärts** auf die kanonischen Quellen Ihres neuen Repositorys — `AGENTS.md` (die festen Regeln für Agenten), `harness/README.md` (Rangfolge der Quellen, Gates) und `spec/lastenheft.md` (die Anforderungen) — und nennt, wo Entscheidungen und Planung liegen. Die Verweise sind Links auf Dateien, die derselbe Lauf anlegt; darum bleibt `make docs-check` im frisch aufgesetzten Repository grün. Zeigte einer auf eine fehlende Datei, meldete die Dokumentations-Prüfung ihn als Befund. Nur die Zeile **Gates:** füllen Sie selbst — mit den Prüfungen, die in Ihrem Repository tatsächlich laufen.

Die Dateien mit der Endung `.template.md` unter `.harness/baseline/` sind **Vorlagen**: Sie kopieren sie bei Bedarf und füllen sie aus (z. B. für eine neue Architektur-Entscheidung). Die Prozess-Regeln erklären, wann welche Vorlage zum Einsatz kommt.

### Zeilenenden und Kennungs-Form der Prüf-Konfiguration

**Zeilenenden.** Das Aufsetzen legt in fünf Verzeichnissen je eine `.gitattributes` mit der einen Zeile `* text=auto eol=lf` an — dort, wo ein Programm die Dateien ausführt oder prüft (Shell-Skripte, `make`-Bausteine, Hooks; dazu die Prüfsummen des Regelwerks, die `make baseline-verify` hält) und ein CR am Zeilenende sie bricht. Die Zeile legt LF fest, unabhängig von `core.autocrlf` und von einer `.gitattributes` in der Wurzel Ihres Repositorys; ein Klon mit `core.autocrlf=true` trägt in diesen Verzeichnissen kein CR, solange die Dateien mit LF im Repository liegen — so legt das Werkzeug sie an. Die Wurzel bekommt keine `.gitattributes`. Dort liegen neben Ihren eigenen Dateien zwei Werkzeug-Dateien, `Makefile` und `d-check.mk`, und `repo.mk`, die das Werkzeug einmal anlegt und die danach Ihrem Repository gehört: `Makefile` und `d-check.mk` schreibt jeder Lauf mit LF neu, `repo.mk` legt er mit LF an, und wie sie danach im Repository liegt, bestimmt Ihre Bearbeitung; ein Klon mit `core.autocrlf=true` schreibt alle drei nach Ihrer eigenen Einstellung mit CRLF, und ob ein `make` unter Windows daran scheitert, ist nicht gemessen. Die fünf Dateien des Werkzeugs zählt, im aufgesetzten Repository ausgeführt: <!-- d-check:ignore (der Pfad entsteht erst im aufgesetzten Repository) -->

```bash
find . -name .gitattributes -not -path './.harness/baseline/*' | wc -l    # 5
```

Das Kommando zählt **jede** `.gitattributes` außerhalb von `.harness/baseline/`. Trägt Ihr Repository weitere — etwa eine eigene in der Wurzel —, ist die Zahl größer (mit einer in der Wurzel: 6); die fünf des Werkzeugs sind die in den fünf Verzeichnissen der folgenden Tabelle.

Bei einem erneuten Aufsetzen unterscheiden sich die fünf in einem Punkt:

| Verzeichnis | Beim erneuten Aufsetzen |
|---|---|
| `.harness/`, `tools/harness/` | wird jedes Mal neu geschrieben — eine von Hand geänderte Datei ist danach wieder die mitgelieferte |
| `harness/mk/`, `.claude/hooks/`, `.githooks/` | eine vorhandene Datei bleibt unberührt; der Lauf nennt Datei und Folge, hier für `harness/mk/` (für die beiden anderen steht ihr Verzeichnis an dieser Stelle) <!-- d-check:ignore (die Pfade entstehen erst im aufgesetzten Repository) --> |

```text
ai-harness-init: harness/mk/.gitattributes liegt bereits — die Datei bleibt unberuehrt (skip-if-present). Traegt sie die Zeile `* text=auto eol=lf` nicht, tragen die Dateien in harness/mk/ im Klon mit core.autocrlf=true CRLF.
```

Die Meldung für `.githooks/commit-msg` lautet anders: sie nennt die mitgelieferte Prüfung `tools/harness/commit-msg-traceability.sh`, die daneben bereitliegt.

**Kennungs-Form der `.d-check.yml`.** Die mitgelieferte Prüf-Konfiguration der Dokumentation — die `.d-check.yml`, die `make docs-check` liest — kennt Slices und Welle-Pläne als **Namen** (`slice-<name>`, `welle-<name>`), nicht als Nummern. Im Block `matrix` stehen dafür die Klassen `slice` und `welle` (eine Klasse ist eine Gruppe von Dateien, für die eine gemeinsame Regel gilt) mit den Präfix-Token `slice-` und `welle-` (das Wort, an dem die Prüfung eine Erwähnung erkennt). Die Regel `spec-straten → welle` verbietet den drei Dokumenten unter `spec/` (den „Spec-Straten"), eine Welle-Datei zu verlinken — ebenso wie eine Architektur-Entscheidung, einen Slice, den Adaptions-Block (`harness/conventions.md` samt `harness/conventions/`) oder etwas außerhalb der Spec. Das Kennungs-Muster der Architektur-Entscheidungen im Block `ids` nimmt ein **optionales Bereichs-Kürzel** (`ADR-<Nummer>` ebenso wie `ADR-<Bereich>-<Nummer>`, etwa `ADR-IDX-0004`; die Nummer vierstellig) und verlangt für beide einen Link; die Klasse `adr` deckt neben `docs/plan/adr/[0-9]*.md` auch `docs/plan/adr/[A-Z]*-[0-9]*.md`. Ein frisch aufgesetztes Repository meldet mit `make docs-check` `0 Befund(e)`; eine Kennung mit Bereichs-Kürzel ohne Link im Fließtext färbt es rot (Meldung `id-unlinked`: Kennung ohne Link), ebenso ein Link aus `spec/architecture.md` auf eine Datei `welle-<name>.md` (Meldung `matrix-forbidden`: Verweis nicht erlaubt). Diese Form trägt die Datei, die der Lauf an einem freien Pfad schreibt; eine vorhandene `.d-check.yml` ändert ein erneutes Aufsetzen nicht (siehe [Ein Repository erneut aufsetzen](#ein-repository-erneut-aufsetzen-idempotent)).

Die `.d-check.yml` gehört Ihnen, sobald sie da ist: eine vorhandene Datei bleibt beim erneuten Aufsetzen **unberührt, ohne Meldung**. Fehlt einer vorhandenen Datei die oben beschriebene Form, tragen Sie diese vier Positionen von Hand nach: im Block `matrix` unter `classes:` das Präfix-Token `slice-` an der Klasse `slice` und `welle-` an der Klasse `welle` sowie den Glob `docs/plan/adr/[A-Z]*-[0-9]*.md` in der Klasse `adr`; im Block `matrix` unter `rules:` die Regel `{from: spec-straten, to: welle, allow: false}`; im Block `ids` unter `patterns:` das Muster `ADR-([A-Z]+-)?\d{4}`. Dazu kommen das Modul `structure` in der Liste `modules:` und der Block `structure:` am Ende der Datei (nächster Absatz), das Modul `targets` mit seinem Block `targets:` (übernächster Absatz) sowie das Modul `planning` mit seinem Block `planning:` und der Marker-Zeile in der Roadmap (Absatz zum Ruhe-Marker) und das Modul `codepaths` mit seinem Block `codepaths:` (Absatz zu Pfaden in Inline-Code).

**Ein Repository, das mit einem älteren Programm aufgesetzt wurde.** Ein Re-Lauf ändert die vorhandene `.d-check.yml` nicht. Ihre Kommentare tragen in einem Ziel, das mit `v0.6.0` oder früher aufgesetzt wurde, noch `DC-FA-TGT-001` (die Kennung einer Anforderung des Prüfwerkzeugs, die in Ihrem Repository nicht auflöst) und den Pin `v0.84.0` an den Stellen, an denen die neue Fassung `v0.94.0` nennt; ein Ziel bis `v0.5.0` trägt im ersten Kommentar der Datei zusätzlich die Kennung einer Qualitätsanforderung dieses Werkzeugs. Das sind Kommentare, keine Prüf-Einstellungen: kein Modul liest sie, und `make docs-check` bleibt ihretwegen grün. Bereinigen Sie die Stellen von Hand, wenn Sie sie nicht stehen lassen wollen; die neue Fassung liegt in einem frisch aufgesetzten Ziel zum Vergleich. Der Kommentar-Block `reviews` (Absatz unten) ist die eine Stelle, an der die alte Fassung etwas anderes sagt als die neue.

**Zellenlänge der Prüf-Ziel-Tabellen.** Die mitgelieferte `.d-check.yml` führt das Modul `structure` mit einer Regel auf `harness/README.md`: Unter der Überschrift `## Sensors (Feedback-Gates)` tragen die Zellen der Spalten `Vertrag` und `Tut was` höchstens 200 Zeichen; die Spalte `Bindung` hat keine Grenze. Prosa, die länger ist, gehört in eine eigene Datei `harness/sensors/<target>.md` <!-- d-check:ignore (Platzhalter-Pfad) -->, die Zelle verweist dann darauf. Den Ordner `harness/sensors/` legt das Aufsetzen an (mit einer `.gitkeep`-Datei). Eine längere Zelle färbt `make docs-check` rot.

**Jedes Target hat eine Zeile im Gate-Index.** Die mitgelieferte `.d-check.yml` führt das Modul `targets`: Jedes Target der `Makefile`, der Bausteine unter `harness/mk/` und jeder `.mk`-Datei im Wurzelverzeichnis (`d-check.mk`, `repo.mk`, bei einer geschichteten Bauform `a-check.mk`) braucht eine Tabellenzeile `make <target>`, und jede solche Zeile ein Target. Der Index hat zwei Teile: `harness/README.md` gehört Ihnen und führt Ihre Targets; `harness/mk/ai-harness-init.md` gehört dem Werkzeug, führt die Targets seiner eigenen Dateien und wird bei jedem Lauf — Aufsetzen und `add-lang` — neu geschrieben, eine Änderung von Hand geht dabei verloren. Ein Target, das `harness/README.md` beim Lauf schon als Zeile führt, steht dort nicht. Eine Zeile unter den Tabellen von `## Sensors (Feedback-Gates)` in `harness/README.md` verlinkt den Werkzeug-Teil. <!-- d-check:ignore (die Pfade entstehen erst im aufgesetzten Repository) --> Ein frisch aufgesetztes Repository mit `--lang go` meldet mit `make docs-check` `0 Befund(e)`. Ein Target in `repo.mk` ohne Zeile färbt es rot (Meldung `gate-undocumented`: Regel ohne Deklaration in einer der beiden Dateien), ebenso eine Zeile ohne Target (Meldung `gate-phantom`). Ein Target, das in beiden Teilen eine Zeile hat, färbt es ebenfalls rot (Meldung `gate-declared-twice`): Die mitgelieferte Fassung setzt dafür `authority-disjoint: true` im Block `targets:`. Geprüft wird das nur, wenn `targets` in `modules:` steht, `authority` beide Teile als Liste nennt und `authority-disjoint: true` gesetzt ist; sonst bleibt eine Doppelung still. Grenzen: Eine Doppelung sieht die Prüfung erst, wenn sie im Repository steht — tragen Sie ein Target des Werkzeugs selbst in `harness/README.md` ein, steht es bis zum nächsten Lauf doppelt da. Eine `.mk`-Datei im Wurzelverzeichnis, die keine `Makefile` einbindet, liest die Prüfung trotzdem. Eine `.mk`-Datei in einem Unterverzeichnis außer `harness/mk/` liest sie nicht, auch wenn `repo.mk` sie per `include` einbindet: ihre Targets laufen mit `make`, die Prüfung meldet zu ihnen nichts — weitere eigene Make-Dateien gehören darum ins Wurzelverzeichnis. Eine vorhandene `.d-check.yml` bekommt das Modul nicht von selbst: nachtragen heißt `targets` in `modules:` und den Block `targets:` aus der mitgelieferten Fassung übernehmen (samt `authority-disjoint: true`); den Werkzeug-Teil legt der nächste Lauf an, die Zeile in einer vorhandenen `harness/README.md` darauf nicht.

**Der Ruhe-Marker der Roadmap.** Die mitgelieferte `.d-check.yml` führt das Modul `planning`: In der Roadmap `docs/plan/planning/in-progress/roadmap.md` steht unter der Überschrift `## Offene Wellen` die Zeile `Nichts in Arbeit.` genau dann, wenn unter `docs/plan/planning/in-progress/` kein Slice (`slice-*.md`) liegt. Das Aufsetzen schreibt die Zeile in die Roadmap, weil ein frisches Repository dort keinen Slice hat; es meldet mit `make docs-check` `0 Befund(e)`. Ein Slice in `in-progress/` neben stehender Zeile färbt es rot, ebenso eine fehlende Zeile bei leerem `in-progress/` (Meldung `planning-drift` in beiden Fällen). Bewegen Sie einen Slice nach `in-progress/` oder wieder heraus, nehmen Sie die Zeile darum von Hand heraus bzw. setzen sie wieder — `make slice-mv` ändert die Roadmap nicht. Die übrigen Prüfungen desselben Moduls (Struktur der Closure-Notizen, Wellen-Register) sind nicht eingeschaltet. Eine vorhandene `.d-check.yml` bekommt das Modul nicht von selbst: nachtragen heißt `planning` in `modules:` und den Block `planning:` aus der mitgelieferten Fassung übernehmen, dazu die Zeile in der Roadmap, solange kein Slice in `in-progress/` liegt.

**Pfade in Inline-Code müssen existieren.** Die mitgelieferte `.d-check.yml` führt das Modul `codepaths` mit den Wurzeln `spec`, `docs` und `harness`: Ein Pfad zwischen Backticks, der mit einer dieser Wurzeln beginnt, muss im Repository liegen. Ein frisch aufgesetztes Repository meldet mit `make docs-check` `0 Befund(e)`, mit und ohne `--lang`. Ein solcher Pfad auf eine Datei, die es nicht gibt, färbt es rot (Meldung `codepath-missing`: Ziel des Inline-Code-Pfads existiert nicht). Ein Pfad mit vorangestelltem `./` oder `../` wird vom Ort der Datei aus aufgelöst und ebenso geprüft; verlässt das Ziel dabei das Repository, lautet die Meldung `repo-escape`. Ausgenommen sind die Review-Reports unter `docs/reviews/`: ein Pfad darin nennt den Stand seines Laufs und wird nicht geprüft. Still bleiben auch ein Pfad, der mit keiner der drei Wurzeln beginnt (etwa `src/…` oder `/docs/…`), ein Glob unter einer Wurzel (etwa `docs/**/…`) und ein Pfad in einem umzäunten Code-Block. Eine Datei, die erst entstehen soll, nennen Sie mit dem HTML-Kommentar `d-check:ignore` samt Grund in Klammern in derselben Zeile; die Zeile bleibt dann still. Eine vorhandene `.d-check.yml` bekommt das Modul nicht von selbst: nachtragen heißt `codepaths` in `modules:` und den Block `codepaths:` aus der mitgelieferten Fassung übernehmen.

**Die Review-Report-Deckung ist nicht eingeschaltet.** Die mitgelieferte `.d-check.yml` führt das Modul `reviews` nur als auskommentierten Block samt der Bedingung, unter der es eingeschaltet wird. Eingeschaltet hielte es die Review-Zusagen der Slice-Pläne unter `docs/plan/planning/done/` gegen die Reports unter `docs/reviews/`. Im Block stehen fünf Schlüssel hinter `done-dir` und `reviews-dir`: `match: name` (der Report wird über den Basisnamen des Slice-Plans zugeordnet, auch bei einer Kennung in Namens-Form), `require-promises`, `recursive`, `skip-pattern` und `skip-allows-empty` (die Stubs archivierter Slices unter `done/<wave-id>/` fallen an ihrer Marker-Zeile wieder heraus). In der mitgelieferten Fassung der Prüfung (Pin `v0.94.0`) erkennt es sowohl die Review-Zeile der Slice-Vorlage als auch die Wortfolge „unabhängiger Review“ als Zusage; es färbt aber ein frisch aufgesetztes Repository rot, solange unter `docs/plan/planning/done/` kein Slice-Plan liegt. Den Block ohne `#` zu übernehmen, ohne `reviews` in `modules:` aufzunehmen, schaltet nichts ein: `make docs-check` bleibt grün und prüft keinen Report.

**Neue Targets des Werkzeugs nennt der Lauf.** Vor dem Neuschreiben liest jeder Lauf — Aufsetzen und `add-lang` — den liegenden `harness/mk/ai-harness-init.md` und nennt danach auf der Standardausgabe je Target, das die neue Fassung zusätzlich führt, eine Zeile `ai-harness-init: neues Target: make <target> (kein Gate) — Zeile in harness/mk/ai-harness-init.md.`; ein Target, das neu in der Gate-Tabelle steht — auch eines, das vorher mit `kein Gate` geführt war —, hervorgehoben als `ai-harness-init: >>> NEUES GATE: make <target> — neu in der Gate-Tabelle von harness/mk/ai-harness-init.md.`. Die Gates stehen zuerst; darauf folgt eine Zeile mit der Zahl der neuen Zeilen und dem Hinweis, dass das Doku-Gate sie nicht meldet. Das tut es auch nicht: ein solches Target steht mit seiner Zeile im Teil des Werkzeugs und ist damit deklariert, `make docs-check` bleibt grün — sichtbar ist es in dieser Meldung und im Diff von `harness/mk/ai-harness-init.md`. Lag die Datei vor dem Lauf nicht vor, nennt der Lauf keine einzelnen Targets, sondern eine Zeile mit der Zahl der Targets und der Zeilen der Gate-Tabelle. Bringt der Lauf kein neues Target, nennt er keines. Grenzen: Ob ein Target in der Gate-Tabelle steht, entscheidet der Index — ein Target, das eine der gelesenen Make-Dateien an `GATE_CHECKS` hängt, und `gates` selbst —, nicht ein Lauf von `make gates`. Ein entfallenes Target nennt der Lauf nicht; führt `harness/README.md` noch eine Zeile dazu, meldet das Doku-Gate sie als `gate-phantom`. Ein umbenanntes Target erscheint als neu. Die Targets einer eigenen Datei unter `harness/mk/` nennt der Lauf ebenso, weil er sie in den Werkzeug-Teil aufnimmt. <!-- d-check:ignore (die Pfade entstehen erst im aufgesetzten Repository) -->

**Kennungen in Commit-Messages.** Die mitgelieferte Prüfung `tools/harness/commit-msg-traceability.sh`, die der Hook `.githooks/commit-msg` nach `make hooks-install` aufruft, nimmt neben `ADR-`, `LH-`, `MR-` und einer Slice-Nummer auch einen **benannten** Slice als Kennung an: `slice-<name>` in Kleinbuchstaben, Ziffern und Bindestrichen, als eigenes Wort — links davon steht der Zeilenanfang oder ein Zeichen, das weder Buchstabe, Ziffer, `_` noch `-` ist. Die Commits von `make slice-mv` nennen den Dateinamen des Slice und tragen damit eine solche Kennung.

---

## 7. Fehlerbehebung

Alle Fehler von `ai-harness-init` beginnen auf der Fehlerausgabe mit `Fehler:` und liefern einen von Null verschiedenen Exit-Code (siehe [Anhang](#10-anhang)).

### Fehler: `unbekannte Sprache "…"; verfuegbar: cpp, csharp, go, java, kotlin, python`

**Ursache:** Sie haben eine Sprache angegeben, für die es kein Grundgerüst gibt. Die Liste oben ist die Meldung des Programms ab `v0.10.0`; ein älteres Programm nennt weniger Sprachen (`v0.9.0` nennt `cpp, go, kotlin`).

**Lösung:** Verwenden Sie eine der aufgelisteten Sprachen, etwa `cpp`:

```bash
ai-harness-init --lang cpp <zielordner>
```

### Fehler: `kein Aggregator (Makefile) — zuerst ai-harness-init (Init) im Repo laufen lassen`

**Ursache:** Sie haben `add-lang` in einem Verzeichnis aufgerufen, das noch **nicht** aufgesetzt ist (es fehlt die `Makefile`, die das Sprachmodul einbindet).

**Lösung:** Setzen Sie das Repository zuerst auf (mit oder ohne Sprache), dann `add-lang`:

```bash
ai-harness-init --name "Mein Projekt" <zielordner>
ai-harness-init add-lang go apps/api
```

### Fehler: `<pfad> muss innerhalb des Repos liegen (kein absoluter Pfad, kein ..)`

**Ursache:** Sie haben `add-lang` einen Pfad gegeben, der aus dem Repository hinausführt (absolut oder mit `..`).

**Lösung:** Verwenden Sie einen Pfad **innerhalb** des Repositorys, z. B. `.`, `apps/api`.

### Der Lauf hängt oder bricht mit einem Docker-Fehler ab

**Ursache:** Docker läuft nicht oder ist nicht erreichbar. `ai-harness-init` ruft Docker auf, um die Prüf-Konfiguration zu erzeugen — mit gesetztem `DCHECK_CARRIER` fährt der Lauf stattdessen dieses Programm am Host.

**Lösung:** Starten Sie Docker und prüfen Sie mit `docker ps`, dass es bedienbar ist — oder setzen Sie `DCHECK_CARRIER` auf eine ausführbare d-check-Programmdatei. Wiederholen Sie den Aufruf. **Grenze:** das Programm muss vor dem Lauf da sein — *auf dem Carrier-Weg* ist es eine Umgebungsaufgabe, die der Bootstrap nicht selbst auslöst; erst *im Ziel* legt `make dcheck-fetch` die Ablage selbst an (Netz an diesem Aufruf). Der Default-Weg ohne `DCHECK_CARRIER` bleibt Docker-getrieben.

### Der Lauf bricht mit einem Netzwerk- oder Download-Fehler ab

**Ursache:** Der **erste** Lauf lädt das Regelwerk aus dem Netz. Ohne Verbindung schlägt er fehl.

**Lösung:** Stellen Sie eine Internet-Verbindung sicher und wiederholen Sie den Aufruf. Nach einem erfolgreichen ersten Lauf ist das Repository netzunabhängig.

### `make gates` schlägt im aufgesetzten Repository fehl

**Ursache:** Zwei Klassen: Ein Werkzeug aus dem Inventar fehlt oder weicht vom Soll ab (`environment-check` meldet es als Umgebungs-Befund, als erster Check der Kette) — oder das d-check-Programm liegt nicht an seiner Ablage (`docs-check-host` bricht mit einer Diagnose ab). Ein frisch aufgesetztes Repository ist andernfalls grün.

**Lösung:** Stellen Sie das genannte Werkzeug bereit, bzw. holen Sie das d-check-Programm einmalig mit `make dcheck-fetch` (Netz an diesem Aufruf) und führen Sie `make gates` erneut aus. Bleibt der Fehler bestehen, prüfen Sie, ob Sie erzeugte Dateien verändert haben.

---

## 8. Häufige Fragen (FAQ)

**Welche Sprachen werden unterstützt?**
`go`, `cpp` (C++), `kotlin`, `java`, `python` und `csharp`. Die Liste zeigt auch die Fehlermeldung zu einer unbekannten Sprache. Ab `v0.10.0` liefert der Download alle sechs; `v0.9.0` kennt nur `go`, `cpp` und `kotlin`.

**Muss ich Go installieren?**
Für das fertige Programm von den Releases: Nein. Wer aus dem Quellcode baut, baut am Host (`make build`, Go-Toolchain nötig) oder im gepinnten Bild (opt-in). Die Prüfungen im aufgesetzten Go-Repository tragen die Host-Werkzeuge (Go-Toolchain, golangci-lint — `environment-check` prüft sie); die gepinnten Bild-Wege stehen daneben als opt-in.

**Braucht das Werkzeug dauerhaft Internet?**
Nein, nur **einmalig** beim ersten Aufsetzen (Regelwerk-Download). Danach arbeitet Ihr Repository netzunabhängig.

**Kann ich denselben Ordner mehrfach aufsetzen?**
Ja — der Aufruf ist **idempotent** (Exit-Code 0). Ein zweiter Lauf schreibt die kanonischen Teile der Infrastruktur neu und lässt alles unangetastet, was Sie anpassen dürfen oder gefüllt haben — die Prüf-Konfiguration `.d-check.yml` eingeschlossen. Genau so **reparieren** Sie ein Repository. Auf einen neueren Kurs-Stand hebt Sie der Re-Lauf **nicht** — die Kurs-Version steckt im Programm; dafür brauchen Sie ein neueres Programm oder [eine andere Kurs-Version](#eine-andere-kurs-version-verwenden).

**Wie füge ich eine zweite Sprache oder ein weiteres Modul hinzu?**
Mit `ai-harness-init add-lang <sprache> <pfad>`. Der Befehl ist wiederholbar; mehrere Aufrufe mit verschiedenen Pfaden ergeben ein Mono-Repo. Siehe [Ein Sprachmodul hinzufügen](#ein-sprachmodul-hinzufügen-add-lang).

**Gibt es ein fertiges Download-Binary?**
Ja — für sechs Plattformen (Linux, macOS, Windows × Intel/AMD und ARM). Das ist der empfohlene Weg, siehe [Installation](#2-installation-und-zugriff). Den Bau aus dem Quellcode brauchen Sie nur für einen Stand ohne Versions-Kennzeichnung.

**Verändert `ai-harness-init` meine bestehenden Dateien?**
Ihre gefüllten Dateien (Dokumente, `README.md`, Ihr Quellcode) **nicht** — vorhandene Dateien dieser Art werden nie überschrieben; ebenso bleiben die anpassbaren mitgelieferten Dateien wie die Prüf-Konfiguration `.d-check.yml` unberührt, solange sie vorhanden sind. **Das gilt nicht für eine `Makefile` im Wurzelverzeichnis:** sie wird ersetzt, auch beim ersten Lauf in einem bestehenden Projekt und ohne Meldung; eigene Targets darin gehen verloren. Eigene Targets gehören in `repo.mk`: der Lauf legt sie an, wenn sie fehlt, und überschreibt eine vorhandene nie. <!-- d-check:ignore (der Pfad entsteht erst im aufgesetzten Repository) --> Die **kanonischen** Teile (Regelwerk, `Makefile` mit Bausteinen, Hook-Skripte unter `.claude/hooks/`) werden bei jedem Lauf neu auf den Soll-Stand geschrieben; hatten Sie dort eine Datei von Hand geändert, wird die Änderung beim Re-Lauf überschrieben. Welche Datei in welche Klasse fällt, steht unter [Ein Repository erneut aufsetzen](#ein-repository-erneut-aufsetzen-idempotent).

---

## 9. Glossar

| Begriff | Bedeutung |
|---|---|
| **Harness** | Das Prozess-Gerüst aus Regeln, Vorlagen und Prüfungen, das `ai-harness-init` in Ihr Repository einsetzt. |
| **Gate** | Eine automatische Prüfung, die grün (bestanden) oder rot (fehlgeschlagen) ist. `make gates` fährt alle Gates. |
| **Bootstrap** | Das Aufsetzen eines Repositorys mit dem Harness — das, was `ai-harness-init` tut. Wiederholbar (idempotent). |
| **`add-lang`** | Das Subkommando, das einem aufgesetzten Repository ein Sprachmodul hinzufügt — wiederholbar (Mono-Repo). |
| **idempotent** | Ein wiederholter Aufruf hinterlässt denselben Zustand: die kanonischen Teile der Infrastruktur werden neu auf den Soll-Stand geschrieben, anpassbare mitgelieferte und Ihre gefüllten Dateien bleiben unberührt (kein Kollisions-Abbruch, kein `--force`). |
| **Regelwerk / Baseline** | Der festgelegte Kurs-Stand aus Prozess-Regeln und Vorlagen, den das Werkzeug in Ihr Repository legt. |
| **Grundgerüst (Skelett)** | Das minimale, lauffähige Sprach-Layout (bei `go`: `Dockerfile`, `Makefile`, `go.mod`, Beispiel-Code), das die Prüfungen bedienen. |
| **Doc-Gate** | Die Dokumentations-Prüfung (Ziel `make docs-check`): prüft Verweise, Anker und Kennungen in den Markdown-Dateien. |
| **Aggregator (`Makefile`)** | Die zentrale `Makefile` im Repository, die alle Prüf-Bausteine einbindet; `make gates` fährt darüber alle Prüfungen. Erscheint so in der Abschluss-Ausgabe des Werkzeugs. |
| **Prüf-Baustein (Fragment)** | Eine kleine `make`-Datei (`harness/mk/*.mk`), die Targets beisteuert — eine Prüfung oder ein Kommando, das nichts prüft (etwa `make span-report`); die zentrale `Makefile` bindet sie ein. |
| **Command-Guard / Durchsetzung** | Automatische Schutz-Hooks unter `.claude/`, die im aufgesetzten Repo riskante Befehle abfangen (z. B. Toolchains außerhalb von Docker). Erscheint als „Durchsetzung“ in der Abschluss-Ausgabe. |
| **Slash-Command** | Ein Arbeitsablauf unter `.claude/commands/`, den Sie in Claude Code mit `/<name>` aufrufen (z. B. `/implement-slice`). Er beschreibt dem Agenten den Ablauf, erzwingt ihn aber nicht. |
| **Erfassung / Span** | Die lokale Aufzeichnung der Agenten-Läufe: je Werkzeug-Aufruf eines Agenten eine Zeile JSON (ein Span) unter `.harness/state/spans/`, nicht versioniert. Siehe [Was die Erfassung aufzeichnet](#was-die-erfassung-aufzeichnet). <!-- d-check:ignore (der Pfad entsteht erst im aufgesetzten Repository) --> |
| **Rollen-Typ** | Ein Agenten-Typ unter `.claude/agents/`, je einer für die sechs Rollen des Prozesses. Läuft ein Subagent unter ihm, trägt die Erfassung seine Rolle. |
| **Skill (Review-Skill)** | Eine Datei unter `.harness/skills/`, die festhält, wonach die Review-Rolle urteilt und wie sie berichtet. |
| **Vorlage (`.template.md`)** | Eine Datei zum Kopieren-und-Ausfüllen für wiederkehrende Artefakte (z. B. eine Architektur-Entscheidung). |

---

## 10. Anhang

### Exit-Codes

| Code | Bedeutung |
|---|---|
| `0` | Erfolg (auch bei einem idempotenten Re-Lauf). |
| `2` | Aufruf-Fehler (z. B. unbekannte Sprache, unbekannte Option, `add-lang` ohne `<sprache>`/`<pfad>` oder mit einem Pfad außerhalb des Repositorys). Ihr Verzeichnis bleibt unverändert. |
| `1` | Laufzeit-Fehler beim Aufsetzen (z. B. Docker- oder Netzwerk-Problem, oder `add-lang` ohne vorher aufgesetztes Repository). |

### Grenzen und Hinweise

* Im Quellcode-Repository liegt **kein** eingecheckt vorliegendes Binary und kein `run`-Ziel. Fertige Programme gibt es **an den Releases**; wer aus dem Quellcode baut, arbeitet gegen den Repo-Stand und hat dann keine Versions-Kennzeichnung.
* Der erste Lauf benötigt Netzwerk; danach ist das Repository netzunabhängig.
* `ai-harness-init` ruft die Doku-Prüfung auf dem Standard-Weg im Container auf (mit `DCHECK_CARRIER` stattdessen am Host); die Gates im Zielrepository laufen docker-los am Host, die gepinnten Bild-Wege sind der opt-in Weg.
* Voreingestellte Versionen (Kurs-Stand, Go-Version, Prüf-Image) sind festgelegt und reproduzierbar; Abweichungen nur über die Umgebungsvariablen aus [Konfiguration](#5-konfiguration).
* **Sicherheit:** Das Regelwerk wird beim Download gegen eine feste Prüfsumme verifiziert (`BASELINE_SHA256`); das aufgesetzte Repository fängt riskante Befehle über den Command-Guard ab, und die Prüfungen laufen über `make` — docker-los am Host (Pflicht-Weg) oder im opt-in Bild-Weg.

### Support und Kontakt

* Quellcode und Fehlermeldungen: das Projekt-Repository `ai-harness-init` (pt9912).
* Lizenz: MIT.

---
