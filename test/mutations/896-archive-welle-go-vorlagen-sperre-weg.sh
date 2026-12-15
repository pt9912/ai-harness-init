#!/usr/bin/env bash
# files: internal/archive/vorschau.go
# expect: TestVorschauSperrtOhneFehlendeStubVorlageNamentlich
# verify: test-go
#
# ENTHEMMT DIE VORLAGEN-KLASSE DER VORSCHAU: der Append der vorlagenSperren
# in archive.Vorschau faellt weg, die Vorschau meldet "Sperren: keine", und der
# schreibende Lauf braeche erst NACH Commit 1 am "Vorlage fehlt"-Ausgang — der
# reine Move laege dann im Baum. Der Wächter über dem Negativ-Fall der Klasse
# färbt rot; die Happy-Haelfte
# (TestVorschauMeldetKeineVorlagenSperreAmVollstaendigenSatz) bleibt grün, sie
# trägt die still bleibende Richtung der Sperre, nicht den Zahn.
# Grenze: der Fall misst die Verdrahtung in vorschau.go, nicht die
# Kandidaten-Bedingung je Vorlage — die tragen
# TestVorschauPrueftDieUmzugsVorlageNurBeiFund und der cmd-Fall
# TestArchiveWelleSperrtAmFehlendenReportStubVorlagePfad am Betriebs-Eingang.
# · seit slice-report-stub-adopter-abweichung.
set -euo pipefail
sed -i 's~^\tber\.Sperren = append(ber\.Sperren, vorlagenSperren(root, vorlagen, b, reportPlan, ber\.UmzugsStubs)\.\.\.)$~\t// Vorlagen-Sperre enthemmt~' internal/archive/vorschau.go
