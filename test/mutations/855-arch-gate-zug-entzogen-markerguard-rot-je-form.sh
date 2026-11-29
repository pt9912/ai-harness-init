#!/usr/bin/env bash
# files: internal/emit/archgate.go
# expect: — Python-hexSlice-Gate oder sein Arch-Gate lief nicht?
# verify: full-smoke
#
# Entzieht den Arch-Gate-Zug den gates-Zuegen: die GATE_CHECKS-Bindung der beiden
# Emissions-Formen in ArchGateMk — die Root-Fassung (`return head + "GATE_CHECKS += a-check"`)
# und die modul-scoped (`"GATE_CHECKS += " + target`) — faellt. Der gates-Zug jeder
# HexSlice-Stufe bleibt gruen, aber der Arch-Gate-Lauf fuert nicht mehr; der Marker-Waechter
# je Stufe (arch_gate_belegt in harness/tools/full-smoke.sh: Docker-Mount-Form ODER
# Traeger-Fassung je A_CHECK_CARRIER, ADR-0109) faengt das am "ohne Beleg"-Austritt, an der
# ersten HexSlice-Stufe (python). Beide Alternative-Formen des Waechters sind von dem
# Entzug getroffen, weil beide den Lauf belegen, der fehlt.
# Anlage misst beide sed-Anker gegen den Quell-Bestand (MR-071): JEDE der beiden
# Emissions-Zeilen steht genau einmal (grep -c -> 1); der Greift-Sensor haelt die Anker am
# Commit (MR-090), ob der Waechter zu dem Entzug rot wird, messt der Teillauf
# (make mutate MUTATE_CASES=855).
# BRAUCHT NETZ UND DOCKER, wie jeder full-smoke-Lauf.
set -euo pipefail
sed -i 's|return head + "GATE_CHECKS += a-check|return head + "GATE_CHECKS_ENTZOGEN += a-check|' internal/emit/archgate.go
sed -i 's|"GATE_CHECKS += " + target|"GATE_CHECKS_ENTZOGEN += " + target|' internal/emit/archgate.go
