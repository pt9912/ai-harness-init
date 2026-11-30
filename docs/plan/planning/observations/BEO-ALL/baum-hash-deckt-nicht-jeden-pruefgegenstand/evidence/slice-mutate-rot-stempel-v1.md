**Vorgang:** slice-mutate-rot-stempel-v1
**Fund:** die neu angelegte Stempel-Klasse (`!.harness/state/mutate-rot-*.key`,
[`ADR-0116`](../../../../../adr/0116-mutations-rot-stempel-je-fall.md) Festlegung 5)
war dem Baum-Hash nicht gedeckt — der Zug zog die Ausnahme-Zeile am
state-Block des `.gitignore` und den `HASH_AUSNAHMEN`-Eintrag samt
Kopf-Kommentar in `harness/tools/working-tree-hash.sh` nach
([`ADR-0111`](../../../../../adr/0111-ci-stempel-eingecheckt-committed-je-check-keys.md)
Festlegung 1, dieselbe Form am selben Block).
