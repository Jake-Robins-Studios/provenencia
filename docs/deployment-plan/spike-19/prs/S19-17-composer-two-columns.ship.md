# Ship log — S19-17 The composer's two columns

**Plan:** [`S19-17-composer-two-columns.md`](S19-17-composer-two-columns.md) · **Branch:** `s19-17-composer-two-columns` · **PR:** #1307
**State:** ready

## Round 0 — implement
Head `925c890f9`. Lint PASS. Draft PR #1307. Report deviations (all in the plan's Landed note): version 0.92.2 → 0.93.0 (main moved); unshowable board write shows as `metadataColumnError` above the board; draft board counts "own · inherited", `metadataInheritsNew` deleted; `LiveMetadataBoardHost.owner` internal for T-6; `isSidebarCollapsed`/`isCollapsed` kept, read-only over `RememberedFlag`; `RememberedFlag.value` via `access`/`withMutation`; `L10nPluralTests` lost `pageCount`; `artifactKind*` kept; D-13 removal in the composer commit; brief moved to `design/archive/` with links fixed. Not verified in the app: AC-1.1, AC-1.3, AC-1.5, AC-2.2, AC-2.8, AC-4.1, STEP-8 visual check, §11 D-7 focus/VoiceOver and the >1 s board-hold stop conditions.

## Round 1 — review
Gate (beside review): FAIL xcode-test → GATE-1. Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers.py). The first CON reviewer died with an internal error after 2 tool calls; a fresh CON reviewer ran in its place.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| GATE-1 | gate | blocker | `EvidenceGraphKeyRoutingHostedTests.theCanvasKeysMoveAndOpenTheSelectedCard` fails: Space does not activate, Escape leaves no selection, Return opens no edit sheet | Fix now → F-1 | gate output; the test file is untouched by the PR |
| PRF-1 | PRF | blocker | Each confirmed metadata value reloads the composer's off-screen Evidence graph (rows + positions), once per value instead of once per sheet Save | Rejected (user, 2026-12-17: "not fix what isn't broke") | verified the reload path; only a Page value changes graph rows (`graphfill/load.go:242-248`), the effect is per table (`registry.go:441-444`). Measured at Scale with a throwaway handler test (110 Subjects, 331 Observations, 6 Citations, the five reload RPCs after a Citation `SetMetadata`, 21 runs): `setMetadata` median 0.9 ms; reload after a write median 2.1 ms, max 2.3 ms; warm 0.7 ms. Text Observations only; Swift decode not counted |
| UX-1 | UX | blocker | Discard or a Citation switch keeps the old board's typed text in the new board's suggestion rows | Fix now → F-2 | verified: `MetadataBoardView.swift:447` `@State draft`; `CitationComposerMetadataPanel` gives the view no board identity |
| CON-1, UX-2 | CON, UX | major | Crossing 1600 pt remounts both panels: typing lost, stale `typedFieldIDs` flag, scroll and focus reset | Fix now → F-3 | verified: `CitationComposerView.swift:246-257` `if widthClass == .wide { … } else { regularPanels }`; D-7 promises nothing is lost |
| CON-2, UX-3, MNT-4 | CON, UX, MNT | major | The closed panel at Regular stays in the Tab loop; focus handback only on the rail, two hand-written restore paths | Fix now → F-4 | code shape: only `allowsHitTesting(false)` + `accessibilityHidden(true)`; Show path `openPanel(.metadata)` skips `swapPanels` |
| MNT-1 | MNT | major | FakeStore `createCitationWithObservations` re-implements the engine's draft merge and adds `createCitationMetadata` beside `createCitationHold` | Fix now → F-5 | verified: `FakeStore.swift:274,320,2706`; `.cursor/rules/swift-tests.mdc:23` (touched method moves to `script.enter`) |
| MNT-2 | MNT | minor | Live vs draft board told apart by downcasts and a side `draftBoardRead` flag | Fix now → F-6 | code this PR adds |
| MNT-3, CON-3 | MNT, CON | minor | Comments, xcstrings notes and Landed note (7) the change made untrue | Fix now → F-7 | `rg` over `macos/` and the plan |
| UX-4 | UX | minor | Save citation's unconfirmed-metadata stop does not open the Metadata panel | Fix now → F-8 | `CitationComposerModel.swift:366-370` |
| UX-5 | UX | minor | Keep editing on dirty Citation fields leaves Metadata open at Regular | Fix now → F-8 | `unsavedEntry.show: {}` |
| UX-6 | UX | minor | Rail is a `.plain` button with no focus ring | Fix now → F-8 | kit's `PVFocusRingButtonStyle` |

Nits (logged): `MNT-5 · PVScrollMemory.swift:78 · drop unused default id` · `MNT-6 · CitationComposerPanelRail.swift:982,990 · build the rail line once` · `MNT-7 · CitationComposerPanelRail.swift:1014 · redundant .isButton` · `UX-7 · CitationComposerPanelRail.swift:890 · add accessibilityIdentifier` · `UX-8 · metadataUnsavedEntry.show writes Regular's remembered panel at Wide` · `CON-4 · completed.md:5 · add "Version 0.93.0."`

### Fix plan 1
Order: the gate blocker, the board-identity blocker, the two D-7 majors, the fake, then minors.

**F-1 — `theCanvasKeysMoveAndOpenTheSelectedCard` fails** (from GATE-1)
Files: find the cause; the test file is untouched by this PR. Suspects: the composer's focus handling (`focusKeeper`, `swapPanels`), `RememberedFlag` over `isCollapsed`/`isSidebarCollapsed`, the moved `EvidenceGraphArtifactMenuRow`, anything in the cards page's key routing this PR touched.
Failing test first: `scripts/test.sh swift -only-testing:ProvenenciaTests/EvidenceGraphKeyRoutingHostedTests/theCanvasKeysMoveAndOpenTheSelectedCard`. The gate's lines (round 1 at `925c890f9`):
```
EvidenceGraphKeyRoutingHostedTests.swift:184: Expectation failed: rig.model.selection.activated == personID  (activated → nil)
EvidenceGraphKeyRoutingHostedTests.swift:187: Expectation failed: rig.model.selection.ids == [personID]       (ids → [])
EvidenceGraphKeyRoutingHostedTests.swift:190: Return did not open the edit sheet.
```
Run it alone first and on `main` (ec5a99d17) to tell a regression from a test that depends on timing. If it fails only in the full suite, find what it shares with another test and make it deterministic; never re-run to pass it (no repeat runs for flakes).
Do: fix the cause in product code if this PR broke key routing; fix the test only if it depends on order or timing.
Check: the test passes alone and in `scripts/test.sh swift -only-testing:ProvenenciaTests/EvidenceGraphKeyRoutingHostedTests`; scripts/lint.sh PASS.

**F-2 — A new board keeps the old board's typed text** (from UX-1)
Files: `macos/App/Features/CitationComposer/CitationComposerMetadataPanel.swift`.
Failing test first: none reaches view-local `@State`; say so in the report. Add to the plan's Manual check: type "14" in Page on cit-1 without confirming, switch to another Citation whose board also suggests Page → the row is empty; same after Discard.
Do: give `MetadataBoardView` the board's identity, `.id(ObjectIdentifier(board))`, so a new `MetadataBoardModel` remounts its rows with empty buffers.
Check: scripts/lint.sh PASS.

**F-3 — Crossing 1600 pt remounts both panels** (from CON-1, UX-2)
Files: `macos/App/Features/CitationComposer/CitationComposerView.swift` (`composeSplit`, `regularPanels`).
Failing test first: none reaches view identity; add to the Manual check: type "14" in a suggested row at Wide, collapse the sidebar (or narrow the window) below 1600 pt and back → the text stays, no rail dot, no leave question, each panel keeps its scroll.
Do: one view tree for both widths. Render `regularPanels`' structure at every width and change only geometry by `widthClass`: slot width `wide ? 2 * panelWidth : panelWidth + railWidth`, the Metadata panel's offset `wide ? panelWidth : railWidth`, no rail at Wide, both panels hit-testable and visible to VoiceOver at Wide, the divider between them at Wide. No `if widthClass == .wide { … } else { … }` around the panels. D-7 (fixed slot, both mounted) stays as written.
Check: scripts/lint.sh PASS; the composer tests in STEP order pass.

**F-4 — The closed panel at Regular leaves the Tab loop; one focus handback** (from CON-2, UX-3, MNT-4)
Files: `CitationComposerView.swift` (`regularPanels`, `swapPanels`), `CitationComposerEvidenceColumn.swift` or `citationPanel`, `MetadataBoardView.swift` (`isActive`).
Do: at Regular, the closed panel is `.disabled(true)` as well as `allowsHitTesting(false)` / `accessibilityHidden(true)` (its state stays mounted). Give the Citation panel the same `isActive` input the board takes, so each panel gives up and takes back its own focus on `isActive` changes, writing through `FocusClaim` as `FocusKeeper.swift` says; `swapPanels` only flips the open panel. Because focus follows `isActive`, every way of opening a panel (rail, `metadataUnsavedEntry.show`, F-8's paths) moves focus. Remove `restoredFormFocus`. If the closed panel cannot leave the Tab loop without unmounting, that is the plan's §11 stop condition: stop and report.
Check: scripts/lint.sh PASS; add to the Manual check: at Regular with Metadata open, Tab repeatedly → focus never reaches the hidden Label or Transcription; Back → Keep editing with the cursor in Label → focus leaves Label when Metadata opens.

**F-5 — FakeStore's create goes through the script hook** (from MNT-1)
Files: `macos/App/Platform/FakeStore.swift`, `macos/ProvenenciaTests/CitationComposerModelTests.swift` and every test using `createCitationHold`. Rule: `.cursor/rules/swift-tests.mdc:23`.
Do: `createCitationWithObservations` calls `try await script.enter(CoreMethod.createCitationWithObservations, <arguments including metadata>)` first and joins `wired`. Delete `createCitationMetadata` and `createCitationHold`; tests use `script.calls(...)` and `script.hold(...)`. Remove the draft-over-inherited merge loop (an engine rule; the Go handler tests pin it): store the inherited board as before this PR, and a test that needs post-create rows seeds them.
Check: `rg -n "createCitationHold|createCitationMetadata" macos` prints nothing; T-6 and the tests that held the create pass; scripts/lint.sh PASS.

**F-6 — One typed value for the live or draft board** (from MNT-2)
Files: `CitationComposerModel.swift`, `CitationComposerModel+Metadata.swift`, `CitationComposerModelTests.swift`.
Do: replace the downcasts and `draftBoardRead` with one value, e.g. `enum MetadataPanelBoard { case live(LiveMetadataBoardHost, MetadataBoardModel), draft(MetadataDraftHost, MetadataBoardModel, readID: Int) }` with a `board` accessor; `syncMetadataBoard`, `saveCitation` and the test helper switch on it.
Check: `rg -n "as\? (LiveMetadataBoardHost|MetadataDraftHost)|is MetadataDraftHost|draftBoardRead" macos` prints nothing; the composer tests pass; scripts/lint.sh PASS.

**F-7 — Comments and notes the change made untrue** (from MNT-3, CON-3; CON-4 rides)
Files: `L10n.swift:4655,4663,4671,4678` and the same 4 comments in `Localizable.xcstrings`; `PVScrollMemory.swift:43`; `EvidenceGraphArtifactSelect.swift:47`; `CatalogQueryRegistryTests.swift:230`; `EvidenceGraphCitationsTests.swift:299`; the plan's Landed note (7) (`artifactKind*` are read by `EvidenceGraphArtifacts.swift:50-55`); `completed.md` S19-17 entry gains "Version 0.93.0.".
Do: reword as in MNT-3 (panel header and rail; one scroll view per id; the Artifact switcher's row; no sheet, no Done).
Check: `rg -n "metadata button|metadata sheet|composer's Done|One scroll view per page" macos docs/deployment-plan/spike-19/prs/S19-17-composer-two-columns.md` prints nothing; scripts/lint.sh PASS.

**F-8 — Show the panel that holds what is unsaved; the rail's focus ring** (from UX-4, UX-5, UX-6)
Files: `CitationComposerModel.swift` (`saveCitation`, `unsavedEntry`), `CitationComposerPanelRail.swift`.
Failing test first: `CitationComposerModelTests` — at Regular with the Citation panel open, a new Citation's Save citation with unconfirmed metadata opens `.metadata` and bumps `metadataShowRequest`; with Metadata open and dirty fields, `unsavedEntry.show()` opens `.citation`.
Do: on the unconfirmed-metadata stop, do what `metadataUnsavedEntry.show` does; `unsavedEntry.show` calls `openPanel(.citation)`. The rail button takes `PVFocusRingButtonStyle(cornerRadius: 0)` and drops `.accessibilityAddTraits(.isButton)`.
Check: the new tests pass; scripts/lint.sh PASS.

## Round 1 — fix
Head `4001e1856`. Lint PASS; implementer ran the whole Swift suite (3011 tests, TEST SUCCEEDED). Commits `aa676b8a8` (F-2), `ff0a9b593` (F-3, F-4), `10c764beb` (F-5, F-6, F-8), `4001e1856` (F-7, Manual check steps 8–10). F-1 **not reproduced**: `EvidenceGraphKeyRoutingHostedTests` passed 11/11 alone at `925c890f9`, and the full suite passed on the branch before and after the fixes; no code changed. GATE-1 → Rejected per the rule, with that output; the implementer notes the test's `rig()` presses keys with no settle after `selectSubject`, so a FAIL in step 8's full gate goes to a fix round on that cause. F-2, F-3, F-4: no test reaches view identity; manual check steps 8–10 added. F-8's rail focus ring (UX-6) **not done** → Fix plan 2. Plan lines 11, 33 and §9 reworded for F-7's `rg`.

## Round 2 — review
Gate: none beside it (step 8 runs the full gate). Reviewers: CON (CON-1, CON-2), MNT (MNT-1), UX (UX-1, UX-2, UX-3). Not sent back: SEC+PRF (PRF-1 rejected). Scope `925c890f9...4001e1856`. All three: no new blocker.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1, UX-2 | CON, UX | — | Round 1 | Resolved | one `panels` ZStack at every width (`CitationComposerView.swift:244,299-337`) |
| CON-2, UX-3, MNT-4 | CON, UX, MNT | — | Round 1 | Resolved | `.disabled(!open)` on both panels; each panel's focus follows `isActive` via `FocusClaim` |
| UX-1 | UX | — | Round 1 | Resolved | `.id(ObjectIdentifier(board))`, `CitationComposerMetadataPanel.swift:36` |
| MNT-1 | MNT | — | Round 1 | Resolved | `script.enter`, `wired`; old names gone |
| MNT-2, MNT-3/CON-3, UX-4, UX-5 | — | — | Round 1 minors | Resolved (orchestrator read) | F-6 `rg` clean; F-7 `rg` clean (CON round 2); F-8 test `theStopShowsThePanelThatHoldsTheUnsavedWork` covers both stops |
| UX-6 | UX | minor | Rail focus ring | Not resolved → F-9 | F-8 part not done |
| UX-9 | UX | major (raised unnumbered: round 2 adds only blockers) | The Citation panel's focus handback also fires on a width change: widening pulls the cursor from a Metadata row to Label; narrowing hands focus to a disabled field | Fix now → F-10 (small, agreed by D-7, reversible; in code the fix round added) | traced in `CitationComposerEvidenceColumn.swift:41-49` and `FocusKeeper` `widthStop`; medium confidence |

Nits (logged): `CON-5 · S19-17 plan :237,281 · STEP-4 and T-6 still name createCitationMetadata` (rides F-11).

### Fix plan 2
**F-9 — The rail's focus ring** (from UX-6)
Files: `macos/App/Features/CitationComposer/CitationComposerPanelRail.swift`.
Do: `.buttonStyle(PVFocusRingButtonStyle(cornerRadius: 0))` (kit: `Components/FocusRingButton/PVFocusRingButtonStyle.swift`) in place of `.plain`; drop `.accessibilityAddTraits(.isButton)`.
Check: scripts/lint.sh PASS.

**F-10 — Focus moves back only on a swap, not on a width change** (from UX-9)
Files: `CitationComposerEvidenceColumn.swift`, `CitationComposerView.swift` (`focusKeeper` `isShown`), `MetadataBoardView.swift` if its `isActive` handback has the same shape.
Failing test first: a model-level test if one reaches it; otherwise say so and add the manual check.
Do: a panel takes back its remembered stop only when it opens on a swap (the open panel changes at Regular), not when `widthClass` changes. Clear the remembered stop when going to Wide while the other panel holds the keyboard. The composer's `focusKeeper` `isShown` returns false for Citation stops while the Citation panel is closed, so a narrow never hands focus to a disabled field.
Check: scripts/lint.sh PASS; add to the plan's Manual check: "At Regular, cursor in Label, open Metadata, type in Page, widen past 1600 pt: the cursor stays in Page" and "At Wide, cursor in Label, remembered panel Metadata, narrow below 1600 pt: no field shows focus inside the closed panel".

**F-11 — Plan lines F-5 made untrue** (from CON-5)
Files: `docs/deployment-plan/spike-19/prs/S19-17-composer-two-columns.md` STEP-4 (:237) and T-6 (:281).
Do: a Landed-note item: the fake's create goes through `script.enter`; T-6 reads the draft from `script.calls`; the fake applies no draft (the Go handler tests pin it).
Check: scripts/lint.sh PASS.

## Round 2 — fix
Head `0f9445685`. Lint PASS; `CitationComposerModelTests` and `EvidenceGraphKeyRoutingHostedTests` pass. F-9, F-10, F-11 done; no test reaches F-10 (view-local focus by width), manual check step 11 added. Landed note gains item (8) for the fake's create. Deviations: none.

## Result
Full gate PASS at `0f9445685` (main unmoved; go-perf SKIP: no Go change; swift-perf PASS; xcode-test PASS, including `theCanvasKeysMoveAndOpenTheSelectedCard`) · open: none · follow-ups: none · to user: PRF-1 (answered: keep the plan)

## User round 1 — implementer + review
Batch: USR-1, USR-2 (user, 2026-12-17; "That's everything"). Path chosen by the user: implementer + review (quick lens).

| ID | Note | Decision |
| --- | --- | --- |
| USR-1 | The panel layout does not match the board, and the rail ("drawer accordion title") covers the Citation and Metadata panels (screenshots at Regular, both panels). Review against the board | Diagnosed, not fixed: (a) `CitationComposerPanelRail` draws its background at the unrotated text's length (`.fixedSize()` + `rotationEffect` + `frame(maxWidth: .infinity)`), about 100 pt, over the open panel's edge, though its frame is 44; (b) no slide: the Metadata panel sits at x = 44 at every Regular state and only `zIndex` swaps, where the board slides it from 400 to 44; (c) the rail is not the board's: no chevron icon, all text mono and muted, centred, where the board has the icon at the top, the label in primary weight and the count in mono, top-aligned, a left border only, the dot at the top-right corner. STEP-8's visual check against `ce-1a`–`ce-1d` never ran, and no reviewer opened the board |
| USR-2 | At Wide, make the two panels slightly wider: 10–20% | Proposed 460 pt each at Wide (+15%), Regular stays 400; at the 1600 pt line the viewer keeps 680 pt. The board's `ce-6` says its 400 pt is not a requirement |

### Fix plan U1
The board is the S19-D9 "Citation composer" page, frames `ce-1a`–`ce-1d`, `ce-2`, `ce-3b`, `ce-4`, laid out by its "Composer Frame" component. The reviewer cannot open the board, so its numbers are copied here; they bind this round. The implementer opens https://claude.ai/artifact/VTZV29RdLdoNapYLDiEEZd (files `project/Citation Composer.dc.html`, `project/Composer Frame.dc.html`) only to check a number below, not to add scope.

Board layout, Regular (pane < 1600): the panels' slot is `panel + rail` = 444 pt, right of the viewer. The Citation panel sits at x = 0, 400 wide, always. The Metadata panel is 400 wide at x = 400 when closed (off the slot's right but for the 44 pt the rail covers) and slides to x = 44 when opened, over the Citation panel, in 260 ms ease-out; closing slides it back to x = 400. The Citation panel stays put; it is hidden (no click, Tab or VoiceOver) only once Metadata is open. The Metadata rail is 44 pt at the slot's right edge (x = 400) while Citation is open; the Citation rail is 44 pt at the slot's left edge (x = 0) while Metadata is open; a rail fades in 120 ms after a 140 ms delay and out at once. Reduce Motion: no slide, no fade. Wide (pane ≥ 1600): both open side by side, no rails, the viewer takes the rest.
Board rail: a real button, full height, `surfaceCard` background, a 1 pt `borderSubtle` line on its **left** edge only, content top-aligned with 16 pt top padding and 14 pt between items: first a 16 pt chevron (Metadata's rail: chevron pointing left; Citation's rail: chevron pointing right), then the label read top to bottom (text turned 90° clockwise): the title in body font, 12 pt, medium weight, `textPrimary`, then " · <count>" in mono, 12 pt, `textMuted`. The unsaved dot: 8 pt `warning` circle at the rail's top-right corner (8 pt in from the top and the right), with a 2 pt `surfaceCard` ring. VoiceOver label as today.
Board panel: each panel has a 1 pt `borderSubtle` line on its left edge; the header is `PVSectionHeader` with 14 pt top, 16 pt sides, 8 pt bottom padding and a 1 pt `borderSubtle` line under it; the Citation scroll pads 12/16/20 (top/sides/bottom), the Metadata scroll 8/12/16; the Return bar is right-aligned with 10/16 padding and a line on top.

**U-1 — The rail is 44 pt and draws only inside it** (from USR-1 a)
Files: `macos/App/Features/CitationComposer/CitationComposerPanelRail.swift`.
Do: lay the turned label out so its length never becomes the rail's width (e.g. measure the text unturned inside a fixed 44-pt-wide container and turn it with a frame that swaps width and height, or a `Layout`; no `.fixedSize()` text sitting in a `frame(maxWidth: .infinity)`). The rail's background, hit area and focus ring are exactly 44 pt wide. Nothing of the rail covers the open panel.
Check: a hosted test if the existing hosted-test harness reaches it (the rail's frame width is 44 inside a pane of 1102 pt); otherwise say so. scripts/lint.sh PASS.

**U-2 — The rail matches the board** (from USR-1 c)
Files: `CitationComposerPanelRail.swift`; `CitationComposerView.swift` (which chevron each rail gets).
Do: as "Board rail" above, with kit tokens and `PVIcon` (`chevronBack` / its forward pair). Left line only; drop the trailing one.
Check: scripts/lint.sh PASS.

**U-3 — The Metadata panel slides** (from USR-1 b)
Files: `CitationComposerView.swift` (`panels`, `swapPanels`).
Do: as "Board layout, Regular" above: the Metadata panel's x is 44 when open and `panelWidth` when closed, animated by the swap; the Citation panel never moves; the rails appear and fade as the board says; Reduce Motion swaps at once. Keep one view tree at every width (F-3) and the closed panel's `.disabled`/hit/VoiceOver handling and focus handback (F-4, F-10) as they are; the Citation panel becomes the closed one only once the slide ends is not required — it may close at once, as today.
Check: the composer tests pass; scripts/lint.sh PASS.

**U-4 — Panel chrome matches the board** (from USR-1, "review against the board")
Files: `CitationComposerEvidenceColumn.swift`, `CitationComposerMetadataPanel.swift`, `CitationComposerView.swift` (`returnBar`, the panel borders).
Do: compare each item of "Board panel" above with the code and change only what differs (header padding 16 pt sides, the line under each header, each panel's left line, the scroll paddings, the Return bar's padding). Record each difference found and fixed in the report; anything else that differs from the board and is not listed here is reported, not changed.
Check: scripts/lint.sh PASS.

**U-5 — Wider panels at Wide** (from USR-2)
Files: `CitationComposerView.swift`.
Do: the panel width is 460 pt at Wide and 400 pt at Regular (one place decides it from the width class); the Wide slot is `2 × 460`, the Metadata panel at x = 460. Regular's 444 pt slot is unchanged. Note it in the plan's Landed note as a user call after the board (user, 2026-12-17).
Check: scripts/lint.sh PASS; add to the plan's Manual check: at Wide each panel is 460 pt and the viewer takes the rest; at Regular the slot is 444 pt and the Metadata panel slides over the Citation panel without the viewer moving.

Then: the whole Swift suite through `scripts/test.sh swift` once at the end of the round.

### User round 1 — fix and review
Head `2bb755b6e` (`5665c11a0` panel chrome; `2bb755b6e` rail, slide, Wide width). Lint PASS; whole Swift suite PASS (3011). U-1–U-5 done; U-1 hosted test not added. U-4 differences found and fixed: header sides 20 → 16 and a line under each header; a left line on each panel (replaces the Wide-only trailing line and the viewer's); Citation scroll 4/20/20 → 12/16/20; Metadata scroll 4/20/20 → 8/12/16; Return bar 20/8 → 16/10. Implementer did not open the board (used the fix plan's numbers). Gate `--no-perf` beside review: PASS. Review: quick lens.

| ID | Severity | Title | Decision |
| --- | --- | --- | --- |
| QCK-1 | major | Closing Metadata shows no slide: the Citation panel's `zIndex` flips above it at once (`zIndex` is not animated) | Fix now → U-6 (user chose implementer + review) |
| QCK-2 | major | Reduce Motion still fades the rail in after 140 ms: the transition carries its own animation | Fix now → U-7 |
| QCK-3 | major | Two rail views (`if/else`) lose keyboard and VoiceOver focus on activation; one rail view with state-driven content fixes QCK-2 too | Fix now → U-7 |
| QCK-4 | major | U-1's hosted check skipped though `NSHostingView.fittingSize` reaches the rail (a hit contract) | Fix now → U-8 |

Nits (logged): `QCK-5 · CitationComposerView.swift:297-306 · panels doc comment above the wrong symbol and out of date` · `QCK-6 · CitationComposerPanelRail.swift:15 · caption - 1 is an off-scale size` · `QCK-7 · CitationComposerPanelRail.swift:52 · stroke centred on the dot: 6 pt fill, 1 pt ring`

### Fix plan U2
User chose implementer + review for QCK-1–QCK-4 (2026-12-17). The nits ride along.

**U-6 — Closing Metadata slides** (from QCK-1)
Files: `macos/App/Features/CitationComposer/CitationComposerView.swift` (`panels`).
Do: a fixed stacking order at every Regular state: Citation panel `zIndex(0)`, Metadata panel `zIndex(1)`, rail `zIndex(2)`. No `zIndex` that depends on which panel is open. Closed, the Metadata panel overlaps only x 400–444, under the rail; at Wide the panels do not overlap.
Check: scripts/lint.sh PASS.

**U-7 — One rail view; no fade under Reduce Motion** (from QCK-3, QCK-2)
Files: `CitationComposerView.swift`, `CitationComposerPanelRail.swift` if its inputs change.
Do: one `CitationComposerPanelRail` under `if !wide`, with the same identity in both Regular states (no `if metadataOpen { … } else { … }` around it). Its title, meta, dot, chevron and x offset (0 with Metadata open, `width` with Citation open) come from the state. Its opacity: 0 at once when a swap starts, then 1 over 120 ms after 140 ms, through `pvAnimation` / the Reduce Motion gate in `PVMotion.swift`; with Reduce Motion on it is 1 at once and does not fade. No transition with an attached animation. A keyboard user who presses the rail keeps focus on it (Full Keyboard Access: Tab to the Metadata rail, Space, Space again swaps back).
Check: scripts/lint.sh PASS; add to the plan's Manual check: with Full Keyboard Access on, Tab to the rail, press Space twice: the panels swap twice and the rail keeps the focus ring; with Reduce Motion on, the rail shows at once.

**U-8 — The rail's width is pinned** (from QCK-4)
Files: `macos/ProvenenciaTests/` (a new or existing layout test file; the shape of `DateValueEditorFormLayoutTests.swift:13-15`).
Failing test first: host `CitationComposerPanelRail(...)` with a long title and count and no outer frame in `NSHostingView`; `fittingSize.width == 44`. Show it red on the rail as it was at `0f9445685` if that compiles against the test, else say so.
Check: the test passes; scripts/lint.sh PASS.

**Nits riding along** (QCK-5, QCK-6, QCK-7): move the `panels` doc comment onto `panels` and reword it for the slide (Metadata sits off the slot's right when closed); name the rail's 12 pt as one constant in the rail with a comment that it is the board's rail size (no new type-scale token); draw the dot as an 8 pt `warning` circle on a 12 pt `surfaceCard` circle (or `strokeBorder`), so the fill is 8 pt with a 2 pt ring.

Then: the whole Swift suite through `scripts/test.sh swift` once at the end of the round.

### User round 1 — fix U2 and review
Head `3e9855a79` (`b58e778d7` fixes; `3e9855a79` manual check step 12). Lint PASS; whole Swift suite PASS. U-6, U-7, U-8 and QCK-5/6/7 done; U-8 not shown red (the old rail has no `symbol:` argument, so the test does not compile there). Deviation: the fade is a cancellable task on a `railShown` state, not `pvAnimation`. Review: quick lens, round U2.

| ID | Severity | Title | Decision |
| --- | --- | --- | --- |
| QCK-8 (reviewer's QCK-1) | major | The one rail's offset rides the swap's 260 ms slide, so it drifts about 400 pt across the slot while fading in; the board fades it in at the edge | Fixed in `4dc8c542a` (quick fix, user's choice): `.animation(nil, value: metadataOpen)` on the rail's offset; no test reaches view animation, manual check step 12 extended |
| QCK-9 (reviewer's QCK-2) | minor | Reduce Motion turned on within 140 ms of a swap, then a swap: the rail stays at opacity 0 | Fixed in `20623eb38` (quick fix): the Reduce Motion branch sets `railShown = true`; no test reaches it |

Nits: `QCK-10 · CitationComposerView.swift:19 · the fade doc comment covers only railFadeDelay` (fixed in `4dc8c542a`).

Full gate PASS at `20623eb38` (main unmoved; swift-build, swift-perf and xcode-test PASS; go-perf SKIP: no Go change). Manual check steps renumbered (the duplicate 12 is now 13).

## Cost
Plan: 5,482 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 365k |
| 1 | CON (died: internal error) | opus | 15k |
| 1 | CON | opus | 172k |
| 1 | MNT | opus | 147k |
| 1 | UX | opus | 127k |
| 1 | SEC+PRF | opus | 100k |
| 1 | implementer fix | sonnet | 167k |
| 2 | CON | opus | 57k |
| 2 | MNT | opus | 48k |
| 2 | UX | opus | 53k |
| 2 | implementer fix | sonnet | 90k |
| 1 | orchestrator PRF-1 timing (throwaway handler test) | — | — |
| U1 | implementer | sonnet | 95k |
| U1 | QCK | opus | 65k |
| U2 | implementer | sonnet | 82k |
| U2 | QCK | opus | 48k |
| U3 | orchestrator (quick fix) | — | — |
