# Spike 17 — Completed

One short paragraph per landed PR, newest first.

**S17-01 — Engine kind registry** ([#1073](https://github.com/Jake-Robins-Studios/provenencia/pull/1073)). Every Go place that switched on person, event and place reads a table keyed by kind: workspace location, summary readers, search match text, the FFI summary and detail wire. `vocabkeytest.Unbuilt` and a guard test per table let a kind be primary before every layer is built for it. Nav counts are a list of section and count on the wire, so the sidebar badges read a section map. No visible change.
