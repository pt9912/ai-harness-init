#!/usr/bin/env bash
# files: internal/archive/collect.go
# expect: TestArchiveWelleNimmtDieBestandsFassungAn
# verify: test-go
#
# ENTZIEHT DEN ABLAGAGE-ORT DER ARCHIVIERUNG: `doneName = "done"` faellt auf ein
# fremdes Ziel — der Lauf ueber der Bestands-Fassung welle-10 oeffnet done/welle-10
# nicht mehr, und die Zusage „die Ablage liest die Kennung, nicht ihr Praefix"
# (TestArchiveWelleNimmtDieBestandsFassungAn) faellt an ihrem ersten Stat-Datenzug.
#
# Waechter ist TestArchiveWelleNimmtDieBestandsFassungAn: er haelt den Oeffner-Zug
# je Kennung (Bestands-Fassung welle-10) samt Gegenprobe (das wave-10-Verzeichnis
# bleibt uneroeffnet); mit entzogenem Ort faellt der erste Datenzug.
set -euo pipefail
sed -i 's@doneName    = "done"@doneName    = "wave-done"@' internal/archive/collect.go
