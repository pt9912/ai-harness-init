# Mutations-Range sieht Anlagen vor dem Claim-Commit nie

**Sub-Area:** `test/mutations/` (ALL)

`make mutate-auswahl SLICE=<kennung>` berechnet die Fallmenge über die Range
`<Claim-Commit>..HEAD` — der Claim-Commit ist der Commit, der die
Slice-Plan-Datei anlegt. Ein rekonstruktiver Nachzug, dessen Fall-Anlagen in
einem Commit vor dem Claim liegen, hält sie aus der Range heraus; die Auswahl
läuft über der leeren Menge laut (Exit 0, „0 Fall/Faelle"), der automatisierte
Teillauf-Rot-Zug je
[`ADR-0116`](../../../../adr/0116-mutations-rot-stempel-je-fall.md) Festlegung 3
läuft nicht, und kein Sensor hält die Range-Deckung — der Rot-Beleg je Fall ist
dann handgefahren zu führen (Review-Bruchprobe + Verifier-Lauf als Träger,
`AGENTS.md` §3.6-Form).
