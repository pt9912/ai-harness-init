# Nachzug-Lesung docker-los nicht durch ein Repo-Werkzeug getragen

**Sub-Area:** `harness/tools/` (Registry-Lesung) · `docs/plan/planning/` (Zug-Form in Plan-Text)

Eine Zusage über einen Registry-Nachzug benennt als Weg die docker-lose anonyme Lesung
(Pflicht-Weg, [ADR-0109](../../../../../../docs/plan/adr/0109-gates-lauefer-docker-los-image-weg-opt-in.md)),
das einzige Repo-Werkzeug für denselben Zug löst docker-getrieben. Zwei Wege, zwei
Beleg-Klassen für denselben Zug ([`LH-QA-02`](../../../../../../spec/lastenheft.md#lh-qa-02--reproduzierbarkeit)).
Die Fehlerrichtung ist *die Weg-Form im Plan ist weiter als der getragene Weg*: Wer den
Plan liest, hält eine docker-lose Wiederholung des Zugs für getragen; die funktional
gleichwertige Lesung über eine handschriftliche curl-Kette (Token + Manifest-GET) ist kein
artefaktgetragener Standard des Repos und trägt darum keinen Wiederhol-Lauf.

Abgrenzung: [`pin-digest-ohne-waechter`](../pin-digest-ohne-waechter/observation.md)
meldet Pin-Stellen ohne Wächter; hier stehen Wächter, nur der Weg der Lesung im Plan
weicht von dem des Werkzeugs ab.
[`anonymes-hub-rate-limit-faerbt-den-nacht-lauf-der-digest-achse`](../anonymes-hub-rate-limit-faerbt-den-nacht-lauf-der-digest-achse/observation.md)
trifft den Farb-Einfluss des Rate-Limits auf den Nacht-Lauf, nicht die Weg-Form im Plan.
