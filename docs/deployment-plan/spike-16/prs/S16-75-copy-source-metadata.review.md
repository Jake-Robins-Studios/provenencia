# Review — S16-75 Copy Source edits each metadata value

**Verdict:** Fits with changes — Ready with changes; every blocker Fixed except the undrawn board (To user). Two rounds, the cap
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet). Documents: the plan and the S16-D17 brief

## To user
- Agree the S16-D17 board, and say how it reaches the implementer. Recommendation: the Artifact link with frame names, as S16-74's **Board** line, and §6 describing each frame in words.
- M-7 (declined below): one `DraftBoardTarget` enum for the three exclusive board modes instead of a third optional parameter. Recommendation: log it, not this PR.

## Writer's own calls
- The Metadata tick goes with no replacement: every copy carries the original's metadata and layout (dismissals included), with the board's edits over it; clearing values is how to leave them out (D-2).
- No board re-read when the date changes; requirements reflect the date at the last read (Out, not planned).
- The board's failure uses its own copy, never the mapped `sourcemetadata.invalid` text (D-8).
- While a type change's read runs, the board is dimmed and disabled; no progress control (brief CM-5).
- The board's label reuses `copySourceMetadata` ("Metadata").

## Round 1

### X-1 · blocker · Board not agreed
**Answer:** To user — the plan stays `Blocked — on board S16-D17` by design (plan-pr step 3).

### X-2 · blocker · Publisher is not needed for Book
Book's full and list formats put `{meta.publisher}` inside an optional group (`core/database/sourcevocab/registry.go`); only `{meta.author}` is outside one.
**Answer:** Fixed — AC-2.1, T-5, §10 step 3 and brief frames 5 and the fixture note say Author alone is needed.

### X-3 · major · T-5 fixture and assertions
**Answer:** Fixed — T-5 names its own fixture, subtest name, draft values and layout, and the keys asserted.

### X-4 · major · Go test rows inexact
**Answer:** Fixed — §4 Tests row lists every `Metadata: true`, "nothing chosen" and the two `copyArtifactMetadata` cases; STEP-1 gives the rule for a test that asserted no metadata; T-1 is marked existing.

### X-5 · major · T-4's file; GoStore mapping untested
**Answer:** Fixed — STEP-3 names `MetadataDraftHostTests.swift`; GoStore mapping has no unit test by `swift-tests.mdc`, checked by §10 step 3.

### X-6 · major · Opening annotator and board state unplaced
**Answer:** Fixed — D-4 (annotator built in `init`), D-7 (one opening task), D-8 (one `BoardPhase`), with M-2 and M-3.

### X-7 · major · `didSet` and `init`
**Answer:** Fixed — D-6 says `didSet` does not run in `init`, so the opening read reads the prefill's type. `didSet` on `@Observable` stored properties already ships (`SourcesModel.swift` `settings`).

### X-8 · minor · Label wrapping left open
**Answer:** Fixed — D-10 (M-4): `DraftMetadataBoardField` takes the load state; the label shows in every state.

### X-9 · minor · Smaller choices
**Answer:** Fixed — FakeStore key is a branch in `draftBoardKey`; reads are held with the existing `draftMetadataBoardHold`; STEP-2 checks with `xcodebuild build-for-testing`; STEP-1 says the state between steps; the sweep includes `Localizable.xcstrings`; T-6's expected draft is stated. The version check stays `scripts/check-pr.sh` (the header names all four `MARKETING_VERSION` lines).

### M-1 · blocker · A second re-read loop in `MetadataDraftHost`
**Answer:** Fixed — D-5 rewritten: `rereadRows()` sets `rowsDue` and calls the existing `reread`; the one reply-apply step (`copyRequirements`, `copySettled` after S15-41) replaces rows while the flag is set. No loop, no Task cancellation for re-reads; T-7, T-8 rewritten; the `generation` stop condition removed.

### M-2 · major · Join fields through `session.readyValue`
**Answer:** Fixed — D-7: one board task warms the list, reads, and awaits `readyValue`; `hasFields`, `fieldsArrived()` and the view hook are gone.

### M-3 · major · Three loose state values
**Answer:** Fixed — D-8: `BoardPhase` (`opening`, `ready`, `rereading`, `failed(board?)`); state, `board` and `isReadingBoard` are computed from it. `PVFormLoadState.combining` is not needed once the fields failure is a nil `readyValue`.

### M-4 · major · Label over the loading state
**Answer:** Fixed — D-10: `DraftMetadataBoardField` gains an optional load state and draws `PVField { PVFormLoadArea { MetadataBoardView } }`, as the Artifact sheet's graph links; brief CM-6, CM-7 and the inventory say so.

### M-5 · major · Guidance made false
**Answer:** Fixed — STEP-8 and the DoD update `docs/macos-client-patterns.md` "A draft board re-reads its requirements"; STEP-4 rewrites `markSaved`'s comment; Edges says why `draft_board_scenarios.json` gains no scenario (no Swift rule mirrors the engine: the rows are the reply).

### M-6 · major · Overlap with S15-41
**Answer:** Fixed — §4 and Risks name `copySettled`; either landing order works because `rowsDue` rides the one apply step; the map's S16-75 scope entry says so.

### M-7 · minor · Third optional mode parameter
**Answer:** Declined for this PR — the enum would change every `draftMetadataBoardCalls` reader in `ProvenenciaTests` (31 references read `.parents` and `.owner`) and both existing callers for no behaviour; the struct is renamed `CatalogNewSource` as suggested. To user as a log item.

### M-8 · minor · Parallel FakeStore list
**Answer:** Fixed — `FakeStore.CopySourceCall`, as `CopySourceTypeCall`; `copySourceCalls` holds it.

### M-9 · minor · CM-5 invites a progress control
**Answer:** Fixed — CM-5 pinned to the disabled look.

### M-10 · minor · Written twice; a review ID
**Answer:** Fixed — Precedent points at D-9; D-10 points at Strings; D-11 no longer repeats Codebase fit; D-8 states the rule instead of the review ID.

## Round 2

### X-1 · blocker · STEP-2 breaks the test build
**Answer:** Fixed — STEP-2's Files include `SourceCopyModelTests.swift`; its `copySourceCalls.last` readers go through `.fields`; Codebase fit corrected.

### X-2 · major · No rule for a failed row re-read
**Answer:** Fixed by M-11's shape — D-5's `rowsState` goes `failed` when a current read throws while `due`; T-7 and T-11 pin it.

### X-3 · major · T-3 fixture and refused value open
**Answer:** Fixed — T-3 names the fixture (`copySourceFixture` + `SetMetadata` of `page` and `url`), the draft, and the refused value (`url` "not a link" → `sourcemetadata.ErrInvalid`, `normalizeValue`). Brief CM-8's example changed to a URL (no date data type exists).

### X-4 · major · `DraftMetadataBoardField` shape half specified
**Answer:** Fixed — D-10: `board: MetadataBoardModel?`, defaults for the other sheets, not `compact`, the field's own prefix and ids.

### X-5 · minor · Two loose paths
**Answer:** Fixed — full paths for `Localizable.xcstrings` and `completed.md`.

### X-6 · minor · Cancelled opening task unguarded
**Answer:** Fixed — D-6: the task returns without touching `phase` when cancelled.

### X-7 · minor · `isDirty` composition
**Answer:** Fixed — D-9 states the expression.

### M-11 · blocker · `rereadRows` can finish before its rows arrive
**Answer:** Fixed — D-5: `rowsState` (`idle`, `due`, `failed`) set in the apply step, `currentReply`'s failure, `set`'s re-read condition and refusal path, and `markSaved`; `onRowsReplaced` resets the buffers when the rows land; D-8 reads the host's rows state for `isReadingBoard` and the failure, and `BoardPhase` drops `rereading`. T-7, T-8 and T-12 add the held-save, refusal and failure cases.

### M-12 · blocker · AC-2.1, AC-2.2 and manual check 3 contradict the engine
A valued field stays a saved row under any type (`sourcemetadata.buildEntries`).
**Answer:** Fixed — AC-2.1 starts from AC-1.2's edits (Column cleared) and states the valued case; AC-2.2 puts Column back too; manual check 3 clears Column first.

Round 2 is the cap; the writer's fixes to M-11 and M-12 are not re-reviewed. The implementer's first check is T-7.

## Cost
Plan: 5,594 words at round 1, 6,090 after round 1's answers, 6,417 at the verdict (check-plan-docs info line).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 200k |
| 1 | executability | sonnet | 129k |
| 2 | maintainability | opus | 117k |
| 2 | executability | sonnet | 121k |
