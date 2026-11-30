**Vorgang:** slice-mutations-vorlauf-split-v1
**Fund:** Der treiberneue Wächter `worker-zug-kann-sigint-fangen` kam in
`test/mutate-driver.bats` (spawn_worker-Form mit `worker_main`-Stub; die
`set -m`-Verdrahtung trägt Commit `367b62bf`) mit keiner Anlage in
`test/mutations/` — kein Fall nennt die Datei in seiner `# files:`-Zeile
(`grep -l 'mutate-driver' test/mutations/*.sh` → 0 Treffer, keine
Erwartungswerte, der Bestand wandert je Fall). Sein Rot-Beleg ist die
Commit-Aussage („rot an entferntem `set -m`"), `make mutate` listet ihn
nicht und meldet darum keinen Zahnverlust der Klasse
[`AGENTS.md`](../../../../../../../../AGENTS.md) §3.6 — Träger bleibt der
Lauf, der den Wächter schreibt. Der bestehende Folge-Slice
`slice-der-mutations-treiber-sieht-bindung-und-abdeckung`
(zustandsgetragen, kein Pfad) trägt den Sensor der Klasse.
