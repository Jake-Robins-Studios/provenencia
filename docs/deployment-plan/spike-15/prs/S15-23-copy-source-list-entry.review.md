# Review — S15-23 The Source page copies its source-list entry

**Verdict:** Fits with changes — Ready with changes (round 3; every finding Fixed or logged; no open blocker). Plan status Planned
**Rounds:** 3 (round 3 after the board moved the copy into a ⋮ Source menu). **Reviewers:** maintainability (opus), executability (sonnet)

## To user

- Round 1 Reshape (M-1): answered by the user (2026-11-30): render on demand, hold nothing; then a `has_list_format` flag on Source types to hide the copy for a type with no list format.
- The agreed board (2026-11-30) moved the copy from the Metadata header into a new ⋮ Source menu at the header's top right, which also takes the Copy… and Delete icon buttons. The brief, the plan and the map row follow the board.

## Writer's own calls

- An empty render shows an info toast "Nothing to copy: the source-list entry is empty." (plan D-4; drawn on the board, `d19-4`).
- `has_list_format` goes through `blankFormat`, the one blank test `Formats.Parse` also calls, in `sourcetypes.columns`, so every type read carries it (D-2).
- The row is absent while the types list is unloaded or lacks the Source's type.
- `CatalogCitationRender.isEmpty` replaces three inline checks (D-6).
- The action-menu keyboard re-seeds when its rows change while open (D-8): a kit change every action menu gains.
- Delete Source… is a plain row, as drawn; the DeleteImpact confirm carries the danger (D-7).
- The map's Check named italics on a census entry; the seeded census list format has none. It now uses a book Source.

## Round 1

### M-1 · blocker · The held render is a cache kept outside the query registry, with its own refresh signal
The section model held `renderCitationPreview`'s result and re-rendered through `.task(id: Inputs)`, against `docs/macos-client-patterns.md` "Cache contract" rules 1 and 5; a registry key held while shown (as `ProvenanceSheetHost`) was proposed.
**Answer:** To user → the user chose neither: render on click and hold nothing (2026-11-30). D-1; the section model, `Inputs` and the hand-written cancel guard are gone.

### M-2 · blocker · D-5 adds a second "Source not found" rule beside `SourcePageContext.fail`
**Answer:** Fixed — D-5 routes every error through `context.fail`; T-7 pins the not-found case.

### M-3 · major · A hand-written supersede guard instead of `LatestCall`
**Answer:** Fixed by the reshape — no result is held or superseded; the button is disabled while its one render runs (D-3, AC-3.4).

### M-4 · major · Codebase fit leaves out existing code that does this job
**Answer:** Fixed — Codebase fit names `ProvenanceSheetHost`, `LatestCall`, `SourcePageContext.fail`, `PVToastList.add(…, replacing:)` and `SourceTypeFormatsModel` with the reason each is or is not reused.

### M-5 · major · A fourth hand-written "is this render empty" check
**Answer:** Fixed — D-6, STEP-4: `CatalogCitationRender.isEmpty`, the three existing checks moved onto it.

### M-6 · minor · Repeated failures pile up toasts
**Answer:** Declined — after the reshape each toast answers one click; nothing re-renders on its own.

### M-7 · minor · The new copy keys do not follow their siblings' names
**Answer:** Fixed — § 6 Strings follows `L10n.ProvenanceSheet` (`copyWordSourceList`, `copySourceListEntry`, `sourceListEntryCopied`).

### M-8 · minor · Facts stated twice
**Answer:** Fixed — the call arguments live in D-4 only; ACs and tests point to it.

### X-1 · blocker · The plan is Blocked, unreviewed and has no agreed board
**Answer:** Declined — that is the plan's state by design: it stays `Blocked — on board S15-D19` until the user agrees the board.

### X-2 · blocker · The re-render key re-renders on Artifact and note writes
`CatalogSource.updated` and the cover fields change on every write under the Source.
**Answer:** Fixed by the reshape — no re-render key; each click renders.

### X-3 · blocker · STEP-1's check cannot pass before STEP-2
**Answer:** Fixed — strings (STEP-5) come before the page step (STEP-6), whose tests assert the toast titles.

### X-4 · major · `sources.not_found` handling is ambiguous
**Answer:** Fixed — D-5 calls `context.fail` (it sets `gone`); AC-3.2, T-7.

### X-5 · major · Cancellation in `render` is under-specified
**Answer:** Fixed by the reshape — no cancellation path remains.

### X-6 · major · Details the Steps assume but the plan does not decide
**Answer:** Fixed — the preview's `.render` is named in § 4; tests name `CoreInvokeError.coded(…, kind: .user, params: [])`; the new suite copies the page helpers (Codebase fit); each string has a comment (§ 6 Strings); `SourceTypeFormatsModel`'s path is given; toasts answer clicks, so none stack.

### X-7 · minor · STEP-3 and DoD checks are manual only
**Answer:** Fixed in part — the page logic is in `SourcePageModel` with T-4 – T-7; placement and Wide stay the manual check, as for every chrome PR.

### X-8 · minor · Docs and version bump are loose
**Answer:** Fixed — STEP-7 updates every link to the brief when it moves; the version line names the next minor at PR time.

## Round 2

Both reviewers confirmed every round-1 answer; M-7 was partial (the toast keys) and is fixed below.

### M2-1 · blocker · `has_list_format` adds a second "blank format" rule in SQL beside `Formats.Parse`
SQLite `TRIM` strips only spaces; `Formats.Parse` uses `strings.TrimSpace`, so a stored "\n" would be offered and render nothing.
**Answer:** Fixed — D-2 and Codebase fit: `columns` reads `citation_list`, `scanType` sets the flag through `blankFormat` (new, `formats.go`), which `Formats.Parse` also calls; T-1 gains a "\t\n" row.

### M-7 (partial) · minor · Toast keys do not follow `L10n.Sources`' `toast…Title`
**Answer:** Fixed — `toastSourceListEntryFailedTitle`, `toastSourceListEntryEmptyTitle`.

### Below the bar (maintainability)
**Answer:** Fixed — Real data now says all 26 seeded types have a list format (T-1b pins it; brief § 2 says "Every seeded type"); STEP-3 updates the DesignSystem README's ClipboardButton row; Next adds names `docs/ideas/citation-formats-apart-from-types.md`; the payload mapping is stated once in D-5.

### X2-1 · blocker · T-1's seeded case cannot live in `sourcetypes`
`sourcevocab` imports `sourcetypes`, and `TestUpsertLookupList` reads no seed.
**Answer:** Fixed — T-1b `TestSeededTypesHaveListFormat` in `core/database/sourcevocab/sourcevocab_test.go`; the Edges line corrected.

### X2-2 · major · "Blank after trimming" differs between SQL and Go
**Answer:** Fixed with M2-1.

### X2-3 · major · `PVClipboardButton(load:)` leaves design choices open
**Answer:** Fixed — § 6 macOS "Loading form": a `Payload` enum, `.fixed` stays synchronous, `.load` runs through `state.start(loading:)` in a task the state holds and `cancel()` cancels, `copy(loading:) async -> Bool` gates the announcement, `.disabled(state.isLoading)` on `control`; T-3 names the held continuation.

### X2-4 · major · `offersSourceListEntry` edges unspecified
**Answer:** Fixed — Codebase fit: `context.session.sourceType(id:)`; false while unloaded or missing.

### X2-5 · major · STEP-2's check cannot tell the Swift half is right
**Answer:** Fixed — STEP-2 adds "the app builds", names both generated files and the protoc plugins.

### X2-6 · minor · T-2 is not writable from its row
**Answer:** Fixed — two cases on a type the case creates with no formats, with the formats sent.

### X2-7 · minor · The payload mapping is unspecified
**Answer:** Fixed — D-5.

### X2-8 · minor · T-7 error construction
**Answer:** Fixed — `FakeStore.sourceNotFound`.

### X2-9 · minor · AC-3.1 is unreachable in the engine
**Answer:** Fixed — Edges says the path is defensive and the fake drives it.

### X2-10 · minor · Header layout at 480pt
**Answer:** Declined — `PVSectionHeader`'s actions HStack with `.fixedSize` holds both labelled buttons (the provenance sheet uses the same button in a 72pt track); the board draws the 480pt side column (`d19-1b`) and manual check 5 verifies it.

## Round 3 (after the board)

Both reviewers confirmed the earlier answers still hold against the refreshed plan. Round-2 answers about the clipboard button's loading form, the DesignSystem README row and the Metadata header layout (X2-3, X2-10) no longer apply: the board removed that button.

### M3-1 · major · Menu rows built in `SourcePageModel`; existing menus build them on a menu type
**Answer:** Fixed — D-7 and Codebase fit: `enum SourcePageMenu` beside the header, shaped as `SourcesRowMenu` (`Actions`, `items(offersListEntry:isBuilding:actions:)`); the model keeps only interaction state; T-7 calls `SourcePageMenu.items`.

### M3-2 · major · A third copy of the page-model test helpers
**Answer:** Fixed — `SourcePageFixtures.swift` (new); `SourcePageModelTests` and `SourceGraphFormModelTests` move onto it in STEP-5; toasts compared through `ToastFixtures`.

### X3-1 · major · Rows redraw while the menu is open, but its keyboard is seeded only at open
**Answer:** Fixed — D-8: `PVActionMenuModifier` re-seeds the keyboard when `PVActionMenuItem.keyboard(items)` changes while open; T-8; manual check 6; the stop condition is rewritten.

### X3-2 · major · Delete Source… loses its danger styling
**Answer:** Fixed — D-7: a plain row, as board `d19-2` draws it; the DeleteImpact confirm carries the danger.

### X3-3 · minor · Fixtures must warm the types list
**Answer:** Fixed — T-7 names `sourceTypesByProject` and `warmFromSession`.

### Below the bar
- `copySourceEntry`'s comment: Fixed (§ 6 Strings).
- `SourceTypeFormatsSection.swift:395` trims the draft in Swift, a copy of the blank rule older than this PR: logged, not in this PR.
- The map links `docs/ideas/copy-source-list-entries.md`, which does not exist: logged for the spike's docs, not in this PR.

## Cost

Plan: 3,274 words at round 1, 4,006 after round 2, 4,538 after round 3: the reshape added the Go and proto layer, the board the menu, the kit keyboard fix and the shared fixture; about the 4,500 budget.

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 159k |
| 1 | executability | sonnet | 133k |
| 2 | maintainability | opus | 167k |
| 2 | executability | sonnet | 152k |
| 3 | maintainability | opus | 165k |
| 3 | executability | sonnet | 136k |
