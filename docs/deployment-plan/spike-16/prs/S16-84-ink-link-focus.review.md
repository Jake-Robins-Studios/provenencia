# Review — S16-84 A kit link takes the field focus handle

**Verdict:** Fits with changes — Ready with changes
**Rounds:** 1 (no blocker, so no round 2). **Reviewers:** maintainability (opus), executability (sonnet)

## To user

None.

## Writer's own calls

- D-2: a link with a handle does not become `.focusable()`, so citation links stay Tab stops only with Full Keyboard Access, like the rest of the provenance table. The working rule "A kit button takes the field focus handle" is not extended to links.
- D-2: links pass `alwaysFocusable: false`. At the user's request, S15-42 added that parameter before merging, instead of S16-84 adding it.
- Scope widened past the map entry: `PersonSourcesSection` (Source title, graph, Unpromote), `CircularLinkDiagram`'s node and `PVInput` move onto the modifier too, so no hand-built handle wiring is left in the kit or that file. The map's scope entry says so.
- `PVFieldFocus.apply` becomes `fileprivate`, so the compiler keeps the one way.

## Refresh (2026-11-30)

The user reported S15-42 in implementation. Its branch (#1052 @ `08d78cc`) adds `pvFieldFocus(_ focus: PVFieldFocus?, returnAction:) -> AnyView` with `.focusable()` inside and moves `PVButton`, `PVSegmentedControl` and `PVCheckbox` onto it. The plan now depends on S15-42 and is Blocked on #1052: it no longer adds the modifier or touches those three controls (D-4), and no longer edits S15-42's plan. D-2 became the `alwaysFocusable` parameter. M-5's `some View` return was dropped to keep S15-42's `AnyView` signature. Every other answer below stands.

## Refresh (2026-11-30, after #1052 merged)

#1052 merged with `alwaysFocusable: Bool = true` already on `pvFieldFocus` (added at the user's request). Planning base `main` @ `449e91f`. Every Current state row and both AC commands were checked again against it and hold. The plan no longer adds the parameter, so it only lost work: Scope, Codebase fit, STEP-1 and one Risks row got shorter. No Decision changed, so no new review round was run. Status: Planned.

## Round 1

### M-1 · major · `PVInput` keeps a hand-built copy of the new modifier
`PVInput.swift` pairs `PVFieldTabClaim` and `PVFieldFocusModifier` by hand.
**Answer:** Fixed — D-1 and Codebase fit add `pvFieldFocus(_:own:)`; `PVInput` moves in STEP-1; AC-3.2 now expects hits only in `PVFieldFocus.swift`. `PVFieldFocusModifier` keeps its name for `PVTextArea`, `PVSelect`, `PVComboBox` (they claim Tab themselves); renaming it in four files was judged not worth the churn.

### M-2 · major · D-6's "a third way" still stands on the graph and Unpromote buttons
**Answer:** Fixed — D-6 moves both onto `pvFieldFocus(_:returnAction:)` (not `PVButton(focus:)`, which adds `.focusable()`); AC-2.3 and §10 step 4 cover them. The four other feature sites have a home in `docs/ideas/kit-layering.md` ("Feature controls that hand-build the field focus handle").

### M-3 · major · `add-ui-component` and the ReturnActivation docs teach the old wiring
**Answer:** Fixed — §4 names the three docs; STEP-4 rewrites the skill's Return example, the README ReturnActivation row and `pvActivatesOnReturn(when:_:)`'s doc; the DoD sweep checks the old example is gone.

### M-4 · minor · Let the compiler enforce AC-3.1
**Answer:** Fixed — D-1: `PVFieldFocus.apply` becomes `fileprivate`; STEP-1's build check enforces it.

### M-5 · minor · Take `PVFieldFocus?`
**Answer:** Fixed — the modifier takes an optional handle and returns `some View` over `PVFieldFocusControl`; D-7 (diagram node) is one call.

### M-6 · nit · Ordering and DoD typography
**Answer:** Fixed — Decisions renumbered; sweep pattern has no nested backticks.

### X-1 · minor · The `PVInkLink` body shape is left open
**Answer:** Fixed — macOS Link row gives the body.

### X-2 · minor · "Only the `#Preview` takes the no-handle path" is false
**Answer:** Fixed — Edges names `ConclusionPictureViewer.record`; §10 step 6 checks it.

### X-3 · minor · STEP-4 names files without paths
**Answer:** Fixed — full paths for `completed.md` and the map.

### X-4 · minor · The DoD sweep is malformed
**Answer:** Fixed — same as M-6; the S15-42 plan is in the sweep.

### X-5 · minor · Step checks only prove the build
**Answer:** Fixed — §10 says the implementer reports the commands and suites, and the user runs §10 before merge, as for S16-83. No test seam exists for the composition (D-8).

### X-6 · nit · "No new wrap"
**Answer:** Fixed — the Risks row says only a link with a handle now returns an `AnyView`.

## Cost
Plan: 3,245 words at round 1, about 3,800 at the verdict (check-plan-docs info line); the growth is the scope M-1 and M-2 added.

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 122k |
| 1 | executability | sonnet | 109k |
