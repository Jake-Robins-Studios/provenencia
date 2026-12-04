# Ship log — S17-19 Event titles: research label first

**Plan:** [`S17-19-event-titles-research-label-first.md`](S17-19-event-titles-research-label-first.md) · **Branch:** `s17-19-event-titles-research-label-first` · **PR:** #1153
**State:** ready

## Round 0 — implement
Head `2f2ff82ee`. Gate PASS (orchestrator run). Report: no deviations. A hand-run `go test` timed out in `promotealign` `TestHouseholdBudgets` under CPU load; it passed inside the gate.

## Round 1 — review
Reviewers: CON, MNT, UX, SEC+PRF. UX and SEC+PRF: no findings.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1 | CON | major | `searchindex.ProjectionVersion` not bumped; catalogs labelled under S17-14 keep the old Event documents | Fix now → F-1 | verified: `searchindex.go:49` still 16; its comment says bump when the document changes; 15 and 16 were content-only bumps; the plan never mentions the index heal |
| CON-2 | CON | major | Plan has no `**Landed:**` note (DoD line) | Fix now → F-2 | verified: plan line 3 is Status only; S17-14/S17-16 carry one |
| MNT-1 | MNT | minor | `eventtitle` package doc says search "later" chooses through `Choose` | Fix now → F-3 | verified: only two `Choose` callers; search reads the plan |
| MNT-2 | MNT | minor | `Plan.Label()` doc says "not blank" but checks "not empty" | Fix now → F-3 | comment-only; file this PR changes |

Nits (logged): `MNT-3 · core/eventtitle/eventtitle.go:90 · doc starts "Label is …"` · `MNT-4/CON-3 · api/proto/engine.proto:1578-1579 · rewrap the EventTitleRule comment` · `MNT-5 · conclusionsummaries/walks_test.go:247 · shared f.event(id) fixture`

### Fix plan 1

**F-1 — Bump the search projection so Open heals old Event documents** (from CON-1)
Files: `core/database/searchindex/searchindex.go`, `core/database/searchindex/searchindex_test.go`.
Failing test first: the `ProjectionVersion != 16` pin at `searchindex_test.go:263` changed to 17 fails before the bump.
Do: `ProjectionVersion = 17`; add the history line `17: a research label titles an Event before its generated title (S17-19).` Update the pin.
Check: the test passes; scripts/check-pr.sh PASS.

**F-2 — Landed note on the plan** (from CON-2)
Files: `docs/deployment-plan/spike-17/prs/S17-19-event-titles-research-label-first.md`.
Do: add a `**Landed:**` line under Status, in the shape of S17-14's, listing the differences from the plan: the 0.71.6 version bump as planned, and the review's `ProjectionVersion` 16→17 bump (not in the plan's Design; added in review so Open reprojects Events labelled before this PR). Tick the DoD box it satisfies.
Check: scripts/check-pr.sh PASS (plan-docs).

**F-3 — `eventtitle` doc comments match the code** (from MNT-1, MNT-2)
Files: `core/eventtitle/eventtitle.go`.
Do: package doc lines 6-7: canonical summaries and Evidence graph cards choose through `Choose`; search reads the summary's plan. `Plan.Label` doc: say it is for a Plan from `Choose` (parts trimmed) and the check is "not empty"; no second trim.
Check: scripts/check-pr.sh PASS.

## Round 1 — fix
Head `ecce50ec5`. Gate PASS (orchestrator run). F-1, F-2, F-3 done. The implementer committed on a detached HEAD and its push did not land; the orchestrator fast-forwarded the branch to `ecce50ec5` and pushed. One implementer gate run failed `promotealign` `TestSameGraphBudgets/persons=4000` (42.5ms vs 39.4ms budget), untouched code; the next run passed. Taken to the user, not re-run.
MNT-1, MNT-2: Resolved (orchestrator read `61de0494b`).

## Round 2 — review
Reviewers: CON (had majors). Scope `2f2ff82ee...ecce50ec5`.

CON-1: Resolved. CON-2: Resolved. No new findings.
Nits (logged): `CON-4 · S17-19 plan:211,213 · DoD boxes for completed.md / map row still unticked`

## Result
Merged `origin/main` (docs only) at `3b16832cb`; gate PASS. Open: none · follow-ups: none · to user: the `promotealign` `TestSameGraphBudgets` timing flake, dropped by the user and noted in `docs/ideas/performance-tests.md`.

## Cost
Plan: 3,501 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 116k |
| 1 | CON | opus | 73k |
| 1 | MNT | opus | 59k |
| 1 | UX | opus | 58k |
| 1 | SEC+PRF | opus | 50k |
| 1 | implementer (fix) | sonnet | 73k |
| 2 | CON | opus | 29k |
| | **Total** | | **468k** |
