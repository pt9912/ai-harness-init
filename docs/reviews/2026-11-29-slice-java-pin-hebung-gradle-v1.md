# Review-Report: slice-java-pin-hebung-gradle-v1 — 2026-11-29

**Review-Art:** Code-Review — der Diff ist gegen den Slice-Plan
(`slice-java-pin-hebung-gradle-v1`) und die berührten ADRs geprüft (Modul 10 §Drei Review-Arten).

**Gegenstand:** Zweig-Züge `548735d6..9dd864c7` — LP1 `548735d6` (DefaultJavaVersion 9.9.2-jdk21, GRADLE_DIST, .viper-Fallback, Fall 679 re-anchert), LP2 `89eeef8b` (SKEL_JAVA_VERSION-Zelle), LP3 `7a7a27c0` (java-freshness je kotlin-freshness Spiegelform, Makefile-Target, Nacht-Workflow-Step, README-Zelle, Wächter-Fälle, Fall-Anlage 865–870) und die Nachzüge `0823a7af`, `88b5268e`, `101cc370`, `5756ae7c`, `9dd864c7`. Der Kopf-Commit des Baums, `52f98dfe` (Je-Check-Keys des Gates-Laufs, ADR-0111 Festlegung 2), ist der Stempel des parallelen Gates-Laufs und nicht Gegenstand dieses Reviews.

**Skill:** `.harness/skills/reviewer.md` @ 2.3.0
**Modell:** GLM (Claude-Agent-SDK, Typ `reviewer`) · **Datum:** 2026-11-29

> Zitier-Form: Kennung, nicht Adresse — `slice-java-pin-hebung-gradle-v1`, `make freshness-java`, ADR-Nummern ohne Pfad-Link in eingefrorenen Stellen.

**Eingangs-Kontext** (die Verträge, gegen die geprüft wurde):

- `slice-java-pin-hebung-gradle-v1` (Plan, in-progress)
- [ADR-0094](../plan/adr/0094-java-skelett-toolchain-und-schicht-aufloesung.md) (Java-Skelett, Festlegung 2; Konsequenzen-Abschnitt „kein Freshness-Lauf sieht den Java-Pin" — von diesem Slice aufgelöst, ADR unberührt)
- [ADR-0088](../plan/adr/0088-kotlin-skelett-toolchain-und-schicht-aufloesung.md) (kotlin Vorbild, Mechanik und Tag-Achse)
- [ADR-0109](../plan/adr/0109-gates-lauefer-docker-los-image-weg-opt-in.md) (docker-los, Nacht-Läufer am Host)
- MR-071, MR-090, MR-091 (Fall-Anlage, Anker-Sensor, Probe-Schwelle), MR-057 (Kennungs-Form), MR-059 (Kennungs-Erkennung trägt die zugelassenen Formen)
- `AGENTS.md` §3 (Hard Rules), §3.7 (Kommentar-Klassen), §3.8 (Commit-Zuschnitt)
- [`LH-QA-01`](../../spec/lastenheft.md), [`LH-QA-02`](../../spec/lastenheft.md)

---

## Findings

| ID | Kategorie | Befund | Quelle | Pfad | Verifizierbar | Klasse |
|---|---|---|---|---|---|---|
| F-1 | LOW | Der Hebe-Hinweis des neuen Sensors nennt als Runner-Nachzug allein `GRADLE_DIST` in `ci-runner-setup.sh` — den dritten Träger desselben gezogenen Werts, den gradle-Fallback in `.viper.sh` (dieser Diff hob ihn mit), nennt weder der ADVICE-Text noch eine Kopplungs-Notiz an der Fallback-Stelle. Folge-Szenario: die nächste Pin-Hebung folgt dem ADVICE, der Fallback bleibt am alten Tag, und ein Host ohne `gradle` installiert still die alte Distribution. | Maintainability | `.viper.sh`:26 · `[ -n "$gradle_dist" ] \|\| gradle_dist="9.9.2"` gegen `harness/tools/java-freshness.sh` ADVICE-Zeile 56 | nein — kein Gate liest den ADVICE-Text gegen den Träger-Bestand; Träger ist dieser Review | Hebe-Hinweis schließt einen Träger des gezogenen Werts aus |
| F-2 | INFO | Der Plan (§3) trägt die Anlagen-Dateien des LP3-Baus — `harness/tools/java-freshness.sh`, `Makefile`, `.github/workflows/upstream-drift.yml`, `harness/README.md`, `.d-check.yml`, `ci-runner-setup.sh`, `.viper.sh` — nicht als Zeilen; die Nacht-Sensor-Zeile deckt nur `test/`. Die Zuordnung steht in den Commit-Messages („Freshness-Anlage"), nicht im Plan-Artefakt; der Plan-vs-Code-Vergleich liefe über die Messages statt über den Plan. | Maintainability | `slice-java-pin-hebung-gradle-v1` §3 (Plan-Tabelle: 3 Zeilen je `internal/gen/java.go`, `benutzerhandbuch.md`, `test/`) | nein — Plan-vs-Code-Diff ist Verifier-Arbeit | Anlagen-Dateien liegen außerhalb der Plan-Tabelle |
| F-3 | INFO | Bestand, nicht dieser Diff: der Kopf des Nachbar-Sensors (kotlin-freshness, geschrieben vom Hebung-Slice `slice-pin-nachzug-nacht-freshness-v1` als die `DefaultKotlinVersion`-Achse) zitiert als Beispiel noch `9.8.1-jdk21`, während `DefaultKotlinVersion` (`internal/gen/kotlin.go`) `9.9.2-jdk21` trägt; der neue java-Kopf zog sein Beispiel mit. Befund-Adresse ist die Review jenes Hebung-Slices, dieser Report liefert nur die Beobachtung. | Maintainability | `harness/tools/kotlin-freshness.sh`:8 · „(z. B. `9.8.1-jdk21`)" | nein — kein Sensor hält Kopf-Beispiele gegen die Konstante | Beispiel im Nachbar-Sensor hinter dem Pin zurück |

## Negativbefunde

| Bereich | Ergebnis |
|---|---|
| LP1 — `internal/gen/java.go`, `ci-runner-setup.sh`, `.viper.sh`, Fall 679 | geprüft, ohne Befund: Pin steht einheitlich auf `9.9.2-jdk21` in allen vier Trägern; keiner hält `9.8.1`; der sed-Anker von Fall 679 (`test/mutations/679-java-pin-form.sh`) trifft die Zeile `const DefaultJavaVersion = "9.9.2-jdk21"` wörtlich; der genannte Wächter (TestGenerate_JavaVersionThreaded, `internal/gen/java_test.go:139`) misst die Tag-Form `<ver>-jdk<NN>` per Regex — die Mutation (JDK-Teil gestrichen) färbt ihn über eben diese Zusage rot |
| LP2 — `docs/user/benutzerhandbuch.md` | geprüft, ohne Befund: Zelle `SKEL_JAVA_VERSION` (Zeile 486) trägt `9.9.2-jdk21`; die Prosa-Zelle (Zeile 735) nennt keinen Tag-Wert; Nachbarschaft zu `SKEL_KOTLIN_VERSION` unberührt (`unabhängig von` bleibt wahr — beide stehen zufällig auf demselben Wert, aber entkoppelt je ADR-0094 Festlegung 2) |
| LP3 — Spiegelform je kotlin-freshness | geprüft, ohne Befund: `diff` der zwei Skripte modulo Pin-Konstante zeigt genau die java-spezifischen Deltas (PIN-QUELLE java.go/KOTLIN_PINNED, Kopplungs-Absatz, ADVICE mit GRADLE_DIST) — kein unkommentiertes Auseinanderdriften; der Gleichlauf-Verweis im URTEILS-Abschnitt („dieselbe Begruendung dort") löst: `kotlin-freshness.sh` trägt die volle Begründung mit der Messung („name=jdk21 liefert 657 Tags auf 7 Seiten …") |
| LP3 — Exit-Formen und Achen-Regel (MR-059) | geprüft, ohne Befund: Exit-Klassen 0/1/2 wie cpp-/component-freshness; `component-freshness.sh --compare` verurteilt jeden nicht-leeren Abweichler als VERALTET (Zeilen 29–46), Pin über latest wird vor dem Fetch-Abbruch-Zweig im `judge`-Filter zu KEIN URTEIL (Exit 2) — kein stiller Pfad: ein leeres latest endet in FETCH-FEHLER (Exit 2); Formen gefahren: Varianten-Suffix, anderes JDK, Kurz-Tag, zwei-komponentiger Tag `10.0-jdk21`, JSON mit und ohne Leerzeichen hinter dem Doppelpunkt — alle durch die Fixtures der Wächter-Fälle |
| LP3 — Wächter `test/java-freshness.bats` | geprüft, ohne Befund: alle 10 Fälle grün am Host (bats 1.14) und im stampierten `make test`-Lauf des Gates; jeder Fall misst eine Zusage, `# expect:`-Namen exakt |
| LP3 — Fall-Anlage 865–870 (MR-071/MR-090) | geprüft, ohne Befund: je fall gefahrene Bruchprobe auf Scratchpad-Kopie (`git archive`-Extrakt, Fall-Skript angewandt, Wächter gefahren) — 865 färbt allein Fall 4, 866 Fall 6 **und** Fall 5 (die Kopf-Form nennt beide — keine Exklusivitäts-Behauptung), 867 allein Fall 10 (`^  exit 2$` mit zwei Leerzeichen steht im skript nur in diesem Zweig — gelesen: Exit 2 an den Zeilen mit 4- und 2-Leerzeichen-Einzug, Muster trifft nur den 2er), 868 allein Fall 1, 869 allein Fall 6, 870 allein Fall 7; alle sechs Anker treffen den heutigen Quell-Bestand wörtlich (MR-071 Anlage-Form), der Greift-Modus lief im stampierten Gates-Lauf mit |
| §3.7 — Kommentare der neuen Dateien | geprüft, ohne Befund: der URTEILS-Abschnitt trägt Zustand und Kopplungs-Zeiger statt eines Lauf-Protokolls (die Mess-Zeilen der Ersterfassung wurden im Nachzug `0823a7af` durch den Zeiger ersetzt); die Zustands-Formen der Fall-Köpfe („liegt nicht mehr im Quell-Bestand") sind Zustand, keine Chronik |
| §3.8 — Commit-Zuschnitt | geprüft, ohne Befund: alle Slice-Commits tragen die Kennung `slice-java-pin-hebung-gradle-v1` (Namens-Form je MR-057) und berühren nur Slice-Arbeit — keine Hard-Rule-, Konventions- oder ADR-Artefakte im Arbeits-Commit; die `.d-check.yml`-Anpassung (exempt-targets) ist Anlagen-Registrierung, keine Schwellen-Senkung |
| Doku — `harness/README.md` Zellen | geprüft, ohne Befund: die `freshness-java`-Zelle steht im Zellen-Soll der Nachbar-Zelle nach dem Nachzug `5756ae7c` (Achse statt Zahlen-Parataxe) und verweist auf ADR-0094 Festlegung 2; `make comment-claims` über dem Baum: „114 Datei(en) geprueft, 0 Befund(e)" |

## Summary

| Kategorie | Anzahl |
|---|---|
| HIGH | 0 |
| MEDIUM | 0 |
| LOW | 1 |
| INFO | 2 |

**Finding-Klassen dieses Laufs:** Hebe-Hinweis schließt einen Träger des gezogenen Werts aus · Anlagen-Dateien liegen außerhalb der Plan-Tabelle · Beispiel im Nachbar-Sensor hinter dem Pin zurück

## Verdikt

**Merge-blockierend:** nein — kein HIGH, kein MEDIUM. Die Fall-Anlage beißt (alle sechs Köpfe
wahren ihre Rot-Form am echten Wächter, gefahren in Scratchpad-Kopien), die Spiegelform zum
kotlin-Sensor hält, LP1/LP2 sind in Form, und die Nachzüge sind die Reaktion auf echte
Gates-Befunde (anchor-missing, targets-Kopplung), nicht auf Befunde, die dieser Review
widersprochen hätte.

**Hinweise an den Verifier:**

- Die Zähne-Evidenz für Fall 679 (Go-Wächter) ist hier Muster-Ebene (Anker trifft, Wächter
  misst die Tag-Form) — das volle rote Gegenbeispiel über `make` ist dem Verifier-Lauf
  vorbehalten (die Mutations-Probe je Slice ist Implementer-Pflicht je MR-091 Setzung 1; bis
  8 Fällen ist der lokale Lauf die Pflicht-Form, dieser Slice legt 6 neue Fälle an).
- Ein Teillauf `MUTATE_CASES='865…870' make mutate` dieses Review-Laufs fährt im Hintergrund
  weiter (isolierte Kopien, kein Repo-Schreibzugriff) und dürfte überholt sein, da die
  gezielten Bruchproben die Zähne schon messen.
- Der Stempel des Gates-Laufs (`52f98dfe`) liegt vor diesem Report-Commit; nach dem Commit
  des Reports ist ein erneuter `make gates`-Lauf nötig, bevor der Stop-Hook HEAD als gedeckt
  liest.

**Lauf-Beleg (Transparenz dieses Kontexts):** beim ersten Bruchproben-Aufruf lösten die
Fall-Skripte gegen mein CWD (Repo-Wurzel) statt gegen die Kopie auf — die sechs sed-Patches
berührten kurzzeitig `harness/tools/java-freshness.sh` im echten Arbeitsbaum; unmittelbar
danach per `git checkout -- harness/tools/java-freshness.sh` auf HEAD zurückgesetzt
(`git status` clean, nichts committet, kein übriger Pfad berührt). Die Bruchproben wurden
danach ausschließlich in Scratchpad-Kopien unter `/tmp/reviewer-scratch/bruch/` gefahren.
