#!/usr/bin/env bash
# files: internal/emit/templates/planning/archive-stub-report.template.md
# expect: die mitgetragene Report-Stub-Vorlage traegt die Stub-Form und den Adopter-Verweis
# verify: test-bats
#
# ENZIEHT DEN ADOPTER-VERWEIS DER EMITTIERTEN REPORT-STUB-VORLAGE: jede
# MR-072-Nennung faellt der Wortlaut-Ersetzung zum Opfer, die Vorlage traegt
# auf, wo ihr Verweis fehlt — der Wächter test/archiv-stub-vorlagen.bats
# (Faß 4) färbt rot. Der Fall misst beide Richtungen an derselben Vorlage:
# die Gegenprobe (Faß 5) hält die repo-eigene Fassung, die weiter unverändert
# die Bestands-Kennung trägt, und greift diesen Fall nicht — der Fall ändert
# nur die mitgetragene Kopie des Bootstraps, nicht die repo-eigene Quelle.
# Grenze: geprüft wird die Inhalt-Hälfte (Adopter-Verweis an der Mitgetragenen),
# nicht die Form; die Stub-Form der mitgetragenen Fassung hält derselbe Test
# über die drei Form-Proben im selben Faß.
# MR-071: der sed-Anker steht im Quell-Bestand (eine Vorlage, zwei Faesser).
# · seit slice-report-stub-adopter-abweichung.
set -euo pipefail
sed -i 's/MR-072/die Adaptions-Kennung/g' internal/emit/templates/planning/archive-stub-report.template.md
