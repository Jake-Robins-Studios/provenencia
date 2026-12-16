# Review — S19-28 The composer becomes a page of the graph

**Verdict:** Ready with changes (round 3, at the user's ask); its findings are answered Fixed below.
**Rounds:** 3 (the third, executability only, asked by the user 2026-12-16 to check round 2's fixes). **Reviewers:** maintainability (pr-reviewer, session model), executability (pr-reviewer, sonnet). The brief S19-D13 was reviewed in the same round.

## To user

- Answered before review (user, 2026-12-16): `EvidenceGraphRows.positions` goes in this PR, although it is not kept only for the composer (D-15); `projectCitation` keeps its Subject query for the listed title (D-14).
- The board was agreed (user, 2026-12-16); its crumbs and Back menu match AC-2.1 and AC-2.3, so the plan is `Planned`.
- Round 2's blockers were fixed after the last round, so no reviewer has checked those fixes. Answered (user, 2026-12-16): round 3 ran; no new blocker.

## Writer's own calls

- Moved the composer's page and components onto the Evidence graph board myself (copied files, page list updated, 2026-12-16); the old composer board is left as it was.
- D-2: a composer location naming neither Citation nor Artifact shows the composer on the default Artifact rather than nothing.
- D-4: leaving the cards for the composer disarms the cite tools.
- D-5: a new `WorkspaceArrivalKind.inPlace` case, passed only by the rewrites that keep the mount, so they never reselect the opening Subject.
- D-9: graph and composer locations carry the Source's name in `sourceTitle` only; Go `Graph` leaves `Title` empty.
- D-11: the composer writes the location once per identity change, after it has resolved; `followCitation` becomes `followComposer`. After a delete of the open Citation the entry names its Artifact only.
- D-3: a composer opened cold still warms the graph's keys, so Done reads nothing.
- D-12: a Done pressed while the leave check holds does nothing.
- The opening Subject reselects on Back to an entry that named it (it is a move, not a rewrite).

## Round 1

### M-1 · blocker · `commitCount` is a second commit signal beside `onLocationCommit`
**Answer:** Fixed — D-5, D-6, D-7: the request goes through `connect(to:)`'s hook (`selectFromComposer` renamed `applyGraphLocation(_:kind:)`) into `EvidenceGraphViewMemory`; `commitCount` and its `.onChange` are gone. The composer observes `currentLocation` (D-10), the pattern `add-workspace-location` teaches.

### X-2 · blocker · An in-place graph rewrite reselects and recentres the opening Subject
**Answer:** Fixed — D-5: `replaceCurrent` commits `.inPlace`; D-6 requests only on other kinds. T-6 pins `followArtifact` on the cards as no request, a coalesced `go` and Back as one each.

### X-1 · blocker · Who owns the composer model, and how a commit reaches it
**Answer:** Fixed — D-10: the composer view keeps its `@State` model and calls `follow(location:)` from its own `.onChange(of: navigation.currentLocation)`; the model's init loads the opening location, so no `initial:` call.

### M-2 · major · `title` on graph and composer locations becomes an unread copy
**Answer:** Fixed — D-9: `sourceTitle` only; builders, Go `Graph` and the two stale comments in Deletes.

### M-3 · major · The loading gate belongs to the cards page
**Answer:** Fixed — D-16: `WorkspaceSession.evidenceGraphIsRead(graphID:)` from `EvidenceGraphSnapshotKeys`; `EvidenceGraphContent` owns the progress; the root has none (D-3).

### M-4 · major · `follow(location:)` adds the reverse direction of a sync loop
**Answer:** Fixed — D-11: one writer. Switches and creates write the location; `follow` is the only loader; `followCitation` loses its last caller and goes.

### M-5 · major · D-6 and D-10 bend `add-workspace-place` line 93
**Answer:** Fixed — listed under **Rules this plan bends** with working rule 81 (user, 2026-12-10) as the answer; STEP-9 rewrites the line citing `.conclusionDetail`, now the plan's precedent.

### X-3 · major · `follow(location:)` leaves cases open
**Answer:** Fixed — D-10 names each case (Citation, Artifact only, neither, load failure) and runs through `startIdentitySwitch`; T-7 covers them. Looping ends because `follow` compares with what is open and the model writes only on a user switch or a create (D-11).

### X-4 · major · The gate has no behavior when the positions read fails
**Answer:** Fixed — D-16: a failed key counts as answered and the existing read-error callout shows; an empty map is a value. `EvidenceGraphKeyRoutingHostedTests` is in §4 and hosts T-15.

### X-5 · major · STEP-1's check and the test list under-cover the breakage
**Answer:** Fixed — STEP-1 runs the whole Swift target; §4 lists `CatalogQueryRegistryTests` 356–402 and `EvidenceGraphSnapshotTests` 184–195 (replaced by T-13) and the true counts; D-17 gives the helper's full signature.

### X-6 · major · STEP-2 builders have unmade choices
**Answer:** Fixed — D-8 (graph surfaces only), D-9 (no `title`), STEP-2 (FakeStore as Go's `projectCitation`), D-12 (`page` named). Old entries' `title` is not read once D-9 lands; no legacy decode (working rule).

### X-7 · major · Go D-14 detail left open
**Answer:** Fixed — D-14 adds `src.ref` and leaves the not-found branch; T-11 gives both rows' expected values.

### M-6 · minor · `EvidenceGraphFocusRequest` breaks the request idiom
**Answer:** Fixed — D-7: `focusPoint` with an `Int` `focusRequest`, as `revealRequest`.

### M-7 · minor · Test seeding helper cannot seed both
**Answer:** Fixed — D-17.

### M-8 · minor · Brief inventory names
**Answer:** Fixed — S19-D13 §6: cards page `EvidenceGraphContent`; history menus are feature chrome in `WorkspaceToolbar.historyButton`.

### X-8 · minor · Checks that cannot show the step is right
**Answer:** Fixed — T-15 (hosted) covers STEP-4: the composer replaces the canvas and the camera survives. "No graph read" stays a manual check (§10 step 2): FakeStore does not record `listSubjects`.

### X-9 · minor · Temptations without an Out line
**Answer:** Fixed — D-4 moves the cursor's `.onChange` too; Deletes names the `openingSubjectID:` parameters. `waitForGraph` is already gone and is not named.

### X-10 · minor · Brief: Wide for the Back menu, frame checks
**Answer:** Fixed — CG-W1 draws the menu at Regular only. Declined the rest: the copied page keeps its frame ids (`co1a`, `co1b`), which `cg-1a` and `cg-1b` reuse.

### M-9 · nit · A comment pointing Go's composer location at the Swift transform
Logged.

### M-10 · nit · The (0, 0) placeholder cell
Folded into D-15's wording.

## Round 2

The reviewers found that M-1, X-2 and M-4's round-1 answers broke against the code; those are the blockers below.

### M-11 · blocker · `openRequest` is put in the graph memory that is declared unobserved
**Answer:** Fixed — D-6, Codebase fit: `graphOpenRequests` (observed, `private(set)`) beside `graphCitationMemory`; `graphViews` keeps the camera only. STEP-8 adds `catalog-caches.md` 66.

### M-12 / X-11 · blocker · An Artifact switch knows its Citation only after an async read
**Answer:** Fixed — D-11: the model keeps today's async identity work and writes once, at its end (`writeLocation()` from `prepare()`, `presentAfterIdentityChange()` and a create). D-10: `follow` loads only locations the composer did not write. Stop condition 1 replaced; T-9 adds the Artifact switch and the delete.

### M-13 · blocker · `.inPlace` on every `replaceCurrent` also covers the Source correction
**Answer:** Fixed — D-5: `replaceCurrent(with:kind:)`, default `.push`; only `followArtifact` and `followComposer` pass `.inPlace`. Edges "Other writers" and T-6 (correction → +1).

### X-12 · blocker · `onCitationChange`'s writes, the delete of the open Citation, `prepare()`
**Answer:** Fixed — D-11: `onCitationChange` goes (Deletes); the delete writes the Artifact-only entry; D-10: `prepare()` stays the view's `.task`, reading the opening location.

### X-13 · blocker · Remounting the cards re-fires the centring
**Answer:** Fixed — D-7: `pendingFocus`, observed with `initial: true` and cleared once centred; a remount finds nil and keeps the restored camera. The root observes the request, so a cold open is not missed.

### X-14 · major · Content's handles once the root has no gate
**Answer:** Fixed — D-3: the two-handle check wraps the cards only; `prepare` warms the graph keys on a composer open too (so Done reads nothing). STEP-1 says the root's check stays until STEP-3.

### X-15 · major · Which locations the transforms take
**Answer:** Fixed — D-8: `.graph` and `.citationComposer`, never Promote. `WorkspaceToolbar.swift` 209 is in STEP-6 only.

### X-16 · major · Go tests the plan did not list
**Answer:** Fixed — §4, STEP-7, T-11: `core/search/graphs_test.go` 81, 210, all six `TestLocationsNameTheirGraph` rows, `./core/search` in the check. D-9: the search hit's `Subtitle` is unchanged; no app reader of a graph location's `title` outside the labels (checked with `rg`).

### X-17 · major · The test target will not compile between steps
**Answer:** Fixed — Steps open with "each step rewrites the tests that use what it changes"; STEP-3 and STEP-4 merged (the root builds the composer from `CitationComposerEntry(location:)` until STEP-5); `SourceGraphFormModelTests` in §4.

### X-18 · minor · Smaller gaps
**Answer:** Fixed — the opening request at construction (D-7, root `initial: true`); Done while held (D-12); `.inPlace` naming (D-5); Promote labels (D-9); `placed(at:)` before the positions key (Edges). The constructor count is now 27 in 6 test files.

### M-14 · nit · Two stale doc comments under D-15
Added to Deletes.

## Round 3

Executability only. Every round-2 answer held against the code, with the gaps below. No blocker.

### X-19 · major · The composer's constructors once `entry` goes
**Answer:** Fixed — D-10: model and view take `sourceID`, `graphID`, `opening: WorkspaceLocation` from the root; `prepare()` reads `opening`. The STEP-3 interim shows nothing for a location naming neither, until STEP-5; T-3 checks the registry only.

### X-20 · major · The new Artifact's Citations key is not visible while the switch loads
**Answer:** Fixed — D-11 accepts it: the switch warms and reads the key itself, and it turns visible at the write. Writing the Artifact early is the intermediate state D-11 removes.

### X-21 · major · A cancelled switch could still write
**Answer:** Fixed — D-11: `writeLocation()` does nothing when the task is cancelled; T-9 adds the overtaken switch.

### X-22 · major · Which location the Save's guard compares with
**Answer:** Fixed — D-12: `from: page.showingComposer(…saved ids)`, `page` read before the save, so the guard still holds.

### X-23 · minor · The root's accessibility identifier
**Answer:** Fixed — D-3: it wraps the cards only.

### X-24 · minor · `requestOpen(nil)`, eviction, clearing the focus
**Answer:** Fixed — D-7: nil does nothing; `clearPendingFocus()`. D-6: `evictDeleted(by:)` drops the request.

### X-25 · minor · T-14, T-15, AC-4.2
**Answer:** Fixed — T-14 seeds the rules key; T-15 names `graphCamera(for:)` and `navigation.go`. AC-4.2 stays at the session test: the progress view is the existing one.

### X-26 · minor · The transforms' other fields
**Answer:** Fixed — D-8: `ref` (the Source's) kept, `pageSection` cleared.

### Order note · STEP-4 names `followComposer` before STEP-5 renames it
**Answer:** Fixed — STEP-4: `followCitation` passes `.inPlace` until the rename.

## Cost

Plan: 4,463 words at round 1, 4,945 after round 1's fixes, 5,127 after round 2's, trimmed to 4,907; 4,897 after round 3's fixes and a trim (check-plan-docs info line).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | session model | 148k |
| 1 | executability | sonnet | 114k |
| 2 | maintainability | session model | 100k |
| 2 | executability | sonnet | 108k |
| 3 | executability | sonnet | 131k |
