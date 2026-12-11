# S20-27 — plan review log

**Plan:** [`S20-27-relabel-retype-reports-source-pages.md`](S20-27-relabel-retype-reports-source-pages.md)
**Verdict:** Planned after round 2 (the loop's last). Maintainability: Fits. Executability: Not ready on X-10, answered by D-7, which a fresh reviewer has not seen

## To user

- M-3 (Reshape): should the engine name the Sources whose pages show a relabelled field, or report the field's id and let the cached boards match it, as a field delete does? Writer recommended the second. **Answered (user, 2026-12-11):** the app checks its own pages. The plan was reshaped, and Batch 9's third working rule, the map row and the scope entry were rewritten in the same commit.

## Writer's own calls

- The field's id travels as a keyed read (`field_boards`, keyed by `source_metadata_fields`), not as a new `WriteEffects` slot, so no proto change is needed.
- `inherited_values` becomes `source_boards`, because a type change now reports it too.
- `invalidations(by:)` returns kinds, and `CatalogQueryInvalidation` goes (M-4 taken further than proposed: after M-4 it would have had one case).
- D-7: the fields a board shows include its requirements' option fields, so a relabel reaches a head's mark (X-10). Declaring the gap Out was rejected: it would leave a stale label where one reloads today.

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

## Round 2 (2026-12-11)

Reviewers: maintainability (fresh context, opus), executability (fresh context, sonnet). Lint: 0 errors. Maintainability: Fits; every round-1 answer confirmed. Executability: Not ready.

| ID | Severity | Finding | Answer |
| --- | --- | --- | --- |
| M-7 | minor | `add-workspace-place` lines 112–117 still teach tagging mutations and `.allCached`; the sweep missed `allCached` | Fixed: STEP-5 rewrites the paragraph; `allCached` in the sweep and the STEP-4 `rg` |
| M-8 | minor | The `Read`, `KeyTable`, `CatalogRead` and `CatalogWriteEffectsRead` docs go untrue with a vocabulary-keyed read | Fixed: STEP-2 widens them |
| X-10 | blocker | A needed head's mark draws its options' field labels; a field named only as an option is on no entry's own id, so its relabel would reach no page | Fixed: D-7, AC-1.6, T-11; Assumption corrected |
| X-11 | major | `macos-client-patterns.md:93` and `add-workspace-place` lines 104, 116–117, 174, 176 unnamed | Fixed: STEP-5 names each line and its wording |
| X-12 | major | `.key` at 1393–1394, the `switch` at 2292–2299, and locals left unused | Fixed: STEP-4 names them and removes unused locals |
| X-13 | minor | No fixture pattern for T-9, T-10 | Fixed: points at the 1547 pattern |
| X-14 | minor | Go test mechanics for T-2, T-3 | Fixed: names `Resolve` on returned changes, `rowchange.Created` / `Deleted`, and the closure to copy |
| X-15 | nit | Commits not mapped to steps | Fixed: one commit per step, each named |

## Cost

Plan: 4,390 words at round 1, 3,852 after the reshape, 4,491 after round 2.

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 121k |
| 1 | executability | sonnet | 95k |
| 2 | maintainability | opus | 108k |
| 2 | executability | sonnet | 113k |
