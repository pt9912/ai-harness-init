# Review — Zweit-Runde je Delta `b6718512` (F-1-Heilung)

**Slice:** `slice-mutations-befund-attribution-konkurrenz` · **Rolle:** Reviewer (Modul 10, Zweit-Runde) · **Ort:** Arbeitsbaum `/Development/ai-harness-init-attribution`, Zweig `attribution` · **Datum:** 2026-12-01

*(Wörtliche Übernahme des Zweit-Runden-Reports der Übergabe; die Findings R-1/R-2 sind je `3bfe34ba` geheilt.)*

**Gegenstand:** Δ `d8def5f2..b6718512` (Commit `b6718512`, F-1-Heilung nach `docs/reviews/2026-11-30-slice-mutations-befund-attribution-konkurrenz.md`) — `konkurrenz_pruefen` liest `/proc/<pid>/cmdline` argv-gebunden statt Teilzeichenkette über der Kommandozeile; Wache „ein Nicht-Treiber-Prozess … liest der Fingerprint nicht"; Happy je zwei Aufruf-Formen; Sensor-Doku. Urteilsgrundlage: `.harness/skills/reviewer.md`, `AGENTS.md` §3.6/§3.7, MR-071/MR-090, Fall-Anlage `test/mutations/895-konkurrenz-attribution-entzug.sh`. Keine neue Report-Datei je Auftrag; kein Commit, kein Push.

**Findings: 0 HIGH · 0 MEDIUM · 2 LOW.**

## Findings

**R-1 LOW — Neue Kommentar-Zeile trägt eine Review-Befund-Kennung als Herkunft**

- `quelle`: `AGENTS.md` §3.7 (Kommentar-Herkunft: „Befund-Kennung … löst nach `docs/reviews/**` auf, einem Zeitdokument in keinem Rang"; Herkunfts-Formen geschlossen: `LH-*` · `ADR-*` · `· seit slice-<Kennung>`)
- `pfad`: `test/mutate-driver.bats:2050` („`# Nicht-Treiber-Grenze des Fingerprints (Review F-1): …`")
- `befund`: Die in `b6718512` geschriebene Zeile nennt „(Review F-1)" als Herkunft; der LP1-Block je `harness/tools/mutate.sh:597-603` trägt denselben Anker in der vorgesehenen Form (`· seit slice-mutations-befund-attribution-konkurrenz`). Bestand-Zeilen sind durch den Cutoff nicht gebunden, diese Zeile ist neu.
- `verifizierbar`: nein — kein Sensor liest Kommentar-Herkunft.

**R-2 LOW — Happy-Wache verwaisst die `sleep 240`-Kinder der Nachbar-Treiber**

- `quelle`: Maintainability (Residuum-Disziplin des Treibers: „ein Abbruch lässt nichts zurück"; Gegenprobe `tl_ohne_kopie` derselben Suite)
- `pfad`: `test/mutate-driver.bats:2018-2019` (Skript-Inhalt `sleep 240; exit 1`), `:2022` (`kill "$nachbar" "$nachbar2"`)
- `befund`: Der `kill` trifft das Skript-Bash; dessen `sleep 240`-Kind wird Waise und überlebt 240 s je Form je Test-Ausführung — empirisch beobachtet (je Probe: zwei `sleep 240` mit PPID 1 je Host). Keine Korrektheits-Wirkung am Wächter.
- `verifizierbar`: ja — `ps -ef | grep 'sleep 240'` unmittelbar nach dem Wache-Lauf.

## Verfahren und Belege

Kopien je `git archive b6718512 | tar -x -C /tmp/rev-f1` (+ `cp -a`-Varianten); alle Befehle je Kopie.

1. **Anatomie (false NEGATIVE):** reale Treiber-Formen je Bestand — `Makefile:355/404` `bash harness/tools/mutate.sh` → argv[1]; direkte Form → argv[0] (beide je Datei-Namen-Grenze getroffen); `mutate-auswahl.sh` fährt Fälle als Kind `make mutate` — der echte Treiber-Prozess wird gelesen, die Orchestrierung selbst trägt keine Mutation; Iso-Kopien rufen je `bash <Kopie>/harness/tools/mutate.sh` → argv[1]. Grenz-Sonde am Dateinamen: `konkurrenz-nachbar-mutate.sh` am argv[0] fällt an der Grenze. Hypothetische argv[2]+-Wrapper trägt kein realer Aufruf; die Sensor-Doku (`mutate.md:201-206`) nennt spätere Argumente als ungemessen. — geprüft, ohne Befund.
2. **Zähne je Fall:** ENTZUG der Lesung → Happy-Satz rot an der fehlenden Warnung (`.bats:2022`); Teilzeichenketten-Wegzügler (`*mutate.sh*`) → Nicht-Treiber-Wache rot an der PID-Präsenz (`.bats:2073`); Fall 895 je /tmp-Kopie → rot an genau den zwei Attributions-Wachen (`.bats:2083, :2092`), die neue Wache bleibt unter 895 unberührt. Baseline grün inkl. `gates-passed-test.key` je `e980f660`.
3. **Wache über dem einbettenden Treiber:** Embed-Probe je argv[1]-Form als Vorfahr — der Fingerprint liest ihn und die Wache bleibt grün (Abwesenheits-Assertion prüft nur die drei fremden PIDs); die Abwesenheits-Zusage ist je Happy-Satz mit Positiv-Seite gebunden. — geprüft, ohne Befund.
4. **MR-071/MR-090 je Fall 895:** sed-Anker `if konkurrenz_attribution "$verify"; then` trifft den heutigen Bestand genau einmal (`grep -c` → 1) — Anker nicht gerutscht.
5. **Exit-Mapping, Stempel, Konsum-Lesung:** nur Kandidaten-Lesung und Kopftexte änderten sich; Warnungs-Zeilen mit `mutate:`-Präfix byte-gleich, kein ABBRUCH, Exit-Klassen (1/2/4/130) unberührt. Keine `pgrep`-Reste je Kopf/LP1/Sensor-Doku; der einzige verbleibende `pgrep`-Zug ist der fremde Beobachter `fremd3` im Test selbst (`.bats:2065`), der je neuer Lesung korrekt nicht zählt.
6. **§3.7 je neuen Kopf:** LP1- und Doku-Texte tragen Grenze/Zusage je Präsens mit Anker; einzig R-1.

**Sensoren:** Brechproben je /tmp-Kopie (5 Läufe). `make gates` nicht je Arbeitsbaum gefahren — der je-Check-Stempel je Keys-Ablage `e980f660` trägt den grünen Endlauf je Check nach `b6718512`; verbleibendes Risiko: keiner über die Delta-Dateien hinaus.
