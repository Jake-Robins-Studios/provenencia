# S20-27 — A relabel or a type change reports the Source pages it restates

**Status:** Landed in #1279 (2026-12-16)
**Landed:** Base `4702c84`. The version bump is 0.85.1 to 0.85.2. Tests the Steps did not name were updated to the new contract: `SourcePageModelTests.typeChangeClearsTheAddRowsTakenField` and `dateFlagFollowsRequirement` script `store.nextWriteEffects` with a `source_boards` read for the type change, and `MetadataModelTests.submitEditSendsUnknownTextAndStalesSourcePages` seeds a page whose board holds the field and scripts a `field_boards` read. T-9 (`aRelabelStalesOnlyTheCitationListsThatShowIt`) warms one Citation list and sends two effect ids (`f1` stales it, `f2` does not), where the plan named lists `g1` and `g2`. A test beside T-11, `aRelabelReachesAFieldNamedOnlyByTheDateRequirement`, covers D-7's `dateRequirement` union: a field only the Source's date requirement names stales the page.
**Spike / slice:** Spike 20 · Batch 9 — Writes say what they changed
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: every page shows what it shows today; only which cached pages reload changes)
**Board:** —
**Depends on:** S20-26 (landed [#1250](https://github.com/Jake-Robins-Studios/provenencia/pull/1250))
**Blocks:** —
**Branch:** `s20-27-relabel-retype-reports-source-pages`
**Version bump:** patch — a behavior-preserving rework of how shipped writes reach the cache ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-audit-scope`](../../../../.agents/skills/add-audit-scope/SKILL.md) (the effects registry), [`add-workspace-place`](../../../../.agents/skills/add-workspace-place/SKILL.md), [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md) (handler tests only), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/macos-client.mdc`, `.cursor/rules/catalog-audit.mdc`
**Context:** working rules "(Batch 9) A client mutation carries the rows a write returned, and nothing more" and "(Batch 9) A Source page's derived rows follow what the engine reports" (user, 2026-12-11); the map's [S20-27 scope entry](../deployment-plan.md#s20-27--a-relabel-or-a-type-change-reports-the-source-pages-it-restates); [`catalog-caches.md`](../../../catalog-caches.md); [`core/database/effects/README.md`](../../../../core/database/effects/README.md); S20-26's plan and Landed note
**Planned:** 2026-12-11 against `main` @ `3eeaf59`
**Review:** [`S20-27-relabel-retype-reports-source-pages.review.md`](S20-27-relabel-retype-reports-source-pages.review.md) — Planned after 2 rounds; reshaped after round 1 at the user's call; round 2's blocker answered by D-7

### Implementer — read this first

1. **This file is the whole task.** Read it top to bottom before you change code. Then read every file under **Current state** and load every skill under **Skills to load**.
2. **Check the base.** Compare `main` with the **Planned** commit. If a file under **Current state** has changed so a row is no longer true, stop and report which rows.
3. **Decisions are made.** Do not reopen a **Decision** or a **Scope** line, and do not swap in a design you like better. If one cannot work, stop: say which ID it is, what you found (path, line, output), and what you would need. Do not improvise around it.
4. **Do only In.** Out stays out, even when it is one line away. Do not refactor, rename, or tidy code the plan does not name.
5. **Work the Steps in order.** Run each step's check before you start the next. A failing check is fixed in that step.
6. **Hit a Stop condition → stop.** Report it. Do not work around it.
7. **Done is the Definition of done.** Report each box with its evidence: the command and its result, the test name, or the manual check you ran.
8. **Docs-only lines in the DoD are part of the PR.** Do not skip them.

---

## 1. Objective

Today, relabelling a metadata field marks every visited Source page and every cached Citation list stale, and moving a Source to another type does the same to every Citation list. The client's `.updatedMetadataField` and `.changedSourceType` mutations cannot tell which pages show the field or the type. After this PR the write's effects say what changed:
- A field rewrite reports the field's id. Each cached Source page and Citation list whose boards hold that field reloads (on screen) or goes stale (hidden), as a field delete already does.
- A type change reports the Source's own page and its graphs' Citation boards.

The other cached pages stay as they are.

**Why now.** This is Batch 9 of Spike 20 and the last item from the catalog query layer idea file. S20-26 settled the Source shell patch this PR builds on.

**What stays.**
- Every page shows what it shows today.
- `.updatedSource`, `.updatedMetadataField` (now patch-only), `.wroteTypeSuggestions` and `.changedCitationFormats` stay.
- A field create, a field delete, a Source rename and a Source's own value writes report what they report today. The value write's read is renamed (D-1).

## 2. User stories

**US-1.** As a researcher, when I relabel a metadata field, the Source pages and Citation lists that show it reload, and no other.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | `UpdateMetadataField` on field `f`, changing `label`; then `description` only; then `unknown_text` only | Each reply's effects hold `field_boards [f]` |
| AC-1.2 | `CreateMetadataField`; `DeleteMetadataField`; an Update that changes nothing | No `field_boards` |
| AC-1.3 | Cached Source pages `s1` (a board holds `f1`) and `s2` (none does), both hidden. Effects `field_boards [f1]` with `.updatedMetadataField(f1)` | `s1`'s page is stale; `session.query` reloads it with the new label. `s2`'s page is not stale. The mutation invalidates nothing |
| AC-1.4 | The same with `s1` on screen | `s1`'s page reloads once |
| AC-1.5 | Cached Citation lists of `g1` (a row's board holds `f1`) and `g2` (none), hidden. Effects `field_boards [f1]` | `g1`'s list is stale; `g2`'s is not |
| AC-1.6 | Field `fB` is on no entry's own id, only in the `alternatives` of a needed head's requirement: on `s1`'s Source board, and on a row's board in `g1`'s Citation list. Both hidden. Effects `field_boards [fB]` | `s1`'s page and `g1`'s list are stale (the head's mark names `fB`'s label) |

**US-2.** As a researcher, when I move a Source to another type, its page and its graphs' Citation lists reload, and no other.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | `UpdateSource` on `s1` with another type | Effects `source_boards [s1]`; `citation_boards` lists `s1`'s graphs. `source_type_usage` and `counts` as today |
| AC-2.2 | `UpdateSource` on `s1` changing only the title; a Source create; a Source delete | The `sources` row adds no `source_boards` and no `citation_boards` |
| AC-2.3 | Sources list and `s1`'s page cached, page hidden. `.updatedSource(moved)` with effects `source_boards [s1]` | The list row shows the new type with no read. The page is stale and reloads with the new type's rows |

**US-3.** As the engine, a Source's own value write keeps reporting the read the page follows.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | `SetMetadata` on a Source; on an Artifact | `source_boards [source]`; none |

## 3. Scope

| In | Covered by |
| --- | --- |
| `inherited_values` becomes `source_boards`, its doc widened (Go, Swift, tests, docs) | STEP-1, AC-3.1 |
| `field_boards`, keyed by field id, reported on a field update; the two board caches follow it as they follow a field delete | STEP-2, STEP-4, AC-1.1 to AC-1.5 |
| The fields a board shows include its requirements' option fields (D-7) | STEP-4, AC-1.6 |
| `sources` reports `source_boards` and `citation_boards` on a `source_type_id` update | STEP-3, AC-2.1, AC-2.2 |
| `.changedSourceType` goes; `.updatedMetadataField` becomes patch-only; `boardVocabulary` keeps its two kept mutations | STEP-4, AC-2.3 |
| A mutation invalidates whole kinds: `CatalogQueryInvalidation` and the descriptor's `invalidation` closure go | STEP-4 |
| The caches documents and guides say so | STEP-5 |

| Out | Home |
| --- | --- |
| `.wroteTypeSuggestions`, `.changedCitationFormats` | not planned: Batch 9 rule one keeps both |
| A Source type's label or icon on a Source page | not planned: the page reads them from the types list, which `.updatedSourceType` patches |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Reads | `core/database/effects/registry.go` `Read`, `ReadInheritedValues`, `Read.KeyTable`, `Reads`; `registry["source_metadata"]` | `inherited_values` is the one read the Source page follows for its boards. Only `source_metadata` reports it |
| Field entry | `registry["source_metadata_fields"]` | Has no `Reads`, so a relabel reports no read |
| Source entry | `registry["sources"]` | `Reads` holds only `source_records` |
| Guards | `core/database/effects/path.go` `onUpdate`, `onField`, `self`; `registry.go` `graphsOfSource` | |
| What a board shows | `core/database/sourcemetadata/sourcemetadata.go` `buildEntries` | A board holds the type's suggestions, its formats' heads, the owner's values and inherited annotations. Every entry embeds the whole field (label, description, unknown text) |
| Swift reads | `macos/App/Features/Workspace/Session/CatalogMutation.swift` `CatalogRead`; `api/ffi/swift_vocabulary_test.go` pins `CatalogRead` to `effects.Reads` | |
| Value follows | `CatalogQueryRefresh.applyHiddenPolicy(followsValue:ids:)` (`requireRowIDs`); `CatalogQueryFollows.anyOf` | A field delete already reaches exactly the boards that hold the field this way |
| Mutations | `CatalogMutation.swift` `.changedSourceType`, `.updatedMetadataField`; `CatalogMutationKind` (`.changedSourceType`, `.updatedMetadataField`, `boardVocabulary`); `invalidationKind`; `patchedSource` | The two mutations mark pages stale because the engine names none |
| Invalidation | `CatalogQueryRegistry.swift` `CatalogQueryInvalidation` (`.key`, `.allCached`); `CatalogQueryDescriptor.invalidation` and the `make` precondition; `CatalogQueryRegistry.invalidations(by:project:)`; `WorkspaceSession.swift` `cachedKeys(for:)` | The `.changedSourceType` arm in `.sourceWorkspace` is the only producer of `.key`. Every other arm returns `.allCached` of its own kind |
| Source page | `CatalogQueryRegistry.swift` `.sourceWorkspace` arm | `invalidateOn: boardVocabulary`. Follows `.reads(.inheritedValues)`, and `followsValue: .deleted(.metadataField)` with `metadataFieldIds` |
| Option fields | `macos/App/Platform/GenealogyStore.swift` `CatalogMetadataEntry.requirement`, `CatalogCitationRequirement.alternatives` (`[CatalogCitationOption]`, each with an optional `field`), `CatalogSourceWorkspace.dateRequirement`, `metadataFieldIds`; `macos/App/Features/MetadataBoard/MetadataBoardMarkKind+Board.swift:27` | A needed head's mark draws its later options' field labels (`L10n.CitationFormats.optionNames`). `metadataFieldIds` holds only entries' own ids, so a field named only as an option is missed. Today `.updatedMetadataField` stales the page anyway. A field delete never meets this: `deleteimpact` refuses a field a format reads |
| Citation lists | `.citationsByArtifact` arm | `invalidateOn: boardVocabulary`. Follows `followsValue: .deleted(.metadataField)` with `rows.flatMap(\.metadata).map(\.id)` |
| Callers | `macos/App/Features/Sources/SourcePageContext.swift` `applySource(_:effects:typeChanged:)`; `SourceIdentitySection.swift`; `macos/App/Features/Metadata/MetadataModel.swift` | |
| Tests | see §8 | Pin today's behavior |

**Precedent.**
- S20-26 (#1250): a write's effects replace a client mutation, and the mutation's arm goes.
- The field delete is this PR's follow shape: `deleted metadata_field` with `followsValue` closures over the cached boards (S20-26's `.deleted(.metadataField)` lines).
- `ReadPropertyTerms` is a read keyed by a vocabulary row's id.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `ReadInheritedValues` / `inherited_values` becomes `ReadSourceBoards` / `source_boards` (Swift `CatalogRead.sourceBoards`). Doc in Go core | One read for "the boards on this Source's page", reported by a value write and a type change | Keeping the name: a type change is not inheritance |
| D-2 | New `ReadFieldBoards` / `field_boards`, `KeyTable` `source_metadata_fields`. `registry["source_metadata_fields"]` gains `Reads: {field_boards, onUpdate(self())}` | The client matches the field against its cached boards (user, 2026-12-11). A board entry embeds the whole field, so any update counts. A create is on no board yet; a delete goes by `deleted` | The engine naming the Sources (user, 2026-12-11); a new `WriteEffects` slot, because a keyed read needs no proto change |
| D-3 | `.sourceWorkspace` and `.citationsByArtifact` follow `.anyOf([.deleted(.metadataField), .reads(.fieldBoards)])` in their existing `followsValue` refresh, with the same closure | One rule for "a field changed, the boards that hold it follow" | A second refresh line per key |
| D-4 | `registry["sources"]` gains `{source_boards, onUpdate(onField("source_type_id", self()))}` and `{citation_boards, onUpdate(onField("source_type_id", graphsOfSource(self())))}` | A create has no cached page; a delete goes by `deleted source` | `onField` alone, which also fires on create and delete |
| D-5 | `boardVocabulary` is `[.wroteTypeSuggestions, .changedCitationFormats]`. `.updatedMetadataField` gets no `invalidationKind`. `applySource(_:effects:)` sends `.updatedSource` | Batch 9 rule one | — |
| D-7 | `CatalogMetadataEntry` gains `var fieldIds: Set<String>`: its own id plus each `requirement?.alternatives` option's `field?.id`. `CatalogCitationRequirement` gains `var fieldIds: Set<String>`: its alternatives' field ids. `metadataFieldIds` unions every entry's `fieldIds` and `dateRequirement?.fieldIds`. The Citation list closure is `Set(rows.flatMap(\.metadata).flatMap(\.fieldIds))` | A head's mark draws its options' labels, so a page shows those fields too. One property per type, read by both closures | Declaring the gap Out: a relabel would leave a stale label that today reloads |
| D-6 | `invalidations(by:)` returns `[CatalogQueryKey.Kind]`: every kind whose `invalidateOn` holds the mutation's kind. It takes no `project`. `cachedKeys(for:)` takes kinds | After D-5 every invalidation is a whole kind | Keeping a one-case `CatalogQueryInvalidation` |

**Rules this plan bends.** None. The Batch 9 rule this PR follows was rewritten by the user's call (2026-12-11, map edit in the planning commit).

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `ReadSourceBoards`, `CatalogRead.sourceBoards` | rename | `ReadInheritedValues` | It is that read, widened (D-1) |
| `ReadFieldBoards`, `CatalogRead.fieldBoards` *(new)* | read | `ReadPropertyTerms` (keyed by a vocabulary id); `deleted metadata_field` | The delete slot says "gone"; this says "rewritten" |
| `TestFieldRewriteReportsFieldBoards`, `TestTypeChangeNamesItsBoards` *(new)*, `reads_resolve_test.go` | tests | `TestChangeOfSourceNamesCitationBoards`, `readsFixture` | Same fixture |

**Builds on.** The effects registry's `Reads` (`add-audit-scope`). `applyHiddenPolicy(followsValue:)` and `.anyOf` (`add-workspace-place`).

**Deletes.**
- `CatalogMutation.changedSourceType` and its arms.
- `CatalogMutationKind.changedSourceType` and `.updatedMetadataField`.
- `applySource`'s `typeChanged` parameter and its argument in `SourceIdentitySection`.
- `CatalogQueryInvalidation`, `CatalogQueryDescriptor.invalidation`, the `make` precondition and the `invalidation:` argument in both arms, and the `.key` arm of `cachedKeys`.
- The name `inherited_values`.
- The doc sentences STEP-5 names.

**Next adds.**
- A vocabulary row a board embeds, such as a Property label on a future board: its own `…_boards` read, keyed by its id, with `onUpdate(self())`.
- A table that restates one Source's page: `ReadPath{ReadSourceBoards, …}`.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| `field_boards` reaches cached pages and lists | the `followsValue` closures | A key still on its first load matches any id and reloads (`applyHiddenPolicy(followsValue:)`), as a delete does |
| `source_boards` from a type change | `.sourceWorkspace` `followsOwnId` | On screen it reloads; hidden it goes stale, as `inherited_values` does today |
| `citation_boards` from a type change | `.citationsByArtifact` `follows` | As a value write does today |

### Scale

At the map's Scale (3,000 Sources; a census Source with 60 graphs; at most 50 hidden pages and the one on screen):
- **Relabel.** The effects carry one id; Resolve runs no query. The client runs `metadataFieldIds` on each cached page and checks each cached Citation list's rows. A 500-Artifact page is one pass over its board entries, the same work a field delete costs today.
- **Type change.** One Source id, plus its graphs (up to 60) from one `inbound` lookup.

### Edges

- **Assumptions.**
  - `metadataFieldIds` is the union of every board the page holds (Source, Artifact, graph), so it includes suggested and format-head rows, and, after D-7, the option fields their requirements and the page's `dateRequirement` name. A Citation list's ids come from its rows' boards the same way.
  - An inherited annotation (`CatalogInheritedMetadataValue`) shows a value, not another field's label.
  - An unchanged field Update returns no change (`metadatafields.Update`), so it reports nothing.
- **Neighbors.**
  - A field create reports nothing. A delete reports `deleted` and stays on that path.
  - An `unknown_text` edit still names the graphs of its Unknown Citation values (`EvidenceGraph`), as today.
  - A Source rename, cover or date edit reports no `source_boards`.
- **Removed inputs.** A type suggestion is unaudited and stays on `.wroteTypeSuggestions`. A format save stays on `.changedCitationFormats` (Out).
- **Other writers.** `source_boards` is reported by the Source's value writes and by a type change. `field_boards` is reported by a field update. The page's own writes patch it (`.wroteSourcePage`), and holdings move it (`source_holdings`).
- **Real data.** None: no seeded table drives a rule.
- **Untrusted size.** None: the ids are the engine's own.

### Schema

None — no catalog change.

### Go core

`registry.go`:

```go
// ReadFieldBoards: every board entry that embeds a metadata field, keyed by the
// field: a field's own row was rewritten, so the app reloads the cached pages
// and lists whose boards hold it, as it does for a deleted field.
ReadFieldBoards Read = "field_boards"
// ReadSourceBoards: the metadata boards a Source's page holds: its own, each
// Artifact's and each graph's. Moved when the Source's values change (the
// boards below inherit them) or when the Source changes type.
ReadSourceBoards Read = "source_boards"
```

`KeyTable`: `field_boards` → `source_metadata_fields`; `source_boards` sits with the Source reads. `Reads`, `TestReadsDeclare`'s map and Swift's `CatalogRead` add `field_boards`. `source_boards` takes `inherited_values`'s slot; no order is pinned. Entries per D-2 and D-4. The `source_metadata` read is renamed.

### FFI

None — no proto change; `WriteEffects.reads` carries two read names.

### macOS

| Home | Change |
| --- | --- |
| `CatalogMutation.swift` | `CatalogRead.fieldBoards = "field_boards"`, `.sourceBoards = "source_boards"`, docs as Go's. D-5. `.updatedMetadataField`'s doc says patch-only, like `.updatedSourceType` |
| `CatalogQueryRegistry.swift` | D-3, D-5, D-6. The `.sourceWorkspace` and `.citationsByArtifact` comments say a relabel reaches them by `field_boards` and a type change by `source_boards` and `citation_boards` |
| `WorkspaceSession.swift` | `cachedKeys(for:)` per D-6 |
| `GenealogyStore.swift` | D-7. `metadataFieldIds`' doc says it holds the option fields too |
| `SourcePageContext.swift`, `SourceIdentitySection.swift` | D-5. `applyWrite`'s doc names `source_boards` |

### Strings

None — no copy changes.

## 7. Steps

**STEP-1 — The page's board read is `source_boards`**

Files: `registry.go`, `reads_test.go`, `core/database/effects/README.md` (reads paragraph), `api/ffi/handlers/metadata_test.go`, `CatalogMutation.swift`, `CatalogQueryRegistry.swift`, `SourcePageContext.swift`, `SourcePageModelTests.swift`. Skill: `add-audit-scope`.

Do:
- D-1, with the Go doc above. The README names `source_boards` with the wider meaning.
- `TestSetMetadataReportsInheritedValues` becomes `TestSetMetadataReportsSourceBoards` (T-5).
- In `SourcePageModelTests`, `sourcePageFollowsInheritedValues` becomes `sourcePageFollowsSourceBoards`, with `.sourceBoards`. `workspaceFollowsSourceHoldings`'s doc names `source_boards`.

Check:
- `scripts/test.sh go ./core/database/effects ./api/...` passes, `TestSwiftVocabularyMatchesGo` included.
- `scripts/test.sh swift -only-testing:ProvenenciaTests/SourcePageModelTests` passes.
- `rg "inherited_values|inheritedValues|InheritedValues" core api macos` finds nothing.

**STEP-2 — A field rewrite reports `field_boards`**

Files: `registry.go`, `reads_test.go`, `reads_resolve_test.go`, `api/ffi/handlers/vocabulary_write_effects_test.go`, `CatalogMutation.swift`. Skill: `add-audit-scope`.

Do: D-2 in Go, plus the Swift `CatalogRead` case (the pin test needs it). The `Read` type and `KeyTable` docs (Go) and the `CatalogRead` and `CatalogWriteEffectsRead` docs (Swift) say a read's ids are rows of its key table, which a cache follows by its own key or by the ids its value holds; each key-table list adds metadata fields for `field_boards`. Write T-1, T-2 and T-6.

Check: `scripts/test.sh go ./core/database/effects ./api/...` passes.

**STEP-3 — A type change names its Source's boards**

Files: `registry.go`, `reads_test.go`, `reads_resolve_test.go`, `api/ffi/handlers/source_write_effects_test.go`.

Do: D-4. Write T-3 and T-4.

Check: `scripts/test.sh go ./core/... ./api/...` passes.

**STEP-4 — The client follows the reports and drops the stale marks**

Files: `CatalogMutation.swift`, `CatalogQueryRegistry.swift`, `GenealogyStore.swift`, `WorkspaceSession.swift`, `SourcePageContext.swift`, `SourceIdentitySection.swift`, `CatalogQueryRegistryTests.swift`, `MetadataModelTests.swift`, `PromoteModelTests.swift`, `SourcesModelTests.swift`. Skill: `add-workspace-place`.

Do: D-3, D-5, D-6, D-7. In tests, every `invalidations(by: m, project: p)` becomes `invalidations(by: m)`, `.allCached(K)` becomes `K`, and the `CatalogQueryInvalidation.key(...)` values at lines 1133 and 1147–1149 become their kinds (`.fixed(.sourcesList)`, `.conclusionList(.person)`), and so does `.key(.credibilityGradesList(project: project))` at 1393–1394 (`.fixed(.credibilityGradesList)`). Remove any local (`project`, `source`) that a change leaves unused: the build must have no Swift warning. Then, per test (`CatalogQueryRegistryTests` lines at the base):

| Test | Change |
| --- | --- |
| `boardVocabularyStalesCitationLists` (259) | Its loop holds `.changedCitationFormats(typeId: "t1")` and the `.wroteTypeSuggestions` line. The unused `source` goes. Line 281 becomes `#expect(CatalogMutationKind.boardVocabulary == [.wroteTypeSuggestions, .changedCitationFormats])` |
| `invalidationsComeFromRegistrySpecs` (1308) | The `.changedSourceType` expects (1315, 1400–1403) go. Line 1325 expects `.updatedMetadataField(relabelled)` to invalidate nothing. Lines 1334–1335 go. `.changedSourceType(source)` leaves `everyMutation` (1386). The `citationsByArtifact` follows pin reads `[.reads(.citations), .reads(.citationBoards), .anyOf([.deleted(.metadataField), .reads(.fieldBoards)])]` |
| `derivedMetadataEditsStillInvalidateEveryCachedPage` (1476) | Becomes T-7 |
| `aFieldDeleteStalesTheBoardsThroughItsEffects` (1547) | Untouched: it must still pass |
| `fieldRelabelInvalidatesEveryCachedSuggestionList` (1588) | Untouched |
| `sourceTypeUsageRestatesTheTypesList` (1672) | Line 1691: `.changedSourceType(…)` becomes `.updatedSource(…)` |
| `changedSourceTypePatchesRowThenRefetchesPage` (2021) | Becomes T-8 |
| `noMutationReachesAConclusionKey` (2277) | `.changedSourceType(source)` leaves its list. The `switch invalidation` at 2292–2299 becomes `for kind in registry.invalidations(by: mutation) { #expect(!conclusionKinds.contains(kind), "\(mutation) \(kind)") }`; `project` goes |

Elsewhere:
- `MetadataModelTests.renamingAFieldReloadsItsDependents` becomes T-10, and its doc says the page follows `field_boards`.
- `PromoteModelTests` line 299 becomes `.updatedSource(renamed)`.
- The `.changedSourceType(stranger)` line in `SourcesModelTests` goes.
- T-9 and T-11 are new. Build their fixtures as `aFieldDeleteStalesTheBoardsThroughItsEffects` (1547) does: `store.metadataByOwner[MetadataOwner(level:, id:)] = [catalogMetadataEntry(field, …)]` before the `session.query` warm-up, with `requirement: CatalogCitationRequirement(need: .needed, metElsewhere: false, alternatives: [CatalogCitationOption(level: nil, field: fieldB, builtin: nil)])` for T-11. T-10 seeds its two pages the same way, through `metadataByOwner` for owners `s1` and `s2`.

Check:
- `scripts/test.sh swift -only-testing:ProvenenciaTests/CatalogQueryRegistryTests -only-testing:ProvenenciaTests/MetadataModelTests -only-testing:ProvenenciaTests/PromoteModelTests -only-testing:ProvenenciaTests/SourcesModelTests -only-testing:ProvenenciaTests/SourcePageModelTests -only-testing:ProvenenciaTests/WorkspaceSessionTests` passes.
- `rg "changedSourceType|typeChanged:|CatalogQueryInvalidation|allCached" macos` finds nothing.

**STEP-5 — Docs, version**

Files: `docs/catalog-caches.md` (Per-view row), `docs/macos-client-patterns.md`, `.agents/skills/add-workspace-place/SKILL.md` (the Source page bullets), `.agents/skills/add-audit-scope/SKILL.md` (the `inherited_values` sentence), `VERSION`, `core/version.go`, `MARKETING_VERSION`, `completed.md`, `deployment-plan.md`, this plan.

The `macos-client-patterns.md` edits are the paragraph before "Reach for a bust only", the `workspace.metadata` bullet after it, each sentence of item 3 (line 90) that names `inherited_values`, `.changedSourceType` or a relabel marking Source pages stale, and item 4 (line 93), where "an `.updatedSource(source)` or `.changedSourceType(source)` carries" becomes "an `.updatedSource(source)` carries".

The `add-workspace-place` edits (line numbers at the base):
- Line 104: "`invalidateOn` with its `invalidation` (`make` requires both or neither)" becomes "`invalidateOn`, the mutation kinds that bust every cached key of the kind".
- Lines 112–117: the tagging paragraph, as the Do list says.
- Line 174: `context.applySource(updated, effects:, typeChanged:)` becomes `context.applySource(updated, effects:)`.
- Line 176, the "Source type moved" bullet, becomes: "Source type moved: `context.applySource(updated, effects:)` as any identity save; the effects' `source_boards` and `citation_boards` reload the page and its graphs' Citation lists."

Do:
- Each doc names `source_boards` where it named `inherited_values`.
- `macos-client-patterns.md` and `catalog-caches.md` say that a field rewrite reports `field_boards` and the boards that hold the field follow it, as a delete does; that a type change reports `source_boards` and `citation_boards`; and that a mutation invalidates whole kinds.
- `add-workspace-place`'s paragraph on tagging mutations (it opens "Then tag every mutation whose reply changes any *derived* part", and the `invalidation` / `.allCached` sentence after it) says a mutation carries the rows a write returned, what else moved comes from the effects (Batch 9 rule one), and `invalidateOn` names whole kinds.
- Patch bump.
- The DoD's docs lines.

Check: `scripts/lint.sh` prints `lint: PASS`.

Commits: one per step, each a full imperative sentence: STEP-1 "Name the Source page's board read source_boards.", STEP-2 "Report the boards a rewritten metadata field restates.", STEP-3 "Report the boards a Source's type change restates.", STEP-4 "Reload only the pages that show a relabelled field or a moved Source.", STEP-5 "Document that relabels and type changes report their pages." Between STEP-2 and STEP-4 the engine reports `field_boards` and the client still busts by `.updatedMetadataField`, so each commit builds and passes.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/database/effects/reads_test.go` `TestReadsDeclare` | `ReadFieldBoards`: `source_metadata_fields`. `ReadSourceBoards`: `source_metadata`, `sources`. `ReadCitationBoards` gains `sources` | D-1, D-2, D-4 |
| T-2 | Go | `reads_resolve_test.go` `TestFieldRewriteReportsFieldBoards` *(new)*, on `readsFixture`'s tx; feed each call's returned `[]rowchange.Change` to `effects.Resolve(tx.Tx, changes)` | `metadatafields.Update` of `label`, then `description`, then `unknown_text` → `field_boards [f]` each. `metadatafields.Create`, `Delete`, and an unchanged Update → no `field_boards` | AC-1.1, AC-1.2 |
| T-3 | Go | `reads_resolve_test.go` `TestTypeChangeNamesItsBoards` *(new)*, fixture's Source with Default and Jones; copy `TestChangeOfSourceNamesCitationBoards`' `update` closure and table | `source_type_id` update change → `source_boards [s]` and `citation_boards` both graphs. A `title` update, `rowchange.Created("source", id, map[string]any{"source_type_id": …})` and `rowchange.Deleted("source", id, …)` → neither | AC-2.1, AC-2.2, D-4 |
| T-4 | Go | `api/ffi/handlers/source_write_effects_test.go` `TestUpdateAndCoverReturnEffects`, new subtest "a type change reports the Source's boards". The second type comes from `CreateSourceType` | `readHas(eff, "source_boards", sourceID)`. The rename subtest gains: no `source_boards` | AC-2.1, AC-2.2 |
| T-5 | Go | `api/ffi/handlers/metadata_test.go` `TestSetMetadataReportsSourceBoards` (renamed) | As today, with `source_boards` | AC-3.1 |
| T-6 | Go | `vocabulary_write_effects_test.go` `TestVocabularyWritesReturnEffects`, the field part | The rename reply holds `field_boards [fieldID]`. The create and delete replies hold no `field_boards` | AC-1.1, AC-1.2 |
| T-7 | Swift | `CatalogQueryRegistryTests` `aRelabelReloadsOnlyThePagesThatShowIt` (was `derivedMetadataEditsStillInvalidateEveryCachedPage`) | AC-1.3, with `CatalogWriteEffects(lists: [.sourceVocabulary], reads: [CatalogWriteEffectsRead(read: .fieldBoards, ids: ["f1"])])`, and `s2`'s board holding `f2`. Then AC-1.4 with `s1` shown | AC-1.3, AC-1.4, D-3 |
| T-8 | Swift | `CatalogQueryRegistryTests` `aTypeChangePatchesTheRowThenReloadsItsPage` (was `changedSourceTypePatchesRowThenRefetchesPage`) | AC-2.3 with `CatalogWriteEffects(reads: [CatalogWriteEffectsRead(read: .sourceBoards, ids: ["s1"])])` | AC-2.3 |
| T-9 | Swift | `CatalogQueryRegistryTests` `aRelabelStalesOnlyTheCitationListsThatShowIt` *(new)* | AC-1.5: `g1`'s row holds `f1`, `g2`'s holds `f2` | AC-1.5, D-3 |
| T-11 | Swift | `CatalogQueryRegistryTests` `aRelabelReachesAFieldNamedOnlyAsAnOption` *(new)* | AC-1.6: field `fB` is on no entry's own id; `s1`'s Source entry `fA` and the `c1` Citation entry carry a requirement whose alternatives name `fB`. Effects `field_boards [fB]` → the page and the list stale | AC-1.6, D-7 |
| T-10 | Swift | `MetadataModelTests` `renamingAFieldReloadsItsDependents` | `nextWriteEffects` holds `lists [source_vocabulary]` and `reads field_boards ["2"]`. Cached page `s1` holds field `2`; `s2` holds another field → `s1` stale, `s2` not; the suggestions list stale, as today | AC-1.3 |

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `CatalogQueryRegistryTests`, `WorkspaceSessionTests`, `TestSwiftVocabularyMatchesGo`, `TestReadsDeclare`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (go-perf runs when the branch changes `api/`, `core/` (`core/version.go` aside), `go.mod`, `go.sum`, or the scripts the perf run goes through (`scripts/perf.sh`, `scripts/perf-report.py`, `scripts/test.sh`, `scripts/lib/checks.sh`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left (none expected)
- [ ] Sweep: `inherited_values`, `inheritedValues`, `ReadInheritedValues`, `changedSourceType`, `typeChanged:`, `CatalogQueryInvalidation`, `invalidation:`, `allCached` `rg`'d across `.agents/`, `.cursor/rules/`, `docs/*.md`, `core/database/effects/README.md` and `L10n.swift` with no stale hit; `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated (none)
- [ ] UI matches the brief inventory; no new kit primitive (no chrome change)
- [ ] Version bump: patch (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to spike-N/design/archive/ (none: not gated)
- [ ] Domain doc updated: catalog-caches.md, macos-client-patterns.md, add-workspace-place, add-audit-scope, core/database/effects/README.md
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

Set up a project with two Source types. "Book" suggests the field Author. "Letter" does not, and no Letter holds an Author value.

1. Open a Book Source and a Letter Source. Go to Metadata fields and relabel Author to "Author name". Back on the Book Source, its board reads "Author name". The Letter Source shows what it showed.
2. On the Book Source, open a graph's Citation in the composer: its board reads "Author name".
3. On the Letter Source, change its type to Book. The page shows Book's suggested rows after the save, and the Sources list shows the new type. On Source types, Book's count includes it.
4. Delete an unused field. The pages that showed it drop it, as today.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A cache that holds a board, other than the two named, loses its stale mark when `boardVocabulary` shrinks | §4: `rg "invalidateOn:"` at the base finds only `.sourceWorkspace` and `.citationsByArtifact` |

**Stop and report if:**

- A key other than `.sourceWorkspace` and `.citationsByArtifact` sets `invalidateOn` at your base.
- `UpdateSource` with a new type produces no `sources` update change naming `source_type_id` (T-4).
- `metadatafields.Update` reports a change with no column named (T-2's unchanged case), which `onUpdate(self())` would report.
- A test that relied on `.updatedMetadataField` or `.changedSourceType` marking a page stale fails in a suite STEP-4 does not name. Say which assertion.

## 12. Open questions

None.

## 13. PR

**Title:** S20-27 — A relabel or a type change reports the Source pages it restates
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-20/prs/S20-27-relabel-retype-reports-source-pages.md`.
