# S15-73 — review log

Plan: [`S15-73-board-field-help-and-return.md`](S15-73-board-field-help-and-return.md). Brief: [S15-D40](../design/S15-D40-board-field-help.md).

## Verdict

Round 1 (2026-12-01): maintainability **Fits with changes** (2 blockers, both Fixed; one went To user and is answered); executability **Ready with changes** (no blocker). No round 2: both blockers were answered with the user's call or a reuse of the code the reviewer named, and no reshape. No open blocker. The plan stays **Blocked — on board S15-D40**.

Cost: the plan grew from 3,907 to 4,402 words (13%), mostly from three Current state rows and the Decisions rewritten for reuse. It is still under the 4,500 budget; trim it when the board's frames fill § 6 macOS, before it is marked Planned.

## Before the review (user, 2026-12-01)

- Descriptions are never drawn on the page; they open from a control (a tooltip or a quick sheet). The picker's rows show none; once a field is picked, an ⓘ beside the picker explains it. Map rule "The field picker shows each field's description" replaced by "The Add field row explains its picked field".

## Maintainability (round 1)

**M-1 · blocker · D-2 adds a second Return rule for a `PVInlineEdit` editor.**
**Answer:** To user → Fixed. User (2026-12-01): an emptied edit closes on Return, as the kit's rule does. D-2 now exposes the kit's rule as `PVInlineEditKeyboard.submit`, which `submitFromKeyboard` and the board's `onReturn` both call; AC-3.3, T-2 and the map rule "Return saves an inline value edit" follow.

**M-2 · blocker · `saveSuggestion` adds a second "noted order, next row" scan.**
**Answer:** Fixed. D-3: a private `firstFieldID(after:in:where:)` that `focusFieldID(after:in:)` also calls; `saveSuggestion` notes `rowOrder`. STEP-8's skill sentence names the one mechanism.

**M-3 · major · `MetadataBoardHint.joined` leaves the order to callers.**
**Answer:** Fixed. D-7 is `CatalogMetadataEntry.boardInputHint(caption:)` beside `boardChainHint`; the type is gone.

**M-4 · major · `boardHelp` re-implements `String.trimmedNonEmpty`.**
**Answer:** Fixed (D-6). The helper's home in a Workspace file is out of this PR's files; not logged further.

**M-5 · minor · the label could read the field.**
**Answer:** Fixed. D-5: `MetadataBoardLabel(field:…)` in place of `text:`.

**M-6 · minor · the Return rule belongs in `PVTextAreaTabRouting`; the router's comment goes stale.**
**Answer:** Fixed. D-1: `returnsToCaller(_:)`, `setKeyCallbacks(onTab:onBacktab:onReturn:)`, the doc comment.

**M-7 · minor · the Source title's `.onSubmit` on a `PVTextArea` looks dead.**
**Answer:** Fixed for the comment (STEP-8 rewrites `PVInlineEdit.editingBody`'s comment; Next adds names the title). The title itself is out of this PR: offered to the user as a separate task.

**M-8 · minor · the ⓘ has no identifier.**
**Answer:** Fixed. D-5 `<prefix>.<fieldID>.help`; D-8 `<prefix>.addRow.help`.

**M-9 · nit · 69 seeded fields.**
**Answer:** Fixed: 72.

**Brief Q1 · minor · the Add row ⓘ's `cardEdge`.**
**Answer:** Fixed. FH-4 asks the board to pick it; D-9 takes it from the board.

## Executability (round 1)

**X-1 · major · the fixture cannot make a described field.** Fixed: STEP-3 adds `description:` to `catalogMetadataField`.
**X-2 · major · the ⓘ's identifier.** Fixed with M-8.
**X-3 · major · D-2 and D-4 have no test.** Fixed: D-2's rule is now a kit function with T-2; STEP-4 says the view wiring's evidence is the manual check.
**X-4 · major · Return in a sheet against its default button.** Fixed. The inline edit already raises `.pvSheetInnerEdit` (which takes Return). An empty focused suggestion did not: To user → user (2026-12-01): a focused suggestion takes Return. D-4 raises `.pvSheetTakesReturn`; AC-2.3, Reach and the map rule follow.
**X-5 · minor · `onReturn`'s isolation and setter.** Fixed with M-6.
**X-6 · major · Xcode checks cannot run on Linux.** Declined as a plan change: the implementer must work on a Mac (`scripts/check-pr.sh` runs the Xcode step there). Added as a Risks row.
**X-7 · minor · `boardHelp` and `saveSuggestion` edges.** Fixed: `boardHelp` is the trimmed text (D-6, T-7); a non-suggestion id answers nil after its save (D-3, T-4); T-6 now has a next row the reply saves.
**X-8 · minor · which parts each input passes.** Fixed with M-3 (D-7).
**X-9 · nit · `SourceFields` also uses `PVHelpIcon`.** Fixed in Current state.
**X-10 · minor · `nameHidden` values.** Fixed in D-5.
**Tab stop of the Add row ⓘ.** Fixed: a Reach row.
