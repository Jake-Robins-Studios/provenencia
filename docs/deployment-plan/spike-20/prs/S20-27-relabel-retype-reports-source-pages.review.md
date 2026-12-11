# S20-27 — plan review log

**Plan:** [`S20-27-relabel-retype-reports-source-pages.md`](S20-27-relabel-retype-reports-source-pages.md)
**Verdict:** pending round 2

## To user

- M-3 (Reshape): should the engine name the Sources whose pages show a relabelled field, or report the field's id and let the cached boards match it, as a field delete does? Writer recommended the second. **Answered (user, 2026-12-11):** the app checks its own pages. The plan was reshaped, and Batch 9's third working rule, the map row and the scope entry were rewritten in the same commit.

## Writer's own calls

- The field's id travels as a keyed read (`field_boards`, keyed by `source_metadata_fields`), not as a new `WriteEffects` slot, so no proto change is needed.
- `inherited_values` becomes `source_boards`, because a type change now reports it too.
- `invalidations(by:)` returns kinds, and `CatalogQueryInvalidation` goes (M-4 taken further than proposed: after M-4 it would have had one case).

## Round 1 (2026-12-11)

Reviewers: maintainability (fresh context), executability (fresh context, sonnet). Lint: 0 errors. Maintainability: Fits with changes, with M-3 a Reshape if the user took it. Executability: Ready with changes.

| ID | Severity | Finding | Answer |
| --- | --- | --- | --- |
| M-1 | blocker | A second "formats name this field" predicate and token encoding beside `deleteimpact/formatrefs.go`, without its size bound | Fixed by the reshape: no format query remains |
| M-2 | blocker | A third walk up `SourcePath` beside `sourcemetadata.sourcePathIn` and `metadataEffects` | Fixed by the reshape: no generated SQL remains |
| M-3 | major | The client already matches a deleted field against its cached boards; a relabel can report the field id the same way | To user → taken: D-2, D-3 |
| M-4 | major | `CatalogQueryInvalidation.key` and the `invalidation` closure are dead once `.changedSourceType` goes | Fixed: D-6 and Deletes |
| M-5 | minor | D-8 repeated Deletes | Fixed: D-5 states only the new values |
| M-6 | nit | `sqlFieldBoardGraphs` is a SQL form of `graphsOfSource` | Moot: removed |
| X-1 | blocker | Several `.changedSourceType` and stale-mark test sites unnamed | Fixed: the STEP-4 table names each test and line |
| X-2 | blocker | STEP-1's `rg` check failed on the effects README edited in STEP-5 | Fixed: the README moved to STEP-1 |
| X-3 | major | SQL builder wording for non-Source levels | Moot: removed |
| X-4 | major | T-2's fixture unnamed | Fixed: T-2 now needs only `readsFixture`'s tx and `metadatafields` |
| X-5 | major | Measurement command unnamed | Moot: one id per relabel, no measurement |
| X-6 | minor | Placement in `Reads` | Fixed: Go core says no order is pinned |
| X-7 | minor | Other stale sentences on `macos-client-patterns.md` line 90 | Fixed: STEP-5 |
| X-8 | minor | Hidden stale-then-reload and the effects literals | Fixed: AC-1.3, T-7, T-8 |
| X-9 | minor | `MetadataModelTests` doc | Fixed: STEP-4 |

## Cost

Plan: 4,390 words at round 1, 3,852 after the reshape.

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 121k |
| 1 | executability | sonnet | 95k |
