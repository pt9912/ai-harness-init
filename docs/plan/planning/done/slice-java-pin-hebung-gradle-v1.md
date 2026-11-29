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

- [x] **LP1:** `DefaultJavaVersion` je `internal/gen/java.go` trägt dem je
      geliefertem gradle-Tag je Form je 9.9.2-jdk21 je Form je Skeleton je
      gradle je Form je Runner je CI je Form je Form je kompilierbar je Form.
      *(Beleg: Verifier LP1 bestätigt — `internal/gen/java.go:10`, `harness/tools/ci-runner-setup.sh:230`,
      `.viper.sh:26-27` stehen je `9.9.2`/`9.9.2-jdk21`; `MUTATE_CASES='679-java-pin-form' make mutate`
      rot am benannten Wächter `TestGenerate_JavaVersionThreaded`; `make freshness-java` Exit 0.)*
- [x] **LP2:** je Doku je `docs/user/benutzerhandbuch.md` je
      `SKEL_JAVA_VERSION`-Zelle je Form je Nachzug je Form.
      *(Beleg: Verifier LP2 bestätigt — Zelle in Zeile 486 trägt `9.9.2-jdk21`, Prosa-Zelle nennt
      keinen Tag-Wert, entkoppelt von `SKEL_KOTLIN_VERSION` je [ADR-0094](../../adr/0094-java-skelett-toolchain-und-schicht-aufloesung.md) Festlegung 2.)*
- [x] **LP3:** je Nacht-Sensor je Form je java je Wächter je Fall je Form
      (je form je kotlin-Fassung je Form je tool je Form je Tag je Form).
      *(Beleg: Verifier LP3 bestätigt — `harness/tools/java-freshness.sh`, `Makefile:612`,
      Nacht-Step `upstream-drift.yml:74`, Sensor-Zelle `harness/README.md:113`; Wächter
      `test/java-freshness.bats` 10 Fälle grün; Fall-Anlage 865–870 je `# files:`/`# expect:`,
      Rot-Formen 865/867 rot gesehen; Spiegelform je Review, kein unkommentierter Abweichler.)*

Regeln dieser Sektion: Baseline-Regelwerk `modul-05-planning-harness.md`
§Ziel-Form: Slice — ≤ 3 Liefer-Punkte.

- [x] `make gates` grün. *(Beleg: Fastpfad am Stempel-HEAD, je-Check-Stempel deckt den
      vollständigen Satz, Exit 0 — Verifier-Bericht; je-Check-Keys committed je `bbb222c3`/`6e0d91f4`
      je [ADR-0111](../../adr/0111-ci-stempel-eingecheckt-committed-je-check-keys.md) Festlegung 2.)*
- [x] Review durchgeführt, Report unter `docs/reviews/` liegt vor
      (`.harness/skills/reviewer.md`) — kein Self-Review (Modul 8).
      *(Beleg: `docs/reviews/2026-11-29-slice-java-pin-hebung-gradle-v1.md` = Commit `9fb73233` —
      0 HIGH / 0 MEDIUM / 1 LOW / 2 INFO, Verdikt nicht merge-blockierend.)*
- [x] Doku-Update, falls ein öffentlicher Vertrag berührt ist.
      *(Beleg: `harness/README.md:113` + `docs/user/benutzerhandbuch.md` — LP2; Nachzüge
      `5756ae7c`/`9dd864c7` je Reaktion auf echte Gates-Befunde.)*
- [x] Closure-Notiz mit Steering-Loop-Lerneintrag. *(je §7.)*
- [x] Je Risiko je Ausgang, drei Paarungen je Form. *(Ausgang je §6 getragen; die drei Paarungen
      geprüft nach dem `git mv` — Ergebnis je §7, Verifikation in `done/`.)*

## 3. Plan (vor Code)

| Datei / Komponente | Änderungs-Art | Begründung |
|---|---|---|
| `internal/gen/java.go` | update | DefaultJavaVersion je 9.9.2-jdk21 |
| `docs/user/benutzerhandbuch.md` | update | SKEL_JAVA_VERSION-Zelle je Form |
| `test/` je Fall je Anlage | neu/update | je Nacht-Sensor je java je Form je [MR-071](../../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand)/[MR-090](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit) |

## 4. Trigger

Start je CI-Branch-Lauf `46265899616` je shards je java-Break je Runner je
Gradle 9.9.2 je Skeleton je 9.8.1 je form je mismatch je Form.

## 5. Closure-Trigger

DoD je Form je Gates je Form je CI je Form je Build je Form.

## 6. Risiken und offene Punkte

- **je Tag je Delivert je Form** — je Docker-Hub je Form je geliefertem Tag
  je Form je Pin je Form je Nacht je Form.
  **Ausgang (2026-11-29):** entfallen — LP3 legt den Nacht-Sensor an
  (`make freshness-java`, `--compare` je gelieferter gradle-Tag-Liste): ein
  Zurückbleiben des Pins meldet der Lauf als VERALTET (Exit 1), es bleibt kein
  stiller Zustand. Der Rest — Pin-Träger, die kein Gate-Sensor koppelt — ist
  die Klasse `BEO-ALL/pin-digest-ohne-waechter` im Register (Beleg je §7).

## 7. Closure-Notiz

- **Was hat funktioniert:** die drei LPs in ihrer gelieferten Form — LP1 hebt
  `DefaultJavaVersion` auf `9.9.2-jdk21` und alle drei Mit-Träger des gezogenen
  Werts stehen auf demselben Wert (`ci-runner-setup.sh`, `.viper.sh`-Fallback,
  Handbuch-Zelle), LP2 trägt die `SKEL_JAVA_VERSION`-Zelle, LP3 legt den
  Nacht-Sensor in Spiegelform zum kotlin-Sensor an (Wächter-Suite 10 Fälle
  grün, Fall-Anlage 865–870 je mit benannter rot färbender Stelle) — Belege je
  §2, Verifier-Bericht `docs/reviews/2026-11-29-slice-java-pin-hebung-gradle-v1-verify.md`
  (LP1/LP2/LP3 je bestätigt).
- **Was ging anders als geplant:** kein Plan-Teil; die drei Review-Funde
  brauchen keinen Folge-Zug: F-1 (LOW) ist im Nachzug `6ecc1720` erledigt —
  der ADVICE-Hebe-Hinweis nennt den `.viper.sh`-Rest-Fallback als dritten
  Träger; F-2 (INFO, Anlagen-Dateien des LP3-Baus außerhalb der Plan-Tabelle)
  ist **Akzeptanz, keine Plan-Korrektur** — alle Anlage-Züge laufen über die
  Commit-Messages (jede trägt die Kennung), die Lesart steht hier einmal und
  der Plan bleibt, wie er geschnitten war; F-3 (INFO, Kopf-Beispiel des
  kotlin-Sensors hinter dem Pin) gehört der Review/Registerspur des
  Hebung-Slices `slice-pin-nachzug-nacht-freshness-v1` und wurde dorthin
  gemeldet — kein Gegenstand dieses Slices.
- **Gegenstand:** geliefert (LP1, LP2, LP3 — Belege je DoD §2).
- **Steering-Loop-Eintrag (Lern-Eintrag):** gezählt, nicht verkörpert — F-1
  ist die wiederkehrende Klasse des bestehenden Eintrags
  [`../observations/BEO-ALL/pin-digest-ohne-waechter/observation.md`](../observations/BEO-ALL/pin-digest-ohne-waechter/observation.md)
  (Pin-Träger ohne kopplenden Sensor; hier der Rest-Fallback des gradle-Werts).
  Kein `liegt in`-Feld, kein Herkunfts-Anker: der Nachzug trägt sich am Ort
  (ADVICE), keine neue Regel.
- **Beobachtungs-Register (`../observations/`):**
  `evidence/slice-java-pin-hebung-gradle-v1.md` in
  `BEO-ALL/pin-digest-ohne-waechter/` ergänzt — Zähler steht damit bei 9×.
  Weitere Treffer der F-Klassen im Register-Bestand: keine.
- **Folge-Slices:** keine angelegt — F-1 erledigt (`6ecc1720`), F-3 an der
  Hebung-Slice-Adresse, dotnet/csharp je §1 ausgeschlossen.
- **Risiken aus §6:** einer, Ausgang getragen — entfallen (LP3-Wächter hält
  den Pin, Begründung je §6).
- **Drei Paarungen (Repo ohne Wellen-Betrieb, geprüft nach dem `git mv`):**
  Anker — keiner verkörpert, kein `liegt in`-Feld gesetzt (gezählt, nicht
  verkörpert); Folge-Slice — keiner angelegt und kein `Übernimmt:`-Nehmer in
  `open/`/`next/`/`in-progress/`; Register —
  `register-ausgang` nach der Beleg-Ergänzung grün (296 Einträge, 84 über der
  Schwelle, 0 Befunde), die `../observations/`-Verweise dieser Notiz lösen vom
  Ruheort.

## 8. Sub-Area-Prüfungen und Modus-Begründung

**Vorgelagert — Sub-Area-Wahl prüfen:** `internal/gen/` (TOOLS), `docs/user/`
je Form je Form je Form.

**Modus:** alle berührten Sub-Areas GF — der Modus-Begründungsblock entfällt.
