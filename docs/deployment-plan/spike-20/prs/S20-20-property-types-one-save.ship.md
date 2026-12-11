# Ship log — S20-20 A new Property and its types are one save

**Plan:** [`S20-20-property-types-one-save.md`](S20-20-property-types-one-save.md) · **Branch:** `s20-20-property-types-one-save` · **PR:** #1265
**State:** ready

## Round 0 — implement
Head `9f3db1ed7`. Lint PASS. Report deviations: version bump 0.83.0 → 0.83.1 (main had moved past the plan's 0.82.x); Swift STEP-3 and STEP-4 in one commit (signature change would not compile apart); two plan-status wording fixes after a `plan-docs` lint fail.

## Round 1 — review
Gate (beside review, `--no-perf` at `9f3db1ed7`): FAIL swift-warnings → GATE-1. Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers.py). Skipped: none.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| GATE-1 | gate | blocker | `FakeStore.swift:2480` warning: no calls to throwing functions occur within 'try' expression | Fix now → F-1 | gate output |
| MNT-1 | MNT | minor | `submitCreate`'s nested `do` and declare-then-assign tuple outlive the deleted bind loop | Fix now → F-2 | verified: `PropertiesModel.swift:558-576` guards one call; `createSubject` (`EvidenceGraphModel+Sheets.swift:251-273`) is the one-`do` shape |

CON, UX, SEC+PRF: no findings.

Nits (logged): `MNT-2 · api/ffi/handlers/subject_defs_test.go:330-344 · case closures could be type-key lists resolved through subjectTypeIDByKey`

### Fix plan 1
**F-1 — Drop the needless `try` in the fake's assign** (from GATE-1)
Files: `macos/App/Platform/FakeStore.swift`.
Failing check first: `scripts/gate.sh --no-perf` prints
`macos/App/Platform/FakeStore.swift:2480:16: warning: no calls to throwing functions occur within 'try' expression [#UnnecessaryEffectMarker]`
Do: in `assignSubjectTypeProperty`, `return try withState { … }` → `return withState { … }` (the closure throws nothing now that `appendBinding` is non-throwing). Check any sibling written the same way in this PR's diff (e.g. `createProperty`) for the same warning.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/PropertiesModelTests` builds with no warning in `FakeStore.swift`; scripts/lint.sh PASS.

**F-2 — One `do` in `submitCreate`** (from MNT-1)
Files: `macos/App/Features/Properties/PropertiesModel.swift`.
Do: replace the inner `do` and the up-front `created` / `createdEffects` declarations with `let (created, createdEffects) = try await session.saving { … }` inside the one `do`, then `catch is CatalogSavedWithoutRow { return .savedWithoutRow }` (keep its comment), then the existing `catch { createError = …; return .failed }`. Shape: `createSubject` in `EvidenceGraphModel+Sheets.swift:251-273`. No behavior change.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/PropertiesModelTests` passes; scripts/lint.sh PASS.

## Round 1 — fix
Head `8a5214b2a`. Lint PASS. F-1 done (`assignSubjectTypeProperty` returns `withState` without `try`; `createProperty` keeps its `try`, its closure throws). F-2 done (one `do`, `catch is CatalogSavedWithoutRow` before the general catch). Read by the orchestrator: GATE-1 **Resolved** (mechanical), MNT-1 **Resolved**.

## Round 2 — review
None: round 1 had no Fix-now blocker or major from a lens, and GATE-1's fix was mechanical.

## Finish
Merged `origin/main` @ `debe4f6fe` (docs only) → head `bffaab07f`. Full gate PASS (go-perf ran).

## Result
Gate PASS · open: none · follow-ups: none · to user: —

## Cost
Plan: 3,467 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 110k |
| 1 | CON | opus | 53k |
| 1 | MNT | opus | 52k |
| 1 | UX | opus | 47k |
| 1 | SEC+PRF | opus | 49k |
| 1 | implementer (fix) | sonnet | 67k |
| | **Total** | | **378k** |
