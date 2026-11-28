**Vorgang:** slice-ci-stempel-eingecheckt-v1
**Fund:** Die §Fitness Function von [ADR-0111](../../../../../adr/0111-ci-stempel-eingecheckt-committed-je-check-keys.md) nennt `test/ci-stempel-committed.bats`
als Träger der SKIP-/Teildrift-Klassifikation über dem committeten je-Check-Satz —
die Datei trägt die Klassifikation nicht. Träger ist das unveränderte
`test/gates-fastpfad.bats` (Fälle SKIP, Teildrift, `GATES_FORCE`-Zwang) nebst dem
realen CI-Lauf (SKIP-Log-Zeile je Push `956c76d4`, Teildrift-Fassung je Lauf
`883b8ba4`). Nachfahrbar:

```sh
grep -n '@test' test/ci-stempel-committed.bats   # kein Fall über der je-Check-Klassifikation
grep -n '@test' test/gates-fastpfad.bats         # SKIP · Teildrift · Zwang
```

Gezählt je Review-Report (F-1, Klasse „Fitness-Zeile nennt Wächter-Ort abweichend
von der Implementation"); die ADR steht ab `Accepted` unveränderlich
([AGENTS.md](../../../../../../../AGENTS.md) §3.4) — die Naht bleibt benannt, bis ein
Folge-ADR sie nennt.
