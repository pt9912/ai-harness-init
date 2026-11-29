# Slice slice-pin-nachzug-nacht-freshness-v1: Die Nacht-Züge trift zwei Pin-Driften — kotlin-gradle Tag und go-Image-Digest

**Lifecycle:** Der Zustand dieses Slice ist das Verzeichnis, in dem diese
Datei liegt — eines von `open/`, `next/`, `in-progress/`, `done/`. Er wechselt nur
durch `git mv`, siehe Baseline-Regelwerk `modul-05-planning-harness.md`
§Lifecycle als State Machine.

**Welle:** ohne Welle (wellenlose Lieferung je Namens-Form,
[`MR-057`](../../../../harness/conventions.md#mr-057--die-kennungs-form-für-neue-slices-und-wellen-ist-der-name-nicht-die-nummer)).

**Bezug:** [`ADR-0088`](../../adr/0088-kotlin-skelett-toolchain-und-schicht-aufloesung.md),
[`MR-059`](../../../../harness/conventions.md#mr-059--jede-kennungs-erkennung-trägt-die-zugelassenen-formen-die-fundliste-steht-im-vorgang),
[`LH-QA-02`](../../../../spec/lastenheft.md#lh-qa-02--reproduzierbarkeit).

**Berührte Spec-Stellen:** — (die Pins tragen je Werkzeug-Soll; die Spezifikation
nimmt die Versionen je Pin-Stelle je Form).

**Verantwortlich:** —

**Autor:** pt9912 (Rolle Planner). **Datum:** 2026-11-29.

---

## 1. Ziel und Abgrenzung

**Ziel:** die zwei Nacht-Züge je `upstream-drift`-Lauf `46241579558` (2026-11-29):
(a) **kotlin-gradle: VERALTET** — upstream trift einen neueren Release-Tag je
Docker-Hub-Liste; `DefaultKotlinVersion` (internal/gen/kotlin.go) hebt je den
neue gelieferten Tag der Form `X.Y.Z-jdkNN` (je [ADR-0088](../../adr/0088-kotlin-skelett-toolchain-und-schicht-aufloesung.md) je Form je
Varianten-Fassung, Varianten zählen nicht). (b) **go-toolchain: DIGEST WEICHT
AB** — der Digest je Dockerfile-`FROM golang:1.27.4@sha256:…` gehört nicht
(mehr) zum Tag; der FROM-Zug re-pint je das **aktuelle** Manifest-Digest je
Registry (anonymer OCI-Zug docker-los je Form je [ADR-0109](../../adr/0109-gates-lauefer-docker-los-image-weg-opt-in.md), Netz an genau
diesem Zug je [LH-QA-02](../../../../spec/lastenheft.md#lh-qa-02--reproduzierbarkeit)). Je Zug je Tag je Registry-Besorgung je Form.

**Ausdrücklich NICHT in diesem Slice:**

- *(Bestand bleibt bewusst stehen.)* die übrigen Pins (golangci-lint,
  d-check, a-check trift „aktuell" je Form je Zug je Log) — je Form je
  unverändert je Form.
- *(Es wäre ein anderer Vorgang.)* je Versions-Bump je Pin-Klassen (die
  Versions-Erhöhung über die zwei genannten Vorgänge hinaus — je ADR je
  Form je Senkung je §3.5 je Form).

## 2. Definition of Done

- [x] **LP1:** `DefaultKotlinVersion` (internal/gen/kotlin.go) trägt den
      neuesten gelieferten Tag je Docker-Hub-Liste je Form (je `X.Y.Z-jdkNN`
      je Varianten-Fassung), je bats je Form je Tag je Wächter je Form.
      *(Verifier-Bericht LP1: `9.9.2-jdk21`, Sensor Exit 0, rot bei
      `KOTLIN_PINNED=9.8.0-jdk21` Exit 1 am realen Pin.)*
- [x] **LP2:** Dockerfile `FROM golang:…@sha256:…` trägt das aktuelle
      Manifest-Digest je `golang:1.27.4` je anonymer OCI-Zug je Form.
      *(Verifier-Bericht LP2: `sha256:5f1b98fa…e6666`, `make freshness-digest`
      Exit 0 über fünf Pin-Stellen, rot bei Alt-Pin `sha256:6928d94d…09261`
      Exit 1; Weg-Form anders getragen — §7 und
      `BEO-ALL/nachzug-lesung-docker-los-nicht-durch-ein-repo-werkzeug-getragen`.)*
- [x] **LP3:** je Zug je Beleg je Form — je Tag je List-Form je Log je Form
      (kotlin), je Digest je OCI-Kette je Manifest je Form (go).
      *(Verifier-Bericht LP3: bestätigt; der Log-Text selbst ist aus der
      CI-Retention unbesorgt, die Belege tragen die Step-Closures des Laufs
      `46241579558` und die Messungen des Verifier-Laufs — §7.)*

Regeln dieser Sektion: Baseline-Regelwerk `modul-05-planning-harness.md`
§Ziel-Form: Slice — ≤ 3 Liefer-Punkte.

- [x] `make gates` grün. *(Verifier-Bericht: SKIP-Fastpath deckt den vollen
      je-Check-Satz, eigener erzwungener Voll-Lauf `GATES_FORCE=1 make gates`
      → Exit 0.)*
- [x] Reviewer-Zug, Report je `docs/reviews/` je Form.
      *(0 HIGH / 0 MEDIUM / 0 LOW / 1 INFO — F-1.)*
- [x] Doku-Update, falls ein öffentlicher Vertrag berührt ist.
      *(Zelle `SKEL_KOTLIN_VERSION` → `9.9.2-jdk21`, Zug `db5fdc3a`.)*
- [x] Closure-Notiz mit Steering-Loop-Lerneintrag. *(§7.)*
- [x] Je Risiko je Ausgang, drei Paarungen je Form. *(Je Ausgang in §7,
      beide entfallen; die drei Paarungen stehen in §7.)*

## 3. Plan (vor Code)

| Datei | Änderung | Grund |
|---|---|---|
| internal/gen/kotlin.go | LP1 | DefaultKotlinVersion je Tag je List-Form |
| Dockerfile | LP2 | FROM-Digest je Manifest je Registry-Form |
| test/kotlin-freshness.bats je Fassung | je LP1-Pin-Form je Anlage je Fall | je Pin je Form |

## 4. Trigger

Start je Form je Nacht-Zug (der Lauf je Form je 46241579558): je Pin-Drift
je Form je Ziel je Form.

## 5. Closure-Trigger

DoD je Form je Gates je Form.

## 6. Risiken

- **Die Liste trift Varianten je Form** — je Form je Pin je Form je
  Varianten-Form je Form je Form je nicht je Zugesagt — je Form.
- **je Digest je Registry je Form** — je Tag je Manifest je Zug je
  Netz-Zug je Form — je Abbruch je Form.

## 7. Closure-Notiz

- **Was hat funktioniert:** LP1 und LP2 je Ein-Pin-Schnitt — `DefaultKotlinVersion`
  auf `9.9.2-jdk21` (Festlegung 2 von [ADR-0088](../../adr/0088-kotlin-skelett-toolchain-und-schicht-aufloesung.md);
  `make freshness-kotlin` Exit 0, rot bei `KOTLIN_PINNED=9.8.0-jdk21` Exit 1 am realen
  Pin) und der Dockerfile-FROM-Digest auf das aktuelle Manifest je `golang:1.27.4`,
  `sha256:5f1b98fa…e6666` (`make freshness-digest` Exit 0 über alle fünf Pin-Stellen,
  rot bei Alt-Pin `sha256:6928d94d…09261` Exit 1) — Brüche am realen Pin, nicht an
  einem Stellvertreter. Anlass war der Nacht-Lauf `46241579558` mit beiden roten
  Freshness-Steps.
- **Was ging anders als geplant:** (1) Die Plan-Zeile zur Fall-Anlage unter
  `test/kotlin-freshness.bats` ist nicht ausgeführt — der Bestand deckt: die
  bestehenden Fälle binden Form, Varianten-/Kurz-Tag-Filter und Exit-Zweige, kein Fall
  soll den Pin-Wert binden (den Wert trägt die Nacht-Registry-Lesung, nicht eine Suite).
  (2) LP3: der committete Zug `c33bc733` trägt den je-Check-Keys-Transport
  (Festlegung 2 von [ADR-0111](../../adr/0111-ci-stempel-eingecheckt-committed-je-check-keys.md),
  sechs Keys je gedecktem Check), nicht die Zug-Belege des Plan-Texts; die Zug-Belege
  tragen die Step-Closures des Laufs `46241579558` und die Messungen des Verifier-Laufs
  — der Log-Text selbst ist aus der CI-Retention unbesorgt, Plan-Formulierung und
  Commit-Inhalt klärt diese Notiz. (3) INFO F-1: die Weg-Form von LP2 („anonymer
  OCI-Zug docker-los") ist weiter formuliert als der durch das Repo-Werkzeug getragene
  Weg (`docker buildx imagetools inspect`); funktional keine Lücke, beide Lesungen
  fuhr der Verifier-Lauf Exit 0 — gezählt unten, nichts verkörpert.
- **Steering-Loop-Eintrag:** keine Verkörperung — der Eintrag ist gezählt, nicht
  verkörpert. Auslöser:
  `BEO-ALL/nachzug-lesung-docker-los-nicht-durch-ein-repo-werkzeug-getragen`
  (slice-pin-nachzug-nacht-freshness-v1 — 1×).
- **Beobachtungs-Register (`../observations/`):**
  `BEO-ALL/nachzug-lesung-docker-los-nicht-durch-ein-repo-werkzeug-getragen/` neu
  angelegt, Beleg `evidence/slice-pin-nachzug-nacht-freshness-v1.md` — Zähler steht
  damit bei 1×.
- **Folge-Slices:** — keiner anfiel. Der Mutations-Anlass entfällt: der Diff legt oder
  ändert keinen Fall und verlangt keinen Mutations-Beweis — die Rot-Belege der
  Pin-Zusagen tragen der CI-Lauf `46241579558` und die eigenen Brüche am realen Pin,
  gemessen an der realen Quelle; kein Zweig
  `mutate/slice-pin-nachzug-nacht-freshness-v1-c7983790` auf origin (`git ls-remote`,
  Verifier-Bericht) — die CI-Branch-Pflicht greift erst ab neun Fällen je
  [`MR-091`](../../../../harness/conventions.md#mr-091--ab-neun-fällen-läuft-die-mutations-probe-eines-slice-über-einen-ci-branch-dessen-ergebnis-job-schreibt),
  unterhalb der Schwelle trägt der lokale Lauf die Form.
- **Risiken aus §6:** (1) *Varianten in der Docker-Hub-Liste* — **entfallen:** der
  Sensor-Filter hält die Varianten-Achse bei den Varianten geprüft (bats-Fälle zu
  Varianten-/Kurz-Tag-Filter, Verifier LP1 und Review-Negativbefund). (2) *Registry-Zug
  je Abbruch* — **entfallen:** die anonyme Lesung fuhr an beiden Sensoren Exit 0
  (`make freshness-kotlin`, `make freshness-digest`), kein Abbruch eingetreten.
- **Drei Paarungen:** Anker — keine Verkörperung aus diesem Slice, kein
  `liegt in`-Feld (Eintrag gezählt, nicht verkörpert, Normalfall); Folge-Slice —
  keiner (kein Mutations-Fall angelegt, CI-Branch-Pflicht greift erst ab neun
  Fällen je [`MR-091`](../../../../harness/conventions.md#mr-091--ab-neun-fällen-läuft-die-mutations-probe-eines-slice-über-einen-ci-branch-dessen-ergebnis-job-schreibt));
  Register — `BEO-ALL/nachzug-lesung-docker-los-nicht-durch-ein-repo-werkzeug-getragen`
  1× und offen (`state.md`), `evidence/slice-pin-nachzug-nacht-freshness-v1.md`.

## 8. Sub-Area-Prüfungen und Modus-Begründung

**Vorgelagert — Sub-Area-Wahl prüfen:** `internal/gen/` (TOOLS je Form je
Generator-Zug je [ADR-0005](../../adr/0005-ziel-repo-distribution.md)), Dockerfile (Bau-Form je Form). **Open-Belege je
Form:** je Form je Register je Form je Anlage je Form je Form.

**Modus:** alle berührten Sub-Areas GF — der Modus-Begründungsblock entfällt.
