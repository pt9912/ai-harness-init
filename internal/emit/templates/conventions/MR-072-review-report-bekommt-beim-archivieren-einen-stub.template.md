# MR-072 — Ein Review-Report bekommt beim Archivieren einen Stub, entgegen dem Wortlaut der Ziel-Form

- **Datum:** 2026-11-30
- **Geltungsbereich:** die Archivierung — das Unterkommando `archive-welle` des
  Trägers `ai-harness-init` — und `docs/plan/planning/archive-stub-report.template.md`
  (die Ausfüll-Vorlage des Report-Stubs). **Nicht** die Stub-Formen von Slice und
  Welle selbst — sie stehen an den zwei vendored Archiv-Stub-Vorlagen der Baseline.
- **Ersetzt-Baseline-Regel:** Baseline-Regelwerk `modul-06-roadmap.md`
  §Wellen-Closure-Prozedur (Modul 6), Schritt 4 — *„Review-Reports bekommen keinen
  Stub; sie haben keine Identität jenseits ihres Slice".* Der adoptierte Stand
  steht in `harness/conventions.md` §Baseline; die Baseline-Stelle steht in
  Zitier-Form (Kennung statt Adresse), damit dieser Eintrag bei einem
  Baseline-Sprung nicht still weiter auf einen alten Pfad zeigt.
- **Adaption:** Ein Review-Report bekommt beim Archivieren, wie Slice und Welle,
  einen gekürzten Stub (Überschrift, Archiv-Zeiger, Zustand) — **an seinem
  unveränderten Pfad** unter `docs/reviews/`, nicht in einem Wellen-Unterverzeichnis.
  Der Report wird nicht ersatzlos gelöscht; der volle Inhalt wandert wie bisher ins
  Archiv-Zip, und der Zeiger im Stub abdruckt den `unzip`-Aufruf dafür. Die
  Ausfüll-Vorlage reist mit dem Bootstrap des Trägers (tool-autoriert — der
  Baseline-Satz führt die Klasse nicht, es gibt keine Original-Vorlage zu
  referenzieren); sie liegt am oben genannten Pfad und trägt die Platzhalter, die
  der Lauf im Ziel ersetzt.
- **Begründung:** Die Annahme hinter dem Baseline-Satz — *niemand zeigt einzeln auf
  einen Report* — trägt nicht in jedem Repo: Ein Review-Report, der Ziel eines
  eingehenden Verweises ist, hinterließe beim ersatzlosen Löschen eine tote
  Adresse, und in eingefrorenen Artefakten wäre die Reparatur verboten. Ein Stub
  an unveränderter Adresse hält jeden bestehenden und jeden künftigen Verweis
  gültig, ohne dass ein einziger Verweis umgeschrieben wird — dieselbe Linie, die
  Slice und Welle ihren Stubs verdanken.
- **Auflösungs-Trigger:** Wenn der adoptierte Baseline-Stand eine eigene Stub-Form
  für Review-Reports einführt, prüft ein Re-Baseline-Lauf, ob die Baseline-Form die
  mitgetragene Vorlage ablöst. Sonst permanent.

**Zitier-Form** *(bleibt stehen — Norm, kein Ausfüll-Hinweis).* Dieser Eintrag
friert ein; was er zitiert, bewegt sich weiter. Deshalb: **Kennung, nicht
Adresse** — `MR-072` statt eines Links auf diese Datei, eine Baseline-Stelle als
`regelwerk/<datei>.md` §<Abschnitt> statt als Link.
