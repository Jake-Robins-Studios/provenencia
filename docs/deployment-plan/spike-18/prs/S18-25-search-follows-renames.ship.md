# Ship log — S18-25 Search follows a renamed field or event type

**Plan:** [`S18-25-search-follows-renames.md`](S18-25-search-follows-renames.md) · **Branch:** `s18-25-search-follows-renames` · **PR:** #1154
**State:** ready

Base: `main` @ `41e76e054`.

## Round 0 — implement
Head `5390a6d46`. Gate PASS (orchestrator run). Report deviations: version 0.71.6 → 0.71.7 (main had moved); ProjectionVersion stays 17 (S17-19 raised it); field-rename timing measured at 0.43 s for 3,000 Sources (one value each); `TestSearchValidate` adds a case accepting a kind's own table; steps split into separate commits (STEP-1 red by design). Implementer's first gate hit the known promotealign budget flake (`TestSameGraphBudgets/persons=4000`, 36.0 ms vs 35.2 ms), untouched package; passed on re-run.

## Round 1 — review
Reviewers: CON, MNT, SEC+PRF. Skipped: UX (no `macos/App/**`, strings, or error codes).
CON: clean. SEC+PRF: clean (no findings).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-1 | MNT | major | `add-catalog-model` does not name `TableOf` and limits a Kind to delete policy | Fix now → F-1 | verified: `.agents/skills/add-catalog-model/SKILL.md:22` names only delete policy and `tableByKind`; no `TableOf` |
| MNT-3 | MNT | minor | `docText` is a second private search-document reader beside `docOf` | Fix now → F-2 | same-pass cleanup: this PR created `searchindextest` and added the copy |
| MNT-4 | MNT | minor | `handleDocs` builds a full text dump only for a non-empty check | Fix now → F-3 | verified: only caller `autoreconciler_test.go:1658` checks `len(...) == 0`; file changed by this PR |
| MNT-2 | MNT | minor | `validate` accepts a kind `Reproject` rejects; T-1 case pins it | Fix now → F-4 (case name) | the projector-table completeness test is already the idea "Search kinds should own their columns" (`docs/ideas/search-index-followups.md`), which the map leaves there; the case name is the small fix here |
| MNT-5 / CON-1 | MNT, CON | nit | deferred `f.T.Failed()` log mislabels any earlier failure | Fix now → F-3 (rides along) | same function family, file this PR changes |

Nits (logged): `CON-2 · core/database/effects/vocabulary_search_test.go:807 · "no lodge" check is case-sensitive; match on "~\tlodge"`

### Fix plan 1

**F-1 — `add-catalog-model` names `TableOf` and the search reason for a Kind** (from MNT-1)
Files: `.agents/skills/add-catalog-model/SKILL.md`.
Do: In Add step 2, say a `Kind` is also needed when an `effects` `SearchDoc` documents the table (`validateSearch` requires the kind to name a table and the path to end there). Name `catalogmodel.TableOf` as the one Kind-to-table lookup, and say `deleteimpact`'s `tableByKind` is `TableOf` plus the deletable check. Add a "Do not" line: no private loop over `catalogmodel.Tables` by `Kind`; call `TableOf`.
Check: `rg -n TableOf .agents/skills/add-catalog-model/SKILL.md` finds the lines; `scripts/check-pr.sh` PASS (guidance-names).

**F-2 — One shared search-document reader in `searchindextest`** (from MNT-3)
Files: `core/database/searchindex/searchindextest/searchindextest.go`, `core/database/effects/vocabulary_search_test.go`, `core/database/autoreconciler/autoreconciler_test.go`.
Do: Add `searchindextest.Doc(t testing.TB, c *database.Catalog, kind string, id []byte) (title, secondary, body string)` (fatal on a missing row, naming kind and id). Delete `docText` and move its callers onto `Doc`. Delete the fixture's `docOf` and move its callers onto `Doc` (drop `body`).
Check: `rg -n 'FROM catalog_search_docs WHERE kind = \?' core --type go` prints only `searchindextest.go` and `core/database/derivatives/thumbnail_test.go` (a different column); tests pass; `scripts/check-pr.sh` PASS.

**F-3 — Drop `handleDocs`; label the rebuild check precisely** (from MNT-4, MNT-5, CON-1)
Files: `core/database/autoreconciler/autoreconciler_test.go`.
Do: Replace the one `len(handleDocs(t, db)) == 0` check with a `SELECT COUNT(*) FROM catalog_search_docs WHERE kind IN ('person', 'event', 'place', 'organization')` at the call site, and delete `handleDocs`. In `assertUpkeepEqualsRebuild`, make the "search documents differ at <step>" log fire only when the search check itself fails: remember `f.T.Failed()` before the call and log only when it went from false to true (or have the helper take a label).
Check: `rg -n handleDocs core` prints nothing; tests pass; `scripts/check-pr.sh` PASS.

**F-4 — `TestSearchValidate`'s case name says what `validate` does not check** (from MNT-2)
Files: `core/database/effects/registry_completeness_test.go`.
Do: Rename the case "a kind's own table, whatever its projector" so it reads as validate's scope, not intended behavior, e.g. "a kind's own table (projector not checked here: search-index-followups)". No behavior change.
Check: tests pass; `scripts/check-pr.sh` PASS.

## Round 1 — fix
Head `ce46a9c0a`. Gate PASS (orchestrator run). F-1 `7ede57835`, F-2 `ffbccbd96` + `ce46a9c0a`, F-3 and F-4 `ce46a9c0a`. F-2's grep also prints `core/database/searchindex/searchindex.go:98`, production code reading a different column set, not a test copy: expected.
Orchestrator read of the minors: MNT-3 **Resolved** (`searchindextest.Doc`; `docText` and `docOf` gone). MNT-4 **Resolved** (`handleDocs` gone; COUNT now includes organization). MNT-5/CON-1 **Resolved** (log fires only when the search check flips the test to failed). MNT-2 **Resolved** (case renamed; the projector completeness test stays in the existing idea).

## Round 2 — review
Reviewers: MNT (MNT-1 was a Fix-now major). Scope: `5390a6d46...ce46a9c0a`.

MNT-1 **Resolved** (`7ede57835`): skill statements checked against `TableOf`, `validateSearch` and `tableByKind`. No new findings. (The reviewer briefly detached HEAD at the branch's own commit and restored it; no change.)

## Result
Gate PASS at `ce46a9c0a` (`origin/main` unchanged at `41e76e054`, no merge needed) · open: none · follow-ups: none new (MNT-2's projector completeness test is the existing idea in `docs/ideas/search-index-followups.md`) · to user: —

## Cost
Plan: 4,106 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 183k |
| 1 | CON | opus | 85k |
| 1 | MNT | opus | 73k |
| 1 | SEC+PRF | opus | 63k |
| 1 | implementer (fix) | sonnet | 74k |
| 2 | MNT | opus | 40k |
| | **Total** | | **518k** |
