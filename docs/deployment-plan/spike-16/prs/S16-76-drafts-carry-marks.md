# S16-76 — Drafts carry the marks they read

**Status:** Landed in [#1032](https://github.com/Jake-Robins-Studios/provenencia/pull/1032) (2026-11-28)
**Landed:** As planned, except: the version is 0.54.1 (main was 0.54.0, not 0.53.1); `MetadataBoardModel`'s save of an edited row passes the `entry.mark` it already looked up (the same row as `host.entries.first { … }?.mark`); the Artifact sheet's edit-mode save does not call `markSaved(_:)` (it never called `markSaved()`, and the sheet closes), only `saveCreate` does; the sheets and the Citation sheet call `MetadataBoardModel.markSaved(_:on:)`, which also refreshes the board's buffers; the `SetSourceDateRequest.mark` proto comment now says the store settles it, so `engine.proto` and its generated files changed (comment lines only); Swift tests T-5, T-6, T-7 and T-8 are named `saveSendsTheHeldMark`, `liveSetSendsTheHeldMark`, `draftCarriesEachRowsMark` and `fakeCopyCarriesTheDateMark`.
**Spike / slice:** Spike 16 · Slice 8a — The Add and Copy Source sheets
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: no view draws a mark yet; every sheet and board looks the same before and after)
**Board:** —
**Depends on:** —
**Blocks:** S16-74, S16-77, S15-41, S15-42
**Branch:** `s16-76-drafts-carry-marks`
**Version bump:** patch, 0.53.1 → 0.53.2 — a bugfix: saving a sheet or a board no longer drops or refuses a stored mark; no wire change ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md) (removing an FFI error key), [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md) (its test section only: no handler is added)
**Rules that bind:** `.cursor/rules/go-tests.mdc`, `.cursor/rules/swift-tests.mdc` (no `GoStore` or protobuf tests: the mapping has no Swift test, user 2026-11-28)
**Context:** map scope entry [S16-76](../deployment-plan.md#s16-76--drafts-carry-the-marks-they-read); working rule "(Batch 8) Swift carries the marks it reads"; bar 47; Spike 15 rule "A value can be marked unknown or supplied" ([`../../spike-15/deployment-plan.md`](../../spike-15/deployment-plan.md)); [`docs/source-layer-data-model.md`](../../../source-layer-data-model.md) (the `sources` date marks; metadata values, "Unknown and supplied")
**Runs on:** macOS with Xcode for STEP-4 to STEP-6 and §10. STEP-1 to STEP-3 run anywhere with Go, from the repo root. No proto change, so nothing is regenerated
**Planned:** 2026-11-28 against `main` @ `fb859cf`
**Review:** [`S16-76-drafts-carry-marks.review.md`](S16-76-drafts-carry-marks.review.md) — Fits with changes / Ready with changes, 2 rounds; every blocker Fixed, every To user item answered (2026-11-28)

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

A metadata value can be stored as unknown (the record does not give it) or supplied (taken from elsewhere), and the Source date can be too (Spike 15). The engine sends each mark to Swift, but Swift drops it. Saving an Artifact, Evidence graph or Citation sheet whose board holds an unknown value fails: the row goes back with no text and no mark, and the engine refuses a blank value. A supplied value goes back unmarked, and editing a supplied value's text on the Source page clears Supplied. After this PR, Swift holds each mark it reads and sends it back unchanged on every metadata write. Every mark write in the engine, metadata and the Source date alike, settles the mark against what it is sent, so no write refuses a mark any more.

**Why now.** Map review K8-1 (Batch 8, 2026-11-26). S16-74 sends the Copy sheet's date with its mark, S16-77 lays a draft over a Source's metadata, and S15-41 and S15-42 add the control that edits a mark. Each needs a field Swift already holds and a write that takes what it holds.

**What stays.** Every view. The wire (`ValueMark` already rides on `MetadataWorkspaceEntry`, `InheritedMetadataValue`, `MetadataValue`, `SetMetadataRequest`, `SetSourceDateRequest` and `Source`). The Source date dialog, which still sends no mark (S15-42). Reads, which already settle. The tables' CHECK constraints. The audit, which records the pair it stores.

## 2. User stories

**US-1.** As a researcher, when I save a sheet or a board whose metadata holds a marked value, the mark stays.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | An Artifact whose Provider is marked unknown; the Artifact sheet is opened, its label changed to "Front", Save | The save succeeds; Provider is still unknown, with no text |
| AC-1.2 | An Artifact whose Provider is "Ancestry" marked supplied; the sheet's Roll set to "12", Save | Provider is still "Ancestry", supplied; Roll is "12", unmarked |
| AC-1.3 | A sheet's Provider is unknown; "FamilySearch" typed, Save; the sheet stays open (an Artifact add whose file was refused) | The sheet's row reads "FamilySearch" with no mark, as the engine stored it |
| AC-1.4 | A Source's Publisher is "Topeka Press" marked supplied; on the Source page the text is edited to "Topeka Pub. Co." | Publisher is "Topeka Pub. Co.", still supplied |

**US-2.** As the engine, I settle each mark against what a write sends, so a client that keeps the mark it read never sends a refused pair.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Metadata, draft or Set: marked unknown, text "FamilySearch" | Stored "FamilySearch", no mark |
| AC-2.2 | Metadata: marked supplied, text "  " | Settles to no mark; the blank value is refused as `sourcemetadata.invalid` naming the field, as an unmarked blank is today |
| AC-2.3 | Metadata: both marks, no text | Stored unknown |
| AC-2.4 | Metadata: both marks, text "Topeka" | Stored "Topeka", supplied |
| AC-2.5 | Metadata: marked unknown, no text | Stored unknown (unchanged) |
| AC-2.6 | `SetDate`: a date 1890 with Unknown | Stored 1890, no mark |
| AC-2.7 | `SetDate`: no date with Supplied | Stored undated, no mark |

## 3. Scope

| In | Covered by |
| --- | --- |
| `valuemark.Settle` is the one mark rule; `Validate` and `ErrInvalid` go (D-1, D-3) | STEP-1, STEP-2 |
| `sources.SetDate` settles (D-1) | STEP-1, AC-2.6, AC-2.7 |
| `sourcemetadata.normalizeFor` settles, and Set, Apply and CreateAll store the settled mark (D-2) | STEP-2, AC-2.1, AC-2.2, AC-2.3, AC-2.4, AC-2.5 |
| Handler tests over marks | STEP-3, AC-1.1, AC-1.2 |
| Swift `CatalogValueMark` *(new)*; the mark fields; `GoStore` maps them; the `valuemark.invalid` copy goes (D-4, D-5) | STEP-4 |
| The board passes each row's held mark through `MetadataBoardHost.set`; `setMetadata` sends it (D-6, D-7, D-10) | STEP-5, AC-1.4 |
| `MetadataDraftHost` carries marks and takes the engine's rows after a Save (D-8, D-9) | STEP-6, AC-1.1, AC-1.2, AC-1.3 |
| Docs | STEP-7 |

| Out | Home |
| --- | --- |
| Any control that shows or edits a mark, on a board or the date dialog | S15-41, S15-42 |
| The Source date dialog sending the held date mark | S15-42 |
| The Copy request's `date_mark` | S16-74 |
| `CreateSourceRequest`'s `date_mark` | S15-42 |
| A Swift test of the `GoStore` mapping | not planned: `.cursor/rules/swift-tests.mdc` (user, 2026-11-28); T-4 and T-6 pin the marks through the engine and the store protocol |
| Marks in `core/database/sourcemetadata/testdata/draft_board_scenarios.json` and `MetadataDraftHostParityTests` | not planned: the scenarios test the board's row rules, which marks do not change; T-7 pins the host's marks |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Mark rules | `core/valuemark/valuemark.go` `ErrInvalid`, `Validate`, `Settle` | Two rules: writes validate, reads settle |
| Error code | `core/apperr/apperr.go` `CodeValueMarkInvalid` | Used only by `valuemark.ErrInvalid` |
| Date write | `core/database/sources/sources.go` `SetDate` | Calls `valuemark.Validate(mark, date != nil)`; its doc names `valuemark.ErrInvalid`. `core/database/sourcecopy/sourcecopy.go` writes a copy's date through it |
| Metadata check | `core/database/sourcemetadata/sourcemetadata.go` `normalizeFor` | Validates the mark as sent; returns only the text. Callers: `Set` and `apply` |
| Metadata writes | same file, `Set`, `apply`, `putValueTx` | Pass the mark as sent; `putValueTx(tx, st, owner, prev, fieldID, normalized, mark)` |
| Read settle | same file, `readByOwners` | `valuemark.Settle(…, strings.TrimSpace(text) != "")` inline |
| Doc comments | same file, `Set`, `Apply`, `normalizeFor`; `api/ffi/handlers/value_mark.go` `parseValueMark` | Name `valuemark.ErrInvalid` / `valuemark.Validate` |
| Go tests | `core/valuemark/valuemark_test.go` `TestValidate`, `TestSettle`; `sourcemetadata_test.go` `TestValueMarks` (`refused` table), `TestApply` case "a draft with a refused mark names its field and writes nothing"; `core/database/sources/sources_test.go` (the case near line 1483); `api/ffi/handlers/metadata_test.go` `TestMetadataValueMarks` step "unknown with text is refused, naming the field"; `api/ffi/handlers/sources_test.go` (the set near line 1428) | Pin the refusals that go |
| Swift types | `macos/App/Platform/GenealogyStore.swift` `CatalogMetadataEntry`, `CatalogMetadataDraft.Value`, `CatalogSource`, `CatalogInheritedMetadataValue.isUnknown` | No mark; the inherited value maps the wire mark to one Bool |
| Store protocol | same file, `GenealogyStore.setMetadata(projectDir:userID:owner:fieldID:valueText:)` | No mark, so a live set clears a stored one |
| Mapping | `macos/App/Platform/GoStore.swift` `mapSource`, `mapMetadataEntry`, `mapInheritedMetadataValue`, `mapMetadataDraft`, `setMetadata` | Drop the marks, except `isUnknown: v.mark.unknown` |
| Board host | `macos/App/Features/MetadataBoard/MetadataBoardHost.swift` `set(fieldID:valueText:)`; callers in `MetadataBoardModel.swift`: the save of an edited row (the `host.set` near line 181) and `add(fieldID:valueText:)` (near line 276) | No mark |
| Draft host | `macos/App/Features/MetadataBoard/MetadataDraftHost.swift` `draft`, `Shown`, `set`, `clear`, `markSaved()` | `draft` sends no mark, so an unknown row goes back blank and is refused; `markSaved()` keeps the local rows, not what the engine stored |
| Live host | `macos/App/Features/Sources/SourcePageMetadataHost.swift` `set` | Calls `setMetadata` with no mark |
| Sheets | `macos/App/Features/Sources/ArtifactSheetModel.swift` `saveCreate`, `writeUpdate`; `macos/App/Features/Sources/SourceGraphFormModel.swift` save; `macos/App/Features/CitationComposer/CitationMetadataSheetModel.swift` save | Each calls `host.markSaved()` after its write; each write answers the owner's rows |
| View | `macos/App/Features/MetadataBoard/MetadataBoardView.swift` `italic: inherited.isUnknown` | Reads the Bool |
| Copy | `macos/App/Platform/L10n.swift` `L10n.Errors.valueMarkInvalid` and its `case "valuemark.invalid"`; `macos/App/Resources/Localizable.xcstrings` `error.valuemark.invalid`; `macos/ProvenenciaTests/L10nResolutionTests.swift` its row | No write can return it after D-1 |
| Fake | `macos/App/Platform/FakeStore.swift` `setMetadata`, `setSourceDate`, `copySource` | `setMetadata` ignores its arguments; `copyDate` copies `date` and `dateSortKey` only |
| Other conformers | `macos/ProvenenciaTests/OnboardingModelTests.swift` `ThrowingStore.setMetadata`; `macos/ProvenenciaTests/MetadataBoardModelTests.swift` its fake host's `set` | Must gain the parameter |
| Fixture | `macos/ProvenenciaTests/CatalogFixtures.swift` `catalogMetadataEntry` | `hasValue: !value.isEmpty`, so it cannot build an unknown row |

**Precedent.** S15-37 ([#879](https://github.com/Jake-Robins-Studios/provenencia/pull/879)) put `ValueMark` on the wire, and its reads settle in `readByOwners`; S15-43 ([#900](https://github.com/Jake-Robins-Studios/provenencia/pull/900)) settles the date's read in `settleDate`. The writes now make the same call. For the Swift enum, copy `extension CatalogDerivedRowKind { init?(wire:); var wire }` in `GoStore.swift`.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `valuemark.Settle` is the one mark rule, for writes and reads. `sources.SetDate` replaces its `Validate` call with `mark = valuemark.Settle(mark, date != nil)`; `sourcemetadata` settles in `normalizeFor` | One rule for every mark write (user, 2026-11-28): S16-74 and S15-42 send a held mark with no refusal path | Settling metadata only — S16-74's copy of an unknown date with a date typed in would be refused |
| D-2 | In `sourcemetadata`, one private `settledMark(text string, mark valuemark.Mark) valuemark.Mark` (`Settle`, blank text counting as none) serves `readByOwners` and `normalizeFor`. `normalizeFor` returns `(Input, error)`: the normalized text and settled mark. `putValueTx` takes that `Input`, and `apply` keeps a `[]Input`, never writing into the caller's `d.Values`. The unchanged check compares the settled mark with the stored pair | One place says what "has a value" means; a damaged stored pair is rewritten settled on its next save, as a read already shows it | Parallel `[]string` and `[]valuemark.Mark` slices |
| D-3 | `valuemark.Validate`, `valuemark.ErrInvalid`, `apperr.CodeValueMarkInvalid` and the `valuemark.invalid` copy are deleted (Deletes). `TestSettle` asserts the invariants of each result itself: never both; Unknown only without a value; Supplied only with one | Nothing returns them after D-1 (user, 2026-11-28); the tables' CHECKs stay as the stored guarantee | Keeping `Validate` as a test oracle — code kept alive only by a test |
| D-4 | Swift's mark is `enum CatalogValueMark: Sendable, Equatable { case unknown, supplied }`, held as `CatalogValueMark?` (nil is no mark), with `init?(wire:)` (unknown → `.unknown`, else supplied → `.supplied`, else nil) and `var wire`. Swift sets a wire `mark` only for a non-nil mark | The repo's wire-enum shape; the three valid states and no others | A struct of two Bools — it can hold the pair every store refuses |
| D-5 | `CatalogInheritedMetadataValue.isUnknown` becomes `mark: CatalogValueMark?`; `MetadataBoardView` reads `inherited.mark == .unknown` | One wire-to-Swift mark mapping | Keeping the Bool — a second mapping of the same message |
| D-6 | `MetadataBoardHost.set` becomes `set(fieldID:valueText:mark:)`. `MetadataBoardModel`'s save of an edited row passes the held row's mark (`host.entries.first { $0.field.id == fieldID }?.mark`); `add(fieldID:valueText:)` passes nil. `SourcePageMetadataHost` passes it to `setMetadata`; `MetadataDraftHost` puts it on the row | One place picks the mark sent; S15-41's control calls the same method with the edited mark | A lookup in each host — S15-41 would change the protocol anyway |
| D-7 | `GenealogyStore.setMetadata` gains `mark: CatalogValueMark?` as its last parameter, with no default | The compiler finds every caller | A default of nil — a later caller would silently clear marks again |
| D-8 | `MetadataDraftHost`: a row's `mark` is set only when `hasValue`, as on the wire. `draft` sends each row's mark; `Shown.Saved` gains `mark`, so a changed mark is a change; `clear` sets `mark = nil` on a row it empties. Swift never settles a mark | Swift never decides a mark (working rule) | Clearing Unknown in Swift when text is typed — a client copy of `Settle` |
| D-9 | `markSaved()` becomes `markSaved(_ rows: [CatalogMetadataEntry])`, as `CitationObservationRows.markSaved(_:)` takes what its write stored: `entries` and `opened` become the rows the owner's write answered, and `dismissed` empties. Each sheet calls it only when its write sent a draft (`metadata != nil`), with that write's rows; with no draft nothing changed, so the host is left as it is. `ArtifactSheetModel.writeUpdate` returns `(CatalogArtifact, [CatalogMetadataEntry])` so `saveCreate` has the rows of whichever write ran | The engine is the one truth for what was stored: a sheet that stays open shows the settled mark | Keeping the local rows — the host would show Unknown on a row the engine stored plain |
| D-10 | `FakeStore.setMetadataCalls` records each call (Codebase fit). `copySource` copies `dateMark` with `copyDate`; `setSourceDate`, which takes no mark, sets `dateMark = nil` | The fake mirrors the wire: a date set with no mark clears it | — |

**Rules this plan bends.** The working rule "(Batch 8) Swift carries the marks it reads" said "An owner's draft write settles each mark". D-1 widens it to every mark write: metadata drafts, the Source page's Set and the Source date → one rule, no refusal path → the user chose this (2026-11-28, two answers) → the rule was rewritten with this plan.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `CatalogValueMark` *(new)* in `GenealogyStore.swift` beside the other `Catalog*` value types; its `extension CatalogValueMark { init?(wire: Provenencia_Engine_V1_ValueMark); var wire: Provenencia_Engine_V1_ValueMark }` in `GoStore.swift` beside `CatalogDerivedRowKind`'s | type | `CatalogInheritedMetadataValue.isUnknown` (replaced, D-5); `CatalogDerivedRowKind` and its wire extension | Shape copied: the type with the other catalog types, its wire mapping only in `GoStore` |
| `CatalogMetadataEntry.mark`, `CatalogMetadataDraft.Value.mark`, `CatalogSource.dateMark` *(new)*, each `CatalogValueMark? = nil`, declared last (after `staysWithoutValue`, `valueText`, `createdAt`), so every memberwise call site compiles | fields | — | The working rule names them |
| `sourcemetadata.settledMark` *(new)*, private | func | the inline `Settle` call in `readByOwners` | Becomes its one call |
| `MetadataDraftHost.markSaved(_:)` | func | `markSaved()` | Same name; it now takes the engine's rows |
| `FakeStore.setMetadataCalls: [(owner: MetadataOwner, fieldID: String, valueText: String, mark: CatalogValueMark?)]` *(new)* | test hook | `draftMetadataBoardCalls` | Same shape |
| `catalogMetadataEntry(…, mark:)` *(new)* parameter, default nil; `hasValue` becomes `!value.isEmpty \|\| mark != nil` | helper | the fixture | Extended in place |

Searched: `rg "ValueMark|isUnknown" macos/App` (only the inherited Bool; `mark` elsewhere in Swift is a `PVMarkKey` glyph, which these fields sit apart from); `rg "valuemark\.(Validate|Settle|ErrInvalid)" --type go`; `rg "init\?\(wire:" macos/App`.

**Builds on.** `valuemark.Settle`, the read's rule; `normalizeFor`, the one check every metadata write calls; the `init?(wire:)` / `var wire` shape; the `MetadataBoardHost` protocol.
**Deletes.** `valuemark.Validate`, `valuemark.ErrInvalid` and `TestValidate`; `apperr.CodeValueMarkInvalid`; `L10n.Errors.valueMarkInvalid`, its `case "valuemark.invalid"`, the `error.valuemark.invalid` entry in `Localizable.xcstrings` and its `L10nResolutionTests` row; `CatalogInheritedMetadataValue.isUnknown`; the no-argument `MetadataDraftHost.markSaved()`; the refused-mark test cases (§8 rewrites them as stored cases); S15-41's "reword `error.valuemark.invalid`" item (done in the map with this plan).
**Next adds.** S15-41 calls `host.set(fieldID:valueText:mark:)` with the edited mark on live and draft boards. S15-42 sends `CatalogSource.dateMark?.wire` with `setSourceDate`. S16-74 sends it in the copy request.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| A draft row with no text and Unknown | `sourcemetadata.apply` → `normalizeFor` | Returns "" with Unknown before `normalizeValue` (today's code); T-2 |
| A write with a pair it used to refuse | `Set`, `apply`, `SetDate` | Settles; T-1, T-2, T-3 |
| A draft sheet's rows replaced after Save | `MetadataDraftHost.markSaved(_:)` | `isChanged` is false against the new baseline; T-7 |

### Scale

At the map's Scale (a Source with 60 metadata values, 200 Artifacts): a draft carries 60 marks, read once each; `markSaved(_:)` replaces 60 rows the write already answered. No new query, write or cache key.

### Edges

- **Assumptions.** `putValueTx` writes nothing when text and mark equal the stored pair (D-2); blank text is no value in both `normalizeFor` and `settledMark` (T-1); the tables' CHECKs accept every settled pair (T-1 and T-3 store them).
- **Neighbors.** Unknown with no text stays unknown; unknown with text becomes plain; supplied with text stays; supplied with blank text is the blank-value refusal; both settle by text; an unmarked value is unchanged (AC-2.1 to AC-2.5). For the date: Unknown with a date becomes plain; Supplied without one becomes no mark; Supplied with a date and Unknown without one stay (AC-2.6, AC-2.7, T-3).
- **Removed inputs.** A field deleted between read and save: `loadFields` refuses it as today.
- **Real data.** None — no table or seed drives the rule.
- **Untrusted size.** None — one mark per value, bounded by the draft's field list.

### Schema

None — the mark columns and CHECKs exist (S15-37, S15-43).

### Go core

| Package | Change |
| --- | --- |
| `core/valuemark` | Only `Mark` and `Settle` remain. The package doc: "Every store that keeps a mark settles it before it writes (Settle), and every read settles what it found, so a stored or returned pair always holds: never both, Unknown without a value, Supplied with one." `Settle`'s doc drops "Writes and the audit keep the stored pair" |
| `core/database/sources` | `SetDate` settles (D-1); its doc drops "a bad mark is valuemark.ErrInvalid" and says the mark is settled against the date |
| `core/database/sourcemetadata` | D-2. The `Set`, `Apply` and `normalizeFor` docs drop "A refused mark is valuemark.ErrInvalid" |
| `core/apperr` | `CodeValueMarkInvalid` deleted |

### FFI

None — the handlers already read and send each mark; `parseValueMark`'s doc becomes "The stores settle the mark (valuemark.Settle), not this."

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Mark type | `CatalogValueMark` | `macos/App/Platform/GenealogyStore.swift`; wire extension in `GoStore.swift` | D-4 |
| Mapping | `GoStore` | `macos/App/Platform/GoStore.swift` | `mapSource`: `dateMark: s.hasDateMark ? CatalogValueMark(wire: s.dateMark) : nil`; `mapMetadataEntry` and `mapInheritedMetadataValue` the same from `hasMark`; `mapMetadataDraft` and `setMetadata` set `mark = m.wire` when the mark is non-nil |
| Board | `MetadataBoardHost`, `MetadataBoardModel` | `macos/App/Features/MetadataBoard/` | D-6 |
| Draft host | `MetadataDraftHost` | same folder | D-8, D-9 |
| Live host | `SourcePageMetadataHost` | `macos/App/Features/Sources/` | D-6 |
| Inherited | `MetadataBoardView` | `macos/App/Features/MetadataBoard/` | D-5 |

States: no view changes. Accessibility: none.

### Strings

Removed: `L10n.Errors.valueMarkInvalid` / `error.valuemark.invalid`. No key added.

## 7. Steps

**STEP-1 — The date write settles**
Files: `core/database/sources/sources.go`, `sources_test.go`, `api/ffi/handlers/sources_test.go`, `core/valuemark/valuemark_test.go` (`TestSettle`'s invariants).
Do: D-1 for `SetDate`; T-3.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/valuemark/ ./core/database/sources/ ./api/ffi/handlers/` passes.

**STEP-2 — Every metadata write settles; the refusal goes**
Files: `core/database/sourcemetadata/sourcemetadata.go`, `sourcemetadata_test.go`, `core/valuemark/valuemark.go`, `valuemark_test.go` (`TestValidate` goes), `core/apperr/apperr.go`, `api/ffi/handlers/value_mark.go` (doc), `api/ffi/handlers/metadata_test.go` (T-4's `TestMetadataValueMarks` step only, so the package still compiles).
Do: D-2, then D-3's Go deletes.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/sourcemetadata/ ./core/valuemark/ ./core/database/sources/ ./api/ffi/handlers/` passes (T-1, T-2, the T-4 step); `rg "valuemark\.(Validate|ErrInvalid)|CodeValueMarkInvalid" core api` has no hit.

**STEP-3 — Handler tests over marks**
Files: `api/ffi/handlers/metadata_test.go`.
Do: T-4's `TestMetadataDraftMarks`.
Check: `CGO_ENABLED=1 go test -tags fts5 ./api/... ./core/...` passes.

**STEP-4 — Swift holds the marks; the error copy goes**
Files: `GenealogyStore.swift`, `GoStore.swift`, `MetadataBoardView.swift`, `L10n.swift`, `Localizable.xcstrings`, `macos/ProvenenciaTests/L10nResolutionTests.swift`, `CitationComposerModelTests.swift` and `MetadataDraftHostTests.swift` (their `isUnknown: false` arguments become `mark: nil`). Skills: `add-localized-string`, `add-swift-test`.
Do: D-4, D-5 and the three fields; delete the copy.
Check: the project builds; `xcodebuild test -project macos/Provenencia.xcodeproj -scheme Provenencia -destination 'platform=macOS' -only-testing:ProvenenciaTests/L10nResolutionTests` passes; `python3 scripts/check-localizable-xcstrings.py` passes.

**STEP-5 — The board sends each row's held mark**
Files: `MetadataBoardHost.swift`, `MetadataBoardModel.swift`, `MetadataDraftHost.swift` (`set` only), `SourcePageMetadataHost.swift`, `GenealogyStore.swift` (`setMetadata`), `GoStore.swift`, `FakeStore.swift`, `OnboardingModelTests.swift`, `MetadataBoardModelTests.swift` (its fake host), `SourcePageModelTests.swift`, `SourceCopyModelTests.swift`.
Do: D-6, D-7, D-10.
Check: T-5, T-6 and T-8 pass; `MetadataBoardModelTests` stays green.

**STEP-6 — The draft host carries marks and takes the engine's rows**
Files: `MetadataDraftHost.swift`, `ArtifactSheetModel.swift`, `SourceGraphFormModel.swift`, `CitationMetadataSheetModel.swift`, `CatalogFixtures.swift`, `MetadataDraftHostTests.swift`.
Do: D-8, D-9; the fixture's `mark:` parameter.
Check: T-7 passes; `MetadataDraftHostTests`, `MetadataDraftHostParityTests`, `SourceGraphFormModelTests`, `CitationComposerModelTests` and `SourcePageModelTests` stay green.

**STEP-7 — Docs and version**
Files:
- `docs/source-layer-data-model.md`: in the `sources` date paragraph, replace "`sources.SetDate` writes the date and the pair in one statement, and a write with no mark clears the stored mark." with "`sources.SetDate` writes the date and the pair in one statement, settling the mark against the date (`valuemark.Settle`): Unknown with a date stores a plain date, Supplied with none stores no mark, and a write with no mark clears the stored mark."; in the metadata "**Unknown and supplied.**" paragraph, replace "The checks repeat `valuemark.Validate` so the table refuses what Go refuses." with "Every write settles the mark against its text (`valuemark.Settle` in `sourcemetadata.normalizeFor`), and the table's checks hold the settled pair."
- `.agents/skills/add-date-value/SKILL.md`, under "## Cross-layer use", one bullet: "The Source date's mark reaches Swift as `CatalogSource.dateMark` (`CatalogValueMark?`) and goes back unchanged; `sources.SetDate` settles it (`valuemark.Settle`)."
- `docs/deployment-plan/spike-16/deployment-plan.md` (the S16-76 row status), `docs/deployment-plan/spike-16/completed.md`, this plan, `VERSION`, `core/version.go`, all four `MARKETING_VERSION` lines in `macos/Provenencia.xcodeproj/project.pbxproj`.
Do: per the Definition of done.
Check: `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-16/prs/S16-76-drafts-carry-marks.md`; `scripts/check-pr.sh` prints `check-pr: PASS`.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/database/sourcemetadata/sourcemetadata_test.go` `TestValueMarks` | Per level, by `Set` (the `refused` table becomes a settled table): unknown + "Topeka" → "Topeka", no mark; both + none → unknown; both + "Topeka" → "Topeka", supplied; supplied + "  " → `ErrInvalid` naming the field, nothing written; empty, no mark → `ErrInvalid` as today | AC-2.1, AC-2.2, AC-2.3, AC-2.4, AC-2.5, D-2 |
| T-2 | Go | same file, `TestApply` case "a draft settles each mark against its text" (replaces the refused-mark case) | Draft {f1 "ok"; f2 "text" + unknown} → both stored, f2 unmarked; then draft {f1 unknown, no text; f2 "text"} → one change, f1's update, f1 unknown; the same draft again → no changes | AC-2.1, AC-2.5, D-2 |
| T-3 | Go | `core/database/sources/sources_test.go` subtest "a bad mark is refused and writes nothing" (renamed "a mark is settled against the date"); `api/ffi/handlers/sources_test.go` (the block near line 1428); `core/valuemark/valuemark_test.go` `TestSettle` | Store test: one case per row, each on its own `mkSource` set to 1880 supplied first, each writing one revision: {1890, unknown} → 1890, no mark; {nil, supplied} → undated, no mark; {nil, both} → undated, unknown. Handler test: `set` 1890 + unknown → `resp.Source` date 1890, `date_mark` nil; then `set` 1880 + supplied again, so the following "No mark over a supplied date" block starts from 1880 supplied as today. `TestSettle` asserts the invariants on every row | AC-2.6, AC-2.7, D-1, D-3 |
| T-4 | Go | `api/ffi/handlers/metadata_test.go` `TestMetadataValueMarks` step "unknown with text stores the text unmarked" (replaces the refused step) and `TestMetadataDraftMarks` *(new)* | Step: `SetMetadata` "Topeka" + unknown → entry "Topeka", no mark. New test: copy the `update(label, draft, links)` helper of `TestUpdateArtifactMetadata` (`api/ffi/handlers/artifacts_test.go`): `UpdateArtifactRequest{ProjectDir, UserId, ArtifactId: m.page1, Label, Metadata}`, board `UpdateArtifactResponse.metadata` read with `metadataByField`. `SetMetadata` provider (`m.suggested`) with `Mark: &engine.ValueMark{Unknown: true}`; update label "Front", draft {provider "", unknown} → provider `has_value`, no text, mark unknown. `SetMetadata` provider "Ancestry" with `Supplied: true`; draft {provider "Ancestry", supplied; `m.extra` "12"} → provider supplied, `m.extra` unmarked. Draft {provider "FamilySearch", unknown} → "FamilySearch", no mark | AC-1.1, AC-1.2, AC-2.1 |
| T-5 | Swift | `macos/ProvenenciaTests/MetadataBoardModelTests.swift` `saveSendsTheHeldMark` *(new)* | The fake host's `Call.set` gains a third payload, `CatalogValueMark?`; every existing `.set(a, b)` assert becomes `.set(a, b, nil)`. Fake host rows: provider "Ancestry", `.supplied`; edit to "Ancestors", save → the host's recorded call is `.set("provider", "Ancestors", .supplied)`; the add row's save of a new field → mark nil | D-6 |
| T-6 | Swift | `macos/ProvenenciaTests/SourcePageModelTests.swift` `liveSetSendsTheHeldMark` *(new)* | As the test near `store.setMetadataError = catalogMetadataRefusal()` drives a save: `makeStore(metadata:fields:)` with `catalogMetadataField("publisher", label: "Publisher")` and `CatalogMetadataEntry(field:valueText: "Topeka Press", hasValue: true, suggested: false, sortOrder: 0, mark: .supplied)`; `beginEdit`, draft "Topeka Pub. Co.", `save` → `FakeStore.setMetadataCalls.last` is (source owner, "publisher", "Topeka Pub. Co.", `.supplied`) | AC-1.4, D-7 |
| T-7 | Swift | `macos/ProvenenciaTests/MetadataDraftHostTests.swift` `draftCarriesEachRowsMark` *(new)*, and `markSavedMovesTheBaseline` | Each case on a fresh host opened with [provider `catalogMetadataEntry(provider, order: 0, mark: .unknown)`, url `catalogMetadataEntry(url, "https://example.org/a", suggested: true, order: 1, mark: .supplied)`]. (a) `reorder(fieldIDs: ["url", "provider"])` → `draft.values` = [url "https://example.org/a" `.supplied`, provider "" `.unknown`]. (b) `set(fieldID: "provider", valueText: "FamilySearch", mark: .unknown)` → provider's draft value "FamilySearch", `.unknown`. (c) `clear(fieldID: "url")` → the url row stays (suggested), `hasValue` false, `mark == nil`. (d) `host.entries[1].mark = nil` (standing in for S15-41's control) → `isChanged`, and `draft` sends url with no mark. (e) `markSaved([provider "FamilySearch", no mark])` → `entries` are those rows, `isChanged` false. `markSavedMovesTheBaseline` keeps its expectations, calling `markSaved(host.entries)` where it called `markSaved()` | AC-1.1, AC-1.2, AC-1.3, D-8, D-9 |
| T-8 | Swift | `macos/ProvenenciaTests/SourceCopyModelTests.swift` `fakeCopyCarriesTheDateMark` *(new)* | FakeStore Source with a date and `dateMark: .supplied`; `copySource(… copyDate: true …)` → the copy's `dateMark == .supplied`; `copyDate: false` → nil; `setSourceDate` on the original → its `dateMark == nil` | D-10 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `TestValueMarkChanges`, `TestDraftBoardScenarios`, `MetadataDraftHostParityTests`, the Artifact sheet's add-with-refused-file tests in `SourcePageModelTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] No user-facing copy added; error.valuemark.invalid removed from L10n and Localizable.xcstrings
- [ ] Sweep: rg "valuemark\.Validate|valuemark\.ErrInvalid|CodeValueMarkInvalid|valueMarkInvalid|valuemark\.invalid|isUnknown: (true|false|v\.)|var isUnknown|inherited\.isUnknown|host\.markSaved\(\)|keep the stored pair" (EvidenceGraphModelTests' local isUnknown() is another name and stays) across core/, api/, macos/, .agents/, .cursor/rules/ and docs/*.md has no hit left; scripts/check-guidance-names.py passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated (done with the plan)
- [ ] UI matches the brief inventory: no brief; no view changed
- [ ] Version bump 0.53.1 → 0.53.2 (VERSION, core/version.go, all four MARKETING_VERSION lines together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief: none
- [ ] Domain doc updated: docs/source-layer-data-model.md (marks settle on write); add-date-value (CatalogSource.dateMark)
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

No view sets a mark yet, so the marks are evidenced by T-4 (AC-1.1, AC-1.2), T-6 (AC-1.4) and T-7 (AC-1.3). In the app:

1. Open a project with a Source and an Artifact with metadata. Open the Artifact sheet, change a value and the label, Save: it saves and the board shows the new value, as before.
2. Open an Evidence graph's sheet and a Citation's metadata sheet; change a value, Save: each saves as before.
3. On the Source page, edit a metadata value and the Published date: each saves as before.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| `markSaved(_:)` with the write's rows changes what an open sheet shows | The rows are what the page already applies (`onSaved`, `applySavedMetadata`); T-7 and the sheets' tests |
| A damaged stored pair writes an update on an unrelated save | D-2: the update is the settled pair a read already shows; T-2's repeat draft writes nothing |

**Stop and report if:**

- `normalizeFor` or `putValueTx` has a caller other than `Set` and `apply` at the planning base.
- `rg "valuemark\.Validate|valuemark\.ErrInvalid" core api` finds a caller outside `sourcemetadata`, `sources`, `valuemark` and the tests named in §4.
- A sheet's write does not answer the owner's rows, so D-9 has nothing to pass.
- `MetadataBoardModel` writes an entry's `hasValue` or `valueText` without a host method (then D-8 does not hold).
- `TestDraftBoardScenarios` or `MetadataDraftHostParityTests` fails after STEP-6.

## 12. Open questions

None.

## 13. PR

**Title:** S16-76 — Drafts carry the marks they read
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-16/prs/S16-76-drafts-carry-marks.md`.
