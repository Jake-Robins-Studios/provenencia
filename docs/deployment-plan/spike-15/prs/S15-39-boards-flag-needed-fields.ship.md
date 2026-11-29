# Ship log — S15-39 Metadata boards flag needed fields

**Plan:** [`S15-39-boards-flag-needed-fields.md`](S15-39-boards-flag-needed-fields.md) · **Branch:** `s15-39-boards-flag-needed-fields` · **PR:** #1035
**State:** ready (user to check the legend and marks)

## Round 0 — implement
Base `04eb65e`. Head `f9b516c`. Gate PASS (orchestrator's run). Report deviations: `MetadataDraftHost.annotate` also a settable property (the Artifact sheet's owner closure reads its own `created`); `MetadataBoardLabel` takes a private `MetadataBoardMark`; `draftBoardAnnotator` is `@MainActor` (data-race warning); `SourcePageContext.draftParents` new; `dotTopOffset` -2pt unverified; `PVHelpIconTests` pins only the 20pt dot square; kit list in `macos/App/DesignSystem/README.md`. Manual check not run.

## Round 1 — review
Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers.py, 35 files). Skipped: none.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1, UX-1 | CON, UX | major | A refused value on an empty suggestion or inherited row loses its typed text: `set` writes `entries` before awaiting the re-read | Fix now → F-1 | verified: `MetadataDraftHost.set` calls `applySet` then `await reread`; the row leaves `board.suggested` meanwhile and is rebuilt with `@State draft = ""`; T-6 tests only a saved row in edit |
| MNT-1 | MNT | major | `PVHelpIcon` takes `help` as a resource in one init and a `String` in the other; the kit rule is `PVCopy` | Fix now → F-2 (user, 2026-11-29: use PVCopy, overriding D-11's `String`) | `.cursor/rules/macos-l10n.mdc` "Design-system labels take `PVCopy`"; `PVIconButton` takes `some PVCopy` |
| MNT-2 | MNT | major | Two classifiers for "`sourcemetadata.invalid` names this field" (`MetadataDraftHost.refusesValue`, `MetadataBoardModel.isRowRefusal`/`showRefusal`) | Fix now → F-3 (same-pass cleanup: this PR adds the second copy) | verified both read `engineCode == .sourceMetadataInvalid` and `params.first` |
| MNT-3 | MNT | minor | `annotate` set by init and by property; Landed note wrong about the graph form | Fix now → F-4 | `host.annotate =` in `ArtifactSheetModel` and `SourceGraphFormModel`; `annotate:` only in `CitationMetadataSheetModel` |
| MNT-4 | MNT | minor | `macos-client-patterns.md` says the scenario file pins the refused value; it does not | Fix now → F-5 | no refused-value scenario among the file's 14 |
| UX-3 | UX | nit→minor | `metadataInheritedAccessibility`'s translator comment still says "the field label" | Fix now → F-5 (stale comment in a file this PR changes) | its first argument is now `metadataRequirementName` |
| UX-2 | UX | minor | A failed re-read after a clear or dismiss leaves a stale mark silently | Rejected | D-12: any other re-read failure keeps the change and the previous requirements and shows nothing; the user's 2026-11-29 answer covered refused values only; Save reports a real failure |
| SEC/PRF | SEC+PRF | — | No findings | — | re-read off the main actor, one owner's board, no cache change |

Nits (logged): `UX-4 · MetadataBoardView.swift:313 · a marked suggestion row reads its label Text, then the dot, then the input's spoken name; hide the label Text as the inherited row's nameHidden does` · `MNT-5 · MetadataBoardView.swift:305 · bind MetadataBoardMark once per body` · `MNT-6 · MetadataDraftHost.swift:205 · draftBoardAnnotator extends GenealogyStore from a feature file` · `MNT-7 · GenealogyStore.swift:1580 · isNeeded has one reader` · `MNT-8 · PVTag.swift:16 · PVTag draws its own dot beside PVStatusDot` · `CON-2 · MetadataDraftHostTests · cover an empty suggestion row in the refusal test (done by F-1)`

### Fix plan 1

**F-1 — A refused value never leaves its row, typed text included** (from CON-1, UX-1)
Files: `macos/App/Features/MetadataBoard/MetadataDraftHost.swift`, `macos/ProvenenciaTests/MetadataDraftHostTests.swift`.
Failing test first: `MetadataDraftHostTests/aSuggestionStaysOnTheBoardWhileItsValueIsReRead` — with `probe.hold.isOn = true`, `board.drafts["pages"] = "112"`, start `board.save(fieldID: "pages")`, `await probe.hold.untilSuspended(1)`: `board.suggested` still holds `pages` and `host.draft == nil`; release → `pages` is saved. Add the same refused case for an empty URL suggestion (the refusal leaves `url` in `board.suggested` and `fieldErrorID == "url"`, `host.draft` without it).
Do: in `set`, build the changed rows and dismissed list in local copies (factor `applySet` to work on a copy), compute the draft those copies give (factor `draft` over given rows and dismissed), call `annotate` with it, and assign `entries`/`dismissed` once: after success (with the reply's requirements copied), after a non-refusal failure, or when the reply is stale (assign the change, drop the reply). On a refusal for this field, throw with `entries` untouched; the before/after restore goes. `clear` and `dismissSuggestion` stay as they are.
Check: the test passes; T-6's other cases stay green; scripts/check-pr.sh PASS.

**F-2 — `PVHelpIcon` takes `PVCopy`** (from MNT-1; user, 2026-11-29)
Files: `macos/App/DesignSystem/Components/HelpIcon/PVHelpIcon.swift`, `macos/App/DesignSystem/README.md` (HelpIcon row), callers only if they stop compiling, the plan's Landed note.
Do: both inits take `label: some PVCopy, help: some PVCopy`; store `help.pvString` and the label's `pvString`, as `PVIconButton` does; drop `L10n.string(help)` in the icon init. Record in the Landed note that D-11's `help: String` became `PVCopy` (user, 2026-11-29).
Check: `PVHelpIconTests` green; scripts/check-pr.sh PASS with no Swift warning.

**F-3 — One classifier for a row refusal** (from MNT-2)
Files: `macos/App/Platform/CoreInvoke.swift` (or where `CoreInvokeError` lives), `MetadataDraftHost.swift`, `MetadataBoardModel.swift`.
Do: `extension CoreInvokeError { var refusedMetadataFieldID: String? }` — nil unless `engineCode == .sourceMetadataInvalid`, else `params.first`. `MetadataDraftHost.refusesValue` compares it to the field id; `MetadataBoardModel.isRowRefusal` and `showRefusal` read it. `CitationComposerModel+Metadata.swift:127` (a code check, no param) stays.
Check: `git grep -n "sourceMetadataInvalid" macos/App` prints only the extension and `CitationComposerModel+Metadata.swift`; `git grep -n "params.first" macos/App/Features/MetadataBoard` prints nothing; tests green.

**F-4 — `annotate` set one way** (from MNT-3)
Files: `MetadataDraftHost.swift`, `SourceGraphFormModel.swift`, `CitationMetadataSheetModel.swift`, `ArtifactSheetModel.swift`, the tests that set it, the plan's Landed note.
Do: drop the init parameter; every sheet and test assigns `host.annotate` once after building the host (the Artifact sheet needs that for `created`). Correct Landed note 1.
Check: `git grep -n "annotate:" macos` prints no init call; tests green.

**F-5 — Docs and copy comments say what is true** (from MNT-4, UX-3)
Files: `docs/macos-client-patterns.md`, `macos/App/Platform/L10n.swift`, `macos/App/Resources/Localizable.xcstrings`.
Do: the patterns paragraph says the scenario file pins the needed dismiss and names `MetadataDraftHostTests` for the refused value. Widen `metadataInheritedAccessibility`'s comment (code and xcstrings) to "the field's spoken name (its label, with its citation need when marked)".
Check: `python3 scripts/check-localizable-xcstrings.py` passes; scripts/check-pr.sh PASS.

## Round 1 — fix
Head `7af4c85`. Gate PASS (orchestrator's run). F-1 – F-5 done. Deviations: `CoreInvokeError.isMetadataRefusal` beside `refusedMetadataFieldID` (a refusal naming no field stays a refusal for `isRowRefusal`); `set` keeps a `saves` counter bumped by `markSaved` and lays its change over the live `entries` after the read, so a reorder or newer write made meanwhile is kept.

## Round 2 — review
Reviewers: CON (CON-1), UX (UX-1), MNT (MNT-1, MNT-2). Scope `f9b516c...7af4c85`. SEC+PRF not sent (no findings). Minors read by the orchestrator: MNT-3, MNT-4, UX-3 Resolved (round-2 MNT and UX confirm).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1, UX-1 | CON, UX | — | Round 1 | Resolved | `aSuggestionStaysOnTheBoardWhileItsValueIsReRead` |
| MNT-1, MNT-2 | MNT | — | Round 1 | Resolved | both inits take `PVCopy`; `CoreInvokeError.refusedMetadataFieldID` is the one reading |
| CON-3 (MNT outside-lens, UX noted) | CON | blocker | Since F-1, the later of two overlapping writes reads a draft without the earlier `set`'s value, so the final requirements were never computed against what the board shows; a stale-token refusal still lays the refused value over `entries` | Fix now → F-6 | verified: `MetadataDraftHost.set` lines 108–125 hold the change in `rows` during the read and apply it after with `copyRequirements` only when `token == generation`; reviewer's trace and failing test |

Nits (logged): `MNT-9 · CitationComposerModel+Metadata.swift:127 · read isMetadataRefusal there too` · `MNT-10 · MetadataDraftHost.swift:115 · set repeats reread's steps inline` · `MNT-11 · MetadataDraftHost.swift:23 · document how generation and saves combine`

### Fix plan 2

**F-6 — The last read covers what the board shows** (from CON-3)
Files: `macos/App/Features/MetadataBoard/MetadataDraftHost.swift`, `macos/ProvenenciaTests/MetadataDraftHostTests.swift`.
Failing test first: `MetadataDraftHostTests/anOverlappingWriteReadsTheEarlierValue` — the reviewer's: hold `save("pages")`'s read, run `board.add(fieldID: "film", valueText: "7")` unheld, release; expect `pages` saved and `page.requirement?.metElsewhere == true`. Also: hold a `save("url")` whose read is refused, let a second write bump the generation, release → `url` not in the draft and still in `board.suggested`.
Do: keep F-1's copies. A refusal for this field rethrows whatever the token (with `epoch == saves`), so a refused value never enters `entries`. When `set` lays its change over `entries` with a stale token (another write ran during its read), follow with one `try? await reread(bumpGeneration())` against the current draft, so the final requirements come from a read of what the board shows. Let `set`'s own read go through `reread`, taking the draft, so there is one re-read path (MNT-10). Tighten `theLaterOfTwoOverlappingWritesWins` so its reply depends on the draft it receives, as `pageHost`'s default does.
Check: the new tests pass; T-6's cases stay green; scripts/check-pr.sh PASS.

## Round 2 — fix
Head `1888184`. Gate PASS (orchestrator's run; `origin/main` unmoved since `04eb65e`). F-6 done: `anOverlappingWriteReadsTheEarlierValue` failed first, passes; `theLaterOfTwoOverlappingWritesWins` now replies from its draft. A refusal of the value being set rethrows whatever wrote meanwhile; an overlapped `set` ends with one read of the current draft; one read path (`currentReply`, `reread(_:_:)`).

## Result
Gate PASS · CI see PR · open: none · follow-ups: none · to user: MNT-1 answered (PVCopy, 2026-11-29) · manual check not run (user)

## Round 3 — user's manual check (2026-11-29)
User feedback on the running app, no reviewer round:
- U-1: the dot sits higher than the name's middle, and closer to the name than to the card's left edge.
- U-2: hovering a dot is slow and inconsistent; sometimes a yellow ring shows nothing; the target is small.

Read in the code: the dot's 20pt frame hangs at the label's top-left with a guessed `dotTopOffset` of -2pt (the Landed note flags it as unseen), so its centre is about 8pt down a 13pt caption line whose lowercase middle is about 9pt down. Horizontally the label's 20pt inset centres it 10pt from the name and 22pt from the card's dashed edge (`MetadataBoardSuggestionCard` pads 12pt). The tooltip is the system `.help`, which shows only after macOS's own delay and only while the pointer rests on the 20pt circle (`contentShape(Circle())`).

### Fix plan 3

**F-7 — The dot sits on the name's first line, centred in the gutter** (from U-1)
Files: `macos/App/Features/MetadataBoard/MetadataBoardView.swift` (`MetadataBoardLabel`, `MetadataBoardSuggestionCard`).
Do: replace the overlay and `dotTopOffset` with an `HStack(alignment: .firstTextBaseline, spacing: 0)` of the dot slot and the name. The dot's `.alignmentGuide(.firstTextBaseline)` puts its centre at the name's x-height middle: `d[VerticalAlignment.center] + PVFont.nsBody(size: <the label's size>, weight: <its weight>).xHeight / 2`, the place a bullet sits on a line, so a one-line row's dot is level with its name and a wrapped name keeps the dot on its first line. Horizontally, the dot's centre is halfway between the card's inner edge and the name: the card's horizontal padding becomes `MetadataBoardSuggestionCard.horizontalPadding` (12pt, today's `PVSpacing.space5`), and the slot shifts the dot left by `horizontalPadding / 2`, so its centre is 16pt from the dashed edge and 16pt from the name. The name does not move. A row with no mark draws the inset empty, as today. Saved rows are unchanged.
Check: the app builds; the previews draw; manual: on the census Source page the Jurisdiction dot is level with "Jurisdiction" and equally far from the card's edge and the name; a wrapped name (`d20-10`) keeps the dot on its first line.

**F-8 — Hovering a help icon opens its card at once and reliably** (from U-2)
Files: `macos/App/DesignSystem/Components/HelpIcon/PVHelpIcon.swift`, `macos/App/DesignSystem/README.md` (HelpIcon and Tooltip rows).
Do: `PVHelpIcon` stops using the system `.help`. Hovering it opens the same card the click and Space open, after `PVHelpIcon.hoverDelay` *(new, 0.3s)*, and the pointer leaving the icon closes a card that hover opened (a card opened by a click or Space stays until a click, Space or Escape, as today). Use `.onHover` with a cancellable `Task` that sleeps the delay. While a hover-opened card is up, the popup watches no keys (`pvContextMenu(…, options: PVPopupOptions(keysStayInField: true))`), so typing in a field is untouched; a click or Space opening the card keeps today's options. The hit area is a square `contentShape(Rectangle())` over the whole frame, and a dot's frame grows from 20pt to 24pt (`dotFrame`), so a ring's hollow centre and its corners answer too. VoiceOver is unchanged. The icon init gets the same hover behaviour (the Source page's Metadata header help and `SourceFields`), so every help icon reads alike.
Check: `PVHelpIconTests` updated for the 24pt dot frame and green; scripts/check-pr.sh PASS; manual: hovering any dot, the ring included, opens its card in about a third of a second every time, and moving away closes it; typing in a field while a hover card is open types normally; Tab then Space still opens and closes it.

## Round 3 — fix
Head `020cdc9`. Gate PASS (orchestrator's run). F-7 and F-8 done. Deviations: the card's padding lives in a private `MetadataBoardSuggestionCardMetrics.horizontalPadding` (the card is generic); `hoverDelay` is a `Duration`; `dotFrame` is internal for its test.

## Round 4 — user (2026-11-29)
The user doubted F-8's premise (that the native tooltip is slow and inconsistent): it was a guess, not a diagnosis. User: implement it the most idiomatic way, start from SwiftUI's default `.help`, and come back with advice only if the default shows a real problem.

**F-9 — The help icon's hover is SwiftUI's own `.help` again.** `git revert 9840f5a1e` (F-8), and its hover paragraph dropped from the Landed note. F-7 stays: the inline layout also removes the overlay that hung the dot outside its label's frame, a likelier cause of a missing tooltip than `.help` itself.

## Round 4 — fix
Head `48660b7`. Gate PASS (orchestrator's run). `7cd1929` reverts F-8; `48660b7` corrects the Landed note. `git diff 9840f5a1e~1 HEAD -- macos/App/DesignSystem` is empty. Manual (user): the hover on each dot style.

## Round 5 — user (2026-11-29)
User's on-screen check of round 4: the native tooltip's timing (about 1s first, then instant for neighbours) is standard AppKit behaviour (user checked Xcode: accepted). The hover area is still only the drawn dot: F-7 places the dot with `.offset(x: -6)`, which moves its drawing but not its layout frame, where the tooltip answers. The user ruled the dot's explanation essential. For now (user, 2026-11-29) a status dot is informational: a plain view with `.help`, a VoiceOver label, no Tab stop and no card; sighted keyboard users cannot read the sentence, and the user will plan how to close that gap. The ⓘ (S15-73) keeps the keyboard rule.

### Fix plan 5

**F-10 — A status dot is an informational mark with a native tooltip over its whole frame** (user, 2026-11-29)
Files: `macos/App/Features/MetadataBoard/MetadataBoardView.swift` (`MetadataBoardLabel.dot(xHeight:)`), `macos/App/DesignSystem/Components/HelpIcon/PVHelpIcon.swift`, `macos/App/DesignSystem/Components/StatusDot/PVStatusDot.swift`, `macos/ProvenenciaTests/PVHelpIconTests.swift`, `macos/App/DesignSystem/README.md` (HelpIcon and StatusDot rows), `docs/deployment-plan/spike-15/deployment-plan.md` (working rule, line 107), the plan's Landed note.
Do:
- The row draws `PVStatusDot(style:)` in a 20pt square frame with `.contentShape(Rectangle())`, `.help(mark.help)`, `.accessibilityElement()`, `.accessibilityLabel(mark.label)` (`.isImage` trait), and its identifier. Not focusable, no tap, no card.
- Place it with layout, not `.offset`: `.padding(.leading, -MetadataBoardSuggestionCardMetrics.horizontalPadding / 2)` inside the `leadingInset`-wide slot (`alignment: .leading`), so the drawn dot and its tooltip area are the same 20pt square, centred 16pt from the card's edge and 16pt from the name. The baseline guide (F-7) stays.
- `PVHelpIcon` goes back to icons only: `init(dot:…)`, its `Glyph` enum and `dotFrame` go; it keeps `label`/`help` as `some PVCopy` (MNT-1, for S15-73). `PVHelpIconTests` keeps only the icon's square case.
- The map's rule "Board tooltips open from the keyboard" (line 107) becomes: "**Board tooltips open from the keyboard.** Every explanation a board shows only on hover is also reachable without a pointer: its mark is a tab stop, Space or a click opens the text in a small card, Escape closes it, and VoiceOver reads it as the hint. One kit control does this, `PVHelpIcon`; no board draws a hover-only `.help` on a mark (user, 2026-11-28). Except, for now, S15-39's status dots: a dot is an informational `PVStatusDot` with a native `.help` and a VoiceOver label, and is no tab stop, so a sighted keyboard user cannot read its sentence; the user is planning how to close that gap (user, 2026-11-29). Binds S15-39, S15-73."
- Landed note: D-11 and AC-3.4 changed (user, 2026-11-29): the dot is no Tab stop and opens no card; VoiceOver reads it as "Needed for citation" or "Used in citation" with its help; the input's spoken name and chain hint are unchanged.
Check: `git grep -n "PVHelpIcon(dot" macos` prints nothing; `git grep -n "\.offset" macos/App/Features/MetadataBoard/MetadataBoardView.swift` prints nothing new; scripts/check-pr.sh PASS. Manual (user): hovering anywhere on a dot's 20pt square shows its tooltip; Tab skips the dots and goes from input to input.

## Round 5 — fix
Head `56322bd`. Gate PASS (orchestrator's run). F-10 done: the dot is a `PVStatusDot` with `.contentShape(Rectangle())` and `.help` in a 20pt square, placed by layout padding; `PVHelpIcon` is icon-only again; the map rule carries the dots' exception. Manual (user): hover over the whole square; Tab skips the dots.

Follow-up: how a sighted keyboard user reads a status dot's sentence → `docs/ideas/board-status-dots-keyboard.md` (user, 2026-11-29); closed by F-12's legend, which deletes it.

## Round 6 — user (2026-11-29)
User's on-screen check of round 5: no tooltip at all, on the dot or its square, for any dot. Cause (read from the code, not seen on screen): `.help` is applied inside `.accessibilityElement()`, which makes a new element that ignores its children, so the macOS tooltip, read from the element under the pointer, has no help text. The focusable `PVHelpIcon` dot had the same order and worked, likely because focusability gave it its own interactive region. The user chose the reorder (2026-11-29).

### Fix plan 6

**F-11 — The dot's `.help` sits on its accessibility element** (user, 2026-11-29)
Files: `macos/App/Features/MetadataBoard/MetadataBoardView.swift` (`MetadataBoardLabel.dot(xHeight:)`).
Do: move `.help(mark.help)` from before `.accessibilityElement()` to after `.accessibilityIdentifier(…)` and before `.padding(.leading, …)`, so the modifiers read: `PVStatusDot` → `.frame(20×20)` → `.contentShape(Rectangle())` → `.accessibilityElement()` → `.accessibilityLabel` → `.accessibilityAddTraits(.isImage)` → `.accessibilityIdentifier` → `.help(mark.help)` → `.padding(.leading, -…/2)`. Update the comment above it to say why `.help` is outermost. Nothing else changes: no focusable, no tap, no card, frame and placement as F-10.
Check: scripts/check-pr.sh PASS. Manual (user): hovering anywhere on a dot's 20pt square shows its tooltip; Tab skips the dots.

## Round 6 — fix
Head `1e117d2`. Gate PASS (orchestrator's run). F-11 done: `.help(mark.help)` now follows `.accessibilityIdentifier(…)`, before the leading padding. Manual (user): hover anywhere on the dot's square shows its tooltip; Tab skips the dots.

## Round 7 — user (2026-11-29)
Round 6's reorder did not bring the tooltip back (user's on-screen check). The user dropped the tooltip: the dots become plain marks, a legend explains them, and a fourth state marks a needed field something already answers. The boards were redrawn (Source Detail page *Source page*, section "S15-39 · The marks' legend": `lg-1a`, `lg-1b`, `lg-2a`, `lg-2b`, `lg-3`, `lg-4`; Citation Composer frame `D20-9`; the design system's MetadataBoard template, `NEED_LEGEND`, `markCol`, `legendEl`, spec note "Status marks and their legend (S15-D20, S15-39)"). The orchestrator reviewed them against the code; the one departure is under F-12's grey-dot line.

### Fix plan 7

**F-12 — Four plain marks and a legend replace the dot's tooltip** (user, 2026-11-29)
Files: `macos/App/Features/MetadataBoard/MetadataBoardView.swift` (`MetadataBoardMark`, `MetadataBoardLabel.dot(xHeight:)`, the suggestions block of `MetadataBoardView.body`), `macos/App/DesignSystem/Components/StatusDot/PVStatusDot.swift`, `macos/App/Platform/L10n.swift` and `macos/App/Resources/Localizable.xcstrings`, `macos/ProvenenciaTests/L10nResolutionTests.swift`, `macos/ProvenenciaTests/MetadataRequirementMappingTests.swift`, `macos/App/DesignSystem/README.md` (StatusDot row), `docs/deployment-plan/spike-15/deployment-plan.md` (working rule, line 107), `docs/ideas/board-status-dots-keyboard.md` and `docs/ideas/README.md`, the plan's Landed note. Skills: `add-localized-string`, `add-swift-test`, `add-ui-component`.
Failing test first: `MetadataRequirementMappingTests` — an entry's board mark kind: need `.needed`, no alternatives, empty → `.required`; `.needed` with alternatives → `.possiblyRequired`; `.needed` with `metElsewhere` (or an inherited value), empty → `.covered`; `.used`, empty → `.optional`; any entry with a value, or no requirement → nil. `L10nResolutionTests` — the four spoken names below.
Do:
- **The kind.** Add `enum MetadataBoardMarkKind { case required, possiblyRequired, covered, optional }` *(new)* and `CatalogMetadataEntry.boardMarkKind: MetadataBoardMarkKind?` *(new)*, in a new file `macos/App/Features/MetadataBoard/MetadataBoardMarkKind.swift`: nil when `citationMark` is nil; `citationMark == .needed` → `.required` with no `requirement.alternatives`, else `.possiblyRequired`; `citationMark == .used` → `.covered` when `requirement.need == .needed`, else `.optional`. `CitationMark` and `mark(hasValue:)` stay as they are.
- **The dot.** `PVStatusDot.Style` gains `case covered(Color)`: a 10pt filled dot with `PVIcon(.check)` at 7pt in `PVColor.surfacePage` centred on it, so it never reads as the red dot without colour. `MetadataBoardMark` maps the kind to `.solid(PVColor.danger)`, `.ring(PVColor.warning)`, `.covered(PVColor.success)`, `.quiet`. The quiet dot stays 6pt in `PVColor.textMuted`, not the board's `text-faint` at 0.7 opacity: a 6pt grey that faint would fall below 3:1 non-text contrast on the card (orchestrator's review).
- **No tooltip.** In `MetadataBoardLabel.dot(xHeight:)` the dot is a plain `PVStatusDot`: drop `.contentShape`, `.help`, `.accessibilityElement`, `.accessibilityLabel`, `.accessibilityAddTraits` and the dot's identifier; add `.accessibilityHidden(true)`. Keep its frame, the leading padding and the baseline guide, so it sits where it does now. `MetadataBoardMark` loses `label`, `help` and `identifierSuffix`; it keeps `style` and `chainHint` (still the suggestion input's VoiceOver hint).
- **The legend.** A feature-private `MetadataBoardLegend` *(new)* in `MetadataBoardView.swift`, drawn in the suggestions `VStack` right after the "Suggested by this type" heading, only when some `board.suggested` entry has a `boardMarkKind`. It always shows all four items in this order: Required, Possibly required, Covered, Optional. Each item is the kind's `PVStatusDot` in a 12pt square, `PVSpacing.space3`, then the label in caption size, `PVColor.textMuted`; items `PVSpacing.space7` apart in a `PVFlowLayout`, which wraps between items, never inside one. VoiceOver reads the legend as one element, "Marks: Required, Possibly required, Covered, Optional"; its items are hidden. Identifier `"\(accessibilityIdentifierPrefix).legend"`.
- **Copy** (`add-localized-string`; keys under `sources.page.`): legend labels `metadataMarkRequired` "Required", `metadataMarkPossiblyRequired` "Possibly required", `metadataMarkCovered` "Covered", `metadataMarkOptional` "Optional"; the legend's spoken label `metadataMarksLegend` "Marks: %@". `L10n.Sources.metadataRequirementName(field:kind:)` takes `MetadataBoardMarkKind?` in place of `CitationMark?`: "%@, required for citation", "%@, possibly required for citation", "%@, required for citation, covered", "%@, optional, used in citation", the field alone for nil; update both call sites (the suggestion input and the inherited value's label). Delete the strings nothing reads any more: `metadataNeededDot`, `metadataUsedDot`, `metadataNeededTip`, `metadataAnsweredTip`, `metadataAnsweredByLevelTip`, `metadataUsedTip`, and the old `metadataRequirementNeeded` / `metadataRequirementUsed` keys. `metadataNeededAlternatives` stays.
- **Docs.** The map rule at line 107 ends: "… no board draws a hover-only `.help` on a mark (user, 2026-11-28). S15-39's status dots are plain marks with no hover, click or focus; a legend under "Suggested by this type" says what each means (user, 2026-11-29). Binds S15-39, S15-73." Delete `docs/ideas/board-status-dots-keyboard.md` and its `docs/ideas/README.md` entry: nothing on the dots is hover-only now. The plan's Landed note says D-11 and AC-3.4 changed (user, 2026-11-29): four plain marks (required, possibly required, covered, optional) with no tooltip, and the legend. The DesignSystem README's StatusDot row lists the four styles.
Check: `git grep -n "metadataNeededTip\|metadataUsedDot\|metadataNeededDot\|\.help(mark" macos` prints nothing; `git grep -n "board-status-dots-keyboard" docs` prints only this ship log; scripts/check-pr.sh PASS. Manual (user): every board with a marked suggestion shows the one-line legend under "Suggested by this type", and a board with none shows no legend; a needed field the Source answers shows the green dot with its check; the dots show no tooltip; Tab goes from input to input.

## Round 7 — fix
Head `878b557`. Gate PASS (orchestrator's run). F-12 done: the four kinds (`MetadataBoardMarkKind`), `PVStatusDot.covered`, plain hidden dots, `MetadataBoardLegend` under "Suggested by this type", and the new copy, with the old strings deleted; the map rule rewritten; the idea file deleted. The orchestrator read the diff against the fix plan: it matches. Deviation: `MetadataBoardLabel` lost its `accessibilityIdentifier` parameter, which only the dot's identifier read. Manual (user): the legend on marked boards only, the green check, no tooltip, Tab from input to input.

## Round 8 — review (user-requested, 2026-11-29)
The user asked for a step-back review after the course correction (rounds 3–7). Reviewers: MNT only (dead code and structure). Scope `bc31ee724...545f6804c`, with the whole PR read at head.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-1 | MNT | major | Guides, map row, completed.md and the plan still describe the focusable tooltip dot and `PVHelpIcon(dot:)` | Fix now → F-13 | verified: `docs/design-system-layers.md:140`, `completed.md:5`, map row 158 |
| MNT-2 | MNT | major | A kind is mapped in three places; the legend's hand list is not exhaustive and `allCases` is unused | Fix now → F-14 | verified: `MetadataBoardLegend.kinds`; no `allCases` reader |
| MNT-3 | MNT | major | `MetadataBoardMark` is left over from the tooltip design | Fix now → F-14 | verified: two fields with different readers, built twice per row |
| MNT-4 | MNT | minor | `nameHidden` now hides the whole label | Fix now → F-14 | verified: the base hid the whole label; the dot is always hidden |
| UX-4 | UX | minor | The suggestion row's label Text reads before the input's spoken name (logged in round 1, routed from MNT's Outside my lens) | Fix now → F-14 | the input says the name and status; rides with MNT-4 |
| MNT-5 | MNT | minor | `metadataNeededAlternatives`'s translator comment names a deleted sentence | Fix now → F-14 | verified: `metadataNeededTip` is gone |
| MNT-6 | MNT | minor | Kit style `PVStatusDot.Style.covered` is named after the board's word | Fix now → F-14 | the other kit styles name their look |

Nits (logged): `MNT-7 · PVHelpIconTests.swift:13 · the file came with this PR for the dot frames; its one test checks icon behavior from before the PR` (fixed in F-14) · `MNT-8 · MetadataBoardView.swift:766 · the legend's literal 12 frame` (fixed in F-14) · `MNT-9 · MetadataBoardMarkKind.swift:6 · CaseIterable unused until MNT-2` (fixed by F-14)

### Fix plan 8

**F-13 — Docs describe the plain marks and the legend** (from MNT-1)
Files: `docs/design-system-layers.md` (line 140), `docs/deployment-plan/spike-15/completed.md` (the S15-39 paragraph), `docs/deployment-plan/spike-15/deployment-plan.md` (S15-39 map row, line 158), `docs/deployment-plan/spike-15/design/README.md` (line 34), the plan `S15-39-boards-flag-needed-fields.md`.
Do:
- Layers guide: drop "(drawn through `PVHelpIcon(dot:)`)".
- `completed.md`: rewrite the S15-39 paragraph. Four plain marks: required (red dot), possibly required (yellow ring), covered (green dot with a check), optional (small grey dot). No hover, click or focus. A legend under "Suggested by this type" on boards with a mark. Inputs speak "required / possibly required / required … covered / optional" names. No `PVHelpIcon(dot:)`.
- Map row and design README: wherever they say the status dots open from the keyboard, say they are plain marks with a legend.
- Plan: correct the Landed bullets. `PVHelpIcon` has one init, taking `PVCopy`. `MetadataBoardMark` is gone (F-14). Extend the D-11/AC-3.4 bullet: the change (user, 2026-11-29) also replaces AC-3.1/3.2's spoken text, D-7's `mark: CitationMark?` (now `kind: MetadataBoardMarkKind?`), T-5's strings, and manual check 7's Tab-to-the-dot step. Leave the body's Decisions as written; the Landed note is where the change is recorded.
Check: `git grep -n "PVHelpIcon(dot" docs macos` prints only ship-log and review-log lines; `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-15/prs/S15-39-boards-flag-needed-fields.md` reports no errors.

**F-14 — One kind, exhaustive mappings, no leftover types** (from MNT-2, MNT-3, MNT-4, UX-4, MNT-5, MNT-6, MNT-7, MNT-8)
Files: `macos/App/Features/MetadataBoard/MetadataBoardMarkKind.swift`, `macos/App/Features/MetadataBoard/MetadataBoardView.swift`, `macos/App/DesignSystem/Components/StatusDot/PVStatusDot.swift`, `macos/App/DesignSystem/README.md` (StatusDot row), `macos/App/Platform/L10n.swift`, `macos/App/Resources/Localizable.xcstrings`, `macos/ProvenenciaTests/PVHelpIconTests.swift`, `macos/ProvenenciaTests/MetadataRequirementMappingTests.swift`, `macos/ProvenenciaTests/L10nResolutionTests.swift`. Skills: `add-localized-string`, `add-swift-test`.
Failing test first: `MetadataRequirementMappingTests` — `entry.boardChainHint` is "Or fill in Pages" for a possibly required entry whose alternative is Pages, and nil for required, covered, optional and unmarked entries. `L10nResolutionTests` — `L10n.Sources.metadataMarkName(_:)` gives Required, Possibly required, Covered, Optional.
Do:
- Kit: rename `PVStatusDot.Style.covered(Color)` to `.checked(Color)`; update its doc comment, the preview and the DesignSystem README row.
- In `MetadataBoardMarkKind.swift`:
  - add `extension MetadataBoardMarkKind { var dotStyle: PVStatusDot.Style }`, an exhaustive switch: `.solid(PVColor.danger)`, `.ring(PVColor.warning)`, `.checked(PVColor.success)`, `.quiet`;
  - add `extension CatalogMetadataEntry { var boardChainHint: String? }`: `L10n.Sources.metadataNeededAlternatives(names)` for `.possiblyRequired` with names, else nil;
  - keep `CaseIterable`, which the legend now reads.
- In `L10n.swift`: add `L10n.Sources.metadataMarkName(_ kind: MetadataBoardMarkKind) -> LocalizedStringResource`, an exhaustive switch returning the four existing `metadataMark*` resources, beside `metadataRequirementName(field:kind:)`. Fix `metadataNeededAlternatives`'s comment in both files: "VoiceOver hint of a possibly required metadata row's input, naming the other fields that would also answer it; …" (keep the argument's description).
- In `MetadataBoardView.swift`:
  - delete `MetadataBoardMark`;
  - `MetadataBoardLabel.mark` becomes `markKind: MetadataBoardMarkKind?`, drawing `markKind.dotStyle`;
  - the suggestion input's hint reads `entry.boardChainHint ?? ""`;
  - `MetadataBoardLegend` iterates `MetadataBoardMarkKind.allCases` with `.dotStyle` and `metadataMarkName`, and builds its spoken label from the same; its 12pt square becomes a named constant `legendDotSquare`.
  - Drop `MetadataBoardLabel.nameHidden`. Both the suggestion row and the inherited row put `.accessibilityHidden(true)` on their `MetadataBoardLabel`, because the input's or the value's spoken name already says the field and its status.
- Delete `macos/ProvenenciaTests/PVHelpIconTests.swift`. This PR added it for the dot frames; its remaining test checks icon behavior that predates the PR.
Check: `git grep -n "MetadataBoardMark\b\|nameHidden\|\.covered(\|PVHelpIconTests" macos` prints nothing; scripts/check-pr.sh PASS. Manual (user): the board looks the same as round 7; VoiceOver reads each suggestion row once, as the input's name.

## Round 8 — fix
Head `835a6eb`. Gate PASS (orchestrator's run). F-13 done: the layers guide, `completed.md`, the map row, the design README and the plan's Landed note describe the plain marks and the legend. The plan body's D-11 and § 6 table, and the map's dated "Changed (user, 2026-11-28)" entry, still name `PVHelpIcon(dot:)`, as the fix plan said to leave them. F-14 done: `MetadataBoardMark` and `nameHidden` deleted; `dotStyle`, `boardChainHint` and `metadataMarkName(_:)` are exhaustive over `MetadataBoardMarkKind`; the legend iterates `allCases`; `.checked` replaces `.covered`; `PVHelpIconTests` deleted. The orchestrator read the diff: it matches the plan. Manual (user): the board looks as in round 7; VoiceOver reads each suggestion row once.

## Cost
Plan: 7,693 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 269k |
| 1 | CON | opus | 101k |
| 1 | MNT | opus | 103k |
| 1 | UX | opus | 83k |
| 1 | SEC+PRF | opus | 72k |
| 1 | implementer fix | sonnet | 110k |
| 2 | CON | opus | 58k |
| 2 | MNT | opus | 47k |
| 2 | UX | opus | 39k |
| 2 | implementer fix | sonnet | 85k |
| 3 | implementer fix | sonnet | 100k |
| 4 | implementer fix | sonnet | 77k |
| 5 | implementer fix | sonnet | 83k |
| 6 | implementer fix | sonnet | 73k |
| 7 | implementer fix | sonnet | 116k |
| 8 | MNT | opus | 79k |
| 8 | implementer fix | sonnet | 104k |
| | **Total** | | **1,599k** |
