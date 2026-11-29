# Review-Report: slice-pin-nachzug-nacht-freshness-v1 — 2026-11-29

**Review-Art:** Code-Review — gegen Plan + Konventionen (Modul 10 §Drei Review-Arten).

**Gegenstand:** `db5fdc3a` (LP1: `DefaultKotlinVersion` → `9.9.2-jdk21` + benutzerhandbuch-Zelle), `5f06806b` (LP2: Dockerfile `FROM golang:1.27.4` → Manifest-Digest `sha256:5f1b98fa…e6666`), `c33bc733` (LP3: je-Check-Keys), je `git show`.

**Skill:** `.harness/skills/reviewer.md` @ 2.3.0 ·
**Modell:** GLM (claude-code harness, lauf reviewer) · **Datum:** 2026-11-29

**Eingangs-Kontext:**

- Slice-Plan `docs/plan/planning/in-progress/slice-pin-nachzug-nacht-freshness-v1.md`
- [ADR-0088](../plan/adr/0088-kotlin-skelett-toolchain-und-schicht-aufloesung.md) (Toolchain-Tag-Pin, Festlegung 2), ADR-0109 (docker-los Pflicht-Weg), ADR-0111 (je-Check-Keys)
- `LH-QA-02` (Reproduzierbarkeit), `LH-QA-01` (keine halluzinierten Gates — Netz-Sensory nicht in `make gates`), `MR-059`, `MR-057`
- `AGENTS.md` §3 (Hard Rules)

---

## Findings

| ID | Kategorie | Befund | Quelle | Pfad | Verifizierbar | Klasse |
|---|---|---|---|---|---|---|
| F-1 | INFO | Der Plan nennt als LP2-Registry-Zug „anonymer OCI-Zug docker-los", das einzige Repo-Werkzeug für diese Lesung (`harness/tools/digest-freshness.sh`, Target `make freshness-digest`) löst jedoch über `docker buildx imagetools inspect` auf — ein docker-loses Nachfahren der Lesung verlangt eine handschriftliche curl-Kette (Token + Manifest-GET), die kein artefaktgetragener Standard dieses Repos ist. Zwei Wege, zwei Beleg-Klassen für denselben Zug (LH-QA-02). | Maintainability | `docs/plan/planning/in-progress/slice-pin-nachzug-nacht-freshness-v1.md` §1 — „anonymer OCI-Zug docker-los je Form" vs. `harness/tools/digest-freshness.sh` Zeile 114 | nein — kein Gate; Träger ist der Verifier (Beleg-Form des LP2-Zugs) | „Nachzug-Lesung docker-los nicht durch ein Repo-Werkzeug getragen" |

## Negativbefunde

| Bereich | Ergebnis |
|---|---|
| LP1 gegen die Registry (geprüft, nicht nur gelesen): `bash harness/tools/kotlin-freshness.sh` → `kotlin-gradle: aktuell — gepinnt und latest sind beide 9.9.2-jdk21.`, Exit 0; Varianten/Kurz-Tags/andere JDKs aus der Achse gefiltert (Skript-Filter + Fixturen in `test/kotlin-freshness.bats` unverändert bindend) | geprüft, ohne Befund |
| LP1 gegen den öffentlichen Vertrag: einzige Doku-Stelle zum Kotlin-Standard ist die benutzerhandbuch-Zelle `SKEL_KOTLIN_VERSION` (Nachzug geleistet); `SKEL_JAVA_VERSION` bleibt bewusst `9.8.1-jdk21` (eigener Pin `DefaultJavaVersion`, ADR-0094 entkoppelt, nicht Gegenstand dieses Slice); `grep 9.8.1` über spec/, harness/, test/ nennt außer der Java-Pin-Stelle keine Kotlin-Referenz | geprüft, ohne Befund |
| LP2 gegen die Registry, docker-los (anonymer Token- + Manifest-GET je curl): alle fünf Pin-Stellen lösen auf ihren geführten Digests auf — `golang:1.27.4` → `sha256:5f1b98fa…e6666` (neuer Pin zutreffend), `golangci/golangci-lint:v2.15.0`, `ghcr.io/pt9912/d-check:v0.93.0` (zwei Stellen), `ghcr.io/pt9912/a-check:v0.23.2` unverändert aktuell — der FROM-Zug war der einzige Drift, der Ein-Pin-Schnitt trägt | geprüft, ohne Befund |
| Mutation-/Test-Nahten (MR-071/MR-090): der Diff legt oder ändert keinen Fall; die bestehenden Kotlin-Freshness-Fälle (630–634) und 679 matchen die Form/Stellen (`const … = `, `sort -V`, Exit-Zweige), nicht den Pin-Wert — kein Fall wird durch die Wert-Änderung still grün; kein Test bindet den Pin-**Wert** (dort richtig: der Wert gehört der Nacht-Registry-Lesung, nicht einer Suite) | geprüft, ohne Befund |
| tests: kein Test oder Wächter im Diff; `grep 6928d94d` über dem Bestand → 0 Treffer (keine Alt-Digest-Referenz zurückgeblieben) | geprüft, ohne Befund |
| §3.7 Kommentare: keine neue oder geänderte Kommentar-Zeile im Diff; der Bestand der berührten Köpfe (`kotlin.go`, `Dockerfile`, Skriptköpfe) trägt Zusage/Kopplung/Grenze im Indikativ — gelesen, nicht geändert | geprüft, ohne Befund |
| §3.8/§3.10 Commit-Zuschnitt: drei Commits, je nur Artefakte derselben Lieferung, Kennung in der Message; keine Norm-Artefakte (AGENTS.md, conventions, ADRs) berührt — kein §3.8-Commit nötig; Closure liegt beim Planner, nicht in diesem Lauf | geprüft, ohne Befund |
| LP3 je-Check-Keys: sechs Keys je gedecktem Check transportiert (Exit 0, TEILDRIFT-Satz laut Message), Format und Ablage je ADR-0111 Festlegung 2 — Deckung fährt der Gate-Lauf des Hauptkontexts, hier nicht geprüft | geprüft, ohne Befund in dieser Sektion |
| Skript-Faszina der Pins: `digest-freshness.sh --pins` liest alle fünf Stellen aus den realen Quelldateien (Exit 0, keine unstille Lücke durch Werte-Änderung) | geprüft, ohne Befund |

## Summary

| Kategorie | Anzahl |
|---|---|
| HIGH | 0 |
| MEDIUM | 0 |
| LOW | 0 |
| INFO | 1 |

**Finding-Klassen dieses Laufs:** Nachzug-Lesung docker-los nicht durch ein Repo-Werkzeug getragen

## Verdikt

**Merge-blockierend:** nein — kein HIGH, kein MEDIUM. Beide Pin-Nachzüge sind an der
Registry geprüft (kotlin: Sensor-Lauf Exit 0; digest: alle fünf Stellen docker-los
nachgelöst, `make freshness-digest` bleibt docker-getrieben — F-1). Der INFO-Fall
geht an den Verifier als Beleg-Frage (LP3-Zug-Form), nicht an den Code zurück.

**Übergabe:** Finding-Klasse in die Slice-Closure §7 (Beobachtungs-Register, Zähler);
dieser Report ist Lauf-Beleg.
