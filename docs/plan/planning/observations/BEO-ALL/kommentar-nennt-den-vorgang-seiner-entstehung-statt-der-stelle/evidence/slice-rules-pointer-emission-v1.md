# Beleg slice-rules-pointer-emission-v1 — Kommentar-Klassen F-1/F-2

Zwei Kommentar-Fassungen im Wächter-Umfeld des Slices `slice-rules-pointer-emission-v1`
beschrieben etwas anderes als die geltende Stelle (`AGENTS.md` §3.7):

- `internal/emit/rules_test.go` unter `erwarteteZielpfade` (vor 935247eb): begründete das
  Literal mit dem Konjunktiv über die verworfene Alternative („hätte der Wächter seine
  Erwartung aus derselben Quelle …, bliebe … still grün") und nannte als Herkunft das
  Protokoll eines Laufs („gemessen an der Quelle in der Rot-Belegung, Bericht des Laufs").
- `internal/emit/export_test.go` unter `PointerZiele` (vor 935247eb): behauptete „der Wächter
  liest seine Erwartung aus derselben Quelle wie die Emission", während die Ziel-Erwartung
  bewusst als Literal geführt ist und die Ziel-Hälfte der Brücke nie verglichen wird.

Beide Fassungen sind je 935247eb berichtigt — Indikativ über den Zustand, die Grenze der
Brücke (NAMEN-Seite beidseitig, Ziel-Hälfte am Literal) ausgeschrieben. Kein Sensor liest
Kommentar-Semantik (`make comment-claims` nimmt `_test.go` aus dem Prüfbereich aus);
Träger bleibt der Review. Quellen: Review-Report
`docs/reviews/2026-11-28-slice-rules-pointer-emission-v1.md` (F-1/F-2, HIGH), Commit 935247eb.
