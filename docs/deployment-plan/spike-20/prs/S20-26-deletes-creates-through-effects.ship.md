# Ship log — S20-26 Deletes and creates reach the cache through their effects

**Plan:** [`S20-26-deletes-creates-through-effects.md`](S20-26-deletes-creates-through-effects.md) · **Branch:** `s20-26-deletes-creates-through-effects` · **PR:** #1250
**State:** ready

## Round 0 — implement
Head `2a318c735`. Lint PASS. Report deviations: version bump 0.81.1→0.81.2 (main was 0.81.1); `deletedRows` takes `Rows: CatalogRemovableRows & Sendable` (Swift rejects a Sendable-dependent Array conformance) and `removeRows(of:ids:)` takes a `Set<String>`; `TestPropertyUsageList` lived in `registry_completeness_test.go`, rows moved into `TestResolveLists`; eight unnamed Swift tests updated because they pinned removed mutations (assertions kept); `core/version.go` bump in commit 1, pbxproj in commit 2. No stop condition hit.

## Round 1 — review
Gate (beside review): FAIL xcode-test → GATE-1..4. Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers: all RUN). UX: no findings.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| GATE-1 | gate | blocker | `MetadataModelTests.aFieldWriteReadsTheListOnce` fails: `reads() == before + 1` (lines 278, 288, 298) | Fix now → F-1 | gate output |
| GATE-2 | gate | blocker | `SourceTypesModelTests.addingATypeReloadsFromItsEffects` fails: `fieldsHandle.value?.map(\.id) == ["f9"]` (line 191) | Fix now → F-1 | gate output |
| GATE-3 | gate | blocker | `SourceTypePageModelTests.aSaveWithNoEffectsReloadsNothing` fails: `fieldsHandle?.value?.map(\.id) == ["f9"]` (line 287) | Fix now → F-1 | gate output |
| GATE-4 | gate | blocker | `EvidenceGraphKeyRoutingHostedTests.theCanvasKeysMoveAndOpenTheSelectedCard` fails: `Expectation failed: ready` (line 105), after 12.5 s with four reviewers loading the Mac | Fix now → F-2 | gate output; may be load, diagnose once |
| MNT-1 | MNT | blocker | `onAction` duplicates `onDelete`'s body in `path.go` | Fix now → F-3 | verified: `path.go:352-362` and `:376-386` same body |
| PRF-1 | PRF | major | `appendIDs` rebuilds its `seen` map per change; a cascade delete of N Observations now costs O(N²) in `Resolve` | Fix now → F-4 | verified: `resolve.go:126`, `:224`; reviewer measured 5,000 ids ≈ 1 s |
| MNT-2 | MNT | minor | `union(onCreateDelete(self()), onField(col, self()))` written four times, twice in `sources` | Fix now → F-3 | same-pass cleanup; `registry.go:383-384, 460, 574` |
| CON-1 | CON | minor | `ListSourceVocabulary` and `ListMetadataFieldUsage` doc comments describe the old rule | Fix now → F-5 | verified: `registry.go:116-128`; plan §6 asked for it |

Nits (logged): `MNT-3 · core/database/effects/registry.go:697-703,744-755 · add list paths to paths() so the shared check loop covers them` · `MNT-4 · CatalogRemovableRows.swift:3 · rewrap doc comment` · `CON-2 · CatalogListMergeTests.swift:302 · add a present+absent id case` · `CON-3 · add-workspace-place/SKILL.md:185 · name the format-write exception`

### Fix plan 1

**F-1 — The three Source-vocabulary Swift tests pin the fields list following `source_vocabulary`** (from GATE-1, GATE-2, GATE-3)
Files: `macos/ProvenenciaTests/MetadataModelTests.swift:278-298`, `SourceTypesModelTests.swift:191`, `SourceTypePageModelTests.swift:287`. Skill: `add-swift-test`.
Failing test first: already red in the gate — `scripts/test.sh swift -only-testing:ProvenenciaTests/MetadataModelTests/aFieldWriteReadsTheListOnce` (and the other two).
Do: for each, decide from the plan whether the test pins behavior the plan removes (the Metadata fields list no longer follows `source_vocabulary`; field writes reach it through their row mutation). If so, change the expectation to the planned behavior and keep the test's intent (say in the test what now carries the row). If the planned behavior is not what the code does (e.g. a field write now reads nothing where the plan says it reads once), fix the code instead. Report which, per test.
Check: the three tests pass; scripts/lint.sh PASS.

**F-2 — `theCanvasKeysMoveAndOpenTheSelectedCard` never got `ready`** (from GATE-4)
Files: `macos/ProvenenciaTests/EvidenceGraphKeyRoutingHostedTests.swift:102-105`.
Do: run it alone on this head. If it passes alone and on base `84d5703`, it is load-timing: report "Not reproduced" with the output (one try at the cause, no repeat runs). If it fails alone, find what this PR changed in how the graph loads (e.g. `CatalogEvidenceGraphWrite.swift`, the Evidence graph `deletedRows` path) and fix the cause.
Check: the test passes alone; scripts/lint.sh PASS.

**F-3 — One action guard and one named list guard in `effects`** (from MNT-1, MNT-2)
Files: `core/database/effects/path.go`, `core/database/effects/registry.go`.
Do: `func onDelete(inner Path) Path { return onAction(rowchange.ActionDelete, inner) }`; put the shared doc comment on `onAction`. Add `onCreateDeleteOrField(col string, inner Path) Path` beside `onCreateDelete` (doc: an update moves the list only through `col`) and use it at all four sites (`sources` ListCounts and ListSourceTypeUsage, `observations` `property_id`, `canonical_entities` `merged_into_id`). Grep `union(onCreateDelete(` must print nothing outside the new helper.
Check: `scripts/test.sh go ./core/database/effects` passes; scripts/lint.sh PASS.

**F-4 — `Resolve` deduplicates each accumulator in one pass** (from PRF-1)
Files: `core/database/effects/resolve.go`, a test in `core/database/effects`.
Failing test first: a count test (use `perftest`/workcount if the package has one, else count map inserts through an injectable counter or assert linear work another deterministic way — no wall-clock) that resolves N and 4N Observation delete changes and fails on quadratic growth.
Do: replace `appendIDs`' per-call rebuild with a small accumulator type (`ids [][]byte`, `seen map[string]struct{}`, `add(ids)`) kept for the whole `Resolve` loop; use it for `deleted[entity]` and the other `appendIDs`/`appendPath` accumulators (`reads`, `search`, `EvidenceGraphs`, `inReply`/`notInReply`, the `set.*` paths). Keep output order and the 16-byte filter unchanged.
Check: the new test passes; `scripts/test.sh go ./core/database/effects ./api/ffi/handlers` passes; scripts/lint.sh PASS.

**F-5 — Go doc comments on the two moved lists** (from CON-1)
Files: `core/database/effects/registry.go:116-128`.
Do: `ListSourceVocabulary`: reported for a Source type create, a write of `label`, `description` or `icon_key`, or a metadata field write (a type delete reports Deleted and `metadata_field_usage`). `ListMetadataFieldUsage`: add "or a Source type's `citation_full`, `citation_short` or `citation_list` was written". Reuse the README sentence's wording.
Check: scripts/lint.sh PASS.

## Round 1 — fix
Head `497a3852e`. Lint PASS. F-1, F-3, F-4, F-5 done; F-2 not reproduced (`theCanvasKeysMoveAndOpenTheSelectedCard` passed alone in 0.457 s on this head; load timing; dropped GATE-4 as Rejected). F-4 test counts allocations (`testing.AllocsPerRun`, 500 vs 2,000 deletes, ratio ≤ 6); was 13.9× before the fix. F-3 and F-5 share commit `05786a1e5`.

Resolved by orchestrator read: GATE-1..3 (test-only, expectations follow D-11/AC-4.7), CON-1 (comments now match README). Note: `aFieldWriteReadsTheListOnce` now asserts zero reads; its name contradicts its body → small fix in Fix plan 2.

## Round 2 — review
Gate: none beside it (step 8 runs the full gate). Reviewers: MNT (MNT-1 blocker), SEC+PRF (PRF-1 major). Scope `2a318c735...497a3852e`.

Round-1 status: MNT-1 Resolved (reviewer). PRF-1 Resolved (reviewer; `idSet` in `resolve.go`, `PatchedEvidenceGraphs` filter now a map lookup). MNT-2 Resolved (one `union(onCreateDelete(` match, inside `onCreateDeleteOrField`). CON-1 Resolved (orchestrator read). SEC+PRF: no new findings.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-5 | MNT | blocker | `TestResolveCascadeDeleteIsLinear` hand-rolls an `AllocsPerRun` ratio (> 6) instead of a `workcount.Counter` read by `perftest.Linear` | Fix now → F-6 | verified: `.cursor/rules/go-tests.mdc:62` names `workcount` + `perftest.Linear`; `perftest.go:261` |
| MNT-6 (+ orchestrator note) | MNT | minor | `aFieldWriteReadsTheListOnce` asserts zero reads; `aSaveWithNoEffectsReloadsNothing`'s doc says it reloads the types list but not the fields list, which no longer matches | Fix now → F-7 | small, agreed, test-only |

### Fix plan 2

**F-6 — The `Resolve` growth guard uses `workcount` and `perftest.Linear`** (from MNT-5)
Files: `core/database/effects/resolve.go`, `core/database/effects/resolve_linear_test.go`. Rule: `.cursor/rules/go-tests.mdc` (the algorithm-guard bullet).
Failing test first: point the new `perftest.Linear` test at the counter before wiring `Add` — it fails with "no … counted" (counter misses the work); then wire it.
Do: add a package `workcount.Counter` in `effects` (follow `graphcache.NodesBuilt` / `promotealign.ProfilesMade` for naming and placement), counted once per id `idSet.add` inspects. Replace the test body with `perftest.Linear(t, "Resolve over Observation deletes", effects.<Counter>, func(n int) { … Resolve(tx, deletes(n)) … }, 2000)`, keeping the `len(set.Deleted[0].IDs) == n` assert. Drop the `AllocsPerRun` ratio.
Check: `scripts/test.sh go ./core/database/effects` passes; scripts/lint.sh PASS.

**F-7 — Two Swift test names and docs say what the tests now assert** (from MNT-6)
Files: `macos/ProvenenciaTests/MetadataModelTests.swift` (`aFieldWriteReadsTheListOnce`), `macos/ProvenenciaTests/SourceTypePageModelTests.swift:263-265` (`aSaveWithNoEffectsReloadsNothing`).
Do: rename `aFieldWriteReadsTheListOnce` to say a field write shows without reading the list (e.g. `aFieldWriteShowsWithoutAListRead`) and tidy its doc ("read the field list no time" → "without a read of the field list"). Rewrite `aSaveWithNoEffectsReloadsNothing`'s doc so it matches its body (no effects: no reload; `source_vocabulary`: types list reloads, fields list stays). Update any doc or plan line that names the old test name (`rg aFieldWriteReadsTheListOnce`).
Check: both tests pass through `scripts/test.sh swift -only-testing:…`; scripts/lint.sh PASS.

## Round 2 — fix
Head `46cae48bd`. Lint PASS. F-6: `effects.IDsChecked` (`workcount`), counted per id `idSet.add` inspects; `TestResolveCascadeDeleteIsLinear` uses `perftest.Linear` at n=2000 (red with the counter unwired, green wired). F-7: `aFieldWriteReadsTheListOnce` → `aFieldWriteShowsWithoutAListRead`; `aSaveWithNoEffectsReloadsNothing` doc matches its body. MNT-5, MNT-6 Resolved (orchestrator read of the report and commit; no third round).

## Finish
Merged `origin/main` @ `6ef7ee4a1` (docs only, no conflicts) → `1b0c95502`. Full gate PASS at `1b0c95502` (go-perf ran; all budgets met).

## Result
Gate PASS · open: none · follow-ups: none · to user: —

## Cost
Plan: 5,307 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 309k |
| 1 | CON | opus | 179k |
| 1 | MNT | opus | 99k |
| 1 | UX | opus | 63k |
| 1 | SEC+PRF | opus | 88k |
| 1 | implementer (fix) | sonnet | 101k |
| 2 | MNT | opus | 48k |
| 2 | SEC+PRF | opus | 42k |
| 2 | implementer (fix) | sonnet | 75k |
