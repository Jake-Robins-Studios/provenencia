# Spike 17 — Completed

One short paragraph per landed PR, newest first.

**S17-02 — App kind colors from the engine** ([#1085](https://github.com/Jake-Robins-Studios/provenencia/pull/1085)). The engine names each kind's color set and Swift's `PVKindColorSet` owns its five roles; the string switches and the person fallback are gone, and a kind with no known set draws neutral. A parity test fails when the engine can name a set Swift cannot draw. The Evidence graph palette offers the engine's placeable kinds in `PaletteSort` order, as the citation composer does, and the graph waits for the vocabulary before drawing cards. No visible change.

**S17-16 — Engine-owned title rule** ([#1080](https://github.com/Jake-Robins-Studios/provenencia/pull/1080)). The engine decides what titles a Conclusion handle: its recorded name, else its working label, else its ref. Each summary carries that title source, `vocabkey` declares each kind's title Property, and Swift draws what it is sent. List order and search read the same rule. Promote's already-promoted rows, a graph card's membership line and the delete and unpromote confirms now title a handle as the lists do.

**S17-01 — Engine kind registry** ([#1073](https://github.com/Jake-Robins-Studios/provenencia/pull/1073)). Every Go place that switched on person, event and place reads a table keyed by kind: workspace location, summary readers, search match text, the FFI summary and detail wire. `vocabkeytest.Unbuilt` and a guard test per table let a kind be primary before every layer is built for it. Nav counts are a list of section and count on the wire, so the sidebar badges read a section map. No visible change.
