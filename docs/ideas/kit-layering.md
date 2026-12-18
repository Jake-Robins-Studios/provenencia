# Kit layering

**Status:** idea only — not roadmapped. Split out of the retired `structural-debt.md` on 2026-11-17 (checked against the code that day). No user-visible change unless a section says so; pull one in when a feature next changes that code. Places where the design system and the features cross their line, or one control is built twice ([`design-system-layers.md`](../design-system-layers.md), [`add-ui-component`](../../.agents/skills/add-ui-component/SKILL.md)).

## The kit's delete impact takes a Features type

`PVDeleteImpact` takes `WorkspaceLocation`, a `Features/` type, so the kit check allows it (`scripts/check-guidance-names.allow`); move the type out of `Features/Workspace` or pass the destination in. (A-39, S13-34)

## Hovering focus rings built by hand

One hand-built ring is left: `CircularLinkNodeStyle` / `CircularLinkNodeStyleBody` (`CircularLinkDiagram.swift`), added by S13-28 with the same `PVHoverEffect`, `isFocused` and `.pvFocusRing` (Person page audit P-25). Give `PVFocusRingButtonStyle` a hover variant (`hoverFill:`, `onHoverChange:`) and move it onto that. (A-41, S13-35) `PVFocusRingButtonStyle` also never reads `configuration.isPressed`, so its seven callers (`PersonTimelineSection`, `PersonAffiliationsSection`, `ConclusionGallerySection`, `PlaceRelationshipRow`, `SourceTypeFormatsSection`, `SourcePageArtifactRow`, `PVTileCard`) lose the pressed dimming `.plain` gave them. (S16-46 review)

## The bound-list overflow repeats the badge's count

`L10n.Properties.boundOverflow` ("+%lld") duplicates `PVBadge.moreCount`; move it onto the badge. (A-38, S13-34)

## Page column metrics with one Features caller

`PVPageColumnsMetrics.pinOffset` and `sideColumnWidths` live in the kit with one Features caller (`ConclusionPinnedSideColumn`), and `PVPageColumnsTests` reads `PersonSourcesColumns.minWidth`. (P-26, Person page audit)

## The circular link diagram's unused options

`CircularLinkDiagramStyle` has one value and `CircularLinkArc.color` is set only in a preview and a test, and the adapter's `mappingNodes` second pass reads `neighborCount` (it also builds the node labels, help and accessibility text, so only the counting is extra). (P-26, Person page audit)

## Promote's record picker pads its hit rows twice

The combo box's row padding and `PVSearchHitRow`'s own both apply, so a hit row in Promote's picker sits further in than in the omnibar's list. (S16-52 review M-3)

## The other toggles do not dim under `.disabled(_:)`

`PVFormDialog` disables its form body while it runs, and `PVCheckbox` dims then (S16-73). `PVSwitch`, `PVRadio` and `PVArtifactChecklist` still dim only on their own parameter, so inside a running form they refuse clicks and keep full strength; their disabled opacity is 0.5 where `PVHoverEffect`'s is 0.45. Read `\.isEnabled` in each, and pick one disabled opacity. (S16-73)

## The table writes its own movement keys

`PVTable.handleKey` writes out ⌥↑/↓, Home/End and Page Up/Down itself, with a literal `10` for `PVListKeyboard.pageStep`, and `PVTableSelection.moveIndex` is the no-edge branch of `PVFloatingMenuSelection.moveIndex`. Move the movement cases onto one `PVListKeyboard.moveIndex` call and delete `PVTableSelection.moveIndex` and its tests in `PVTableTests.swift`; no behaviour change. The table keeps its selection, type-to-select and Escape. (S16-65 review M-3) `PVContextMenuKeyboard.handle` (`PVContextMenu.swift`) also lists the movement keys `moveIndex` owns. (S16-51 review)

## Whether `PVTable` follows the native list

`PVList` is the platform's list since S16-67 (selection, ↑/↓, Page Up/Down and scrolling from SwiftUI's `List`), while `PVTable` stays custom chrome: two selection looks (the system accent bar, a 2 pt accent bar on `surfaceSelected`) and two meanings of Page Up/Down (the platform's screen, a clamped ten rows). Decide whether Source types, Metadata and Properties move onto the native list, taking `PVColor.onSelection` and `PVListPageHeader` with them, or keep the table and its type-to-select and ⌥↑/⌥↓ until a brief draws them. STEP-8's findings on the native list: type-select not yet checked (user's manual check); ⌥↑/⌥↓ not yet checked (user's manual check). `PVList`'s own Home/End handler is needed: without it End stops short at 100 Sources (S16-71). (S16-67) The Sources list's SwiftUI `Table` (S16-71, `pvNativeListBehavior` around it) is the pattern a move would reuse; its limits are that a column's width must be fixed (a range drifts on resize) and a column cannot be left out by an `if` below macOS 14.4.

## Feature controls that hand-build the field focus handle

`PersonTimelineSection.swift`, `PersonAffiliationsSection.swift`, `PlaceRelationshipRow.swift`, `ReconciledValueRow.swift` and `ConclusionGallerySection.swift` each put `.focused(binding, equals: …)` beside `.pvActivatesOnReturn(when: binding.wrappedValue == …)` on a control by hand. After S16-84 each is one `.pvFieldFocus(PVFieldFocus(binding, equals: …), returnAction:, alwaysFocusable: false)` call, with no Tab order change. (S16-84 review M-2)

## The Source type page's Details draft is a second form draft

Since S18-05 the Metadata fields page's form holds its draft in a `PVInlineDraft` (errors, saving, the unsaved-work entry and Keep editing's focus from the kit). `SourceTypePageModel` still keeps `draft: SourceTypeDraft?`, `saveError`, `revertEdit` and a hand-built `unsavedEntry` whose `show` does nothing, for the same job on the same `VocabularyFormActions` footer. Move it onto `PVInlineDraft` as Metadata did (a `typeID` on the value, `saved` capturing the session), so Keep editing focuses its field. (S18-05 review M-9)

## A successful Try again drops the keyboard

From S18-13 (UX-3, user 2026-12-03). When `PVRetryCallout`'s Try again succeeds, the callout goes away with the focused button, and nothing moves the keyboard or speaks, so a VoiceOver user hears the spinner end and then nothing. The kit only handles a retry that fails again (`claimFocusAfterPressedRetry`). S18-13 fixed onboarding by hand: the model raises `openRecoveryRevision` on a successful retry and `OnboardingChooseFileView` claims Continue. The other callers still drop focus: `PVFormLoadArea`, `QueryHandle+RetryCallout` (every workspace read), `PromoteView`, `EvidenceGraphView`, `SourceTypeFormatsSection`. Each needs its own landing place (the loaded content's first control, or an announcement), so the shape is probably a kit hook — a recovery revision or a focus target passed in — rather than one fixed target; onboarding moves onto it when it lands.

## Page titles are hand-built at each page

From S19-25. A page's title is a hand-built `Text` at each page (`PVListPageHeader`, `SourcePageIdentityHeader`, `EvidenceGraphHeader`, `PromoteView`, `VocabularyPanelHeader`, and `SourceTypePageHeader`), each adding `.isHeader` itself. A candidate for a kit page title that carries the font, colour and heading trait once.
