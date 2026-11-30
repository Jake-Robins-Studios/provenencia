# S15-23 — The Source page copies its source-list entry

**Status:** Landed in [#1060](https://github.com/Jake-Robins-Studios/provenencia/pull/1060) (2026-11-30)
**Spike / slice:** Spike 15 · Slice 9 — Needed fields, unknown and supplied values
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S15-D19](../design/archive/S15-D19-copy-source-list-entry.md), board agreed 2026-11-30
**Board:** [Source page board](https://claude.ai/artifact/443NPNYmGErAmxgV1fBsFK), page *Source page*, section "Source menu": `d19-2` (the menu open), `d19-3` (no list format), `d19-4` (the toasts); `page`, `page-wide` show the ⋮ in the header. Read with the Artifact tool's `read`. The board moved the copy into a ⋮ Source menu (user, 2026-11-30). Not binding: its web copy writes `text/html`; the app writes RTF
**Depends on:** S15-16 (landed [#914](https://github.com/Jake-Robins-Studios/provenencia/pull/914)), S15-21 (landed [#930](https://github.com/Jake-Robins-Studios/provenencia/pull/930)), S15-03 (landed [#766](https://github.com/Jake-Robins-Studios/provenencia/pull/766)), S15-D19
**Blocks:** —
**Branch:** `s15-23-copy-source-list-entry`
**Version bump:** minor (the next minor after `main`'s `VERSION` when the PR opens; 0.60.1 → 0.61.0 at planning): a new action on the Source page and a new field on `SourceType` that old clients ignore ([`docs/versioning.md`](../../../versioning.md)); `VERSION`, `core/version.go`, every `MARKETING_VERSION` line in `macos/Provenencia.xcodeproj/project.pbxproj`
**Skills to load:** [`add-catalog-query`](../../../../.agents/skills/add-catalog-query/SKILL.md), [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md), [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`
**Context:** [`evidence-explained-citation-map.md` § 6.10](../evidence-explained-citation-map.md); [`docs/macos-client-patterns.md`](../../../macos-client-patterns.md) "Cache contract"; working rules "Boards flag needed fields; the engine decides the rows", "One render request for previews and the list entry", "Citations render on demand, from SQL", "One engine, in Go"
**Planned:** 2026-11-30 against `main` @ `0988172`
**Review:** [`S15-23-copy-source-list-entry.review.md`](S15-23-copy-source-list-entry.review.md) — Fits with changes, Ready with changes; 3 rounds (round 3 after the board moved the copy into a ⋮ menu); no open blocker

**Landed.** Differences from the plan:
- The version was 0.61.0 at implementation, so the bump is 0.61.0 → 0.62.0.
- Swift names the generated field `hasListFormat_p` (the `has` prefix collides with protobuf's presence accessor), so `mapSourceType` reads that; `CatalogSourceType.hasListFormat` is as planned.
- The two suites moved onto `SourcePageFixtures` keep their own extras (notes, artifacts, grades, graphs) after calling `makeSourcePageStore`; `SourceGraphFormModelTests` lost its unused `userID`.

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

A researcher on a Source page opens the header's new ⋮ Source menu and chooses **Copy source-list entry**: the Source's bibliography line, as its type's list format renders it, is copied as rich text with its italics and as plain text, and a toast shows what was copied. The menu also takes the header's Copy… and Delete icon buttons, as **Copy Source…** and **Delete Source…** (board, user 2026-11-30). The entry is rendered when the row is chosen and held nowhere (user, 2026-11-30). This replaces S15-D1's citation preview, which is not built (user, 2026-11-13).

**Why now.** S15-16 renders a Source's list form and S15-21 writes rich text to the pasteboard; nothing in the app copies the list entry yet.

**What stays.** The rest of the Source page; the Copy Source form and the DeleteImpact confirm the menu opens; the Sources list's row menu; the render request; full and short notes copied on the provenance sheet.

## 2. User stories

**US-1.** As a researcher on a Source page whose type has a list format, I choose ⋮ › Copy source-list entry and paste the entry into a rich-text editor with its italics.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | A Book Source: Author sort "Andreas, Alfred Theodore", title "History of the State of Kansas", Place of publication "Chicago", Publisher "A. T. Andreas", dated 1883; choose Copy source-list entry | The pasteboard holds "Andreas, Alfred Theodore. History of the State of Kansas. Chicago: A. T. Andreas, 1883." as plain text and as RTF with the title in italics; a success toast "Source-list entry copied" with that line as its message |
| AC-1.2 | A Census Source: Jurisdiction "Kansas. Ottawa County", Creator "U.S.", Schedule "population schedule", dated 1880 | "Kansas. Ottawa County. 1880 U.S. census, population schedule." |
| AC-1.3 | Clear Schedule on the board, choose the row again | "Kansas. Ottawa County. 1880 U.S. census." (each choice renders afresh, D-1) |
| AC-1.4 | Before the row is chosen | No render call is made |
| AC-1.5 | The menu reopened while the entry is built | The row reads "Building source-list entry…", disabled |

**US-2.** As a researcher, the menu holds the Source's actions and offers the copy only where there is a format.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Any Source page | The header's top right shows one ⋮ (tooltip and VoiceOver "More for SRC-2KB83, History of the State of Kansas"); no Copy… or Delete icon button |
| AC-2.2 | Its menu, for a type with a list format | Copy source-list entry, Copy Source…, Delete Source…, in that order |
| AC-2.3 | The type has no list format (blank `citation_list`) | Copy Source…, Delete Source… only |
| AC-2.4 | Copy Source… / Delete Source… | Open the Copy Source form / the DeleteImpact confirm, as the icon buttons did |
| AC-2.5 | A list format added on the Source type page, then this Source's page shown; or the type changed on the page | The row follows the type's row in the types list |

**US-3.** As a researcher, a choice that cannot copy tells me why.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | The render fails with `citations.invalid` | A danger toast "Couldn't build the source-list entry" with `L10n.Errors.message(for:)` as its message; nothing copied |
| AC-3.2 | The render fails with `sources.not_found` | `SourcePageContext.fail` sets `gone` (the page leaves); no toast |
| AC-3.3 | The format renders nothing for this Source | An info toast "Nothing to copy: the source-list entry is empty."; nothing copied |

## 3. Scope

| In | Covered by |
| --- | --- |
| `has_list_format` on `SourceType` from every type read (Go, proto, Swift) | STEP-1, STEP-2, AC-2.3, AC-2.5 |
| `CatalogCitationRender.isEmpty`, with the three existing emptiness checks moved onto it | STEP-3 |
| The page renders on choice, copies, and reports through toasts (SL-2, SL-4 – SL-6) | STEP-5, AC-1.1 – AC-1.5, AC-3.1 – AC-3.3 |
| The ⋮ Source menu replaces the header's two icon buttons (SL-1, SL-3) | STEP-6, AC-2.1 – AC-2.4 |
| Wide: the ⋮ at the header band's top right (SL-W1) | STEP-6, manual check 5 |
| Strings | STEP-4 |

| Out | Home |
| --- | --- |
| S15-D1's citation preview (rendered entry, full and short notes, Citation picker, Missing callout) | not planned (user, 2026-11-13) |
| Holding the rendered entry (a query key, a section model) | not planned (user, 2026-11-30: rendered on choice) |
| Copying several Sources' entries; the Sources list's row menu | not planned (descoped in the map); the row menu is unchanged |
| Full and short notes on the Source page | not planned: copied on the provenance sheet (S15-21) |
| The list-below hint on Artifact and graph boards | S15-66 |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Type reads | `core/database/sourcetypes/sourcetypes.go` `columns`, `scanType`, `Type`; every reader (`List`, `GetByID`, `GetByIDTx`, `GetManyTx`, `Lookup`, `updateTx`'s re-read through `getByIDTx`) goes through them | No reader says whether the type has a list format; `citation_list` is read only by `formats.go` |
| Blank format | `core/database/sourcetypes/formats.go` `Formats.Parse` | Skips a form when `strings.TrimSpace(text) == ""`, inline; `RenderPreview` decides "renders nothing" through it |
| Type on the wire | `api/proto/engine.proto` `message SourceType` (fields 1 – 8); `api/ffi/handlers/source_defs.go` `sourceTypeProto` | No format flag |
| Type in Swift | `macos/App/Platform/GenealogyStore.swift` `CatalogSourceType`; `GoStore.swift` `mapSourceType`; `WorkspaceSession.sourceType(id:)` (`WorkspaceSession+SourceTypes.swift`) | The page's types list is warmed by `SourcePageModel.warmFromSession`; a format save patches its row (`SourceTypePageModel` save: `.updatedSourceType(updated)`) |
| Render call | `GenealogyStore.renderCitationPreview(projectDir:form:format:fieldChoices:sourceID:)` → `CatalogCitationPreview` (`render`, `missing`, `diagnostics`); `core/database/citationrender/preview.go` `RenderPreview` | Renders `.list` against a Source; a blank format answers an empty render. Only the format editor calls it |
| Render value | `CatalogCitationRender` (`GenealogyStore.swift`); its `styled` extension in `macos/App/Platform/CitationLineDisplay.swift` | "Renders nothing" is tested on `runs` in three places: `PVProvenanceSheetContent.isFormatted`, `PVProvenanceRecordRow.copies`, `SourceTypeFormatsSection.swift:409` |
| Pasteboard write | `macos/App/DesignSystem/Components/ClipboardButton/PVClipboardButton.swift` `PVClipboardPayload`, `PVClipboardCopyState.writeToGeneralPasteboard(_:)` (static) | Writes RTF with italics and plain text |
| Header | `macos/App/Features/Sources/SourcePageIdentityHeader.swift` `copySourceButton`, `deleteSourceButton` | Two icon buttons at the top right (`sources.page.copySource`, `sources.page.deleteSource`) calling `model.openCopy()` and `model.askDeleteSource()` |
| Menu precedent | `macos/App/Features/Sources/SourcesOutline.swift` `SourcesRowMenu` (`Actions`, `items(for:graphs:actions:)`, tested in `SourcesOutlineTests`); `macos/App/Features/MetadataBoard/MetadataBoardView.swift` row menu: `PVMenuButton(…, variant: .ghost, size: .sm, icon: .ellipsis, iconOnly: true, menuEdge: .trailing, …)`; `PVActionMenuItem` (`DesignSystem/Components/ContextMenu/PVActionMenu.swift`) | Items are built per render; each action runs after the menu closes |
| Failure door | `macos/App/Features/Sources/SourcePageContext.swift` `fail(_:)` | `sources.not_found` → sets `gone`, returns nil; anything else → its message |
| Fake | `macos/App/Platform/FakeStore.swift` `previewReplies`, `previewCalls`, `previewError`, `sourceNotFound`, `sourceTypesByProject` | Ready for tests |
| Tests | `core/database/sourcetypes/sourcetypes_test.go`; `api/ffi/handlers/source_defs_test.go` `TestUpdateSourceType`; `macos/ProvenenciaTests/SourcePageModelTests.swift` (`makeStore`, `makeModel`) | — |

**Precedent.** `SourceType.suggested_field_count` and `icon_key`: a value in the type's read, mapped by `sourceTypeProto` and `mapSourceType`; copy that path. The Metadata row's ⋮ (`MetadataBoardView`, S15-41 #1045) is the menu to copy.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | Choosing the row renders the list form and copies the result; nothing holds it | User, 2026-11-30 | A query key or section model holding the render |
| D-2 | The row shows when `SourceType.has_list_format`: `columns` reads `citation_list`, `scanType` sets the flag through `blankFormat` *(new)*, which `Formats.Parse` also calls | User, 2026-11-30; one blank rule for the flag and the render; every type read carries it | SQL `TRIM` (spaces only); a `citationFormats` read per page |
| D-3 | The call is `form: .list, format: nil, fieldChoices: [:], sourceID: context.sourceID` | Working rule "One render request for previews and the list entry" | — |
| D-4 | Outcomes: not `isEmpty` → write `PVClipboardPayload(plain: render.plain, rich: render.styled)`, then a success toast (title `toastSourceListEntryCopiedTitle`, message `render.plain`); empty → info toast, nothing written; error → `context.fail(error)`, and when it returns a message a danger toast with it, nothing written | Board `d19-4`; `fail` is the page's one door for a deleted Source; the toast announces itself, so no separate announcement | A second not-found check beside `fail`; the kit button's check glyph (the menu has closed) |
| D-5 | The model writes through an injected `writeClipboard: (PVClipboardPayload) -> Void`, defaulting to `PVClipboardCopyState.writeToGeneralPasteboard` | Tests read the payload without the real pasteboard, as `PVClipboardCopyState` does | — |
| D-6 | "Renders nothing" is `CatalogCitationRender.isEmpty` (`runs.isEmpty`); the three existing checks move onto it | One definition of an empty render | `plain.isEmpty` beside `runs.isEmpty` |
| D-7 | The menu is `PVMenuButton` as the Metadata row's ⋮, at size `.md`, `variant: .ghost`, `menuEdge: .trailing`; its rows come from `SourcePageMenu.items` *(new)*, shaped as `SourcesRowMenu`; Delete Source… is a plain row (board `d19-2`), the DeleteImpact confirm carries the danger | Board `d19-2`; every menu builds its rows on a menu type beside its view; models keep interaction state only | Rows built in `SourcePageModel`; a danger tone on `PVActionMenuItem` |
| D-8 | `PVActionMenuModifier` re-seeds its keyboard when `PVActionMenuItem.keyboard(items)` changes while the menu is open, so a row whose title or enabled state changes ("Building…" → enabled) is reachable by ↑/↓ and type-select | The rows already redraw while open; the keyboard was seeded only at open. The fix is in the kit, so every action menu gains it | Accepting a keyboard that skips an enabled row |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `sourcetypes.Type.HasListFormat` *(new)*; `citation_list|COALESCE(%s, '')` the seventh column of `columns`, scanned into a local; `func blankFormat(text string) bool` *(new, `formats.go`)*, `strings.TrimSpace(text) == ""` | field, func | `Type.SuggestedFields`; `Formats.Parse`'s inline blank test | Every reader needs it; `Parse` calls `blankFormat` in place of its inline test |
| `SourceType.has_list_format = 9` *(new)* | proto field | `suggested_field_count` | — |
| `CatalogSourceType.hasListFormat: Bool = false` *(new)* | field | `suggestedFieldCount` | — |
| `CatalogCitationRender.isEmpty` *(new)*, in `CitationLineDisplay.swift` beside `styled` | property | the three `runs.isEmpty` checks in § 4 | Replaces them (D-6) |
| `SourcePageModel.offersSourceListEntry: Bool` *(new)*: `context.session.sourceType(id: source.sourceTypeID)?.hasListFormat == true` (false while the types list is unloaded or lacks the id) | property | `[CatalogSourceType].iconKey(forTypeID:)` | `sourceType(id:)` already reads the session's list |
| `SourcePageModel.isBuildingSourceListEntry` *(new, `private(set)`)* and `copySourceListEntry() async` *(new)* | property, func | `SourceTypeFormatsModel.applyPreview` (`macos/App/Features/SourceTypes/SourceTypeFormatsModel.swift`) | The format editor previews unsaved text with debounce and diagnostics; this renders saved text once |
| `enum SourcePageMenu` *(new)*, beside the header in `SourcePageIdentityHeader.swift`: `struct Actions { copyListEntry, copySource, deleteSource: () -> Void }` and `static func items(offersListEntry: Bool, isBuilding: Bool, actions: Actions) -> [PVActionMenuItem]` | type | `SourcesRowMenu` (`SourcesOutline.swift`), `MetadataBoardRowMenu.items` | Same shape; the page's own rows |
| `PVActionMenuModifier` `.onChange(of: PVActionMenuItem.keyboard(items))` *(new)*: while `state.isPresented`, `keyboard = now ?? .inactive` | modifier change | the open-time seed in the same modifier | D-8 |
| `macos/ProvenenciaTests/SourcePageFixtures.swift` *(new)*: `makeSourcePageStore(projectDir:sourceID:source:types:metadata:)` and `makeSourcePageModel(store:projectDir:sourceID:session:writeClipboard:)` | test helper | `SourcePageModelTests` and `SourceGraphFormModelTests` private `makeStore`/`makeModel` | A third copy is extracted; both suites move onto it |
| `SourcePageModel.init(…, writeClipboard:)` *(new parameter, defaulted)* | param | `PVClipboardCopyState.init(write:)` | D-5 |
| L10n keys in § 6 Strings *(new)* | key | `L10n.Sources.metadataRowMenuLabel(field:)`; `copySourceEntry` | Board copy; `copySourceEntry` ("Copy…") stays for the Sources list's row menu |
| `macos/ProvenenciaTests/SourceListEntryTests.swift` *(new)* | test file | `SourcePageModelTests` | Uses `SourcePageFixtures`; toasts compared through `ToastFixtures` (`cards`) |

Searched and not reused: `ProvenanceSheetHost` with `CatalogQueryKey.provenanceSheet` and `LatestCall` (both hold or sequence results; D-1 holds none, and `isBuildingSourceListEntry` disables the row while one render runs); `PVClipboardButton` (its check glyph confirms a click on itself; a menu row closes first, so the toast confirms).

**Builds on.** The types list key and its `.updatedSourceType` patch; `PVMenuButton` and `PVActionMenuItem`; `PVClipboardCopyState.writeToGeneralPasteboard`; `SourcePageContext.fail`; `FakeStore.previewReplies`.
**Deletes.** `SourcePageIdentityHeader.copySourceButton`, `deleteSourceButton` and their identifiers; `L10n.Sources.deleteSource` and its `Localizable.xcstrings` entry (`sources.page.deleteSource`, the icon button its only caller); the three inline `runs.isEmpty` checks.
**Next adds.** Another Source action (Move Source, Export) is one row in `SourcePageMenu.items` and one closure in `Actions`. If [`docs/ideas/citation-formats-apart-from-types.md`](../../../ideas/citation-formats-apart-from-types.md) lets a Source choose its own format, the flag moves from the type to the Source's read.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| The Source page calls `renderCitationPreview` | `RenderPreview` with a Source target | Each choice names `context.sourceID`; a deleted Source answers `sources.not_found` → `fail` (AC-3.2); a blank format is not offered (D-2) and an empty render toasts (AC-3.3) |
| Copy Source… and Delete Source… reached through a menu | `SourcePageModel.openCopy`, `askDeleteSource` | Unchanged calls; each runs after the menu closes, so the form and the confirm open over a closed menu |

### Scale

None — no write, list or loop changes: one small read per choice; every type read gains one text column over the seed's 26 types plus the researcher's own.

### Edges

- **Assumptions.** `has_list_format` and `RenderPreview` agree on "blank" through `blankFormat` (T-1's `"\t\n"` row). A stored list format that does not parse is offered and renders nothing → AC-3.3 (format saves refuse text with diagnostics, so this needs a hand-edited catalog). AC-3.1 is defensive: with D-3's arguments the engine returns `citations.invalid` for no reachable input; the fake drives it.
- **Neighbors.** A list format of only whitespace → not offered. A format whose required placeholders have no value still renders its literal text ("1880 census.") and copies it; the board flags the missing fields.
- **Removed inputs.** The type changed on the page → the row follows the new type's row (AC-2.5). A format removed elsewhere while this page is open → the row stays until the types row is patched; a choice renders empty → AC-3.3.
- **Real data.** All 26 seeded types define a `List:` in `core/database/sourcevocab/registry.go`, so every seeded type offers the row and only a researcher's own type can lack it; T-1b pins it over the installed seed.
- **Untrusted size.** None — one Source's values; the engine bounds the render.

### Schema

None — `citation_list` exists; no migration.

### Go core

| Package | Change |
| --- | --- |
| `core/database/sourcetypes` | D-2 per Codebase fit |

### FFI

`api/proto/engine.proto` `SourceType`: `bool has_list_format = 9;` *(new)*, commented "True when the type's stored list format is not blank." `sourceTypeProto` sets it. Regenerate with `./scripts/generate-proto.sh`.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| ⋮ Source menu | `PVMenuButton(L10n.Sources.sourceMenuLabel(ref: source.ref, title: source.title), variant: .ghost, size: .md, icon: .ellipsis, iconOnly: true, menuEdge: .trailing, accessibilityIdentifier: "sources.page.sourceMenu", items: model.sourceMenuItems)` | `SourcePageIdentityHeader`, in place of the two icon buttons | `d19-2` |
| Rows | `SourcePageMenu.items`, in order: `copySourceListEntry` (only when `offersListEntry`; title `buildingSourceListEntry` and `isEnabled: false` while `isBuilding`), `sourceMenuCopy`, `sourceMenuDelete`; identifiers `sources.page.sourceMenu.copySourceListEntry`, `.copySource`, `.deleteSource`. The header passes `model.offersSourceListEntry`, `model.isBuildingSourceListEntry` and `Actions(copyListEntry: { Task { await model.copySourceListEntry() } }, copySource: { model.openCopy() }, deleteSource: { Task { await model.askDeleteSource() } })` | `SourcePageIdentityHeader.swift` | `d19-2`, `d19-3` |
| Toasts | `context.session.toasts.add(tone:title:message:)` | `copySourceListEntry` | D-4, `d19-4` |

Wide: the ⋮ sits at the header band's top right, as the buttons did. Accessibility: the menu button's label names the Source; the toast announces itself.

### Strings

L10n keys in `L10n.Sources`, with `macos/App/Resources/Localizable.xcstrings` entries and comments:

| Key *(new)* | String key | English | Comment |
| --- | --- | --- | --- |
| `sourceMenuLabel(ref:title:)` | `sources.page.sourceMenuLabel` | More for %1$@, %2$@ | Tooltip and VoiceOver label of the Source page header's ⋮ menu; the Source's ref and title |
| `copySourceListEntry` | `sources.page.sourceMenu.copySourceListEntry` | Copy source-list entry | Source menu row that copies the Source's bibliography entry |
| `buildingSourceListEntry` | `sources.page.sourceMenu.buildingSourceListEntry` | Building source-list entry… | The same row, disabled, while the entry is built |
| `sourceMenuCopy` | `sources.page.sourceMenu.copySource` | Copy Source… | Source menu row that opens the Copy Source form |
| `sourceMenuDelete` | `sources.page.sourceMenu.deleteSource` | Delete Source… | Source menu row that opens the delete confirm |
| `toastSourceListEntryCopiedTitle` | `sources.toast.sourceListEntryCopied.title` | Source-list entry copied | Success toast title; its message is the entry |
| `toastSourceListEntryFailedTitle` | `sources.toast.sourceListEntryFailed.title` | Couldn't build the source-list entry | Danger toast title |
| `toastSourceListEntryEmptyTitle` | `sources.toast.sourceListEntryEmpty.title` | Nothing to copy: the source-list entry is empty. | Info toast title |

Removed: `L10n.Sources.deleteSource` (`sources.page.deleteSource`, "Delete source"). Changed: `copySourceEntry`'s comment becomes "Sources list row menu entry that opens the Copy Source form" (the Source page no longer uses it).

## 7. Steps

**STEP-1 — The type says whether it has a list format**
Files: `core/database/sourcetypes/sourcetypes.go`, `formats.go`, `sourcetypes_test.go`, `core/database/sourcevocab/sourcevocab_test.go`. Skill: `add-catalog-query`; rule `go-tests.mdc`.
Do: D-2 per Codebase fit.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/sourcetypes/... ./core/database/sourcevocab/... ./core/database/citationrender/...` passes with T-1, T-1b.

**STEP-2 — The flag crosses FFI**
Files: `api/proto/engine.proto`, `api/proto/engine/engine.pb.go`, `macos/App/Platform/Generated/engine.pb.swift`, `api/ffi/handlers/source_defs.go`, `source_defs_test.go`, `GenealogyStore.swift`, `GoStore.swift`. Skill: `add-ffi-handler`.
Do: § 6 FFI (the script needs `protoc`, `protoc-gen-go` and `protoc-gen-swift`); `CatalogSourceType.hasListFormat`, mapped in `mapSourceType`.
Check: `CGO_ENABLED=1 go test -tags fts5 ./api/...` passes with T-2; the app builds.

**STEP-3 — One empty-render rule**
Files: `CitationLineDisplay.swift`, `macos/App/DesignSystem/Recipes/ProvenanceSheet/PVProvenanceSheetContent.swift`, `macos/App/DesignSystem/Recipes/ProvenanceSheet/PVProvenanceRecordRow.swift`, `macos/App/Features/SourceTypes/SourceTypeFormatsSection.swift`.
Do: D-6.
Check: the app builds; the provenance sheet and format editor tests stay green.

**STEP-4 — Strings**
Files: `macos/App/Platform/L10n.swift`, `macos/App/Resources/Localizable.xcstrings`. Skill: `add-localized-string`.
Do: § 6 Strings, the new keys; `deleteSource` goes in STEP-6 with its caller.
Check: the app builds.

**STEP-5 — The page copies its entry**
Files: `SourcePageModel.swift`, `macos/App/Platform/FakeStore.swift` (`previewHold`), `macos/ProvenenciaTests/SourcePageFixtures.swift` *(new)*, `SourcePageModelTests.swift`, `SourceGraphFormModelTests.swift`, `macos/ProvenenciaTests/SourceListEntryTests.swift` *(new)*. Skill: `add-swift-test`.
Do first: move both suites onto `SourcePageFixtures` with no behavior change; their tests stay green.
Do: `offersSourceListEntry`, `isBuildingSourceListEntry`, `copySourceListEntry()` (sets building, renders, applies D-4, clears building on every path) and `writeClipboard` per D-3 – D-5.
Check: T-3 – T-6 pass.

**STEP-6 — The ⋮ Source menu**
Files: `SourcePageIdentityHeader.swift`, `macos/App/DesignSystem/Components/ContextMenu/PVActionMenu.swift`, `L10n.swift`, `Localizable.xcstrings`, `SourceListEntryTests.swift`. Skill: `add-ui-component`.
Do: `SourcePageMenu` and the menu per § 6 macOS; D-8; delete what **Deletes** names in the header and strings.
Check: T-7 passes; manual check 1 – 6.

**STEP-7 — Docs**
Files: `../completed.md`, `../deployment-plan.md` (map row; the S15-D19 links), this plan (status), `../design/S15-D19-copy-source-list-entry.md` → `../design/archive/` with every link to it updated (`rg S15-D19-copy-source-list-entry docs`), `../design/README.md`.
Do: per the Definition of done; the version bump.
Check: `python3 scripts/check-plan-docs.py` passes.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

Swift errors: `CoreInvokeError.coded(status: 1, code: "citations.invalid", kind: .user, params: [])`, as `UnpromoteFlowTests` builds them; `FakeStore.sourceNotFound`.

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `sourcetypes_test.go` `TestHasListFormat` *(new)*, table | stored list "" → false; "   " → false; "\t\n" → false; `{source.title}.` → true; through `List`, `GetByID` and `UpdateWithFormats`'s returned type; `blankFormat` and `Parse` agree on each row | AC-2.3, AC-2.5, D-2 |
| T-1b | Go | `core/database/sourcevocab/sourcevocab_test.go` `TestSeededTypesHaveListFormat` *(new)* | after `Install`, `sourcetypes.List` → all 26 seeded types `HasListFormat` | D-2 |
| T-2 | Go | `source_defs_test.go` `TestUpdateSourceType` (extend), two cases on a type the case creates with no formats | `formats.list` = `{source.title}.` (full, short blank) → reply `SourceType.has_list_format` true; `formats.full` = `{source.title}.`, list blank → false | AC-2.5 |
| T-3 | Swift | `SourceListEntryTests` `copiesTheRenderedEntry` *(new)* | a Book type with `hasListFormat`, `previewReplies[.list]` = runs "Andreas, Alfred Theodore. " + italic "History of the State of Kansas" + ". Chicago: A. T. Andreas, 1883." → no call before `copySourceListEntry()`; then one call per D-3; one write whose `plain` is the whole line and `rich` has one `.emphasized` run; one success toast with that line as message | AC-1.1, AC-1.4, D-3 – D-5 |
| T-4 | Swift | `failureAndEmptyToasts` *(new)* | `previewError` `citations.invalid` → no write, one danger toast "Couldn't build the source-list entry"; empty reply → no write, one info toast "Nothing to copy: the source-list entry is empty." | AC-3.1, AC-3.3, D-4 |
| T-5 | Swift | `notFoundLeavesWithoutAToast` *(new)* | `previewError = FakeStore.sourceNotFound` → no write, no toast, `model.gone` set | AC-3.2 |
| T-6 | Swift | `buildingWhileTheRenderRuns` *(new)* | while the render is held by `FakeStore.previewHold` *(new: a `FakeHold` awaited in `renderCitationPreview`, as `provenanceRecordsHold` is in `getProvenanceRecords`)* → `isBuildingSourceListEntry` true; after → false, on success, empty and failure | AC-1.5 |
| T-8 | Swift | `PVContextMenuTests` `actionMenuKeyboardFollowsRowChanges` *(new)* | `PVActionMenuItem.keyboard` for rows [disabled "Building…", A, B] differs from [enabled "Copy…", A, B] (the value D-8's `onChange` watches); the second's `disabledRows` is empty | D-8 |
| T-7 | Swift | `menuRowsFollowTheType` *(new)* | `SourcePageMenu.items(offersListEntry: true, isBuilding: false, …)` → identifiers `…copySourceListEntry`, `…copySource`, `…deleteSource`; `offersListEntry: false` → `…copySource`, `…deleteSource`; `isBuilding: true` → first row titled "Building source-list entry…", disabled. And `offersSourceListEntry` on a model whose store's `sourceTypesByProject` holds the Source's type with `hasListFormat` → true after `warmFromSession`; without warming (types list empty) → false | AC-1.5, AC-2.2, AC-2.3, D-7 |

AC-1.2, AC-1.3, AC-2.1 and AC-2.4 are the manual check.

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `SourcePageModelTests`, the provenance sheet tests.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left (`L10n.Sources.deleteSource`, `sources.page.copySource`, `sources.page.deleteSource`); `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated; every link to it updated
- [ ] Domain doc updated if a rule in docs/*.md changed: none expected
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

Use the seeded Book and Census types and a type you add with no formats.

1. Any Source page: the header's top right shows only ⋮; hover reads "More for SRC-…, <title>". Copy Source… opens the Copy Source form; Delete Source… opens the delete confirm.
2. Book Source per AC-1.1: ⋮ › Copy source-list entry; the success toast shows the line. Paste into TextEdit (rich text): the title is italic. Paste into a plain-text field: the same line.
3. Census Source per AC-1.2, then AC-1.3.
4. Change the Census Source's type to the one with no formats: the menu has Copy Source… and Delete Source… only. On that type's page add the list format `{source.title}.`; back on the Source page the row returns and copies the title with a period.
5. Widen the window past a 1600pt pane: the ⋮ sits at the header band's top right.
6. The render is quick, so check D-8 in a debug build with a breakpoint in `copySourceListEntry` after the render starts: reopen ⋮, the row reads "Building source-list entry…"; continue; ↓ now lands on Copy source-list entry.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| The types list row is not patched after a format save | T-2 and manual check 4 |

**Stop and report if:**

- `UpdateWithFormats` returns the type without re-reading it when only the formats changed (the patched row would keep the old flag).
- Re-seeding the keyboard while open (D-8) breaks an existing `PVContextMenuTests` case.
- A test or guidance file other than those in § 4 names `sources.page.copySource` or `sources.page.deleteSource`.

## 12. Open questions

None.

## 13. PR

**Title:** S15-23 — The Source page copies its source-list entry
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-15/prs/S15-23-copy-source-list-entry.md`.
