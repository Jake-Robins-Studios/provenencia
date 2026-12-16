# S19-35 — review log

**Plan:** [`S19-35-observation-links-open-graph.md`](S19-35-observation-links-open-graph.md)
**Round 1 (2026-12-16):** maintainability — Fits with changes; executability — Ready with changes.
**Round 2 (2026-12-16):** maintainability — Fits with changes, no new blocker; executability — Ready with changes.
**Verdict:** Fits with changes; Ready with changes (2 rounds). No open item.
**Cost:** plan grew from 3,726 to 4,090 words (10%), mostly the exact commands and test cases the dry run asked for.

## Round 1

| ID | Severity | Finding | Answer |
| --- | --- | --- | --- |
| M-1 | blocker | D-6 and AC-3.2 ignore an old `observationId` key; the working rule says an entry naming a removed field is dropped with the history. §5 said None | **To user → answered.** The user chose to ignore the key (2026-12-16); the working rule is reworded in the map in this PR. The decoder already ignores removed keys (`decodeIfPresent`), and S19-16 shipped the same for the connect keys (`EvidenceGraphSnapshotTests.legacyConnectKeysDecodeAndAreIgnored`). Listed in **Rules this plan bends** |
| X-5 | major | Same as M-1 from the dry run | Folded into M-1 |
| M-2 | blocker | D-9 put a second graph-on-a-Subject builder in `FakeStore` beside the Subject rows' own, with a different ref and title | **Fixed.** D-9: one private `FakeStore.subjectGraphLocation(sourceID:subjectID:)` both groups call; Codebase fit row |
| M-3 | major | `subjectGraph` was a near-twin of `projectSubject` | **Fixed.** D-2: `projectObservation` calls `projectSubject` and keeps its location; the helper and its row are gone |
| M-4 | minor | `SourcesListNavigation`'s doc no longer covers its callers | **Fixed.** D-1 updates the doc comment. The move beside `WorkspaceLocation.evidenceGraph` is not planned: the working rule names this builder |
| M-5 | minor | The removed-field list was written in D-6, Deletes and Scope | **Fixed.** Deletes holds it; D-6 and the Scope row point at it |
| M-6 | nit | The two gone graph rows differed in Title | **Fixed.** D-4: the Observation gone row has `Ref` only, as `projectSubject`'s; `projectListed` fills `Title` for both (T-3) |
| X-1 | blocker | AC-3.1's `rg` matched other messages' `observation_id` in generated code and used a literal `\|` | **Fixed.** STEP-3's Check names three scoped `rg` commands; AC-3.1 points at them |
| X-2 | blocker | `protoc`, its plugins and Xcode are missing in the dry run's container | **Declined.** The implementer runs on the macOS machine, as every Swift PR's does (`scripts/gate.sh` runs Xcode tests); the plan now says where STEP-2 to STEP-4 run (macOS section) and that generated files are never hand-edited (STEP-3) |
| X-3 | major | T-1's table comment and T-2's `ObservationID == ""` check not mentioned | **Fixed.** STEP-1 gives the comment's new words; T-1 gives the new row; T-2 says what replaces the check |
| X-4 | major | T-3's setup and the gone rows' expectations unstated | **Fixed.** T-3 names the setup, the ids and every expected field |
| X-6 | major | STEP-3 carried about ten changes and the commit split was unclear | **Fixed.** Steps reordered: STEP-2 the Swift links, STEP-3 the field removal in Go, proto and Swift as one commit; each step names its commit |
| X-7 | minor | Test edits left to the implementer | **Fixed.** T-7 says what goes, what stays, how the comments read; T-6 names the encoder and the check |
| X-8 | minor | `ref` passed to the helper unstated | **Fixed.** D-2: the Observation's ref |
| X-9 | minor | Small gaps: fake ref/title, no string check, `.citation`'s call, bridge claim | **Fixed.** D-9 says no test reads them; STEP-4 checks the value; D-7 names the `.citation` call; the bridge claim is checked (`EvidenceGraphPlacedBridge.id` is `subject.id`) and Edges says so |

**Moved to S19-28's scope entry (maintainability, not this PR).** Composer locations still carry `subjectId` (`WorkspaceLocation.composer(for:)`), and Go `projectCitation` runs a second query for a scope Subject that only the composer crumb reads; S19-28 removes that crumb and can drop both.

## Round 2

| ID | Severity | Finding | Answer |
| --- | --- | --- | --- |
| M-7 | note | The map's scope entry still said "a helper shared with `projectSubject`" | **Fixed.** The scope entry says "through `projectSubject`" |
| M-8 | note | The S19-28 item lived only in this log | **Fixed.** Added to S19-28's scope entry as an **Added (2026-12-16)** line |
| X-10 | blocker | Status Blocked on M-1 while §12 said None | **Fixed.** The user answered; status Planned; §5 records the answer and the reworded rule |
| X-11 | major | STEP-2's `.citation` call through `composer(for:)` would set `observationId` until STEP-3 | **Fixed.** STEP-2 keeps `focusingObservation: false`; STEP-3 removes the parameter and gives `composer(for:)`'s new doc |
| X-12 | major | D-9's change to Subject rows' ref and title, and the Observation caller's arguments, unstated | **Fixed.** STEP-2 names the arguments and the `rg` that shows no Delete impact test reads them |
| X-13 | minor | T-3 ids and closure, T-7 comment words, the preview's `listed` | **Fixed.** T-3 uses `id[:]` and its own closure; T-7 gives both comments; STEP-2 names `listed` |
| X-14 | minor | Version file and `completed.md` paths | **Fixed.** STEP-5 names them |
