# Review — S19-17 The composer's two columns

**Verdict:** Fits. Round 1 had three blockers, all fixed; round 2 found three blockers from the fixes and the step order, all fixed. No round 3 (the skill's limit is two)
**Rounds:** 2. **Reviewers:** maintainability, executability

Covers the plan and its brief, [S19-D9](../design/archive/S19-D9-composer-two-columns.md).

## To user
- M-4: a new Citation's metadata. Answered 2026-12-17: **editable before save** — the column is a draft board that Save citation sends with the create (plan D-4, brief CE-7).

## Writer's own calls
- D-6: the clear confirm becomes one modifier with an id prefix, from a second caller.
- D-7: Hide is off and the column forced open while the board holds unconfirmed input or a write in flight, so a resize never unmounts an editor.
- D-9, D-10: scroll offsets keyed by id with `"page"` as the default; the old key is dropped, not decoded (working rule: no legacy decode).
- D-11: one `artifactRows`; the menu row moves beside `EvidenceGraphArtifactSelect`.
- D-13 (from M-5): `updateCitation` loses `metadata:` in Swift only; the Go field stays, as Out "not planned".
- `RememberedFlag` in `Platform/` (from M-7), taking the sidebar and Citations-control flags with their keys unchanged.
- D-4's path: the stop on unconfirmed input runs in the model before the fields save (R2-M-4).
- Strings: four new keys; `metadataBoardUnavailable` reworded to name the way back.

## Round 1

### Executability

| ID | Finding | Answer |
| --- | --- | --- |
| X-1 | Where the board's rows live between a write and the reload was unsaid | Fixed: rows go through the cache (D-3), which also answers M-2 |
| X-2 | The view's width class never reached the model, so Hide could not pick a flag | Fixed: `metadataWidthClass` set from `\.pvWidthClass` (D-5, §6 macOS) |
| X-3 | `ConclusionAnchorRestoreTests` line 49 and `PVScrollMemoryHostedTests.Memory` break on the new signatures | Fixed: STEP-1 names both and how they change |
| X-4 | The write's effects path for the composer was unnamed | Fixed: effects through `context.applyWrite`; `citation_boards` still reloads (D-3, STEP-5) |
| X-5 | A Citation deleted while its board is open | Fixed: §6 Reach rows; `metadataColumnError`, nil leave state (T-7) |
| X-6 | Width change, switch and deleted-Citation edges untested | Fixed: T-6, T-7, T-11 |
| X-7 | Version files and step order | Fixed: STEP-10 names `MARKETING_VERSION`'s three lines and `completed.md` |
| X-8 | `add-workspace-place`'s "Metadata values" line goes stale | Fixed: STEP-10 |

### Maintainability

| ID | Finding | Answer |
| --- | --- | --- |
| M-1 | Blocker: a Citation copy of `SourcePageMetadataHost` | Fixed: one `LiveMetadataBoardHost` (D-2), the Source host replaced |
| M-2 | Blocker: rows held by the host drift from the cached count | Fixed: `.wroteCitationBoard` patch on `.citationsByArtifact` (D-3, T-13, T-5's count) |
| M-3 | Blocker: the board's leave predicate spelled a second time | Fixed: `MetadataBoardModel.unsavedState`, `hasSaveFailure` (D-8) |
| M-4 | The plan's premise that the create sends no metadata is false | To user; answered (above) |
| M-5 | `updateCitation(metadata:)` is dead once the sheet goes | Fixed: D-13 |
| M-6 | The confirm's ids name the Source page | Fixed: D-6's prefix parameter |
| M-7 | A third and fourth hand-rolled defaults flag | Fixed: `RememberedFlag` |
| M-8 | Artifact rows derived twice | Fixed: D-11 |
| M-9 | `metadataLineError` names a line that goes | Fixed: `metadataColumnError`, T-9 |
| M-10 | Docs sweep missed two pages | Fixed: STEP-10 |
| M-11 | §4 Precedent repeated the decisions | Fixed: cut to two sentences |
| M-12 | The brief's collapse forms named no kit parts | Fixed: CE-4 names the Citations control's button and `PVDisclosureButton`; §6 macOS names the VoiceOver hand-off |

## Round 2

Fresh reviewers, given the plan and this log. Every round-1 answer checked as fixed.

### Maintainability (Fits with changes)

| ID | Finding | Answer |
| --- | --- | --- |
| R2-M-1 | Blocker: a `RememberedFlag` read through `UserDefaults` is not observed, so the sidebar and both collapse buttons stop redrawing | Fixed: an `@Observable` class with a stored value written through; T-12 checks observation |
| R2-M-2 | The create's reply does not carry a board in Swift | Fixed: §6 Reach reads the reloaded list |
| R2-M-3 | `updateCitation`'s returned metadata is dead with the sheet | Fixed: D-13 drops it |
| R2-M-4 | The draft's path from the model to the create was unnamed | Fixed: D-4 names each call; STEP-4 lists `CitationFieldsDraft.swift` |
| R2-M-5 | After a new Citation's save, a dirty draft would ask "Discard changes?" on the way to the cards | Fixed: `syncMetadataBoard()` before `goAfterSave`; AC-1.4 and T-6 |
| R2-M-6 | A draft's confirmed values would keep Hide off until the save | Fixed: D-7 holds Hide only for unconfirmed input or a write in flight (brief CE-6); T-11 |

### Executability (Not executable as ordered)

| ID | Finding | Answer |
| --- | --- | --- |
| R2-X-1 | Blocker: STEP-4 drops `updateCitation(metadata:)` while the sheet still sends it | Fixed: D-13 moves to STEP-7 |
| R2-X-2 | Blocker: the column calls what STEP-5 renames and STEP-7 deletes | Fixed: STEP-5 edits the rename's call site; STEP-7 removes the metadata line |
| R2-X-3 | Typed keys added in STEP-9 are read in STEP-5 and STEP-8 | Fixed: each step adds the keys it reads; STEP-9 removes the dead ones |
| R2-X-4 | A list key's ids are not the Citation id | Fixed: D-3's patch is `follows: nil`, as `typeSuggestionCount()` |
| R2-X-5 | The context's `applyWrite` takes effects only | Fixed: `applyWrite(_:board:)` in STEP-3 |
| R2-X-6 | `FakeStore` ignores a create's draft | Fixed: STEP-4 records `createCitationMetadata` and applies it |
| R2-X-7 | Same as R2-M-2 | Fixed |
| R2-X-8 | `LiveMetadataBoardHost`'s shape was open | Fixed: §6 gives its init |
| R2-X-9 | `id` defaults and the `WorkspaceRevisit` init in tests | Fixed: STEP-1 |
| R2-X-10 | The first save starts both columns at the top | Fixed: noted under Edges as intended |

## After the board (2026-12-17)

The user agreed the board after round 2. The plan moved from Blocked to Planned and took the board's choices, which the brief had left open or which differ from it. These were not reviewed again, because the skill allows two rounds:

- The accordion (CE-4 b): at Regular one panel is open and the other is a rail. Hide, `canHideMetadata` and their strings go. D-7 now keeps both panels mounted and puts focus back on reopen (`MetadataBoardView(isActive:)`), which reverses round 1's rejection of a mounted hidden board: the board asks that nothing is lost on a swap.
- D-5 now has one flag, Regular's open panel. Wide shows both panels and has no state.
- D-14 (new): the rails with their count and unsaved dot, and Done renamed Return to graph, in a pinned bar.
- Panels are 400pt and the rail 44pt (D-1). The swap slides in 260ms and does not animate when Reduce Motion is on.

## Cost

| Reviewer | Round | Model | Tokens |
| --- | --- | --- | --- |
| Maintainability | 1 | opus | ~199k |
| Executability | 1 | sonnet | — |
| Maintainability | 2 | opus | ~133k |
| Executability | 2 | sonnet | ~160k |
