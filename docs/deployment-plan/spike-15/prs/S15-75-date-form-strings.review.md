# Review — S15-75 The shared date form's copy moves to `L10n.Dates`

**Verdict:** pending round 2
**Rounds:** 1. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
- M-1: should the Month picker take its names from the calendar in this PR? Recommended a separate PR to keep S15-75 a pure move. **Answered (user, 2026-11-30): do it in S15-75.** The plan's D-5 and STEP-4 carry it; the map row and scope entry say so.

## Writer's own calls
- D-1: Swift names `form*` (not `date*`, not a nested enum), following `L10n.NameValue.form*`.
- D-3: keys `dates.form.<x>`; catalog entries renamed in place by a throwaway script.
- D-5: month labels from `standaloneMonthSymbols` with `locale: .autoupdatingCurrent`, matching `DateRowDisplay`, not `L10n.formattingLocale`.
- D-6: the form's identifier prefix defaults to `"dates.form"`.
- Version: patch 0.60.1, since a non-English Mac now sees localized month names in the picker.

## Round 1

### X-1 · major · STEP-1 check "counts 63" is false before and after the move
`rg -c 'static let form'` counts every `form*` member in `L10n.swift`.
**Answer:** Fixed — STEP-1's check counts inside `enum Dates` and `enum Sources` with `awk` ranges, with the values at the base.

### X-2 · major · STEP-3 `sed -E -i` fails on macOS
**Answer:** Fixed — STEP-3 gives one `perl -pi -e` command naming the five files.

### X-3 · major · STEP-4 gives the map row no link and no status value
**Answer:** Fixed — the map row now links the plan (planning wires it); the Docs step names the cell, the status value, the `completed.md` paragraph and the expected `check-plan-docs.py` output.

### X-4 · minor · STEP-1 blank lines and the enum's end line
**Answer:** Fixed — STEP-1 says one blank line at each seam; §4 says lines 2802–2985.

### X-5 · minor · STEP-2's script is described, not given, and the check ignores order
**Answer:** Fixed — STEP-2 gives the script; its check asserts every other key is unchanged and in order.

### X-6 · minor · Draft status
**Answer:** Fixed on wiring — status goes to Planned after round 2.

### M-1 · blocker · Month names are built two ways
`DateValueSelectOptions.months` reads 12 hand-keyed catalog strings with no locale, beside `DateRowDisplay.civil` and `DateValueTranscriptionMatch`, which read `Calendar` month symbols with a locale.
**Answer:** To user → do it in S15-75 (user, 2026-11-30). Fixed — D-5, STEP-4, US-3, T-3, T-6; 51 strings move and 12 go; version patch.

### M-2 · minor · The form still defaults its identifiers to the Source page
**Answer:** Fixed — D-6; the Out row is gone.

### M-3 · minor · The name form is the precedent
**Answer:** Fixed — §4 Precedent and Builds on cite `L10n.NameValue.form*` and `NameValueEditorForm`'s `"nameValue"` prefix.

### M-4 · minor · The skill does not record where the copy lives
**Answer:** Fixed — STEP-5 adds a sentence to `add-date-value` § Display (macOS).

### M-5 · nit · Two facts written twice
**Answer:** Fixed — §1 "What stays" points at §3 Out; §6 Strings points at D-1, D-3, D-5.

## Cost
Plan: 2,562 words at round 1, 3,671 after round 1's answers (the month change is new scope, not repetition).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 139k |
| 1 | executability | sonnet | 97k |
