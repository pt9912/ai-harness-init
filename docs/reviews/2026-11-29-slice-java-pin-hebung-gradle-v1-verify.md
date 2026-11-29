# Verifier-Bericht: slice-java-pin-hebung-gradle-v1 — 2026-11-29

**Rolle:** Verifier (Modul 11) — „Bauen wir es richtig?"; Prüfgrenze: Slice-Plan DoD/§2/§3,
ADR-0088/ADR-0094, Review `docs/reviews/2026-11-29-slice-java-pin-hebung-gradle-v1.md`.
**Frisch geprüft am HEAD `bbb222c3`, Arbeitsbaum clean, nichts committet.**

## Verdikte je DoD-Punkt (§2)

| Punkt | Verdikt | Beleg (Kommando → Ausgabe) |
|---|---|---|
| LP1 | **bestätigt** | `const DefaultJavaVersion = "9.9.2-jdk21"` (`internal/gen/java.go:10`, Kommentar: ADR-0094 Festlegung 2) · `GRADLE_DIST=9.9.2` (`harness/tools/ci-runner-setup.sh:230`, Kommentar nennt den Skelett-Pin als Träger) · `.viper.sh:26-27`: Fallback liest `GRADLE_DIST` aus der ci-runner-setup-Form, Rest-Fallback `"9.9.2"` · Fall-Anlage `test/mutations/679-java-pin-form.sh` Anker trifft die Zeile wörtlich · Rot-Beleg: `MUTATE_CASES='679-java-pin-form' make mutate` → „ok 679-java-pin-form → TestGenerate_JavaVersionThreaded rot", 1 ok / 0 Befund(e), Fall 29.02 s (der genannte Wächter misst die Tag-Form-Regex `<ver>-jdk<NN>` über der Konstante, `internal/gen/java_test.go:139`) · Live: `make freshness-java` → „java-gradle: aktuell — gepinnt und latest sind beide 9.9.2-jdk21", Exit 0 |
| LP2 | **bestätigt** | `docs/user/benutzerhandbuch.md:486` — Zelle `SKEL_JAVA_VERSION` trägt `9.9.2-jdk21`; Prosa-Zelle (Zeile 735) nennt keinen Tag-Wert · Zug `git show 89eeef8b` → genau diese Datei, 1 Zeile · entkoppelt von `SKEL_KOTLIN_VERSION` (beide zufällig gleich, Zelle sagt `unabhängig von`) je ADR-0094 Festlegung 2 |
| LP3 | **bestätigt** | `harness/tools/java-freshness.sh` (PIN-QUELLE `DefaultJavaVersion`/`JAVA_PINNED`, URTEILS-Block trägt Exit-Formen, Seite-1-Grenze und Kotlin-Kopplung als Zustand) · `Makefile:612` `freshness-java` · `.github/workflows/upstream-drift.yml:74` Nacht-Step · `harness/README.md:113` Sensor-Zelle (ADR-0094 Festlegung 2) · `.d-check.yml:293` `exempt-targets` · Spiegelform: Diff gegen `kotlin-freshness.sh` modulo Name/Pin zeigt genau die java-spezifischen Deltas (PIN-QUELLE, Kopplungs-Absatz, ADVICE mit `GRADLE_DIST`), der URTEILS-Verweis „dieselbe Begruendung dort" löst auf die 657-Tags-Messung im kotlin-Sensor · Wächter `test/java-freshness.bats` 10 Fälle, eigene Läufersitzung am HEAD: alle 10 ok, Suite Exit 0 · Fall-Anlage 865–870: Köpfe tragen je `# files:`/`# expect:` (MR-071/MR-090); Rot-Formen von mir rot gesehen: 865 → Fall „Varianten-Suffix…" rot, 867 → Fall „Pin ausserhalb der Form… Exit 2" rot (eigener `make mutate`-Teillauf, 2 ok / 0 Befund(e), Vollständigkeit 2/2) |
| `make gates` grün | **bestätigt (bedingungslos über den Stempel)** | Fastpfad an HEAD: „SKIP — der je-Check-Stempel deckt den vollständigen Satz: environment-check baseline-verify docs-check-host lint build test shell-lint ci-lint comment-claims register-ausgang mutate-greift host-bin span-check (ADR-0108 Festlegung 3)", Exit 0; je-Check-Keys committed (HEAD `bbb222c3` trägt „record-gates Exit 0 … · ADR-0111 Festlegung 2") |
| Review vorhanden | **bestätigt** | `docs/reviews/2026-11-29-slice-java-pin-hebung-gradle-v1.md` (Commit `9fb73233`, 0 HIGH / 0 MEDIUM / 1 LOW / 2 INFO, Merge-blockierend nein) |
| Doku-Update | **bestätigt** | `harness/README.md:113` + `docs/user/benutzerhandbuch.md` (LP2); Nachzüge `5756ae7c`, `9dd864c7` sind Reaktion auf echte gates-Befunde (targets-Zellen-Soll, MR-090-Anker-Form) |
| Closure-Notiz + Lerneintrag | **offen** | §7 der Datei ist leer; keine Register-Einträge unter `docs/plan/planning/observations/` für diesen Slice — Planner-Arbeit beim Übergang nach `done/` |
| Je Risiko ein Ausgang | **offen** | §6 trägt ein Risiko ohne Ausgang — schließt der Planner bei Closure |

## Plan-vs-Code (beide Richtungen)

- LP1–LP3-Zusage deckt den Code-Bestand (Zeugen oben). **Gebautes ohne Plan-Zeile (F-2 des Reviews, INFO, bestätigt):** §3 trägt drei Zeilen; die Anlage-Dateien des LP3-Baus (`harness/tools/java-freshness.sh`, `Makefile`, `upstream-drift.yml`, `harness/README.md`, `.d-check.yml`, `ci-runner-setup.sh`, `.viper.sh`) laufen über die Commit-Messages ( alle Züge `548735d6`/`89eeef8b`/`7a7a27c0` samt Nachzügen tragen die Kennung). Adresse: Plan-Korrektur oder Akzeptanz bei Closure.
- Mutations-Branch-Weg nicht benannt (kein `mutate/java-pin-hebung-gradle-v1*` auf origin) — kein Befund: der Zähne-Beleg lief lokal (Review-Scratchpad-Proben + eigene Teilläufe), MR-091 Pflicht-Form für ≤ 8 Fällen.

## Findings (nur Bedeutung/Verhalten/Zusage/Regel, mit Beleg)

- **F-1 (LOW, offen, nicht blockierend)** — bestätigt: `ADVICE` in `harness/tools/java-freshness.sh:56` nennt als Runner-Nachzug allein `GRADLE_DIST in harness/tools/ci-runner-setup.sh`; der dritte Träger des gezogenen Werts, der gradle-Fallback in `.viper.sh:27` (`gradle_dist="9.9.2"`), steht weder im ADVICE noch als Kopplungs-Zeiger im Kommentar dort. Kein Sensor liest den ADVICE-Text gegen den Träger-Bestand (Rot-Beleg-Hälfte gehört deshalb dem Review-Kontext). Adresse: Closure/Folge-Slice.
- **F-2 (INFO)** — bestätigt, siehe Plan-vs-Code oben.
- **F-3 (INFO)** — bestätigt als Beobachtung: `harness/tools/kotlin-freshness.sh:8` zitiert im Kopf noch `9.8.1-jdk21`, während `DefaultKotlinVersion` 9.9.2 trägt. Gehört in die Review des Hebung-Slices (`slice-pin-nachzug-nacht-freshness-v1`), nicht in diesen Slice.

## Negativbefunde (ein Satz je Schwerpunkt)

- **Pin-Konsistenz:** alle vier Träger (`internal/gen/java.go`, `ci-runner-setup.sh`, `.viper.sh`, `benutzerhandbuch.md`) stehen auf `9.9.2`/`9.9.2-jdk21`; keiner hält `9.8.1`.
- **Spiegelform:** kein unkommentierter Abweichler zwischen java- und kotlin-freshness (Diff nur java-spezifische Deltas); kotlin-Sensor trägt die Messung für den URTEILS-Verweis.
- **Comment-Klassen (§3.7, Stichprobe):** URTEILS-Block und Fall-Köpfe tragen Zustand/Kopplung/Grenze, keine Läufer-Prosa.
- **Commit-Zuschnitt (§3.8, §3.10):** alle Züge tragen die Kennung `slice-java-pin-hebung-gradle-v1` und berühren nur Slice-Arbeit; `.d-check.yml`-Anpassung ist Anlagen-Registrierung, keine Schwellen-Senkung.
- **Doku-Gate-Zellen:** `freshness-java`-Zelle im Zellen-Soll des Nachzugs `5756ae7c`; kein Anchor-Befund am HEAD.

## ADR-0094

Die Lücke („kein Freshness-Lauf sieht den Java-Pin — hat keinen Nehmer", ADR-0094 Konsequenzen) ist unverändert — Accepted-ADR korrekt; der Nehmer ist dieser Slice ( Sensor-Zelle verweist auf Festlegung 2). Der Resolution-Beleg gehört in die Closure-Notiz.

## Offene Punkte für Planner/Architect (Closure)

1. §7 Closure-Notiz mit Lerneintrag; je Risiko (§6) ein Ausgang; `git mv` nach `done/` (Planner-Kontext, §3.10).
2. F-1 (LOW): Hebe-Hinweis oder Kopplungs-Zeiger an `.viper.sh` zieht nach.
3. F-2 (INFO): Plan-Tabelle oder akzeptierte Lesart über Commit-Messages bei Closure verzeichnen.
4. F-3 (INFO): Beobachtung an die Review/Registerspur des Hebung-Slices melden (nicht Teil dieses Slice).

## Messungen dieses Laufs (Stichpro-Form genannt)

`make gates` (Fastpfad, Exit 0) · `make test-bats` (Suite Exit 0, alle 10 java-freshness-Fälle ok) · `make freshness-java` (Exit 0) · `MUTATE_CASES='679…' make mutate` (rot am benannten Wächter) · `MUTATE_CASES='865… 867…' make mutate` (beide rot) · Datei-Läufe (`git show`, `grep`, `diff`, `sed`) über alle Träger. Kein CI-Branch, kein Branch-Push, kein Branch-Delete (für diesen Slice existiert kein `mutate/*`-Branch auf origin; fremde Slice-Branches sind nicht in meinem Auftrag).
