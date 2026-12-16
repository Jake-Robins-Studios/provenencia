# Ship log — S20-27 A relabel or a type change reports the Source pages it restates

**Plan:** [`S20-27-relabel-retype-reports-source-pages.md`](S20-27-relabel-retype-reports-source-pages.md) · **Branch:** `s20-27-relabel-retype-reports-source-pages` · **PR:** #1279
**State:** ready

## Round 0 — implement
Head `4110b4a98`. lint PASS. Report: three tests not listed in STEP-4 (`SourcePageModelTests.typeChangeClearsTheAddRowsTakenField`, `dateFlagFollowsRequirement`, `MetadataModelTests.submitEditSendsUnknownTextAndStalesSourcePages`) now script the engine's reported reads instead of relying on the removed mutations; version 0.85.1 → 0.85.2; map row line 135 (follow-up table) left untouched.

## Round 1 — review
Gate (beside review): PASS (no perf). Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers; none added). The first CON run stopped with no report and was replaced by a fresh one.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1 | CON | minor | D-7's `dateRequirement` union has no test | Fix now → F-2 | verified: no `dateRequirement` in `CatalogQueryRegistryTests.swift`; T-11 seeds `requirement` only |
| CON-2, MNT-1 | CON, MNT | minor | `boardVocabulary` doc still lists "a field's label" and says every board cache follows this one set | Fix now → F-1 | verified: `CatalogMutation.swift:266-268` unchanged above the two-case set |
| MNT-2 | MNT | minor | `TestTypeChangeNamesItsBoards` hand-rolls `sameIDs` | Fix now → F-3 | verified: `reads_resolve_test.go:395-407`; `sameIDs` at `evidence_handles_test.go:313`, same package |
| MNT-3 | MNT | minor | Third copy of the `c1`/`art-0` Citation-list fixture | Fix now → F-4 (same-pass cleanup) | verified: lines 1515, 1540, 1610 of `CatalogQueryRegistryTests.swift` |
| MNT-5 | MNT | nit | `CatalogQueryKey.swift:81` names `CatalogQueryDescriptor.invalidations(by:)`; it lives on `CatalogQueryRegistry` | Fix now → F-1 (stale comment in code this PR changed) | verified: `CatalogQueryRegistry.swift:145` |

SEC+PRF: no findings. UX: no findings.

Nits (logged): `MNT-4 · GenealogyStore.swift:1896-1900 · metadataFieldIds mixes reduce(into:) and flatMap(\.fieldIds)` · `CON-3 · CatalogQueryRegistryTests aRelabelStalesOnlyTheCitationListsThatShowIt · one list and two effect ids where the plan named lists g1 and g2; not in the Landed note`

### Fix plan 1
Round 2: no Fix-now blocker or major, so no reviewer goes back; the orchestrator reads the fix commits.

**F-1 — Stale comments** (from CON-2, MNT-1, MNT-5)
Files: `macos/App/Features/Workspace/Session/CatalogMutation.swift`, `macos/App/Features/Workspace/Session/CatalogQueryKey.swift`.
Do: rewrite the `boardVocabulary` doc to name only its two cases (a type's suggestions, a format's annotations, the edits the engine cannot report), and say a field rewrite and a type change reach the boards through their effects (`field_boards`, `source_boards`, `citation_boards`). In `CatalogQueryKey.swift:81` name `CatalogQueryRegistry.invalidations(by:)`.
Check: scripts/lint.sh PASS.

**F-2 — Test the `dateRequirement` union** (from CON-1)
Files: `macos/ProvenenciaTests/CatalogQueryRegistryTests.swift`. Skill: `add-swift-test`.
Failing test first: `aRelabelReachesAFieldNamedOnlyByTheDateRequirement`, beside T-11: seed `store.dateRequirementBySource["s1"]` with a needed requirement whose only alternative is field `fB`; warm `.sourceWorkspace(… "s1")`; apply `field_boards ["fB"]`; expect the page stale. Confirm it fails with the `.union(dateRequirement?.fieldIds ?? [])` line in `GenealogyStore.swift` removed, then restore the line.
Check: the test passes; scripts/lint.sh PASS.

**F-3 — Use `sameIDs`** (from MNT-2)
Files: `core/database/effects/reads_resolve_test.go`.
Do: replace the length check and nested loop in `TestTypeChangeNamesItsBoards` with `if !sameIDs(got, tc.graphs) { t.Fatalf("citation_boards: %x, want %x", got, tc.graphs) }`; drop the `bytes` import if it becomes unused.
Check: `scripts/test.sh go ./core/database/effects -run TestTypeChangeNamesItsBoards` passes; scripts/lint.sh PASS.

**F-4 — One Citation-list fixture** (from MNT-3)
Files: `macos/ProvenenciaTests/CatalogQueryRegistryTests.swift`.
Do: extract one private helper beside `seedStore` that seeds the `c1`/`CIT-1`/`art-0` Citation into `store.citationsByID` and warms and returns the `.citationsByArtifact(graphId: "g1", artifactId: "art-0")` handle; move `aRelabelStalesOnlyTheCitationListsThatShowIt`, `aRelabelReachesAFieldNamedOnlyAsAnOption` and `aFieldDeleteStalesTheBoardsThroughItsEffects` onto it. Keep each test's assertions.
Check: `grep -n 'id: "c1", ref: "CIT-1"' macos/ProvenenciaTests/CatalogQueryRegistryTests.swift` prints one line (the helper); the CatalogQueryRegistryTests suite passes; scripts/lint.sh PASS.

Also add CON-3's difference (T-9 uses one list and two effect ids) and F-2's test to the plan's Landed note.

## Round 1 — fix
Head `5ece4a863`. lint PASS. F-1 to F-4 done; F-2's test failed with the `dateRequirement` union removed and passes with it. F-2 and F-4 share commit `ed3993ae7` (same file). The plan's Landed note now names CON-3's difference and F-2's test.

## Round 2 — review
Gate: none beside it (step 8 runs the full gate). Reviewers: none (no Fix-now blocker or major). Orchestrator read the fix commits:
- CON-2, MNT-1, MNT-5: **Resolved** (`f324b2c4b`).
- CON-1: **Resolved**: `aRelabelReachesAFieldNamedOnlyByTheDateRequirement` (`ed3993ae7`).
- MNT-2: **Resolved**: `sameIDs` (`a063d4fdd`).
- MNT-3: **Resolved**: `warmedCitationList` helper; the fixture appears once (`ed3993ae7`).

## Result
Merged `origin/main` (docs only) at `54424173f`. Full gate PASS (perf included) at `54424173f` · open: none · follow-ups: none · to user: —

## Cost
Plan: 4,498 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 217k |
| 1 | CON (stopped with no report; replaced) | opus | 15k |
| 1 | SEC+PRF | opus | 68k |
| 1 | UX | opus | 67k |
| 1 | MNT | opus | 94k |
| 1 | CON | opus | 95k |
| 1 | implementer (fix) | sonnet | 79k |
| | **Total** | | **635k** |
