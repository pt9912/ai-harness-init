# Die Report-Stub-Wahl am Adopter hängt allein an der Übergabe an den Architect

**Sub-Area:** *Archivierungs-Träger und Emit-Layer* (`internal/archive`, `internal/emit`,
[MR-072](../../../../../../harness/conventions/done/MR-072-review-report-bekommt-beim-archivieren-einen-stub.md))

LP 3 des Slices `slice-report-stub-adopter-abweichung` liefert die Mitlieferung des
[MR-072](../../../../../../harness/conventions/done/MR-072-review-report-bekommt-beim-archivieren-einen-stub.md)-Adaptions-Eintrags zur emittierten `harness/conventions/` — die **Wahl** am Träger
(kein Report-Stub als Baseline-Konformität oder Report-Stub mit
[ADR-0061](../../../../adr/0061-review-report-bekommt-beim-archivieren-einen-stub.md)-Fassung,
mit dokumentiertem Default) ist nicht implementiert, sondern als Übergabe-Artefakt an den
Architect ausgesprochen (Review-Report `docs/reviews/2026-11-30-slice-report-stub-adopter-abweichung.md`
§LP3-Übergabe). Bis die Folge-ADR fällt, trägt der Adopter die Abweichung unentschieden:
ein Ziel läuft mit dem Default der Auslöse-Instanz, ohne dass eine Entscheidung es
regelt. Die Klasse umfasst nur den Adopter-Emit — die Dogfood-Fassung ist durch
[MR-072](../../../../../../harness/conventions/done/MR-072-review-report-bekommt-beim-archivieren-einen-stub.md)
entschieden und ausdrücklich nicht Gegenstand.
