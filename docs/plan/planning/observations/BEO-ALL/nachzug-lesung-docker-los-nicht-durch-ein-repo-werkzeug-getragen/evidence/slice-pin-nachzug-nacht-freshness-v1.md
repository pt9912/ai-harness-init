**Vorgang:** slice-pin-nachzug-nacht-freshness-v1
**Fund:** LP2 formulierte den Digest-Nachzug als „anonymer OCI-Zug docker-los" (Plan §1,
je [ADR-0109](../../../../../docs/plan/adr/0109-gates-lauefer-docker-los-image-weg-opt-in.md)); das
einzige Repo-Werkzeug für dieselbe Lesung (`harness/tools/digest-freshness.sh`,
`make freshness-digest`) löst über `docker buildx imagetools inspect` — docker-getrieben.
Der Review trägt den Befund als F-1 (INFO), der Verifier bestätigt ihn als Form-Befund
(LP2); funktional keine Lücke — beide Lesungen (buildx und curl-Kette) fuhr der
Verifier-Lauf an demselben Host Exit 0.
**Quellen:** `docs/reviews/2026-11-29-slice-pin-nachzug-nacht-freshness-v1.md` (F-1) ·
`docs/reviews/2026-11-29-slice-pin-nachzug-nacht-freshness-v1-verify.md` (LP2).
