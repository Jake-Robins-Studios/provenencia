# S18-13 — review log

Plan: [`S18-13-open-failure-stays-on-choose-file.md`](S18-13-open-failure-stays-on-choose-file.md). Brief: [S18-D1](../design/archive/S18-D1-onboarding-open-failure.md). Lint clean before each round (one warning: the real "Choose…" label).

## Round 1 (2026-12-03)

Maintainability: **Fits with changes**. Executability: **Not ready**.

| ID | Sev | Finding | Answer |
| --- | --- | --- | --- |
| M-1 | blocker | Two read triggers (`choose` and the picker's `onChange`); a retry-only revision unlike every other `failureRevision` | **Fixed** — D-4: the Select calls `select(_:)`, `onChange` goes; the revision rises on every failure. Reach, Risks, Stop updated |
| M-2 | blocker | A late read can name an unselected folder | **Fixed** — D-5 guard in `loadProjectInfo`; AC-2.4, T-8 with `script.hold` |
| M-3 | major | `project`, `openFailure`, `isRetryingOpen` admit impossible states | **Fixed** — D-1: one `projectRead` enum; `project` and `openFailure` computed over it, so existing callers (`WorkspaceView`) keep `project`. `isRetryingOpen` stays a button busy flag, as Promote's `isLoading` |
| M-4 | major | Reason from `localizedDescription`, not `L10n.Errors.message(for:)` | **Fixed** — D-8 |
| M-5 | major | `signOut` misses the new state; reset lists duplicated; S18-14 adds a third | **Fixed** — D-10 `resetProjectChoice()`; T-6 covers `signOut` |
| M-6 | minor | D-10 / D-1 / D-5 repeat other sections; D-9 premise | **Fixed** — Decisions rewritten to choice + reason; D-9 reworded |
| M-7 | nit | `IsNotADatabase` exported for one caller | **Fixed** — `isNotADatabase` |
| M-8 | nit | Fallback reason doubles "try again" | **Fixed** — way-forward copy is "Choose another project, or create a new one." (plan § Strings, brief § 2.1) |
| X-1 | blocker | T-2 asserts copy STEP-4 creates | **Fixed** — the six English changes move to STEP-3 |
| X-2 | blocker | Plan not buildable before the board | **Declined** — that is the plan's stated status, `Blocked — on board S18-D1` (plan-pr step 3); it moves to Planned when the user agrees the board |
| X-3 | major | Half state if `removeActiveProject` throws; Documents scan toast | **Fixed** — D-2 order: refresh, preselect, then remove; a scan failure toasts as in `selectMode(.open)` (STEP-3) |
| X-4 | major | `preselect` semantics, stale guard, relaunch exception | **Fixed** — § 6 macOS paragraph; D-5 |
| X-5 | major | Preview named in a check but never built | **Fixed** — STEP-4 adds "Returning, project failed" |
| X-6 | minor | L10n return types and comments | **Fixed** — § 6 Strings |
| X-7 | minor | Unreachable stop condition (String title) | **Fixed** — removed |
| X-8 | minor | Doubled "try again" | **Fixed** — as M-8 |
| X-9 | minor | Fixtures, retry re-entry, signOut clear | **Fixed** — STEP-3 names `makeFolders`/`touchCatalog`; `retryOpen` returns while retrying; D-10 |
| X-10 | minor | D-9 premise | **Fixed** — as M-6 |
| X-11 | minor | Bare doc paths; version number | **Fixed** — STEP-5 full paths, 0.65.2, `project.pbxproj` |
| X-12 | minor | Swift checks cannot run on Linux | **Declined** — the implementer runs on macOS (`scripts/check-pr.sh`); no plan change |

## Round 2 (2026-12-03)

Maintainability: **Fits with changes**; three new blockers. Executability: **Ready with changes**; no blocker. Round 1 answers accepted except M-2 and X-4 (superseded by M2-1).

| ID | Sev | Finding | Answer |
| --- | --- | --- | --- |
| M2-1 | blocker | D-5's path guard is a second stale-answer mechanism beside `LatestCall`, with a hole for a cleared selection | **Fixed** — D-5: every picker read runs through `readCall` (`LatestCall`); `select(nil)`, `selectMode(.create)`, `resetProjectChoice` cancel. T-8 now clears the selection mid-read |
| M2-2 | blocker | `projectRead` not reset on a selection change, so an old failure shows under a new pick | **Fixed** — `loadProjectInfo` sets `.unread` before the run; AC-2.5, T-9 |
| M2-3 | blocker | New `already_open` copy contradicts `use-catalog-session` and `application-stack.md`, which call the code only a bypass bug | **Fixed** — STEP-5 updates both to the code's two meanings (another process: shown and fixable; in process: a bug), matching `mapLockErr`, which already maps any BUSY/LOCKED to it; the L10n comment changes in STEP-3. Reported to the user for veto |
| X2-1 | minor | Cleared selection mid-read | **Fixed** — by M2-1 |
| X2-2 | minor | Failure branch could fall into the missing-folder toast | **Fixed** — STEP-3 ends the branch with `phase = .chooseFile; return` |
| X2-3 | nit | `checkApplicationID` lives in `migrate.go`; stale `already_open` comment | **Fixed** — Current state; STEP-3 |
| X2-4 | nit | How T-8 waits on the hold | **Fixed** — `hold.untilSuspended(1)` |

## Verdict

Two rounds done; no blocker open; no To user item. Maintainability: Fits with changes. Executability: Ready with changes. The plan stays **Blocked — on board S18-D1** until the user agrees the board. Cost: the plan grew from 3,761 to about 4,400 words over the review, inside the budget.

Board agreed 2026-12-03 (user): it matches the brief and the plan's § Strings; the plan moves to **Planned**.
