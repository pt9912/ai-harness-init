# Fall-Stamm einem Treiber-Namen gleich — der Stempel liest ihn nicht

**Sub-Area:** `harness/tools/` (TOOLS)

Eine Fall-Urteils-Zeile, deren Fall-Stamm einer der Treiber-Namen-Klassen
gleicht (`worker-<N>`, `vollstaendigkeit`, `zeitschranke`, `host-baum`,
`zeit-bilanz`), liest der Stempel-Parser (`--stamp-keys`) mit derselben Regel
wie eine Treiber-BEFUND-Zeile und schreibt für sie keinen roten Key — die
Stamm-Form ist am Datenträger nicht von der Treiber-Befund-Zeile
unterscheidbar; der Konsum stempelt nichts, was er nicht unterscheidet. Die
Stamm-Form ist je Form unentscheidbar; die Grenze steht benannt in
[`harness/sensors/mutate.md`](../../../../../../harness/sensors/mutate.md) §Konsum.
Ein Umbenennungs- oder Umformungs-Zug der Fall-Dateien wäre eine neue
Konvention, kein Nachzug.
