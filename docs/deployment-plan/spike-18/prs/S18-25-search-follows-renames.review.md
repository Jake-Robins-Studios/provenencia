# S18-25 — review log

**Plan:** [`S18-25-search-follows-renames.md`](S18-25-search-follows-renames.md)
**Verdict:** Fits with changes (maintainability) · Ready with changes (executability). Round 1: every blocker Fixed, none sent to the user. Round 2: below.
**Cost:** two fresh reviewers, one round. The plan grew from 3,335 to about 3,800 words, mostly the T-2 fixture sketch the executability reviewer asked for.

## Round 1

| ID | Severity | Finding | Answer |
| --- | --- | --- | --- |
| M-1 | blocker | A hand-kept `docTable` switch repeats the kind → table map `catalogmodel.Tables` declares | **Fixed** — D-5: every `Doc*` is `string(catalogmodel.KindX)`; `validateSearch` reads the end table from the model through `kindTable` (Codebase fit, Go core) |
| M-2 | major | T-3/T-4 would write a second private "documents equal a rebuild" check; `autoreconciler_test.go` has one that misses Organizations | **Fixed** — new `searchindextest.AssertDocsMatchRebuild` over every kind and the inputs; `assertUpkeepEqualsRebuild` uses it and `inputRows` goes (STEP-1, Deletes); a Stop condition covers an older gap it may expose |
| M-3 | major | Three tests in two packages cover the same renames; `TestSourceTypeSearchGates` overlaps | **Fixed** — one table test T-2 in `effects_test`, run through `writes.RunChanges`, asserting effects then the rebuild check; `source_type_search_test.go` becomes rows and is deleted; `rename_test.go` dropped |
| M-4 | major | The copied-columns list guards only what someone remembers to add; the Objective overclaims | **Fixed** — T-2 classifies every `BucketVocab` table as copied or `notCopied`; Objective and US-3 say what is and is not guaranteed, pointing at the idea file |
| M-5 | minor | `Reproject` would have two loop shapes; handle docs could be reprojected twice in one write | **Fixed** (loop shape: one switch per kind, Go core). **Declined** (overlap): `propertyterms.Update` writes only label and description, so no user write moves `neutral` and `label` together; logged as an Out line |
| M-6 | minor | Comments made false: the `Doc*` header comment and `Reproject`'s Source-type sentence | **Fixed** — D-6, Deletes, Go core |
| M-7 | minor | The sweep would require editing shipped migration 000022.sql | **Fixed** — sweep and STEP-2 check exclude `core/database/migrations/`; Deletes says the comment stays; `add-catalog-migration` under Rules that bind |
| M-8 | minor | Facts stated twice (D-6/D-8 why, the Precedent paragraph) | **Fixed** — Decisions point at Scale and Deletes; Precedent paragraph removed (Codebase fit holds it) |
| X-1 | blocker | DoD sweep cannot reach "no hit left" | **Fixed** — as M-7 |
| X-2 | blocker | The comparison with `RebuildAll` was unspecified | **Fixed** — `AssertDocsMatchRebuild` names its columns, ordering, no `rowid`, and the rolled-back transaction (Go core) |
| X-3 | major | Fixture choices left open (user terms, field, Source type, package) | **Fixed** — T-2 fixture sketch in §8, package `effects_test` |
| X-4 | major | Step checks pass vacuously | **Fixed** — STEP-1 writes the test first and expects its field and term rows to fail; STEP-3 turns them green |
| X-5 | major | A Source type description change stops reprojecting Sources; not said | **Fixed** — §4 Reproject row and §6 Edges Neighbors |
| X-6 | minor | Version number, MARKETING_VERSION count, timing script location, status words | **Fixed** — header 0.71.5 → 0.71.6; DoD names every MARKETING_VERSION; timing from a throwaway test in the scratch folder; STEP-4 names the status values |
| X-7 | minor | `docTable` placement, error text, `Reproject` comment, skill step number, README spot | **Fixed** — Go core gives the error strings and comment; STEP-4 names "### 3. Projection + retrieval" item 2 and the README paragraph |

## Round 2

| ID | Severity | Finding | Answer |
| --- | --- | --- | --- |
| X2-1 | blocker | STEP-2's `rg` check still hits migration 000022.sql | **Fixed** — STEP-2 check excludes `core/database/migrations/**`, as the DoD sweep does |
| X2-2 | blocker | STEP-1's red test cannot build: `DocHandle` arrives in STEP-2 | **Fixed** — STEP-1 adds the `DocHandle` constant |
| X2-3 | major | T-2's row shape and gate expectations left open | **Fixed** — §8 names the row struct, `want` as the whole expected `Search`, shared in-order fixture, holders per row |
| X2-4 | major | Placeholders in the fixture sketch | **Fixed** — `sources.Create` call written out; holders named |
| X2-5 | minor | Stop condition on older rebuild gaps ambiguous | **Fixed** — §11: a difference after STEP-1 before any path is older; a T-2 difference after STEP-3 is this PR's |
| X2-6 | minor | Imports after deleting `inputRows` | **Fixed** — STEP-1 prunes only the imports the compiler reports unused |
| X2-7 | minor | "Same label" in gate rows | **Fixed** — §8 says the label current at that point |
| — | check | Whether a Source holds a value of a field its type does not list | Confirmed at planning: `sourcemetadata.Set` checks no binding, and the Scale timing set unbound user fields on 3,000 Sources |
| M2-9 | blocker | `Doc*` constants re-export catalog Kinds, which `add-catalog-model` forbids | **Fixed** — D-5: `SearchDoc.Kind` and `SearchIDs.Kind` are `catalogmodel.Kind`; the five `Doc*` constants go; DoD sweep names them |
| M2-10 | blocker | A third private kind → table loop (`graphcache.mustTable`, `deleteimpact.tableByKind`), and the name `kindTable` already means a struct in `deleteimpact` | **Fixed** — D-9: `catalogmodel.TableOf` *(new)*; both loops call it; `kindTable` dropped |
| M2-a | minor | `AssertDocsMatchRebuild` listing columns by hand would miss a later column | **Fixed** — it compares every column `PRAGMA table_info` lists except `rowid` |
| M2-b | note | S18-29 also edits `registry.go`'s comment and `add-searchable-kind` | Noted: whichever lands second rebases; no map change |
| M2-c | note | Map row still Draft | **Fixed** — map row Planned |

**Verdict after round 2:** every blocker Fixed; nothing To user. The plan grew from 3,335 to about 4,100 words across both rounds (the fixture sketch, the row shape and the catalog-model lookup), within the 4,500 budget.
