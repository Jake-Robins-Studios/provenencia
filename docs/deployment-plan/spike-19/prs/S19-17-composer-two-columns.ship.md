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
