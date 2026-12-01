#!/usr/bin/env bash
# files: .github/workflows/mutate.yml
# expect: mutate.yml die Zuteilung liest je bestellten Fall seinen Anlagen-Kopf und schliesst den Carveout laut aus
# verify: test-bats
# Der Carveout ausnahme22 (Carveout-ADR je Auftraggeber-Beschluss 2026-12-01,
# Festlegung 1): die 22 Befund-Faelle je Kontext-Klasse fahren je Night-Kasse
# nicht — die Zuteilung liest je bestellten Fall seine Anlagen-Kopf-Zeile und
# schliesst ihn laut aus; ein fremder Carveout-Wert bricht je Form (MR-017).
# Fall 907 entzieht die ABBRUCH-Kasse am Workflow-Text — die Wache
# (test/ci-runner-ohne-docker.bats) liest die Meldung je realen Text.
sed 's/unbekannter Carveout-Wert/GELOESCHTER-WERT/' -i "$WORK" .github/workflows/mutate.yml
