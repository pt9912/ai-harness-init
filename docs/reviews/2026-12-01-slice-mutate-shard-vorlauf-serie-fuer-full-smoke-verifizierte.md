# Review — slice-mutate-shard-vorlauf-serie-fuer-full-smoke-verifizierte

**Datum:** 2026-12-01 · **Reviewer:** Reviewer-Lauf (Modul 10, frischer Kontext)
**Diff:** `git diff d9113ab0..de3d3e5d -- '!*.key'` · Arbeitszug `8650398f` (Treiber-Heal), Keys-Zug `de3d3e5d` (Ablage)
**Plan:** `docs/plan/planning/in-progress/slice-mutate-shard-vorlauf-serie-fuer-full-smoke-verifizierte.md`
**Bezüge:** [ADR-0116](../../docs/plan/adr/0116-mutations-rot-stempel-je-fall.md) Festlegung 4 · [MR-091](../../harness/conventions/MR-091-mutations-faelle-eines-slice-ab-neun-ueber-einen-ci-branch.md) Setzung 1/2 · [LH-QA-02](../../spec/lastenheft.md) · ADR-0120-Schnitt (Architect-Übergabe)

---

## Findings

### MEDIUM-1 — Sensor-Text nennt engere Reichweite als der Treiber fährt (Narrow-Target-Ausschluss)

- **kategorie:** MEDIUM
- **quelle:** Maintainability · [LH-QA-02](../../spec/lastenheft.md) (Beschreibung der Messmethode)
- **pfad:** `harness/sensors/mutate.md:277-285` gegen `harness/tools/mutate.sh:2276`
- **befund:** Der Absatz über die Fälle ohne Narrow-Target trägt den neuen je-Fall-Voll-Vorlauf
  der Stufe `full-smoke` innerhalb der Reichweite „Fälle ohne Narrow-Target … und Erwartungen,
  die keinen einzelnen Namen tragen“ — der Code fährt den Voll-Vorlauf je Fall aber unabhängig
  vom Narrow-Target (`if [ "$mode" = "full-smoke" ]`, ohne narrow-Bedingung). Die Mehrheit der 65
  `verify: full-smoke`-Fälle trägt ein einzelnes `# expect:`-Namen (z. B. Fall 305) und fällt
  demnach unter die Narrow-Form, die [ADR-0120](../../docs/plan/adr/0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md)
  Festlegung 2 am benannten Wächter trägt — für sie fährt der Treiber jetzt zusätzlich je Fall
  einen Voll-Vorlauf (~431 s gemessen, Fall 305), der vorher null `make full-smoke`-Züge
  bedeutete. Der Absatz §CI-Branch derselben Datei (Zeile 615 f.) beschreibt dieselbe Spur
  stufenweit („je Fall der `verify:`-Stufe `full-smoke`“) — zwei Reichweiten im selben Text.
- **verifizierbar:** ja — Code-Zeile `mutate.sh:2276` gegen Fallkopf `test/mutations/305-rollenachse-ziel-verliert-rolle-fullsmoke.sh` (`# expect: FEHLER — Rollen-Typ fehlt`, `# verify: full-smoke`); Gegenprobe: ein Narrow-`full-smoke`-Fall zieht den per-case-Zweig vor der Narrow-Messung.
- **klasse:** Messmethode-Text nennt engere Reichweite als die fahrende Form (Reichweite-Doc-vs-Code)

### LOW-1 — Treiber-Befund liest am je-Fall-Record als „befund“ ohne Grund-Trennung

- **kategorie:** LOW
- **quelle:** [ADR-0107](../../docs/plan/adr/0107-die-mutations-record-granularitaet-ist-je-fall.md) Festlegung 1 (je Sweep-Lauf eine Urteils-Zeile) · [ADR-0116](../../docs/plan/adr/0116-mutations-rot-stempel-je-fall.md) Festlegung 4
- **pfad:** `harness/tools/mutate.sh:1527-1535` (`--stamp-records`, `form_str="befund"`) gegen `harness/tools/mutate.sh:2281-2284` (Treiber-Befund-Schreibung)
- **befund:** Ein Treiber-Befund („der Fall ist gegen seine Mutation NICHT gemessen“) liest an
  `--stamp-records` als denselben `befund`-Form-Zug wie ein gemessener Zahn-Befund; nur der
  Aufrufer-Option `--qualifikator infra` trennt die Klassen am Record, und kein Text im Diff
  bindet die Wahl (die Treiber-Befund-Zeile selbst lebt im Shard-Log-Artefakt mit
  3-tägiger Retention). Auf dem je-Fall-Record bleibt der Grund „Treiber“ nach Retention unlesbar.
- **verifizierbar:** ja — `grep -n 'qualifikator' harness/sensors/mutate.md` nennt die Option ohne
  Kopplung an die Treiber-Befund-Klasse.
- **klasse:** Befund-Form ohne Grund-Feld am Record (latente Wartungsfalle Form-Kopplung)

### INFO-1 — Plan §3 trägt die Job-Anordnung-Skizze nicht mehr; die Zusage trägt anders

- **kategorie:** INFO
- **quelle:** Plan §3 (Zeile „`mutate-branch.yml` — Job-Anordnung je Shard-Job (Vorlauf vor
  Konsum, serielles Strang-Budget)“)
- **pfad:** `.github/workflows/mutate-branch.yml:114-121`
- **befund:** Der Plan skizziert Vorlauf und Konsum als getrennte Job-Anordnung; der Diff trägt
  die Vorläufe in denselben `make mutate`-Aufruf („DER KONSUM-LAUF TRAEGT SEINE VORLAUFE
  SELBST“) — innerhalb der LP-1-Alternative „Vorlauf-Wiederholung“ und am selben Ort
  dokumentiert. Kein Failure-Szenario benannt — die Zusage (Konsum steht auf je-Fall-Vorlauf)
  trägt unverändert; die Abweichung von der Plan-Skizze steht nur hier.
- **verifizierbar:** nein (Doku-Abgleich)
- **klasse:** Plan-§3-Skizze abweichend implementiert, Zusage gleich, Abweichung undokumentiert am Plan

### INFO-2 — ADR-0120-Schnitt: je-Fall Stufen-Vorlauf über der Narrow-Form hinaus

- **kategorie:** INFO
- **quelle:** [ADR-0120](../../docs/plan/adr/0120-der-mutations-gruen-vorlauf-faehrt-die-basis-suite-einmal-je-lauf.md) Festlegung 2, §3.5-Bindung
- **pfad:** `harness/tools/mutate.sh:2263-2291`
- **befund:** ADR-0120 trägt den Vorlauf eines Narrow-Falls selbst am benannten Wächter und
  bindet über §3.5 Senkungen („fährt **weniger** je Fall“); der Diff fährt für die
  `full-smoke`-Stufe **mehr** je Fall — eine Verbreiterung, die §3.5 nicht bindet und keine
  ADR nötig macht. Der Implementer-Bericht übergibt den Schnitt ausdrücklich an den Architect;
  er ist damit deklariert, nicht still. Dieser Report hält die Übergabe sichtbar, damit der
  Architect-Lauf sie nicht an einer stillen Abweichung abarbeiten muss.
- **verifizierbar:** nein (Übergabe-Vermerk)
- **klasse:** Verhaltens-Verbreiterung am ADR-Schnitt als Architect-Übergabe deklariert

---

## Befund-Belege (Kommando → Ausgabe)

**Bruchprobe je Zahn — echtem Treiber auf `git clone --no-hardlinks`-Kopie unter /tmp
(`rev-bruch-902`), kein `MUTATE_FORCE`, kein Arbeitsbaum-Abbruch:**

1. Grün an HEAD `de3d3e5d`:
   `bats -f 'Voll-Vorlauf der full-smoke-Stufe|roter je-Fall-Vorlauf' test/mutate-driver.bats`
   → `ok 1 driver: der Voll-Vorlauf der full-smoke-Stufe faehrt JE FALL vor der Fall-Faerbe`
   / `ok 2 driver: ein roter je-Fall-Vorlauf liest als Treiber-Befund dieses Falls, ohne den
   Lauf zu brechen`
2. Fall 902 angewandt
   (`sed -i 's/= "full-smoke" \]/= "full-smoke-entzogen" ]/' harness/tools/mutate.sh`) →
   `not ok 1 … [[ "$n_calls" == "4" ]]' failed` (je-Fall-Form entzogen — richtiger Grund),
   Fall 2 mitgefärbt über die gemeinsame Stufen-Bedingung (struktureller Nebeneffekt, kein
   Exklusivitäts-Befund; Fall 903 färbt ausschließlich Fall 2).
3. Fall 903 angewandt
   (`sed -i 's/^          continue$/          abort_run; worker_done 1; return 1/'
   harness/tools/mutate.sh`) → `not ok 2 … '^mutate: BEFUND +02-vorlauf-rot( |$)' failed`
   (Lauf bricht statt je-Fall-Befund — richtiger Grund), Fall 1 grün.

**MR-071-Anker je gegen den Quell-Bestand:**
`grep -c '= "full-smoke" ]' harness/tools/mutate.sh` → **1**; `grep -c '^          continue$'`
→ **1** (Zeile 2286, der Treiber-Befund-Zweig). Fall-Köpfe `# files:`/`# expect:` tragen die
genannten Wächter; `# verify:` entfällt für beide wie im Bestand der bats-Wächter-Fälle.
Nummern frei: `ls test/mutations/ | sed 's/-.*//' | sort -n | uniq | tail -5` → 899 900 901 902 903.

**Konsum-Lesung (gelesen, Form-Verfolgung):**
- `--stamp-records` (`mutate.sh:1467-1505`): `re_fall='^(ok|BEFUND)…Shard [0-9]+$'` liest die
  Treiber-Befund-Zeile als Fall-BEFUND mit Anhang `form befund`; unlesbare Zeile →
  `stamp_records_abbruch` (fail-closed), kein stiller Skip.
- `--stamp-keys` (`mutate.sh:1643-1712`): dieselbe Lesung; Namen-Klassen
  (`worker-N`/`vollstaendigkeit`/…) skippen lautlos, ein echter Fall-Name entzieht —
  fail-closed-Richtung je Nacht-Lauf, wie der Bericht nennt.
- `make mutate-branch SCHRITT=ergebnis` (`mutate-auswahl.sh:392-394`): `grep` auf
  `^mutate: BEFUND +$fall` im Shard-Log liest die Treiber-Befund-Zeile als `BEFUND <fall>
  Shard <i>` ins `mutate-ergebnis.txt` — das Fall-Urteil steht, die Treiber-Klasse bleibt
  im Shard-Log.

**Abbruch-Zähne des fauln Vorlaufs:** Fall 192 („ein Worker BRICHT AB, wenn sein Grün-Vorlauf
in SEINER Kopie rot ist“) fährt am Modus `test-go` (`test/mutate-driver.bats:712`) — von der
je-Fall-Spur nicht berührt; die 10-space-`continue`-Übereinstimmung ist eindeutig, Fall 903
bindet den je-Fall-Zweig. Der faul-Zweig der übrigen Stufen (`smoke`, `ci-lint`, `shell-lint`,
`mutate.sh:2296-2316`) unverändert.

**§3.2/§3.5:** kein `nolint`/`shellcheck disable` im Diff; keine Schwelle gesenkt — die Spur
breitet das Messen aus, der rote Vorlauf liest von Abbruch auf benannten Fall-Befund um
(dokumentiert am Sensor-Text mit `· seit`-Anker, Wächter 902/903, kein stiller Grün-Pfad: der
Fall trägt BEFUND statt ohne Ergebnis zu stehen, und ein Konsum, der die Zeile nicht liest,
bricht fail-closed).

**Workflow-Zug:** nur Kommentarzeilen (7 Einfügungen, alle `#`) — kein Verhalten;
`gates-passed-ci-lint.key` nach `8650398f` trägt die Verdrahtung.

---

## Negativbefunde (geprüft, ohne Befund)

- **Plan-Treue je-Fall-Vorlauf-Spur (LP 1):** geprüft — Vorlauf-Wiederholung je Fall vor der
  Färbe innerhalb desselben Laufs, wie Plan §1 Alternativen nennt; Wächter und Treiber-Form am
  echten Treiber gefahren (oben). Plan §3 Job-Skizze: INFO-1.
- **Konsum-Vertrag als Fall-BEFUND statt „kein Ergebnis im Log“:** geprüft am Quellpfad —
  `status.$idx` trägt dieselbe 5-Feld-Form mit `BEFUND`; `merge_report`
  (`mutate.sh:2408-2447`) zählt sie als Ergebnis, kein zweites Urteils-Form-Par.
- **Abbruch-Zähne/Verdünnung:** geprüft — Fall 192 unberührt (Modus `test-go`), Anchors
  eindeutig, `mutate-greift`-Ablage-Schlüssel nach `8650398f` committet (`de3d3e5d`).
- **§3.7 je neuen Kopf:** geprüft — Kommentar-Böcke im Diff tragen Zusage/Grenze mit
  Sensor-Verweis und `· seit`-Anker; kein Chronik- oder Fund-Kennungs-Träger im Kopf.
- **Mutations-Fall-Anlage (MR-071/MR-090):** geprüft — Anker je einmalig im Quell-Bestand,
  `mutate-greift`-Schlüssel nach `8650398f` committet (887/887 laut Ablage-Schlüssel).

## Nicht gefahren

- Die `make mutate`-Probleme am echten Bestand (66-Fall-Auswahl je CI-Branch, Fall 305 je Fall
  ~431 s, LP-2-Nachbelegung 897/900) sind CI-/Host-Zeitdokumente der Implementation — hier
  nicht wiederholt; Bruchprobe des Falls 902/903 am echten Treiber dagegen gefahren (oben).
- `make gates` an HEAD: fast-Pfad-Skip je je-check-Schlüsselsatz der Ablage `de3d3e5d`
  (ADR-0099/ADR-0108), Exit 0 — die Einzeln-Checks sind hier nicht erneut gefahren; die zwei
  neuen Treiber-Wächter sind es, am realen Treiber in beiden Richtungen.
