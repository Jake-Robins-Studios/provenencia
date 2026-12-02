# S18-06 — A Source page save changes only its rows in the cache

**Status:** Landed in [#1089](https://github.com/Jake-Robins-Studios/provenencia/pull/1089) (2026-12-01)
**Spike / slice:** Spike 18 · Batch 2 — Source page cache writes
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: every section draws as today; only when its rows arrive changes)
**Board:** —
**Depends on:** S18-02 (landed [#1081](https://github.com/Jake-Robins-Studios/provenencia/pull/1081)), S18-07 (landed [#1077](https://github.com/Jake-Robins-Studios/provenencia/pull/1077))
**Blocks:** S18-08
**Branch:** `s18-06-source-page-cache-patches`
**Version bump:** patch — a Source page save no longer reloads the page ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-workspace-place`](../../../../.agents/skills/add-workspace-place/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/swift-tests.mdc`
**Context:** [unsaved-work.md §4](../unsaved-work.md#4-a-pages-own-save-changes-its-rows-in-the-cache), [audit H15](../app-audit.md#h15--add-workspace-place-teaches-the-source-pages-second-copy-of-cached-data), cache contract rules 2, 4 and 5 in [`macos-client-patterns.md`](../../../macos-client-patterns.md), working rules (Batch 2): "A page's own save changes its rows in the cache and reloads nothing", "The page reads the cached value"; spike-wide "The Citation composer is frozen"; S18-02's [Landed note](S18-02-inline-drafts.md)
**Planned:** 2026-12-01 against `main` @ `fe385b4`
**Landed:** The `add-workspace-place` line numbers in STEP-6 had drifted; the edits were made at the text they name (the checklist line reads `session.apply / setQueryValue` without backticks). `unsaved-work.md` §4's row reads "The page write's patch". T-3 sits in `graphBoardsInWorkspace` as planned; T-1 absorbed the three old board-patch tests.
**Review:** [`S18-06-source-page-cache-patches.review.md`](S18-06-source-page-cache-patches.review.md) — Fits with changes / Ready with changes, 2 rounds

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

A note added, edited or deleted, a credibility save, an Artifact rename and a metadata value on the Source page show at once and read nothing back. Each write's mutation carries the rows the engine returned, and one declared patch on `.sourceWorkspace` writes them into the cache. The page stops keeping its own copy of the workspace: `SourcePageContext.workspace` reads the cached value, so there is one copy to patch. The skill that taught the second copy is rewritten (audit H15).

**Why now.** S18-02 moved the page's drafts out of the reset path, so a patch no longer has an editor reset to work around. S18-07 made a patch keep a failed reload owed. S18-08 builds its retry on the page reading the handle.

**What stays.** The write's effects still reload what they name. An Artifact added, deleted or given a file reports `source_holdings`, and a Source metadata value reports `inherited_values`; the page on screen reloads on each, as today. `.updatedSourceShell()` stays. The board's own reset (`MetadataBoardModel.resetIfChanged`) stays.

## 2. User stories

**US-1.** As a researcher on a Source with many Artifacts, when I save a note, the credibility assessment or an Artifact's label, I see it at once and the page does not reload.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Source page on screen; add a note "First look", edit it to "Second look", delete it | The notes list shows each change after each save; `getSourceWorkspace` is called 0 times across the three |
| AC-1.2 | Save credibility grade `reliable` with argument "Signed by the clerk." | The section shows it; 0 `getSourceWorkspace` calls |
| AC-1.3 | Rename Artifact `p1` to "Front page" in its sheet (effects: `source_records` for the Source) | The row shows "Front page"; 0 `getSourceWorkspace` calls |
| AC-1.4 | Add a fileless Artifact "Back page" (effects: `source_holdings` for the Source) | The row shows before the reload lands; the page on screen reloads once (1 call) |
| AC-1.5 | Delete Artifact `p2` (effects: `source_holdings`) | The row leaves at once; the page reloads once |
| AC-1.6 | A save, then the page is hidden and shown again | The visit shows the saved row, from the cache |

**US-2.** As a researcher editing the metadata board, an edit I began survives a patch that carries the board's own rows, and resets when another write changes them.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Board shows rows R; a note is saved | The page re-syncs; the board does not reset |
| AC-2.2 | Board shows rows R; the cache gets rows R′ ≠ R from elsewhere | The board resets its drafts, as today |
| AC-2.3 | Reorder two saved rows; the write fails | The board shows the old order; the cache holds the old order; the failure banner stays after the page re-syncs |
| AC-2.4 | Save one board value | The cached page's revision moves once for the rows, not twice |

## 3. Scope

| In | Covered by |
| --- | --- |
| One mutation carrying the page's written rows (notes, credibility, Artifacts, metadata board rows of any owner) and one declared patch on `.sourceWorkspace` (user, 2026-12-01: the board's rows join it) | STEP-1, STEP-2, AC-1.1, AC-1.2, AC-1.3, AC-1.4, AC-1.5 |
| `SourcePageContext.workspace` reads the handle; the board's last-shown rows kept without a page copy | STEP-3, AC-1.6, AC-2.1, AC-2.2, AC-2.3, AC-2.4 |
| `setWorkspace`, the sections' hand patches, `.mutatedSourceWorkspace`, `.wroteMetadataBoard`, `metadataBoard()`, `applySavedMetadata` go | STEP-2, STEP-3, STEP-4 |
| At 500 Artifacts a note save issues no read (model test counting `getSourceWorkspace`) | STEP-5, T-7 |
| `add-workspace-place`, cache contract rules 2 and 4, `catalog-caches.md` rewritten | STEP-6 |

| Out | Home |
| --- | --- |
| A failed page read shows its error and Try again | S18-08 |
| The Metadata fields list patch ("adding a metadata field reads the field list at most once", bar 4) | S18-09 |
| The Sources list | not planned (it follows the effects' `sourceScopes` and `source_holdings` already) |
| Any file under `Features/MetadataBoard` or `Features/CitationComposer` | not planned (working rules) |
| `inherited_values` and `source_holdings` reloads | not planned (map: they still reload what they name) |
| An Artifact delete reported by the engine (`deleted(.artifact)`) in place of the client's `.deletedArtifact` | [`docs/ideas/catalog-query-layer.md`](../../../ideas/catalog-query-layer.md), line added in STEP-6 |
| Missing-Source errors outside the page context | [`docs/ideas/source-page-followups.md`](../../../ideas/source-page-followups.md) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Page copy | `macos/App/Features/Sources/SourcePageContext.swift` `workspace` (stored `var`) | A second copy of the cached value, written by `SourcePageModel.apply` and by sections; the type's doc comment calls it "the single source of truth" |
| Bust | same file, `applyWrite(_:)` | Applies `.mutatedSourceWorkspace(sourceId:)`: reloads the whole page after a note or credibility save |
| Write-through | same file, `setWorkspace(_:)` | Sets the copy and `session.setQueryValue` on the page key; only caller is `SourceArtifactsSection.show` |
| Shell write | same file, `applySource` | `workspace?.source = source` before `.updatedSource` patches the cache |
| Board rows | same file, `applySavedMetadata(_:owner:effects:)` | `workspace?.setMetadataRows`, then `.wroteMetadataBoard`. Callers: `SourcePageMetadataHost.didWrite`, `SourceArtifactsSection.show`, `SourceGraphFormModel.swift` lines 200 and 218 |
| Notes | `SourceNotesSection.swift` `add()`, `saveEdit()`, `delete(id:)` | Hand-patch `context.workspace?.notes`, then `applyWrite(effects)` |
| Credibility | `SourceCredibilitySection.swift` `save()` | Hand-sets `context.workspace?.credibility`, then `applyWrite(effects)` |
| Identity | `SourceIdentitySection.swift` private `save(title:description:sourceTypeID:)` (the `updateSource` call, line 200) | `context.workspace?.source = updated` before `applySource` |
| Artifacts | `SourceArtifactsSection.swift` `show(_:metadata:effects:)` | Builds a workspace copy, `setWorkspace`, then `applySavedMetadata` or `session.apply(effects)` |
| Artifact delete | `SourcePageModel.swift` `confirmResourceDelete(leaving:)`, `"artifact"` arm | `context.session.apply(effects)`: the row stays until the `source_holdings` reload lands |
| Sync and board reset | `SourcePageModel.swift` `sync(from:)`, private `apply(_:)` | Copies the handle's value into `context.workspace`; resets the board when the copy's Source rows differ from the new ones |
| Board host | `SourcePageMetadataHost.swift` `entries` setter, `didWrite(_:)` | The setter writes the board's rows into the page copy (the optimistic reorder, then each write's answer); `didWrite` then patches the cache through `applySavedMetadata`. `SourcePageModel.init` builds the host inline and keeps no typed reference |
| View | `SourcePageView.swift` `SourcePageContent` | Calls `model.sync(from:)` on the handle's `status` and `value` changes and on appear; unchanged by this PR |
| Mutations | `macos/App/Features/Workspace/Session/CatalogMutation.swift` `CatalogMutation.mutatedSourceWorkspace`, `.wroteMetadataBoard(sourceId:owner:entries:)`, `CatalogMutationKind.mutatedSourceWorkspace` | The bust and the board patch this PR replaces |
| Descriptor | `CatalogQueryRegistry.swift` `.sourceWorkspace` arm | `invalidateOn: CatalogMutationKind.boardVocabulary.union([.mutatedSourceWorkspace])`; `invalidation` has a `.mutatedSourceWorkspace` arm; `patches: [.updatedSourceShell(), .metadataBoard()]` |
| Patches | `CatalogQueryPatch.swift` `updatedSourceShell()`, `metadataBoard()` | Each repeats `guard key.kind == .sourceWorkspace, key.ownId == …` then `patchCached(key, as: CatalogSourceWorkspace.self)` |
| Row writer | `macos/App/Platform/GenealogyStore.swift` `CatalogSourceWorkspace.setMetadataRows(_:for:)` | Returns true for any owner it holds, even when the rows are equal |
| Fake | `macos/App/Platform/FakeStore.swift` `getSourceWorkspaceCalls`, `nextWriteEffects` | The call counter and the scripted effects the tests use |
| Tests naming the old mutations | `CatalogQueryRegistryTests.swift` `metadataBoardWritePatchesTheWorkspace`, `metadataBoardPatchIgnoresOwnersItCannotPlace`, `metadataBoardPatchStoresAGraphsRows`, `sourceWritesDoNotInvalidateTheSourcesList`, `blanketTriggersAreGone`, `invalidationsComeFromRegistrySpecs` (lines 1150–1171), `noMutationReachesAConclusionKey`; `WorkspaceSessionTests.swift` `sourceWriteEffectsPatchSourcesAndMergeOnlyTouchedListRows`, `sourceNoteLeavesEvidenceReadsAlone`, `countsListRecounts`, `hiddenSourcePageReloadsOnlyWhenRevisited` | Rewritten in STEP-4 |
| Model tests | `SourcePageModelTests.swift` `makeStore(…artifacts:…)`, `makeModel(store:session:)`, `openSheet(_:_:at:)`, `openAddSheet(_:)`, `notesCRUD`, `reorderSavedMetadataFailureRevertsAndSetsPageError`, `graphBoardsInWorkspace`; `CatalogFixtures.swift` `catalogArtifact(_:ref:sourceID:label:…)` | The fixtures and drivers T-4 to T-7 use; the existing tests stay green |

**Precedent.** S15-74 (`cf57b4a`) added `.wroteMetadataBoard` and `CatalogQueryPatch.metadataBoard()`: a patch-only mutation that carries the engine's reply into `.sourceWorkspace`. This PR widens that one mutation to every page row; copy its test `metadataBoardWritePatchesTheWorkspace`. `CatalogQueryPatch.row(_:patched:appendsOn:)` is the precedent for a shared patch helper. The handle read is `SourcePageContext.types`.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | One mutation, `.wroteSourcePage(sourceId:writes:)`, carrying an ordered `[CatalogSourcePageWrite]`, and one patch, `sourcePageWrite()`, in `.sourceWorkspace`'s `patches` after `.updatedSourceShell()`. `.wroteMetadataBoard` and `metadataBoard()` go (user, 2026-12-01) | One mutation, one patch, one door for every page row; a new section adds a case | Keeping the board patch beside it — two writers of the same rows |
| D-2 | Cases and their rule in Codebase fit. `.note` and `.artifact` replace the row with that id, else append; `.metadataRows` calls `setMetadataRows(_:for:)`, the one writer of board rows; `.deletedArtifact` also drops that Artifact's `artifactMetadata` entry | Appends match today's hand patches | A `metadata:` slot on `.artifact` — the list carries it |
| D-3 | Every case of `CatalogSourceWorkspace.write(_:)` returns false when nothing changed (an equal row, an id it lacks); `setMetadataRows` gains the same rule for equal rows (a graph id it holds no entry for reads as `[]`, so `[]` for it is equal and stores nothing). The patch folds the list: changed when any write changed | One "changed" rule; an equal write bumps no revision and restarts no load | `setMetadataRows` returning true on equal rows |
| D-4 | `.wroteSourcePage` is patch-only: `invalidationKind` returns nil for it | Working rule "reloads nothing" | — |
| D-5 | `SourcePageContext.workspace` becomes computed, as `types` reads its handle (sketch in macOS) | Working rule "The page reads the cached value" | Keep the copy and sync it after each patch |
| D-6 | `SourcePageContext.applyWrite(_ writes:effects:)` replaces both `applyWrite(_:)` and `applySavedMetadata`: one `session.apply(effects, .wroteSourcePage(sourceId: sourceID, writes: writes))`. Every page write calls it: notes, credibility, the Artifact sheet, the Artifact delete, the graph form, the board host. `CitationComposerContext.applyWrite(_:)` is another type and keeps its name | One door | — |
| D-7 | The Artifact sheet sends `[.artifact(art)]`, plus `.metadataRows(owner: .artifact art.id, entries: rows)` after it when the write carried copy details | The Artifact must be in the workspace before its rows; the list orders them | — |
| D-8 | The Artifact delete sends `[.deletedArtifact(id:)]` with its effects; `source_holdings` still reloads the page on screen (cover, `hasArtifact`) | The working rule names an Artifact deleted | Leaving the row until the reload |
| D-9 | `SourcePageModel` keeps the host as `let metadataHost: SourcePageMetadataHost`. The host records the rows the board last showed: its setter records them, then `context.applyWrite([.metadataRows(owner: owner, entries: newValue)], effects: .empty)`; `takeCachedRows(_:)` records the cached rows and returns the ones shown before (nil on the first call). `SourcePageModel.apply` calls `metadata.resetIfChanged(from: metadataHost.takeCachedRows(rows), to: rows)`, so the first sync resets as today. `didWrite` applies the same rows with the effects; D-3 makes that patch a no-op | Map: the reset compares against rows the board last showed, kept without a page copy; the comparison stays in `MetadataBoardModel`; the getter answers the optimistic reorder at once | The host holding the rows as the board's value — a second copy |
| D-10 | `applySource` and `SourceIdentitySection.save` drop their `workspace?.source =` | `.updatedSourceShell()` writes the cache the page now reads | — |
| D-11 | `updatedSourceShell()`, `sourcePageWrite()` and `typeSuggestions()` go through one helper, `CatalogQueryPatch.ownKey(_:as:_:)`, which guards the key's kind and own id, then `patchCached` | Its guards are written once | A page-only helper, leaving `typeSuggestions()`'s copy |
| D-13 | `SourcePageModel.apply` no longer calls `context.clearPageError()`; the banner is cleared only by a write as it starts (every write path already calls `clearPageError()` or the host's `clearFailure()`) | A cache patch (the board's revert after a failed reorder) would otherwise wipe the failure the board just showed | Clearing only on a status change — a second owner of the banner |
| D-12 | Model tests script `store.nextWriteEffects` with what `core/database/effects/registry.go` reports: a note → `sourceScopes`; credibility and an Artifact update → `reads` `source_records` + `sourceScopes`; an Artifact create or delete → `reads` `source_holdings` and `source_records` + `sourceScopes` | Working rule (Batch 11) "The fake holds data, not rules" | Teaching `FakeStore` to compose effects |

**Rules this plan bends.** None. D-1 changed the map's "the metadata board's patch, which stays" with the user's answer (2026-12-01); the map's working rule and scope entry say so.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `CatalogSourcePageWrite` *(new)*, `Sendable, Equatable`, in `macos/App/Features/Workspace/Session/CatalogSourcePageWrite.swift` *(new)*. Cases: `.metadataRows(owner: MetadataOwner, entries: [CatalogMetadataEntry])`, `.note(CatalogSourceNote)`, `.deletedNote(id: String)`, `.credibility(CatalogCredibilityAssessment)`, `.artifact(CatalogArtifact)`, `.deletedArtifact(id: String)` | enum | `.wroteMetadataBoard`'s payload | It absorbs that payload as one case |
| `CatalogSourceWorkspace.write(_ write: CatalogSourcePageWrite) -> Bool` *(new)* | func | `setMetadataRows(_:for:)` | Beside it in `struct CatalogSourceWorkspace` (`Platform/GenealogyStore.swift`), so the struct's row writers live in one file |
| `CatalogMutation.wroteSourcePage(sourceId: String, writes: [CatalogSourcePageWrite])` *(new)* | case | `.wroteMetadataBoard` | Replaces it |
| `CatalogQueryPatch.ownKey<Value>(_ kind: CatalogQueryKey.Kind, as: Value.Type, _ change: @escaping @Sendable (CatalogMutation) -> (ownId: String, edit: @Sendable (inout Value) -> Bool)?) -> Self` *(new)* | func | `CatalogQueryPatch.row(_:patched:appendsOn:)` | The own-key counterpart of the list helper; `updatedSourceShell()`, `sourcePageWrite()` and `typeSuggestions()` call it |
| `CatalogQueryPatch.sourcePageWrite()` *(new)* | func | `metadataBoard()` | Replaces it |
| `SourcePageContext.applyWrite(_:effects:)` | func (new signature) | `applySavedMetadata` | Replaces both |
| `SourcePageMetadataHost.takeCachedRows(_ rows: [CatalogMetadataEntry]) -> [CatalogMetadataEntry]?` *(new)*, private `shownRows: [CatalogMetadataEntry]?` *(new)* | func, property | `SourcePageModel.apply`'s local `shown` | The memory moves to the board's host; the comparison stays in `resetIfChanged` |
| `SourcePageModel.metadataHost` *(new)* | property | — | The page needs the typed host for D-9 |
| T-1 to T-8 | tests | `metadataBoardWritePatchesTheWorkspace`, `notesCRUD` | New cases in the existing suites |

**Builds on.** The descriptor `patches` slot and `patchCached` (`add-workspace-place` "Patch"), `.wroteMetadataBoard`'s shape, the handle read `SourcePageContext.types` uses.
**Deletes.** `CatalogMutation.mutatedSourceWorkspace` and `.wroteMetadataBoard`; `CatalogMutationKind.mutatedSourceWorkspace` and both `invalidationKind` arms; `.mutatedSourceWorkspace` in `.sourceWorkspace`'s `invalidateOn` and its `invalidation` arm; `CatalogQueryPatch.metadataBoard()`; `SourcePageContext.setWorkspace(_:)`, the old `applyWrite(_:)` and `applySavedMetadata(_:owner:effects:)`; the hand writes of `context.workspace` in `SourceNotesSection`, `SourceCredibilitySection`, `SourceIdentitySection`, `SourceArtifactsSection.show`, `SourcePageContext.applySource` and `SourcePageMetadataHost.entries`; `context.workspace = workspace` and the local `shown` in `SourcePageModel.apply`; `context.clearPageError()` in `SourcePageModel.apply`; the stale doc comments on `SourcePageContext` ("the single source of truth", sections mutate it directly) and `SourceArtifactsSection.show` ("no slot patches the Artifact list").
**Next adds.** S18-08 reads `loadError` beside a page that reads the handle. A future Source page section (the "what other Sources say" section in `docs/ideas/source-to-source-relationships.md`) adds one `CatalogSourcePageWrite` case. S18-09 takes the declared-patch shape for `.metadataFieldsList`.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| `context.workspace` is nil when the key is evicted (a Source delete with `leavingPage:`) | `SourcePageView` shows `SourcePageLoadingShell` (no handle) | The page is leaving in the same call; `resourceDeleteDoesNotReloadTheDeletedSource` stays green |
| A patch lands on a hidden page (the researcher left mid-save) | the hidden `.sourceWorkspace` key | Written in place, stays current, no stale flag — T-2 |
| A patch on a key whose reload failed | `QueryHandle.modifyValue` | Failure and stale kept (S18-07); the owed reload runs |
| A patch while a reload is in flight | `WorkspaceSession.replaceValue` | Cancels and restarts the load, so an older read cannot overwrite the row; existing behavior |
| A delete for an id the page lacks; an equal row | `CatalogSourceWorkspace.write` | Returns false; revision unchanged — T-1 |

### Scale

At the map's Scale (a Source page with 500 Artifacts): a note save, edit or delete, a credibility save and an Artifact rename each run one `apply` that patches one key and reads nothing; today each reloads `GetSourceWorkspace` with 500 Artifacts and their boards. A board value write patches once; its `inherited_values` reload stays. An Artifact add or delete still reloads the page once on `source_holdings`. Each patch is one in-place edit of the cached struct (copy-on-write: at most one copy of the 500-row array while `SourcePageContent`'s `onChange(of: workspaceHandle.value)` holds the old value) and one whole-value comparison there, as each reload does today. T-7 runs at 500 Artifacts.

### Edges

- **Assumptions.** The engine's reply is the row as stored (ids stable, `authorDisplayName`, `createdAt` filled): `addSourceNote`, `updateSourceNote`, `upsertSourceCredibilityAssessment`, `createArtifact`, `updateArtifact`, `ingestArtifactFile` already return it. A list applies in order, so `.metadataRows` for a new Artifact follows its `.artifact`. `patchCached` writes only a key holding a value; a key awaiting its first load reports `.awaitingFirstValue` and `apply` reloads it.
- **Neighbors.** `.wroteSourcePage` for `s1` leaves `s2`'s cached page alone (T-1). `.metadataRows` for an owner the page cannot place (another Source, an Artifact not on it) changes nothing, as `metadataBoardPatchIgnoresOwnersItCannotPlace` holds today (T-1 keeps those cases).
- **Removed inputs.** A note deleted while its edit is open: `delete(id:)` closes the draft first, as today; the patch then drops the row. An Artifact deleted with copy details: its `artifactMetadata` entry goes with it (T-1).
- **Real data.** None — no table-driven rule.
- **Untrusted size.** None — every row comes from the app's own write.

### Schema

None — no catalog change.

### Go core

None — every write already returns its row and effects.

### FFI

None — no new method.

### macOS

```swift
// SourcePageContext
var workspace: CatalogSourceWorkspace? {
    let handle: QueryHandle<CatalogSourceWorkspace>? = session.queryHandle(
        CatalogQueryKey.sourceWorkspace(project: session.projectKey, sourceId: sourceID)
    )
    return handle?.value
}
func applyWrite(_ writes: [CatalogSourcePageWrite], effects: CatalogWriteEffects)

// CatalogQueryPatch
static func sourcePageWrite() -> Self  // ownKey(.sourceWorkspace, as: CatalogSourceWorkspace.self) { guard case .wroteSourcePage(id, writes) … ; fold writes with write(_:) }
static func updatedSourceShell() -> Self  // ownKey(.sourceWorkspace, as: CatalogSourceWorkspace.self) { patchedSource → (source.id, { $0.source = source; return true }) }
```

No view changes. States: empty, error and large are unchanged.

### Strings

None — no copy changes; the actions cover what they did.

## 7. Steps

**STEP-1 — The page write, its mutation and its patch**
Files: `CatalogSourcePageWrite.swift` *(new)*, `GenealogyStore.swift` (`write(_:)`, `setMetadataRows`'s equal rule), `CatalogMutation.swift`, `CatalogQueryPatch.swift`, `CatalogQueryRegistry.swift`, `CatalogQueryRegistryTests.swift`, `SourcePageModelTests.swift`. Skill: `add-workspace-place`, `add-swift-test`.
Do: D-1 to D-4, D-11. `metadataBoard()` and `.wroteMetadataBoard` stay until STEP-4. Add T-1, T-2, T-3.
Check: `xcodebuild test -project macos/Provenencia.xcodeproj -scheme Provenencia -destination 'platform=macOS' -only-testing:ProvenenciaTests/CatalogQueryRegistryTests -only-testing:ProvenenciaTests/SourcePageModelTests` passes.

**STEP-2 — Every page write posts its rows through one door**
Files: `SourcePageContext.swift`, `SourceNotesSection.swift`, `SourceCredibilitySection.swift`, `SourceArtifactsSection.swift`, `SourcePageModel.swift` (`confirmResourceDelete`), `SourceGraphFormModel.swift` (lines 200 and 218), `SourcePageMetadataHost.swift` (`didWrite`), `SourcePageModelTests.swift`.
Do: D-6, D-7, D-8. While `workspace` is still stored, `applyWrite` first writes each write into it (`workspace?.write(w)`), then applies the mutation, so the page copy and the cache agree. Remove the sections' own hand writes, `setWorkspace` and `applySavedMetadata`. Rewrite `show`'s doc comment. Add T-4, T-5.
Check: T-4, T-5, `SourcePageModelTests` and `-only-testing:ProvenenciaTests/SourceGraphFormModelTests` pass.

**STEP-3 — The page reads the handle**
Files: `SourcePageContext.swift`, `SourcePageModel.swift`, `SourcePageMetadataHost.swift`, `SourceIdentitySection.swift`, `SourcePageModelTests.swift`.
Do: D-5, D-9, D-10, D-13. `applyWrite` drops its write into the copy; the host setter posts through `applyWrite`. Rewrite the `SourcePageContext` doc comment. Add T-6.
Check: T-6, `SourcePageModelTests`, `SourceGraphFormModelTests`, `-only-testing:ProvenenciaTests/SourceMoveModelTests` and `-only-testing:ProvenenciaTests/SourceListEntryTests` pass; `rg -n "setWorkspace|applySavedMetadata|context\.workspace\?\.[a-z]+(\[[^]]*\])? *=|workspace\?\.[a-z]+\.(append|remove)" macos/App` finds nothing.

**STEP-4 — The old mutations go**
Files: `CatalogMutation.swift`, `CatalogQueryPatch.swift`, `CatalogQueryRegistry.swift`, `CatalogQueryRegistryTests.swift`, `WorkspaceSessionTests.swift`.
Do: delete `.mutatedSourceWorkspace`, `.wroteMetadataBoard`, their kind and arms, `metadataBoard()`; `invalidateOn` becomes `CatalogMutationKind.boardVocabulary`. Rewrite the tests as T-8 says.
Check: `rg -n "mutatedSourceWorkspace|wroteMetadataBoard|metadataBoard\(\)" macos` finds nothing; `-only-testing:ProvenenciaTests/WorkspaceSessionTests` and `CatalogQueryRegistryTests` pass.

**STEP-5 — The read count at 500 Artifacts**
Files: `SourcePageModelTests.swift`.
Do: T-7.
Check: T-7 passes.

**STEP-6 — Docs**
Files and edits:
- `.agents/skills/add-workspace-place/SKILL.md`: line 40 "mutations via `session.apply` / `setQueryValue`" → "mutations via `session.apply`"; line 62 (Patch row): the Source page's slots are `.updatedSourceShell()` and `sourcePageWrite()`, and a new page row is one `CatalogSourcePageWrite` case; line 64: the page's own mutation patches its rows and names no key to reload; lines 167–168 ("Source-style detail"): the page reads the handle through `context.workspace` and keeps no copy; the board keeps `resetIfChanged`, which compares the host's last-shown rows (`takeCachedRows`) with the cached ones; lines 176–177: every page write (board rows of any owner, notes, credibility, Artifacts) applies `context.applyWrite(_:effects:)`, whose `.wroteSourcePage` patch writes the rows with no reload, and the effects still reload what they name; line 179: the Evidence graph form's `createEvidenceGraph` / `updateEvidenceGraph` apply their reply rows through `context.applyWrite([.metadataRows(owner:entries:)], effects:)`; line 180: the mutations that ride along are `.wroteSourcePage`.
- `docs/macos-client-patterns.md` line 89 (cache contract rule 2): the list of mutations it keeps names `.wroteSourcePage(sourceId:writes:)` in place of `.mutatedSourceWorkspace` and `.wroteMetadataBoard`, and the board sentence becomes "a Source page write applies `.wroteSourcePage`, which patches its rows into the cached page"; rule 4 (line 92), after the sentence naming `sourceRow()`, adds: "A Source page write returns its rows, which `sourcePageWrite()` writes into the page key with no read."
- `docs/catalog-caches.md` row "Per-view query results": the Source page's own writes patch it through `.wroteSourcePage`.
- `docs/ideas/catalog-query-layer.md` "Swift mutations beside a write's effects": one line — an Artifact delete drops its row through the client's `.deletedArtifact`, and could follow `deleted(.artifact)` once `core/database/effects/registry.go` reports it for `artifacts`.
- `docs/deployment-plan/spike-18/deployment-plan.md`: the map row status (the working rule and scope entry already carry the user's answer).
- `docs/deployment-plan/spike-18/unsaved-work.md` §4 table, row "A metadata board row": "After" is "the page write's patch".
- `docs/deployment-plan/spike-18/completed.md`, this plan (status); the patch bump in `VERSION`, `core/version.go` and the four `MARKETING_VERSION` lines in `macos/Provenencia.xcodeproj/project.pbxproj`.
Check: `rg -n "mutatedSourceWorkspace|wroteMetadataBoard|applySavedMetadata|setWorkspace|metadataBoard\(\)" .agents .cursor/rules docs/*.md` finds nothing; `scripts/check-pr.sh` prints `check-pr: PASS`.

Commits: one per step that changes behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period ("Save a Source page note without reloading the page.").

## 8. Tests

Fixtures: `makeStore(artifacts: [catalogArtifact("p1", label: "Page 1"), catalogArtifact("p2", label: "Page 2")])`, `makeModel(store:session:)` with `let session = WorkspaceSession(projectKey: ProjectKey(projectDir: projectDir), store: store)` (as `resourceDeleteDoesNotReloadTheDeletedSource` builds it), on which `session.apply(location: .sourcePage(sourceId: sourceID))` ran, then `await model.warmFromSession()`. A rename is `let sheet = await openSheet(model, "p1", at: .top)`, `sheet.draft.label = "Front page"`, `await sheet.save()`. An add is `let sheet = try await openAddSheet(model)`, `sheet.draft.label = "Back page"`, `await sheet.save()`. Counts read `store.getSourceWorkspaceCalls` after `await session.settleWrites()`.

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `CatalogQueryRegistryTests.swift` `sourcePageWritePatchesTheWorkspace` *(new; absorbs `metadataBoardWritePatchesTheWorkspace`, `metadataBoardPatchIgnoresOwnersItCannotPlace`, `metadataBoardPatchStoresAGraphsRows`)* | Pages `s1`, `s2` loaded; apply each case for `s1` with `.empty` → rows change as D-2 says; `[.artifact(a3), .metadataRows(owner: artifact a3, x)]` lands both; `[.deletedNote(id: "nope")]` and an equal note leave the revision unchanged; owners the page cannot place change nothing; `s2` unchanged; no `getSourceWorkspace` call | D-1, D-2, D-3, D-4 |
| T-2 | Swift | `CatalogQueryRegistryTests.swift` `sourcePageWriteKeepsAHiddenPageCurrent` *(new)* | Page `s1` loaded, then `apply(location: .sectionRoot(.persons))`; `[.note(n)]` → the value holds `n`, `isStale == false`, no call | AC-1.6, D-1 |
| T-3 | Swift | `SourcePageModelTests.swift` `graphBoardsInWorkspace` | Adds: `setMetadataRows` with equal rows returns false | D-3 |
| T-4 | Swift | `SourcePageModelTests.swift` `notesAndCredibilityShowWithoutAReload` *(new)* | Note add, edit, delete; credibility save `reliable` + "Signed by the clerk.", each with D-12's effects → each shows in its section right after the call; `getSourceWorkspaceCalls` unchanged | AC-1.1, AC-1.2 |
| T-5 | Swift | `SourcePageModelTests.swift` `artifactWritesShowBeforeAnyReload` *(new)* | Rename `p1` (`source_records` effects) → "Front page", 0 calls; add "Back page" (`source_holdings`) → in `model.artifacts.items` right after `save()` returns, then 1 call; delete `p2` via `askDeleteArtifact(id:)` + `confirmResourceDelete(leaving:)` → gone at once, 1 more call | AC-1.3, AC-1.4, AC-1.5, D-7, D-8 |
| T-6 | Swift | `SourcePageModelTests.swift` `theBoardResetsOnlyOnRowsItDidNotShow` *(new)* | `model.metadata.beginEdit(fieldID:)` on a saved row; save a note → still editing; `session.setQueryValue` a workspace whose Source rows differ, then `model.sync(from:)` → drafts reset; save one value → the page handle's `revision` moves by 1 for the rows patch; reorder with `store` failing → old order in `model.metadata.entries` and in the cached value, and after `model.sync(from:)` `model.pageError` is still set | AC-2.1, AC-2.2, AC-2.3, AC-2.4, D-9, D-13 |
| T-7 | Swift | `SourcePageModelTests.swift` `pageWritesAtFiveHundredArtifactsReadNothing` *(new)* | `makeStore(artifacts: (0..<500).map { catalogArtifact("a\($0)") })`; note add, edit, delete, credibility save, rename `a0` → `getSourceWorkspaceCalls` unchanged across all five | AC-1.1, AC-1.2, AC-1.3 (slice Check, Scale) |
| T-8 | Swift | rewritten | `sourceWritesDoNotInvalidateTheSourcesList`, `blanketTriggersAreGone`, `noMutationReachesAConclusionKey` and `invalidationsComeFromRegistrySpecs` list `.wroteSourcePage(sourceId: "s1", writes: [.deletedNote(id: "n1")])` in place of both old mutations; the latter's "stay narrow" expectation becomes that its invalidations are `[]`. `sourceWriteEffectsPatchSourcesAndMergeOnlyTouchedListRows` and `sourceNoteLeavesEvidenceReadsAlone` apply `.wroteSourcePage(sourceId: "s1", writes: [.note(note)])` with a `CatalogSourceNote` built in the test and expect the workspace not fetching and holding the note; `countsListRecounts` applies `.wroteSourcePage(sourceId: "s1", writes: [.deletedNote(id: "n1")])`; `hiddenSourcePageReloadsOnlyWhenRevisited` stales the hidden page with `CatalogWriteEffects(reads: [CatalogWriteEffectsRead(read: .sourceHoldings, ids: ["s1"])])` | D-4 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `SourcePageModelTests` (the page copy is gone), `SourceGraphFormModelTests`, `SourceMoveModelTests`, `SourceListEntryTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left (none expected)
- [ ] Sweep: `mutatedSourceWorkspace`, `wroteMetadataBoard`, `metadataBoard()`, `applySavedMetadata`, `setWorkspace` `rg`'d across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated (none)
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New (no brief; no view changes)
- [ ] Version bump: patch (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] docs/deployment-plan/spike-18/deployment-plan.md: map row status; docs/deployment-plan/spike-18/completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated (not gated: no brief)
- [ ] Domain docs updated as STEP-6 lists
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. Open the dogfood project, a Source with several Artifacts. Add a note: it shows at once and the page does not flash or scroll.
2. Edit the note, then delete it: each shows at once.
3. Choose another credibility grade, type an argument, Save: the chips and text keep the saved value with no flash.
4. Open an Artifact's sheet, change its label, Save: the row shows the new label at once.
5. Start a metadata board edit, then add a note: the board edit is still open with its text.
6. Leave for the Sources list and come back: every saved change is there.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A view reads `context.workspace` in a frame where the handle is evicted | Only `leavingPage:` evicts a visible page's key, and it leaves in the same call; Reach row 1 |
| The board resets on its own write | D-9 records the rows before the patch; T-6 |
| A section reads a row before its patch | Every write applies its mutation synchronously before it returns; T-4 and T-5 read right after each call |

**Stop and report if:**

- A test needs `SourcePageModel.sync(from:)` called after a write to see the row (the page would still be reading a copy).
- `SourcePageView` or `SourcePageContent` needs a change for the page to read the handle.
- A file under `Features/MetadataBoard` or `Features/CitationComposer` needs a change.
- `getSourceWorkspaceCalls` moves in T-4 or T-7 with D-12's effects (a declared refresh reloads on an effect this plan says it does not).
- An existing test expects `model.pageError` cleared by `sync(from:)` with no write between (D-13 would be wrong).
- A caller of `setMetadataRows` outside `CatalogSourceWorkspace.write` relies on it returning true for equal rows.

## 12. Open questions

None.

## 13. PR

**Title:** S18-06 — A Source page save changes only its rows in the cache
**Body:** objective in one sentence; what shipped against US-1 and US-2; AC evidence (T-1–T-8); deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-18/prs/S18-06-source-page-cache-patches.md`.
