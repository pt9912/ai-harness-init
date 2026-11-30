#!/usr/bin/env bash
# files: harness/tools/mutate.sh
# expect: driver: MUTATE_CASES erreicht den inneren make-Zug nicht
#
# Nimmt den env-Auszug von den inneren make-Zuegen weg: die Teillauf-Auswahl
# (MUTATE_CASES mit MUTATE_FORCE/MUTATE_JOBS/MUTATE_STALL_SECONDS) erreicht dann
# den Vorlauf- und den Fall-Sensor-Zug, statt nur die Fall-Wahl. Der Waechter
# (test/mutate-driver.bats, "driver: MUTATE_CASES erreicht den inneren make-Zug
# nicht") faehrt den Treiber als Teillauf ueber ein Fixture mit REALEM make; der
# Vorlauf des Fixtures bleibt nur unter dem Auszug gruen — ohne ihn erreicht die
# Auswahl die Leack-Probe (keine treiber-eigene Variable im make-Zug,
# greift_main ohne Umgebungs-Auswahl) und der Vorlauf der Kopie bricht, der Fall
# faerbt den Waechter rot (ADR-0114 Festlegung 2; Anker am Commit, MR-090).
#
# Der Anker zielt Wort- und Reihenfolge-Form der Auszeilen-Zeilen nach MR-071
# gegen den heutigen Quell-Bestand: jede `env -u MUTATE_*`-Folge vor `make`
# wird zurueckgenommen, je Zeile einmal.
set -euo pipefail
sed -i -E 's/env( -u MUTATE_[A-Z_]+)+( MAKEFLAGS=)? make/make/' harness/tools/mutate.sh
