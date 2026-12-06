# Review — S18-30 Name formats and aliases update from a signal

**Verdict:** pending round 2
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
- M-2: the name seeds stay `Install(c) error` outside `installSeed` though their parent tables become audited. Writer recommended a follow-up PR. **User (2026-12-06): leave the exception.** Recorded under **Rules this plan bends**; STEP-5 rewords `add-seeded-vocabulary` lines 21 and 163.

## Writer's own calls
- The signal is a wire list (`name_rules`) with a Swift `CatalogList` case nothing follows yet, not an engine-only `Set` field (D-1). Widens the map row from "Go and docs" by one Swift enum case.
- Only the two parent tables are audited; facets and `project_settings` report as parent updates with a field named for the facet, and a default switch as `default` on the new default profile (D-2).
- An `effects.List` becomes a graphcache `Source`, and the vocabulary is folded in as the `property_vocabulary` list (D-3, after M-1).
- The app's cached name format, the Conclusion lists and the stored summary rows do not follow `name_rules`; left to the first editor's plan (Out).

## Round 1

### M-1 · blocker · `DropOnList` is a second way to say "this entry empties when list L moves"
`DerivedFrom` with the vocabulary source already does that job, and `OnCommit` reaches readers before the `Structure` return. Make an `effects.List` a `Source`, fold `Vocabulary{}` into the `property_vocabulary` list source, and drop D-4's `applyEntries` call.
**Answer:** Fixed. D-3 and D-4 rewritten (`graphcache.OnList`, list loop before the `Structure` return, `register` refuses only the vocabulary list for a catalog entry); `DropOnList` and the `Structure`-branch call gone; Codebase fit, Go core, Edges updated; T-6 added.

### M-2 · major · Audited name tables are still seeded outside `installSeed`
`add-seeded-vocabulary` requires `Install(tx)` through `installSeed`; the two packages' exception rests on their tables being unaudited.
**Answer:** To user → kept the exception (2026-12-06). **Rules this plan bends** names it; STEP-5 rewords the skill.

### M-3 · minor · The graphcache change is tested only from promotealign
**Answer:** Fixed. T-6 in `graphcache/cache_test.go` (`TestEntryDerivedFrom`, `TestRegisterRejects` rows).

### M-4 · minor · "Report a facet as its parent" is a rule a writer must remember
**Answer:** Logged. D-2 now names the exact field per facet and the package docs carry it (§6 Go core); a mechanism is not added (the reviewer agreed).

### M-5 · minor · Facts written twice
**Answer:** Fixed. Decisions cut to the choice and constraint; tests and deletes live only in §8 and Deletes; the `name_rules` doc text lives only in the macOS row.

### X-1 · blocker · T-3 (a)/(b) have no change shape
`rowchange.Updated` returns nil when no column differs; the plan gave no member row, action or field.
**Answer:** Fixed. T-3 gives the actions, the inserted member row, the `Change` literal with field `members` (the `namevalues` `parts` precedent, D-2), and the label update for (b); T-1 gives `Fields`. The reviewer's "`titledbyref_test.go` does not exist" is wrong: it is `core/database/promotealign/titledbyref_test.go:20`.

### X-2 · blocker · AC-2.2's `rg` pattern matches nothing
**Answer:** Fixed. AC-2.2 uses the qualified names with `|`; the three unrelated "Invalidate" lines are an Out row.

### X-3 · major · STEP-3's check fails on the package docs
**Answer:** Fixed. STEP-2 does the package docs; §6 gives their content.

### X-4 · major · Test-edit details left open
**Answer:** Fixed. T-2 says "the body of the vocabulary-commit case"; T-4 gives the `OnCommit` literal with `Revision: 1 << 40`; STEP-4 gives the `Drop` lines; Deletes names `setsWithAll` and the helpers that stay.

### X-5 · minor · Docs wording and paths
**Answer:** Fixed. STEP-5 gives each line's text and the full `completed.md` and map paths; Known exceptions unchanged.

### X-6 · minor · Registry row lines; default switch shape
**Answer:** Fixed. §4 row says lines 596–604 and lists the tables; D-2 gives the `default` field.

## Cost
Plan: 3,516 words at round 1, 3,888 after round 1 (+10.6%: the exact change literals and doc text X-1, X-4 and X-5 asked for).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 129k |
| 1 | executability | sonnet | 145k |
