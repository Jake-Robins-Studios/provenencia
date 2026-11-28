# S16-76 — Drafts carry the marks they read

**Status:** Draft
**Spike / slice:** Spike 16 · Slice 8a — The Add and Copy Source sheets
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: no view draws a mark yet; every sheet and board looks the same before and after)
**Board:** —
**Depends on:** —
**Blocks:** S16-74, S16-77, S15-41, S15-42
**Branch:** `s16-76-drafts-carry-marks`
**Version bump:** patch, 0.53.1 → 0.53.2 — a bugfix: saving a sheet or a board no longer drops or refuses a stored mark; no wire change ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md), [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md) (its test section only: no handler is added)
**Rules that bind:** `.cursor/rules/go-tests.mdc`, `.cursor/rules/swift-tests.mdc`
**Context:** map scope entry [S16-76](../deployment-plan.md#s16-76--drafts-carry-the-marks-they-read); working rule "(Batch 8) Swift carries the marks it reads"; bar 47; Spike 15 rule "A value can be marked unknown or supplied" ([`../../spike-15/deployment-plan.md`](../../spike-15/deployment-plan.md)); [`docs/source-layer-data-model.md`](../../../source-layer-data-model.md) (metadata values, "Unknown and supplied")
**Runs on:** macOS with Xcode for STEP-3 to STEP-5 and §10. STEP-1 and STEP-2 run anywhere with Go. No proto change, so nothing is regenerated
**Planned:** 2026-11-28 against `main` @ `fb859cf`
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

A metadata value can be stored as unknown (the record does not give it) or supplied (taken from elsewhere), and the Source date can be too (Spike 15). The engine sends each mark to Swift, but Swift drops it. Saving an Artifact, Evidence graph or Citation sheet whose board holds an unknown value fails: the row goes back with no text and no mark, and the engine refuses a blank value. A supplied value goes back unmarked. Editing a supplied value's text on the Source page clears Supplied for the same reason. After this PR, Swift holds each mark it reads and sends it back unchanged on every metadata write. The engine settles each mark against the text it is sent, so text typed into an unknown value stores a plain value.

**Why now.** Map review K8-1 (Batch 8, 2026-11-26). S16-74 sends the Copy sheet's date with its mark, S16-77 lays a draft over a Source's metadata, and S15-41 and S15-42 add the control that edits a mark. Each needs a field Swift already holds.

**What stays.** Every view. The wire (`ValueMark` already rides on `MetadataWorkspaceEntry`, `MetadataValue`, `SetMetadataRequest` and `Source`). The Source date dialog's write, which still sends no mark (S15-42). Reads, which already settle. The audit, which records the pair it stores.

## 2. User stories

**US-1.** As a researcher, when I save a sheet whose metadata holds a marked value, the mark stays.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | An Artifact whose Provider is marked unknown; the Artifact sheet is opened, its label changed to "Front", Save | The save succeeds; Provider is still unknown, with no text |
| AC-1.2 | An Artifact whose Provider is "Ancestry" marked supplied; the sheet's Roll set to "12", Save | Provider is still "Ancestry", supplied; Roll is "12", unmarked |
| AC-1.3 | The same on an Evidence graph's sheet and a Citation's metadata sheet | As AC-1.1 and AC-1.2: each goes through the same draft |
| AC-1.4 | A Source's Publisher is "Topeka Press" marked supplied; on the Source page the text is edited to "Topeka Pub. Co." | Publisher is "Topeka Pub. Co.", still supplied |

**US-2.** As the engine, I settle each mark against the text a write sends, so a client that keeps the mark it read never sends a refused pair.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Draft or Set: Provider marked unknown, text "FamilySearch" | Stored "FamilySearch", no mark; no refusal |
| AC-2.2 | Draft or Set: marked supplied, text "  " | Settles to no mark; the blank value is refused as `sourcemetadata.invalid` naming the field, as an unmarked blank is today |
| AC-2.3 | Draft or Set: both marks, no text | Stored unknown |
| AC-2.4 | Draft or Set: both marks, text "Topeka" | Stored "Topeka", supplied |
| AC-2.5 | Draft or Set: marked unknown, no text | Stored unknown (unchanged) |

**US-3.** As a contributor, the Source's date mark reaches Swift.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | A wire `Source` with `date_mark { supplied: true }` | `GoStore.mapSource(_:).dateMark == .supplied`; no `date_mark` maps to nil |

## 3. Scope

| In | Covered by |
| --- | --- |
| `sourcemetadata.normalizeFor` settles the mark, and every metadata write (Set, Apply, CreateAll) stores the settled mark (D-1, D-2) | STEP-1, AC-2.1 – AC-2.5 |
| Handler tests: a draft and a Set over marks | STEP-2, AC-1.1, AC-1.2, AC-2.1 |
| Swift `CatalogValueMark` *(new)*; `CatalogMetadataEntry.mark`, `CatalogMetadataDraft.Value.mark`, `CatalogSource.dateMark`; `GoStore` maps them | STEP-3, AC-3.1 |
| `GenealogyStore.setMetadata` sends the held mark; `SourcePageMetadataHost` passes it; `FakeStore` keeps marks | STEP-4, AC-1.4 |
| `MetadataDraftHost` carries each row's mark in `draft`, `isChanged` and `clear` | STEP-5, AC-1.1 – AC-1.3 |
| Docs: the `valuemark` and `sourcemetadata` doc comments (STEP-1), `source-layer-data-model.md`, `add-date-value` | STEP-1, STEP-6 |

| Out | Home |
| --- | --- |
| Any control that shows or edits a mark, on a board or the date dialog | S15-41, S15-42 |
| The Source date dialog sending the held date mark (`setSourceDate`); `sources.SetDate` settling | S15-42 |
| The Copy request's `date_mark` | S16-74 |
| `CreateSourceRequest`'s `date_mark` | S15-42 |
| Rewording `error.valuemark.invalid` | S15-41 (its scope entry already says only the date write can still refuse a mark) |
| Marks in `core/database/sourcemetadata/testdata/draft_board_scenarios.json` and `MetadataDraftHostParityTests` | not planned: the scenarios test the board's row rules, which marks do not change; T-1 to T-7 pin the marks |
| `CatalogInheritedMetadataValue.isUnknown` becoming a `CatalogValueMark` | not planned: the inherited value is display only, and `displayText` already carries the brackets for supplied |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Mark rules | `core/valuemark/valuemark.go` `Validate`, `Settle` | `Settle`'s doc says "Writes and the audit keep the stored pair"; after this PR metadata writes settle |
| Metadata check | `core/database/sourcemetadata/sourcemetadata.go` `normalizeFor` | Validates the mark as sent: unknown with text is `valuemark.ErrInvalid`. Returns only the text |
| Live set | same file, `Set` | Passes `in.Mark` to `putValueTx` unsettled |
| Draft write | same file, `apply` (behind `Apply` and `CreateAll`) | Same: `putValueTx(…, normalized[i], in.Mark)` |
| Doc comments | same file, `Set`, `Apply`, `normalizeFor` | Say a refused mark is `valuemark.ErrInvalid` |
| Draft wire | `api/ffi/handlers/metadata.go` `parseDraft`, `applyDraft` | Already read each value's mark; no change |
| Go tests | `core/database/sourcemetadata/sourcemetadata_test.go` `TestValueMarks` (its `refused` table), `TestApply` case "a draft with a refused mark names its field and writes nothing" | Pin the refusals D-1 removes |
| Handler test | `api/ffi/handlers/metadata_test.go` `TestMetadataValueMarks` step "unknown with text is refused, naming the field" | Same |
| Swift types | `macos/App/Platform/GenealogyStore.swift` `CatalogMetadataEntry`, `CatalogMetadataDraft.Value`, `CatalogSource` | No mark field |
| Store protocol | same file, `GenealogyStore.setMetadata(projectDir:userID:owner:fieldID:valueText:)` | No mark, so a live set clears a stored mark |
| Mapping | `macos/App/Platform/GoStore.swift` `mapSource` (internal), `mapMetadataEntry` and `mapMetadataDraft` (both `private`), `setMetadata` | Drop `mark` / `date_mark` both ways |
| Draft host | `macos/App/Features/MetadataBoard/MetadataDraftHost.swift` `draft`, `Shown`, `clear(fieldID:)` | `draft` sends `fieldID` and `valueText` only, so an unknown row goes back as a blank unmarked value and the save is refused |
| Live host | `macos/App/Features/Sources/SourcePageMetadataHost.swift` `set(fieldID:valueText:)` | Calls `setMetadata` with no mark |
| Fake | `macos/App/Platform/FakeStore.swift` `setMetadata`, `setSourceDate`, `copySource` | `setMetadata` ignores its arguments; `copySource`'s `copyDate` copies `date` and `dateSortKey` only |
| Other conformer | `macos/ProvenenciaTests/OnboardingModelTests.swift` `ThrowingStore.setMetadata` | Must gain the parameter |
| Fixture | `macos/ProvenenciaTests/CatalogFixtures.swift` `catalogMetadataEntry` | `hasValue: !value.isEmpty`, so it cannot build an unknown row |
| Mapping tests | `macos/ProvenenciaTests/SourceMappingTests.swift` `mapsDateSortKey` | The suite to extend |
| Draft host tests | `macos/ProvenenciaTests/MetadataDraftHostTests.swift` | No mark case |

**Precedent.** S15-37 ([#879](https://github.com/Jake-Robins-Studios/provenencia/pull/879)) put `ValueMark` on the wire, and its reads settle in `readByOwners` with `valuemark.Settle(…, strings.TrimSpace(text) != "")`. Copy that call for the write. `SourceMappingTests.mapsDateSortKey` is the shape for a Swift mapping test: build a proto, call the static map, `#expect`.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `normalizeFor` settles the mark with `valuemark.Settle(mark, trimmed != "")` and returns the settled mark beside the text. It no longer calls `valuemark.Validate`: `Settle`'s result always passes it | One helper settles for every metadata write, Set and drafts alike (user, 2026-11-28) | Settling in `apply` only — the live Source board then drops Supplied on an edit, and two write paths would follow two rules |
| D-2 | `Set` and `apply` pass the settled mark to `putValueTx`. The unchanged-value check (`prev.Mark == mark`) compares the settled mark with the stored pair | A stored damaged pair is then rewritten settled on its next save, which is what a read already shows | Comparing with the mark as sent — a sent pair that settles to the stored one would write a no-op change |
| D-3 | No metadata write returns `valuemark.ErrInvalid` after this PR. The code stays in `apperr` and its copy stays in `L10n.Errors`: `sources.SetDate` still refuses a mark that does not fit its date | The date write is S15-42's | Settling the date write here — out of scope (§3) |
| D-4 | Swift's mark is `enum CatalogValueMark: Sendable, Equatable { case unknown, supplied }`, held as `CatalogValueMark?` (nil is no mark). It lives in `GenealogyStore.swift` beside `CatalogMetadataEntry` | The three valid states and no others; reads never send both, because they settle | A struct of two Bools — it can hold the pair every store refuses |
| D-5 | Wire to Swift: `unknown` → `.unknown`, else `supplied` → `.supplied`, else nil. Swift to wire: nil → no `mark` field set; `.unknown` → `ValueMark { unknown: true }`; `.supplied` → `ValueMark { supplied: true }`. One pair of static helpers in `GoStore` (Codebase fit) used by every mapping | One mapping, as `mapDateValue` is one | Inline per call site — four copies |
| D-6 | `CatalogMetadataEntry.mark` is set only when `hasValue`, as the wire's `mark` is. `MetadataDraftHost.clear` sets `mark = nil` on a row it empties. `set` keeps the row's mark, and a row `set` appends has none. Swift never changes a mark otherwise | Swift never decides a mark (working rule); the engine settles typed text | Clearing Unknown in Swift when text is typed — Swift would decide a mark |
| D-7 | `MetadataDraftHost.Shown.Saved` gains `mark`, so a changed mark is a change | S15-41's control edits a mark through this host, and the Save it enables must send it | Comparing text only — a mark-only edit would send no draft |
| D-8 | `GenealogyStore.setMetadata` gains `mark: CatalogValueMark?` as its last parameter, with no default. `SourcePageMetadataHost.set` passes the mark of `entries`' row for the field (nil when there is none) | Every caller states the mark it sends, and the compiler finds them all | A default of nil — a later caller would silently clear marks again |
| D-9 | `FakeStore.setMetadata` records each call's mark in `setMetadataMarks: [CatalogValueMark?]` *(new)*. `FakeStore.copySource` copies `dateMark` with `copyDate`, and `FakeStore.setSourceDate` sets `dateMark = nil` | The fake mirrors the wire: Copy carries the mark with the date, and a date set with no mark clears it | — |
| D-10 | `GoStore.mapMetadataEntry` and `mapMetadataDraft` drop `private` (stay `static`), as `mapSource` is, so mapping tests call them | Precedent `mapSource` | A round trip through the dylib — the Swift tests have no such harness |

**Rules this plan bends.** The working rule "(Batch 8) Swift carries the marks it reads" says "An owner's draft write settles each mark". D-1 widens it to every metadata write, the Source page's Set included → so the live board stops dropping a mark and one helper owns the rule → the user chose this (2026-11-28) → the rule was rewritten with this plan.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `CatalogValueMark` *(new)* | type | `CatalogInheritedMetadataValue.isUnknown` (one Bool, display only) | It cannot say supplied, and is not a value sent back |
| `CatalogMetadataEntry.mark`, `CatalogMetadataDraft.Value.mark`, `CatalogSource.dateMark` *(new)*, each `CatalogValueMark? = nil`, declared last (after `staysWithoutValue`, `valueText` and `createdAt`), so every memberwise call site keeps compiling | fields | — | The working rule names them |
| `GoStore.mapValueMark(_:) -> CatalogValueMark?` and `GoStore.wireValueMark(_:) -> Provenencia_Engine_V1_ValueMark?` *(new)*, static | func | `mapDateValue`, `wireOwner` | Same shape, new type |
| `FakeStore.setMetadataMarks` *(new)* | test hook | `createArtifactMetadata` | Same shape |
| `catalogMetadataEntry(_:_:…, mark:)` parameter *(new)*, default nil; `hasValue` becomes `!value.isEmpty \|\| mark != nil` | helper | the fixture itself | Extended in place |

Searched: `rg "ValueMark|isUnknown|mark" macos/App` (only `isUnknown` on the inherited value); `rg "valuemark\.(Validate|Settle)" --type go`.

**Builds on.** `valuemark.Settle`, already the read's rule; `normalizeFor`, the one check every metadata write calls; `GoStore`'s static map helpers.
**Deletes.** The `valuemark.Validate` call in `normalizeFor`. The refusal cases D-1 removes become stored-value cases in `TestValueMarks`, `TestApply` and `TestMetadataValueMarks` (§8). No callee loses its last caller: `valuemark.Validate` keeps `sources.SetDate`.
**Next adds.** S15-41 edits `CatalogMetadataEntry.mark` through the hosts' existing writes. S15-42 sends `CatalogSource.dateMark` through `setSourceDate`. S16-74 sends it in the copy request with `GoStore.wireValueMark`.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| A draft row with no text and `.unknown` | `sourcemetadata.apply` → `normalizeFor` | Returns "" with Unknown before `normalizeValue` (today's code); T-1 |
| A Set with text over a held `.unknown` | `Set` | Settles to no mark; T-1, T-3 |

### Scale

At the map's Scale (a Source with 60 metadata values): a draft carries 60 marks, read once each; no new query, write or cache key. A settled mark that differs from a damaged stored pair writes one update for that row, as any edit does.

### Edges

- **Assumptions.** `putValueTx` writes nothing when text and mark equal the stored pair (D-2); `normalizeFor` treats blank as no text, and so does `Settle` here, with the same `trimmed` (T-1).
- **Neighbors.** Unknown with no text stays unknown; unknown with text becomes plain; supplied with text stays; supplied with blank text is the blank-value refusal; both settle by text (AC-2.1 – AC-2.5, T-1). An unmarked value is unchanged.
- **Removed inputs.** A field deleted between read and save: `loadFields` refuses it as today; the mark changes nothing.
- **Real data.** None — no table or seed drives the rule.
- **Untrusted size.** None — one mark per value, already bounded by the draft's field list.

### Schema

None — the mark columns exist (S15-37, S15-43).

### Go core

| Package | Change |
| --- | --- |
| `core/database/sourcemetadata` | `func normalizeFor(field metadatafields.Field, text string, mark valuemark.Mark) (string, valuemark.Mark, error)`; `Set` and `apply` keep the settled marks (a local `[]valuemark.Mark` in `apply`; never write into the caller's `d.Values`). Doc comments on `Set`, `Apply` and `normalizeFor` say the mark is settled and drop "A refused mark is valuemark.ErrInvalid" |
| `core/valuemark` | Doc only: the package doc says the metadata writes settle and the Source date write validates; `Settle`'s doc drops "Writes and the audit keep the stored pair" and says the metadata writes store the settled mark |

Errors: none new; `valuemark.invalid` no longer comes from a metadata write (D-3).

### FFI

None — the handlers already read and send each mark; `api/ffi/handlers/value_mark.go`'s `parseValueMark` doc ("The stores check the mark (valuemark.Validate)") becomes "The stores settle or check the mark".

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Mark type | `CatalogValueMark` | `macos/App/Platform/GenealogyStore.swift` | D-4 |
| Mapping | `GoStore` statics | `macos/App/Platform/GoStore.swift` | `mapSource` sets `dateMark: s.hasDateMark ? mapValueMark(s.dateMark) : nil`; `mapMetadataEntry` sets `mark` from `e.hasMark`; `mapMetadataDraft` and `setMetadata` set `mark` when `wireValueMark` is non-nil |
| Draft host | `MetadataDraftHost` | `macos/App/Features/MetadataBoard/MetadataDraftHost.swift` | D-6, D-7 |
| Live host | `SourcePageMetadataHost` | `macos/App/Features/Sources/SourcePageMetadataHost.swift` | D-8 |

States: no view changes. Accessibility: none.

### Strings

None — no copy is added or removed; `error.valuemark.invalid` stays for the date write (D-3).

## 7. Steps

**STEP-1 — The engine settles every metadata write's mark**
Files: `core/database/sourcemetadata/sourcemetadata.go`, `sourcemetadata_test.go`, `core/valuemark/valuemark.go`, `api/ffi/handlers/value_mark.go` (doc).
Do: D-1, D-2 and the doc comments in §6 Go core. Turn the `refused` rows of `TestValueMarks` that settle into stored rows (T-1), and rewrite `TestApply`'s refused-mark case (T-2).
Check: from the repo root, `CGO_ENABLED=1 go test -tags fts5 ./core/database/sourcemetadata/ ./core/valuemark/` passes.

**STEP-2 — Handler tests for a draft and a Set over marks**
Files: `api/ffi/handlers/metadata_test.go`.
Do: T-3 and T-4.
Check: from the repo root, `CGO_ENABLED=1 go test -tags fts5 ./api/ffi/handlers/ -run 'TestMetadataValueMarks|TestMetadataDraftMarks'` passes, then the whole `./api/... ./core/...`.

**STEP-3 — Swift reads and sends the marks**
Files: `GenealogyStore.swift`, `GoStore.swift`, `macos/ProvenenciaTests/SourceMappingTests.swift`. Skill: `add-swift-test`.
Do: D-4, D-5, D-10 and the three fields. Map `mark` in `mapMetadataEntry` and `mapMetadataDraft`, and `dateMark` in `mapSource`.
Check: T-5 passes (`xcodebuild test -project macos/Provenencia.xcodeproj -scheme Provenencia -destination 'platform=macOS' -only-testing:ProvenenciaTests/SourceMappingTests`).

**STEP-4 — The live board sends the held mark**
Files: `GenealogyStore.swift` (`setMetadata`), `GoStore.swift`, `FakeStore.swift`, `SourcePageMetadataHost.swift`, `OnboardingModelTests.swift` (`ThrowingStore`), `SourcePageModelTests.swift`, `SourceCopyModelTests.swift`.
Do: D-8, D-9.
Check: the project builds; T-6 and T-8 pass.

**STEP-5 — The draft host carries each row's mark**
Files: `MetadataDraftHost.swift`, `CatalogFixtures.swift`, `MetadataDraftHostTests.swift`.
Do: D-6, D-7; the fixture's `mark:` parameter.
Check: T-7 passes; `MetadataDraftHostTests`, `MetadataDraftHostParityTests`, `SourceGraphFormModelTests` and `CitationComposerModelTests` stay green.

**STEP-6 — Docs and version**
Files: `docs/source-layer-data-model.md` (the "**Unknown and supplied.**" paragraph of metadata values: after "A write without a mark is a value with no mark" add "Every write settles the mark it is sent against its text (`valuemark.Settle` in `sourcemetadata.normalizeFor`): text with Unknown stores a plain value, blank text with Supplied is a blank value."), `.agents/skills/add-date-value/SKILL.md` (under "## Cross-layer use", one bullet: "The Source date's mark reaches Swift as `CatalogSource.dateMark` (`CatalogValueMark?`) and goes back unchanged; `sources.SetDate` validates it (`valuemark.Validate`)."), `../deployment-plan.md` (the S16-76 row status; the working rule and S15-41's entry were updated when this plan was written), `docs/deployment-plan/spike-16/completed.md`, this plan, `VERSION`, `core/version.go`, all four `MARKETING_VERSION` lines in `macos/Provenencia.xcodeproj/project.pbxproj`.
Do: per the Definition of done.
Check: `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-16/prs/S16-76-drafts-carry-marks.md`; `scripts/check-pr.sh` prints `check-pr: PASS`.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/database/sourcemetadata/sourcemetadata_test.go` `TestValueMarks` | Per level, by `Set`: unknown + "Topeka" → "Topeka", no mark; both + none → unknown; both + "Topeka" → "Topeka", supplied; supplied + "  " → `ErrInvalid` (not `valuemark.ErrInvalid`) naming the field, nothing written; empty, no mark → `ErrInvalid` as today | AC-2.1, AC-2.2, AC-2.3, AC-2.4, AC-2.5, D-1 |
| T-2 | Go | same file, `TestApply` case "a draft settles each mark against its text" (replaces the refused-mark case) | Draft {f1 "ok"; f2 "text" + unknown} → both stored, f2 unmarked; a draft {f1 unknown, no text; f2 "text"} over that → one change, f1's update, f1 unknown; the same draft again → no changes | AC-2.1, AC-2.5, D-2 |
| T-3 | Go | `api/ffi/handlers/metadata_test.go` `TestMetadataValueMarks` step "unknown with text stores the text unmarked" (replaces the refused step) | `SetMetadata` "Topeka" + unknown → entry "Topeka", no mark | AC-2.1, AC-1.4 |
| T-4 | Go | same file, `TestMetadataDraftMarks` *(new)* | Copy the `update(label, draft, links)` helper of `TestUpdateArtifactMetadata` (`api/ffi/handlers/artifacts_test.go`): `UpdateArtifactRequest{ProjectDir, UserId, ArtifactId: m.page1, Label, Metadata}`; the board is `UpdateArtifactResponse.metadata`, read with `metadataByField`. On `m.artifact`: Set provider unknown; `UpdateArtifact` with label "Front" and a draft {provider "", unknown} → the response board's provider has `has_value`, no text, mark unknown. Then Set provider "Ancestry" supplied; draft {provider "Ancestry", supplied; extra "12"} → provider supplied, extra unmarked. Then draft {provider "FamilySearch", unknown} → "FamilySearch", no mark | AC-1.1, AC-1.2, AC-2.1 |
| T-5 | Swift | `macos/ProvenenciaTests/SourceMappingTests.swift` `mapsValueMarks` *(new)* | `mapSource` with `date_mark` supplied → `.supplied`, none → nil; `mapMetadataEntry` with mark unknown → `.unknown`, none → nil; `mapMetadataDraft` of values with `.unknown`, `.supplied`, nil → wire `mark.unknown`, `mark.supplied`, `hasMark == false` | AC-3.1, D-5 |
| T-6 | Swift | `macos/ProvenenciaTests/SourcePageModelTests.swift` `liveSetSendsTheHeldMark` *(new)* | As the test near `store.setMetadataError = catalogMetadataRefusal()` drives a save: `makeStore(metadata:fields:)` with `catalogMetadataField("publisher", label: "Publisher")` and the raw `CatalogMetadataEntry(field:valueText: "Topeka Press", hasValue: true, suggested: false, sortOrder: 0, mark: .supplied)` (the fixture's `mark:` comes in STEP-5); `beginEdit`, draft "Topeka Pub. Co.", `save` → `FakeStore.setMetadataMarks == [.supplied]` | AC-1.4, D-8 |
| T-7 | Swift | `macos/ProvenenciaTests/MetadataDraftHostTests.swift` `draftCarriesEachRowsMark` *(new)* | Host opened with provider unknown ("") and url "https://example.org/a" `.supplied`; reorder → `draft.values` = [provider "", `.unknown`; url …, `.supplied`]; `set(provider, "FamilySearch")` → provider's draft value "FamilySearch", `.unknown`; `clear(url)` → the url row's `mark == nil`; a fresh host whose url row's `mark` is set to nil by assigning `host.entries[1].mark` (the test stands in for S15-41's control) → `isChanged`, and `draft` sends the url value with no mark | AC-1.1, AC-1.2, AC-1.3, D-6, D-7 |
| T-8 | Swift | `macos/ProvenenciaTests/SourceCopyModelTests.swift` `fakeCopyCarriesTheDateMark` *(new)* | FakeStore Source with a date and `dateMark: .supplied`; `copySource(… copyDate: true …)` → the copy's `dateMark == .supplied`; `copyDate: false` → nil; `setSourceDate` on the original → its `dateMark == nil` | D-9 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `TestValueMarkChanges` (its "text over unknown" row must still pass), `TestDraftBoardScenarios`, `MetadataDraftHostParityTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left (none added)
- [ ] Sweep: `rg "keep the stored pair|A refused mark is valuemark.ErrInvalid|stores check the mark"` across `core/`, `api/`, `.agents/`, `.cursor/rules/` and `docs/*.md` has no hit left; `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated (done with the plan)
- [ ] UI matches the brief inventory: no brief; no view changed
- [ ] Version bump 0.53.1 → 0.53.2 (VERSION, core/version.go, all four MARKETING_VERSION lines together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief: none
- [ ] Domain doc updated: docs/source-layer-data-model.md (metadata marks settle on write); add-date-value (CatalogSource.dateMark)
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

No view sets a mark yet, so the marks themselves are evidenced by T-4 (AC-1.1, AC-1.2) and T-6 (AC-1.4). In the app:

1. Open a project with a Source and an Artifact with metadata. Open the Artifact sheet, change a value and the label, Save: it saves and the board shows the new value, as before.
2. On the Source page, edit a metadata value: it saves as before.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A test elsewhere relies on a metadata write refusing `valuemark.invalid` | `rg "valuemark.ErrInvalid\|valuemark.invalid" core api macos` before STEP-1; each hit is in §4 or in the date write |
| A damaged stored pair now writes an update on an unrelated save | D-2: that update is the settled pair a read already shows; T-2's repeat draft writes nothing |

**Stop and report if:**

- `normalizeFor` has a caller other than `Set` and `apply` at the planning base.
- A hit of `rg "valuemark.ErrInvalid" core api` outside `sourcemetadata`, `sources` and `valuemark` expects a metadata write to refuse.
- `MetadataBoardModel` writes an entry's `hasValue` or `valueText` without going through a host method (then D-6 does not hold).
- `TestDraftBoardScenarios` or `MetadataDraftHostParityTests` fails after STEP-5.

## 12. Open questions

None.

## 13. PR

**Title:** S16-76 — Drafts carry the marks they read
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-16/prs/S16-76-drafts-carry-marks.md`.
