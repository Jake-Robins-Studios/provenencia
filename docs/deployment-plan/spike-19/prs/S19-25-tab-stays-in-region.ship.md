# Ship log — S19-25 Tab stays in its region

**Plan:** [`S19-25-tab-stays-in-region.md`](S19-25-tab-stays-in-region.md) · **Branch:** `s19-25-tab-stays-in-region` · **PR:** #1324
**State:** ready

## Round 0 — implement
Head `a87da9e96`. lint PASS; 71 Swift tests in 9 suites and `go ./core` pass. Report: version bump is 0.95.1 → 0.96.0 (`main` had moved past the plan's 0.93.1; noted in the Landed note); ACs are manual-only (D-11), in the PR body.

## Round 1 — review
Base `3485784b0`, head `a87da9e96`. Gate (beside review): PASS (no perf), xcode-test 92s. Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers: UX and PRF matched the kit page layouts). CON and SEC+PRF: no findings.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-1 | MNT | major | `add-workspace-place` does not teach the keyboard-region and page-title rules | Fix now → F-1 | verified: no `PVPageColumns`/`PVListPage`/`isHeader`/`focusSection` hit in the skill; the rule lives only in `macos-client-patterns.md` under Sidebar sections |
| UX-1 | UX | minor | Sidebar cursor stays on its old row after a click or Back/Forward | Fix now → F-2 | verified: `cursor` is written only in `onChange(of: navFocused)` and `.move`; `open(_:)` and selection changes never touch it, so Return can open a row other than the selected one. Small, agreed (D-2 entry rule), reversible |
| UX-2 | UX | minor | VoiceOver says nothing when the arrows move the sidebar cursor | Fix now → F-3 | verified: container has no value or announcement; `pvAnnounce(changesOf:)` exists. Small, agreed (US-3), reversible; call made in review |
| MNT-2 | MNT | minor | `isCursor`/`action` repeated at the four `PVSidebarNavButton` builders | Fix now → F-4 | same-pass cleanup: this PR adds the fourth line to each copy |
| MNT-3 | MNT | minor | T-1's sidebar-order case repeats `WorkspaceSidebarSectionsTests` and does not test the order the view uses | Fix now → F-5 | verified: duplicate `counts()` helper; the view's `topSections + bottomSections` is private and untested |

Nits (logged): `CON-1 · WorkspaceSidebar.swift:118 · handleKey's modifier skip and missing-cursor mapping are untested (D-11 accepts)` · `MNT-4 · WorkspaceSidebar.swift:448 · keyboardCursor checks navFocused twice` · `MNT-5 · WorkspaceSidebar.swift:420,424 · ids.indices guards cannot fail` · `UX-3 · PromoteView.swift:728 · the "Promote" caps line is not a heading; matches Current state`

### Fix plan 1

**F-1 — Teach the keyboard-region and page-title rules in the add-a-page skill** (from MNT-1)
Files: `.agents/skills/add-workspace-place/SKILL.md` (Checklist and §5 "View + model").
Do: add one Checklist line and one §5 bullet: lay the page out with `PVPageColumns`, `PVListPage` or `ConclusionPinnedSideColumn` so its parts are focus sections (no section between `pvRemembersScroll` and its scroll view), and give the page title `.accessibilityAddTraits(.isHeader)`. Link the **Keyboard regions (S19-25)** paragraph in `docs/macos-client-patterns.md`.
Check: `rg -n "isHeader|PVPageColumns" .agents/skills/add-workspace-place/SKILL.md` prints the new lines; scripts/lint.sh PASS (guidance-names).

**F-2 — The sidebar cursor follows the selection when it changes from outside the keys** (from UX-1)
Files: `macos/App/Features/Workspace/WorkspaceSidebar.swift`.
Do: in `navContainer`, add `.onChange(of: navigation.selectedSection)` that, while `navFocused`, sets `cursor = PVSidebarNav.entryRow(rowIDs: rowIDs, selection: newValue.rawValue)`. Reuse `entryRow`; no new state.
Check: build passes; scripts/lint.sh PASS. Behavior is a manual check (D-11): add it to the PR body's Manual check ("Tab into the sidebar, press ↓, click another row: the ring moves to the clicked row").

**F-3 — VoiceOver speaks the row the arrows move to** (from UX-2)
Files: `macos/App/Features/Workspace/WorkspaceSidebar.swift`; `PVSidebarNav.swift` only if a label lookup helper is needed.
Do: on `navContainer`, add `.pvAnnounce(changesOf: cursor) { old, new in … }` (`PVAnnounce.swift:117`) that speaks the label of the row `new` names, only when `old` is non-nil (a move, not the entry, which VoiceOver already reads from focus). Look the label up from the drawn sections' items (parent and child rows), by id; if a helper is needed, add a static beside `PVSidebarNav.rowIDs` that returns the item for an id. No new strings: the row's own label.
Check: build passes; scripts/lint.sh PASS. Manual check line: with VoiceOver and keyboard navigation on, Tab into the sidebar, press ↓: VoiceOver speaks the next row's name.

**F-4 — One row builder in `PVSidebarNav`** (from MNT-2)
Files: `macos/App/DesignSystem/Components/SidebarNav/PVSidebarNav.swift`.
Do: add a private helper that builds a `PVSidebarNavButton` for one item, deriving `isSelected`, `isCursor` (`keyboardCursor == item.id`) and `action` (`onSelect(item.id)`) from the item's id, taking what differs (collapsed, child) as parameters. The four call sites in `expandedItem` and `collapsedItem` call it. No behavior change.
Check: `grep -n "isCursor: keyboardCursor ==" macos/App/DesignSystem/Components/SidebarNav/PVSidebarNav.swift` prints one line; PVSidebarNavTests pass; scripts/lint.sh PASS.

**F-5 — Test the order the sidebar's arrows follow, once** (from MNT-3)
Files: `macos/App/Features/Workspace/WorkspaceSidebar.swift`, the type that holds `WorkspaceSidebarSections`, `macos/ProvenenciaTests/PVSidebarNavTests.swift`, `macos/ProvenenciaTests/WorkspaceSidebarSectionsTests.swift`.
Failing test first: in `WorkspaceSidebarSectionsTests`, a test that the drawn order (top groups, then bottom) flattened through `PVSidebarNav.rowIDs` is the eight ids `sources … properties`.
Do: add a static on `WorkspaceSidebarSections` that orders sections as drawn (top placements, then bottom); `WorkspaceSidebar.rowIDs` uses it. In `PVSidebarNavTests`, drop the `WorkspaceSidebarSections` half of `rowIDsFollowTheDrawnOrder` and its `counts()` helper; keep the hand-built parent/children case.
Check: `grep -n "WorkspaceSidebarSections\|counts()" macos/ProvenenciaTests/PVSidebarNavTests.swift` prints nothing; `scripts/test.sh swift` over PVSidebarNavTests and WorkspaceSidebarSectionsTests pass; scripts/lint.sh PASS.

## Round 1 — fix
Head `9399dd237`. lint PASS; PVSidebarNavTests and WorkspaceSidebarSectionsTests pass (F-5's test red first). F-1 to F-5 done. F-2, F-3 and F-5 share one commit (same two files). F-3 added `PVSidebarNav.item(forRow:in:)`; F-5 added `WorkspaceSidebarSections.drawn(_:)`.

## Round 2 — review
Gate: none beside it (step 8 runs the full gate). Reviewers: MNT (MNT-1 was a major). Read by the orchestrator: UX-1, UX-2, MNT-2 Resolved (cursor `onChange(of: selectedSection)` reuses `entryRow`; `pvAnnounce(changesOf: cursor)` speaks on moves only; one `row(...)` builder, `isCursor: keyboardCursor ==` once).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-1 | MNT | major | (round 1) add-a-page skill | Resolved | Checklist line and **Keyboard regions and title** paragraph, linked to `macos-client-patterns.md` (2dc1c01cf) |
| MNT-3 | MNT | minor | (round 1) placement split still in two places: `WorkspaceSidebar.topSections`/`bottomSections` draw from their own filters, so the tested order is not the drawn order | Not resolved → F-6 | verified: `WorkspaceSidebar.swift:51-52` vs `WorkspaceSidebarSections.swift:54`; small, agreed, reversible |

No new round-2 findings.

### Fix plan 2

**F-6 — The sidebar draws and walks one placement split** (from MNT-3)
Files: `macos/App/Features/Workspace/WorkspaceSidebarSections.swift`, `macos/App/Features/Workspace/WorkspaceSidebar.swift`.
Do: in `WorkspaceSidebarSections`, add `top(_:)` and `bottom(_:)` statics (the two placement filters) and make `drawn(_:)` return `top + bottom`. In `WorkspaceSidebar`, `topSections` and `bottomSections` call them, and `rowIDs` is `PVSidebarNav.rowIDs(drawnItems)`, so the `drawn(sections).map(\.items)` is built once. No behavior change.
Check: `grep -n "placement ==" macos/App/Features/Workspace/WorkspaceSidebar.swift` prints nothing; WorkspaceSidebarSectionsTests and PVSidebarNavTests pass; scripts/lint.sh PASS.

## Round 2 — fix
Head `c38b8903b`. lint PASS; WorkspaceSidebarSectionsTests and PVSidebarNavTests pass. F-6 done; MNT-3 Resolved (orchestrator read: `top(_:)`/`bottom(_:)` on `WorkspaceSidebarSections`, no `placement ==` left in the view).

## Result
`origin/main` had not moved. Full gate PASS at `c38b8903b` (swift-build, swift-perf, xcode-test 87s; go-perf skipped, no Go change). Open: none · follow-ups: none · to user: — · calls made in review: UX-2's announcement on arrow moves only.

## Round 0 — implement
Head `a87da9e96`. lint PASS; 71 Swift tests in 9 suites and `go ./core` pass. Report: version bump is 0.95.1 → 0.96.0 (`main` had moved past the plan's 0.93.1; noted in the Landed note); ACs are manual-only (D-11), in the PR body.

## Round 1 — review
Base `3485784b0`, head `a87da9e96`. Gate (beside review): PASS (no perf), xcode-test 92s. Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers: UX and PRF matched the kit page layouts). CON and SEC+PRF: no findings.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-1 | MNT | major | `add-workspace-place` does not teach the keyboard-region and page-title rules | Fix now → F-1 | verified: no `PVPageColumns`/`PVListPage`/`isHeader`/`focusSection` hit in the skill; the rule lives only in `macos-client-patterns.md` under Sidebar sections |
| UX-1 | UX | minor | Sidebar cursor stays on its old row after a click or Back/Forward | Fix now → F-2 | verified: `cursor` is written only in `onChange(of: navFocused)` and `.move`; `open(_:)` and selection changes never touch it, so Return can open a row other than the selected one. Small, agreed (D-2 entry rule), reversible |
| UX-2 | UX | minor | VoiceOver says nothing when the arrows move the sidebar cursor | Fix now → F-3 | verified: container has no value or announcement; `pvAnnounce(changesOf:)` exists. Small, agreed (US-3), reversible; call made in review |
| MNT-2 | MNT | minor | `isCursor`/`action` repeated at the four `PVSidebarNavButton` builders | Fix now → F-4 | same-pass cleanup: this PR adds the fourth line to each copy |
| MNT-3 | MNT | minor | T-1's sidebar-order case repeats `WorkspaceSidebarSectionsTests` and does not test the order the view uses | Fix now → F-5 | verified: duplicate `counts()` helper; the view's `topSections + bottomSections` is private and untested |

Nits (logged): `CON-1 · WorkspaceSidebar.swift:118 · handleKey's modifier skip and missing-cursor mapping are untested (D-11 accepts)` · `MNT-4 · WorkspaceSidebar.swift:448 · keyboardCursor checks navFocused twice` · `MNT-5 · WorkspaceSidebar.swift:420,424 · ids.indices guards cannot fail` · `UX-3 · PromoteView.swift:728 · the "Promote" caps line is not a heading; matches Current state`

### Fix plan 1

**F-1 — Teach the keyboard-region and page-title rules in the add-a-page skill** (from MNT-1)
Files: `.agents/skills/add-workspace-place/SKILL.md` (Checklist and §5 "View + model").
Do: add one Checklist line and one §5 bullet: lay the page out with `PVPageColumns`, `PVListPage` or `ConclusionPinnedSideColumn` so its parts are focus sections (no section between `pvRemembersScroll` and its scroll view), and give the page title `.accessibilityAddTraits(.isHeader)`. Link the **Keyboard regions (S19-25)** paragraph in `docs/macos-client-patterns.md`.
Check: `rg -n "isHeader|PVPageColumns" .agents/skills/add-workspace-place/SKILL.md` prints the new lines; scripts/lint.sh PASS (guidance-names).

**F-2 — The sidebar cursor follows the selection when it changes from outside the keys** (from UX-1)
Files: `macos/App/Features/Workspace/WorkspaceSidebar.swift`.
Do: in `navContainer`, add `.onChange(of: navigation.selectedSection)` that, while `navFocused`, sets `cursor = PVSidebarNav.entryRow(rowIDs: rowIDs, selection: newValue.rawValue)`. Reuse `entryRow`; no new state.
Check: build passes; scripts/lint.sh PASS. Behavior is a manual check (D-11): add it to the PR body's Manual check ("Tab into the sidebar, press ↓, click another row: the ring moves to the clicked row").

**F-3 — VoiceOver speaks the row the arrows move to** (from UX-2)
Files: `macos/App/Features/Workspace/WorkspaceSidebar.swift`; `PVSidebarNav.swift` only if a label lookup helper is needed.
Do: on `navContainer`, add `.pvAnnounce(changesOf: cursor) { old, new in … }` (`PVAnnounce.swift:117`) that speaks the label of the row `new` names, only when `old` is non-nil (a move, not the entry, which VoiceOver already reads from focus). Look the label up from the drawn sections' items (parent and child rows), by id; if a helper is needed, add a static beside `PVSidebarNav.rowIDs` that returns the item for an id. No new strings: the row's own label.
Check: build passes; scripts/lint.sh PASS. Manual check line: with VoiceOver and keyboard navigation on, Tab into the sidebar, press ↓: VoiceOver speaks the next row's name.

**F-4 — One row builder in `PVSidebarNav`** (from MNT-2)
Files: `macos/App/DesignSystem/Components/SidebarNav/PVSidebarNav.swift`.
Do: add a private helper that builds a `PVSidebarNavButton` for one item, deriving `isSelected`, `isCursor` (`keyboardCursor == item.id`) and `action` (`onSelect(item.id)`) from the item's id, taking what differs (collapsed, child) as parameters. The four call sites in `expandedItem` and `collapsedItem` call it. No behavior change.
Check: `grep -n "isCursor: keyboardCursor ==" macos/App/DesignSystem/Components/SidebarNav/PVSidebarNav.swift` prints one line; PVSidebarNavTests pass; scripts/lint.sh PASS.

**F-5 — Test the order the sidebar's arrows follow, once** (from MNT-3)
Files: `macos/App/Features/Workspace/WorkspaceSidebar.swift`, the type that holds `WorkspaceSidebarSections`, `macos/ProvenenciaTests/PVSidebarNavTests.swift`, `macos/ProvenenciaTests/WorkspaceSidebarSectionsTests.swift`.
Failing test first: in `WorkspaceSidebarSectionsTests`, a test that the drawn order (top groups, then bottom) flattened through `PVSidebarNav.rowIDs` is the eight ids `sources … properties`.
Do: add a static on `WorkspaceSidebarSections` that orders sections as drawn (top placements, then bottom); `WorkspaceSidebar.rowIDs` uses it. In `PVSidebarNavTests`, drop the `WorkspaceSidebarSections` half of `rowIDsFollowTheDrawnOrder` and its `counts()` helper; keep the hand-built parent/children case.
Check: `grep -n "WorkspaceSidebarSections\|counts()" macos/ProvenenciaTests/PVSidebarNavTests.swift` prints nothing; `scripts/test.sh swift` over PVSidebarNavTests and WorkspaceSidebarSectionsTests pass; scripts/lint.sh PASS.

## Round 1 — fix
Head `9399dd237`. lint PASS; PVSidebarNavTests and WorkspaceSidebarSectionsTests pass (F-5's test red first). F-1 to F-5 done. F-2, F-3 and F-5 share one commit (same two files). F-3 added `PVSidebarNav.item(forRow:in:)`; F-5 added `WorkspaceSidebarSections.drawn(_:)`.

## Round 2 — review
Gate: none beside it (step 8 runs the full gate). Reviewers: MNT (MNT-1 was a major). Read by the orchestrator: UX-1, UX-2, MNT-2 Resolved (cursor `onChange(of: selectedSection)` reuses `entryRow`; `pvAnnounce(changesOf: cursor)` speaks on moves only; one `row(...)` builder, `isCursor: keyboardCursor ==` once).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-1 | MNT | major | (round 1) add-a-page skill | Resolved | Checklist line and **Keyboard regions and title** paragraph, linked to `macos-client-patterns.md` (2dc1c01cf) |
| MNT-3 | MNT | minor | (round 1) placement split still in two places: `WorkspaceSidebar.topSections`/`bottomSections` draw from their own filters, so the tested order is not the drawn order | Not resolved → F-6 | verified: `WorkspaceSidebar.swift:51-52` vs `WorkspaceSidebarSections.swift:54`; small, agreed, reversible |

No new round-2 findings.

### Fix plan 2

**F-6 — The sidebar draws and walks one placement split** (from MNT-3)
Files: `macos/App/Features/Workspace/WorkspaceSidebarSections.swift`, `macos/App/Features/Workspace/WorkspaceSidebar.swift`.
Do: in `WorkspaceSidebarSections`, add `top(_:)` and `bottom(_:)` statics (the two placement filters) and make `drawn(_:)` return `top + bottom`. In `WorkspaceSidebar`, `topSections` and `bottomSections` call them, and `rowIDs` is `PVSidebarNav.rowIDs(drawnItems)`, so the `drawn(sections).map(\.items)` is built once. No behavior change.
Check: `grep -n "placement ==" macos/App/Features/Workspace/WorkspaceSidebar.swift` prints nothing; WorkspaceSidebarSectionsTests and PVSidebarNavTests pass; scripts/lint.sh PASS.

## Round 2 — fix
Head `c38b8903b`. lint PASS; WorkspaceSidebarSectionsTests and PVSidebarNavTests pass. F-6 done; MNT-3 Resolved (orchestrator read: `top(_:)`/`bottom(_:)` on `WorkspaceSidebarSections`, no `placement ==` left in the view).

## Result
`origin/main` had not moved. Full gate PASS at `c38b8903b` (swift-build, swift-perf, xcode-test 87s; go-perf skipped, no Go change). Open: none · follow-ups: none · to user: — · calls made in review: UX-2's announcement on arrow moves only.

## Cost
Plan: 4,384 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | default | 136k |
| 1 | SEC+PRF | opus | 50k |
| 1 | UX | opus | 66k |
| 1 | MNT | opus | 81k |
| 1 | CON | opus | 75k |
| 1 | implementer (fix 1) | default | 85k |
| 2 | MNT | opus | 39k |
| 2 | implementer (fix 2) | default | 69k |
| | **Total** | | **601k** |

## Cost
Plan: 4,384 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
