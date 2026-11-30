#!/usr/bin/env bash
# files: internal/archive/stub.go
# expect: TestHervorgegangenLiestDenGanzenListenpunkt
# verify: test-go
#
# STREICHT DIE FOLGEZEILEN aus der Listenpunkt-Lesung: ausgangsZeilen liefert
# nur die Mark-Zeilen, und ein Ausgangs-Listenpunkt, der ueber eingerueckte
# Zeilen umbrochen ist, verliert seine Kennungen still aus dem
# `Hervorgegangen:`-Feld — genau der Defekt dieses Slice (Lesung am echten
# Pfad, gemessen ueber Hervorgegangen, nicht ueber der Quellen-Regex allein).
# Die Lesungs-Grenze (Leerzeile, nicht-eingerueckte Zeile) haelt
# TestHervorgegangenLesungEndetAnDerNichteingeruecktenZeile und bleibt durch
# diesen Fall unberuehrt.
set -euo pipefail
sed -i 's/case offen >= 0 \&\& istFolgezeile(z):/case offen >= 0 \&\& false:/' internal/archive/stub.go
