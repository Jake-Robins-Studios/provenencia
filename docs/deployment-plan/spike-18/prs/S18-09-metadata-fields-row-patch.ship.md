# Ship log — S18-09 The Metadata fields list uses the declared row patch

**Plan:** [`S18-09-metadata-fields-row-patch.md`](S18-09-metadata-fields-row-patch.md) · **Branch:** `s18-09-metadata-fields-row-patch` · **PR:** #1109
**State:** ready

## Round 0 — implement
Head `d0884cc4a`. Gate PASS (orchestrator run). Report deviations: main moved past `df46e8d` (S18-10 added `.evidenceGraph`; `.metadataField` slots after it in wire-key order); `MetadataModelTests.makeModel` applies `.sectionRoot(.metadata)` so writes reload a visible key; `aNonCreateSourceTypeMutationForAMissingRowAddsNothing` rewritten for the removed `appendsOn:` parameter; version bump 0.63.17 in its own commit; docs beyond the plan's list (`macos-client-patterns.md` rules 2 and 4, `add-workspace-place` Patch row, effects README, `catalog-query-layer.md`).

## Round 1 — review
Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers.py, all by path). UX and SEC+PRF: no findings.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1, MNT-1 | CON, MNT | major | Rule 4 of `macos-client-patterns.md` not updated for `metadataFieldRow()` / `createsRow` | Fix now → F-1 | verified: line 92 still says "`sourceRow()` … `sourceTypeRow()` …; both are"; DoD names rules 2 and 4 |
| MNT-2 | MNT | minor | Field-delete effects literal repeated 5× in `MetadataModelTests` | Fix now → F-2 | verified: 5 hits of `CatalogWriteEffectsDeleted(entity: .metadataField`, all added here; same-pass cleanup |

Nits (logged): `CON-2 · CatalogQueryRegistryTests.swift:542 · add a .citationsByArtifact key whose Citation lacks f1 to pin the negative case`

### Fix plan 1
**F-1 — Rule 4 names the field row patch and `createsRow`** (from CON-1, MNT-1)
Files: `docs/macos-client-patterns.md` (rule 4, line 92).
Do: in the create sentence add `metadataFieldRow()` (the row a `.createdMetadataField(field)` or `.updatedMetadataField(field)` carries); "both are" → "each is"; say the generic `CatalogQueryPatch.row` appends when `CatalogMutation.createsRow` is true, the one switch a new created-row list extends. Reuse the wording of the `add-workspace-place` Patch row (SKILL.md:62).
Check: `rg -n "metadataFieldRow|createsRow" docs/macos-client-patterns.md` matches rule 4; scripts/check-pr.sh PASS.

**F-2 — One field-delete effects helper in MetadataModelTests** (from MNT-2)
Files: `macos/ProvenenciaTests/MetadataModelTests.swift`.
Do: add a file-private `fieldDeleteEffects(_ id: String) -> CatalogWriteEffects` returning `CatalogWriteEffects(lists: [.sourceVocabulary], deleted: [CatalogWriteEffectsDeleted(entity: .metadataField, ids: [id])])`; call it from `aFieldWriteReadsTheListOnce`, `unusedUserFieldConfirmDeletes`, `unusedSeededFieldConfirmDeletes`, `confirmPendingImpactRemovesTheFieldClearsSelectionAndToasts`, `createAndDeleteCommitThroughWorkspaceNavigation`.
Check: `grep -c "CatalogWriteEffectsDeleted(entity: .metadataField" macos/ProvenenciaTests/MetadataModelTests.swift` prints 1; tests unchanged in behavior; scripts/check-pr.sh PASS.

## Round 1 — fix
Head `0f0523039`. Gate PASS. F-1 done, F-2 done. MNT-2: **Resolved** (orchestrator read: `fieldDeleteEffects(_:)` used at all 5 sites, grep count 1).

## Round 2 — review
Reviewers: CON (had Fix-now major CON-1). Scope: `d0884cc4a...0f0523039`.

CON-1: **Resolved** (rule 4 matches `metadataFieldRow()` and `createsRow` in code). MNT-2 re-read: tests unchanged in what they check. New blockers: none.

## Result
Merged `origin/main` (`43f79177a`, docs only) → head `744fca35e`, gate PASS · open: none · follow-ups: none · to user: —

## Cost
Plan: 3,467 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 166k |
| 1 | CON | opus | 88k |
| 1 | MNT | opus | 81k |
| 1 | UX | opus | 45k |
| 1 | SEC+PRF | opus | 58k |
| 1 fix | implementer | sonnet | 69k |
| 2 | CON | opus | 33k |
| | **Total** | | **540k** |
