# Verifikations-Bericht: slice-mutations-vorlauf-split-v1 — 2026-11-30 (Rolle Verifier)

Arbeitsbaum `/Development/ai-harness-init-vorlauf`, Zweig-Tip `66f6b9a0`. Read-only; selbst
gefahren: `make mutate-auswahl` (Messung), `make gates` (Exit 0), Ref-Löschen je
[harness/sensors/mutate.md](../../harness/sensors/mutate.md) §CI-Branch.

## Verdikt je DoD-Punkt (§2 des Plans)

- **LP1 (Treiber, Vorlauf-Split je ADR-0120) — bestätigt.**
  - Basis-Zug einmal je Lauf an Kopie 1 vor dem Fork, fail-closed:
    `harness/tools/mutate.sh` `green_prerun` (`mutate.sh:1500`), Fächer über
    `used_modes` je Einzeltoken (`mutate.sh:2545` ff.), Abbruch `exit 1`
    (`mutate.sh:2573`), Arbeits-Form „Basis-Zug einmal vor dem Fork (Kopie 1) —
    test-bats test-go, keine Mutation".
  - Fall-Zug Narrow am `# expect:`-Target: `narrow_case` (`mutate.sh:616`,
    Bats `-f` / Go `-run`-Ableitung, fail-closed bei leer/mehrzeilig),
    `narrow_leer` hält das Vakuum-Grün (`run_case`, `mutate.sh:887`),
    `sensor_lauf` (`mutate.sh:791`).
  - Wächter im Bestand: `test/mutate-driver.bats` — Basis-Zug-Negative
    („bricht einen roten test-bats-Baum VOR der ersten Mutation", Einzeltoken-Mix
    `test-go` neben `test-bats`), Vakuum-Filter („NULL Tests … bricht laut statt
    vakuumgruen"), `set -m`-Fork-Form („Worker-Zug kann SIGINT fangen").
  - Rot-Beleg je Fall an der Quelle: CI-Mutationslauf (siehe LP3) — **61/61 ok,
    `Urteil: gruen`**, darin die Anlagen `871`
    (Einzeltoken-Mix-Verwurf), `872` (Vakuumgrün), `849` (MAKEFLAGS-/Auszug-Zielform
    am Teillauf). Je Mutation rot am benannten Wächter, am echten Quellbestand. Der
    vom Auftraggeber gerahmte Trio-Drive `bw11au7oo` wird damit nicht gebraucht —
    die CI-Rotation trägt die je-Fall-Rot-Belege (ADR-0116).
- **LP2 (Auswahl, diff-geleitet) — bestätigt.**
  - `harness/tools/mutate-auswahl.sh:91` `faelle_ueber`: Einleserunde (Muster-Index),
    dann geänderte Pfade gegen den Index; Fall-Namen byte-gleich
    (`LC_ALL=C sort -u`); Gleich-Wache `test/mutate-ausselection…` →
    `test/mutate-ausselection.bats` nein —
    `test/mutate-auswahl.bats:332` „die diff-geleitete Menge ist die der
    Einlese-Form ueber 99 geaenderten Pfaden" (99 Pfade, Grenze F-4: gegen den
    nachgebauten Vorgänger-Stand — Review-Übergabe, kein Block).
  - Eigene Messung: `timeout 120 make mutate-auswahl
    SLICE=slice-mutations-vorlauf-split-v1` → **61 Fälle**, Fallzeilen + CI-Branch-Urteil
    („Fehler 10", Exit 2), **Wanduhr 8,74 s** gegen >400 s Exit 124 je Wache der
    Einlese-Form. Urteil-Zug pusht nicht selbst (`mutate-auswahl.sh:193` nur die
    Announce-Zeile; der Push trägt am `ergebnis`-Zug, `mutate-auswahl.sh:328`) —
    `ls-remote` nach der Messung: kein Ref `-66f6b9a0`, deckungsgleich mit der Form.
- **LP3 (Branch-Nachzug, kein Warten) — bestätigt.**
  - `git fetch origin mutate/slice-mutations-vorlauf-split-v1-367b62bf &&
    git show FETCH_HEAD:mutate-ergebnis.txt` →
    `mutate-ergebnis: slice-mutations-vorlauf-split-v1`, `gepruefter Commit:
    367b62bfd69cf4e4950504bcc120b1d514d455a5`, Basis (Claim-Commit)
    `380b067d8bb0…`, Shards 0–9 je Exit 0, **Fallmenge: 61 (Slice: 61)**,
    Wanduhr **609 s**, **Urteil: gruen**.
  - Konsum liest die Datei statt Abfrage-Schleife:
    `mutate.sh:1103` Result-File-Lesung, Kopf-Regex je ADR-0116 Festlegung 4
    (`^gepruefter Commit: …`, `mutate.sh:1398`).
  - Refs nach dem Beleg gelöscht (je Ablage-Regel, alle sechs des Slice,
    8-Hex-Suffix-Form): `29ac4186`, `367b62bf`, `39e03a0f`, `79407680`,
    `fbbd40d4`, `fcddb9c1` — `git push origin --delete …`, DEL-EXIT 0,
    `git ls-remote` danach leer.
- **Gates — bestätigt.** `make gates` am Tip `66f6b9a0` → **GATES-EXIT=0**
  (je-Check-Keys frisch am Commit `fbbd40d4` in der Zweig-Historie).
- **Review — bestätigt.** `docs/reviews/2026-11-29-slice-mutations-vorlauf-split-v1.md`,
  volle Kennung im Dateinamen, F-1..F-4 je Fix im Bestand:
  F-1 (Einzeltoken-Mix) → Fächer-Loop + Anlage `871` + Wächter; F-2 → Anlage
  `653` zielt nur die Bedingung, `fi` bleibt („ein Anker bis zum Zeilenende bricht
  das Zielskript am Parse"); F-3 → `narrow_leer` + Anlage `872` + Vakuum-Test;
  F-4 → Grenze am Ort benannt (Übergabe).
- **Doku-Update — bestätigt.** `harness/sensors/mutate.md` trägt die drei Züge
  (Basis-Zug/fail-closed `:136` ff., diff-geleitete Lesung `:397`, Ergebnisform am
  `mutate-ergebnis.txt` ohne `gh` `:424`–`:430`).
- **Closure-Punkte (§7, Register, Risiko-Ausgänge, drei Paarungen, `git mv`
  done/) — ausstehend zustandsrichtig:** der Slice liegt in `in-progress/`; der
  Abschluss ist Planner-Arbeit (AGENTS.md §3.10), kein Verifier-Gegenstand.

## Plan-vs-Code (§3-Tabelle)

| Plan-Zeile | Code-Korrespondenz | Abweichung |
|---|---|---|
| mutation.sh — Treiber (Zug 1) | `green_prerun` / Fächer / `narrow_case` / `narrow_leer` / `sensor_lauf` / entfallener fauler je-Worker-je-Modus-Vorlauf (nur Fälle ohne Narrow-Target, `mutate.sh:1975`) | keine |
| mutate-ausselection.sh → `mutate-auswahl.sh` (Zug 2) | `faelle_ueber` diff-geleitet, Ausgabe-Form byte-gleich | keine |
| mutate.sh — Nachzugs-Zug (Zug 3) | Konsum liest `mutate-ergebnis.txt`; Ref-Namen-Form-Regel fail-closed | Announce vs. Push: der Urteil-Zug pusht nicht, der `ergebnis`-Zug pusht (`mutate-ausselection.sh:328`) — Träger je Doku-Zelle, Form je MR-031-ähnlich an den Sensor gebunden, kein Vertragsbruch |
| test/mutate-driver.bats | Happy/Negative/Boundary je Plan; Negative am realen Treiber (make-Stubs am `$PATH` über isolierten Kopien) | keine |
| test/mutate-auswahl.bats | 99-Pfad-Gleich-Wache + Boundary (fehlender Claim fail-closed) | keine |
| test/mutate-keys.bats | Konsum-Formen je ADR-0116 F4 | keine |
| harness/sensors/mutate.md | drei Züge in Prosa | keine |

## ADR-Konformität

- **ADR-0120** (Accepted; Festlegungen 1–5): Basis-Zug einmal je Lauf — Fächer
  folgt JEDEM vorkommenden Token (F-1-Fix), fail-closed `exit 1` vor dem Fork;
  Festlegung 2 je Fall Narrow am `# expect:`-Target mit grün-vorher-Messung.
- **ADR-0114 Festlegung 2** (env-Auszug je innerem Zug): `env -u MUTATE_* ·
  MAKEFLAGS=` in `green_prerun` und `sensor_lauf` (beide Stufen, auch den
  Direkt-Zügen) — Teilsupersede-Form je ADR-0120.
- **MR-071/MR-090 je Anlagen-Nachzug**: `871`/`872` zielen je genau die neue
  Stelle (`for mode_b in .used_modes; do` / `narrow_leer`-Bedingung),
  `849` zielt die erweiterte Auszug-Zeile inkl. `( MAKEFLAGS=)?`; alle drei im
  CI-Mutationslauf rot am benannten Wächter.

## Offene Punkte für Planner/Architect

- **TipCommit nicht mutiert:** der CI-Lauf trägt `367b62bf`; der Zweig-Tip
  `66f6b9a0` (MAKEFLAGS-Zusatz in der Auszug-Zeile + Fall-`849`-Retarget)
  hat keinen Mutations-Ref (`mutate/…-66f6b9a0` existiert nicht — der
  Urteil-Zug pusht nicht selbst). Den je-Fall-Rot-Beleg für das MAKEFLAGS-Delta
  trägt die Commit-Aussage (Fall 446 Leack-Probe), nicht der CI-Branch —
  Lücke benannt, nicht verdeckt; Nachzug je LP3-Kette empfohlen, bevor die
  Closure zieht.
- **`set -m`-Wächter ohne Mutations-Fall:** der Fork-Form-Test
  („Worker-Zug kann SIGINT fangen") ist am Bestand bestätigt, hat aber keine
  Anlage in `test/mutations/` — per Bestandskonvention unbewacht durch
  `make mutate`; Rot-Beleg („rot an entferntem set -m") ist Commit-Aussage
  (`367b62bf`).
- **LP2-F4-Grenze** (Gleich-Wache gegen nachgebauten Vorgänger-Stand) —
  Review-Übergabe am Ort benannt, kein Block.
- **Grenze der Messung:** ein Vollauf-Einschub der Auswahl (`make
  mutate-ausselection`-Vollsweep am 61-Fall-Satz) fuhr nicht bei mir — der
  CI-Vollsweep läuft nightly; meine 8,74-s-Messung gilt dem Urteil-Pfad.

## Gesamtverdikt

**Bestätigt** — alle drei Liefer-Punkte mit je Beleg am Code und am
CI-Mutationslauf (61/61, `Urteil: gruen`), Gates Exit 0 am Tip; zwei benannte
Grenzen (Tip-Commit unmutiert, `set -m` ohne Mutations-Fall) an den Planner als
Closure-Vorbedingung-Empfehlung übergeben, kein Verifikations-Befund der
Liefer-Punkte.
