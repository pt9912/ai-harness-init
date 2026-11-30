#!/usr/bin/env bash
# files: harness/tools/mutate.sh
# expect: leerer Stempel-Bestand liest allesfaehrend
# verify: test-bats
#
# Das Konsum-Verdikt kippt in seine Umkehrung: die fahrenden Namen liest zu
# `skip_liste+=` — was die Lesung als fahrend antwortet, springt. Der leere
# Stempel-Bestand (die Lesung antwortet je Fall fahrend) liest damit als gedeckt.
# Der Waechter "driver: SKIP-Lesung — ein leerer Stempel-Bestand liest
# allesfaehrend, kein Fehler" in test/mutate-driver.bats faerbt an der
# Abwesenheit der ok-Zeile rot (Form 5: leerer Bestand faehrt, kein Fehler —
# Erstbestand-Uebergang, ADR-0116 Festlegung 5). Anlage misst den sed-Anker
# gegen den Quell-Bestand (MR-071: die Form steht genau einmal); Anker am Commit
# (MR-090).
set -euo pipefail
sed -i "s,verbleib+=(\"\$CASES_DIR/\$n.sh\"),skip_liste+=(\"\$n\")," harness/tools/mutate.sh
