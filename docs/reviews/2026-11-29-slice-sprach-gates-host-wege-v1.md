# Review-Report: slice-sprach-gates-host-wege-v1 — 2026-11-29

**Review-Art:** Code-Review — gegen Plan + Konventionen (Modul 10 §Drei Review-Arten).
Die DoD-Abhakung (LP1/LP2/LP3) ist Verifier-Arbeit (Modul 11); dieser Report prüft
Plan-, ADR- und Hard-Rule-Konformität.

**Gegenstand:** Range `e42e6aece586..5f657661` (`git log --stat`, je `git show`). Die
Arbeit dieses Slices: `0331c4c6`/`c2ef1bdb`/`ee40910c` (Sprach-Code-Gate-Fragmente
host-form + Inventar-Ableitung), `ea38b259`/`3bd31bdd` (Mutations-Treiber
Entlassung), `2b8074fa`/`5c348586`/`2e0f5be8`/`9b76352d`/`99786841` (jvm21 /
JDK-21-Vor-Zug / Gate-Fenster / gradle bin-link), `ac0eb936` (Python-Import-Probe),
`8780851a`…`95b42fc4` (Carrier-Züge an die Arch-Zaehne und Root-Stufen, Root-a-check-Adaption
`7995945d`, Plan-Nachzug `0b2f5105`), `7995945d` (Wächter + Fall 873), `d35e933a`/`d0998812`
(Nachzüge), `5f657661` (sieben E2E-Stempel). **Hinweis zum Range:** er enthält vorgelagerte
Arbeit anderer Slices (traeger-Fetch-Spiegel `a63b12de`…`39d7f1f6`, java-pin-hebung
`155cc951`…`0dec07f4`, mutate-rot-stempel Fälle 858–862, vier Review-/Verifier-Reports) —
diese sind hier nur soweit gelesen, wie sie in den Nahten dieses Slices greifen
(mutate.sh-Stempelabschnitt, .viper.sh-Träger, full-smoke.sh-Stufen); ihre eigene
Abnahme tragen ihre eigenen Läufe.

**Skill:** `.harness/skills/reviewer.md` @ 2.3.0 ·
**Modell:** GLM (claude-code harness, lauf reviewer) · **Datum:** 2026-11-29

**Eingangs-Kontext:**

- Slice-Plan `docs/plan/planning/in-progress/slice-sprach-gates-host-wege-v1.md`
  (§1 mit der nachgezogenen Root-a-check-Erweiterung, §4 Rückführungen,
  §6 drei Risiken, §8 Sub-Area-Prüfungen)
- [ADR-0109](../plan/adr/0109-gates-lauefer-docker-los-image-weg-opt-in.md)
  (docker-los Pflicht-Weg, Rezepte über make), ADR-0094 Festlegung 2 (java-Pin-Achse),
  ADR-0096 (csharp-TFM-Tag-Pin), ADR-0111/-0113/-0116 (je-Check-Keys, Stempel, Fall-Anker)
- `LH-QA-01` (keine halluzinierten Gates), `LH-QA-02` (Reproduzierbarkeit),
  `LH-QA-03` (docker ist Weg, keine Pflicht), `MR-090` (Fall-Anker am Commit)
- `AGENTS.md` §3 (Hard Rules, insbesondere §3.6/§3.7/§3.9)

**Sensoren:** `make gates` in diesem Arbeitsbaum — Exit 0; der je-Schritt-Stempel deckt
den vollständigen Satz `environment-check baseline-verify docs-check-host lint build test
shell-lint ci-lint comment-claims register-ausgang mutate-greift host-bin span-check`
(ADR-0108 Festlegung 3; Rest ohne baum-abgeleiteten Schlüssel deklariert).

---

## Findings

| ID | Kategorie | Befund | Quelle | Pfad | Verifizierbar | Klasse |
|---|---|---|---|---|---|---|
| F-1 | MEDIUM | Drei öffentliche Verträge tragen die entlassene Daemon-Vorbedingung noch als Soll: der Makefile-Kommentar nennt „Daemon-gebundene Rest-Stufen … Docker-Builds der Code-Gates des Mono-Repos und das tool-generierte a-check.mk des Modul-Roots (die Inventar-Ableitung der Emission liefert je Sprach-Skelett nil)“ — genau die Restmenge, die LP1 entlässt — und die Help-Zeile von `make full-smoke` sagt „Träger docker-los, **Rest am Daemon**, ADR-0109“; `sensors/mutate.md` §Umgebungs-Vorbedingung dokumentiert den Exit-4-Abbruch als lebenden Zustand („prüft der Treiber den Docker-Daemon … `full-smoke` trägt seine daemon-gebundenen Rest-Stufen“), der durch die leere `daemon_gebundene_modi`-Liste für keinen Modus mehr eintritt; `sensors/full-smoke.md:16` nennt die hexslice-/hexagonal-Bootstrap als daemon-gebundene Rest-Stufen. Ein Leser des Gate-Index liest einen Zustand, den der Lauf nicht mehr fährt (Doku-Drift im Gate-/Sensor-Pfad — Kontext-Eskalation). | DoD §2 „Doku-Update, falls ein öffentlicher Vertrag berührt“/ADR-0109 · `AGENTS.md` §4 | `Makefile:327–334` · `harness/sensors/mutate.md:112–118` · `harness/sensors/full-smoke.md:16` | ja — `grep`-Nachweis; die `##`-Help-Zeile und die Sensor-Prosa liest kein Sensor (das targets-Modul liest Tabellen, nicht diese Zeilen) | „Doku-Vertrag trägt die entlassene Daemon-Vorbedingung als Soll“ |
| F-2 | LOW | Der a-check-Carrier-Ableitungsblock steht doppelt unmittelbar hintereinander (`acheck_carrier="${A_CHECK_CARRIER:-}"` + Fallback + `export`, zweimal) — der zweite Durchlauf ist inert, er liest die soeben exportierte Variable; ein späterer Editor, der einen der zwei Blöcke ändert, editiert still eine toten Kopie. | Maintainability | `harness/tools/full-smoke.sh:627–635` | nein — kein Gate | „Ketten-Duplikat an einer Ablage-Auswahl“ |
| F-3 | LOW | Fünf Dateien verlieren das Ausführ-Bit (100755→100644) im Regenerierungs-Schreibzug von `0331c4c6`: `harness/tools/full-smoke.sh` und `test/mutations/622/684/697/718`. Der Lauf läuft weiter (die make-Rezepte rufen `bash harness/tools/full-smoke.sh` auf, `Makefile:335/341/348`), aber jede direkte Ausführung bricht, und die Bits gehörten dem Bestand — unbeabsichtigt benannt im Diff. | Maintainability (latente Wartungsfalle) | `git diff --summary e42e6aece586..5f657661` | ja — `git ls-tree` | „Regenerierung verliert die Ausführ-Bits“ |
| F-4 | LOW | §3.7-Kommentarform: die neuen `.viper.sh`-Blöcke tragen Herkunft und Erzähl-Vorgang außerhalb der Anker-Form („Die Sprach-Toolchains je host-nativ Slice-sprach-gates-host-wege-v1“; „je Original-Zeile je golangci-lint“; „je Original-Fassung bewahrt je Form“), und der neue `mutate.sh`-Kommentar nennt die zwei Slices in Klammern („smoke (slice-smoke-und-full-smoke-ohne-docker) und full-smoke (sprach-gates-host-wege)“) statt der `· seit slice-<Kennung>`-Anker-Form. Der Bestand hat ähnliche Formen — der Cutoff bindet die neu geschriebenen Zeilen. | `AGENTS.md` §3.7 | `.viper.sh:9–74` · `harness/tools/mutate.sh:2313` | nein — kein Sensor liest Kommentar-Inhalte (`make comment-claims` prüft genannte Sensoren, nicht die Klasse) | „Herkunft im Kommentar ohne Anker-Form“ |
| F-5 | LOW | Der Gradle-Frischeprobe in `.viper.sh` prüft die Existenz an `$HOME/.local/bin/gradle`, die Fassung aber am fest verdrahteten Path `/home/builder/.local/bin/gradle --version` — an jedem Host, dessen `$HOME` anders lautet, fällt die Probe jedes Mal negativ aus und der Distributions-Zug lädt erneut; am CI-Runner (User `builder`) unsichtbar. Der 9.9.2-Wert-Fallback ist als Träger im ADVICE von `harness/tools/java-freshness.sh` benannt (dort kein Befund); der *Pfad*-Wert der Probe ist es nicht. | Maintainability (hart verdrahteter Wert) | `.viper.sh` (Gradle-Zug, `if ! [ -e ... ] \|\| ! /home/builder/.local/bin/gradle --version ...`) | nein — `.viper.sh` trägt „kein Check urteilt“ (`harness/tools/gates-keys.sh:123`) | „Hart verdrahteter Pfad in einem Helfer“ |
| F-6 | INFO | Der einmal beobachtete Kotlin-Root-Incremental-Race (Lauf 12, Gegenprobe grün) ist weder an der Stufe noch im Plan (§6) benannt. Kein Versprechen über seinen Ausgang existiert (nix behauptet dort, das keine Messung trägt — nichts zu messen), die Beobachtung selbst ist aber dokumentationswürdige Annahme; ihr Träger ist der Verifier/Lauf-Beleg und, bei Wiederkehr, der Register-Route der Closure. | Maintainability | `harness/tools/full-smoke.sh` (kotlin-root-Stufen) · Plan §6 | nein | „einmalige Nichtdeterminiertheit an einer E2E-Stufe nicht notiert“ |

## Negativbefunde

| Bereich | Ergebnis |
|---|---|
| Root-a-check-Carrier-Emission (`internal/emit/archgate.go`, `AdaptArchMK`/`archCarrierBlock`, Commit `7995945d`): fail-closed an jeder Naht — Rezept-Form-Zusicherung (archLaufScan/archLaufGraph, bricht ab, wenn die `--print-mk`-Ausgabe kein Rezept der Form trägt), `.PHONY`-Anker, Hartes Abbrechen statt halbem Fragment; die Tests (`TestAdaptArchMK_RootZieleTragenCarrierAuswahl`, `TestAdaptArchMK_RezeptFormVerrutscht`) messen die Auswahl-Form und die Verrutscht-Negation. Der Fall 873 bindet das Go-Sourcen-Anchor (gemessen: `grep -c 'A_CHECK_RUN_GRAPH = \\"[$](A_CHECK_CARRIER)\\" --print-graph \\"[$](CURDIR)\\"' internal/emit/archgate.go` → 1, rot je `TestAdaptArchMK_RootZieleTragenCarrierAuswahl`). Die Test-Fixture trägt die `$(DOCKER)`-Form des `--print-mk`-Ausgangs (Fassung v0.23.2) — die Fixture hält niemanden gegen die reale Quelle; der reale Lauf (LP1: die Root-Stufen fahren das tool-generierte Target) trägt die echte Form, und die Adaption bricht laut, wenn sie drifted | geprüft, ohne Befund |
| Inventar-Ableitung (`internal/gen/golang.go` `InventoryRows`, je Sprach-Skelett Anwesenheit/`manifest:anwesend`; Wächter `inventory_rows_test.go` je Paarung mit der Pin-Stelle, Version-unabhängigkeits-Sonde; Fälle 856/857, Anker je grep -c → 1 gelesen): die Anwesenheits-Form pinnt keine zweite Soll-Stelle — die Zeilen-Kommentare sagen es im Zustand (Indikativ), die Tests halten es gegen den Bestand — geprüft, ohne Befund |
| LP3-Beleg-Marker (`full-smoke.sh`, je 1d-Stufe und mixed/cpphex): die Marker messen das Echo des gelaufenen Rezept-Zweigs am make-Ausgang — ein Rezept, das nicht läuft, echo'd nicht; der Docker-Rückfall bleibt opt-in, die Marker-Zeilen der Fälle 622/684/697/718 re-anchored (Köpfe gelesen, 622-Kopf nennt den Gradle-Beleg je gemischtem Root) — geprüft, ohne Befund |
| Mutations-Treiber-Entlassung (`mutate.sh`, `daemon_gebundene_modi` leer, Commit `ea38b259`/`3bd31bdd`): der Träger-Test `driver: kein Daemon-Modus ist vorbedingt …` faßt die Entlassung hermetisch über den stub-make und den REALen Fall-Zug, der Fall 816 füllt die Liste zurück und färbt den Test rot (Anker `local daemon_gebundene_modi=""` grep -c → 1 gemessen); die Isolationskopie-Zeuge der tl_probe-Protokoll ist nicht über der leeren Menge grün — der Positiv-Beleg (tar-Zeilen erscheinen am Probe-Log) steht im Bestand (Gegenprobe der Sperren-Tests) — geprüft, ohne Befund |
| jvm21-Naht (`ci-runner-setup.sh` über `2b8074fa`; `test/ci-runner-ohne-docker.bats` Fälle jvm21; Fälle 871/872): die Wächter lesen den Skript-Text; die Wirkung am Runner (PATH vor dem JDK-17-Vorbestand, `java -version` liest 21) ist weder für den Test noch je Fall als Lücke offen — die Grenze „die Wirkung trägt der reale CI-Lauf, nicht dieser Fall“ steht am Kopf der Bats-Datei und je Fall-Kopf; kein Text-Wächter deckt eine Wirkung, die er nicht hält — Form §3.6 ordnungsgemäß | geprüft, ohne Befund |
| ④ `.viper.sh`-Helfer ohne Anspruch: die Abgrenzung „Werkzeug-Anschaffung des Inventars: kein Check urteilt“ steht zentral in `harness/tools/gates-keys.sh:123` (und `harness/tools/ci-runner-setup.sh:310/315` weisen die Formen dem Host-Run zu); die Datei selbst nennt die Grenze nicht — die Kommentarform ist F-4, der Abgrenzung als Register-Satz ist nicht verloren | geprüft, ohne Befund |
| ⑥ e2e-abdeckung-Regeneration (drei Tabellen-Nachzüge je Zug): Deklarationen der Stufen unverändert (Stufen-Ort-Zeilen je Zeilennummern-Nachzug, 49/98/44-Zeilen-Delta im Diff); der Halter der Byte-Gleichheit (`test/e2e-abdeckung.bats`, byte-gleich gegen `docs/user/e2e-abdeckung.md`) ist vom `test`-Key des je-Schritt-Stempels auf diesem Baum gedeckt | geprüft, ohne Befund |
| ③ rot-gesehen je Fall: 871/872/873 tragen je Anker (Anker-Disziplin je MR-071/MR-090; 873-Anker im Quell-Bestand gemessen, grep -c → 1); der CI-Mutationslauf (Zweig `mutate/slice-sprach-gates-host-wege-v1-5f657661`, 220 Fälle) steht noch aus — das tragen die LP2-Häkchen der DoD, Verifier-Domäne; über die Naht dieses Slices ist keine Anker-Wurst offen | geprüft, ohne Befund |
| ⑦ ⑤ Kotlin-Root-Incremental-Race: kein Versprechen über den Ausgang existiert (kein Kommentar, kein Test-Name, kein Plan-Text behauptet einen Ausgang der Rase-Lauf-Fassung) — keine ungebundene Zusage gefunden; die Beobachtung selbst trägt F-6 | geprüft, ohne Befund |
| §3.5 Gate-Anhebung/Lockerung: der docker-los Pflicht-Weg trägt ADR-0109 (vorab angenommen); die Root-a-check-Erweiterung ist je Auftraggeber-Entscheidung mit Plan-Änderung §1 vor dem Code in den Lieferstand gezogen (`0b2f5105` Plan vor Code `7995945d`) — der docker-Lauf bleibt Rückfall am opt-in Weg, die Schwelle selbst bleibt — keine Senkung, kein Carveout | geprüft, ohne Befund |
| §3.2 Inline-Suppression: kein `# shellcheck disable`/`//nolint` im Diff | geprüft, ohne Befund |
| §3.8/§3.10 Commit-Zuschnitt: der Slice-Span trägt keine Norm-Artefakte (AGENTS.md, conventions, ADRs) und keine Closure-Artefakte; der Claim-Move je `slice-mv` (e42e6ae, reiner Move) je §3.3; Kennung je Commit-Message im Slice-Span | geprüft, ohne Befund |
| Out-of-Scope §1: die zwei ausdrücklich Ausschließe (Carrier-Besorgung im Bootstrap-Lauf, Stufen-Deklarationen) berührt der Diff nicht (kein Bootstrap-Besorgungs-Zug; e2e-abdeckung nur Anker-Nachzug, kein Wegfall einer Deklaration) | geprüft, ohne Befund |

## Summary

| Kategorie | Anzahl |
|---|---|
| HIGH | 0 |
| MEDIUM | 1 |
| LOW | 4 |
| INFO | 1 |

**Finding-Klassen dieses Laufs:** Doku-Vertrag trägt die entlassene Daemon-Vorbedingung als
Soll · Ketten-Duplikat an einer Ablage-Auswahl · Regenerierung verliert die Ausführ-Bits ·
Herkunft im Kommentar ohne Anker-Form · Hart verdrahteter Pfad in einem Helfer ·
einmalige Nichtdeterminiertheit an einer E2E-Stufe nicht notiert

## Verdikt

**Merge-blockierend:** nein — kein HIGH. **F-1 vor Merge zu klären:** der Doku-Nachzug
der drei Stellen (Makefile `:327–334`, `harness/sensors/mutate.md` §Umgebungs-Vorbedingung,
`harness/sensors/full-smoke.md:16`) leistet den DoD-Punkt „Doku-Update, falls ein
öffentlicher Vertrag berührt“ und sollte vor der Closure geleistet sein — das Verhalten
ist entlassen, die Prosa fährt noch das alte Soll. F-2/F-3/F-4/F-5 nach dem Urteil des
Implementers (keiner blockiert); F-6 in die Slice-Closure §7 (Beobachtungs-Register,
Zähler 1×).

**Übergabe:** Finding-Klassen in die Slice-Closure §7 (Beobachtungs-Register); dieser
Report ist Lauf-Beleg. LP1/LP2/LP3-Abhakung und der CI-Mutationslauf (⑦) tragen der
Verifier.
