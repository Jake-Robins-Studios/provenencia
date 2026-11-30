# S15-23 — The Source page copies its source-list entry

**Status:** Blocked — on board S15-D19
**Spike / slice:** Spike 15 · Slice 9 — Needed fields, unknown and supplied values
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S15-D19](../design/S15-D19-copy-source-list-entry.md), board not agreed yet
**Board:** — (to be drawn on the [Source page board](https://claude.ai/artifact/443NPNYmGErAmxgV1fBsFK), page *Source page*, frames `d19-1a`, `d19-1b`, `d19-2`, `d19-3`, `d19-4`; the implementer reads it with the Artifact tool's `read`). Until the board is agreed, the brief's § 4 and § 6 are the design
**Depends on:** S15-16 (landed [#914](https://github.com/Jake-Robins-Studios/provenencia/pull/914)), S15-21 (landed [#930](https://github.com/Jake-Robins-Studios/provenencia/pull/930)), S15-03 (landed [#766](https://github.com/Jake-Robins-Studios/provenencia/pull/766)), S15-D19
**Blocks:** —
**Branch:** `s15-23-copy-source-list-entry`
**Version bump:** minor (the next minor after `main`'s `VERSION` when the PR opens; 0.60.1 → 0.61.0 at planning): a new action on the Source page and a new field on `SourceType` that old clients ignore ([`docs/versioning.md`](../../../versioning.md)); `VERSION`, `core/version.go`, every `MARKETING_VERSION` line in `macos/Provenencia.xcodeproj/project.pbxproj`
**Skills to load:** [`add-catalog-query`](../../../../.agents/skills/add-catalog-query/SKILL.md), [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md), [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`
**Context:** [`evidence-explained-citation-map.md` § 6.10](../evidence-explained-citation-map.md); [`docs/macos-client-patterns.md`](../../../macos-client-patterns.md) "Cache contract"; working rules "Boards flag needed fields; the engine decides the rows", "One render request for previews and the list entry", "Citations render on demand, from SQL", "One engine, in Go"
**Planned:** 2026-11-30 against `main` @ `0988172`
**Review:** [`S15-23-copy-source-list-entry.review.md`](S15-23-copy-source-list-entry.review.md) — Fits with changes, Ready with changes; 2 rounds (round 1 Reshape, reshaped on the user's answer 2026-11-30); no open blocker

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

A researcher on a Source page copies the Source's source-list entry (the bibliography line its type's list format renders) with one click, as rich text with its italics and as plain text, to paste into a write-up. The button sits in the Metadata section's header and shows only when the Source's type has a list format. The entry is rendered when the button is clicked and is not held anywhere (user, 2026-11-30: a rare action needs no cache). This replaces S15-D1's citation preview, which is not built (user, 2026-11-13).

**Why now.** S15-16 renders a Source's list form and S15-21 writes rich text to the pasteboard; nothing in the app shows or copies the list entry yet.

**What stays.** The rest of the Source page, its boards and their flags; the render request; full and short notes stay copied on the provenance sheet.

## 2. User stories

**US-1.** As a researcher on a Source page whose type has a list format, I click **Source list** in the Metadata header and paste the entry into a rich-text editor with its italics.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | A Book Source: Author sort "Andreas, Alfred Theodore", title "History of the State of Kansas", Place of publication "Chicago", Publisher "A. T. Andreas", dated 1883; click Source list | The pasteboard holds "Andreas, Alfred Theodore. History of the State of Kansas. Chicago: A. T. Andreas, 1883." as plain text and as RTF with the title in italics |
| AC-1.2 | A Census Source: Jurisdiction "Kansas. Ottawa County", Creator "U.S.", Schedule "population schedule", dated 1880; click Source list | "Kansas. Ottawa County. 1880 U.S. census, population schedule." |
| AC-1.3 | Clear Schedule on the board, click again | "Kansas. Ottawa County. 1880 U.S. census." (each click renders afresh, D-1) |
| AC-1.4 | After a copy | The kit's check and announcement "Source-list entry copied" |
| AC-1.5 | Before the click | No render call is made |

**US-2.** As a researcher, I see the button only where there is a format to copy.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | The Source's type has no list format (blank `citation_list`) | No Source list button; Add field unchanged |
| AC-2.2 | The type's list format is added on the Source type page, then the Source page is shown | The button shows (the types list row is patched by the type save) |
| AC-2.3 | The Source's type is changed to one with no list format | The button goes |

**US-3.** As a researcher, a click that cannot copy tells me why.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | The render fails with `citations.invalid` | A danger toast titled "Couldn't build the source-list entry" with `L10n.Errors.message(for:)` as its message; nothing copied, no check |
| AC-3.2 | The render fails with `sources.not_found` | `SourcePageContext.fail` sets `gone` (the page leaves); no toast |
| AC-3.3 | The format renders nothing for this Source (every placeholder in an optional group, none answered) | An info toast "Nothing to copy: the source-list entry is empty."; nothing copied |
| AC-3.4 | A second click while the first is rendering | Ignored: the button is disabled until the first click settles |

## 3. Scope

| In | Covered by |
| --- | --- |
| `has_list_format` on `SourceType` from every type read (Go, proto, Swift) | STEP-1, STEP-2, AC-2.1 – AC-2.3 |
| `PVClipboardButton` copies a payload it loads on click | STEP-3, AC-1.4, AC-3.4 |
| The page renders on click and maps the outcomes (SL-2, SL-4, SL-5, SL-6) | STEP-4, AC-1.1 – AC-1.3, AC-1.5, AC-3.1 – AC-3.3 |
| The button in the Metadata header, before Add field, only for a type with a list format (SL-1, SL-3) | STEP-6, AC-2.1 |
| Wide: unchanged, the button in Metadata's header in the side column (SL-W1) | STEP-6, manual check 5 |
| `CatalogCitationRender.isEmpty`, with the three existing emptiness checks moved onto it | STEP-4 |
| Strings | STEP-5 |

| Out | Home |
| --- | --- |
| S15-D1's citation preview (rendered entry, full and short notes, Citation picker, Missing callout) | not planned (user, 2026-11-13) |
| Holding the rendered entry (a query key, a section model) | not planned (user, 2026-11-30: rendered on click) |
| Copying several Sources' entries from the Sources list | not planned (descoped in the map) |
| Full and short notes on the Source page | not planned: copied on the provenance sheet (S15-21) |
| The list-below hint on Artifact and graph boards | S15-66 |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Type reads | `core/database/sourcetypes/sourcetypes.go` `columns`, `scanType`, `Type`; every reader (`List`, `GetByID`, `GetByIDTx`, `GetManyTx`, `Lookup`, `updateTx`'s re-read) goes through them | No reader says whether the type has a list format; `citation_list` is read only by `formats.go` |
| Type on the wire | `api/proto/engine.proto` `message SourceType` (fields 1 – 8); `api/ffi/handlers/source_defs.go` `sourceTypeProto` | No format flag |
| Type in Swift | `macos/App/Platform/GenealogyStore.swift` `CatalogSourceType`; `GoStore.swift` `mapSourceType`; `SourcePageContext.types` (the session's `sourceTypesHandle`) | The page has every type's row, warmed by `SourcePageModel.warmFromSession` |
| Types row after a format save | `macos/App/Features/SourceTypes/SourceTypePageModel.swift` save: `session.apply(effects, .updatedSourceType(updated))` | Patches the types list with the row `UpdateWithFormats` re-read |
| Render call | `GenealogyStore.renderCitationPreview(projectDir:form:format:fieldChoices:sourceID:)` → `CatalogCitationPreview` (`render`, `missing`, `diagnostics`); `core/database/citationrender/preview.go` `RenderPreview` | Renders `.list` against a Source; a blank format answers an empty render. Only the format editor calls it |
| Render value | `CatalogCitationRender` (`GenealogyStore.swift`); its `styled` extension in `macos/App/Platform/CitationLineDisplay.swift` | Italics marked `.emphasized` for the clipboard. "Renders nothing" is tested on `runs` in three places: `PVProvenanceSheetContent.isFormatted`, `PVProvenanceRecordRow.copies`, `SourceTypeFormatsSection.swift:409` |
| Copy button | `macos/App/DesignSystem/Components/ClipboardButton/PVClipboardButton.swift` `PVClipboardButton`, `PVClipboardCopyState.copy(_:rich:)` | Copies the text it was built with; no way to load the payload on click |
| Metadata header | `macos/App/Features/Sources/SourcePageMetadataView.swift` `SourcePageMetadataView` | `PVSectionHeader` actions hold only Add field |
| Failure door | `macos/App/Features/Sources/SourcePageContext.swift` `fail(_:)` | `sources.not_found` → sets `gone`, returns nil; anything else → its message |
| Fake | `macos/App/Platform/FakeStore.swift` `previewReplies`, `previewCalls`, `previewError`, `sourceTypesByProject` | Ready for tests |
| Tests | `core/database/sourcetypes/sourcetypes_test.go` `TestUpsertLookupList`, `TestCreateUpdateGetByID`; `api/ffi/handlers/source_defs_test.go` `TestUpdateSourceType`; `macos/ProvenenciaTests/PVClipboardButtonTests.swift`; `macos/ProvenenciaTests/SourcePageModelTests.swift` (`makeStore`, `makeModel`) | — |

**Precedent.** `SourceType.suggested_field_count` and `icon_key`: a derived value in the type's one column list, mapped by `sourceTypeProto` and `mapSourceType`; copy that path. [#930](https://github.com/Jake-Robins-Studios/provenencia/pull/930) (S15-21) `PVProvenanceRecordRow.copyButton` is the labelled rich copy button to copy.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | A click renders the list form and copies the result; nothing holds it | User, 2026-11-30; every click is fresh, so no refresh signal | A query key or section model holding the render: a cache for a rare action |
| D-2 | Whether the button shows comes from `SourceType.has_list_format`: `columns` reads `citation_list` and `scanType` sets the flag through `blankFormat` *(new)*, the one blank test `Formats.Parse` also calls, so every type read carries it and it agrees with the render | User, 2026-11-30; the page already holds the types list, and a format save patches its row | A `citationFormats` read per page: a second read for one bit |
| D-3 | `PVClipboardButton` gains a loading form: an async `load` returns the payload or nil; nil copies nothing, shows no check and announces nothing; the button is disabled while it loads (contract in § 6 macOS) | The copy is the kit's; the async source is the caller's | A page-local copy button: a second copy control |
| D-4 | The call is `form: .list, format: nil, fieldChoices: [:], sourceID: context.sourceID` | Working rule "One render request for previews and the list entry" | — |
| D-5 | Outcomes: a render that is not `isEmpty` → `PVClipboardPayload(plain: render.plain, rich: render.styled)`; an empty render → info toast `toastSourceListEntryEmptyTitle`, nil; an error → `context.fail(error)`, and when it returns a message a danger toast titled `toastSourceListEntryFailedTitle` with that message, nil | User, 2026-11-30: a toast; `fail` is the page's one door for a deleted Source | Its own not-found check: a second rule beside `fail` |
| D-6 | "Renders nothing" is `CatalogCitationRender.isEmpty` (`runs.isEmpty`); the three existing checks move onto it | One definition of an empty render | `plain.isEmpty` beside `runs.isEmpty` |
| D-7 | Placement and look are SL-1 (user, 2026-11-30) | — | Page header; icon only |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `sourcetypes.Type.HasListFormat` *(new)*; `citation_list|COALESCE(%s, '')` the seventh column of `columns`, scanned into a local; `func blankFormat(text string) bool` *(new, `formats.go`)*, `strings.TrimSpace(text) == ""`, which `Formats.Parse` calls in place of its inline test | field, func | `Type.SuggestedFields` (a subquery on `List` only); `Formats.Parse`'s inline blank test | Every reader needs it, including `updateTx`'s re-read that patches the list row; one blank rule for the flag and the render |
| `SourceType.has_list_format = 9` *(new)* | proto field | `suggested_field_count` | — |
| `CatalogSourceType.hasListFormat: Bool = false` *(new)* | field | `suggestedFieldCount` | — |
| `PVClipboardButton.init(load:word:label:copiedAnnouncement:size:)` *(new)*, `load: @MainActor () async -> PVClipboardPayload?`; `PVClipboardCopyState.copy(loading:) async` *(new)* and `private(set) var isLoading` *(new)* | component init, func | `PVClipboardButton(text:rich:word:…)`, `PVClipboardCopyState.copy(_:rich:)` | Extends the one copy control (D-3) |
| `SourcePageModel.offersSourceListEntry: Bool` *(new)*, `context.session.sourceType(id: source.sourceTypeID)?.hasListFormat == true` (false while the types list is unloaded or lacks the id), and `sourceListEntry() async -> PVClipboardPayload?` *(new)* | property, func | `SourceTypeFormatsModel.applyPreview` (`macos/App/Features/SourceTypes/SourceTypeFormatsModel.swift`) | The format editor previews unsaved text with debounce and diagnostics; this renders saved text once |
| `CatalogCitationRender.isEmpty` *(new)* | property | the three `runs.isEmpty` checks in § 4 | Replaces them (D-6) |
| L10n keys in § 6 Strings *(new)* | key | `L10n.ProvenanceSheet.copyWordFull`, `copyFullCitation`, `fullCitationCopied` | Named the same way |
| `macos/ProvenenciaTests/SourceListEntryTests.swift` *(new)* | test file | `SourcePageModelTests` | Its helpers are private; copy `makeStore`/`makeModel` into the new suite as `SourcePageModelTests` builds them |

Searched and not reused: `ProvenanceSheetHost` with `CatalogQueryKey.provenanceSheet` and `LatestCall` (both hold or sequence results; D-1 holds none, and D-3's disabled button allows one render at a time); `PVToastList.add(…, replacing:)` (each toast answers one click).

**Builds on.** The types list key and its `.updatedSourceType` patch; `PVClipboardButton`'s rich, labelled form; `SourcePageContext.fail`; `FakeStore.previewReplies`.
**Deletes.** The three inline `runs.isEmpty` checks in § 4 (moved onto `isEmpty`).
**Next adds.** A copy anywhere else whose text needs a read uses `PVClipboardButton(load:)`. S15-66's Move to Source needs nothing: the next click renders the moved value. If [`docs/ideas/citation-formats-apart-from-types.md`](../../../ideas/citation-formats-apart-from-types.md) lets a Source choose its own format, the flag moves from the type to the Source's read.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| The Source page calls `renderCitationPreview` | `RenderPreview` with a Source target | Each click names `context.sourceID`; a deleted Source answers `sources.not_found` → `fail` (AC-3.2); a blank format is not offered (D-2) and an empty render toasts (AC-3.3) |

### Scale

None — no write, list or loop changes: one small read per click; the types list read gains one computed column over at most the seed's 26 types plus the researcher's own.

### Edges

- **Assumptions.** `has_list_format` and `RenderPreview` agree on "blank" through `blankFormat` (T-1's `"\t\n"` row). A stored list format that does not parse is offered and renders nothing → AC-3.3's toast (format saves refuse text with diagnostics, so this needs a hand-edited catalog). AC-3.1 is defensive: with D-4's arguments the engine returns `citations.invalid` for no reachable input; the fake drives it.
- **Neighbors.** A list format of only whitespace → not offered (T-1). A format whose required placeholders have no value still renders its literal text ("1880 census.") and copies it; the board flags the missing fields.
- **Removed inputs.** The type changed on the page → `identity` saves `.changedSourceType`, the button follows the new type's row (AC-2.3). A format removed elsewhere while this page is open → the button stays until the types row is patched; a click renders empty → AC-3.3.
- **Real data.** All 26 seeded types define a `List:` in `core/database/sourcevocab/registry.go`, so every seeded type offers the button and only a researcher's own type can hide it; T-1b pins it over the installed seed.
- **Untrusted size.** None — one Source's values; the engine bounds the render.

### Schema

None — `citation_list` exists; no migration.

### Go core

| Package | Change |
| --- | --- |
| `core/database/sourcetypes` | `Type.HasListFormat bool` *(new)*; `columns` gains the computed column, `scanType` scans it after `IconKey` |

### FFI

`api/proto/engine.proto` `SourceType`: `bool has_list_format = 9;` *(new)*, commented "True when the type's stored list format is not blank." `sourceTypeProto` sets it. Regenerate with `./scripts/generate-proto.sh`.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Source list button | `PVClipboardButton(load: { await model.sourceListEntry() }, word: L10n.Sources.copyWordSourceList, label: L10n.Sources.copySourceListEntry, copiedAnnouncement: L10n.string(L10n.Sources.sourceListEntryCopied))`, `.fixedSize(horizontal: true, vertical: false)`, identifier `sources.page.copySourceListEntry` | `SourcePageMetadataView` header actions, before Add field | Only when `model.offersSourceListEntry` (the Source's type row has `hasListFormat`) |
| Loading form | `PVClipboardButton` stores `private enum Payload { case fixed(PVClipboardPayload), load(@MainActor () async -> PVClipboardPayload?) }`; the text init stores `.fixed` and copies synchronously as today; `.load` makes `copy()` call `state.start(loading:)` *(new)*, which runs `copy(loading:) async -> Bool` in a task the state holds and `cancel()` cancels; `isLoading` is true from the start until the load returns or is cancelled; the view posts the announcement only when it returns true; `control` gets `.disabled(state.isLoading)` | `PVClipboardButton.swift` | No spinner: the render is one small read |
| Toasts | `PVToast` via `context.session.toasts.add` | `SourcePageModel.sourceListEntry` | D-5 |

Wide: unchanged (Metadata sits in the side column). Accessibility: the kit's label, tooltip and announcement.

### Strings

L10n keys *(new)* in `L10n.Sources`, with `macos/App/Resources/Localizable.xcstrings` entries and comments:
- `copyWordSourceList` (`sources.copyWordSourceList`) = "Source list" — the word on the Metadata header's copy button
- `copySourceListEntry` (`sources.copySourceListEntry`) = "Copy source-list entry" — its tooltip and spoken label
- `sourceListEntryCopied` (`sources.sourceListEntryCopied`) = "Source-list entry copied" — VoiceOver after a copy
- `toastSourceListEntryFailedTitle` (`sources.toast.sourceListEntryFailed.title`) = "Couldn't build the source-list entry" — danger toast title
- `toastSourceListEntryEmptyTitle` (`sources.toast.sourceListEntryEmpty.title`) = "Nothing to copy: the source-list entry is empty." — info toast title

## 7. Steps

**STEP-1 — The type says whether it has a list format**
Files: `core/database/sourcetypes/sourcetypes.go`, `formats.go`, `sourcetypes_test.go`, `core/database/sourcevocab/sourcevocab_test.go`. Skill: `add-catalog-query`; rule `go-tests.mdc`.
Do: D-2 per § 6 Go core and Codebase fit.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/sourcetypes/... ./core/database/sourcevocab/... ./core/database/citationrender/...` passes with T-1, T-1b.

**STEP-2 — The flag crosses FFI**
Files: `api/proto/engine.proto`, generated code, `api/ffi/handlers/source_defs.go`, `source_defs_test.go`, `GenealogyStore.swift`, `GoStore.swift`. Skill: `add-ffi-handler`.
Do: § 6 FFI (regenerates `api/proto/engine/engine.pb.go` and `macos/App/Platform/Generated/engine.pb.swift`; the script needs `protoc`, `protoc-gen-go` and `protoc-gen-swift`); `CatalogSourceType.hasListFormat`, mapped in `mapSourceType`.
Check: `CGO_ENABLED=1 go test -tags fts5 ./api/...` passes with T-2; the app builds.

**STEP-3 — The copy button loads on click**
Files: `PVClipboardButton.swift`, `macos/App/DesignSystem/README.md` (the ClipboardButton row), `macos/ProvenenciaTests/PVClipboardButtonTests.swift`. Skill: `add-ui-component`, `add-swift-test`.
Do: D-3 per § 6 macOS; the doc comment and the README row name the loading form.
Check: T-3 passes.

**STEP-4 — One empty-render rule**
Files: `CitationLineDisplay.swift`, `PVProvenanceSheetContent.swift`, `PVProvenanceRecordRow.swift`, `SourceTypeFormatsSection.swift`.
Do: D-6.
Check: the app builds; the provenance sheet and format editor tests stay green.

**STEP-5 — Strings**
Files: `macos/App/Platform/L10n.swift`, `macos/App/Resources/Localizable.xcstrings`. Skill: `add-localized-string`.
Do: § 6 Strings.
Check: the app builds.

**STEP-6 — The page renders on click and shows the button**
Files: `SourcePageModel.swift`, `SourcePageMetadataView.swift`, `macos/ProvenenciaTests/SourceListEntryTests.swift` *(new)*. Skill: `add-swift-test`.
Do: `offersSourceListEntry` and `sourceListEntry()` per D-4, D-5; the button per § 6 macOS.
Check: T-4 – T-7 pass; manual check 1 – 5.

**STEP-7 — Docs**
Files: `../completed.md`, `../deployment-plan.md` (map row and the S15-D19 link in the design track table), this plan (status), `../design/S15-D19-copy-source-list-entry.md` → `../design/archive/` with every link to it updated (`rg S15-D19-copy-source-list-entry docs`), `../design/README.md`.
Do: per the Definition of done; the version bump.
Check: `python3 scripts/check-plan-docs.py` passes.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

Swift errors are `CoreInvokeError.coded(status: 1, code: "<code>", kind: .user, params: [])`, as `UnpromoteFlowTests` builds them.

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `sourcetypes_test.go` `TestHasListFormat` *(new)*, table | stored list "" → false; "   " → false; "\t\n" → false; `{source.title}.` → true; through `List`, `GetByID` and `UpdateWithFormats`'s returned type | AC-2.1, AC-2.2, D-2 |
| T-1b | Go | `core/database/sourcevocab/sourcevocab_test.go` `TestSeededTypesHaveListFormat` *(new)* | after `Install`, `sourcetypes.List` → all 26 seeded types `HasListFormat` | D-2, Real data |
| T-2 | Go | `source_defs_test.go` `TestUpdateSourceType` (extend), two cases on a type the case creates with no formats | send `formats` with `list` = `{source.title}.` (full, short blank) → the reply's `SourceType.has_list_format` true; send `formats` with full = `{source.title}.` and list blank → false | AC-2.2 |
| T-3 | Swift | `PVClipboardButtonTests` `copyLoadingWritesThePayload`, `copyLoadingNilWritesNothing` *(new)* | `copy(loading:)` with a payload → returns true, one write, `copied`; with nil → returns false, no write, not `copied`; `isLoading` true while the load awaits a continuation the test resumes, false after | AC-1.4, AC-3.4, D-3 |
| T-4 | Swift | `SourceListEntryTests` `rendersTheListFormOnClick` *(new)* | a Book type with `hasListFormat`, `previewReplies[.list]` = runs "Andreas, Alfred Theodore. " + italic "History of the State of Kansas" + ". Chicago: A. T. Andreas, 1883." → no call before `sourceListEntry()`; then one call per D-4; payload `plain` the whole line, `rich` with one `.emphasized` run | AC-1.1, AC-1.5, D-4 |
| T-5 | Swift | `offersOnlyForATypeWithAListFormat` *(new)* | type `hasListFormat` false → `offersSourceListEntry` false; true → true | AC-2.1, AC-2.3 |
| T-6 | Swift | `failureAndEmptyToasts` *(new)* | `previewError` `citations.invalid` → nil, one danger toast titled "Couldn't build the source-list entry"; empty reply → nil, one info toast "Nothing to copy: the source-list entry is empty." | AC-3.1, AC-3.3, D-5 |
| T-7 | Swift | `notFoundLeavesWithoutAToast` *(new)* | `previewError = FakeStore.sourceNotFound` → nil, no toast, the page's `gone` is set | AC-3.2 |

AC-1.2 and AC-1.3 are the manual check (the census render is S15-16's Go tests).

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `SourcePageModelTests`, the provenance sheet tests, `PVClipboardButtonTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (check-pr runs it)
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

1. Book Source per AC-1.1. Click **Source list** in Metadata's header; the glyph turns to a check. Paste into TextEdit (rich text): the title is italic. Paste into a plain-text field: the same line, no styling.
2. Census Source per AC-1.2, then AC-1.3.
3. Change the Census Source's type to the one with no formats: the button goes. Change it back: it returns.
4. On the no-format type's page, add the list format `{source.title}.`; open a Source of that type: the button shows and copies its title with a period.
5. Widen the window past a 1600pt pane: Metadata sits in the side column with the button in its header.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| The types list row is not patched after a format save | T-2 and manual check 4 |

**Stop and report if:**

- `UpdateWithFormats` returns the type without re-reading it when only the formats changed (the patched row would keep the old flag).
- `RenderPreview` renders runs for a blank stored list format.
- The agreed board places or labels the button differently from SL-1 – SL-6 and the plan has not been updated.

## 12. Open questions

None.

## 13. PR

**Title:** S15-23 — The Source page copies its source-list entry
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-15/prs/S15-23-copy-source-list-entry.md`.
