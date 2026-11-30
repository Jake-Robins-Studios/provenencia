# S15-66 — review log

Plan: [`S15-66-list-below-hint.md`](S15-66-list-below-hint.md). Brief: [`../design/archive/S15-D35-list-below-hint.md`](../design/archive/S15-D35-list-below-hint.md).

Product calls before review (user, 2026-11-30): no Move to Source, a hint only; the hint covers every field the list form reads, needed or used.

## Round 1

Maintainability: **Fits with changes.** Executability: **Not ready** (one blocker).

| ID | Severity | Finding | Answer |
| --- | --- | --- | --- |
| X-1 | blocker | `citationformat.Missing` skips a requirement that is not needed, so D-3 as written never flags a used field | **Fixed.** D-5 adds `citationformat.Met`; D-3 asks `!Met([t], above)`; T-2b tests `Met` |
| X-2 | major | Where `needsAt` collects list targets; a `case` would never run | **Fixed.** D-4: before the `switch`, through `listFieldAt`; the `switch` and `fieldAt` unchanged |
| X-3 | major | `place` has no level; explicit check or the empty map | **Fixed.** D-3: no level check; `listTargets` is empty at the Source level |
| X-4 | major | Whitespace-only text on the Source | **Declined.** `sourcemetadata.normalizeFor` trims the text, so none is stored; one clause added to Edges, Removed inputs |
| X-5 | major | `listBelow`'s position in the memberwise init; stale flag on a cleared row | **Fixed.** D-6: declared last, default `false`; `copySettled` copies it on every row, as `requirement`; T-5 covers a clear |
| X-6 | major | T-3 has no helper for a list form | **Fixed.** T-3 names `newMetadataOwners`, `setFormats` with `{meta.line}.` and the `extra` field |
| X-7 | minor | T-2's draft setup | **Fixed.** T-2 spells both `DraftBoard` calls |
| X-8 | minor | Whether the scenario file breaks | **Fixed.** STEP-1's check says `TestDraftBoardScenarios` projects only saved and empty rows; the stop condition is on any failure |
| X-9 | minor | No automated evidence for AC-1.10, AC-1.11 | **Fixed.** § 8 says they are manual-only (§ 10 lines name them) |
| X-10 | minor | Generated files and missing tools | **Fixed.** § 6 FFI names both files and the tools; a stop condition forbids hand edits |
| X-11 | minor | Spacing, accessibility modifier, L10n shape, the citation-formats sentence, status strings | **Fixed.** D-7 (spacing, icon size, `accessibilityHidden`), D-8 (`static let`), STEP-5 (the sentence's place and the status form) |
| M-1 | minor | A third hand-built one-chain `Missing` | **Fixed.** D-5 `Met`; `annotate` uses it; Deletes lists the two calls it replaces |
| M-2 | minor | The flag rides `inherited_values` and `citation_boards`; the plan said no cache holds it | **Fixed.** Edges, Removed inputs corrected; STEP-1 and STEP-4 update the three comments; § 4 row "Read signals" |
| M-3 | minor | Plan and brief disagree on the icon; 11pt breaks the caption size | **Fixed.** One `isWarning` switch in both; icon at `PVTypeScale.caption`; the precedent cited for placement only |
| M-4 | minor | Facts written twice; Next adds names a refused future | **Fixed.** § 6 Go core and macOS point to D-IDs; Next adds is None |
| M-5 | nit | Second level classifier inline | **Fixed.** `listFieldAt` beside `fieldAt` (D-4) |
| M-6 | nit | `copySettled`'s doc comment | **Fixed.** STEP-3 names it |
| — | outside lens | The two-line truncation hides text on hover only | **Fixed.** The hint wraps and never truncates (brief LB-1, plan D-7) |
| — | outside lens | Brief said slice 11 | **Fixed.** Slice 9 |

## Round 2

Maintainability: **Fits** (round-1 answers hold; no new finding of rank). Executability: **Ready with changes**.

| ID | Severity | Finding | Answer |
| --- | --- | --- | --- |
| X-12 | minor | T-2's fixture | **Fixed.** T-2 runs on T-1's type and a fresh Source of it |
| X-13 | minor | T-3's type id and board | **Fixed.** T-3 names `ws.GetSource().GetSourceTypeId()` and `boardEntries` |
| X-14 | nit | Needed and used both covered | No change |
| — | stale text | Scale said `Missing`; `annotate`'s doc comment; D-7 spacing against its precedent; the `ReadCitationBoards` comment | **Fixed.** Scale says `Met`; STEP-1 rewrites the doc comment and both read comments; D-7 uses `PVSpacing.space3`, as `SourceTypeFormatWarning` |

**Verdict:** Fits / Ready with changes, nothing open.

## Board (2026-11-30)

The agreed board moved the mark: the warning icon after the field name and one legend above the saved rows, with new copy, in place of a caption under each value. The writer rewrote D-7, D-8, the ACs, § 6 macOS and Strings, the manual check and the brief to the board, added T-6 (`MetadataBoardModel.showsListBelow`, `showsListBelowLegend`) so the view decides nothing, and set the plan **Planned**. No third review round (the loop's cap); the change is chrome only and follows the board.

Cost: the plan grew from 3,775 to 4,126 words (9%).
