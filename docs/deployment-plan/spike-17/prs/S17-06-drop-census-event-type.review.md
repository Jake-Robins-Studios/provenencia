# Review — S17-06 Drop the census event type; reword occupation

**Verdict:** Fits with changes — Ready with changes
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
- None.

## Writer's own calls
- The census L10n entry goes; an old catalog's term shows its stored label "Census Enumeration" (D-2).
- Fixtures move to `residence` by a plain replace in the named files (D-4).
- `start_date` drops "military service" as well as "census", since organizations.md makes military service a membership (D-3, M-1).
- The Properties hint is reworded (D-6) and `add-seeded-vocabulary` gains a retirement paragraph (D-7).
- Patch bump.

## Round 1

### M-1 · blocker · D-3 writes a new `start_date` description that still teaches military service as an event span
The new text kept "military service" while the Out row deferred it; `organizations.md:14` makes military service a membership.
**Answer:** Fixed — D-3 `start_date` reads "(residence, voyage)"; the Out row is gone; STEP-4's `conclusion-reconciliation.md` text covers employments and military service as memberships. Listed under Writer's own calls for the user to veto.

### M-2 · major · App copy still tells researchers that employment belongs in events
`L10n.Properties.holdsEventsHint` says "like employment or residence, usually belong in events".
**Answer:** Fixed — D-6, §4 row, §6 Strings, STEP-2 check, DoD sweep over `macos/App`, AC-1.4.

### M-3 · major · `add-seeded-vocabulary` teaches adding a seeded term but not retiring one
**Answer:** Fixed — D-7 and STEP-4.

### M-4 · minor · "No other reader of `seedTerms`" is stated four times and is too broad
**Answer:** Fixed — stated once in §6 Edges as "no runtime code … (tests read it)"; §4 and D-1 drop it.

### X-1 · blocker · Checks demand zero "census" hits, but D-4 decides only keys, labels, identifiers and test names
**Answer:** Fixed — D-4 is a plain replace of `census`/`Census` with `residence`/`Residence` in the named files, prose included. Verified at planning: with the seed row removed, the replace passes `go vet` and the tests of `persondetail`, `conclusionsummaries`, `eventtitle` and `api/ffi/handlers`; `gofmt` realigns one struct. No name collides. The Swift preview's doc example reads "Residence at Bremen" (STEP-2).

### X-2 · major · STEP-4 doc edits leave the wording to the implementer
**Answer:** Fixed — STEP-4 gives the replacement text for each line.

### X-3 · major · Checks the reviewer could not run here
**Answer:** Fixed — §7 says Xcode tests and `check-pr.sh` run on the implementer's Mac; STEP-3 gives a Go `UPDATE` where `sqlite3` is missing; the precedent names the `gh api` command.

### X-4 · minor · STEP-3's old catalog is under-specified; AC-2.3 order
**Answer:** Fixed — STEP-3 names the program path, call and command; AC-2.3 lists findings in printed order.

### X-5 · minor · Current state "`seedTerms` has no other reader" is false as written
**Answer:** Fixed with M-4.

### X-6 · minor · "10 tests in 4 packages" lists 3
**Answer:** Fixed — §4 names the nine failing Go tests plus `TestSwiftVocabularyMatchesGo`.

## Round 2

Maintainability: every round-1 answer holds.

### M-5 · blocker · D-7 teaches the dogfood script in the skill that pins `Install` to `createCatalog`; "Rules this plan bends" said None
`.agents/skills/add-seeded-vocabulary/SKILL.md` "Install semantics (pinned)": "Call **only** from `onboarding.createCatalog`". The exception lived only in the map (working rule, user, 2026-12-01).
**Answer:** Fixed — D-7 writes the exception into that bullet and the retirement paragraph points to it; §5 names the bend with the user's standing answer (2026-12-01).

Executability: every round-1 answer holds; the D-4 replace verified again (only `TestSwiftVocabularyMatchesGo` fails until STEP-2).

### X-7 · minor · The precedent script cannot be fetched from the reviewer's sandbox
**Answer:** Fixed — Stop condition: ask for access, do not rebuild the script. (The writer fetched it with the named command.)

### X-8 · minor · D-5's edit list leaves small choices
**Answer:** Fixed — D-5 names what goes and the `-force` help text.

### X-9 · minor · STEP-3 check gaps
**Answer:** Fixed — STEP-3 counts `audit_transactions` in the Go fallback, names `-project` and `cp -r`.

### X-10 · minor · Prose the implementer must compose
**Answer:** Fixed in part — STEP-4 names the pbxproj. The skill paragraph, completed.md and Landed note wording is left to the implementer from D-7's content and the DoD, as for every plan.

### X-11 · minor · check-plan-docs warnings
**Answer:** Fixed — STEP-4 says the `bin/` warnings are expected.

## Cost
Plan: 2,909 words at round 1, 3,316 after round 1, about 3,500 at the verdict (the growth is new scope from M-1–M-3 and the text X-2 asked for).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 104k |
| 1 | executability | sonnet | 72k |
| 2 | maintainability | opus | 64k |
| 2 | executability | sonnet | 78k |
