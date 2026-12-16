# Review — S19-28 The composer becomes a page of the graph

**Verdict:** round 1: Fits with changes — Not ready. Round 2 pending.
**Rounds:** 1 so far. **Reviewers:** maintainability (pr-reviewer, session model), executability (pr-reviewer, sonnet). The brief S19-D13 was reviewed in the same round.

## To user

- Answered before review (user, 2026-12-16): `EvidenceGraphRows.positions` goes in this PR, although it is not kept only for the composer (D-15); `projectCitation` keeps its Subject query for the listed title (D-14).
- The board is not agreed: the plan stays `Blocked — on board S19-D13`.

## Writer's own calls

- Moved the composer's page and components onto the Evidence graph board myself (copied files, page list updated, 2026-12-16); the old composer board is left as it was.
- D-2: a composer location naming neither Citation nor Artifact shows the composer on the default Artifact rather than nothing.
- D-4: leaving the cards for the composer disarms the cite tools.
- D-5: a new `WorkspaceArrivalKind.inPlace` case, so an in-place rewrite never reselects the opening Subject.
- D-9: graph and composer locations carry the Source's name in `sourceTitle` only; Go `Graph` leaves `Title` empty.
- D-11: the composer writes only the location; `followCitation` is deleted.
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

## Cost

Plan: 4,463 words at round 1, 4,945 after the fixes (check-plan-docs info line).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | session model | 148k |
| 1 | executability | sonnet | 114k |
