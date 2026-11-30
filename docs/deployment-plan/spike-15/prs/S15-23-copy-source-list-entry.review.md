# Review — S15-23 The Source page copies its source-list entry

**Verdict:** Fits with changes — Ready with changes (every round-2 finding Fixed; no open blocker). The plan stays `Blocked — on board S15-D19`
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user

- Round 1 maintainability returned **Reshape** (M-1: the held render was a cache outside the query registry). Put to the user, who answered (2026-11-30): render on demand at the click, hold nothing. Asked next how to hide the button for a type with no list format; the user chose a `has_list_format` flag on the Source types list (a small Go and proto addition), so the map row is no longer Swift-only. Both answers are in the plan (D-1, D-2) and the map row.

## Writer's own calls

- An empty render on click shows an info toast "Nothing to copy: the source-list entry is empty." (D-5, brief SL-6): with the button shown only for a type with a list format, this is the rare format that renders nothing for one Source.
- `PVClipboardButton` gains a loading form (D-3) instead of a page-local button: the one copy control in the kit.
- `has_list_format` is computed in `sourcetypes.columns`, so every type reader carries it, including the re-read that patches the types list after a format save (D-2).
- `CatalogCitationRender.isEmpty` replaces three inline checks (D-6, from M-5).
- `has_list_format` is false while the types list is unloaded or lacks the Source's type (no button rather than a guess).
- The map's Check named italics on a census entry; the seeded census list format has none. The Check now uses a book Source for the italics (planning, 2026-11-30).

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

## Cost

Plan: 3,274 words at round 1, 4,006 at the verdict (+22%): the reshape added the Go and proto layer and the loading button's contract; within the 4,500 budget, not trimmed further.

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 159k |
| 1 | executability | sonnet | 133k |
| 2 | maintainability | opus | 167k |
| 2 | executability | sonnet | 152k |
