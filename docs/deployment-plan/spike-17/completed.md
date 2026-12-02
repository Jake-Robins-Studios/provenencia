# Spike 17 — Completed

One short paragraph per landed PR, newest first.

**S17-02 — Kind colors keyed by type** ([#1085](https://github.com/Jake-Robins-Studios/provenencia/pull/1085)). Swift's design system owns one color set per primary kind, keyed by the subject type key; the engine sends no color. A type key with no set draws neutral, never person, and a test fails when `PVKindColorSet` and `EvidencePrimaryKind` differ. The graph palette offers the placeable kinds in `PaletteSort` order, as the citation composer does. The Source strip's type name on Properties draws in the primary text color.

**S17-16 — Engine-owned title rule** ([#1080](https://github.com/Jake-Robins-Studios/provenencia/pull/1080)). The engine decides what titles a Conclusion handle: its recorded name, else its working label, else its ref. Each summary carries that title source, `vocabkey` declares each kind's title Property, and Swift draws what it is sent. List order and search read the same rule. Promote's already-promoted rows, a graph card's membership line and the delete and unpromote confirms now title a handle as the lists do.

**S17-01 — Engine kind registry** ([#1073](https://github.com/Jake-Robins-Studios/provenencia/pull/1073)). Every Go place that switched on person, event and place reads a table keyed by kind: workspace location, summary readers, search match text, the FFI summary and detail wire. `vocabkeytest.Unbuilt` and a guard test per table let a kind be primary before every layer is built for it. Nav counts are a list of section and count on the wire, so the sidebar badges read a section map. No visible change.
