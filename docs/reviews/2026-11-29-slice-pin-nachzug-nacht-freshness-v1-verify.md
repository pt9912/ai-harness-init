# Verify-Report: slice-pin-nachzug-nacht-freshness-v1 — 2026-11-29

**Rolle:** Verifier (Modul 11) · **Verdikt-Summe:** LP1 bestätigt · LP2 bestätigt (mit INFO-Form-Befund) · LP3 bestätigt mit Plan-vs-Code-Abweichung · DoD-Grundzug bestätigt; Closure-Anteile offen beim Planner.

**Gemessener Stand:** HEAD der Messung `dd47fd3d` (enthält alle drei Slice-Züge). Unter der Messung wanderte main um den fremden Parallel-Commit `e61b34c4` (`.viper.sh`, Closure `slice-mutate-rot-stempel-v1`) — die Slice-Dateien sind dort nicht berührt, die Slice-Züge bleiben Vorfahren; volle Gates-Deckung des neuen HEADs gehört dem anderen Lauf.

---

## LP1 — kotlin-gradle Tag — **bestätigt**

- **Code:** `internal/gen/kotlin.go` `DefaultKotlinVersion = "9.9.2-jdk21"` (`db5fdc3a`), Form `X.Y.Z-jdkNN` (ADR-0088 Festlegung 2).
- **Sensor (selbst gemessen):** `make freshness-kotlin` → *„kotlin-gradle: aktuell — gepinnt und latest sind beide 9.9.2-jdk21."* Exit 0.
- **Rot (selbst gebrochen):** `KOTLIN_PINNED=9.8.0-jdk21 bash harness/tools/kotlin-freshness.sh` → Exit 1, *„VERALTET — upstream hat einen neueren Release-Tag … DefaultKotlinVersion … heben"*. Der Wächter am echten Pin greift.
- **CI-Trigger:** Lauf `46241579558` (upstream-drift, 2026-11-29 08:13 UTC, HEAD `433256352`) — Step `make freshness-kotlin` **failure**, `freshness-golangci/-dcheck/-go/-cpp` und Regelwerk-Schritte success (`gh run view --json jobs`).
- **bats:** `test/kotlin-freshness.bats` 10/10 ok (Form-Lesen am echten Const, Varianten-/Kurz-Tag-Filter, Exit-Zweige). Kein Fall bindet den Pin-**Wert** — richtig: den Wert trägt die Nacht-Registry-Lesung, nicht eine Suite.
- **Doku:** `docs/user/benutzerhandbuch.md` Zelle `SKEL_KOTLIN_VERSION` → `9.9.2-jdk21` (`db5fdc3a`); `grep 9.8.1` über spec/, docs/user/, internal/, harness/ nennt außer der Java-Pin-Stelle (`SKEL_JAVA_VERSION`, ausdrücklich entkoppelt und nicht Slice-Gegenstand) keine Kotlin-Referenz — nachgemessen, keine Alt-Referenz.

## LP2 — go-Image-Digest — **bestätigt** (INFO-Form-Befund, s. u.)

- **Code:** `Dockerfile` `FROM golang:${GO_VERSION}@sha256:5f1b98fa02fe396ebce2a0227a0e08309e11792915b9dd2e1f71053d7e7e6666 AS deps` (`5f06806b`); keine Alt-Digest-Referenz (Review: `grep 6928d94d` → 0, nachgeprüft am Dateisatz).
- **Sensor (selbst gemessen):** `make freshness-digest` → Exit 0, alle fünf Pin-Stellen lösen: `golang:1.27.4` → `sha256:5f1b98fa…e6666`; `golangci/golangci-lint:v2.15.0`, `d-check:v0.93.0` (zwei Stellen), `a-check:v0.23.2` unverändert aktuell — der FROM-Zug war der einzige Drift, der Ein-Pin-Schnitt trägt. `--pins` liest die fünf Stellen aus den realen Quellen (Makefile/Dockerfile/d-check.mk/emit.go/archgate.go).
- **Rot (selbst gebrochen):** `digest-freshness.sh --compare go-toolchain 'golang:1.27.4' sha256:6928d94d…09261 sha256:5f1b98fa…e6666` → Exit 1, *„DIGEST WEICHT AB — der Digest gehoert nicht (mehr) zum Tag."* Der Alt-Pin des Nacht-Laufs ist mit dem real aufgelösten Digest rot.
- **CI-Trigger:** Lauf `46241579558` — Step `make freshness-digest` **failure** vor den Commits.
- **Grenze (Skriptkopf, deklariert):** Pins ohne Tag neben dem Digest (bats, shellcheck, actionlint, curl) sind nicht in der Liste — unverändert, nicht dieses Slice.
- **INFO F-1 (Review) bestätigt als Form-Befund:** der Plan sagt „anonymer OCI-Zug docker-los"; das Repo-Werkzeug löst über `docker buildx imagetools inspect` (docker-getrieben). Beide Lesungen wurden an diesem Host gefahren (buildx-Lauf Exit 0); funktional keine Lücke, die Zug-Form im Plan ist aber anders formuliert als der getragene Weg. Geht als INFO in die Closure-Führung.

## LP3 — **bestätigt mit Plan-vs-Code-Abweichung**

- **Plan-Text (committed) sagt:** je Zug je Beleg — kotlin: der Tag in List-Form im Log; go: der Digest je OCI-Kette/Manifest.
- **Belege vorhanden:** CI-Lauf `46241579558` mit den zwei roten Freshness-Steps (oben); die drei Commit-Messages je nennen den Lauf; beide Lesungen von mir selbst nachgefahren. **Grenze:** der Log-Text selbst ist aus der CI-Retention nicht mehr lesbar (`gh run view --log` → leer); den Beleg tragen die Step-Closures und die Messungen dieses Laufs.
- **Abweichung (Befund, Grad: mittel — Form der Planabdeckung):** der als „LP3" committete Zug `c33bc733` implementiert **je-Check-Keys-Transport** (sechs `gates-passed-*.key`, ADR-0111 Festlegung 2, TEILDRIFT-Satz `docs-check-host lint build test comment-claims host-bin`) — das nennt der Plan-LP3 nicht. Beide Richtungen: (1) der Key-Transport ist gebaut ohne Plan-Stelle; (2) Plan-LP3 (Zug-Belege) ist kein Code-Artefakt, sondern Beleg-Führung. Kein ADR-0111-Defekt — die Keys am HEAD decken den vollen Satz (SKIP-Fastpath liest sie ohne Drift). Der Planner entscheidet bei Closure: LP3-Aussage oder Planzeile klären.

## Pauschal-Checks

- **`make gates` grün:** SKIP-Fastpath am `dd47fd3d` deckt den vollen je-Check-Satz (environment-check … span-check, ADR-0108 Festlegung 3); zusätzlich eigener erzwungener Voll-Lauf `GATES_FORCE=1 make gates` → **Exit 0** (bats 752 ok, `go test -count=1 ./...` 9 Pakete ok, lint/shell-lint/ci-lint grün, `comment-claims` 0 Befund(e) über 113 Dateien, `register-ausgang` 0 über 295, `mutate-greift` 841/841, span-check ok).
- **Reviewer-Zug:** Report `docs/reviews/2026-11-29-slice-pin-nachzug-nacht-freshness-v1.md` liegt, volle Kennung im Dateinamen, INFO × 1 (F-1).
- **Doku-Update:** öffentliche Vertrag-Zelle `SKEL_KOTLIN_VERSION` nachgezogen — erledigt (oben).
- **Closure-Notiz/Lerneintrag, Risiko-Ausgänge, drei Paarungen:** §7 im Plan ist leer — Rollen-Wechsel zum Planner (§3.10), offener Bestandteil der Closure, nicht der Verifikation.
- **Mutations-Ergebnis:** kein Zweig `mutate/pin-nachzug-nacht-freshness*` auf origin (`git ls-remote`), kein CI-Weg genannt; der Diff legt oder ändert keinen Fall — Deckungsträger der Pin-Werte sind die Nacht-Sensoren, deren rot-Vorher-Beleg oben (CI-Trigger + eigene Brüche).

## Offene Punkte für den Planner (Closure)

1. LP3: Abweichung zwischen Plan-Formulierung (Zug-Belege Log/OCI-Kette) und Commit-Inhalt (je-Check-Keys, ADR-0111) klären — nachtragen oder Plan-Korrektur.
2. INFO F-1 („Nachzug-Lesung docker-los nicht durch ein Repo-Werkzeug getragen") in §7/Beobachtungs-Register.
3. Plan-Zeile 3 (`test/kotlin-freshness.bats`, Fall-Anlage) nicht ausgeführt: bestehende Fälle (oben) binden Form/Filter/Exit-Zweige; der Pin-Wert ist nur gegen die Registry messbar. Begründung trägt — als durch Bestand gedeckt vermerken.
4. LP3-Beleg-Form: falls der Log-Text des Nacht-Laufs selbst verlangt wird, ist er unbesorgt (Retention) — Step-Closures + Messungen dieses Laufs als Beleg nennen.
5. HEAD `e61b34c4` (Parallel-Lauf `slice-mutate-rot-stempel-v1`): volle Gates-Erneuerung dort.
