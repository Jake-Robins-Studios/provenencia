# Review — S18-11 Property usage counts are their own key

**Verdict:** Fits with changes — Ready with changes. No blocker open.
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
- M-1's follow-on: should Source types and metadata fields move onto the used-by key too? Recommended: not planned. **Answered** (user, 2026-12-02): not planned. Plan §3 Out.

## Writer's own calls
- D-3: term writes report `property_usage` on every change, label edits included, since an `Effect` has one `Lists` narrowing.
- D-6: the "Used on" row shows no value before the first count arrives; a missing id reads 0; a failed reload keeps the last value.
- D-2: `UsedByAll` accepts only vocab-bucket kinds.
- D-6: the inspector keeps the last counts after a failed reload.
- Version bump minor (new RPC), per `docs/versioning.md`.

## Round 1

### M-1 · blocker · The count read is built for Property only, though the used-by machinery already works for any kind
Plan made a Property-only Go func, FFI method, store method and key. `deleteimpact` (`InboundTotals`, `UsedBy`, `ParseKind`, `tableByKind`) and `GetDeleteImpact` already take a kind.
**Answer:** Fixed — §6 Codebase fit: `deleteimpact.UsedByAll(c, kind)`, `GetUsedBy { project_dir, kind }` in `delete_impact.go`, `getUsedBy(projectDir:kind:)`, key `.usedBy(project:kind:)` with a `CatalogUsedByKind` registry and an `ownId`-matching refresh (`applyHiddenPolicy(followsUsageOf:)`, T-9). Moving the other two lists went To user (answered: not planned).

### M-2 · blocker · D-7 re-points the fake's leftover delete rule onto a new seed
**Answer:** Fixed — D-7 and Deletes: both `property.usedBy` reads go with no replacement; the fake's counts are data only. The in-use test already seeds Observations, so its impact group stands; its agreement line reads the new key.

### M-3 · major · `CatalogVocabularyRow.usedBy` missed
**Answer:** Fixed — §4 Swift row, D-4, Deletes, STEP-3.

### M-4 · major · Skill and client-patterns doc still teach the in-row count
**Answer:** Fixed — STEP-6 rewrites `docs/macos-client-patterns.md` line 143 and `add-workspace-place/SKILL.md` lines 113–116.

### M-5 · minor · Four names for one concept
**Answer:** Fixed — used-by throughout (`UsedByAll`, `GetUsedBy`, `.usedBy`, `usedBy(propertyID:)`); "usage" kept for the effect list.

### M-6 · minor · Written once
**Answer:** Fixed — D-4 points at Deletes; the "only reader" row now says "in app code" and names the protocol.

### X-1 · blocker · Proto and Xcode checks cannot run here
**Answer:** Fixed — the implementer works on a Mac (`scripts/check-pr.sh` `xcode-test` is macOS-only); §6 FFI says so, STEP-3/4/5 give exact `xcodebuild` commands with `-only-testing:`, and a Stop condition covers missing tools.

### X-2 · major · Version bump contradicts `docs/versioning.md`
**Answer:** Fixed — minor (new RPC).

### X-3 · major · Docs comments row half false
**Answer:** Fixed — `EvidenceGraphSnapshot.swift` dropped; `CatalogQueryRegistry.swift` arm comment, `CatalogQueryRegistryTests.swift` 1160 and 1735 added.

### X-4 · major · Which tests seed `usedBy` on `CatalogProperty`
**Answer:** Fixed — STEP-3 names `PropertiesModelTests` `nameProperty`, `userProperty`, `WorkspaceSessionTests` near line 1880, and says Source type and field `usedBy` stays.

### X-5 · major · T-2 rows and shape
**Answer:** Fixed — T-2 gives `Fields: {"label": …}` and a `wantList` column.

### X-6 · minor · Open choices
**Answer:** Fixed — Go core gives the `string(id)` → `UUIDString` mapping; FFI says map order and T-3 asserts by id; macOS gives `usedByKey(for:)` and observation; Codebase fit places the key case after `.propertiesWorkspace`.

### X-7 · minor · Stale map after a failed reload
**Answer:** Fixed — D-6: the last value stays.

## Round 2

### X-1 · blocker · STEP-3 and STEP-4 checks cannot compile as ordered
**Answer:** Fixed — `CatalogProperty.usedBy`, `mapProperty`'s `usedBy:` and the fake's reads move to STEP-5 with the view and its tests; STEP-3 adds only.

### X-2 · minor · `userProperty(usedBy:)` has a second caller
**Answer:** Fixed — STEP-5 names both tests.

### X-3 · minor · STEP-6 doc wording
**Answer:** Fixed — STEP-6 gives the sentence for both spots and the line-63 rewrite.

### X-4 · minor · Version target and step
**Answer:** Fixed — 0.64.0 in the header, STEP-6 and the DoD.

### X-5 · minor · Refresh constructor trap
**Answer:** Fixed by M-7: the existing catalog-wide constructor gains a filter, so no row-id helper is involved.

### M-7 · blocker · A second constructor for a catalog-wide slot
**Answer:** Fixed — D-8: `applyHiddenPolicyOnAny(follows:where:)` (default all) returns `nil`/`[]`; the sibling is gone; STEP-4 updates its doc and the `CatalogQueryFollows` `case list` doc; STEP-6 updates `add-workspace-place/SKILL.md` line 63.

### M-8 · blocker · `CatalogUsedByKind` is wire vocabulary with no parity row
**Answer:** Fixed — enum moved to `CatalogMutation.swift`; the store takes the enum; T-11 `TestSwiftUsedByKindsAreVocabKinds` pins each case to a vocab-bucket `catalogmodel.Kind`; `macos-client.mdc` listed under Rules that bind.

### Note · Next adds contradicted Out
**Answer:** Fixed — Next adds says none named.

### Note · Growth past 10%
**Answer:** Trimmed from 4,168 to 3,916 words (Current state test and docs rows point at §8 and STEP-6; Decisions and Design shortened). Still 17% over round 1: the remainder is the content the four round-1/round-2 blockers required (kind registry, refresh filter, parity test, step reorder). Under the 4,500 budget.

## Cost
Plan: 3,354 words at round 1, 4,168 after round 2's fixes, 3,916 after trimming at the verdict (17% growth, from blocker fixes; under the 4,500 budget).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 133k |
| 1 | executability | sonnet | 123k |
| 2 | maintainability | opus | 127k |
| 2 | executability | sonnet | 129k |
