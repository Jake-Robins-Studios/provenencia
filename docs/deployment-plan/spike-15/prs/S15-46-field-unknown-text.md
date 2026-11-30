# S15-46 — A field's unknown text is editable

**Status:** Landed in [#1057](https://github.com/Jake-Robins-Studios/provenencia/pull/1057) (2026-11-30)
**Spike / slice:** Spike 15 · Slice 9 — Needed fields, unknown and supplied values
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S15-D25](../design/archive/S15-D25-field-unknown-text.md), board agreed 2026-11-30
**Board:** agreed 2026-11-30 (user). [Metadata](https://claude.ai/artifact/PN85bP5Lhy2RZVQgUa8Gug): page *Source Fields Pane* (the board's entry page; its component *Metadata page* draws the pane), frames `ut-1a` (Regular), `ut-1b` (Wide), `ut-2`, `ut-3`, `ut-4`. The board follows the brief: no change to copy or placement. The implementer opens the link; § 6 macOS also describes each frame in words
**Depends on:** S15-37 (landed [#879](https://github.com/Jake-Robins-Studios/provenencia/pull/879)), S15-41 (landed [#1045](https://github.com/Jake-Robins-Studios/provenencia/pull/1045)), S15-D25
**Blocks:** —
**Branch:** `s15-46-field-unknown-text`
**Version bump:** minor (the next minor after `main`'s `VERSION`, 0.60.0 → **0.61.0** at planning): a researcher can set a field's unknown text, and the create request gains a field ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md), [`add-audit-scope`](../../../../.agents/skills/add-audit-scope/SKILL.md) (the effects registry), [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/go-tests.mdc`
**Context:** map scope entry [S15-46](../deployment-plan.md#s15-46--a-fields-unknown-text-is-editable); working rule "A value can be marked unknown or supplied"; S15-37 plan D-9 ([`S15-37-metadata-value-marks.md`](S15-37-metadata-value-marks.md)); S15-56 plan's Out line "A field's unknown-text edit refreshing loaded graphs" ([`S15-56-composer-citation-metadata.md`](S15-56-composer-citation-metadata.md)); [`evidence-explained-citation-map.md` § 6.10](../evidence-explained-citation-map.md)
**Planned:** 2026-11-30 against `main` @ `e5732e5`
**Review:** [`S15-46-field-unknown-text.review.md`](S15-46-field-unknown-text.review.md) — Fits — Ready with changes, two rounds (2026-11-30); every blocker Fixed; nothing open; board agreed after review

**Landed.** Differences from the plan:
- `FakeStore` trims the unknown text on create and update, as the engine does (the plan said it stores it); the model still does not trim.
- The version was 0.60.1 at implementation, so the bump is 0.60.1 → 0.61.0.
- The Swift stores' unknown-text parameter is declared after `description` on both protocol methods, as STEP-4 says; the locked-section rows read `field.unknownText` and `field.description` through `VocabularyLabeledSection(label:text:)` as an extension on `Content == Text`.
- `scripts/check-pr.sh` failed once on `core/database/promotealign` `TestLargeSourceBudgets` (a warm-ratio timing budget, 50.9 ms against 36.6 ms), which the change does not touch; the package passes alone.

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

A metadata value marked Unknown prints its field's unknown text in a citation ("n.p.", "unpaginated"). The text is stored (S15-37) and seeded (S15-19), but no view shows or edits it. After this PR the Metadata page's add and edit forms carry an **Unknown text** input, and a plugin field's read-only detail shows it. A researcher can change a seeded text or give their own field one, and every citation, board and loaded graph shows the new text.

**Why now.** It is the last piece of the working rule "A value can be marked unknown or supplied" ("editable on the Metadata page"), and slice 9's Check. S15-37 D-9 left a keep-on-absent rule on the update request that lasts only until this PR.

**What stays.** The list, the page layout at both widths, Delete, the toasts, the key and data type rules, and how a marked value reads on the boards (S15-41).

## 2. User stories

**US-1.** As a researcher, when I edit a field on the Metadata page, I set what a citation prints for a value marked unknown, so my citations follow my conventions.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Select seeded **Publisher** | The form's Unknown text reads "n.p."; Save changes and Revert are disabled |
| AC-1.2 | Change it to "s.n." | Save changes and Revert enable; Revert puts back "n.p." |
| AC-1.3 | Change it to "  s.n. " and Save changes | The field stores "s.n."; the form reads "s.n."; the "Field updated" toast shows |
| AC-1.4 | Empty it and Save changes | The field stores no unknown text; the form reads empty |
| AC-1.5 | A Source of a type whose format reads Publisher, its Publisher marked Unknown, page opened before the edit | After the save the Source page's Publisher row reads "s.n."; Copy citation prints "s.n." |

**US-2.** As a researcher, when I add a field, I give it its unknown text in the same form.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Add field | Unknown text is empty with the placeholder "not stated" |
| AC-2.2 | Label "Census district", Unknown text "not stated", Add field | The created field holds "not stated"; selecting it again shows it |
| AC-2.3 | Label only, Add field | The created field holds no unknown text |

**US-3.** As a researcher, when I look at a plugin's field, I see its unknown text.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | Select plugin field **Memorial id** with none | The read-only detail shows "Unknown text" with "—" |

**US-4.** As a researcher, when I change the Page field's unknown text, an Evidence graph or Person page already loaded shows the new page text.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-4.1 | A Citation with an Observation on graph Jones, its Page marked Unknown; Page's unknown text changed | The write names graph Jones in its Evidence graphs |
| AC-4.2 | The same field's label changed only | The write names no graph |
| AC-4.3 | A field whose Citation values are none of them Unknown; its unknown text changed | The write names no graph |

## 3. Scope

| In | Covered by |
| --- | --- |
| UT-1: the Unknown text input on the add and edit forms | STEP-5, AC-1.1, AC-2.1 |
| UT-2: Add field creates with the text | STEP-1, STEP-2, STEP-4, AC-2.2, AC-2.3 |
| UT-3: edit opens on the saved text | STEP-4, AC-1.1 |
| UT-4: Save and Revert follow it; empty clears; trimmed | STEP-1, STEP-2, STEP-4, AC-1.2 – AC-1.4 |
| UT-5: the plugin detail's section | STEP-5, AC-3.1 |
| UT-W1: Wide unchanged | STEP-5, manual check |
| The update request sends the text on every save; `optional` and `*string` go (map scope entry) | STEP-1, STEP-2 |
| A field's unknown-text edit refreshes loaded graphs (S15-56 Out) | STEP-3, AC-4.1 – AC-4.3 |

| Out | Home |
| --- | --- |
| A list column for the unknown text | not planned (S15-D25 § 2.2) |
| A citation preview beside the field | not planned ([citation composer follow-ups idea](../../../ideas/citation-composer-followups.md) parks previews) |
| A new Wide arrangement of the Metadata page | not planned ([wide-layout idea](../../../ideas/wide-layout.md), Properties, Metadata row) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Create | `core/database/metadatafields/metadatafields.go` `Create(tx, label, dataType, description string)` | Repeats `UpsertTx`'s trim, insert and created change by hand; inserts `unknown_text` NULL |
| Update | same file, `Update(tx, id, label, dataType, description string, unknownText *string)` | nil keeps the stored text (S15-37 D-9) |
| Callers | `metadatafields.Create(`: 15 call sites in 13 Go files (`rg -c 'metadatafields\.Create\(' --type go`: `source_defs.go` and 12 test files); `metadatafields.Update(`: `api/ffi/handlers/source_defs.go:420`, `core/database/sourcetypes/formats_test.go:493`, `core/database/sourcevocab/sourcevocab_test.go:561`, `metadatafields_test.go` `runUpdateUnknown`; `UpdateMetadataFieldRequest{… UnknownText: proto.String(…)}`: `api/ffi/handlers/metadata_test.go` `TestMetadataValueMarks` (two), `source_defs_test.go`, `citation_render_test.go` `setUnknownText` | Need the new signatures |
| Wire | `api/proto/engine.proto` `CreateMetadataFieldRequest` (no unknown text), `UpdateMetadataFieldRequest.unknown_text = 7` (`optional`), `MetadataField.unknown_text = 8` | Create cannot carry it; update's field is optional |
| Handlers | `api/ffi/handlers/source_defs.go` `CreateMetadataField`, `UpdateMetadataField` (passes `req.UnknownText`), `metadataFieldProto` (sends it) | |
| Effects | `core/database/effects/registry.go` `"source_metadata_fields"` (Lists, Search only); `path.go` `sqlPath(query)`, whose `check` returns "" (the only step that does; its four callers are `Handles` paths ending at `canonical_entities`); `Effect.validate`'s Reads check skips an end of "" | A field edit names no Evidence graph, so `graphfill`'s page text (`sourcemetadata.CitationPages`) and the Swift graph and Person caches keep the old unknown text |
| Swift model | `macos/App/Platform/GenealogyStore.swift` `CatalogMetadataField` (no `unknownText`), protocol `createMetadataField`/`updateMetadataField` | Field read drops the text; writes cannot send it |
| Stores | `macos/App/Platform/GoStore.swift` `createMetadataField`, `updateMetadataField`, `mapMetadataField`; `macos/App/Platform/FakeStore.swift` same two methods; `macos/ProvenenciaTests/OnboardingModelTests.swift` stub store | |
| Page model | `macos/App/Features/Metadata/MetadataModel.swift` `Draft`, `isDirty`, `applySelection`, `openAdd`, `revertEdit`, `submit` | `Draft(label:dataType:description:)` is built from a field in four places (`applySelection`, `revertEdit`, both `submit` branches); `isDirty` compares field by field |
| Pane | `macos/App/Features/Metadata/MetadataDetailPane.swift` `form`, `lockedBody`; `macos/App/Features/SourceTypes/SourceTypePageView.swift` locked Description; `macos/App/Features/CatalogVocabulary/VocabularyChrome.swift` `VocabularyLabeledSection` | No unknown text. Both locked Descriptions repeat one "text or —" body, each with its own localized "—" key (`L10n.Metadata.descriptionEmptyPlaceholder`, `L10n.SourceTypes.descriptionEmptyPlaceholder`), against `add-localized-string` (punctuation is `Text(verbatim:)`) |
| Caches | `macos/App/Features/Workspace/Session/CatalogMutation.swift` `CatalogMutationKind.boardVocabulary` (holds `.updatedMetadataField`); `CatalogQueryRegistry.swift` `.sourceWorkspace`, `.citationsByArtifact` | Stale every cached Source page and Citation list on a field update |
| Tests | `core/database/metadatafields/metadatafields_test.go` `TestCreateUpdateGetByID` ("update takes the unknown text: absent keeps it, empty clears it", with its `ptr` helper), `runCreate`, `runUpdate`, `runUpdateUnknown`; `api/ffi/handlers/source_defs_test.go` `TestCreateMetadataFieldMintsKeyFromLabel`, `TestUpdateMetadataField` ("the unknown text is set, kept when absent, and cleared when empty"); `metadata_test.go` `TestMetadataValueMarks` (a field's unknown text, set by update, reads on a board as `display_text`); `api/ffi/handlers/citation_render_test.go` `setUnknownText`; `core/database/effects/evidence_graphs_test.go` `TestEvidenceGraphsResolve`; `registry_completeness_test.go` `TestEvidenceGraphPathsEndAtGraphs`; `macos/ProvenenciaTests/MetadataModelTests.swift` | |

**Precedent.** The Description field on the same form (S2-15) is the shape to copy for the input. The `"citation_metadata"` registry entry (S15-54 D-7) is the graph path to end at: `citationObservationGraphs`.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | Add and edit both carry the unknown text: `Create` gains `unknownText string` and `CreateMetadataFieldRequest` gains `string unknown_text = 7` (user, 2026-11-30). `Create` keeps minting the key and refusing a duplicate, then inserts through `UpsertTx` and reads back with `getByID` | One form in both modes; one insert path trims, stores and audits every column | Edit only; a second hand-written insert |
| D-2 | `UpdateMetadataFieldRequest.unknown_text` drops `optional`; `Update`'s parameter becomes `unknownText string`; "" clears | Map scope entry and S15-37 D-9; same field number and type, so the wire is unchanged | Keeping absent-keeps — Swift now always sends it |
| D-3 | `"source_metadata_fields"` gains `EvidenceGraph: onField("unknown_text", sqlPath("evidence_graphs", sqlGraphsForUnknownFieldValues))`: the graphs whose Citations' Observations hold an Unknown value of this field. The const's comment names `citationObservationGraphs` as the walk it repeats in SQL, as `sqlHandlesForCitation` joins `observations` | One indexed query; only an Unknown value prints the text, and `graphfill` reads only Citation values | `chain(sqlPath("citations", …), citationObservationGraphs)`: about 6,600 lookups inside the write at the map's Scale (600 Citations × 10 Observations); `chain(inbound("citation_metadata","field_id"), …)`: every graph with any value |
| D-4 | `sqlPath` names its end table: `sqlPath(table, query string)`, its `check` returns `table`. The four `Handles` callers pass `"canonical_entities"`; `Effect.validate`'s Reads check drops its `end != ""` escape | One SQL step, every path end-checked | A second constructor beside `sqlPath`; a test exemption |
| D-5 | No Swift cache change and no effects `Reads` entry: Source pages and Citation lists already stale on `.updatedMetadataField` (`boardVocabulary`); graphs and Person pages follow the D-3 effect (`.evidenceGraph`, `followsInputs`). A create stales nothing new | A new field has no values | A new `CatalogMutation` case; a `ReadCitationBoards` path |
| D-6 | `CatalogMetadataField.unknownText: String = ""`, declared after `description`, before `usedBy`. `MetadataModel.Draft` gains `unknownText` and `init(field: CatalogMetadataField)`; the four drafts built from a field use it, `openAdd`'s blank draft passes `unknownText: ""`, and `isDirty` is `draft != Draft(field: field)`. Swift does not trim (the engine does; the draft resets from the reply) | The next column touches one init | Six hand-kept copies |
| D-7 | Copy (user, 2026-11-30): label "Unknown text"; hint "What a citation prints when a value is marked unknown, like n.p. Empty prints nothing."; add placeholder "not stated"; locked section "Unknown text" | Brief § 2.1 | "Printed when unknown", "Cite unknown as" |
| D-8 | `VocabularyLabeledSection` gains `init(label: LocalizedStringResource, text: String)`: the text in body-small secondary, or `Text(verbatim: "—")` when empty. The Metadata Description, the Metadata Unknown text and the Source type Description use it | `add-localized-string`: punctuation is verbatim; one body for three sections | A third localized "—" key |
| D-9 | No length limit in the form or the engine | `citationformat` cuts printed text at `MaxRenderedBytes`; Description has none | A cap |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `sqlGraphsForUnknownFieldValues` *(new)* | SQL const | `sqlHandlesForCitation` in `registry.go`; `citationObservationGraphs` | Different end (graphs); the typed walk costs a lookup per Citation and Observation (D-3) |
| `CreateMetadataFieldRequest.unknown_text` *(new)* | proto field | `UpdateMetadataFieldRequest.unknown_text` | Extends the create request the same way |
| `CatalogMetadataField.unknownText` *(new)* | Swift property | `description` | Extends the type |
| `MetadataModel.Draft.unknownText`, `Draft.init(field:)` *(new)* | Swift property, init | `Draft.description`; the four inline `Draft(…)` calls | Extends the draft; the init replaces the calls |
| `VocabularyLabeledSection.init(label:text:)` *(new)* | init | the two locked Description bodies | Replaces them (D-8) |
| `L10n.Metadata.formUnknownText`, `formUnknownTextHint`, `formUnknownTextPlaceholder`, `unknownTextSectionLabel` *(new)* | keys | `formDescription…`, `descriptionSectionLabel` | One per new string |

Searched: `rg "unknownText|unknown_text"` across `macos/App` (no Swift field), `rg "sqlPath\("` in `core/database` (four `Handles` callers, none names its end), `rg 'isEmpty \? L10n.string\(L10n\.\w+\.descriptionEmptyPlaceholder'` in `macos/App` (two).

**Builds on.** The effects registry's `onField` and `EvidenceGraph`; the vocabulary form chrome (`VocabularyLabeledSection`, `VocabularyFormActions`); `boardVocabulary` invalidation.
**Deletes.** `Create`'s hand-written insert and created change (D-1); `validate`'s `end != ""` escape (D-4); `L10n.Metadata.descriptionEmptyPlaceholder` and `L10n.SourceTypes.descriptionEmptyPlaceholder` with their catalog entries, and both inline locked Description bodies (D-8); the four inline `Draft(…)` builds (D-6); `Update`'s nil-keeps branch and its doc sentence; the `optional` keyword and its comment on `UpdateMetadataFieldRequest`; the "absent keeps it" steps in `TestCreateUpdateGetByID` (its `ptr` helper when unused) and `TestUpdateMetadataField` (its `update` closure takes `string`); `runUpdateUnknown`'s pointer parameter (it becomes `string`); the `GenealogyStore.updateMetadataField` doc becomes "Patches label, description and unknown text for a `user` or `provenencia` field (\"\" clears the unknown text). The key and data type never change here. Fails for `plugin:…` rows."
**Next adds.** The next read-only vocabulary section is one `VocabularyLabeledSection(label:text:)` call; the next field column is one `Draft.init(field:)` line and one `UpsertTx` column.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| A field update naming graphs | `graphcache` drop; Swift `.evidenceGraph` reload or stale; Person pages through `followsInputs` | Existing paths every graph write uses |
| A field created with unknown text | Field list patch (`patchFieldsList`) | The reply's field carries it |

### Scale

At the map's Scale (3,000 Sources; 600 Citations on a census Source): `sqlGraphsForUnknownFieldValues` is one query per field update, over `citation_metadata` by its indexed `field_id` (`citation_metadata_field_id_idx`). The edit is rare and returns at most every graph with an Unknown page; each is dropped or marked stale, not reloaded while hidden. Source pages already go stale on any field update.

### Edges

- **Assumptions.** `graphfill` prints only the Citation level's page (`CitationPages` reads Citation owners), so Source, Artifact and graph values need no graph path. A field's other columns name no graph (AC-4.2).
- **Neighbors.** An Unknown value → named (AC-4.1); a known or supplied value → not named (AC-4.3); a label edit → not named (AC-4.2).
- **Removed inputs.** A Citation with no Observation names no graph (the join); a deleted field cannot hold values (delete is refused in use).
- **Real data.** The seed sets three unknown texts; only `page`'s reaches loaded graphs. Another field's Unknown Citation values drop graphs that do not print them: harmless, rare.
- **Untrusted size.** None — the text is the researcher's own, cut at render.

### Schema

None — the column exists (S15-37).

### Go core

| Package | Change |
| --- | --- |
| `core/database/metadatafields` | `func Create(tx *database.Tx, label, dataType, description, unknownText string) (Field, []rowchange.Change, error)` (D-1, through `UpsertTx`); `func Update(tx *database.Tx, id []byte, label, dataType, description, unknownText string) (…)`. Both trim; "" is NULL |
| `core/database/effects` | `path.go`: `func sqlPath(table, query string) Path` (D-4). `registry.go`: the four `Handles` calls, `validate`, the const and entry of D-3 |

```sql
-- sqlGraphsForUnknownFieldValues
SELECT DISTINCT s.graph_id FROM citation_metadata cm
	JOIN observations o ON o.citation_id = cm.citation_id
	JOIN subjects s ON s.id = o.subject_id
	WHERE cm.field_id = ? AND cm.is_unknown = 1
```

### FFI

`api/proto/engine.proto`: `CreateMetadataFieldRequest` gains `string unknown_text = 7;`; `UpdateMetadataFieldRequest`'s field becomes `string unknown_text = 7; // "" clears it`. Handlers pass `req.GetUnknownText()`. Regenerate with `./scripts/generate-proto.sh`.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Unknown text input | `PVField` + `PVInput` | `MetadataDetailPane.form` | Below Description, above `VocabularyFormActions`; `hint: L10n.Metadata.formUnknownTextHint`; `prompt` only when adding; id `metadata.form.unknownText` |
| Plugin section | `VocabularyLabeledSection(label:text:)` | `MetadataDetailPane.lockedBody` | Below Description; id `metadata.detail.unknownText`. The Description above it and the Source type page's Description move to the same init (D-8); both read as today |
| Store calls | — | `MetadataModel.submit` | Pass `unknownText: draft.unknownText` to both writes; rebuild `Draft` from the reply, as today |

Frames in words: `ut-1a` the edit form for Publisher with "n.p.", buttons disabled; `ut-1b` the same at Wide (list wider, pane 380pt); `ut-2` after "s.n." typed, both buttons enabled; `ut-3` the add form with the placeholder; `ut-4` Memorial id's read-only detail with "—". States: no new empty, loading or error state; a refused save shows the form's existing `formError`. Accessibility: the field's label is its spoken name; Tab order per UT-1.

### Strings

L10n keys *(new)*, under `L10n.Metadata`: `formUnknownText` (`metadata.form.unknownText`) = "Unknown text"; `formUnknownTextHint` (`metadata.form.unknownTextHint`) = "What a citation prints when a value is marked unknown, like n.p. Empty prints nothing."; `formUnknownTextPlaceholder` (`metadata.form.unknownTextPlaceholder`) = "not stated"; `unknownTextSectionLabel` (`metadata.detail.unknownTextSectionLabel`) = "Unknown text". They go in `enum Metadata` beside the `formDescription…` keys (`metadata.form.*`) and `descriptionSectionLabel`. Removed: `metadata.detail.descriptionEmptyPlaceholder`, `sourceTypes.detail.descriptionEmptyPlaceholder`.

## 7. Steps

**STEP-1 — Go: Create and Update take the unknown text**
Files: `core/database/metadatafields/metadatafields.go`, every `metadatafields.Create(` and `metadatafields.Update(` caller (§ 4), `metadatafields_test.go`.
Do: D-1, D-2. Callers pass `""` to `Create`; `formats_test.go` passes `""` and `sourcevocab_test.go` `unknownText` to `Update`. Helpers: `runCreate(c, label, dataType, description)` passes `""`; `runCreateUnknown(c, label, dataType, description, unknownText string) (metadatafields.Field, []rowchange.Change, error)` *(new)* beside it; `runUpdate` passes `""` (its callers at planning edit fields with no unknown text); `runUpdateUnknown` takes `unknownText string`. T-1.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/...` passes.

**STEP-2 — Wire and handlers**
Files: `api/proto/engine.proto`, the generated Go and `macos/App/Platform/Generated/engine.pb.swift`, `api/ffi/handlers/source_defs.go`, `source_defs_test.go`, `metadata_test.go`, `citation_render_test.go`. Skill: `add-ffi-handler`.
Do: § 6 FFI; every `UnknownText: proto.String(x)` becomes `UnknownText: x`; T-2. `generate-proto.sh` needs `protoc`, `protoc-gen-go` and `protoc-gen-swift` (the Mac).
Check: `./scripts/generate-proto.sh`; `CGO_ENABLED=1 go test -tags fts5 ./api/...` passes.

**STEP-3 — A field's unknown text names its graphs**
Files: `core/database/effects/path.go`, `registry.go`, `evidence_graphs_test.go`, `registry_completeness_test.go`. Skill: `add-audit-scope`.
Do: D-4 first (the four callers, `validate`), then D-3; T-3, T-4.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/effects/...` passes.

**STEP-4 — Swift stores and the page model carry the text**
Files: `GenealogyStore.swift`, `GoStore.swift`, `FakeStore.swift`, `OnboardingModelTests.swift`, `MetadataModel.swift`, `MetadataModelTests.swift`. Skill: `add-swift-test`.
Do: `CatalogMetadataField.unknownText` (D-6); both protocol methods, and their GoStore, FakeStore and `OnboardingModelTests` stub copies, gain `unknownText: String` after `description`; GoStore sets `req.unknownText` and maps `f.unknownText`; FakeStore stores it on create and update; the protocol doc of § 6 Deletes. Then `MetadataModel` (D-6), whose `submit` passes `unknownText: draft.unknownText` to both writes; T-5 – T-7.
Check: `xcodebuild test` for `MetadataModelTests` passes.

**STEP-5 — The form and the plugin detail**
Files: `VocabularyChrome.swift`, `MetadataDetailPane.swift`, `SourceTypePageView.swift`, `L10n.swift`, `Localizable.xcstrings`. Skills: `add-ui-component`, `add-localized-string`.
Do: D-8, then § 6 macOS and Strings, against the board.
Check: `scripts/check-pr.sh` passes; the manual check's steps 1 – 4 at Regular and Wide.

**STEP-6 — Docs**
Files: `completed.md`, `deployment-plan.md` (map row), this plan, `design/S15-D25-field-unknown-text.md` → `design/archive/`, `design/README.md`, `core/database/effects/README.md` (its list of path steps says `sql` names its end table; line 17's "or a metadata write other than a Citation's value, moves activity and drops no cached Evidence graph" becomes "or a metadata write other than a Citation's value or a field's unknown text, moves activity and drops no cached Evidence graph"), `docs/source-layer-data-model.md` (the `unknown_text` paragraph: "It is set when the field is added and edited on the Metadata page; empty clears it; seeding it is the seed's job."). `completed.md`'s earlier entries stay as written.
Do: per the Definition of done.
Check: `python3 scripts/check-plan-docs.py` passes.

Commits: one per behavior: STEP-1 and STEP-2 together, STEP-3, STEP-4 and STEP-5 together, STEP-6. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `metadatafields_test.go` `TestCreateUpdateGetByID` | New case "create stores the unknown text": Create "Census district" with "  not stated " → `UnknownText` "not stated", the created change holds `unknown_text`; with "" → none. The update case becomes "update takes the unknown text: empty clears it": "  not stated " → "not stated"; same text → no change; "" → cleared | AC-1.3, AC-1.4, AC-2.2, AC-2.3, D-1, D-2 |
| T-2 | Go | `source_defs_test.go` `TestCreateMetadataFieldMintsKeyFromLabel` (new case "stores the unknown text"), `TestUpdateMetadataField` (case renamed "the unknown text is set and cleared when empty", no absent step); `metadata_test.go` `TestMetadataValueMarks` unchanged but for the string | Create with `UnknownText: "not stated"` → reply's field "not stated"; update "n.p." → "n.p."; "" → ""; a board's Unknown value then reads the updated text | AC-2.2, AC-1.4, AC-1.5 |
| T-3 | Go | `evidence_graphs_test.go` `TestEvidenceGraphsResolve`, after the "citation value" check, in the same `tx` | `page := metadatafields.Create(tx, "Page", DataTypeText, "", "unpaginated")`; `sourcemetadata.Set` on the Jones Citation with `Input{FieldID: page.ID, Mark: valuemark.Mark{Unknown: true}}`; then `resolve("<case>", only(changes, "metadata_field"))` for: `Update` of Page's unknown text to "n.pag." → EvidenceGraphs = Jones; `Update` of Page's label to "Page no." with unknown text "n.pag." → none; `Update` of Provider's unknown text to "n.a." (its value "Ancestry" is known) → none | AC-4.1, AC-4.2, AC-4.3, D-3 |
| T-4 | Go | `registry_completeness_test.go` `TestEvidenceGraphPathsEndAtGraphs` | `want` gains `source_metadata_fields`; its path ends at `evidence_graphs` | D-4 |
| T-5 | Swift | `MetadataModelTests.swift` `editingUnknownTextIsDirtyAndRevertRestoresIt` *(new)* | Field with "n.p." selected → draft "n.p.", not dirty; "s.n." → dirty, canSubmit; revert → "n.p." | AC-1.1, AC-1.2 |
| T-6 | Swift | `submitEditSendsUnknownTextAndStalesSourcePages` *(new)* | Edit "s.n.", submit → store field "s.n.", draft "s.n.", toast; a cached `sourceWorkspace` key is stale | AC-1.3, AC-1.5, D-5 |
| T-7 | Swift | `submitAddCreatesFieldWithUnknownText` *(new)* | openAdd → draft "" ; label "Census district", unknown "not stated", submit → created field "not stated" | AC-2.1, AC-2.2 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `core/database/effects` (registry checks), `core/database/sourcevocab`, `api/ffi/handlers` render tests.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the board and the brief inventory; no new kit primitive
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated
- [ ] Domain doc: `rg "absent keeps|keep-on-absent|not shown until S15-46"` across `docs/` and `.agents/` finds no live statement of the old update rule outside landed plans, review logs and earlier `completed.md` entries
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

Project with the seed (Book type reads Publisher).

1. Metadata → Publisher: Unknown text reads "n.p.", buttons disabled. Type "s.n.": both enable. Revert: "n.p.".
2. Change to "s.n.", Save changes: the toast; reselect: "s.n.".
3. Add field "Census district" with Unknown text "not stated": selecting it shows "not stated".
4. Widen the window past a 1600pt pane: the pane stays 380pt, typed text kept.
5. Open a Book Source, mark Publisher Unknown: the row reads "s.n."; Copy citation prints "s.n.".
6. In Xcode, the `MetadataView` preview: select Memorial id; the read-only detail shows Unknown text "—" (AC-3.1).
7. On a Citation whose Page is marked Unknown, open its graph; on the Metadata page change Page's unknown text to "n.pag."; back to the graph: the page reads "p. n.pag.".

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A Go caller of `Update` relied on nil keeping the text | § 4 lists all three; T-1 |
| The effects walker rejects a path whose check names a table it did not walk | T-4; stop condition below |

**Stop and report if:**

- `protoc`, `protoc-gen-go`, `protoc-gen-swift` or `xcodebuild` is missing where you work. Never hand-edit `api/proto/engine/engine.pb.go` or `engine.pb.swift`.

- `rg -l 'metadatafields\.(Create|Update)\('` names a non-test caller § 4 does not.
- `chain`'s run-time `step.check(w.table)` or `Effect.validate` refuses `sqlPath("evidence_graphs", …)` for `source_metadata_fields`, or a `Handles` path once it names `canonical_entities`.
- `graphfill` reads a page value from a level other than the Citation (`sourcemetadata.CitationPages`).
- The agreed board places the input elsewhere than UT-1, or changes § 2.1's copy.

## 12. Open questions

None.

## 13. PR

**Title:** S15-46 — A field's unknown text is editable
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-15/prs/S15-46-field-unknown-text.md`.
