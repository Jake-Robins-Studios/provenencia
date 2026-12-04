# Review — S17-20 Search ranks without word rarity

**Verdict:** Fits with changes — Ready with changes
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
- None.

## Writer's own calls
- The kind keys order as: kind word, then section, then priority (the map lists them as one group).
- Shortness is measured in letters of the folded field key, not in words (the keys hold no word breaks).
- A ref-path hit ranks as a title match with full cover; a typo-only hit ranks below every hit holding a query word.
- A hit matched in both its title and its ref token now reports `title`, not `ref`.
- Ties sort by the lists' title collation, then ref.
- The column slot (`search-index-followups.md`) stays for the next searchable kind.

## Round 1

### M-1 · blocker · The title tie-break is a second way of ordering titles
`sortHits` keeps a byte compare of titles beside `conclusionsummaries.titleListKey`, "the one owner of title order".
**Answer:** Fixed — D-2 and D-7 tie on `conclusionsummaries.TitleListKey` (exported); Codebase fit row; T-4 asserts collated order.

### M-2 · major · The snippet rule repeats the new Body role as a list of names
**Answer:** Fixed — D-8; `matchSnippetForField` in Deletes.

### M-3 · major · `MatchField` is redefined without a column slot; Next adds understates the split
**Answer:** Declined in part — `docs/ideas/search-index-followups.md` says to pull the column slot in "with the next searchable kind"; this PR adds none and changes no column mapping (D-9). Fixed in part — Next adds cites the idea and names what the split touches.

### M-4 · major · STEP-6 leaves contract text that D-2 makes false
**Answer:** Fixed — STEP-6 lists every passage, including the Example ordering rewritten by D-2.

### M-5 · minor · The ref exact/prefix tier and `betterRefMatch` become dead
**Answer:** Fixed — `docRow.fromRef`; tier, consts and `betterRefMatch` in Deletes.

### M-6 · minor · `roleOf` re-looks up what the fuzzy pass discarded
**Answer:** Fixed — `bestFuzzyFieldScore(spec, …)` returns the `MatchField`; `roleOf` dropped. The fuzzy field name set is kept (no behavior change).

### M-7 · minor · A kept test keeps the deleted knob's name and fails STEP-3's check
**Answer:** Fixed — T-11 renames it to `TestTheSectionSortsItsKindFirst`.

### M-8 · minor · `before` beside the codebase's `Less`
**Answer:** Fixed — `rankKey.less`.

### M-9 · minor · `FuzzyWeights` keeps "weights"
**Answer:** Fixed — `FuzzyShortlist` (Codebase fit, STEP-3 grep, STEP-6 skill line).

### M-10 · nit · The rank-order test sits in `handles_test.go`
**Answer:** Fixed — T-4 in `search_test.go`.

### X-1 · major · STEP-3's grep check can never print nothing
**Answer:** Fixed — pattern anchored (`ContextBoost:|\.ContextBoost`), and T-11 renames the test.

### X-2 · major · A trigram candidate that also holds a substring has no rank
**Answer:** Fixed — D-4: ranked as `matchFields` measures it, no demotion.

### X-3 · major · T-3's fixture is under-specified and collides with the shared fixture
**Answer:** Fixed — own `newHandleFixture`, exact calls, title rule cited from `TestHandleSearchFindsOrganizations`.

### X-4 · major · T-4's "seven equal ranks" cannot give the stated order
**Answer:** Fixed — equal except the raw `kindSpec(kind).Priority`.

### X-5 · major · STEP-2 leaves tests red; commit boundaries unclear
**Answer:** Fixed — STEP-1 to STEP-3 are one commit, made when STEP-3's check passes.

### X-6 · minor · The version bump has no step
**Answer:** Fixed — STEP-6 "Docs and version".

### X-7 · minor · D-6's "title over ref" is not true today
**Answer:** Fixed — D-6 states the change.

### X-8 · minor · Checks underspecified
**Answer:** Fixed — STEP-5 gives the probe and benchmark commands and a `main` worktree. The Xcode gate runs on the Mac, as `check-pr.sh` says.

### X-9 · minor · Docs scope in STEP-6; Go comments naming `scoreFields`
**Answer:** Fixed — STEP-6 lists the passages; STEP-3's grep covers `scoreFields` and asks for comments to be reworded.

## Round 2

### M-11 · blocker · Exporting `TitleListKey` collides with the `export_test.go` helper of the same name
**Answer:** Fixed — STEP-3 deletes the helper (Deletes), edits `export_test.go`, and runs `./core/database/conclusionsummaries/...`.

### M-12 · blocker · STEP-3's `\.Score\b` grep matches `graphalign` fields
**Answer:** Fixed — the score grep is scoped to `core/search api/ffi`.

### M-4 (reopened) · STEP-6 still missed stale passages in `omnibar-search.md`
**Answer:** Fixed — STEP-6 lists the goal lines, the associated-entities lines, the results row and the resolved decisions.

### X-10 · minor · Which title and ref build the tie key
**Answer:** Fixed — `TitleListKey(d.displayTitle, d.displayRef)`; T-4 sets `titleKey` itself.

### X-11 · minor · What a ref-path hit reports
**Answer:** Fixed — D-4: reason `ref`, no match line.

### X-12 · minor · `bestFuzzyFieldScore`'s spec at the call site
**Answer:** Fixed — `kindSpec(d.kind)`; a kind with no spec is skipped.

### X-13 · minor · Two stale skill checklist lines
**Answer:** Fixed — STEP-6 lists "ContextSections for ranking boosts"; the Priority row is already listed.

### X-14 · nit · T-7's Source type "Book"
**Answer:** Fixed — named as the Sources' type.

## Refresh — 2026-12-04, after ship round 0 stopped
Ship round 0 stopped on §11: T-1 passed on `main` @ `98d2bc0`. A probe on `main` showed AC-1.1's ten-Source fixture ties within 0.01 (6.84 / 6.83), so its order is a coin flip; thirty Robins Sources put "Quiet title" first by 8.87 / 5.45. Fixed: AC-1.1, T-1 and §4's measurement now use thirty Sources (hits 0–29, "Quiet title" 30; `DefaultHitLimit` 50 holds all 31). Version line moved to 0.71.2 → 0.71.3; planning base noted as refreshed at `98d2bc0` (S18-21Q added only the query cap). No Decision, Scope or other test changed, so no reviewer round was run.

## Cost
Plan: 4,458 words at round 1, 4,986 after round 2, trimmed to 4,900 at the verdict (check-plan-docs info line).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 154k |
| 1 | executability | sonnet | 139k |
| 2 | maintainability | opus | 148k |
| 2 | executability | sonnet | 175k |
