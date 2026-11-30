# Verifikations-Bericht: slice-mutations-vorabzug-carrier-30s — 2026-11-30

**Rolle:** Verifier (frischer Kontext, nicht der Lauf, der die Arbeit gebaut hat — Modul 11)
**Prüfstand:** `361ac4de` (Zweig `slice-mutations-vorabzug-carrier-30s`, Arbeitsbaum `/Development/ai-harness-init-vorabzug`)
**Urteil:** DoD erfüllt.

- **DoD-1 bestätigt:** `carrier_vorabzug()` (`harness/tools/mutate.sh` 466–493) je
  Carrier (`d-check`/`a-check` je `.harness/state/bin/`) Existenz ·
  Ausführbarkeit · Probe (`--help`), je Form benannter Abbruch Exit 4,
  aufgerufen in `main()` vor Fall-Selektion, Beleg-Lesung, Isolationskopie
  und Basis-Vorlauf. Rot je Form frisch gesehen (Entzug des Aufrufs → 5/5
  Wachen rot, exakt zurückgesetzt, Baum clean). Fall 877 frisch: Exit 0,
  `1 ok, 0 Befund(e)`, MR-071-Anker trifft die reale Zeile.
- **DoD-2 bedingt:** Grün-Pfad-Zahn frisch grün (Wache 5, Basis-Zug
  test-bats 794er Suite grün in der Isolationskopie); die **„alle
  Bestands-Fälle“**-Hälfte trägt der CI-/Nacht-Lauf — bei Closure so lesen,
  nicht als lokal belegt.
- **DoD-3 bestätigt:** `make gates` Exit 0 (Fast-Pfad, docs-check-host 3195
  Dateien/0 Befunde, shell-lint OK, comment-claims 0, mutate-greift 862/862
  selbst gemessen). Grenzen korrekt benannt (Sensor-Text + Fall-Kopf):
  veraltetes Binary am richtigen Pfad geht durch; Rot-Färbung misst in der
  Isolationskopie, nicht am realen Carrier-Lauf im Ziel.
- **Plan-vs-Code:** gebaut über Plan §3 hinaus (CI-Zeile in `mutate.yml`;
  zwei Wachen über die Form-Fälle hinaus) — zielkohärent, kein Befund.
  Abweichung nur F-1. Probe-Kosten gemessen: 2–4 ms je Binary.
- **Nebenbefund:** Aufräum-Race im Fall-877-Lauf — `rmdir: failed to remove
  '…/run/light.lock'`, Worker-Ebene des Treibers, Bestand außerhalb der
  `# files:` dieses Slices, laut ohne Verdikt-Wirkung (Ausgang: Register,
  siehe Closure §7).
