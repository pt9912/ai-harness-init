#!/usr/bin/env bash
# files: harness/tools/mutate-keys.sh
# expect: konsum: die ci-lint- und shell-lint-Klassen skippen über ihren eigenen je-Check-Key
# verify: test-bats
#
# Liest die Frisch-Rechnung der Prüf-Klasse fest über dem test-Key: der
# ci-lint-/shell-lint-Key der Klasse deckt dann den Baum nur, wenn er dem test-Key
# gleicht — ein deckender je-Check-Key liest fahrend, der Skip der Klasse
# (ADR-0116 Festlegung 4: die je-Check-Key-Bindung) ist weg. Der Wächter
# "konsum: die ci-lint- und shell-lint-Klassen skippen über ihren eigenen
# je-Check-Key" in test/mutate-keys.bats fällt an der Rot-Phase. Anlage misst den
# sed-Anker gegen den Quell-Bestand (MR-071: die Zeile steht genau einmal);
# Anker am Commit (MR-090).
set -euo pipefail
sed -i "s,key \"\$klasse\")\" || return 1,key \"test\")\" || return 1," harness/tools/mutate-keys.sh
