#!/usr/bin/env bash
# files: internal/archive/stub.go
# expect: TestStubZeilenHaltenHundertzwanzigJeStubArt
# verify: test-go
#
# HOCHT DEN GRENZWERTE des Stub-Zeilen-Umbruchs: Zeilen ueber
# stubZeilenGrenze werden nicht mehr gebrochen, und ein Zeiger-Zeilen- oder
# Kennungs-Ketten-Overflow laeuft ungebremst in den Baum — ein Ziel mit
# Zeilen-Gate steht danach wieder rot. Die Form des Umbruchs selbst haelt
# TestStubZeilenFortsetzungsFormBrichtDeterministisch (dort werden die Bruch-
# Klassen byte-genau gemessen); dieser Fall haelt die Grenze am echten Lauf je
# Stub-Art.
set -euo pipefail
sed -i 's/^const stubZeilenGrenze = 120$/const stubZeilenGrenze = 999999/' internal/archive/stub.go
