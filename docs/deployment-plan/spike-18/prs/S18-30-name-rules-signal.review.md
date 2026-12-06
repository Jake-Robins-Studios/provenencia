# Review — S18-30 Name formats and aliases update from a signal

**Verdict:** Fits with changes — Ready with changes
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
- M-2: the name seeds stay `Install(c) error` outside `installSeed` though their parent tables become audited. Writer recommended a follow-up PR. **User (2026-12-06): leave the exception.** Recorded under **Rules this plan bends**; STEP-5 rewords `add-seeded-vocabulary` lines 21 and 163.

## Writer's own calls
- The signal is a wire list (`name_rules`) with a Swift `CatalogList` case nothing follows yet, not an engine-only `Set` field (D-1). Widens the map row from "Go and docs" by one Swift enum case.
- Only the two parent tables are audited; facets and `project_settings` report as parent updates with a field named for the facet, and a default switch as `default` on the new default profile (D-2).
- An `effects.List` becomes a graphcache `Source`, and the vocabulary is folded in as the `property_vocabulary` list (D-3, after M-1).
- `Graph.Drop` empties every list-derived entry, so the two name entries now rebuild after a failed write's reset or a test's `Drop` (D-7, after M-6); `TestDoKeepsWarmEntries` flips for "drop" and "failed call".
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

## Round 2

Both reviewers confirmed the round-1 answers.

### M-6 · blocker · The failure reset (`DropListeners` → `Graph.Drop`) leaves list-derived catalog entries stale
`RunChanges` drops listeners instead of notifying when `RunAfterCommit` fails; `Drop` keeps catalog entries, and the name entries are the first a commit can outdate.
**Answer:** Fixed. D-7: `Drop` runs `clear` and then empties every list's readers; `OnCommit`'s `Structure` branch calls `clear`. AC-1.6, T-6 `Drop` row, T-7, Edges assumption, `WarmOnOpen` doc and `use-catalog-session` wording added; the redundant `Invalidate` lines after `g.Drop()` in two tests are deleted instead of rewritten.

### M-6b · minor (not raised) · Two spellings of the vocabulary source
**Answer:** Fixed. `OnList` panics on `property_vocabulary`; `Vocabulary{}` stays the one spelling (D-3), T-6 row.

### X-7 · major · T-6 not writable from its row
**Answer:** Fixed. T-6 is a new `TestEntryDerivedFromList` with its own `L`/`K`/`P` fixture and want strings.

### X-8 · minor · `register`'s rule for a negative id; `OnCommit` on an unknown list
**Answer:** Fixed. D-4 (negative id is a list source), D-3 (skip an unknown list; `OnList` panics on one).

### X-9 · minor · T-3 row ids
**Answer:** Fixed. T-3 gives the alias table query with origin and takes the profile id from `nameformats.Load`.

### X-10 · minor · seeded-vocabulary sentences and SKILL:31 wording
**Answer:** Fixed. STEP-5 quotes the sentence replaced and the three that go; SKILL:31's sentence given.

### X-11 · minor · imports of moved helpers; X-12 · info · STEP-3 leaves other packages' tests uncompiled until STEP-4; X-13 · info · bench environment
**Answer:** Logged. The compiler settles imports; each step's check is scoped to its packages; the bench stop condition carries a tolerance.

## Cost
Plan: 3,516 words at round 1, 4,317 at the verdict (+23%): the change literals and doc text X-1, X-4, X-5 and X-10 asked for, and M-6's new rule (D-7, AC-1.6, T-7). Not trimmed back: each addition is content the implementer needs; still under the 4,500 budget.

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 129k |
| 1 | executability | sonnet | 145k |
| 2 | maintainability | opus | 144k |
| 2 | executability | sonnet | 152k |
