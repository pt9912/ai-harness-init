#!/usr/bin/env bash
# files: internal/emit/templates/enforce/traeger-fetch.sh
# expect: emittiert happy im Pin-Modus
# verify: test-bats
#
# ENTZAUBERT DIE BYTE-VERIFIZIERUNG IN DER EMITTIERTEN FASSUNG DES TRANSPORT-SKRIPTS
# (Spiegelkoerper gegen harness/tools/traeger-fetch-host.sh): `[ "$ist" != "$sha" ]`
# wird zu `[ -n "$ist" ]` — die Pruefung feuert dann an JEDEM geladenen Asset und
# misst nichts. ROT, vollstaendige Menge (Hand-Mutation an der realen Datei,
# gemessen): "emittiert happy im Pin-Modus" und "emittiert happy im Manifest-Modus"
# (der Lauf bricht mit der Abweichungs-Meldung trotz gleicher Summen). GRUEN bleiben
# die Negative-Faelle: ihr erwarteter Fehlschlag-Typ (Exit != 0 + Meldung) trifft
# unter der Mutation zufaellig denselben Wortlaut — die Meldung allein misst den
# Zahn nicht; die Happy-Faelle tragen die Bedingung. Beim Spiegel-Kollegen der
# Dogfood-Fassung traegt der Fall
# test/mutations/801-traeger-host-digest-entzaubert.sh denselben Zahn.
set -euo pipefail
sed -i "s/\[ \"\$ist\" != \"\$sha\" \]/[ -n \"\$ist\" ]/" internal/emit/templates/enforce/traeger-fetch.sh
