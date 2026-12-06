# Review — S18-35 The highlighted option is spoken in Find and combo boxes

**Verdict:** pending round 2
**Rounds:** 1 of 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user

- M-1: the format completion list moves onto the kit speech, and its own opening sentence goes. **Answered (user, 2026-12-06): the kit copy** ("5 results, <row>, 1 of 5"); "<name> inserted" stays, posted by the kit.

## Writer's own calls

- Speech priority `.medium` for every post (D-3).
- The spoken empty line is the line drawn, including Promote's hint and failure lines and the omnibar's "No matches for “…”" (not its hint) (D-6, D-8).
- A failed omnibar search adds nothing to its callout's speech (D-6).
- The count is spoken again after every completed search, even with the same rows (D-4).
- The remote landing, the coalescing and the posts themselves are checked by hand, not by a hosted test (D-11).
- The tests' `option` helpers go without a shared fixture: tests call the option's init.

## Round 1

### M-1 · blocker · The text area's completion list keeps a second speech mechanism
`PVTextAreaCompletion.announce` is a call-site opt-in holding the same rules D-4 states; the plan kept it, against the Batch 10 working rule.
**Answer:** Fixed, after the user's copy answer — D-10, STEP-4, US-4; `Announcement`, `announce`, `speak` and the three format keys in Deletes; the Out row and the idea note are gone.

### M-2 · major · `pvPopupList` takes the row count twice
**Answer:** Fixed — D-2: `optionCount:` goes; the count is `speech.rowIDs.count`.

### M-3 · major · `emptySpoken` gives the drawn and spoken empty line two sources
**Answer:** Fixed — D-8: `emptyText` replaces the `Empty` view; Promote's only view caller draws plain text.

### M-4 · major · A third announce modifier outside the announce file
**Answer:** Fixed — D-3: `pvAnnounce(changesOf:priority:utterance:)` in `PVAnnounce.swift`, keeping the shared guard.

### M-5 · major · `utterance` decides rows versus empty separately from `PVPopupListLineKind`
**Answer:** Fixed — D-4 switches on `PVPopupListLineKind.of`.

### M-6 · minor · The option fixture only renames arguments
**Answer:** Fixed — the helpers go and tests call the init (STEP-6); the map's scope sentence is updated in STEP-7.

### M-7 · minor · T-2 repeats the plural check
**Answer:** Fixed — the count test is dropped; `L10nPluralTests` covers the key.

### M-8 · minor · Promote and the omnibar speak the same hit differently
**Answer:** Fixed — D-7: `PVComboBoxOption.spokenLabel`; Promote and the format list set it; AC-2.6.

### M-9 · minor · Facts written twice
**Answer:** Fixed — D-9's old fixture restatement and the speaker's duplicated reasons are gone.

### X-1 · blocker · A remote box would speak twice or a stale row
The options change and the landing (`onChange`) are one update apart.
**Answer:** Fixed — D-3: the announce coalesces to one post per main-queue turn from the last spoken value; a stop condition for manual step 4.

### X-2 · major · When the list counts as open
**Answer:** Fixed — D-2: the announced value is `isPresented && isMeasured ? speech : nil`; D-3: no initial post.

### X-3 · major · The `search.line` to `emptyLine` mapping
**Answer:** Fixed — D-6 spells it: `.noMatches` with `trimmedQuery`, else nil.

### X-4 · major · `Row.index` base and highlight-to-nil
**Answer:** Fixed — D-5 (0-based, +1 in `utterance`), D-4 and T-1 (to nil says nothing).

### X-5 · major · The suppression read
**Answer:** Fixed — the guard lives in the shared announce file with the other two (M-4).

### X-6 · major · Promote's hint line
**Answer:** Fixed — AC-2.5 says the hint is spoken.

### X-7 · minor · Step gaps
**Answer:** Fixed — paths in full in STEP-7 and §6 Strings; the plural entry shape; the four inits (STEP-3); the `WorkspaceSession` environment as a stop condition, with its evidence in §4.

### X-8 · nit · Current state verified
Logged.

## Cost

Plan: 4,159 words at round 1, 4,774 after the answers (the text area joins: US-4, D-10, STEP-4).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | — |
| 1 | executability | sonnet | 112k |
