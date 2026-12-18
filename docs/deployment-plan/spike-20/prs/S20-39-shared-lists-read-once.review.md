# S20-39 — review log

Plan: [`S20-39-shared-lists-read-once.md`](S20-39-shared-lists-read-once.md). Reviewers: maintainability (fresh, strongest model) and executability (fresh, implementing model), per [`review-plan`](../../../../.agents/skills/review-plan/SKILL.md).

Before review, product calls the user made while planning (2026-12-18): type suggestions leave the shared set; pages built from a list show their Empty state with no button; the graph and Promote show it too; only the graph and Promote gain unavailable actions in Batch 19; S20-39 stays one PR; the report is a toast and there is no Read again, so brief S20-D7 is waived.

## Round 1

Verdicts: maintainability **Fits with changes**; executability **Not ready**.

| ID | Severity | Finding | Answer |
| --- | --- | --- | --- |
| M-1 | blocker | A stored `unloadedSharedLists` set copies what each handle already holds; `setQueryValue` bypasses `ensureQuery` | Fixed: D-3 asks each handle's `read.isFailed`; the set, its parameter and the caches row are gone; D-4 keeps only the toast trigger in `ensureQuery` |
| M-2 | blocker | The Properties page keeps a second answer and a second report (`createLoadError`, the create sheet's callout), and New Property stays available | Fixed: D-9 — New Property unavailable, `createLoadError` and its callout deleted, T-8 rewritten |
| M-3 | major | The graph and Promote each hand-list the lists the content needs | Fixed: D-5 declares `cardLists` and `contentLists` on `EvidenceGraphSnapshotKeys` |
| M-4 | major | `add-workspace-place` and `macos-client-patterns.md` still teach `readNotice` for every failed read | Fixed: STEP-7 updates both |
| M-5 | minor | `errorMessage(_:)` dead; three doc comments untrue | Fixed: Deletes |
| M-6 | minor | `init?(_:)` a second switch; warm through the descriptor | Fixed: D-1, D-2 |
| M-7 | minor | Third copy of "held toast id + `replacing`" (`CatalogCounts`, `WorkspaceView.historyIssueToastID`) | Logged: the kit change and the two other callers are outside this PR's views; Out row homes it as a `quick-pr` after this PR, put to the user in the planning PR |
| M-8 | nit | Facts written twice (§1 What stays vs Out; D-1 vs Codebase fit) | Fixed |
| X-1 | blocker | AC-1.4 / T-2 contradicted D-3 / T-4 (a failure after a success is behind a value) | Fixed: the "fails again later" AC removed; a failure behind a value is AC-1.4, never toasted |
| X-2 | blocker | T-5 expected no toast while D-4 raises one | Fixed: T-5 and T-6 assert only the shared toast; the map's Check says "no toast of the graph's own" |
| X-3 | blocker | The graph's trigger for the Empty state undefined | Fixed: D-5, D-7 (`cardLists` → Empty state; `contentLists` → `canConnect`) |
| X-4 | blocker | The palette lives inside `canvasPane` | Fixed: D-7 — the Empty state replaces `canvasPane`, palette included; AC-2.1 and the manual check say so |
| X-5 | major | Promote's `load()` does not re-run when a list reloads | Fixed: D-8 — `load()` warms and awaits the lists first; `.task` runs it on each open |
| X-6 | major | A reload after a failure showed the Empty state, not loading | Fixed: D-3 uses `read`, which reads loading during a retry; AC-2.7, T-2 |
| X-7 | major | `query` needs a value type per key | Fixed: D-2 warms through the descriptor |
| X-8 | major | `L10n.list` already joins names | Fixed: Strings |
| X-9 | major | Content views hold the model, not the session | Fixed: D-11 |
| X-10 | major | Opening-read tests not named | Fixed: STEP-2's check names `closedSessionStartsNoLoadOrRecount` and `closeWaitsForTheOpeningReads` |
| X-11 | minor | Other cite paths gated only by `canCite`; Add row and Edit not addressed | Fixed: D-7 (`handleConnectPick`; no surface for Place, Add row or Edit) |
| X-12 | minor | `readErrorTitle`'s comment is in `L10n.swift`; Deletes wording ambiguous | Fixed: Deletes |
| X-13 | minor | Key ids and Swift names; `unloadedSharedLists` both property and method | Fixed: Strings table; only the method remains |
| X-14 | minor | T-8 did not cover AC-2.4 | Fixed: T-8 rewritten |
| X-15 | minor | Checks with no command | Fixed: `scripts/test.sh swift-build` |
| X-CS | — | Current state: case names, `completed.md` path, the table name in §10 | Fixed; §10 now uses `WorkspaceView` previews (a renamed table fails the catalog's schema check on open) |

## Round 2

Verdicts: maintainability **Fits with changes**; executability **Ready with changes**. Round 1's answers held, except where their new text raised the findings below.

| ID | Severity | Finding | Answer |
| --- | --- | --- | --- |
| M2-1 | blocker | `read` is not on the erased `AnyQueryHandle`; the session cannot ask it untyped | Fixed: D-3 adds `AnyQueryHandle.isFailed`; Codebase fit row |
| M2-2 | blocker | `evidenceGraphIsRead` (`hasAnswered`) counts a retried failure as read, so the graph draws an empty canvas while D-3 says loading | Fixed: D-3 — the graph's gate asks `hasValue \|\| isFailed` for its shared keys; Current state row; T-11 |
| M2-3 | blocker | D-8 added a third warm-and-await beside `evidenceGraphContent(graphID:)` | Fixed: D-8 reorders `load()` — content first, then the guard, then the proposal |
| X2-1 | major | Awaiting five untyped reads in D-8 and the tests | Fixed: D-8 uses `evidenceGraphContent`; T-3, T-9, T-10 use `WorkspaceSession.settleWrites()` |
| X2-2 | major | AC-2.5 and AC-2.6 had no test or manual line | Fixed: T-9, T-10; a third preview and §10 step 5; `listSourceTypes` wired into `FakeStore.script` (STEP-2) |
| X2-3 | minor | A second card once the first has left | Fixed: D-4 states it; T-3 fails both in one open |
| X2-4 | minor | Where the Empty state sits | Fixed: D-6 |
| X2-5 | minor | Connect's disabled look | Fixed: D-7 |

## Verdict

**Planned.** No blocker open after two rounds. M-7 is logged to an Out row and put to the user in the planning PR. Cost: two rounds, four reviewers; the plan grew from 4,177 to 4,540 words (9%).
