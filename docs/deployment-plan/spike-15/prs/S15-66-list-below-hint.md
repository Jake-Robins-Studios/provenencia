# S15-66 — Boards flag a list field set below the Source

**Status:** Landed in [#1062](https://github.com/Jake-Robins-Studios/provenencia/pull/1062) (2026-11-30)
**Spike / slice:** Spike 15 · Slice 9 — Needed fields, unknown and supplied values
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S15-D35](../design/archive/S15-D35-list-below-hint.md), board agreed 2026-11-30
**Board:** agreed 2026-11-30 (user). [Source Detail](https://claude.ai/artifact/443NPNYmGErAmxgV1fBsFK) page *Artifacts* (`d35-1a`, `d35-1b`, `d35-2`, `d35-3`, `d35-4`) and page *Evidence graphs* (`d35-5`); [Citation Composer](https://claude.ai/artifact/3GSFQZjqdQjL8v2rpgMiDc) frame `D35-6`. Board decisions: the mark is the warning icon after the field name, not a caption under the value; the sentence shows once, as a legend above the saved rows while any row at rest carries the mark; VoiceOver reads it after each marked row's value. The implementer can open the links; D-7 says what they draw
**Depends on:** S15-39 (landed [#1035](https://github.com/Jake-Robins-Studios/provenencia/pull/1035)), S15-64 (landed [#959](https://github.com/Jake-Robins-Studios/provenencia/pull/959)), S15-41 (landed [#1045](https://github.com/Jake-Robins-Studios/provenencia/pull/1045)), S15-D35
**Blocks:** —
**Branch:** `s15-66-list-below-hint`
**Version bump:** minor, 0.61.0 (today's `VERSION`) → **0.62.0** (or the next minor after `main`'s `VERSION` when you rebase): boards below the Source say when the source list misses a value, with a new wire field ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md), [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md) (wire field and handler test only)
**Rules that bind:** `.cursor/rules/go-tests.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/macos-client.mdc`
**Context:** working rules "The list entry reads the Source; a board flags a list field set below it", "A format reads a field from the nearest level that holds it", "Boards flag needed fields; the engine decides the rows", "One metadata board", "A board shows what its owner inherits" ([`../deployment-plan.md`](../deployment-plan.md#working-rules)); [`docs/citation-formats.md`](../../../citation-formats.md)
**Planned:** 2026-11-30 against `main` @ `e399712`
**Review:** [`S15-66-list-below-hint.review.md`](S15-66-list-below-hint.review.md) — round 2: Fits / Ready with changes; every finding Fixed or Declined with evidence, nothing open

**Landed.** Differences from the plan:
- The version was 0.62.0 at implementation (`main` moved), so the bump is 0.62.0 → 0.63.0.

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

A Source's source list entry reads every field from the Source alone, while its full and short citations read a field from the nearest level that holds it. So a field the source list reads, typed on an Artifact, graph or Citation and not on the Source, prints in the citations and is silently missing from the source list entry. After this PR, that value's saved row on the board says so, and the researcher moves the value themselves.

**Why now.** Slice 11 made every field readable at every level (S15-62), so filing a list field one level too low became easy and invisible. The map's rule "The list entry reads the Source; a board flags a list field set below it" binds this PR.

**What stays.** Saving such a value: it is a hint, never a refusal. Every other row, caption, mark and menu item. The Source page's own board, its Artifact and graph rows, and the Copy Source sheet show no hint. Rendering does not change.

## 2. User stories

**US-1.** As a researcher, when I type a field the source list reads on an Artifact, graph or Citation and the Source has none, I see that row marked, and the board says what the mark means,, so I can type it on the Source.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Census type, list form `{meta.jurisdiction}. {source.date:year} census[, {meta.schedule}].`; the Source holds no Jurisdiction; an Artifact holds Jurisdiction "Kansas. Calder County" | The Artifact board's Jurisdiction entry has `ListBelow` true; the row's name carries the warning icon, and the legend shows above the saved rows |
| AC-1.2 | AC-1.1, and the Source holds Jurisdiction "Kansas" | `ListBelow` false; no icon, no legend |
| AC-1.3 | AC-1.1, and the Source's Jurisdiction is marked unknown | `ListBelow` false |
| AC-1.4 | The Artifact holds Line number "14", which the list form does not read | `ListBelow` false |
| AC-1.5 | A graph holds Schedule "Population" (read inside a group in the list form); the Source holds none | The graph board's Schedule entry has `ListBelow` true |
| AC-1.6 | A Citation and its Artifact both hold Jurisdiction; the Source holds none | `ListBelow` true on both boards; the Citation's row carries the icon and "Overrides Artifact: …" under its value |
| AC-1.7 | The Artifact has no Jurisdiction of its own (it only inherits, or is empty) | `ListBelow` false |
| AC-1.8 | The Source's own board, with Jurisdiction set | `ListBelow` false on every Source entry |
| AC-1.9 | The Artifact sheet in add mode: Jurisdiction typed and saved onto the draft board | The engine's draft re-read sets `listBelow`; the row shows the icon and the legend before the sheet's Save |
| AC-1.10 | The only marked row, in inline edit | Neither icon nor legend; both return when the edit ends. With a second marked row at rest, the legend stays |
| AC-1.11 | VoiceOver on a marked row | The sentence is read after the value; the icon and the legend are not read |

## 3. Scope

| In | Covered by |
| --- | --- |
| Engine: `ListBelow` on a board entry (LB-2) | STEP-1, AC-1.1 – AC-1.9 |
| Wire: `list_below` on `MetadataWorkspaceEntry` | STEP-2, AC-1.1 |
| Swift: `listBelow` on `CatalogMetadataEntry`, mapped; a draft board's re-read copies it | STEP-3, AC-1.9 |
| The mark on a saved row's name at rest and the board's legend, on every board below the Source (LB-1 – LB-5, LB-W1) | STEP-4, AC-1.1, AC-1.6, AC-1.10, AC-1.11 |
| `docs/citation-formats.md` says lower boards flag a list field set below the Source | STEP-5 |

| Out | Home |
| --- | --- |
| A **Move to Source** button or menu item | not planned (user, 2026-11-30: the researcher moves the value) |
| The mark on the Source page's Artifact and graph rows, the Artifacts list, the Source's own board | not planned (rule "Boards flag needed fields": only the boards flag; the Source page's details draw no mark) |
| The mark on an empty or inherited row | not planned (rule: "this owner has one") |
| Refusing such a value | not planned (rule: a hint, never a refusal) |
| The Copy Source sheet's board | not planned (a Source board: never flagged) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Board entry | `core/database/sourcemetadata/sourcemetadata.go` `WorkspaceEntry` | Carries `Annotation`, `Inherited`, `StaysWithoutValue`; nothing for the list form |
| Board build | `sourcemetadata.go` `buildBoards`, `boardInput`, `buildEntries` (its `place` closure) | `place` sets `Inherited` and `StaysWithoutValue` on every emitted entry from `in.above` and `in.needs` |
| Needs per level | `core/database/sourcemetadata/annotation.go` `levelNeeds`, `needsAt`, `fieldAt` | `fieldAt` drops a field target whose `Level` is not `""` or the board's level, so below the Source a list-form target (`Level` `ListFormLevel`) is never seen |
| List form's level | `core/citationformat/builtins.go` `ListFormLevel` | The one declaration; the parser sets it on every field target of the list form |
| "Answers" | `annotation.go` `annotate` (`first` and `unmet`); `core/citationformat/requirements.go` `Missing` | `annotate` builds a one-chain requirement forced to `NeedNeeded` twice, because `Missing` skips every requirement that is not needed; an unknown value answers |
| Draft boards | `sourcemetadata.go` `ListDraftWorkspace` → `buildBoards` | Draft values are the owner's own rows (`draftRows`); no change needed for the flag to follow a draft |
| Wire | `api/proto/engine.proto` `MetadataWorkspaceEntry` (fields 1–14) | No list flag |
| Handler | `api/ffi/handlers/metadata.go` `metadataEntryProto` | Maps every entry field |
| Swift entry | `macos/App/Platform/GenealogyStore.swift` `CatalogMetadataEntry`; `macos/App/Platform/GoStore.swift` `mapMetadataEntry` | No list flag |
| Draft host | `macos/App/Features/MetadataBoard/MetadataDraftHost.swift` `copySettled` | Copies `requirement` on every row, and `mark`, `displayText`, `openHref` on rows with a value in both; would drop a new flag |
| Saved row | `macos/App/Features/MetadataBoard/MetadataBoardView.swift` `savedRow` (its `display:` closure), `MetadataBoardOverridesCaption`, `MetadataBoardCaption` | At rest: value, then the overrides caption. `MetadataBoardCaption` draws text only |
| Hosts | `MetadataDraftHost` (Artifact sheet, graph form, Citation metadata sheet, Copy Source); `macos/App/Features/Sources/SourcePageMetadataHost.swift` | Every board below the Source is a draft host in a sheet |
| Read signals | `core/database/effects/registry.go` `ReadInheritedValues`; `macos/App/Features/Workspace/Session/CatalogQueryRegistry.swift` (the `inherited_values` comment in the Source workspace key); `macos/App/Features/Sources/SourcePageContext.swift` `applySavedMetadata` doc | A Source value write reports `inherited_values` (and `citation_boards`), which reloads the boards below it; the comments say only "what the boards below a Source inherit" |
| Copy | `macos/App/Platform/L10n.swift` `L10n.Sources.metadataOverrides` (`sources.page.metadataOverrides`) | The caption precedent |
| Tests | `sourcemetadata_test.go` `TestListWorkspacesInherited`, `TestListDraftWorkspaceInherited`; `api/ffi/handlers/metadata_test.go` `TestMetadataBoardInherited`; `macos/ProvenenciaTests/MetadataRequirementMappingTests.swift`; `MetadataDraftHostTests.swift` `aReReadCopiesWhatTheEngineSettles` | Cover `Inherited` end to end; the shapes to copy |

**Precedent.** S15-64 ([#959](https://github.com/Jake-Robins-Studios/provenencia/pull/959)) added `Inherited` the same way: computed in `buildEntries`' `place` from `in.above`, one wire field, one Swift property, one caption under the saved value. Copy its path and test shapes; do not copy its inherited row (this PR adds no row).

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | A hint only: no Move to Source write, button or menu item (user, 2026-11-30) | The boards below the Source are sheets that save with their owner; a cross-owner write there needs its own design | An immediate RPC; a write drafted into every owner's Save |
| D-2 | The flag covers every field the list form reads, needed or used, at any chain position (user, 2026-11-30) | A value below the Source never prints in the list either way | Needed fields only |
| D-3 | `ListBelow` is set when the entry has its own value (`Value != nil`, any mark), the field is in `in.needs.listTargets`, and `!citationformat.Met([]citationformat.Target{t}, in.above)`. `place` checks no level: `listTargets` is empty at the Source level (D-4) | The engine decides the rows (rule); an unknown Source value answers, as in a render | Reading `Rows[LevelSource]` directly — `Nearest` and `Resolve` are the only readers of rows by level; a level field on `boardInput` |
| D-4 | `listFieldAt(t) (uuid.UUID, bool)` *(new)* beside `fieldAt` classifies a list-form field target (by id, `t.Level == citationformat.ListFormLevel`). `needsAt` fills `listTargets` before its `switch`, for every target position, only when `level != citationformat.ListFormLevel`; the `switch` and `fieldAt` are unchanged | One pass over the chains it already walks; one comment says how targets are classified by level | Widening `fieldAt`, which would put list fields' needs and dots on lower boards |
| D-5 | `citationformat.Met(targets []Target, r Resolver) bool` *(new)*: true when any target answers; `Missing`'s per-requirement test calls it, and `annotate`'s two one-chain `Missing` calls become `!Met(…)` | Three callers ask one question; `Met` has no need to force | A third hand-built `Requirement{…, Need: NeedNeeded}` |
| D-6 | The flag rides `WorkspaceEntry` beside `Inherited`, not `Annotation`; Swift draws `entry.listBelow` and decides nothing. `CatalogMetadataEntry.listBelow` is declared last (after `requirement`, default `false`); `MetadataDraftHost.copySettled` copies it on every row, as `requirement` | It is about where the value sits, not what a format asks; an engine rule has no client copy (rule); a row cleared or retyped takes the engine's answer with its requirement | A field on `Annotation`; copying only on rows with a value in both (a cleared row would keep a stale flag) |
| D-7 | The mark: `MetadataBoardLabel` gains `listBelow: Bool = false`, which appends the warning symbol to the name as `Text(Image(systemName: PVSymbol.warning.rawValue))` at `PVTypeScale.caption` in `PVColor.warning`, so it wraps with the last word; the label's accessibility label stays the name. The legend: above the saved `PVReorderableList`, in a `VStack(spacing: PVSpacing.space3)` with it, `MetadataBoardCaption(L10n.string(L10n.Sources.metadataListBelow), isWarning: true)` padded `PVSpacing.space4` horizontally, hidden from VoiceOver, identifier `"\(prefix).listBelowLegend"`. `isWarning` draws `PVIcon(.warning, size: PVTypeScale.caption)` in `PVColor.warning` before the `textMuted` text, `HStack(alignment: .firstTextBaseline, spacing: PVSpacing.space3)`. The spoken sentence: `savedRow`'s `MetadataValueText` takes `.accessibilityHint` of it when marked. Whether a row is marked, and whether the legend shows, are `MetadataBoardModel.showsListBelow(_:)` and `showsListBelowLegend` *(new)*: `entry.listBelow && entry.field.id != editingFieldID`, and any saved row so | LB-1 – LB-5; the value keeps its width; one caption view; the view decides nothing | A caption under each value (the brief's first shape); a new legend view; a `PVCallout` |
| D-8 | The copy is the board's, word for word: the legend text in the brief's § 2.1 (two sentences, ending "belongs at the source level."). `metadataListBelow` is a `static let` `LocalizedStringResource`, as `metadataUnknownValue` | One string for the legend and the spoken hint | — |

**Rules this plan bends.** None. The rule "The list entry reads the Source; a board flags a list field set below it" was rewritten to D-1 and D-2 with this plan (user, 2026-11-30).

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `WorkspaceEntry.ListBelow` *(new)* | field | `WorkspaceEntry.Inherited` | A separate fact on the same struct, set in the same `place` |
| `citationformat.Met` *(new)* | func | `citationformat.Missing` | Its per-requirement test, exported once for three callers |
| `listFieldAt` *(new)* | func | `annotation.go` `fieldAt` | Its sibling for the list form's level |
| `levelNeeds.listTargets map[uuid.UUID]citationformat.Target` *(new)* | field | `levelNeeds.heads` | Extends the per-level needs read once per (type, level) |
| `MetadataWorkspaceEntry.list_below = 15` *(new)* | proto field | `stays_without_value = 13` | Wire for the new fact |
| `CatalogMetadataEntry.listBelow: Bool = false` *(new)* | Swift property | `staysWithoutValue` | Same mapping path |
| `MetadataBoardCaption.isWarning: Bool = false` *(new)* | parameter | `MetadataBoardCaption` | Extends the board's one caption for the legend (D-7) |
| `MetadataBoardLabel.listBelow: Bool = false` *(new)* | parameter | `MetadataBoardLabel` `markKind` | The row's name carries the mark, as it carries the status dot |
| `MetadataBoardModel.showsListBelow(_:)`, `showsListBelowLegend` *(new)* | func, property | `MetadataBoardModel.saved`, `isWaitingForText(fieldID:)` | The model answers what the rows show, so it is tested without a view |
| `L10n.Sources.metadataListBelow` *(new)* | key | `L10n.Sources.metadataOverrides` | New sentence |

**Builds on.** S15-64's `place` and `above`; `Missing`'s answer test; `ListFormLevel` as the one declaration of the list form's level; the `inherited_values` and `citation_boards` reads.
**Deletes.** `annotate`'s two hand-built one-chain `Missing` calls (D-5).
**Next adds.** None named.

### Reach

None — no new path into existing code; the mark appears on rows the sheets already draw.

### Scale

At the map's Scale (a Source of 60 Artifacts and 60 graphs, each board up to 30 entries; a Citation board in the composer): no new read or write. `needsAt` runs once per (type, level) as today and adds one map. Per own-valued entry, one `Met` call on one target: at most 30 per board, 3,600 for a Source workspace read of 120 boards, against `above`'s in-memory maps. A draft board's re-read is unchanged in count.

### Edges

- **Assumptions.** `fieldAt` keeps list-form targets off lower boards' needs: D-4 leaves it and the `switch` alone, so no list field gains a dot or a refusal to dismiss below the Source (T-1 "no need below"). `above` lacks the owner's own level, so a Citation's own value never answers its own check; a list-form target names the Source level, so only the Source answers (T-1).
- **Neighbors.** Source holds the field → no flag (AC-1.2). Source marked unknown → no flag (AC-1.3). Field read only by the full or short form → no flag (AC-1.4). Read inside a list group → flag (AC-1.5). Chain `{meta.author_sort|meta.author}`: the Source holds Author, the Artifact holds Author for sorting → Author for sorting is flagged (the list prints the Source's Author, not this value) and Author is not (T-1).
- **Removed inputs.** A Source value cleared → the lower rows flag; typed → the flags go. The Source page's cached Artifact and graph boards and the composer's Citation boards refresh through the `inherited_values` and `citation_boards` reads a Source value write already reports, even when an entry's `Inherited` does not change (a Citation inheriting the Artifact's value); STEP-1 and STEP-4 add that the reads move this flag to their comments. Whitespace-only text never reaches the Source: `normalizeFor` trims it.
- **Real data.** The seeded list forms read 28 distinct fields. Those commonly typed below the Source: Jurisdiction (census, certificates, court and land records), Schedule (census), Repository, Coverage; and `url` in the website type's list form, where a website Source's list entry prints the page's URL, so a URL on its Artifact is flagged by design.
- **Untrusted size.** None — the targets come from the type's parsed formats, already bounded by the format parse.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/citationformat` `requirements.go` | `Met` (D-5) |
| `core/database/sourcemetadata` `annotation.go` | `listFieldAt`, `levelNeeds.listTargets`, `needsAt` (D-4); `annotate` calls `Met` (D-5) |
| `core/database/sourcemetadata` `sourcemetadata.go` | `WorkspaceEntry.ListBelow`; `place` (D-3) |

### FFI

`api/proto/engine.proto` `MetadataWorkspaceEntry`: `bool list_below = 15; // the source list reads this field from the Source, which has no value, and this owner has one`. `metadataEntryProto` sets it. Regenerate with `./scripts/generate-proto.sh` (needs `protoc`, `protoc-gen-go`, `protoc-gen-swift`); it rewrites `api/proto/engine/engine.pb.go` and `macos/App/Platform/Generated/engine.pb.swift`.

### macOS

Board: S15-D35 (LB-1 – LB-4, LB-W1). The inventory is the brief's § 6; the saved row and the caption are D-7.

States: no mark on the Source page's board, on empty or inherited rows, or in edit; no legend when no row at rest is marked. Accessibility: the sentence is the marked value's hint; the icon and the legend are not read (LB-4).

### Strings

L10n keys *(new)*: `L10n.Sources.metadataListBelow` = the brief's § 2.1 legend text (D-8), key `sources.page.metadataListBelow`, comment "Legend above the saved metadata rows below the Source, and the spoken hint of each row it marks: the source list never prints a value set below the Source, because it reads the field from the Source alone".

## 7. Steps

**STEP-1 — The engine flags the entry**
Files: `core/citationformat/requirements.go`, `core/database/sourcemetadata/annotation.go`, `sourcemetadata.go`, `sourcemetadata_test.go`, `core/database/effects/registry.go` (`ReadCitationBoards` comment adds "and which of them the source list misses"; `ReadInheritedValues` comment becomes "what the boards below a Source inherit, and which of their values the source list misses: moved when the Source's metadata values change").
Do: D-3, D-4, D-5; rewrite `annotate`'s doc comment, which says it builds needed requirements for `Missing`, to say it asks `Met`; T-1, T-2, T-2b.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/citationformat/... ./core/database/...` passes, `TestDraftBoardScenarios` included (it compares only saved and empty rows, so a new entry field does not change it).

**STEP-2 — The wire carries it**
Files: `api/proto/engine.proto`, generated code, `api/ffi/handlers/metadata.go`, `metadata_test.go`. Skill: `add-ffi-handler`.
Do: § 6 FFI; T-3.
Check: `CGO_ENABLED=1 go test -tags fts5 ./api/...` passes.

**STEP-3 — Swift reads and keeps it**
Files: `GenealogyStore.swift`, `GoStore.swift` (`mapMetadataEntry` passes `listBelow` last), `MetadataDraftHost.swift` (`copySettled` and its doc comment's list of what it copies), `macos/ProvenenciaTests/CatalogFixtures.swift` (`catalogMetadataEntry` gains a trailing `listBelow: Bool = false`), `MetadataRequirementMappingTests.swift`, `MetadataDraftHostTests.swift`. Skill: `add-swift-test`.
Do: D-6; T-4, T-5.
Check: `xcodebuild test` (as `scripts/check-pr.sh` runs it) passes the two suites.

**STEP-4 — The row carries the mark and the board its legend**
Files: `MetadataBoardView.swift`, `MetadataBoardModel.swift`, `MetadataBoardModelTests.swift`, `L10n.swift`, `Localizable.xcstrings`, `CatalogQueryRegistry.swift` and `SourcePageContext.swift` (the `inherited_values` comments: the read also moves the list-below hint). Skills: `add-ui-component`, `add-localized-string`.
Do: D-7, D-8, § 6 Strings; T-6.
Check: the app builds; manual check 1–4.

**STEP-5 — Docs**
Files: `../deployment-plan.md` (map row status), `completed.md`, this plan (status, Landed note), `../design/S15-D35-list-below-hint.md` → `../design/archive/`, `../design/README.md`, `docs/citation-formats.md` (after the sentence that begins "The list form describes the Source as a whole" under Forms: "A board below the Source flags a value of a field the list form reads when the Source has none (`list_below`)."). Status strings: this plan's **Status** and the map row's Status column read `Landed in [#<number>](<PR URL>) (<YYYY-MM-DD>)` with this PR's number, link and merge date.
Do: per the Definition of done.
Check: `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-15/prs/S15-66-list-below-hint.md` reports no errors.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/database/sourcemetadata/sourcemetadata_test.go` `TestListWorkspacesListBelow` *(new)*, table-driven over `vocabWorld`, owners from `newSource`, `newCitationOwners`, values by `runSet` and `runSetOwner`; `testType(…, sourcetypes.Formats{List: "{meta.jurisdiction}[, {meta.schedule}]. {meta.author-sort\|meta.author}.", Full: "{meta.line-number}."})` | Artifact own Jurisdiction, Source none → true; Source "Kansas" → false; Source unknown → false; Artifact own Line number → false; graph own Schedule → true; Citation and Artifact own Jurisdiction → true on both; Artifact inherits only → false; Source board → false everywhere; Source Author + Artifact Author sort → Author sort true, Author false; Artifact's Jurisdiction entry has no need (Annotation zero) | AC-1.1, AC-1.2, AC-1.3, AC-1.4, AC-1.5, AC-1.6, AC-1.7, AC-1.8, D-3, D-4 |
| T-2 | Go | same file, `TestListDraftWorkspaceListBelow` *(new)*, on T-1's type and a fresh Source of it | `ListDraftWorkspace(c, DraftBoard{Level: vocabkey.LevelArtifact, Parents: []Owner{sourceOwner(src.ID)}, Draft: &Draft{Values: []Input{{FieldID: jurisdiction.ID, ValueText: "Kansas"}}}})` → Jurisdiction true; `DraftBoard{Level: vocabkey.LevelSource, NewSource: &NewSource{SourceTypeID: typ.ID}, Draft: <same>}` → false | AC-1.9, AC-1.8 |
| T-2b | Go | `core/citationformat/requirements_test.go` `TestMet` *(new)*, table-driven | No target answers → false; a later target answers → true; an unknown-marked value answers → true | D-5 |
| T-3 | Go | `api/ffi/handlers/metadata_test.go` `TestMetadataBoardListBelow` *(new)* | `newMetadataOwners`; `setFormats(t, m.dir, m.userID, typeID, &engine.CitationFormats{List: "{meta.line}."})` (the `extra` field "Line"); `SetMetadata` Line "14" on `m.artifact`; `GetSourceWorkspace` (type id from `ws.GetSource().GetSourceTypeId()`) → `boardEntries(t, m.dir, m.artifact)`'s Line entry `GetListBelow()` true; after `SetMetadata` Line on the Source, false | AC-1.1, AC-1.2 |
| T-4 | Swift | `macos/ProvenenciaTests/MetadataRequirementMappingTests.swift` `mapsListBelow` *(new)* | Wire entry with `listBelow` true → `CatalogMetadataEntry.listBelow` true; unset → false | AC-1.1, D-6 |
| T-5 | Swift | `macos/ProvenenciaTests/MetadataDraftHostTests.swift` `aReReadCopiesTheListFlag` *(new)*, with `AnnotateProbe` as `aReReadCopiesWhatTheEngineSettles` | `set` with a reply whose row has a value and `listBelow` true → the row's `listBelow` true; then `clear` with a reply whose row is empty and `listBelow` false → false | AC-1.9, D-6 |
| T-6 | Swift | `macos/ProvenenciaTests/MetadataBoardModelTests.swift` `listBelowShowsAtRest` *(new)* | Saved rows A and B with `listBelow` true, C false: `showsListBelow` A, B true, C false, `showsListBelowLegend` true; A in edit → A false, legend true; A and B in turn the only marked row, A in edit → legend false; no marked row → legend false | AC-1.10, D-7 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `annotation_test.go` (D-5 changes `annotate`'s calls). AC-1.11 has manual evidence only (§ 10).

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
- [ ] Brief moved to design/archive/ and design/README.md updated
- [ ] Domain doc updated: docs/citation-formats.md (STEP-5)
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

On a project with the seeded Census type:

1. Make Source "1880 census, Calder County" with no Jurisdiction. Add Artifact "Page 12, image 1"; on its sheet type Jurisdiction "Kansas. Calder County" and Line "14", and save each row. Jurisdiction's name carries the warning icon and the legend shows above the saved rows; Line has no icon. Save the sheet, reopen it: both are still there.
2. On the same sheet, edit Jurisdiction inline: no icon and no legend while editing; Cancel brings both back (AC-1.10). With VoiceOver, the row reads its value, then the sentence; neither the icon nor the legend is read (AC-1.11).
3. Type Schedule "Population" on an Evidence graph: its name carries the icon. In the composer, open a Citation's metadata sheet, type Jurisdiction: the icon, and "Overrides Artifact: Kansas. Calder County" under the value (AC-1.6).
4. On the Source page type Jurisdiction "Kansas. Calder County". Reopen the Artifact sheet: no icon, no legend. **Copy source-list entry** includes it. The Source page's own Metadata section never shows either. Resize the window across 1600pt with a sheet open: nothing moves.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| The sentence is read twice (hint and legend) | The legend is hidden from VoiceOver (D-7); manual check 2 |
| A draft row keeps a stale flag after its value changes | It refreshes with the re-read, as `requirement` does (T-5) |

**Stop and report if:**

- `fieldAt` or `needsAt` no longer drops list-form targets below the Source (§ 4 row "Needs per level" untrue).
- `citationformat.Missing` treats an unknown value as missing.
- `TestDraftBoardScenarios` or `MetadataDraftHostParityTests` fails after STEP-1 or STEP-3.
- `./scripts/generate-proto.sh` cannot run (a missing tool): do not hand-edit the generated files.
- `Text(Image(systemName:))` concatenation does not wrap the icon with the name in `MetadataBoardLabel`'s fixed-width frame: report with a screenshot rather than moving the icon.

## 12. Open questions

None.

## 13. PR

**Title:** S15-66 — Boards flag a list field set below the Source
**Body:** objective in one sentence; what shipped against US-1; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-15/prs/S15-66-list-below-hint.md`.
