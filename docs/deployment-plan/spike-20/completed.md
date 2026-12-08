# Spike 20 — Completed

One short paragraph per landed PR, newest first. Written by the PR that lands it.

**S20-22 — Search reads stored keys, not every candidate's text** ([#1208](https://github.com/Jake-Robins-Studios/provenencia/pull/1208)). The index stores each document part's comparison key when it writes the document, and ranking reads those keys, so typing a word that thousands of notes hold no longer folds every note: the 3,000-Source note benchmark fell from about 460 ms to about 70 ms. Which hits come back, their order and their snippets are unchanged. Version 0.76.0.

**S20-23 — Timing tests run on the Mac, and CI checks no time** ([#1202](https://github.com/Jake-Robins-Studios/provenencia/pull/1202)). A time budget is checked only in `check-pr`'s new `go-perf` step on the Mac, at full size, one package at a time; CI and the ordinary runs run the same tests on a small fixture and check no time. Every Go timing check runs on `core/perftest` (the median of 7, then of 21 when over; a `Perf` test name; one JSON line per figure, reported against `main` by `scripts/perf-report.py`). The guards on an algorithm count work instead (`core/workcount`, the rows a write reports, `perftest.Linear`, `perftest.AtMost`), and every budget was set again from idle Mac medians.

**S20-02Q — A web address keeps the case it was typed in** ([#1197](https://github.com/Jake-Robins-Studios/provenencia/pull/1197)). A pasted address such as a Drive link is stored and opened as typed: only its scheme and host are lower-cased, and its path, query, fragment and user info keep their case. Addresses already stored in lower case stay so. Version 0.75.4.

**S20-01 — Search survives accents and keeps name words** ([#1195](https://github.com/Jake-Robins-Studios/provenencia/pull/1195)). A note with accented letters is found and its snippet reads as text, cut from the original between letters. A kind word beside another word still sorts its kind first and is also searched as text, held where a word starts, so "Even Hansen" and "Mary Place" find the person first. "Soby-Kirke" finds "Søby Kirke register", and a pasted NUL no longer returns SQLite's error. Version 0.75.2.
