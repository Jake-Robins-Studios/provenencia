# Review — S18-35 The highlighted option is spoken in Find and combo boxes

**Verdict:** Fits with changes — Ready with changes
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user

- M-1: the format completion list moves onto the kit speech, and its own opening sentence goes. **Answered (user, 2026-12-06): the kit copy** ("5 results, <row>, 1 of 5"); "<name> inserted" stays, posted by the kit.

## Writer's own calls

- Speech priority `.medium` for every post (D-3).
- The spoken empty line is the line drawn, including Promote's hint and failure lines and the omnibar's "No matches for “…”" (not its hint) (D-6, D-8).
- A failed omnibar search adds nothing to its callout's speech (D-6).
- The count is spoken again after every completed search, even with the same rows (D-4).
- The remote landing, the coalescing and the posts themselves are checked by hand, not by a hosted test (D-11).
- The tests' `option` helpers go without a shared fixture: tests call the option's init.
- `PVComboBoxOption.init` takes `spokenLabel: String? = nil` last; the row shell, not the row views, labels a row (D-7).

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
**Answer:** Fixed — the helpers go and tests call the init (STEP-6); the map's scope sentence is updated.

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

## Round 2

Both reviewers found the round-1 answers hold (M-2, M-3, M-4, M-5, M-1, X-1 to X-7 checked against the code).

### M-10 · blocker · `spokenLabel` adds a second home for a row's spoken label
`CatalogSearchHitRow` and `SourceTypeFormatCompletionRow` label themselves, so the announcement and the VoiceOver cursor would read two sources.
**Answer:** Fixed — D-7: `PVPopupListRow` takes a required `spokenLabel` and labels the row; both feature rows lose their labels (Deletes); the omnibar passes the hit's label.

### M-11 · blocker · The text area keeps a direct post for "inserted"
**Answer:** Fixed — D-10: the session holds `insertedLine` and `insertCount`; `PVTextArea` applies `pvAnnounce(_:trigger:)`; no post is left in the session; T-3 asserts both.

### Seen, not raised (maintainability)
- `emptyText` (combo box) beside `emptyLabel` (text area) for the same closure shape: Logged — renaming the text area's is outside this PR's behaviour.
- `PVComboBox`'s type doc comment on `empty`: Fixed — STEP-3.
- `PVPopupListCard(rowIDs:activeID:)` could derive from the speech: Logged — the card's ids also drive scroll reset; left as is.
- The `optionPosition` comment's other callers: Logged (nit).
- AC-2.1's preview pool has four options: Fixed — AC-2.1.
- Word growth: trimmed from 4,953 to 4,585 (Cost).

### X-9 · major · The map sentence STEP-7 rewrites
**Answer:** Fixed — the scope entry was updated at planning (with the text area's scope change), and STEP-7 no longer edits it.

### X-10 · major · `attached(_:announced:)`
**Answer:** Fixed — Deletes: the parameter and the tuple's fifth member go; destructures become four members.

### X-11 · minor · The option init
**Answer:** Fixed — D-7 gives it.

### X-12 · minor · STEP-2's combo box placeholder
**Answer:** Fixed — STEP-2: all three callers pass a placeholder of their row ids.

### X-13 · minor · Hint, loading, failure
**Answer:** Fixed — a T-1 case and AC-2.5's wording.

## Cost

Plan: 4,159 words at round 1, 4,953 after round 2's answers, trimmed to 4,585 at the verdict (+10%; the growth is the text area the user brought in: US-4, D-10, STEP-4).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | — |
| 1 | executability | sonnet | 112k |
| 2 | maintainability | opus | 154k |
| 2 | executability | sonnet | 121k |
