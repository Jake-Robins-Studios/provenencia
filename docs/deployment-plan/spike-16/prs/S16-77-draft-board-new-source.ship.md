# Ship log — S16-77 A draft board for a new Source

**Plan:** [`S16-77-draft-board-new-source.md`](S16-77-draft-board-new-source.md) · **Branch:** `s16-77-draft-board-new-source` · **PR:** #1042
**State:** ready

## Round 0 — implement
Head `da86caf3b`. Gate PASS (orchestrator run). Report deviations: T-5 asserts no Source other than the original (`countFor` takes an id); T-6 drops its Artifact-board date_requirement check (T-8 covers it); handler doc refusal reworded to "a Source level with neither an owner nor a new Source"; added test helper `seededTypeOf`. All recorded in the plan's Landed note.

## Round 1 — review
Reviewers: CON, MNT, UX, SEC+PRF. Skipped: none. (UX routed by the regenerated `engine.pb.swift` only.)


| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1 | CON | minor | T-3 does not compare an existing Source's draft-board `Date` with its saved board | Fix now → F-1 | verified: the `sourceOwner` row compares `boardView(plain.Entries)` only |
| MNT-1 | MNT | minor | `Overlay` stays exported beside the one entry point `OverlayTx` | Fix now → F-2 | verified: `rg "Overlay\(" core api` finds only `OverlayTx` (`sourcemetadata.go:456`) outside tests; supersedes the plan's Current-state "Reused as is" for the name only |
| MNT-2 | MNT | minor | "the board the sheet read" subtest hand-rolls a weaker copy of `workspaceKeys` | Fix now → F-3 | same-pass cleanup; the local `key` drops `SortOrder` and `Suggested` |
| UX-note | UX | — | S16-75's board-load failure would show the save-refusal text for `sourcemetadata.invalid` | Later PR | written into the S16-75 map scope entry (**Ships**, load-failure copy) |
| SEC-note | SEC | — | `datevalue.CitationDisplay` has no fuzz target; this PR is its first unvalidated-date path | Follow-up → dropped (user, 2026-11-29) | random probe 6M inputs, 0 panics; `printedParts` drops a month outside 1–12 before the only index; dispatch recovers; the form checks dates and the copy write validates, so only an out-of-app caller sends an odd one (rule from S15-05) |

UX: no findings. SEC+PRF: no findings (new-Source read measured 0.86 ms at 60 values; linear in the board).

Nits (logged): `CON-2 · sourcemetadata_test.go TestListDraftWorkspaceNewSource "AC-1.1" · loop over Book's suggestions, not author and publisher only` · `MNT-3 · sourcemetadata.go:977-1058 · two three-way switches over the same modes; pair each mode's check with its build` · `MNT-4 · sourcemetadata_test.go:4395 · seededTypeOf beside ~9 inline sourcetypes.Lookup copies` · `MNT-5 · sourcemetadata_test.go TestSeededDraftBoardMatchesCreate · read the original's draft once, outside the per-pass transaction`

No blocker or major: no round 2 (minors only; the orchestrator reads the fix commits).

### Fix plan 1

**F-1 — T-3 compares the Source owner's draft-board date** (from CON-1)
Files: `core/database/sourcemetadata/sourcemetadata_test.go`.
Failing test first: none (a weak test, not a defect); the added assert must pass against the current code.
Do: in `TestDraftBoardMatchesApply`, for the `sourceOwner(src.ID)` row, read `boardOf(t, c, owner)` and assert `reflect.DeepEqual(plain.Date, saved.Date)`, as AC-1.2's test already does.
Check: `go test -run TestDraftBoardMatchesApply ./core/database/sourcemetadata/` passes; scripts/check-pr.sh PASS.

**F-2 — `Overlay` becomes `overlay`** (from MNT-1)
Files: `core/database/sourcemetadata/sourcemetadata.go`, `core/database/sourcemetadata/sourcemetadata_test.go`, and the plan's Landed note.
Do: rename `Overlay` to unexported `overlay`; its doc says it is `OverlayTx`'s pure step and drops "Apply writes through it, and the draft board reads through it" (that sentence stays on `OverlayTx` only). Update the package tests that call it. Add one line to the plan's Landed note: `Overlay` is unexported (review MNT-1).
Check: `rg -n "\bOverlay\(" core api --type go` prints nothing; `rg -n "\`Overlay\`" docs/source-layer-data-model.md .agents .cursor` prints nothing that names an exported function (fix any hit); scripts/check-pr.sh PASS.

**F-3 — one entries-to-keys step in the sourcecopy tests** (from MNT-2)
Files: `core/database/sourcecopy/sourcecopy_test.go`.
Do: split `workspaceKeys` into `keysOf([]sourcemetadata.WorkspaceEntry) []wsKey` and the read; in `TestCopyMetadataDraft` "the board the sheet read", compare `keysOf(read.Entries)` with the copy's `workspaceKeys(...)` by full `wsKey` equality (`SortOrder`, `Suggested` included) and delete the local `key` struct and both loops. If full equality fails, report it: that is a defect in D-8, not a test to loosen.
Check: `rg -n "type key struct" core/database/sourcecopy` prints nothing; the subtest passes; scripts/check-pr.sh PASS.

## Round 1 — fix
Head `4a0dc623a`. Gate PASS (orchestrator run). F-1, F-2, F-3 done; no deviation from the fix plan (F-2 also renamed `Overlay` in the `ListDraftWorkspace`/`DraftBoard` docs and an `annotation.go` comment).

Orchestrator read of the fix commits (no round 2: minors only):
- CON-1 **Resolved**: `TestDraftBoardMatchesApply` compares `plain.Date` with `boardOf(...).Date` for the Source owner.
- MNT-1 **Resolved**: `overlay` is unexported; `rg "\bOverlay\(" core api` prints nothing.
- MNT-2 **Resolved**: `keysOf` split out; the subtest compares full `wsKey` (sort order, suggested); local `key` struct gone.

## Result
Gate PASS · CI green · open: none · follow-ups: none (SEC-note dropped by the user) · later PR: UX-note → S16-75 map scope entry · to user: —

## Cost
Plan: 6,132 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 198k |
| 1 | CON | opus | 88k |
| 1 | MNT | opus | 85k |
| 1 | UX | opus | 32k |
| 1 | SEC+PRF | opus | 67k |
| 1 fix | implementer | sonnet | 87k |
| | **Total** | | **643k** |
