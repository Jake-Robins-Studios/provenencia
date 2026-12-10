# S20-26 — plan review log

**Plan:** [`S20-26-deletes-creates-through-effects.md`](S20-26-deletes-creates-through-effects.md)
**Verdict:** pending round 2

## Round 1 (2026-12-10)

Reviewers: maintainability (fresh context), executability (fresh context). Lint: 0 errors, 0 warnings.

Maintainability verdict: Fits with changes. Executability verdict: Not ready.

| ID | Severity | Finding | Answer |
| --- | --- | --- | --- |
| M-1 | blocker | A fifth list knob (`FieldLists`) beside `ListsOnField`, `ListsOnCreateDelete`, `ListsOnDelete`; every other column-gated job on an entry is a `Path` | Fixed: D-2, D-3 — `Lists []ListPath`, `onCreate`/`onUpdate` guards; the four knobs and their `validate` rules go |
| M-2 | blocker | `deletedArtifacts()` and `removeArtifacts(ids:)` duplicate `deletedRows` for one page | Fixed: D-5 — one `deletedRows` over `CatalogRemovableRows`; the Source page conforms |
| M-3 | blocker | The note delete keeps its id-only client write while the Artifact delete moves to effects | Fixed: D-1, D-8 — `source_notes` reports `Deleted`; `.deletedNote` goes |
| M-4 | blocker | The Sources list still reads a deleted Source to drop it | Fixed: D-7 — `.deletedRows([CatalogSource].self, of: .source)` and an excluding merge; T-11 |
| M-5 | major | `.excludingDeleted` is a one-purpose slot | Fixed: D-6 — `.excluding(base, minus)` |
| M-6 | major | `add-workspace-place` Refresh and Patch rows go stale | Fixed: STEP-7 |
| M-7 | minor | Where the protocol and conformances live | Fixed: Codebase fit (own file, as `CatalogLastUpdated.swift`) |
| X-1 | blocker | `WorkspaceSessionTests` uses `.createdSource` and `.deletedNote`; the plan omits it | Fixed: STEP-4, STEP-5 name both tests and their rewrite |
| X-2 | major | List order and dedupe in `Resolve` unstated | Fixed: D-4 |
| X-3 | major | `TestPropertyUsageList` not addressed | Fixed: STEP-2 folds its rows into `TestResolveLists` |
| X-4 | major | An update with empty Fields | Fixed: Edges → Assumptions |
| X-5 | major | `removeRows` return value for `CatalogListRows` | Fixed: Codebase fit |
| X-6 | major | Test edits not enumerated | Fixed: STEP-4, STEP-5 |
| X-7 | minor | `catalog-caches.md` has no `.createdSource` sentence to edit | Fixed: STEP-7 adds the rule sentence instead |
| X-8 | minor | `macos-client-patterns.md` clause unnamed | Fixed: STEP-7 (line 90) |
| X-9 | minor | T-2 fixtures unnamed | Fixed: T-2 |
| X-10 | minor | Swift checks cannot run on Linux | Declined: the implementer runs on macOS (`scripts/test.sh swift`); the orchestrator's gate runs Xcode |
| X-11 | minor | STEP-3 dense | Fixed: split into STEP-3 (lists) and STEP-4 (page) |
| X-12 | minor | No hidden-list case | Fixed: T-8, AC-3.3 |

### Writer's own calls

- The map said `.sourceRow()` goes; a rename (`.updatedSource`) reports no read the Sources list follows, so only `.createdSource` goes. Map row, Batch 9 rule two and the scope entry corrected in the planning commit (D-9).
- `FakeStore.nextSourceID` as a scripted id, after `nextArtifactID` (D-10).
- Lists as column paths, per the user's stored preference for rules-based registries over one-off knobs (D-2).
- Scope grew: note deletes and Source deletes now leave the cache through effects (D-7, D-8).

## Cost

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | ~155k |
| 1 | executability | sonnet | ~155k |
