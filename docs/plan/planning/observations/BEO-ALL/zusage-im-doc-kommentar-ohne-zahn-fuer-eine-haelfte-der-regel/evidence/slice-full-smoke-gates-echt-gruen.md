**Vorgang:** slice-full-smoke-gates-echt-gruen
**Fund:** Review 2026-11-29 (F-2, HIGH) — der emittierte Arch-Gate-Kommentar
und die Doku-Zusagen an denselben Stellen versprachen den Carrier-Rückfall in
der Form, die der Code nicht hielt: „der Lauf faellt auf das Bild zurueck"
(`internal/emit/archgate.go:84–88`), „Binary, wenn die Ablage liegt, sonst
`docker run` als Rueffall" (`harness/sensors/acheck-fetch.md` <!-- d-check:ignore (Zellen-Anker: die Stellen-Zeile trägt die Sensor-Ort-Form; der Abschnitt ~Z. 29–30) -->), der
Kopf von `harness/tools/full-smoke.sh` <!-- d-check:ignore (Kopf-Anker: die Kopf-Zeilen ~Z. 24–29 wandern je Stufe-Zug) --> und die `ci.yml`-Kommentar-Naht.
Die Rezept-Form hielt keinen der Sätze — der Träger war der `?=`-Default,
nicht eine Ablage-Abfrage, und von den hexslice-Bootstrap-Aufrufen trugen nur
zwei die Umgebung. Kein Sensor liest Kommentar gegen Rezept; die Fehlerrichtung
ist dieselbe wie die dieser Klasse: die Zusage hielt, was ihr Kommentar sagte,
nur auf dem besorgten Pfad. Behoben in derselben Review-Runde — die
Doku-Zusagen auf das einschränken, was der Code hält (Nachzug je
`390bff5d`/`ad306c3a`, AGENTS.md §3.6).
