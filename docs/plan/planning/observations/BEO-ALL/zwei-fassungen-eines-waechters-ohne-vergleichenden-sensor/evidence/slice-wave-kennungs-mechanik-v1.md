**Vorgang:** slice-wave-kennungs-mechanik-v1
**Fund:** Die `waves`-Glob-Zeilen des `planning.waves`-Blocks in `.d-check.yml` (Dogfood) und die
Fassung derselben Gesetzgebung in der Emissions-Vorlage (`internal/emit/templates/d-check.yml`)
stehen seither bewusst auf verschiedener Fassung: der Dogfood-Bestand hält die Bestands-Fassung
`welle-*` allein, weil das gefetchte d-check beide Schlüssel als Skalar liest (je Mehr-Entry-Liste
`yaml: unmarshal !!seq into string`, W1 in `d-check --manual planning` — je `GRENZE (Träger-Form)`
am Block), während die Vorlage die Baseline-Fassung `wave-*` allein trägt ([ADR-0117](../../../../../adr/0117-die-wellen-kennungs-fassung-kehrt-zur-baseline-fassung-wave-zurueck.md)
Festlegung 4). Kein Sensor hält die zwei Fassungen gegeneinander; wann die zweite Fassung an den
Dogfood-Zeilen nachkommt, trägt `slice-dcheck-waves-glob-liste` — gezählt, nicht verkörpert.
