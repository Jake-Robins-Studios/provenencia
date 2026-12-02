# Review — S18-09 The Metadata fields list uses the declared row patch

**Verdict:** Fits with changes — Ready with changes (every finding answered; no blocker open)
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user

- M-1: retire `.deletedMetadataField` in this PR, now that the engine reports the delete, though the map's "Not this PR" line deferred it? Recommended yes. **Answered (user, 2026-12-02): retire it here.** The map's scope entry is narrowed to the relabel.

## Writer's own calls

- D-1: the edit mutation carries the row (`.updatedMetadataField(CatalogMetadataField)`) instead of a second apply.
- D-2: the delete row leaves through the engine's `Deleted` effect (a one-line Go registry change in a PR the map calls Swift), not a Swift-only patch on the mutation.
- D-3: the `source_vocabulary` reload after a field's own write stays (one read per write).
- D-6: `listMetadataFields` joins `FakeScript`; `listMetadataFieldsError` goes.

## Round 1

### M-1 · blocker · After STEP-1 a field delete is reported twice: effects and `.deletedMetadataField`
`.deletedMetadataField` feeds only `boardVocabulary`; `.sourceWorkspace` and `.citationsByArtifact` invalidate `.allCached` and never read its id. Once the engine reports `Deleted`, the mutation repeats the effects (Known trap Q14). Better: a refresh on `.deleted(.metadataField)` for both keys; retire the mutation, its kind, its `boardVocabulary` member and `invalidationKind` arm; the delete applies its effects alone.
**Answer:** To user → answered "retire it here" (2026-12-02). Fixed — D-4 rewritten; Codebase fit adds `applyHiddenPolicyOnAny(deleted:)` and `followsDeletedFields`; Deletes, STEP-2, STEP-3, STEP-4, AC-2.3, T-5, sweep and Stop conditions updated; map scope entry narrowed. Checked: `WorkspaceSession.revalidatedKeys` reads a nil id set on any slot as any id, so reach equals `.allCached`.

### M-2 · major · A third `patchedX` / `xRow()` / `appendsOn` copy
`sourceRow()` and `sourceTypeRow()` each hand-write an `appendsOn` `if case` closure.
**Answer:** Fixed — `CatalogMutation.createsRow` *(new)* replaces `row`'s `appendsOn` parameter; both existing callers move (Codebase fit, Deletes, STEP-3).

### M-3 · minor · The idea note goes stale
**Answer:** Fixed — STEP-5 updates `docs/ideas/catalog-query-layer.md`.

### M-4 · minor · D-3 mislabels `ListsOnDelete`; the zero-read route is not logged
**Answer:** Fixed — D-3's Rejected cell says why `ListsOnDelete` does not fit; the format-write route is an Out row homed in the idea note.

### M-5 · nit · "Next adds" names an unrecorded future
**Answer:** Fixed — sentence replaced.

### X-1 · blocker · STEP-3's check names a test that does not exist
**Answer:** Fixed — `applyFieldCRUDInvalidatesMetadataList` (`:993`) in Codebase fit and STEP-3.

### X-2 · major · Navigation test's deleted id is created at runtime
**Answer:** Fixed — STEP-4: read it from `model.fields.first?.id` after `submit()`.

### X-3 · major · Other tests on the delete path are not listed
**Answer:** Fixed — checked: the four named tests are every successful `confirmPendingImpact()` in `MetadataModelTests` (`:409`, `:423`, `:503`, `:596`); STEP-4 says so, and that creates and edits need no seeded effects.

### X-4 · major · T-1's fixture is open
**Answer:** Fixed — STEP-1 names `id16(6)`, the field map and the row name.

### X-5 · major · Placement of `script.enter` in the fake
**Answer:** Fixed — STEP-4 spells out the method body.

### X-6 · major · T-3's per-step count and "shows" are open
**Answer:** Fixed — T-3 measures `before` per write and asserts on `model.fields` before `settle`.

### X-7 · minor · In-code doc comments the PR makes false
**Answer:** Fixed — STEP-2 rewrites the `.updatedMetadataField` comment; STEP-3 the descriptor comments; STEP-4 deletes the fake's doc line.

### X-8 · minor · Create during the first load
**Answer:** Fixed — Edges/Neighbors: no guard; the restarted load brings the row, the page shows loading meanwhile.

### X-9 · minor · Header says Draft
**Answer:** Fixed at the verdict.

## Round 2

### M-6 · blocker · `applyHiddenPolicyOnAny(deleted:)` adds a second "any id" path for a row slot
The M-1 fix added a constructor that revalidates on any id of a row slot, which `applyHiddenPolicyOnAny(follows:)` refuses by design. Both board values already hold the field ids (`CatalogSourceWorkspace.metadata`/`artifactMetadata`/`graphMetadata`, `CatalogListedCitation.metadata`); follow them through `applyHiddenPolicy(followsValue:ids:)`.
**Answer:** Fixed — D-4, Codebase fit (`CatalogSourceWorkspace.metadataFieldIds` *(new)* replaces the constructor and the static), STEP-3, AC-2.3 and T-5 (a page without the field stays fresh). Checked: a deletable field has no value rows and no format naming it (`deleteimpact` refuses both; `formatrefs.go` over-refuses on a token), so it reaches a board only as a suggested `CatalogMetadataEntry`; a Stop condition covers any other place a field id could sit.

### X-1 · blocker · The log said the map scope entry was narrowed; it was not
**Answer:** Fixed — map row (now "Go and Swift", plan link, Planned), Ships line and Not-this-PR line edited in this commit.

### X-2 · major · STEP-3's Files omits files it edits; `createsRow` has no home
**Answer:** Fixed — STEP-3 Files and the `createsRow` placement.

### X-3 · major · Three test edits leave a choice
**Answer:** Fixed — STEP-2 says what happens at `:260`, `:1018` and `:1146–1150`.

### X-4 · minor · Fixture helper and deleted-id literals
**Answer:** Fixed — `catalogMetadataField` named; ids per test; the effects shape points at `SourceTypePageModelTests.swift:191`.

### X-5 · minor · Order of the new refresh; pinned `refreshes` test
**Answer:** Fixed — appended last; the `.citationsByArtifact` pin at `:1166` is updated in STEP-3. `.sourceWorkspace` has no such pin.

### X-6 · minor · check-plan-docs warning; `completed.md` path
**Answer:** Fixed — the map links the plan; STEP-5 gives the full `completed.md` path.

## Cost

Plan: 2,725 words at round 1, 3,467 at the verdict (+27%). The growth is M-1's added scope, which the user chose, and the round-2 test detail. It stays under the 4,500 budget, so I did not trim.

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 145k |
| 1 | executability | sonnet | — |
| 2 | maintainability | opus | — |
| 2 | executability | sonnet | 146k |
