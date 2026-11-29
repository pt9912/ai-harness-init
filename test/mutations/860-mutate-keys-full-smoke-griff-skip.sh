#!/usr/bin/env bash
# files: harness/tools/mutate-keys.sh
# expect: konsum: die full-smoke-Klasse skippt über dem deckenden je-Variante-Satz
# verify: test-bats
#
# Liest die full-smoke-Klasse fest fahrend: der je-Variante-Griff
# (full-smoke-skip.sh --entscheide, ADR-0113 Festlegung 3) wird nicht gefragt und
# sein Exit-0 — die SKIP-Meldung über den sieben deckenden mengen-hash-Stempeln —
# skippt nicht mehr (ADR-0116 Festlegung 4: die Skip-Richtung des Griffs); der
# Nacht-Lauf fährt den E2E-Fall über einem deckenden Stempel-Satz still mit.
# Der Wächter "konsum: die full-smoke-Klasse skippt über dem deckenden
# je-Variante-Satz" in test/mutate-keys.bats fällt an der Rot-Phase. Anlage misst
# den sed-Anker gegen den Quell-Bestand (MR-071: die Zeile steht genau einmal);
# Anker am Commit (MR-090).
set -euo pipefail
sed -i "s,bash \"\$SCHLIESSUNGS_GRIFF\" --entscheide \"\$WURZEL\" >/dev/null 2>&1,return 1," harness/tools/mutate-keys.sh
