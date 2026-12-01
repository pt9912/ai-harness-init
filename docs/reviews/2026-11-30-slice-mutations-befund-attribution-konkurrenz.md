# Review-Report — slice-mutations-befund-attribution-konkurrenz

Diff: `4179982f..3f715cbd` (Arbeitszug, auf Zweig `attribution`, HEAD `d8def5f2` inkl. Keys-Ablage `d8def5f2`).
Urteilsgrundlage: `.harness/skills/reviewer.md` v2.3.0, Plan
`docs/plan/planning/in-progress/slice-mutations-befund-attribution-konkurrenz.md` (Arbeitsbaum
`/Development/ai-harness-init-attribution`). Fingerprint: 2026-11-30, Reviewer-Lauf (frischer Kontext).

## Summary

**Findings: 0 HIGH · 1 MEDIUM · 2 INFO.**

Der Zahn der Lieferung ist echt und exklusiv bindend: der Attributions-Entzug (Fall-895-sed)
färbt an genau den zwei Befund-Wachen rot (4 von 6 Block-Wachen bleiben grün), der
Fingerprint-Entzug an genau der Fingerprint-Wache. Der MEDIUM-Befund sitzt an der Form-Nennung
des Fingerprints: `pgrep -f 'mutate\.sh'` hält `mutate.sh` per Teilzeichenkette ohne Grenze in
der ganzen Kommandozeile — am Reviewer-Host gemessen meldete der Fingerprint 17 PIDs als
„zweiter Mutations-Treiber“, darunter Warteschleifen-Beobachter vergangener Läufe und
Fremd-Lese-Prozesse, und im Fall-Iso-Lauf las ein solcher Befund die Konkurrenz-Klasse ohne
jeden echten Treiber.

## Findings

### F-1 MEDIUM — Fingerprint per Teilzeichenkette: Fremd-Prozesse lesen als „Konkurrenz-Treiber“

- `kategorie`: MEDIUM
- `quelle`: `AGENTS.md` §3.6 (Skill-Zeile „Zugehörigkeit per Teilzeichenkette statt per Grenze“);
  `harness/sensors/mutate.md` §Attribution Grenze
- `pfad`: `harness/tools/mutate.sh:601` (`done < <(pgrep -f 'mutate\.sh' 2>/dev/null || true)`);
  Form-Nennung `mutate.sh:604-606` (Warnung) und `mutate.sh:1200-1203` (Attribution)
- `befund`: Das Muster hält `mutate.sh` in der ganzen Kommandozeile ohne Grenze davor und danach.
  Proben am Reviewer-Host (Kopie `/tmp/rev-probe`): (a) `konkurrenz_pruefen` meldete 17 PIDs als
  „ein zweiter Mutations-Treiber faehrt auf diesem Host“ — `/proc/<pid>/cmdline` der Treffer
  sind Warteschleifen-Beobachter vergangener Läufe (`until ! pgrep -f 'harness/tools/mutate.sh'
  >/dev/null; do sleep 10; done …`) und kein Treiber; (b) ein `tail -f …/beobachtete-mutate.sh`
  als einzige Konkurrenz: der Fall-Befund las die Konkurrenz-Klasse
  („Konkurrenz-Klasse: ein zweiter Mutations-Treiber war bei Lauf-Start auf diesem Host aktiv;
  der Befund liest die Konkurrenz statt dem geprueften Baum“). Die Form behauptet einen Treiber,
  obwohl nur ein Fremd-Prozess las; die Sensor-Doku nennt als Grenze „Umgebung, nicht Ursache“
  (`mutate.md:186`) und das `/proc`-Fenster (`mutate.md:193`), nicht die false-positive-Form des
  Fingerprints selbst.
- `verifizierbar`: ja — eine Wache-Form „Fingerprint gegen einen Nicht-Treiber mit
  `mutate.sh`-Kommandozeile“ (oder Grenze in der Sensor-Doku ergänzen); die Probenkommandos
  stehen unter `/tmp/rev-probe/fp-probe.sh`, Ausgaben im Beleg-Anhang.
- `klasse`: „Fingerprint per Teilzeichenkette: Fremd-Prozess liest als Konkurrenz-Treiber“

### F-2 INFO — Reichweite endet am Fall-Befund; der Vorlauf-Abbruch der Herkunft liest weiter den Baum-Verdikt

- `kategorie`: INFO (dokumentationswürdig, undokumentierte Annahme)
- `quelle`: Maintainability (Plan §1 Herkunft gegen LP2-Reichweite)
- `pfad`: `harness/tools/mutate.sh:2237-2248` (Grün-Vorlauf-Abbruch, unverändert) gegen
  `harness/tools/mutate.sh:1199-1203` (Attribution nur im falscher-Grund-Zweig von `run_case`)
- `befund`: Die drei Herkunft-Anläufe brachen am Grün-Vorlauf (Verdikt „AUSGANG BAUM“); dieser
  Abbruch liest die Markierung nicht — unter Konkurrenz wiederholt er sich in der alten
  Baum-Form, die Konkurrenz-Klasse trägt nur den Fall-Befund. Das ist plan-getreu (LP2 nennt
  den Fall-Befund), aber die Sensor-Doku §Attribution benennt die Reichweite über die Stufen
  („Befund an einer Test-Stufe liest die Klasse nicht mit“), nicht die Vorlauf-Abbruch-Grenze;
  jenseits der Warnung von LP1 bleibt der Herkunfts-Befund unbezeichnet.
- `verifizierbar`: nein (Reichweiten-Annahme in Doku/Doku-Grenze)
- `klasse`: „Konkurrenz-Attribution endet am Fall-Befund; der Vorlauf-Abbruch der Herkunft
  bleibt Baum-Verdikt“

### F-3 INFO — Plan-Text bricht mitten im Satz

- `kategorie`: INFO
- `quelle`: Maintainability
- `pfad`: `docs/plan/planning/in-progress/slice-mutations-befund-attribution-konkurrenz.md:44`
- `befund`: Der Herkunft-Absatz bricht in der Schlussfolgerung
  („… der Befund ist damit weder kopie- noch Die Attribution liest heute nur …“) — die Aussage
  der ausgeschöpften Hypothese ist unlesbar. Nicht Teil des Diffs; die Verifikation liest
  dieselbe Lücke.
- `verifizierbar`: nein
- `klasse`: „Plan-Text bricht im Satz“

## Geprüft, ohne Befund

- **Exit-Mapping (Exit 2/4/130 bleibt getrennt):** `konkurrenz_pruefen` markiert ohne Bruch
  (kein `exit`, `mutate.sh:589-610`); Wache 2 misst am gebrochenen Carrier Exit 4 ohne
  Markierung — im Block-Under-Mutation-Lauf grün. Attributions-Zug verlängert nur den
  Meldungstext, kein Abbruch-Zweig berührt.
- **je-fall-Stempel-Semantik (ADR-0116 F4):** `report_fail` schreibt die unveränderte
  BEFUND-Form (`mutate.sh:757-761`); die Stempel-Lesung trennt Name (`[^[:space:]]+`) vom
  Grund (`mutate.sh:1614-1615`) — der erweiterte Grund liest nicht in den Fall-Namen.
- **Konsum-Lesung:** die `mutate: Warnung —`-Zeilen fallen in der Stempel-Lesung an den
  `^mutate:`-Skip (`mutate.sh:1667-1672`; `re_host` verlangt verankert `ok|BEFUND` nach
  dem Präfix, `mutate.sh:1614`) und in der Auswahl-/Konsum-Zug-Lesung an die verankerten
  `ok|BEFUND`-Formen (`harness/tools/mutate-auswahl.sh:392-393`) — gelesen, kein Befund.
- **MR-071/MR-090 am Fall 895:** Anker `if konkurrenz_attribution "$verify"; then` genau
  einmal (`grep -c` → 1), `# files:`/`# verify:`/`# expect:` je 1; der sed-Entzug griff in
  der Kopie (`if false; then`, Zeile 1200) und färbte rot — Anlage misst gegen den
  Quell-Bestand, Fall liegt am Arbeitszug-Commit.
- **Mitfärben (§3.6, beide Entzugs-Formen je /tmp-Kopie):** Fall-895-sed → rot an genau Wache
  full-smoke-Happy und smoke-Happy, 4 von 6 Block-Wachen grün; Fingerprint-Entzug
  (early-return) → rot an genau der Fingerprint-Wache. Suite-Bestand bindet die Meldungs-Form
  sonst nur über die Reichweite-Wache (3 `falscher Grund`-Stellen in `test/mutate-driver.bats`,
  deren `! grep`-Negativ unter der erweiterten Meldung Bestand behält); gelesen über
  `grep -rn 'falscher Grund' test/ harness/`.
- **§3.7 je neuen Kopf:** die neuen Kommentare in `mutate.sh:110-124`, `589-620` und der
  Fall-Kopf von 895 tragen Zusage/Kopplung/Abgrenzung/Grenze mit `· seit
  slice-mutations-befund-attribution-konkurrenz`-Anker — gelesen, kein Befund.
- **Plan-Treue LP1/LP2/LP3:** Fingerprint je Lauf-Start nach dem Carrier-Vorabzug
  (`mutate.sh:2577-2583`), Warnung je Lock-Meldungs-Form ohne Abbruch; Reichweite smoke/
  full-smoke je Wache 5/6 gemessen (Baum-Verdikt ohne Markierung unverändert; Test-Stufen
  lesen nicht mit); je-fall-Stempel unberührt; Sensor-Doku trägt Klasse, „Umgebung, nicht
  Ursache“-Grenze und `/proc`-Fenster (`mutate.md:186`, `:193`) — ohne die F-1-Form.

## Beleg-Anhang (Proben, je /tmp-Kopie — kein Rest im Baum)

Alle Proben unter `/tmp/rev-probe` bzw. `/tmp/revcopy` (Kopie von `harness/`, `test/`; Scratchpad).

1. **Fingerprint-Anatomie (F-1):** `bash /tmp/rev-probe/fp-probe.sh`
   - S1 (nur Fingerprint, zwei Fremd-Prozesse): „Warnung — aktive Konkurrenz: … ein zweiter
     Mutations-Treiber faehrt auf diesem Host (PID 135661 155922 257340 886377 1130929 1268793
     1271196 1274168 1347495 1347496 1347502 2493474 3947910 3949480 3953825 4082665 4095076).“
     PID-Verifikation: `/proc/135661/cmdline` =
     `… && eval 'until ! pgrep -f '"'"'harness/tools/mutate.sh'"'"' >/dev/null; do sleep 10; done …'`
     — eine Warteschleife vergangener Läufe, kein Treiber; `/proc/3947910/cmdline` dieselbe
     Form (`MUTATE_DONE`-Lesung). Beide trugen die Konkurrenz-Markierung.
   - S2 (ein `tail -f …/beobachtete-mutate.sh`-Fremd-Prozess + Fall-Iso-Lauf, `# verify:
     full-smoke`): `MARK[ 135661 … ]` und am echten Treiber
     `mutate: BEFUND  01-konkurrenz  rot, aber 'egal-kaputt' faellt nicht — falscher Grund —
     Konkurrenz-Klasse: ein zweiter Mutations-Treiber war bei Lauf-Start auf diesem Host aktiv;
     der Befund liest die Konkurrenz statt dem geprueften Baum` — die Klasse am Fall-Befund
     unter einem Nicht-Treiber-Fingerprint.
2. **Attributions-Entzug (Fall-895-sed) in `/tmp/revcopy`:**
   `sed -i 's,if konkurrenz_attribution "\$verify"; then,if false; then,' harness/tools/mutate.sh`
   + `bats --filter 'Konkurrenz' test/mutate-driver.bats` → `ok 1`, `ok 2`, `not ok 3`
   (full-smoke-Happy, Zeile 2029), `not ok 4` (smoke-Happy, Zeile 2038), `ok 5`, `ok 6`.
3. **Fingerprint-Entzug (early-return) in `/tmp/revcopy`:**
   `sed -i 's,^konkurrenz_pruefen() {,konkurrenz_pruefen() { return 0;,'` → `not ok 1`
   (Fingerprint-Happy, Zeile 2000), `ok 2-6`.

Kein Push, kein Merge, kein Closure, kein Rest im Baum.
