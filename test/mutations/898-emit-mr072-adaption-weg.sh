#!/usr/bin/env bash
# files: internal/emit/templates.go
# expect: TestTemplates_EmittierterBestandVollstaendig
# verify: test-go
#
# ENZIEHT DIE MITLIEFERUNG DES ADAPTIONS-EINTRAGS: die out-Zeile zu
# mr072AdaptionTarget faellt, der Bootstrap trägt die Adopter-Fassung des
# Eintrags MR-072 nicht mehr — der Wächter über dem emittierten Bestand
# (TestTemplates_EmittierterBestandVollstaendig) färbt rot, und der
# Kennungs-Wächter über der realen Emission meldet die Ausnahme ohne Variante
# (TestEmittierteDateienTragenNurImZielAufloesendeKennungen, zweite Richtung:
# "die Ausnahme MR-072 emittiert keine Variante"); TestTemplates_MinimalQuelle
# fällt an derselben Zeile mit. Damit bricht zugleich der Pfad-Verweis in der
# emittierten Report-Stub-Vorlage: die Inline-Code-Nennung des Eintrags träfe
# im Ziel keine Datei mehr — der Vorab-Zug (TemplateTargets) verbleibt
# deckungsgleich mit dem Schreibzug, es ist die Bestands-Menge, die rot zeigt.
# Grenze: der Fall misst die Mitlieferung des Eintrags, nicht die Zitat-Seite
# der Vorlage (die trägt test/mutations/897).
# MR-071: der sed-Anker steht im Quell-Bestand.
# · seit slice-report-stub-adopter-abweichung.
set -euo pipefail
sed -i 's~^\tout\[mr072AdaptionTarget\] = bytes\.Clone(mr072Adaption)$~\t// Mitlieferung entzogen~' internal/emit/templates.go
