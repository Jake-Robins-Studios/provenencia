# Ship log — S16-84 A kit link takes the field focus handle

**Plan:** [`S16-84-ink-link-focus.md`](S16-84-ink-link-focus.md) · **Branch:** `s16-84-ink-link-focus` · **PR:** #1053
**State:** ready

## Round 0 — implement
Head `df7424fbf`. Gate PASS (orchestrator run, xcode-test 71s). Report: `PVFieldFocus.apply` made `fileprivate` in STEP-3 not STEP-1 so each commit builds; STEP-4 split into two docs commits; PR body lacks attribution line. Implementer's first gate run hung in `SourcesOutlineHostedTests.everyRowTakesItsOwnHeightAsSourcesOpenAndClose` (code untouched by this PR); its rerun and the orchestrator's run passed. Possible flake, to user.

## Round 1 — review
Reviewers: CON, MNT, UX. Skipped: SEC+PRF (no security or performance path, no added SQL or URL code).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-1, CON-1 | MNT, CON | major | README Field focus row, `PVFieldFocus` doc and completed.md say every kit field takes its handle through `pvFieldFocus`; `PVTextArea`, `PVSelect`, `PVComboBox` use `PVFieldFocusModifier` directly | Fix now → F-1 | verified: `rg PVFieldFocusModifier macos/App` hits PVSelect.swift:165, PVTextArea.swift:163, PVComboBox.swift:373; doc comment at PVFieldFocus.swift:3-5 |
| MNT-2, CON-3 | MNT, CON | minor | Skill's "claims Tab" list adds `PVInkLink`; README Input row and `PVFieldTabClaim` doc do not | Fix now → F-2 | same-pass doc drift in files this PR changes |
| MNT-3 | MNT | minor | `docs/ideas/kit-layering.md:47` says `pvFieldFocus` adds no `.focusable()`; it does by default | Fix now → F-3 | verified: line 47 reads "(the modifier adds no `.focusable()`)"; default `alwaysFocusable: true`. Small, agreed, reversible |
| MNT (outside lens) / CON-2 | MNT→UX, CON | nit | Disabled Unpromote now returns `.handled` on Return | Rejected | D-6 prescribes the guard in `returnAction`; nothing above takes Return on the Person page (CON-2); no visible change |
| UX | UX | — | No findings | — | — |

Nits (logged): `MNT-4 · completed.md · "PVFieldFocus.apply is private": it is fileprivate` (folded into F-1) · `MNT-5 · PVFieldFocus.swift:1-5 · rewrap doc paragraph` (folded into F-1) · `CON-2 · PersonSourcesSection.swift:497 · disabled Unpromote Return .handled` (see Rejected row)

### Fix plan 1
**F-1 — Name the split between `pvFieldFocus` and `PVFieldFocusModifier`** (from MNT-1, CON-1, MNT-4, MNT-5)
Files: `macos/App/DesignSystem/README.md` (Field focus row), `macos/App/DesignSystem/Components/Input/PVFieldFocus.swift` (`PVFieldFocus` and `PVFieldFocusModifier` doc comments), `docs/deployment-plan/spike-16/completed.md` (S16-84 paragraph). Skill: `add-ui-component`.
Failing test first: none (guidance only).
Do: Say controls with no key handler of their own take the handle through `pvFieldFocus(_:returnAction:alwaysFocusable:)` (`PVButton`, `PVSegmentedControl`, `PVCheckbox`, `PVInkLink`), `PVInput` through `pvFieldFocus(_:own:)`, and `PVTextArea`, `PVSelect`, `PVComboBox`, which claim Tab in their own key handlers, apply `PVFieldFocusModifier` directly. Add a one-line doc on `PVFieldFocusModifier` saying it is for those fields. completed.md: "the way a kit control with no key handler of its own takes it"; "private" → "fileprivate". Rewrap the `PVFieldFocus` doc paragraph (no stranded "A handle").
Check: `rg -n 'one way a kit control|takes it through .pvFieldFocus.' macos/App docs/deployment-plan/spike-16/completed.md` shows no claim that all fields use it; scripts/check-pr.sh PASS.

**F-2 — One list of Tab-claiming fields** (from MNT-2, CON-3)
Files: `macos/App/DesignSystem/README.md:159` (Input row), `PVFieldFocus.swift` (`PVFieldTabClaim` doc).
Do: Add `PVInkLink` and `PVCheckbox` to the README Input row's list and the `PVFieldTabClaim` doc list, matching `.agents/skills/add-ui-component/SKILL.md:74` (add `PVCheckbox` there too if missing, so all three agree).
Check: `rg -n 'claims Tab|no key handler of their own' .agents macos/App/DesignSystem` — every list names the same controls; scripts/check-pr.sh PASS.

**F-3 — Correct the next-adds idea entry** (from MNT-3)
Files: `docs/ideas/kit-layering.md:47`.
Do: Make the call `.pvFieldFocus(PVFieldFocus(binding, equals: …), returnAction:, alwaysFocusable: false)` and drop "(the modifier adds no `.focusable()`)".
Check: scripts/check-pr.sh PASS.

## Round 1 — fix
Head `af7289348`. Implementer gate PASS. F-1 + F-2 in one commit (same lines), F-3 its own commit. F-2 (MNT-2/CON-3) **Resolved**: README Input row, skill line and `PVFieldTabClaim` doc now list the same seven controls (orchestrator read). F-3 (MNT-3) **Resolved**: idea entry now passes `alwaysFocusable: false`, parenthetical dropped (orchestrator read). F-1 goes to MNT round 2.

## Round 2 — review
Reviewers: MNT (the only lens with a Fix-now major). Scope `df7424fbf...af7289348`. MNT-1 **Resolved** (each field's modifier confirmed in code; `PVFieldFocusModifier` doc added). No new findings. Orchestrator gate PASS at `af7289348`. `origin/main` unmoved since branch cut (`d49f96ce2`); no merge needed.

## Result
Gate PASS · CI see PR · open: none · follow-ups: none · to user: possible flake `SourcesOutlineHostedTests.everyRowTakesItsOwnHeightAsSourcesOpenAndClose` (hung once in round 0) — user: delete it (User round 1).

## User round 1 — quick fix
Batch: USR-1 (user, 2026-11-30). Path chosen by the user: quick fix, on this PR.

| ID | Note | Decision |
| --- | --- | --- |
| USR-1 | Delete the flaky `everyRowTakesItsOwnHeightAsSourcesOpenAndClose` test | Fixed in `4cf055c42` (test and doc comment removed; helpers kept, other tests use them) |

Gate PASS at `4cf055c42`.

## Cost
Plan: 3,477 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 142k |
| 1 | CON | opus | 64k |
| 1 | MNT | opus | 62k |
| 1 | UX | opus | 50k |
| 1 | implementer (fix) | sonnet | 77k |
| 2 | MNT | opus | 36k |
| U1 | orchestrator (quick fix) | — | — |
| | **Total** | | **431k** |
