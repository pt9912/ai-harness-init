# acheck-fetch — der docker-lose a-check-Zugang

## Vertrag

`make acheck-fetch` legt die **a-check-Binary** nach `.harness/state/bin/a-check` ab
(Override über die Umgebung `A_CHECK_CARRIER`, derselbe Name, den die Carrier-Auswahl
der modul-scoped Arch-Gate-Rezepte und der Print-MK-Anker a-check-Tors lesen). Der Weg
ist **anonymer OCI-Pull** nach dem Digest-Pin `A_CHECK_DIGEST` am Tag-Pin
`A_CHECK_IMAGE` — dieselbe Kette wie beim d-check-Zug ([`make dcheck-fetch`](dcheck-fetch.md)):

1. die Index-Bytes hashen auf `A_CHECK_DIGEST` — die Summe, die `docker run`
   referenziert (OCI-Index, linux/amd64 + linux/arm64);
2. der Index nennt je Plattform deren Manifest-Digest, die Manifest-Bytes hashen auf
   ihren Eintrag;
3. das Manifest nennt je Layer ihren Blob-Digest, die Blob-Bytes hashen darauf —
   geprüft je Blob vor der nächsten Stufe;
4. die Binary wird aus einem geprüften Layer extrahiert (`tar`), Formular-Match
   auf das Member `a-check` — sein Name trägt die Zuordnung, seine Bytes hängen an
   der Layer-Kette.

**Weg-Wahl.** Ein eigenes Skript neben `dcheck-fetch.sh`, weil d-check und a-check
**zwei Binary** sind — der Print-MK-Teil der Emission trägt die zwei Tore getrennt
(`internal/emit`, `DocPrintMK` liest `DCHECK_CARRIER`, `ArchPrintMK` liest
`A_CHECK_CARRIER`); ein gemeinsamer Carrier-Name liess am a-check-Tor die d-check-
Binary laufen, deren Ausgabe an der `A_CHECK_IMAGE`-Anker-Zeile bricht. Die Skripte
fahren dieselbe Mechanik; sie schreiben sie nicht ab, sie halten sie je Pin fest.

**Konsumanten der Ablage:** die Rezept-Auswahl der emittierten Arch-Gate-Fragmente
(`internal/emit/archgate.go`, `A_CHECK_CARRIER ?= .harness/state/bin/a-check` —
Binary, wenn die Ablage liegt, sonst `docker run` als Rueffall am opt-in Weg) und
die hexslice-/hexagonal-Bootstrap-Aufrufe sowie die Arch-Gate-Zähne des
[`make full-smoke`](full-smoke.md) (env `A_CHECK_CARRIER`).

**Pin-Stelle.** `A_CHECK_IMAGE ?= ghcr.io/pt9912/a-check:v0.23.2` und
`A_CHECK_DIGEST ?= sha256:2368f7b3a84f1dc5d075edccfe2201e19947d12fcbc8eaf4df84ef162d94f422`
im `Makefile` — dieselbe Stelle in zwei Formen, die Emission trägt dieselben Werte als
Defaults (`DefaultArchImage`/`DefaultArchDigest`); die Kopplung haelt der Go-Test
`TestArchPrintMK_PinKoppeltMakefile`. Ein Pin-Bump braucht beide Hälften.

## Grenze — was der Lauf nicht hält

- **Kein Gate:** `make acheck-fetch` fährt in keinem `GATE_CHECKS`-Satz und hat keine
  Prerequisite-Kette; die Dogfood-Gates brauchen die Binary nicht (das Dogfood ist
  flach — kein Arch-Gate, [`LH-QA-01`](../../spec/lastenheft.md#lh-qa-01--keine-halluzinierten-gates-f4-f5-f6): kein Gate ohne Prüfbereich). Der Konsum liegt
  am `full-smoke` und an emittierten Zielen mit schichten-tragendem Layout.
- **Netz an genau diesem Aufruf** — wie `dcheck-fetch` bricht der Lauf ohne
  `curl`/`sha256sum`/`tar` laut am Aufruf (diese Werkzeuge trägt das Inventar der
  Gates sonst nicht).
- **Plattform:** Linux-Host (Index-Plattform-Menge amd64/arm64, `ACHECK_ARCH`-Override);
  macOS ist für die Host-Läufer nicht getragen ([`AGENTS.md`](../../AGENTS.md) §3.9).
- **Das tool-generierte `a-check.mk` des Modul-Roots** trägt je Adaption
  (`AdaptArchMK`) dieselbe Ablage-Auswahl wie das modul-scoped Target: die
  Rezepte fahren am Carrier (`A_CHECK_CARRIER`), wenn die Ablage liegt, sonst
  bleibt der docker-Lauf der Rückfall am opt-in Weg; die Adaption hängt am
  Print-MK-Ausgang den Pin um und hängt die Auswahl an · seit
  slice-sprach-gates-host-wege-v1.
- **Die Makefile-Pin-Stelle liest kein Freshness-Sensor selbst.**
  `make freshness-digest`
  liest den a-check-Pin an der
  Emission (`DefaultArchImage`/`DefaultArchDigest`); die Makefile-Stelle hängt an
  der Kopplung — `TestArchPrintMK_PinKoppeltMakefile` färbt `make test-go` rot,
  wenn eine Hälfte ohne die andere bumpt. Kein Sensor liest die Makefile-Stelle
  direkt gegen einen Upstream-Tag.
