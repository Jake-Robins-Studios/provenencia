# Ship log — S15-41 A metadata row can be marked unknown or supplied

**Plan:** [`S15-41-metadata-row-marks.md`](S15-41-metadata-row-marks.md) · **Branch:** `s15-41-metadata-row-marks` · **PR:** #1045
**State:** fixing 1

## Round 0 — implement
Base `origin/main` @ `93de409`. Head `3478abe` (one commit: "Send a marked metadata value's printed form with its board entry."), plus uncommitted STEP-2 – STEP-5 and part of STEP-7 in the working tree (does not compile yet). Gate not run.

Stopped on: § 11 "SF Symbols on macOS 14 has no `ellipsis.vertical`". D-1 binds `PVSymbol.ellipsisVertical = "ellipsis.vertical"`; the name is absent from CoreGlyphs `name_availability.plist` (only `ellipsis.vertical.bubble[.fill]`), and `NSImage(systemSymbolName:)` returns nil. Verified by the orchestrator against the plist.

Done: STEP-1 / T-1 committed and passing (`TestMetadataValueMarks`, `TestGetDraftMetadataBoard`). STEP-2 – STEP-5 written, not built; T-4 – T-6 not written. STEP-6, rest of STEP-7, STEP-8 – STEP-10 not started.

Implementer note for the plan fix: T-10 reads the row menu's items from a test, so `MetadataBoardRowMenu` cannot be `private` (D-1 and § 6 say private); proposes internal with a static `items(...)`.

Boards: Source page board read through the Artifact tool (claude-design MCP did not connect); its frame notes match § 6.

### Resume (user, 2026-11-30: "use ellipsis")
Plan amended in `c7b0cef`: D-1, § 5, § 6 name the existing `PVSymbol.ellipsis` ("⋯"); the stop condition removed; `MetadataBoardRowMenu` internal with a static `items(...)` for T-10. Review log notes it.

Head `04cc28d`. Implementer's gate PASS (twice). Report deviations (in the plan's Landed note): T-10 passes its own `onDismiss` closure rather than calling `dismissSuggestion`; `PVContextMenuPanel<EmptyView>.defaultWidth`; `MetadataValueText` italicizes only an unknown with no text; suggestion row HStack top-aligned so the waiting caption does not move Save; focus set on the next main-queue turn after a write; intermediate commits `b7acbdc` – `886c872` may not build alone. Boards not opened by this implementer; layout from § 6 text. § 10 manual check not run.

Gate (orchestrator) at `04cc28d`: PASS — diff-check, gofmt, go-vet, go-test, localizable, guidance-names, plan-docs, patterns, xcode-test (95s), swift-warnings.

## Round 1 — review
Reviewers: CON, MNT, UX, SEC+PRF. (route-reviewers: all four RUN; UX for `macos/App/**` and strings, SEC for `api/ffi/handlers/metadata.go`, PRF for `MetadataBoardModel.swift`, `SourcePageModel.swift`.)

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-1 | MNT | blocker | `writeMark` copies `save`'s write; a row refusal goes to `report` instead of the row | Fix now → F-1 | verified: `writeMark` `catch { report(error) }` vs `save` `classifySetFailure` → `placeRowError` (MetadataBoardModel.swift ~215, ~312) |
| CON-4 (+ MNT outside-lens) | CON | minor | Remove mark on an unknown row calls `clear` without taking `savingFieldID` | Fix now → F-1 | verified: `clear(fieldID:)` sets no `savingFieldID`; D-3 says every choice does |
| CON-3 | CON | major | T-4's "choice while a write is in flight → `.unchanged`" case missing | Fix now → F-2 | verified: no test holds `set`; T-4 names the case |
| CON-1 (+ UX outside-lens) | CON | major | Composer Clear menu opens at the link's measured height, not 22 pt | Fix now → F-3 | verified: `.link` style has no fixed height (PVButton.swift ~304); `PVMenuButton` uses `buttonSize.height`, gap 0; plan's Reach row says "same anchor" |
| UX-1a/b | UX | major | Focus lost when Remove mark takes an extra row off the board, or when Dismiss suggestion fails | Fix now → F-4 | verified: `choose` focuses `.valueMark(fieldID)` regardless; `dismissSuggestion` returns Void, view moves focus on failure |
| UX-1c | UX | major | Dismiss on the last suggestion resigns focus | To user → Fix now → F-4 | user (2026-11-30): "Yes, fall back"; D-3 amended in the plan |
| MNT-2 | MNT | major | Marked value's spoken label built in two places (`MetadataValueText`, `MetadataDetailsColumn.spokenLabel`) | Fix now → F-5 | same-pass cleanup; both copies new in this PR |
| CON-2 | CON | major | AC-1.6, AC-3.3, AC-3.4, VM-W1 rest on the § 10 manual check, which was not run | Fix now (test part) → F-5; manual part → user's § 10 check | the spoken-label rule gets a unit test once it is one function; focus, Citation page and resize stay manual — the user runs § 10 before merge |
| MNT-3 | MNT | minor | Waiting-Supplied fact read three ways; caption built three times | Fix now → F-6 | minor in a file this PR changes |
| MNT-4 (+ UX-5) | MNT | minor | Confirm action branched in three places, tone/prefix by ternary over live `pending` | Fix now → F-6 | minor in a file this PR changes |
| CON-5 | CON | minor | Unknown text ("n.p.") not drawn secondary | Fix now → F-6 | verified: `MetadataValueText(entry:)` passes `italic:` only; D-8 says italic secondary |
| UX-2 | UX | minor | VoiceOver not told a Supplied mark is waiting | Fix now → F-7 | minor in a file this PR changes |
| UX-3 | UX | minor | A mark write's result is silent for VoiceOver | Fix now → F-7 | minor in a file this PR changes |
| SEC outside-lens | CON | — | Inherited unmarked whitespace-only value now draws blank, not "Unknown" | Rejected | `sourcemetadata` trims on write (sourcemetadata.go:1435, 1443), so an unmarked inherited value is never empty unless crafted; crafted values need checks only for crash or harm |

Nits (logged): `CON-6 · S15-41 plan:3 · reads "Landed in #1045" before merge` · `MNT-5 · MetadataBoardView.swift:136-138 · .waits could say which follow-up` · `MNT-6 · CatalogInheritedMetadataValue.shownText · comment on valueText ""` · `UX-4 · L10n.swift deleteMetadataKeep · comment now also covers the mark-unknown confirm`

SEC+PRF: clean.

### Fix plan 1

**F-1 — One guarded write for `save` and every mark choice** (from MNT-1, CON-4)
Files: `macos/App/Features/MetadataBoard/MetadataBoardModel.swift`, `macos/ProvenenciaTests/MetadataBoardModelTests.swift`.
Failing test first: `MetadataBoardModelTests` — a host whose `set` throws a `sourcemetadata.invalid` refusal; `requestValueMark(.supplied, …)` on a saved row → the refusal is on the row (`fieldError`/`fieldErrorID`), not in the host's failure (today it goes to `report`).
Do: extract one private `write(fieldID:valueText:mark:) async -> Bool` holding the `savingFieldID` guard and set, `host.clearFailure()`, the error resets, `host.set`, `applySet`, ending the edit, and the `classifySetFailure` routing (`.invalid` → `placeRowError`, else `report`). `save` calls it with its mark; `markUnknown` and the Supplied / Remove-mark branches of `requestValueMark` call it. Delete `writeMark`. The Remove-mark branch on an unknown row (`clear`) also takes `savingFieldID` for its write (guard + set + defer), so a second choice during it answers `.unchanged`. If `add(fieldID:valueText:)` repeats the same set-and-apply tail, route it through `write` too.
Check: the test passes; `grep -n "writeMark" macos` prints nothing; scripts/check-pr.sh PASS.

**F-2 — T-4's in-flight case** (from CON-3, CON-4)
Files: `macos/ProvenenciaTests/MetadataBoardModelTests.swift` (`TestMetadataBoardHost`).
Failing test first: give `TestMetadataBoardHost` a suspending `set` and `clear` (a continuation, as `MetadataDraftHostTests`' `hold` does). (a) saved row: start `requestValueMark(.supplied, …)`; while suspended, `requestValueMark(.unknown, …)` → `.unchanged`, no second `.set` in `calls`. (b) unknown row: start `requestValueMark(nil, …)`; while suspended, `requestValueMark(nil, …)` → `.unchanged`, one `.clear` in `calls` (red before F-1's clear guard).
Do: tests only, beyond F-1.
Check: both pass; scripts/check-pr.sh PASS.

**F-3 — The composer's Clear menu keeps its 22 pt anchor** (from CON-1)
Files: `macos/App/DesignSystem/Components/ContextMenu/PVMenuButton.swift`, `PVContextMenuOriginTests` (or a `PVMenuButton` test).
Failing test first: the origin a `PVMenuButton` computes for a `.link` trigger whose measured height is 16 is `y == PVSpacing.controlHeightSmall` (22); for a `.ghost` `.sm` trigger, 22.
Do: place the menu at `max(buttonSize.height, size`'s control height`)` (the `PVControlSize` height `PVButton` frames non-link buttons to), so a link trigger hangs where `clearMenuButton` did. Pull the origin into a small static function if needed so the test reaches it.
Check: the test passes; scripts/check-pr.sh PASS.

**F-4 — Focus never drops after a choice or a dismiss** (from UX-1a, UX-1b, UX-1c; D-3 as amended)
Files: `MetadataBoardModel.swift`, `MetadataBoardView.swift`, `MetadataBoardModelTests.swift`.
Failing test first: `MetadataBoardModelTests` — (a) the model's focus target after Remove mark on an unknown extra field that leaves the board is the next row's field id (else previous, else the Add field target); (b) `dismissSuggestion` that throws → returns false, row still in `suggested`; (c) Dismiss on the last suggestion → target is the previous suggestion's id, else the last saved row's.
Do: `dismissSuggestion(fieldID:)` returns `Bool`. Put the "where does focus go after this field's write" rule in the model (one function returning a `MetadataBoardFocus?`-ready id, computed from the row order noted before the write), so the view's `choose` and `dismiss` both call it. A failed dismiss refocuses its own `.valueMark`.
Check: the tests pass; scripts/check-pr.sh PASS.

**F-5 — One spoken-label rule for a marked value** (from MNT-2, CON-2 test part)
Files: `macos/App/Platform/MetadataDisplayText.swift`, `MetadataBoardView.swift` (`MetadataValueText`), `macos/App/Features/Sources/MetadataDetailsColumn.swift`, `macos/ProvenenciaTests/MetadataRequirementMappingTests.swift` (or a new `MetadataDisplayTextTests.swift`).
Failing test first: `MetadataDisplayText.spoken(field:entry:)` (or the name you pick beside `shown`) → for an unknown entry with display "n.p." equals `L10n.format(L10n.Sources.metadataMarkedValueAccessibility(...))`; for a supplied "[Topeka]" the same shape; for an unmarked entry nil.
Do: add the one rule beside `shown`; `MetadataValueText` drops `spokenField: String?` for the rule (a Bool if a caller must opt out); `MetadataDetailsColumn.spokenLabel` uses the rule and falls back to `"\(label), \(valueText)"` only when it returns nil.
Check: `grep -rn "metadataMarkedValueAccessibility" macos/App` prints only `L10n.swift` and `MetadataDisplayText.swift`; the test passes; scripts/check-pr.sh PASS.

**F-6 — Minors on the board and the page** (from MNT-3, MNT-4, UX-5, CON-5)
Files: `MetadataBoardModel.swift`, `MetadataBoardView.swift`, `macos/App/Features/Sources/SourcePageView.swift`, `MetadataBoardConfirmItem` (where it lives).
Do: (MNT-3) one model accessor `isWaitingForText(fieldID:)`; every row reads it, and every row takes its caption from the one `waitingCaption`. (MNT-4, UX-5) `tone` and the identifier prefix come from an exhaustive `switch` on `MetadataBoardConfirmItem.Action` (properties on the enum), read from the presented item, not live `pending`. (CON-5) `MetadataValueText(entry:)` draws an unknown value with no own text in italic **secondary** ink.
Check: `grep -n "markDrafts\[" macos/App/Features/MetadataBoard/MetadataBoardView.swift` prints nothing; `grep -n "== .markUnknown ?" macos/App` prints nothing; scripts/check-pr.sh PASS.

**F-7 — VoiceOver hears the wait and the result** (from UX-2, UX-3)
Files: `MetadataBoardView.swift`.
Do: (UX-2) while `isWaitingForText`, the suggestion row's `PVInput` and the editor's `PVTextArea` add `L10n.Sources.metadataSuppliedWaiting` to their spoken hint, and the visible caption is hidden from VoiceOver. (UX-3) on `.wrote`, announce the row's new spoken value through `.pvAnnounce` with F-5's rule (the plain value after Remove mark).
Check: scripts/check-pr.sh PASS.

Also: update the plan's Landed note for D-3's amendment and the deviations these fixes change (T-10's closure note stays).

## Cost
Plan: 7,154 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 240k |
| 0 | implementer (resume) | sonnet | 252k |
| 1 | SEC+PRF | opus | 67k |
| 1 | MNT | opus | 101k |
| 1 | CON | opus | 119k |
| 1 | UX | opus | 121k |
| | **Total** | | **900k** |
