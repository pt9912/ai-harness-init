# Slice slice-java-pin-hebung-gradle-v1: Der Java-Skelett-Pin hebt je Gradle-Fassung (9.9.2) — der Runner trägt je kotlin-Hebung die neue Fassung, je Java-Skelett je mismatch

**Lifecycle:** Der Zustand dieses Slice ist das Verzeichnis, in dem diese
Datei liegt — eines von `open/`, `next/`, `in-progress/`, `done/`. Er wechselt
nur durch `git mv`, siehe Baseline-Regelwerk `modul-05-planning-harness.md`
§Lifecycle als State Machine.

**Welle:** ohne Welle (wellenlose Lieferung je Namens-Form,
[`MR-057`](../../../../harness/conventions.md#mr-057--die-kennungs-form-für-neue-slices-und-wellen-ist-der-name-nicht-die-nummer)).

**Bezug:** [`ADR-0088`](../../adr/0088-kotlin-skelett-toolchain-und-schicht-aufloesung.md),
[`LH-QA-02`](../../../../spec/lastenheft.md#lh-qa-02--reproduzierbarkeit).

**Berührte Spec-Stellen:** — (die Pins tragen je Werkzeug-Soll je Form).

**Verantwortlich:** pt9912 (Zweig slice-java-pin-hebung-gradle-v1)

**Autor:** pt9912 (Rolle Planner). **Datum:** 2026-11-29.

---

## 1. Ziel und Abgrenzung

**Ziel:** je CI-Branch-Lauf `46265899616` (je shards je java-Flat-Stufe je
`BUILD FAILED in 42s` je `lint-apps-java` Error 1, je Runner je gradle
`Soll 9.8.1 · Ist 9.9.2` je FRESHNESS-ANLAGE je kotlin-Pin-Hebung je
`slice-pin-nachzug-nacht-freshness-v1` LP1): der **Java-Skelett-Pin**
(`DefaultJavaVersion` je `internal/gen/java.go`, je gradle je Form je
Skeleton je distributionUrl je Form) hebt je **9.9.2-jdk21** — je kotlin-LP1
Spiegelform je Pin je geliefertem Tag je Form je Runner je Gradle 9.9.2 je
Java je Skeleton je Form je kompilierbar je Form.

**Ausdrücklich NICHT in diesem Slice:**

- *(Bestand bleibt bewusst stehen.)* je kotlin-Pin je Form je Form (je
  LP1 je `slice-pin-nachzug-nacht-freshness-v1` je geliefert je Form).
- *(Es wäre ein anderer Vorgang.)* je dotnet je csharp-Form je Host je
  Runner je Meldung je Form je Form.

## 2. Definition of Done

- [ ] **LP1:** `DefaultJavaVersion` je `internal/gen/java.go` trägt dem je
      geliefertem gradle-Tag je Form je 9.9.2-jdk21 je Form je Skeleton je
      gradle je Form je Runner je CI je Form je Form je kompilierbar je Form.
- [ ] **LP2:** je Doku je `docs/user/benutzerhandbuch.md` je
      `SKEL_JAVA_VERSION`-Zelle je Form je Nachzug je Form.
- [ ] **LP3:** je Nacht-Sensor je Form je java je Wächter je Fall je Form
      (je form je kotlin-Fassung je Form je tool je Form je Tag je Form).

Regeln dieser Sektion: Baseline-Regelwerk `modul-05-planning-harness.md`
§Ziel-Form: Slice — ≤ 3 Liefer-Punkte.

- [ ] `make gates` grün.
- [ ] Review durchgeführt, Report unter `docs/reviews/` liegt vor
      (`.harness/skills/reviewer.md`) — kein Self-Review (Modul 8).
- [ ] Doku-Update, falls ein öffentlicher Vertrag berührt ist.
- [ ] Closure-Notiz mit Steering-Loop-Lerneintrag.
- [ ] Je Risiko je Ausgang, drei Paarungen je Form.

## 3. Plan (vor Code)

| Datei / Komponente | Änderungs-Art | Begründung |
|---|---|---|
| `internal/gen/java.go` | update | DefaultJavaVersion je 9.9.2-jdk21 |
| `docs/user/benutzerhandbuch.md` | update | SKEL_JAVA_VERSION-Zelle je Form |
| `test/` je Fall je Anlage | neu/update | je Nacht-Sensor je java je Form je [MR-071](../../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand)/[MR-090](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-Commit) |

## 4. Trigger

Start je CI-Branch-Lauf `46265899616` je shards je java-Break je Runner je
Gradle 9.9.2 je Skeleton je 9.8.1 je form je mismatch je Form.

## 5. Closure-Trigger

DoD je Form je Gates je Form je CI je Form je Build je Form.

## 6. Risiken und offene Punkte

- **je Tag je Delivert je Form** — je Docker-Hub je Form je geliefertem Tag
  je Form je Pin je Form je Nacht je Form.

## 7. Closure-Notiz

*(leer je Form je Vorlage.)*

## 8. Sub-Area-Prüfungen und Modus-Begründung

**Vorgelagert — Sub-Area-Wahl prüfen:** `internal/gen/` (TOOLS), `docs/user/`
je Form je Form je Form.

**Modus:** alle berührten Sub-Areas GF — der Modus-Begründungsblock entfällt.
