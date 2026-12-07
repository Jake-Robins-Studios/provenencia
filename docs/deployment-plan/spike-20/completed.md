# Spike 20 — Completed

One short paragraph per landed PR, newest first. Written by the PR that lands it.

**S20-01 — Search survives accents and keeps name words** ([#1195](https://github.com/Jake-Robins-Studios/provenencia/pull/1195)). A note with accented letters is found and its snippet reads as text, cut from the original between letters. A kind word beside another word still sorts its kind first and is also searched as text, held where a word starts, so "Even Hansen" and "Mary Place" find the person first. "Soby-Kirke" finds "Søby Kirke register", and a pasted NUL no longer returns SQLite's error. Version 0.75.2.
