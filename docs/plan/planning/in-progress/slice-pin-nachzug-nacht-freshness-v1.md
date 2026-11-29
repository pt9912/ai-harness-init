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

- [ ] **LP1:** `DefaultKotlinVersion` (internal/gen/kotlin.go) trägt den
      neuesten gelieferten Tag je Docker-Hub-Liste je Form (je `X.Y.Z-jdkNN`
      je Varianten-Fassung), je bats je Form je Tag je Wächter je Form.
- [ ] **LP2:** Dockerfile `FROM golang:…@sha256:…` trägt das aktuelle
      Manifest-Digest je `golang:1.27.4` je anonymer OCI-Zug je Form.
- [ ] **LP3:** je Zug je Beleg je Form — je Tag je List-Form je Log je Form
      (kotlin), je Digest je OCI-Kette je Manifest je Form (go).

Regeln dieser Sektion: Baseline-Regelwerk `modul-05-planning-harness.md`
§Ziel-Form: Slice — ≤ 3 Liefer-Punkte.

- [ ] `make gates` grün.
- [ ] Reviewer-Zug, Report je `docs/reviews/` je Form.
- [ ] Doku-Update, falls ein öffentlicher Vertrag berührt ist.
- [ ] Closure-Notiz mit Steering-Loop-Lerneintrag.
- [ ] Je Risiko je Ausgang, drei Paarungen je Form.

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

*(leer je Form je Vorlage; fällt je Closure je Form.)*

## 8. Sub-Area-Prüfungen und Modus-Begründung

**Vorgelagert — Sub-Area-Wahl prüfen:** `internal/gen/` (TOOLS je Form je
Generator-Zug je [ADR-0005](../../adr/0005-ziel-repo-distribution.md)), Dockerfile (Bau-Form je Form). **Open-Belege je
Form:** je Form je Register je Form je Anlage je Form je Form.

**Modus:** alle berührten Sub-Areas GF — der Modus-Begründungsblock entfällt.
