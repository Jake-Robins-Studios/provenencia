# S18-06 — A Source page save changes only its rows in the cache

**Status:** Draft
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
**Review:** — (not reviewed yet)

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

A note added, edited or deleted, a credibility save, and an Artifact rename on the Source page show at once and read nothing back: the write's mutation carries the row the engine returned, and one declared patch on `.sourceWorkspace` writes it into the cache. The page stops keeping its own copy of the workspace: `SourcePageContext.workspace` reads the cached value, so there is one copy to patch. The skill that taught the second copy is rewritten (audit H15).

**Why now.** S18-02 moved the page's drafts out of the reset path, so a patch no longer has an editor reset to work around; S18-07 made a patch keep a failed reload owed. S18-08 builds its retry on the page reading the handle.

**What stays.** The write's effects still reload what they name: an Artifact added, deleted or given a file reports `source_holdings`, and a Source metadata value reports `inherited_values`; the page on screen reloads on each, as today. `.updatedSourceShell()` and `.metadataBoard()` stay. The board's own reset (`MetadataBoardModel.resetIfChanged`) stays.

## 2. User stories

**US-1.** As a researcher on a Source with many Artifacts, when I save a note, the credibility assessment or an Artifact's label, I see it at once and the page does not reload.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Source page on screen; add a note "First look", edit it to "Second look", delete it | The notes list shows each change after each save; `getSourceWorkspace` is called 0 times across the three |
| AC-1.2 | Save credibility grade Reliable with argument "Signed by the clerk." | The section shows it; 0 `getSourceWorkspace` calls |
| AC-1.3 | Rename Artifact `P1` to "Front page" in its sheet (effects: `source_records` for the Source) | The row shows "Front page"; 0 `getSourceWorkspace` calls |
| AC-1.4 | Add a fileless Artifact "Back page" (effects: `source_holdings` for the Source) | The row shows before the reload lands; the page on screen reloads once (1 call) |
| AC-1.5 | Delete Artifact `P2` (effects: `source_holdings`) | The row leaves at once; the page reloads once |
| AC-1.6 | A save, then leave and come back to the page | The visit shows the saved row, from the cache |

**US-2.** As a researcher editing the metadata board, an edit I began survives a patch that carries the board's own rows, and resets when another write changes them.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Board shows rows R; a note is saved | The page re-syncs; the board does not reset (`resetIfChanged` sees R = R) |
| AC-2.2 | Board shows rows R; a reload brings rows R′ ≠ R | The board resets its drafts, as today |
| AC-2.3 | Reorder two saved rows; the write fails | The board shows the old order; the cache holds the old order |

## 3. Scope

| In | Covered by |
| --- | --- |
| Mutations that carry the written note, credibility assessment or Artifact, and their declared patch on `.sourceWorkspace` | STEP-1, STEP-2, AC-1.1, AC-1.2, AC-1.3, AC-1.4, AC-1.5 |
| `SourcePageContext.workspace` reads the handle; the board's rows kept without a page copy | STEP-2, AC-1.6, AC-2.1, AC-2.2, AC-2.3 |
| `setWorkspace`, the sections' hand patches, `.mutatedSourceWorkspace` go | STEP-2, STEP-3 |
| At 500 Artifacts a note save issues no read (model test counting `getSourceWorkspace`) | STEP-4, T-6 |
| `add-workspace-place`, cache contract rule 2, `catalog-caches.md` rewritten | STEP-5 |

| Out | Home |
| --- | --- |
| A failed page read shows its error and Try again | S18-08 |
| The Metadata fields list patch ("adding a metadata field reads the field list at most once", bar 4) | S18-09 |
| The Sources list | not planned (it follows the effects' `sourceScopes` and `source_holdings` already) |
| The metadata board's patch `.metadataBoard()`; any file under `Features/MetadataBoard` | not planned (map: stays) |
| `inherited_values` and `source_holdings` reloads | not planned (map: they still reload what they name) |
| `clearPageError()` running on every value change in `SourcePageModel.apply` | not planned (unchanged behavior) |
| Missing-Source errors outside the page context | [`docs/ideas/source-page-followups.md`](../../../ideas/source-page-followups.md) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Page copy | `macos/App/Features/Sources/SourcePageContext.swift` `workspace` (stored `var`) | A second copy of the cached value, written by `SourcePageModel.apply` and by sections; the doc comment calls it "the single source of truth" |
| Bust | same file, `applyWrite(_:)` | Applies `.mutatedSourceWorkspace(sourceId:)`: reloads the whole page after a note or credibility save |
| Write-through | same file, `setWorkspace(_:)` | Sets the copy and `session.setQueryValue` on the page key; only caller is `SourceArtifactsSection.show` |
| Shell / board writes | same file, `applySource` (`workspace?.source = source`), `applySavedMetadata` (`workspace?.setMetadataRows`) | Hand-write the copy before the declared patch writes the cache |
| Notes | `SourceNotesSection.swift` `add()`, `saveEdit()`, `delete(id:)` | Hand-patch `context.workspace?.notes`, then `applyWrite(effects)` |
| Credibility | `SourceCredibilitySection.swift` `save()` | Hand-sets `context.workspace?.credibility`, then `applyWrite(effects)` |
| Identity | `SourceIdentitySection.swift` `save(title:description:sourceTypeID:)` | `context.workspace?.source = updated` before `applySource` |
| Artifacts | `SourceArtifactsSection.swift` `show(_:metadata:effects:)` | Builds a workspace copy, `setWorkspace`, then `applySavedMetadata` or `session.apply(effects)` |
| Artifact delete | `SourcePageModel.swift` `confirmResourceDelete(leaving:)`, `"artifact"` arm | `context.session.apply(effects)`: the row stays until the `source_holdings` reload lands |
| Sync and board reset | `SourcePageModel.swift` `sync(from:)`, `apply(_:)` | Copies the handle's value into `context.workspace`; resets the board when the copy's Source rows differ from the new ones |
| Board host | `SourcePageMetadataHost.swift` `entries` setter | Writes the board's rows into the page copy (optimistic reorder, then each write's answer); `didWrite` then patches the cache through `applySavedMetadata` |
| View | `SourcePageView.swift` `SourcePageContent` | Calls `model.sync(from:)` on the handle's `status` and `value` changes and on appear; unchanged by this PR |
| Mutation | `macos/App/Features/Workspace/Session/CatalogMutation.swift` `CatalogMutation.mutatedSourceWorkspace`, `CatalogMutationKind.mutatedSourceWorkspace` | The bust this PR removes |
| Descriptor | `CatalogQueryRegistry.swift` `.sourceWorkspace` arm | `invalidateOn: boardVocabulary ∪ [.mutatedSourceWorkspace]`; `invalidation` has a `.mutatedSourceWorkspace` arm; `patches: [.updatedSourceShell(), .metadataBoard()]` |
| Patches | `CatalogQueryPatch.swift` `updatedSourceShell()`, `metadataBoard()` | The shape to copy: guard the mutation case, guard `key.kind == .sourceWorkspace, key.ownId == sourceId`, `patchCached` |
| Fake | `macos/App/Platform/FakeStore.swift` `getSourceWorkspaceCalls`, `nextWriteEffects` | The call counter and the scripted effects the tests use |
| Tests using the bust | `macos/ProvenenciaTests/CatalogQueryRegistryTests.swift` `sourceWritesDoNotInvalidateTheSourcesList`, `blanketTriggersAreGone`, the grades/narrow test near line 1150, `noMutationReachesAConclusionKey`; `WorkspaceSessionTests.swift` `sourceWriteEffectsPatchSourcesAndMergeOnlyTouchedListRows`, `sourceNoteLeavesEvidenceReadsAlone`, `countsListRecounts`, `hiddenSourcePageReloadsOnlyWhenRevisited` | Each names `.mutatedSourceWorkspace`; rewritten in STEP-3 |
| Model tests | `SourcePageModelTests.swift` `notesCRUD`, `saveCredibilityKeepsLineBreaks`, `reorderSavedMetadataFailureRevertsAndSetsPageError`, `followWorkspace(_:_:)` | Stay green unchanged |

**Precedent.** S15-74 (`cf57b4a`) added `.wroteMetadataBoard(sourceId:owner:entries:)` and `CatalogQueryPatch.metadataBoard()`: a patch-only mutation that carries the engine's reply and one patch on `.sourceWorkspace`. Copy its shape and its test `metadataBoardWritePatchesTheWorkspace` (`CatalogQueryRegistryTests.swift`). The read of a handle in place of a stored copy is `SourcePageContext.types` (`session.sourceTypesHandle?.value`).

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | One mutation, `.wroteSourcePage(sourceId:write:)`, and one patch, `CatalogQueryPatch.sourcePageWrite()`, appended to `.sourceWorkspace`'s `patches` after `.metadataBoard()`. The write's rule lives on the write type (Codebase fit) | One seam for every page row; a new section adds a case | A mutation and a patch per row kind — five copies of one guard |
| D-2 | `CatalogSourcePageWrite` cases: `.note(CatalogSourceNote)` replaces the note with its id, else appends; `.deletedNote(id:)`; `.credibility(CatalogCredibilityAssessment)`; `.artifact(CatalogArtifact, metadata: [CatalogMetadataEntry]?)` replaces or appends the Artifact, then sets its `artifactMetadata` when `metadata` is non-nil; `.deletedArtifact(id:)` removes the row and its `artifactMetadata` entry | The appends match today's hand patches (`notes.append`, `show`) | — |
| D-3 | `CatalogSourceWorkspace.apply(_:)` returns false when the workspace already equals the result (an id it lacks for a delete, an equal row) | `patchCached` then bumps no revision and restarts no load | Always true, as `setMetadataRows` does |
| D-4 | `.wroteSourcePage` is patch-only: `invalidationKind` is nil | Working rule "reloads nothing"; the effects still reload what they name | — |
| D-5 | `SourcePageContext.workspace` becomes a computed read: `session.queryHandle(.sourceWorkspace(project:sourceId:))?.value`, as `types` reads its handle | Working rule "The page reads the cached value" | Keep the copy and sync it after each patch |
| D-6 | `SourcePageContext.applyWrite(_ write:effects:)` replaces `applyWrite(_:)`: one `session.apply(effects, .wroteSourcePage(sourceId: sourceID, write: write))`. Notes, credibility, the Artifact sheet and the Artifact delete call it | One door, as `applySource` is for the shell | Sections calling `session.apply` themselves |
| D-7 | `SourceArtifactsSection.show` sends `.artifact(art, metadata:)` and no longer calls `applySavedMetadata` | A new Artifact must be in the workspace before its rows; one mutation carries both in order | Two applies — the rows patch would find no Artifact and be dropped |
| D-8 | The Artifact delete applies `.deletedArtifact(id:)` with its effects; the effects' `source_holdings` still reloads the page on screen (cover, `hasArtifact`) | Working rule names an Artifact deleted | Leaving the row until the reload |
| D-9 | `SourcePageMetadataHost.entries`'s setter records the rows in `shownRows` *(new)*, then patches the cache with `session.apply(.wroteMetadataBoard(sourceId:owner:entries:))` (no effects). Its getter reads the cache. `SourcePageModel.apply` resets the board when the cached Source rows differ from the host's `shownRows`, then sets `shownRows` to them | Map: the board's reset compares against the rows it last showed, kept without a page copy; the getter must answer the optimistic reorder at once | The host holding the rows as the board's value — a second copy the page reads |
| D-10 | `applySource` and `SourceIdentitySection.save` drop their `workspace?.source =`; `applySavedMetadata` drops `workspace?.setMetadataRows` | `.updatedSourceShell()` and `.metadataBoard()` already write the cache, which the page now reads | — |
| D-11 | Model tests script `store.nextWriteEffects` with what the Go registry reports for each table (`core/database/effects/registry.go`: `source_notes` → `sourceScopes`; credibility and an Artifact update → `source_records` + `sourceScopes`; an Artifact create or delete → `source_holdings` + `source_records`) | Working rule (Batch 11) "The fake holds data, not rules": the test seeds, the fake composes nothing | Teaching `FakeStore` to compose effects |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `CatalogSourcePageWrite` *(new)*, in `macos/App/Features/Workspace/Session/CatalogSourcePageWrite.swift` *(new)*, `Sendable, Equatable` | enum | `CatalogTypeSuggestionEdit` (a reply a mutation carries) | It carries one reply shape; this is the page's row writes |
| `extension CatalogSourceWorkspace { mutating func apply(_ write: CatalogSourcePageWrite) -> Bool }` *(new)*, same file | func | `CatalogSourceWorkspace.setMetadataRows(_:for:)` (`Platform/GenealogyStore.swift`) | Same shape, its own rows; it stays in the Session folder beside the mutation it serves |
| `CatalogMutation.wroteSourcePage(sourceId: String, write: CatalogSourcePageWrite)` *(new)* | case | `.wroteMetadataBoard` | Extends the registry's mutation enum, as precedent |
| `CatalogQueryPatch.sourcePageWrite()` *(new)* | func | `metadataBoard()` | Copies its guards; it reads another case |
| `SourcePageContext.applyWrite(_:effects:)` | func (changed signature) | `applySource(_:effects:typeChanged:)` | Replaces the old `applyWrite(_:)` |
| `SourcePageMetadataHost.shownRows` *(new)*, `var shownRows: [CatalogMetadataEntry]?` | property | `SourcePageModel.apply`'s local `shown` | Moves the "last shown" memory off the page copy |
| T-1 to T-6 | tests | `metadataBoardWritePatchesTheWorkspace`, `notesCRUD` | New cases in the existing suites |

**Builds on.** The descriptor `patches` slot and `patchCached` (`add-workspace-place` "Patch"), `.wroteMetadataBoard`'s shape, the handle read `SourcePageContext.types` uses.
**Deletes.** `CatalogMutation.mutatedSourceWorkspace`, `CatalogMutationKind.mutatedSourceWorkspace` and its `invalidationKind` arm; `.mutatedSourceWorkspace` in `.sourceWorkspace`'s `invalidateOn` and its `invalidation` arm; `SourcePageContext.setWorkspace(_:)` and the old `applyWrite(_:)`; the hand writes of `context.workspace` in `SourceNotesSection`, `SourceCredibilitySection`, `SourceIdentitySection`, `SourceArtifactsSection.show`, `SourcePageContext.applySource` and `applySavedMetadata`; `context.workspace = workspace` and the local `shown` in `SourcePageModel.apply`; the stale doc comment on `SourcePageContext` ("the single source of truth", sections mutate it directly) and on `SourceArtifactsSection.show` ("no slot patches the Artifact list").
**Next adds.** S18-08 reads `loadError` beside a page that reads the handle. A new Source page row (a future section) adds one `CatalogSourcePageWrite` case. S18-09 takes the same declared-patch shape for `.metadataFieldsList`.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| `context.workspace` is nil when the key is evicted (a Source delete with `leavingPage:`) | `SourcePageView` shows `SourcePageLoadingShell` (no handle) | The page is leaving in the same call (`apply(_:_:leavingPage:)`); `resourceDeleteDoesNotReloadTheDeletedSource` stays green |
| A patch lands on a hidden page (the researcher left mid-save) | the hidden `.sourceWorkspace` key | Written in place, stays current, no stale flag — T-2 |
| A patch on a key whose reload failed | `QueryHandle.modifyValue` | Failure and stale kept (S18-07); the owed reload runs |
| A patch while a reload is in flight | `WorkspaceSession.replaceValue` | Cancels and restarts the load, so an older read cannot overwrite the row; existing behavior |
| A `.deletedNote` / `.deletedArtifact` for an id the page lacks | `CatalogSourceWorkspace.apply` | Returns false; nothing changes — T-1 |

### Scale

At the map's Scale (a Source page with 500 Artifacts): a note save, a note edit, a note delete, a credibility save and an Artifact rename each run one `apply` that patches one key and reads nothing (today each reloads `GetSourceWorkspace`, 500 Artifacts and their boards). An Artifact add or delete still reloads the page once on `source_holdings`. Each patch is one in-place edit of the cached struct (copy-on-write: at most one copy of the 500-row array while `SourcePageContent`'s `onChange(of: workspaceHandle.value)` holds the old value) and one whole-value comparison there, as each reload does today. T-6 runs at 500 Artifacts.

### Edges

- **Assumptions.** The engine's reply is the row as stored (ids stable, `authorDisplayName`, `createdAt` filled): `addSourceNote`, `updateSourceNote`, `upsertSourceCredibilityAssessment`, `createArtifact`, `updateArtifact`, `ingestArtifactFile` already return it. `patchCached` writes only a key holding a value; a key awaiting its first load reports `.awaitingFirstValue` and `apply` reloads it.
- **Neighbors.** `.wroteSourcePage` for Source `s1` leaves Source `s2`'s cached page alone (T-1). The shell and board patches are unchanged and run before it.
- **Removed inputs.** A note deleted while its edit is open: `delete(id:)` closes the draft first, as today; the patch then drops the row. An Artifact deleted with copy details: its `artifactMetadata` entry goes with it (T-1).
- **Real data.** None — no table-driven rule.
- **Untrusted size.** None — every row comes from the app's own write.

### Schema

None — no catalog change.

### Go core

None — every write already returns its row and effects.

### FFI

None —

### macOS

```swift
// CatalogSourcePageWrite.swift (new)
enum CatalogSourcePageWrite: Sendable, Equatable {
    case note(CatalogSourceNote)
    case deletedNote(id: String)
    case credibility(CatalogCredibilityAssessment)
    case artifact(CatalogArtifact, metadata: [CatalogMetadataEntry]?)
    case deletedArtifact(id: String)
}
extension CatalogSourceWorkspace {
    /// Writes one page write's row; false when nothing changed.
    mutating func apply(_ write: CatalogSourcePageWrite) -> Bool
}

// CatalogQueryPatch.swift
static func sourcePageWrite() -> Self   // guard case .wroteSourcePage(sourceId, write); key.kind == .sourceWorkspace, key.ownId == sourceId; patchCached { $0.apply(write) }
```

No view changes. States: empty, error and large are unchanged.

### Strings

None — no copy changes; the actions cover what they did.

## 7. Steps

**STEP-1 — The page write, its mutation and its patch**
Files: `CatalogSourcePageWrite.swift` *(new)*, `CatalogMutation.swift`, `CatalogQueryPatch.swift`, `CatalogQueryRegistry.swift`, `CatalogQueryRegistryTests.swift`. Skill: `add-workspace-place`, `add-swift-test`.
Do: D-1 to D-4. Add the case to `invalidationKind`'s patch-only arm. Add T-1, T-2.
Check: `xcodebuild test -project macos/Provenencia.xcodeproj -scheme Provenencia -destination 'platform=macOS' -only-testing:ProvenenciaTests/CatalogQueryRegistryTests` passes.

**STEP-2 — The page reads the handle and posts its writes**
Files: `SourcePageContext.swift`, `SourcePageModel.swift`, `SourcePageMetadataHost.swift`, `SourceNotesSection.swift`, `SourceCredibilitySection.swift`, `SourceIdentitySection.swift`, `SourceArtifactsSection.swift`, `SourcePageModelTests.swift`.
Do: D-5 to D-10. Remove `setWorkspace` and every hand write listed under Deletes; rewrite the two stale doc comments. Add T-3, T-4, T-5.
Check: `-only-testing:ProvenenciaTests/SourcePageModelTests` and `-only-testing:ProvenenciaTests/SourceGraphFormModelTests` pass; `rg -n "setWorkspace|context\.workspace\?\.\w+ =|workspace\?\.\w+\.(append|remove)" macos/App/Features/Sources` finds nothing.

**STEP-3 — The bust goes**
Files: `CatalogMutation.swift`, `CatalogQueryRegistry.swift`, `CatalogQueryRegistryTests.swift`, `WorkspaceSessionTests.swift`.
Do: delete the mutation case, the kind, the `invalidateOn` member and the `invalidation` arm (`invalidateOn` becomes `CatalogMutationKind.boardVocabulary`). Rewrite the tests named in §4 as T-7 says.
Check: `rg -n "mutatedSourceWorkspace" macos` finds nothing; `-only-testing:ProvenenciaTests/WorkspaceSessionTests` and `CatalogQueryRegistryTests` pass.

**STEP-4 — The read count at 500 Artifacts**
Files: `SourcePageModelTests.swift`.
Do: T-6.
Check: T-6 passes.

**STEP-5 — Docs**
Files: `.agents/skills/add-workspace-place/SKILL.md` (line 40 "mutations via `session.apply` / `setQueryValue`" → "mutations via `session.apply`"; the "Source-style detail" paragraph at 167–168: the page reads the handle through `context.workspace`, keeps no copy, and only the metadata board keeps `resetIfChanged`, against the host's `shownRows`; §6 bullets at 176–177: notes, credibility and Artifacts apply `context.applyWrite(_:effects:)`, whose `.wroteSourcePage` patch writes the row with no reload, and the Artifact sheet's copy details ride `.artifact(_, metadata:)`, not `applySavedMetadata`), `docs/macos-client-patterns.md` (cache contract rule 2's list of the mutations it keeps: `.wroteSourcePage` in place of `.mutatedSourceWorkspace`; its Source-row sentence names `.wroteSourcePage(sourceId:write:)` as the page's row patch), `docs/catalog-caches.md` (row "Per-view query results": the Source page's own writes patch it through `.wroteSourcePage`), `completed.md`, `deployment-plan.md` (map row), this plan (status); the patch bump in `VERSION`, `core/version.go` and the four `MARKETING_VERSION` lines in `macos/Provenencia.xcodeproj/project.pbxproj`.
Do: per the Definition of done.
Check: `rg -n "mutatedSourceWorkspace|setWorkspace|fingerprint" .agents docs/*.md .cursor/rules` finds nothing; `scripts/check-pr.sh` prints `check-pr: PASS`.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period ("Save a Source page note without reloading the page.").

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `CatalogQueryRegistryTests.swift` `sourcePageWritePatchesTheWorkspace` *(new)* | Pages `s1` and `s2` loaded; apply each `CatalogSourcePageWrite` case for `s1` with `.empty` effects → `s1`'s notes, credibility, Artifacts and `artifactMetadata` change as D-2 says; `.deletedNote(id: "nope")` leaves the revision unchanged; `s2` unchanged; `getSourceWorkspaceCalls` unchanged | D-1, D-2, D-3, D-4 |
| T-2 | Swift | `CatalogQueryRegistryTests.swift` `sourcePageWriteKeepsAHiddenPageCurrent` *(new)* | Page `s1` loaded, then hidden (`apply(location:)` elsewhere); `.wroteSourcePage(.note(n))` → the value holds `n`, `isStale == false`, no call | AC-1.6, D-1 |
| T-3 | Swift | `SourcePageModelTests.swift` `aPageWriteShowsWithoutAReload` *(new)* | Page on screen; note add, edit, delete; credibility save; Artifact rename via the sheet, each with D-11's effects → each shows in the section; `getSourceWorkspaceCalls` unchanged | AC-1.1, AC-1.2, AC-1.3, AC-1.6 |
| T-4 | Swift | `SourcePageModelTests.swift` `anArtifactAddAndDeleteShowBeforeTheReload` *(new)* | Add a fileless Artifact with `source_holdings` effects → `items` holds it right after `save()` returns, before `settleWrites`; then exactly one more call; delete `P2` → gone at once, one call | AC-1.4, AC-1.5, D-7, D-8 |
| T-5 | Swift | `SourcePageModelTests.swift` `theBoardResetsOnlyOnRowsItDidNotShow` *(new)* | Begin a board edit; save a note → still editing; `setQueryValue` a workspace with other Source rows and `sync` → drafts reset; reorder with `store` failing → old order in `model.metadata.entries` and in the cached value | AC-2.1, AC-2.2, AC-2.3, D-9 |
| T-6 | Swift | `SourcePageModelTests.swift` `aNoteSaveAtFiveHundredArtifactsReadsNothing` *(new)* | 500 Artifacts seeded; page on screen; note add, edit, delete, credibility save, rename `A0` → `getSourceWorkspaceCalls` unchanged across all five | AC-1.1, AC-1.2, AC-1.3 (slice Check, Scale) |
| T-7 | Swift | rewritten: `sourceWritesDoNotInvalidateTheSourcesList`, `blanketTriggersAreGone`, `noMutationReachesAConclusionKey` and the grades test list `.wroteSourcePage(sourceId: "s1", write: .deletedNote(id: "n1"))` in place of the bust, and the grades test's "stay narrow" expectation becomes `invalidations(by: .wroteSourcePage(…)) == []`; `sourceWriteEffectsPatchSourcesAndMergeOnlyTouchedListRows` and `sourceNoteLeavesEvidenceReadsAlone` apply `.wroteSourcePage(… .note(…))` and expect the workspace not fetching and holding the note; `countsListRecounts` uses the same mutation; `hiddenSourcePageReloadsOnlyWhenRevisited` stales the hidden page with `CatalogWriteEffects(reads: [.init(read: .sourceHoldings, ids: ["s1"])])` | D-4 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `SourcePageModelTests` (the page copy is gone), `SourceGraphFormModelTests` (reads `context.workspace?.artifacts`), `SourceMoveModelTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left (none expected)
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left (`mutatedSourceWorkspace`, `setWorkspace`, `applyWrite(effects)`); `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated (none)
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New (no brief; no view changes)
- [ ] Version bump: patch (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated (not gated: no brief)
- [ ] Domain doc updated: add-workspace-place, macos-client-patterns.md cache contract rule 2, catalog-caches.md (STEP-5)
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
| The board resets on its own write | D-9 records `shownRows` before the patch; T-5 |
| A section reads a row before its patch (ordering) | Every write applies its mutation synchronously before it returns; T-3 reads right after each call |

**Stop and report if:**

- A test needs `SourcePageModel.sync(from:)` called after a write to see the row (the page would still be reading a copy).
- `SourcePageView` or `SourcePageContent` needs a change for the page to read the handle (no view change is planned).
- A file under `Features/MetadataBoard` or `Features/CitationComposer` needs a change.
- `getSourceWorkspaceCalls` moves in T-3 or T-6 with D-11's effects (a declared refresh reloads on an effect this plan says it does not).
- An Artifact sheet write's copy-details rows fail to land without `applySavedMetadata` (D-7).

## 12. Open questions

None.

## 13. PR

**Title:** S18-06 — A Source page save changes only its rows in the cache
**Body:** objective in one sentence; what shipped against US-1 and US-2; AC evidence (T-1–T-7); deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-18/prs/S18-06-source-page-cache-patches.md`.
