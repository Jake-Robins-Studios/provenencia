# Ship log — S15-75 The shared date form's copy moves to `L10n.Dates`

**Plan:** [`S15-75-date-form-strings.md`](S15-75-date-form-strings.md) · **Branch:** `s15-75-date-form-strings` · **PR:** #1055
**State:** ready

## Round 0 — implement
Head `3dc2ec507`. Gate PASS (orchestrator run against `e5732e5ce`). Report deviations: one `Calendar(identifier: .gregorian)` left in `DateValueTranscriptionMatch.validated(year:month:day:)` (date validation, not a month-name lookup; noted in the Landed note), so STEP-4's grep is not literally clean; `main` moved `d49f96c` → `e5732e5ce` with no Current-state file changed; STEP-2 script run against `d49f96c` as written.

## Round 1 — review
Reviewers: CON, MNT, UX. Skipped: SEC+PRF (no security or performance path, no added SQL or URL code; the diff is copy keys and month-name lookup, nothing reads stored sizes or weights).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| — | — | — | No findings from any reviewer | — | CON and UX each re-ran STEP-2 against `e5732e5ce`: `ok 51 12` |

Nits (logged): `MNT-1 · macos/App/Platform/DateValueDisplay.swift:7 · MonthNameWidth.standalone is a grammatical form, not a width; MonthNameStyle would leave room for shortStandalone`

No fix plan; no round 2.

## Result
Gate PASS at `3dc2ec507` · `main` unchanged since `e5732e5ce` · CI green (test, localizable) · open: none · follow-ups: none · to user: —

## Cost
Plan: 3,897 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 102k |
| 1 | CON | opus | 66k |
| 1 | MNT | opus | 52k |
| 1 | UX | opus | 56k |
| | **Total** | | **276k** |
