# Review — S20-22 Search reads stored keys, not every candidate's text

**Verdict:** Fits with changes — Ready with changes; all fixed, no open blocker
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
- M-1: wait for S20-23 and count with `core/workcount`, or land first with the count inside the test? Recommended: wait. **User (2026-12-08):** S20-23 has landed; use it. Plan rebased on `a627138`.

## Writer's own calls
- One `field_keys` column with "part TAB key" lines, keyed by document column part (D-1, from M-8).
- The scan keeps reading `body` (D-5): ≈7 ms more at 3,000 notes against a second read path. Measured on the planning base: search ≈500 ms; scan with `body` ≈20 ms, with `body` and a key column ≈34 ms, with the key alone ≈27 ms.
- Version bump minor (additive format step), not patch.
- `alternateMatch` runs only for an `other` match (D-7).
- No time test; benchmarks in the PR body (D-8).

## Round 1

### M-1 · blocker · T-4 counts work through a test seam of its own, not `core/workcount`
Batch 8 rule "A guard on an algorithm counts" names `workcount`; S20-23 D-7 refuses one hook per package.
**Answer:** To user → answered: S20-23 landed (#1202). Fixed — Depends on S20-23; `search.TextsSplit` in Codebase fit; `docFields.text` adds to it; T-4 reads `TextsSplit.During`.

### M-2 · blocker · The column-to-field map moves as a switch, and the idea file it points to becomes impossible
**Answer:** Fixed — D-3: `kindFields` / `handleFields` table in `searchindex/fields.go`, `FieldTexts` reads it; STEP-6 rewrites the idea file's section.

### M-3 · blocker · `MatchKey` becomes the fold, but four calls still spell it by hand
**Answer:** Fixed — `MatchKey` and `MatchKeySpans` exported; word rules stay unexported; `core/search`'s `valueWords` deleted; `alternateKey`, `FoldedSpelling`, `holds`, `snippetAround` and the tests call the pair (Codebase fit, Go core, Deletes).

### M-4 · major · Only the body's tags move to `searchindex`; the secondary's tags are still parsed in `core/search`
**Answer:** Fixed — `searchindex.OtherNames`; tag constants unexported; sweep in STEP-6.

### M-5 · minor · Three ways to read a candidate's text lazily
**Answer:** Fixed in part — `Hit` keeps `fields` and `snippetField`; `bestFuzzyFieldScore` takes `*docFields`. Declined for `keyedField.text func() string`: it is the per-field view of `docFields.text` (and of `alternateMatch`'s line), the one place a kind key reads text; a string field would make `matchFields` decide which fields to fill before `holds` knows.

### M-6 · minor · The moved `splitTaggedBody` keeps a false comment
**Answer:** Fixed — Go core row rewords it.

### M-7 · minor · Facts stated twice
**Answer:** Fixed — D-2 cut to its reason; the two Risks rows that restated D-2 and D-3 dropped.

### X-1 · blocker · `docFields` has no stated shape
**Answer:** Fixed — struct, constructors and accessors in §6 signatures.

### X-2 · major · `Hit.snippetOf` reader and the fuzzy path
**Answer:** Fixed — §6 paragraph under the signatures (now `fields`/`snippetField`, M-5).

### X-3 · major · T-1's expected values
**Answer:** Fixed — T-1 and AC-2.1 give each `Document` and its lines; a type's `key` and `description` both key `bookbound`.

### X-4 · major · Empty fields in `FieldTexts`
**Answer:** Fixed — D-3: every declared field, empty included; T-3 asserts it.

### X-5 · major · `writes` calls in T-6
**Answer:** Fixed — `Run` with `create_source_note`, `RunChanges` with `update_source_note` and `delete_source_note`.

### X-6 · major · Version number; the map's mention of `fieldValuesForKind`
**Answer:** Fixed — next minor above `main`'s `VERSION` at PR time; the map's scope entry keeps its mention as the plan's input.

### X-7 · minor · Guidance line numbers
**Answer:** Fixed — lines 30 and 110–113.

### X-8 · minor · Smaller choices
**Answer:** Fixed — T-2 literal; medians by hand; empty-key line skipped; commit grouping in §7. The benchmark note needed no change.

### X-9 · checks not run
**Answer:** Noted — environment; `check-pr.sh` runs on the Mac.

## Round 2

### M-8 · blocker · D-3 declares each kind's fields a second time in `searchindex` and stores keys under search's field names
The round-1 M-2 fix added `kindFields`/`handleFields` beside `Registry`'s `Fields`, and stored search's field names in the catalog. Only `ReprojectSource` fills `Body`; the writer needs no kind's fields.
**Answer:** Fixed — D-1 and D-3 rewritten: `searchindex.Column` and `ColumnTexts` (no kind argument); `MatchField.Column`; `field_keys` lines are named by part; T-1, T-3 (`TestRegistryFieldsNameAColumn`), T-7, `fieldsOf` and STEP-6's idea-file edit follow. `kindFields`, `handleFields` and the kind parameter are gone.

### X-10 · blocker · The sweep cannot pass: `docs/ideas/text-input-rules.md` names `searchindex.SecondaryTagName`
**Answer:** Fixed — STEP-6 Files adds it, with its new wording.

### X-11 · major · STEP-2 would leave `core/search` not compiling
**Answer:** Fixed — the tag unexport and `OtherNames` move into STEP-3's commit.

### X-12 · major · How `FieldTexts` finds a handle kind
**Answer:** Moot — M-8 removed the kind argument.

### X-13 · minor · T-4 and T-7 expected values
**Answer:** Fixed — T-4 holds the base's literal, printed once in STEP-1; T-7 compares with the Source's `ColumnTexts` keys.

### X-14 · minor · `fieldsOf` and the ref key
**Answer:** Fixed — the helper keys values as given; no table test reads a ref's key.

### X-15 · nit · STEP-4's check
Logged.

## Cost
Plan: 4,292 words at round 1; 4,740 at the verdict (trimmed from 4,852). About 10% over round 1: the growth is M-8's column design and the workcount counter, which the plan needs.

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 170k |
| 1 | executability | sonnet | 117k |
| 2 | maintainability | opus | 124k |
| 2 | executability | sonnet | 136k |
