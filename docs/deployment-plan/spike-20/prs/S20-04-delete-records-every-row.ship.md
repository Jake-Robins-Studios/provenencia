# Ship log — S20-04 A delete records every row it removes

**Plan:** [`S20-04-delete-records-every-row.md`](S20-04-delete-records-every-row.md) · **Branch:** `s20-04-delete-records-every-row` · **PR:** #1217
**State:** ready

## Round 0 — implement
Head `b43e63ae1`. Fast PASS (lint). Report deviations: version bump is 0.76.3 → 0.76.4 (main had moved past the plan's 0.76.2); `OwnedSnapshot` unexported as `ownedSnapshot`; `releaseRow(tx, kind, entityType, id, cols...)` per D-8; T-3 builds its own fixture (date case on an event Subject); count-based tests updated for the new changes (`TestObservations`, `TestSourceDelete` via `sourceChange`, `TestOwnerTables`, `TestValueMarks`, `TestValueMarkChanges`); STEP-4 `rg` also matches the kept `releaseOwnedSnap` and test names, nothing else; map lines 345 and 349 (S20-04 scope entry) still name `ReleaseSnapshot` / `ReleaseOwned`.

## Round 1 — review
Base `4a656dca9`, head `b43e63ae1`. Gate (beside review): PASS (no perf). Reviewers: CON, MNT, SEC+PRF. Skipped: UX (no `macos/App/**`, strings, or error codes).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1 | CON | major | `docs/catalog-deletes.md:43` still teaches ReleaseFacets → DELETE → prepend; skill line 96 (named by STEP-6) unchanged, misses `releaseObservation` / `ReleaseObservation` | Fix now → F-2 | verified: line 43 text and line 96 list read at head |
| MNT-1 | MNT | major | Three new hand-rolled `entity action` change formatters beside six existing copies | Fix now → F-1 | same-pass cleanup; `rg 'EntityType ?\+ ?"[/ ]" ?\+' core` 9 hits in 7 packages, 3 added on this branch; `dbtest` does not depend on `deleteimpact` |
| CON-2 | CON | minor | `TestOwnedPlanShapes` "a cycle fails" passes on the missing row map, not the cycle | Fix now → F-3 | verified: `testRows()` declares only `test_values` |
| MNT-2 | MNT | minor | `appendLayoutTx` repeats `insertLayoutTx`'s create diff and pre-reads a row `ON CONFLICT DO NOTHING` already answers | Fix now → F-4 | small, agreed, reversible; behavior of D-11 kept; `sourcemetadata.go:291-294` and `:313-316` |
| MNT-3 | MNT | minor | `ReleaseOwner` / `releaseRow` take the entity string beside `kind`; could derive it via `effects.EntityOf` | To user | contradicts D-7's signature (`parent rowchange.Change`); raised at hand-off, loop not held for a minor |
| IMP-1 | orchestrator | minor | Map S20-04 scope entry ("Ships", "Changes") still names `ReleaseSnapshot`, `ReleaseOwned` and `eraseObservation` | Fix now → F-2 | implementer report; stale doc in a file this PR edits |

Nits (logged): `MNT-4 · core/database/observations/write.go:64 · Delete and releaseObservation read the Observation row twice` · `MNT-5 · {date,name,depiction}values RowMapTx · three identical bodies; note in docs/ideas/audit-row-maps.md` · `CON-3 · core/database/artifacts/artifacts_test.go AC-1.6 subtest · _ = second`

### Fix plan 1
**F-1 — One shared change formatter in `dbtest`** (from MNT-1)
Files: `core/database/dbtest/revision.go`; the tests at `sourcemetadata_test.go:4917`, `artifacts_test.go:54` and `:604`, `sourcecopy_test.go:730`, `evidencegraphs_test.go:1030`, `deleteimpact/release_test.go:511`, `sources_test.go:768` and `:1782`, `observations_test.go:1215`.
Do: add `dbtest.ChangeKinds(changes []rowchange.Change, entities ...string) []string` beside `EntityTypes`, shaped like `observations_test.go`'s `changeKinds` (no entities keeps every change), formatting `entity + " " + action` (one separator: space, as the plan's T-4 reads "source delete"). Move every copy onto it, rewriting the expected strings that used "/". `assertKinds` in `release_test.go` calls it (or goes, if the call sites read as well with `ChangeKinds` and a slices compare). A copy whose loop also filters on something other than entity keeps that filter and calls the formatter for the rest.
Check: `rg -n 'EntityType ?\+ ?"[/ ]" ?\+' core --type go` prints only the line inside `dbtest.ChangeKinds`; the touched packages' tests pass; scripts/lint.sh PASS.

**F-2 — Guides and map say what the code does** (from CON-1, IMP-1)
Files: `docs/catalog-deletes.md:43`, `.agents/skills/add-catalog-delete/SKILL.md:96`, `docs/deployment-plan/spike-20/deployment-plan.md` S20-04 scope entry ("Ships" and "Changes").
Do: catalog-deletes.md:43 — a `Delete` makes one release call: `ReleaseFacets` for a kind with no owned children, `ReleaseOwner` for a row that owns children, or the kind's own exported release (`ReleaseObservation`); the call returns the changes in order (facets, parent, owned rows) and deletes the parent, and the `Delete` writes them without deleting or prepending anything itself. SKILL.md:96 — add `releaseObservation` / `ReleaseObservation` (called by `releaseConnectionFacets` and `observations.Delete`) to the pairs. Map scope entry — name `releaseOwner` / `ReleaseOwner`, `ReleaseReplaced`, `releaseObservation` where it names `ReleaseSnapshot`, `ReleaseOwned` (as already gone) and `eraseObservation`.
Check: `rg -n "ReleaseSnapshot|eraseObservation" docs .agents .cursor` prints nothing outside this ship log, the plan and its review log; scripts/lint.sh PASS.

**F-3 — The cycle subtest fails on the cycle** (from CON-2)
Files: `core/database/deleteimpact/pragma_test.go` ("a cycle fails").
Failing test first: give the fixture a `test_parent` row entry (or assert a problem containing "cycles"); with `reaches` stubbed out locally the subtest must fail, then restore.
Check: `TestOwnedPlanShapes` passes; scripts/lint.sh PASS.

**F-4 — One layout create change, no pre-read** (from MNT-2)
Files: `core/database/sourcemetadata/sourcemetadata.go` (`insertLayoutTx`, `appendLayoutTx`).
Do: extract `layoutCreated(st, owner, l LayoutRow) rowchange.Change` building the create change from a stored row, used by both. In `appendLayoutTx` run `layoutAppend` first; `RowsAffected() == 0` returns nil; otherwise read the row back and return `layoutCreated`. D-11's behavior is unchanged.
Check: `TestOwnerTables`, `TestValueMarks`, `TestValueMarkChanges` and the AC-2 tests pass; scripts/lint.sh PASS.

Riding along (nit): CON-3 — `first := newArtifact(...); newArtifact(t, f.ID, "Second")`, drop `_ = second`.

## Round 1 — fix
Head `345c154c2`. Fast PASS (lint). F-1 to F-4 and CON-3 done. F-2 also renamed `eraseObservation` in the S19-23 plan (lines 94, 159); `app-audit.md` and map line 285 keep the old names as history.

## Round 2 — review
Gate: none beside it (step 8 runs the full gate). Reviewers: CON, MNT (each had a Fix-now major). Scope `b43e63ae1...345c154c2`.

- MNT-1: **Resolved** (MNT round 2: one formatter, `rg` prints only `dbtest/revision.go:62`).
- CON-1: **Not resolved** → CON-4.
- CON-2 (F-3): **Resolved** — read `pragma_test.go:265-273`; asserts a "cycles" problem, implementer saw it fail with `reaches` stubbed.
- MNT-2 (F-4): **Resolved** — read `sourcemetadata.go:291-321`; `layoutCreated` shared, pre-read replaced by `RowsAffected() == 0` over `ON CONFLICT DO NOTHING`.
- IMP-1 (F-2): **Resolved** — map S20-04 entry names the new functions.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-4 | CON | major | Rewritten `catalog-deletes.md:43` says every release call deletes the parent; `ReleaseFacets` does not | Fix now → F-5 | verified: `facets.go:74-77` "returns the audit changes to prepend"; subjects/properties/metadatafields `Delete` still run their own parent DELETE. Wording came from Fix plan 1's F-2 text. Small, agreed (the code settles it), reversible |

### Fix plan 2
**F-5 — The delete guide splits by release call** (from CON-4)
Files: `docs/catalog-deletes.md:43`.
Do: two cases. With `ReleaseFacets` (a kind with no owned children: Subject, Property, MetadataField), the `Delete` runs its own parent `DELETE` after the call and appends the parent's change after the returned facet changes. With `ReleaseOwner` (a row that owns children) or the kind's own exported release (`ReleaseObservation`), the call releases the facets, deletes the row and releases the owned rows, returning facets, parent, owned in that order, and the `Delete` writes them unchanged. Keep "It never hand-calls a per-table helper." Match `.cursor/rules/catalog-deletes.mdc:11` and `ReleaseFacets`'s comment (`facets.go:74-77`).
Check: the line names both cases; scripts/lint.sh PASS.

## Round 2 — fix
Head `ae294ea7d`. Fast PASS (lint). F-5 done (docs only). CON-4 **Resolved** — read `docs/catalog-deletes.md:43`: names the `ReleaseFacets` case (the `Delete` deletes the parent and appends its change) and the `ReleaseOwner` / `ReleaseObservation` case separately.

## Result
Full gate PASS at `ae294ea7d` (perf ran; main had not moved). Open: none · follow-ups: none · to user: MNT-3.

## Cost
Plan: 4,401 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 256k |
| 1 | CON | opus | 134k |
| 1 | MNT | opus | 99k |
| 1 | SEC+PRF | opus | 77k |
| 1 | implementer (fix) | sonnet | 95k |
| 2 | CON | opus | 61k |
| 2 | MNT | opus | 44k |
| 2 | implementer (fix) | sonnet | 64k |
| | **Total** | | **830k** |
