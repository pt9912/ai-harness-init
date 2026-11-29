# Slice slice-ci-stempel-eingecheckt-v1: Die CI trägt die eingecheckten Stempel (Implementation [`ADR-0111`](../../adr/0111-ci-stempel-eingecheckt-committed-je-check-keys.md) Festlegung 6)

**Lifecycle:** Der Zustand dieses Slice ist das Verzeichnis, in dem diese
Datei liegt — eines von `open/`, `next/`, `in-progress/`, `done/`. Er
wechselt nur durch `git mv`, siehe
Baseline-Regelwerk `modul-05-planning-harness.md` §Lifecycle als State Machine.
Übernimmt ein anderer Slice den Gegenstand oder entfällt er, geht diese Datei
aus `open/` oder `next/` nach `done/` — §7 nennt in der Zeile `Gegenstand:`
Kennung oder Grund, die Liefer-Punkte der DoD bleiben leer
(§Ein Slice, dessen Gegenstand ein anderer übernimmt).

**Welle:** ohne Welle ([`MR-037`](../../../../harness/conventions.md#mr-037--wellenlose-arbeit-ist-jetzt-baseline-default-ihr-auslöser-test-ist-neu-gefasst):
der Baseline-Test ist das *Mehr* — eine beobachtbare Closure-Bedingung, die
mehr beobachtet als die DoD dieses Slice; es gibt keine, der Closure-Trigger
unten wäre die Abschrift der eigenen DoD). Wellenlose Arbeit erscheint nicht
in der Roadmap (Baseline-Regelwerk `modul-06-roadmap.md` §Wann Arbeit eine
Welle braucht).

**Bezug:**
[`ADR-0111`](../../adr/0111-ci-stempel-eingecheckt-committed-je-check-keys.md)
(`Accepted`, `a23e4a06` — die bindende Fassung, deren Festlegung 6 diese
Implementations-Skizze bestellt: gitignore-Umstellung — Festlegung 1,
Frisch-Rechnung gegen Transport, Skip nur auf main — Festlegung 2,
Gesamt-Dateien gitignored — Festlegung 3, E2E-Stempel-Feld — Festlegung 4,
`make` committiert nicht — Festlegung 5, dieses Slice — Festlegung 6),
[`ADR-0108`](../../adr/0108-stempel-synthese-je-check-pruefgegenstand.md)
(deren Festlegung 3 — der CI-Satz — durch
[`ADR-0111`](../../adr/0111-ci-stempel-eingecheckt-committed-je-check-keys.md)
revidiert ist; ihre
übrigen Festlegungen und Zusagen bleiben unberührt),
[`ADR-0103`](../../adr/0103-mutations-records-nach-harness-stamp-mutate-und-die-hash-ausnahme.md)
(die Hash-Ausnahme-Form, die
[`harness/tools/working-tree-hash.sh`](../../../../harness/tools/working-tree-hash.sh)
um die zwei committeten Ablage-Klassen wächst),
[`ADR-0083`](../../adr/0083-handoff-gate-bindet-an-den-commit-nicht-an-jedes-turn-ende.md)
(der Stop-Hook deckt das Turn-Ende am Host; die CI braucht keinen Schreiber),
[`ADR-0035`](../../adr/0035-beleg-statt-lauf-und-die-bezugsmenge-des-schluessels.md)
(eine Definition, derselbe Satzerzeuger auf dem Runner — kein zweiter Maßstab),
[`MR-003`](../../../../harness/conventions.md#mr-003--härtung-inhaltsbasierter-nachweis-und-sub-shell-prüfung)
(die CI ist dort das Netz — die Workflows werden am CI-Lauf selbst belegt),
[`MR-017`](../../../../harness/conventions.md#mr-017--default-regel-für-emittierte-prüfbereiche-fail-closed),
[`MR-071`](../../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand)/
[`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit)
(Anlage-Disziplin der drei neuen Mutations-Fälle).

**Berührte Spec-Stellen:** `—` — die Entscheidung trägt die Prozess-ADR;
[`ADR-0108`](../../adr/0108-stempel-synthese-je-check-pruefgegenstand.md) §5
(beobachtbar an der ADR-Index-Zelle: „revidiert durch
[`ADR-0111`](../../adr/0111-ci-stempel-eingecheckt-committed-je-check-keys.md)"). Der Verweis
zeigt **aufwärts**: Die Spec nennt diesen Slice nie.

**Verantwortlich:** pt9912

**Autor:** pt9912 (Rolle Planner, je [`ADR-0111`](../../adr/0111-ci-stempel-eingecheckt-committed-je-check-keys.md)
Festlegung 6, Architektur-Zug `a23e4a06`). **Datum:** 2026-11-28.

---

## 1. Ziel und Abgrenzung

**Ziel:** die Implementation von [`ADR-0111`](../../adr/0111-ci-stempel-eingecheckt-committed-je-check-keys.md)
Festlegung 6 — die CI trägt die eingecheckten Stempel: je-Check-Keys und der
E2E-Stempel reisen mit dem Klon, der push-`main`-Job fährt je Push die
Drift-Menge über unverändertes `make gates` statt voll, die
`pull_request`-Jobs fahren erzwungen voll. Drei Liefer-Punkte, je zwei
Schichten (Harness-Mechanik + CI-Form), je der Festlegung-6-Skizze.

**Ausdrücklich NICHT in diesem Slice** — je Punkt mit Begründung:

- *(Bestand bleibt bewusst stehen.)* Die zwei Gesamt-Dateien
  `.harness/state/gates-passed.diffsha` und `.harness/state/gates-passed.head`
  bleiben gitignored — kein Nachzug in die committed Welt
  ([`ADR-0111`](../../adr/0111-ci-stempel-eingecheckt-committed-je-check-keys.md)
  Festlegung 3); der Stop-Hook deckt das Turn-Ende am Host unverändert.
- *(Es wäre ein anderer Vorgang.)* `make` committet nicht — das Rezept läuft
  auch in CI- und E2E-tmp-Kontexten mit Read-only-Annahmen; ein
  self-committendes make-Target bricht den Turn-Ende-Fluss des Stop-Hooks
  ([`ADR-0111`](../../adr/0111-ci-stempel-eingecheckt-committed-je-check-keys.md)
  Festlegung 5 und Kontext zur verworfenen Alternative).
- *(Schicht-Abgrenzung.)* Die [`ADR-0108`](../../adr/0108-stempel-synthese-je-check-pruefgegenstand.md)-Fitness-Wächter
  (gates-fastpfad, Kante) bleiben unverändert und greifen weiter
  (Festlegung 6, letzter Satz); die Tafel-Mengen selbst werden hier nicht
  umgeschnitten.

## 2. Definition of Done

- [x] **Liefer-Punkt 1:** die **gitignore-Umstellung** — der
      `.harness/state/`-Eintrag in der Pflicht-Form mit zwei Ausnahme-Blöcken
      (`/.harness/state/*` plus `!.harness/state/gates-passed-*.key` und
      `!.harness/state/full-smoke-passed.key`,
      [`ADR-0111`](../../adr/0111-ci-stempel-eingecheckt-committed-je-check-keys.md)
      Festlegung 1/4); der Kopfkommentar der alten Form (*„Harness-Laufzustand
      (lokal — NUR state/)"*) ist an die committete Form angepasst; die
      committeten Ablage-Klassen tragen die deklarierte Hash-Ausnahme in
      [`harness/tools/working-tree-hash.sh`](../../../../harness/tools/working-tree-hash.sh)
      ([`ADR-0103`](../../adr/0103-mutations-records-nach-harness-stamp-mutate-und-die-hash-ausnahme.md) Festlegung 2-Form, sichtbarer Ort im Skriptkopf, fail-closed
      für nicht deklarierten committeten Inhalt unter `.harness/state/`); der
      Wächter (bats) hält die check-ignore-Formen je Klasse und die
      fail-closed-Form. Dazu der Mutations-Fall: die gitignore-Ausnahme fällt
      still weg → Wächter rot
      ([`MR-071`](../../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand)/[`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit)).

  Beleg: je `888b1867`; die heutige Form steht je [ADR-0113](../../adr/0113-der-e2e-stempel-wird-je-variante-gestempelt.md) Festlegung 5
  (`!.harness/state/gates-passed-*.key`, `!.harness/state/full-smoke-passed-*.key`);
  Hash-Ausnahme fail-closed je Negativbefund-Prüfung des Review-Reports
  (Grenz-Sonden fail-closed, deklarierte Klassen decken exakt); Anlage 821
  (gitignore-Ausnahme fällt still weg → Wächter rot), Fall 791 umgeankert.
- [x] **Liefer-Punkt 2:** die **CI-Fassung der gates-Kante** — der
      push-`main`-Job konsultiert die transportierten Keys über unverändertes
      `make gates` (der Fast-Pfad greift am frischen Klon durch die
      committeten Keys von selbst), die `pull_request`-Jobs fahren
      `GATES_FORCE=1` voll; der Wächter einer frischen-Klon-Konsultation
      (SKIP und Teildrift über dem committeten Satz); die Workflows werden
      am CI-Lauf selbst belegt (die CI ist dort das Netz,
      [`MR-003`](../../../../harness/conventions.md#mr-003--härtung-inhaltsbasierter-nachweis-und-sub-shell-prüfung)-Form).
      Dazu der Mutations-Fall: der Transport-Key wird in der Klassifikation
      still nicht mehr konsultiert → Wächter rot am benannten Grund.

  Beleg: Verdrahtung je `227c24b5`, Anlage 822; der frisch-gedeckte Stand
  SKIPpt voll vom Klon — Log-Zeile „gates: SKIP — der je-Check-Stempel deckt
  den vollständigen Satz" je push-main-Lauf an `956c76d4` —, ein
  Teildrift-Stand fährt die Drift-Menge frisch je push-main-Lauf an
  `883b8ba4`; die `pull_request`-Jobs fahren `GATES_FORCE=1` voll.
- [x] **Liefer-Punkt 3:** der **E2E-Stempel** — der Schreiber-Zug am
      [`harness/tools/full-smoke.sh`](../../../../harness/tools/full-smoke.sh)
      (die zwei Zeilen nach grünem Ende), der CI-Skip-Griff am E2E-Job (liest
      das eine Festlegung-4-Feld, vergleicht gegen den frischen Baum-Hash,
      fail-closed) und sein hermetischer Wächter. Dazu der Mutations-Fall:
      der E2E-Skip liest ein fremdes Feld oder einen falschen Baum-Hash →
      Wächter rot.

  Beleg: der E2E-Stempel reist als je-Varianten-Datei — 7 committete Keys je
  [ADR-0113](../../adr/0113-der-e2e-stempel-wird-je-variante-gestempelt.md) (Festlegung-4-Revision); CI-Skip-Griff je `227c24b5`, Anlage 823
  (dreimal je Emit-Fassung umgeankert, zuletzt je `bdfa8de6`); hermetische
  Wächter-Fälle je `test/ci-stempel-committed.bats`. LP1–LP3 von der
  Verifikation bestätigt; CI-Beleg: push-main-Lauf `46183497888` je HEAD
  `883b8ba4` vollgrün.

Regeln dieser Sektion: Baseline-Regelwerk `modul-05-planning-harness.md`
§Ziel-Form: Slice — **≤ 3 Liefer-Punkte**; Gate-Läufe und die Closure-Pflichten
zählen nicht mit.

- [x] `make gates` grün. — CI push-main-Lauf `46183497888` je HEAD `883b8ba4`
      vollgrün (gates · smoke · adr-immutable · full-smoke).
- [x] Review durchgeführt, Report unter `docs/reviews/` liegt vor
      (`../../../reviews/2026-11-28-slice-ci-stempel-eingecheckt-v1.md`)
      — 0 HIGH / 0 MEDIUM / 4 LOW / 1 INFO, merge-blockierend nein;
      kein Self-Review (Modul 8).
- [x] Doku-Update, falls ein öffentlicher Vertrag berührt ist. — je
      `17e8622c` (harness/README-Sensors-Zellen, je [ADR-0111](../../adr/0111-ci-stempel-eingecheckt-committed-je-check-keys.md)/[ADR-0113](../../adr/0113-der-e2e-stempel-wird-je-variante-gestempelt.md)).
- [x] Closure-Notiz mit Steering-Loop-Lerneintrag. — je §7, Inhalt-Commit
      dieses Slices.
- [x] Beobachtungs-Register (`../observations/`) fortgeschrieben —
      `evidence/`-Datei ergänzen, wo eine Beobachtung anfiel; keine
      Beobachtung anfallen ist ebenfalls eine Antwort und wird in §7
      notiert. — zwei Beleg-Dateien in vorhandene Einträge, keine neue
      Beobachtung angelegt (§7).
- [x] Jedes Risiko aus §6 trägt einen Ausgang (eingetreten / entfallen /
      weiter offen). — 2× entfallen, 2× weiter offen (§7).
- [x] Die drei Paarungen (Anker · Folge-Slice · Register) sind hier geprüft
      — Repo ohne Wellen-Betrieb, nach dem `git mv` (2026-11-28, Ergebnis
      je §7).

## 3. Plan (vor Code)

| Datei / Komponente | Änderungs-Art | Begründung |
|---|---|---|
| [`.gitignore`](../../../../.gitignore) | update | der `state`-Eintrag in der Pflicht-Form mit zwei Ausnahme-Blöcken, Kopfkommentar an die committete Form angepasst — LP 1 |
| [`harness/tools/working-tree-hash.sh`](../../../../harness/tools/working-tree-hash.sh) | update | die zwei committeten Ablage-Klassen als deklarierte Hash-Ausnahme, fail-closed je nicht deklariertem committetem state-Inhalt — LP 1 |
| `test/` (bats-Wächter, Name beim Implementer) | update/neu | check-ignore-Formen je Klasse und fail-closed-Form; SKIP- und Teildrift-Wächter der frischen-Klon-Konsultation; der hermetische E2E-Skip-Wächter — je LP |
| [`.github/workflows/ci.yml`](../../../../.github/workflows/ci.yml) | update | push-`main`-Job konsultiert die transportierten Keys, `pull_request`-Jobs `GATES_FORCE=1`, der E2E-Skip-Griff am E2E-Job — LP 2/LP 3 |
| [`harness/tools/full-smoke.sh`](../../../../harness/tools/full-smoke.sh) | update | der E2E-Stempel-Schreiber-Zug: die zwei Zeilen nach grünem Ende — LP 3 |
| `test/mutations/<drei neue Fälle>` | neu | je LP einer: Transport-Key still nicht konsultiert · E2E-Skip fremdes Feld/falscher Baum-Hash · gitignore-Ausnahme fällt still weg — Anlage je [`MR-071`](../../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand)/[`MR-090`](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit) |

## 4. Trigger

**Start** (`next` → `in-progress`): [`ADR-0111`](../../adr/0111-ci-stempel-eingecheckt-committed-je-check-keys.md)
ist `Accepted` (beobachtbar an der Status-Zeile und der ADR-Index-Zelle von
[`ADR-0108`](../../adr/0108-stempel-synthese-je-check-pruefgegenstand.md) —
„revidiert durch [`ADR-0111`](../../adr/0111-ci-stempel-eingecheckt-committed-je-check-keys.md)"). Ein weiterer Architektur-Zug braucht es davor
nicht: die Fassung trägt die ADR selbst (Festlegungen 1–6).

**Rückführungen — vorab benennen:**

- `in-progress` → `next` (zu groß, zurück zur Zerlegung): gerät der
  Stop-Hook-Edit, die Gesamt-Dateien als committete Klasse oder ein
  Tafel-Mengen-Schnitt in den Umfang — alle drei sind in §1 ausdrücklich
  ausgeschlossen.
- `in-progress` → `open` (blockiert — Carveout?): der Fast-Pfad greift am
  frischen Klon trotz committeter Keys nicht, oder der
  `working-tree-hash.sh`-Edit braucht eine zweite Ausnahme-Klasse neben der
  Festlegung-1-Form — dann geht die Frage an den Architect, bevor CI
  umgestellt wird.

## 5. Closure-Trigger

DoD (§2) vollständig, und die Fitness-Zeilen von
[`ADR-0111`](../../adr/0111-ci-stempel-eingecheckt-committed-je-check-keys.md)
§Fitness Function sind gezeigt: der CI-Push-Lauf am frischen Klon SKIPpt/
fährt die Drift-Menge über die transportierten Keys, der E2E-Skip liest das
Festlegung-4-Feld und vergleicht gegen den frischen Baum-Hash, die drei
Mutations-Fälle färben an ihren benannten Gründen rot, und die committete
Klasse rotiert keinen Baum-Hash und keinen Key. Zusätzlich: Closure-Notiz mit
Lerneintrag geschrieben.

## 6. Risiken und offene Punkte

- **Ein Push mit vergessenen Keys fährt mehr als nötig** — die
  fail-closed-Richtung, bezahlt in Minuten, nicht in Behauptungen
  ([`ADR-0111`](../../adr/0111-ci-stempel-eingecheckt-committed-je-check-keys.md)
  §Verglichene Alternativen F). — **Ausgang:** *entfallen* mit Grund — der
  Preis ist der gewählte, der rot färbt statt still zu Skippen: ein Push
  ohne (frisch gedeckte) Keys fährt voll, nicht leer (belegt je
  `pull_request`-Zwang `GATES_FORCE=1` und der SKIP-Meldung mit benanntem
  Rest).
- **Die Schreiber-Ketten-Integrität am main-Push bleibt benannt** (Runner-
  und Netz-Fassung) — Rest aus Festlegungen 2 und 4 der ADR. — **Ausgang:**
  *weiter offen* — benannt, nicht geschlossen, und gezielt nicht
  „entfallen“: der CI-Mutations-Ausfall je Lauf `46158137040` und der offene
  Fall je `slice-traeger-tag-nachzug-untergrenze-v1` brechen die
  Entfallen-Form; gezählt je Register
  `BEO-ALL/runner-toolchain-liegt-ausserhalb-jedes-repo-pins`; Träger die
  Re-Evaluierungs-Trigger 1/3 der
  [`ADR-0111`](../../adr/0111-ci-stempel-eingecheckt-committed-je-check-keys.md);
  greift der Fall real, Re-Evaluierung der ADR, nicht ein stiller Edit.
- **Die `varianten`-Lesart des E2E-Stempels** — [`ADR-0111`](../../adr/0111-ci-stempel-eingecheckt-committed-je-check-keys.md)
  Festlegung 4 nennt „die Anzahl der E2E-Varianten", keine Zählbasis; die
  implementierte Lesart (top-level Zusagen-Zeilen
  `^echo "full-smoke: OK —` des Abschnitts-Satzes, gezahlt am Skript-Inhalt)
  steht am Stempel-Schreiber-Kommentar
  ([`harness/tools/full-smoke.sh`](../../../../harness/tools/full-smoke.sh),
  der `Der E2E-Stempel`-Kommentar vor dem Schreiber-Zug). — **Ausgang:**
  *entfallen* — die Zählbasis-Frage trägt
  [ADR-0113](../../adr/0113-der-e2e-stempel-wird-je-variante-gestempelt.md)
  als Revision von Festlegung 4: die `varianten`-Zeile entfällt mit der
  einen Stempel-Datei, die Varianten-Menge steht als Tafel des
  Satzerzeugers; der schneidende Lauf ist derjenige von [`ADR-0113`](../../adr/0113-der-e2e-stempel-wird-je-variante-gestempelt.md), nicht
  dieser Slice.
- **Die Deckung der Tafel-Mengen auf CI-Runner-Fassungen** — die Runner- und
  Netz-Varianten der Werkzeuge können von der Host-Fassung abweichen; der
  Transport-Key rechnet gegen denselben Satzerzeuger am Runner
  ([`ADR-0108`](../../adr/0108-stempel-synthese-je-check-pruefgegenstand.md)
  Festlegungen 2/3). — **Ausgang:** *weiter offen* — der Träger steht in den
  Re-Evaluierungs-Trigger 1/2 der
  [`ADR-0111`](../../adr/0111-ci-stempel-eingecheckt-committed-je-check-keys.md)
  (Tafel-Lesung und Runner-Verdikt), nicht in diesem Slice; gezählt je
  Register `BEO-ALL/runner-toolchain-liegt-ausserhalb-jedes-repo-pins`
  (derselbe Vorgang wie Risiko 2).

## 7. Closure-Notiz

<!-- BEDIENHINWEIS — keine Norm; faellt beim Kopieren weg (README.md
§Verwendung, Schritt 5) und darf deshalb nichts Tragendes halten. Reihenfolge:
diese Sektion vor dem `git mv` nach done/ fuellen — einzige Ausnahme ist das
letzte DoD-Item in §2 (die Paarungen suchen in `done/`, also nach dem `git mv`).
Im Repo ohne Wellen-Betrieb braucht die Closure dadurch drei Commits: Inhalt,
`git mv`, Haekchen — das folgt aus der Hard Rule, es widerspricht ihr nicht. -->

Regeln dieser Sektion: Baseline-Regelwerk `modul-06-roadmap.md`
§Das Beobachtungs-Register (vorhandene `BEO-<KUERZEL>/<slug>` **zitieren** statt neu
formulieren — sonst zählt das Register zwei Namen getrennt) ·
`grundlagen-traceability.md` §Herkunfts-Anker für Steering-Loop-Regeln. Ging
der Gegenstand an einen anderen Slice oder entfiel er, trägt diese Sektion die
Zeile `Gegenstand:` mit Kennung oder Grund und jedes Risiko aus §6 seinen
Ausgang; die Liefer-Punkte der DoD bleiben leer
(`modul-05-planning-harness.md` §Ein Slice, dessen Gegenstand ein anderer
übernimmt).

- **Was hat funktioniert:** Der transportierte Satz je Check — 13 committete
  je-Check-Keys — trägt die CI-Kante je Push über unverändertes `make gates`
  ([`ADR-0111`](../../adr/0111-ci-stempel-eingecheckt-committed-je-check-keys.md)
  Festlegungen 1–3): Der frisch-gedeckte Stand SKIPpt voll vom Klon
  (Log-Zeile „gates: SKIP — der je-Check-Stempel deckt den vollständigen
  Satz", push-main-Lauf an `956c76d4`), ein Teildrift-Stand fährt die
  Drift-Menge frisch am selben Satzerzeuger (push-main-Lauf je `883b8ba4`).
  Der Beleg-Lauf je HEAD `883b8ba4` (`46183497888`) ist vollgrün über gates,
  smoke, adr-immutable und full-smoke — der E2E-Stempel reist je Variante
  als committete Datei (7 Keys, Fassung je
  [`ADR-0113`](../../adr/0113-der-e2e-stempel-wird-je-variante-gestempelt.md)),
  der E2E-Griff liest fail-closed gegen den frischen Baum-Hash. Die
  Mutations-Fälle färben an ihren benannten Gründen rot gegen die reale
  Quelle (821 gitignore-Ausnahme · 822 Transport-Key-Konsultation · 823
  E2E-Skip-Griff · 832/834 je Nachfolger-Slice) — Anlage-Disziplin je
  [MR-071](../../../../harness/conventions.md#mr-071--die-fall-anlage-misst-ihre-sed-muster-gegen-den-quell-bestand)/[MR-090](../../../../harness/conventions.md#mr-090--ein-sensor-hält-den-anker-eines-mutations-falls-am-commit). Verifikation bestätigt LP1–LP3; Review 0 HIGH /
  0 MEDIUM.
- **Was ging anders als geplant:** Zwei Züge: (a) Die Festlegung-4-Fassung
  der Skizze — ein Ein-Schlüssel-E2E-Stempel mit `varianten`-Zähler — ist je
  [`ADR-0113`](../../adr/0113-der-e2e-stempel-wird-je-variante-gestempelt.md)
  revidiert: je-Varianten-Stempel statt dem einen Feld; Plan §3 trägt die
  Form je Nachzug (`9ec2020d`). (b) Mutations-Fall 823 bindet denselben
  Wächter und dieselbe Quell-Stelle wie Fall 832 (Review F-2) — er wurde je
  Emit-Fassung dreimal umgeankert (`227c24b5`, zuletzt je `bdfa8de6` auf den
  heutigen Konsum); eine Rücknahme verträgt der zuständige Zug, sie ist
  nicht Angelegenheit dieser Closure. Dazu der Beleg-Weg: der vollgrüne
  push-main-Lauf kam erst über zwei Infra-Naht-Läufe (`46180232824`,
  `46181905066`), und drei Commits des Slices tragen die Kennung falsch
  geschrieben — `eintecheckt` statt `eingecheckt` (je `ef999aa0`,
  `7c490012`, `c64de92a`; Review F-4): beide Commit-Wächter halten
  Anwesenheit einer Kennung, nicht ihre Auflösung.
- **Steering-Loop-Eintrag:** benannte Lücke, gezählt statt verkörpert — die
  F-1-Naht des Review (§Fitness Function von
  [`ADR-0111`](../../adr/0111-ci-stempel-eingecheckt-committed-je-check-keys.md)
  nennt `test/ci-stempel-committed.bats` als Träger der SKIP-/Teildrift-
  Klassifikation; Träger ist das unveränderte `test/gates-fastpfad.bats`
  nebst dem realen CI-Lauf) zählt je bestehendem Register-Eintrag
  [`fitness-zeile-einer-angenommenen-adr-ist-nach-dem-vertrag-tot`](../observations/BEO-ALL/fitness-zeile-einer-angenommenen-adr-ist-nach-dem-vertrag-tot/observation.md)
  — jetzt 2 Belege, `offen`. Kein Zielort, kein `liegt in`: die ADR steht ab
  `Accepted` unveränderlich (AGENTS.md §3.4), die Naht bleibt benannt, bis
  ein Folge-ADR sie nennt. Nichts hat 3× erreicht; nichts wird hier
  verkörpert.
- **Beobachtungs-Register (`../observations/`):** zwei berührte Einträge, je
  eine Beleg-Datei neu —
  [`fitness-zeile-einer-angenommenen-adr-ist-nach-dem-vertrag-tot`](../observations/BEO-ALL/fitness-zeile-einer-angenommenen-adr-ist-nach-dem-vertrag-tot/observation.md)
  (der F-1-Fund) und
  [`runner-toolchain-liegt-ausserhalb-jedes-repo-pins`](../observations/BEO-ALL/runner-toolchain-liegt-ausserhalb-jedes-repo-pins/observation.md)
  (der weiter-offen-Rest aus §6, Risiken 2 und 4 als ein Vorgang). Keine
  neue Beobachtung angelegt. Der §8-Treffer
  `mutate-cases-leakt-in-den-bats-gruen-vorlauf` fiel nicht an — keine
  Beleg-Datei dort; keine Treffer sonst an der berührten Ebene.
- **Folge-Slices:** keine.
- **Risiken aus §6:** je ein Ausgang, ausgeführt bei §6 — 1 *entfallen* (der
  fail-closed-Preis ist der gewählte) · 2 *weiter offen* → Register
  `runner-toolchain-liegt-ausserhalb-jedes-repo-pins` · 3 *entfallen*
  (Zählbasis je [ADR-0113](../../adr/0113-der-e2e-stempel-wird-je-variante-gestempelt.md)) · 4 *weiter offen* → Register
  `runner-toolchain-liegt-ausserhalb-jedes-repo-pins` (derselbe Vorgang wie
  Risiko 2).
- **Drei Paarungen:** geprüft am 2026-11-28, nach dem `git mv` — (a) Anker:
  kein Eintrag dieser Closure trägt `liegt in <Zielort>` (der Lerneintrag ist
  gezählt statt verkörpert), daher nichts zu prüfen. (b) Folge-Slice: keine
  genannt; die zwei weiter-offen-Ausgänge tragen die Re-Evaluierungs-Trigger
  1/2 bzw. 3 der
  [`ADR-0111`](../../adr/0111-ci-stempel-eingecheckt-committed-je-check-keys.md)
  (Trigger-Audit je Closure). (c) Register: die zwei berührten Verzeichnisse
  existieren mit nicht leerem `evidence/`
  (`BEO-ALL/fitness-zeile-einer-angenommenen-adr-ist-nach-dem-vertrag-tot`
  2 Belege, `BEO-ALL/runner-toolchain-liegt-ausserhalb-jedes-repo-pins` 2
  Belege) — zweite Hälfte: 1 Verzeichnis ohne Beleg, namentlich
  `BEO-ALL/einstiegs-datei-weicht-von-der-pflichtgliederung-ab`
  (`for d in docs/plan/planning/observations/BEO-ALL/*/; do n=$(ls
  "$d"evidence/*.md 2>/dev/null | wc -l); [ "$n" -eq 0 ] && echo "$d"; done`,
  [ADR-0069](../../adr/0069-beleglose-register-verzeichnisse-sind-ein-befund-der-paarung-keine-ausnahme.md)
  Festlegung 2) — nicht als getragen behauptet.

## 8. Sub-Area-Prüfungen und Modus-Begründung

Regeln dieser Sektion: Baseline-Regelwerk `modul-05-planning-harness.md`
§Ziel-Form: Sub-Area-Modus-Begründung — dort die zwei vorgelagerten
Schritte und die vier Pflichtkriterien (Konventionen-Dichte · Phase-Reife ·
Evidenz-/Diskrepanz-Risiko · Reconciliation-Aufwand), vier und nicht mehr.
Der Abschnitt selbst entfällt nie; bedingt ist allein der
Modus-Begründungsblock am Ende.

**Vorgelagert — Sub-Area-Wahl prüfen:** berührt sind `*` (gesamtes Repo,
Kürzel `ALL`, Modus-Deklaration
[`harness/conventions.md`](../../../../harness/conventions.md)
§Modus-Deklaration pro Sub-Area — CI-Workflows liegen in keinem Kürzel-Baum)
und `harness/tools/` (`TOOLS`) über
[`working-tree-hash.sh`](../../../../harness/tools/working-tree-hash.sh) und
[`full-smoke.sh`](../../../../harness/tools/full-smoke.sh) — die Schwelle
≥ 2 von 3 Achsen ist je erfüllt (Strukturregeln über den Adaptions-Block,
Phase-Reife Phase 5).

**Vorgelagert — offene Beobachtungen sichten:** Register gemergt gelesen
(`docs/plan/planning/observations/BEO-ALL/`). Der Treffer der berührten
Ebene ist [`BEO-ALL/mutate-cases-leakt-in-den-bats-gruen-vorlauf`](../observations/BEO-ALL/mutate-cases-leakt-in-den-bats-gruen-vorlauf/state.md)
— Treiber-Umgebungs-Ebene, nicht die CI-Stempel-Klasse; falls im Zug eine
Beobachtung anfällt, trägt sie die Closure
(`evidence/slice-ci-stempel-eingecheckt-v1.md`). Keine Treffer unter der
Schwelle an der berührten Ebene.

**Modus:** alle berührten Sub-Areas GF — der Modus-Begründungsblock entfällt.
