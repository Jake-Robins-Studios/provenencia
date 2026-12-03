# Review — S18-22 Promote keeps each Subject's ranking across a save

**Verdict:** Fits with changes — Ready with changes
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user

- Bar 13 and the common-surname promote were asked before review and answered (2026-12-03): the budget isolates H12, and the surname cost goes to `docs/ideas/promote-ranking.md`. Nothing else is open.

## Writer's own calls

- D-1/D-3: every proposal stores a new memo whose kept entries point at the live layer's values (from M-3), so the memo never pins an old layer.
- D-6: the budget promotes a Subject added with a name no other Subject shares, not a filed person.
- D-5: the Verify check ranks from the stored values and allows an entry for a deleted Subject until the next proposal.
- D-4: a new `graphcache.DropDeletedGraphs` beside `DropNamedGraphs`, and a typed `Set.DeletedOf`.
- Verify-mode check: `-skip TestListMergeMatchesReload`, which fails W4 and W5 on `main` too (S18-27).

## Round 1

### M-1 · blocker · The cache rule gains a fifth kind of signal, but "Rules this plan bends" says None
`docs/catalog-caches.md` line 5 lists four signal kinds; a read-time comparison of held values is none of them.
**Answer:** Fixed. §5 "Rules this plan bends" names the rule and the user's agreement (working rule Batch 6, 2026-12-01). STEP-5 adds the kind to line 5.

### M-2 · major · Three docs and a comment stay false; the sweep would not catch them
`docs/promote-graph-alignment.md` line 169 and the `KeyedEntry` comment in `graphcache/cache.go`.
**Answer:** Fixed. Both are in STEP-5 and §6 Go core, and the DoD sweep matches "drops that graph's".

### M-3 · major · Held values pin the previous layer's maps after a rebuild
**Answer:** Fixed. D-1 and D-3: each store re-points kept entries to the live layer's `s.Values`. §6 Scale is updated.

### M-4 · minor · `rankCandidates` takes a whole layer but reads only Metas
**Answer:** Fixed. `rankCandidates` takes metas (Codebase fit), and `checkCandidates` reads `valuerules.Metas` (D-5, Deletes).

### M-5 · minor · `StaleForTest` repeats the fixed filter
**Answer:** Fixed. `unfixed` is extracted and shared (Codebase fit, D-7).

### M-6 · minor · Typed `DeletedOf`; move the hand-written loop onto it
**Answer:** Fixed. `DeletedOf(kind catalogmodel.Kind)`; `deletedHandleIDs` in `promote/unpromote_test.go` uses it (STEP-1).

### M-7 · minor · Facts written two or three times
**Answer:** Fixed. D-4 and D-7 now point at Codebase fit, and the mechanism is written there once.

### M-8 · nit · `staleSubjects` also returns new Subjects
**Answer:** Fixed. Renamed `toRank` / `ToRankForTest`.

### X-1 · blocker · T-3 graph delete cannot run: `evidencegraphs.Delete` refuses a graph with Subjects
**Answer:** Fixed. T-3 builds an empty second graph with `evidencegraphstest.Create`, holds a memo for it with `HoldCandidatesForTest`, and deletes it through `Run`.

### X-2 · major · `StaleForTest` cannot reuse the todo filter
**Answer:** Fixed with M-5. Codebase fit names the hook's exact pipeline (fixed nil, anchors, `candidates.Peek`).

### X-3 · major · D-3 undefined when todo is empty
**Answer:** Fixed. D-3 says the call does not run and the memo stays until the next proposal with an unfixed Subject, the graph's delete, or the cap.

### X-4 · major · D-5 under-specified
**Answer:** Fixed. D-5 gives the `graphalign.Subject` literal and the metas source.

### X-5 · major · T-1/T-2/T-3 setups under-specified
**Answer:** Fixed. T-2 deletes a bare Subject through `f.Run("delete_subject", …)`, T-1 names its Subject "Lone A Person", and T-3 is per X-1.

### X-6 · major · STEP-2 `-run` pattern names no test
**Answer:** Fixed. `-run 'TestCandidates'`.

### X-7 · major · Bar 13 wording already done
**Answer:** Fixed. It is removed from STEP-5 and §3; the planning commit made that edit.

### X-8 · minor · `completed.md` path
**Answer:** Fixed. Full path in STEP-5.

### X-9 · minor · Cache-size baseline unstated
**Answer:** Fixed. The base runs in a worktree, and the Stop condition compares `evidence-B` branch against base.

### X-10 · minor · T-5 fixture, version value
**Answer:** Fixed. T-5 registers a keyed entry as `cache_test.go` does, and the DoD names 0.65.2 → 0.65.3.

## Round 2

Maintainability: no new blocker. M-1 and M-3 to M-7 hold.

### M-8 (reopened) · nit · §6 Scale still said `staleSubjects`
**Answer:** Fixed.

### M-9 · major · `core/database/effects/README.md` line 9 stays false; the sweep misses it
**Answer:** Fixed. It is added to STEP-5, and the DoD sweep covers `core/**/README.md` and "layers and candidates".

### X-11 · blocker · D-3 re-points a fixed Subject's ranking without comparing values
A promoted or caller-fixed Subject whose values change would keep a stale ranking and serve it once it is unfixed.
**Answer:** Fixed. D-3 keeps a fixed Subject's entry only when `sameRanked` holds (new, Codebase fit) and otherwise leaves it out, never ranking it. A T-1 case fixes `bPerson`, edits it, and expects it ranked.

### X-12 · major · `loadCandidatesMemo` / `toRank` contract unwritten
**Answer:** Fixed. D-3 gives the signature, the return value and the fixed rule. `toRank` returns only the Subjects to rank. `TestMemoIsNotMutated` checks the layer, not candidates, and is named under Must stay green.

### X-13 · major · T-7 setup under-specified; mutates the shared fixture
**Answer:** Fixed. T-7 is its own `TestSameGraphBudgets` on fresh fixtures, with `warm`, `n`, the artifact, names and each setup spelled out. D-6 points to it.

### X-14 · minor · T-1 sequencing
**Answer:** Fixed. There is a fresh fixture per case, `ToRankForTest` runs before any proposal, and "Mary Quux" goes on `w.srcB`.

### X-15 · minor · `ev` unused in the check
**Answer:** Fixed. D-5 says `evidencelayer.Fresh` is kept only for `ErrNoGraph`.

### X-16 · minor · STEP-5 doc targets
**Answer:** Fixed. The figure goes in the `evidencelayer.layers` row's joint size; the idea section is a `##` after "Memoise a person's composed kinship".

### X-17 · §4 "no Go reader of `Set.Deleted`" is false (`write_effects.go` `deletedProtos`)
**Answer:** Fixed. The row now names the wire reader and says no cache reads it.

### X-18 · check-pr's Xcode step cannot run on Linux
**Answer:** Declined. Every plan's DoD carries the same check-pr line, and the implementer's PR CI runs the Xcode step. This PR changes no Swift.

## Cost

Plan: 3,349 words at round 1, 3,893 at the verdict (+16%: exact setups and contracts both executability rounds asked for; it is still under the 4,500 budget, so nothing was trimmed).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 156k |
| 1 | executability | sonnet | 110k |
| 2 | maintainability | opus | 151k |
| 2 | executability | sonnet | 146k |
