# Ship log — S17-09 Organizations list

**Plan:** [`S17-09-organizations-list.md`](S17-09-organizations-list.md) · **Branch:** `s17-09-organizations-list` (stacked on `s17-08-organization-page` @ `cac99cb79`) · **PR:** #1135
**State:** ready

## Round 0 — implement
Head `eb7ea56d7`. Gate PASS (orchestrator run, `--base cac99cb79`). Report deviations: version 0.69.0 → 0.70.0; `CatalogConclusionSummary` is `Identifiable` (for `FakeStore.filtered`); each Swift `map…Summary` reads `list_key` itself; `listKeyProto` nil when `Ref` is empty; `List` with no ids lists every row (old `ListPersonsOf(nil)` assertion dropped; Swift `GoStore` still returns `[]` for an empty id list); retired `List*` callers in tests read through `conclusionsummariestest.ListOf`; extra Swift test `organizationsListMergesAPromotedRow`; sweep reworded `docs/catalog-caches.md`, `.cursor/rules/swift-tests.mdc`, `add-audit-scope/SKILL.md`. T-2 at Scale: W6 19 µs, slowest W4 708 µs vs 30 ms ceiling.

## Round 1 — review
Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers: all RUN).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-1 | MNT | major | `conclusionList(kind:row:primaryKind:)` takes row type and kind separately; a mismatched pair compiles and shows an empty list | To user → Rejected (user, 2026-12-04: the Conclusion pages will diverge; keep cross-kind abstraction light; D-4 stands) | verified: `CatalogQueryRegistry.swift:544-552` states the kind twice; `CatalogConclusionRow` has no kind member. D-4 names the three-argument call, so the two-argument form contradicts a Decision's letter |
| MNT-2 | MNT | major | Per-kind test lists left in `inputs_test.go` and `export_test.go`, skipping Organizations (with CON-3, CON-2, MNT-5) | Fix now → F-1 (same-pass cleanup) | verified: `inputs_test.go:340-342` three hand entries named for deleted functions; `export_test.go:18-40` three copies of one function |
| MNT-3 | MNT | major | No skill says Conclude sidebar rows come from `primaryKind` or that lists use `conclusionList` | Fix now → F-2 | verified: `rg "conclusionList\|CatalogConclusionRow" .agents .cursor` finds nothing; `add-workspace-location` §2 still says "sidebar item" |
| CON-1 | CON | minor | Registry tests listing every Conclusion list kind name only three | Fix now → F-3 | verified: `CatalogQueryRegistryTests.swift:607` and the reviewer's other lines; `rg organizationsList` there finds nothing |
| MNT-4 | MNT | minor | Four identical `set` closures in `readerByKind` | Fix now → F-4 (small, reversible) | verified: `compose.go:385-406` |

UX: clean (OL-1 – OL-6 match). SEC+PRF: clean (unknown kind is `ErrUnknownKind`; at Scale W6 19.2 µs, W4 708 µs vs 30 ms).

Nits (logged): `MNT-6/CON-4 · core/database/promotealign/listmerge_test.go:26-27 · rewrap the decided: comment` (rides F-1 since that file area is touched only if cheap). CON-2/MNT-5 and CON-3 fold into F-1.

Outside lens (CON): `TestCraftedLifeOwners` hit Go's 600 s timeout when `conclusionsummaries` ran beside `api/ffi`; untouched by this PR; the gate runs clean. S17-08's implementer saw the same for `promotealign` under concurrent Xcode builds. Logged, no action.

### Fix plan 1

**F-1 — Conclusion-list tests loop over the kinds** (from MNT-2, CON-2, CON-3, MNT-5, MNT-6)
Files: `core/database/conclusionsummaries/inputs_test.go`, `export_test.go`, `conclusionsummaries_test.go`, `placeentries_test.go`, `core/database/promotealign/listmerge_test.go`.
Do: `TestListsRecordNoInputs` loops over `conclusionsummariestest.Kinds` calling `List(f.C, kind, nil)` (subtest or map entry named for the kind), keeping `ByIDs` as its own entry. Replace `ListPersonsQueryCount`, `ListEventsQueryCount`, `ListPlacesQueryCount` with one `ListQueryCount(c *database.Catalog, kind string) (int, error)`; point every caller at it (`conclusionsummaries_test.go`, `placeentries_test.go`). Rename `TestListPersonsOf`/`TestListEventsOf`/`TestListPlacesOf` to name what they test (e.g. `TestListOfIDs/<kind>`), folding them into one table test if they share shape. Rewrap the `decided:` comment in `listmerge_test.go` to the file's width.
Check: `rg -n "ListPersonsQueryCount|ListEventsQueryCount|ListPlacesQueryCount|\"ListPersons\"|TestListPersonsOf" core` prints nothing; scripts/check-pr.sh PASS.

**F-2 — Guidance names how a Conclude section and list are added** (from MNT-3)
Files: `.agents/skills/add-workspace-location/SKILL.md` §2, `.agents/skills/add-workspace-place/SKILL.md` (~line 183), `.agents/skills/add-seeded-vocabulary/SKILL.md` ("Adding a primary kind").
Do: §2: a Conclude section's sidebar row comes from its `WorkspaceSection.primaryKind` arm; add no hand-written sidebar item. In `add-workspace-place` beside line 183, and as one row in `add-seeded-vocabulary`'s "Adding a primary kind" table: a Conclusion list is a `CatalogQueryKey` case whose descriptor is `.conclusionList(…)`, its row conforms to `CatalogConclusionRow` in `CatalogListMerge.swift`, its view is a `ConclusionListKind` declaring `primaryKind`, and Go needs only the `readerByKind` entry.
Check: `rg -n "conclusionList|CatalogConclusionRow" .agents` finds both skills; scripts/check-pr.sh PASS.

**F-3 — Registry tests cover the Organizations list** (from CON-1)
Files: `macos/ProvenenciaTests/CatalogQueryRegistryTests.swift`.
Do: add `.organizationsList` to `lastUpdatedPatchesAreDeclaredOnTheFourLists` (rename for the Conclusion lists plus Sources, not a count), the refreshes loop (~1191) and `noMutationReachesAConclusionKey` (~1959); add an `"organizationsList"` key seeded with `CatalogListRows<CatalogOrganizationSummary>()` to `warmedVocabularySession` and to the "property vocabulary" `reached` set. Prefer one shared array of the four Conclusion list keys in the test file over four hand lists.
Check: `rg -n organizationsList macos/ProvenenciaTests/CatalogQueryRegistryTests.swift` finds each test; scripts/check-pr.sh PASS.

**F-4 — A summary sets its own list fields** (from MNT-4)
Files: `core/database/conclusionsummaries/compose.go` and the four summary types' files (beside `RowListKey`).
Do: add an unexported `withList(ListKey, effects.Activity) H` method on each summary type; constrain `listOf`/`readerOf`'s `H` to `interface{ Row; withList(ListKey, effects.Activity) H }` and drop the `set` parameter, so each `readerByKind` entry is one line.
Check: `rg -n "h.ListKey, h.Updated = key, updated" core` prints only the four methods; scripts/check-pr.sh PASS.

## Round 1 — fix
Head `a1781dc3c`. Gate PASS (orchestrator run, `--base cac99cb79`). F-1 – F-4 done; extra rename of the three `…QueryCountIsConstant` tests (the F-1 grep matched them); F-3 also covers `handleScopesInvalidateNothing` and `hiddenPolicies`.

## Round 2 — review
Reviewers: MNT (had round-1 Fix-now majors). MNT-2 **Resolved** (`inputs_test.go:339-345`, one `ListQueryCount`), MNT-3 **Resolved** (`add-workspace-location/SKILL.md:66-68`, `add-workspace-place/SKILL.md:183`, `add-seeded-vocabulary/SKILL.md:153`). No new findings.
Orchestrator read the minors: CON-1 Resolved (`CatalogQueryRegistryTests.swift:12-18` shared `conclusionListKinds`, used at 1201, 1257, 1888, 1907, 1944, 1973); MNT-4 Resolved (four `withList` methods; `readerByKind` entries one line, `compose.go:394-397`).
MNT-1: the user declined (2026-12-04): the Conclusion pages will diverge, so no tighter coupling across kinds. D-4 stands; no Fix plan 2.

## Result
Gate PASS at `a1781dc3c` · open: none · follow-ups: none · to user: MNT-1 (declined).

## Cost
Plan: 4,391 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 357k |
| 1 | CON | opus | 155k |
| 1 | MNT | opus | 120k |
| 1 | UX | opus | 70k |
| 1 | SEC+PRF | opus | 76k |
| 1 | implementer | sonnet | 101k |
| 2 | MNT | opus | 52k |
| | **Total** | | **931k** |
