# S16-74 — Copy Source edits the date, description and Private

**Status:** Blocked — on board S16-D16
**Spike / slice:** Spike 16 · Slice 8a — The Add and Copy Source sheets
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S16-D16](../design/S16-D16-copy-source-fields.md), board not drawn yet
**Board:** — (when agreed: the Source Detail board, page *Dialogs*, section "S16-D16 · Copy Source"; §6 macOS then describes each frame in words)
**Depends on:** S16-73 (landed [#1019](https://github.com/Jake-Robins-Studios/provenencia/pull/1019)), S16-76 (landed [#1032](https://github.com/Jake-Robins-Studios/provenencia/pull/1032)), S16-83 (landed [#1027](https://github.com/Jake-Robins-Studios/provenencia/pull/1027)), S16-D16
**Blocks:** S16-75
**Branch:** `s16-74-copy-source-fields`
**Version bump:** minor, 0.54.1 → 0.55.0 — the Copy sheet edits three more parts, and `CopySourceRequest` replaces two fields with four ([`docs/versioning.md`](../../../versioning.md)); if `main` has moved, the next minor from it
**Skills to load:** [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md), [`add-date-value`](../../../../.agents/skills/add-date-value/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`, `.cursor/rules/swift-tests.mdc` (no `GoStore` or protobuf tests)
**Context:** map scope entry [S16-74](../deployment-plan.md#s16-74--copy-source-edits-the-date-description-and-private); working rules "(Batch 8) The Add and Copy sheets share one set of Source fields", "(Batch 8) The Copy request carries values, not ticks", "(Batch 8) A copy carries Private", "(Batch 8) Swift carries the marks it reads", "(Batch 9) One date form, every host"; bar 45, bar 47's date half, bar 52's Copy half; [`docs/source-layer-data-model.md` § 4.2](../../../source-layer-data-model.md#42-copy-source); the S16-73 plan's **Landed** note (the field order)
**Runs on:** macOS with Xcode for STEP-4 to STEP-6 and §10. STEP-1 and STEP-3 run anywhere with Go, from the repo root; STEP-2 also needs `protoc-gen-swift`
**Planned:** 2026-11-29 against `main` @ `0678ce7`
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

Copy Source shows the same Source fields as Add Source, filled with the original's values: Title ("Copy of …"), Type, Private, Description and the Published date. Each can be changed before the copy is made, and the copy takes what the sheet shows. The Published date and Description ticks go; Metadata and Credibility stay ticks, and the Artifact checklist stays. A Clear date button under the date form empties it, on both sheets (user, 2026-11-29). The copy keeps the original's date mark, settled by the engine.

**Why now.** User request (2026-11-26), Batch 8. S16-73 built the shared fields and the one composer, S16-76 gave Swift the date mark, S16-83 condensed the date form; this PR puts the Copy sheet on all three. S16-75 hosts the metadata board on this sheet next.

**What stays.** The sheet's title, subtitle, buttons, Callouts and load states; the Metadata and Credibility ticks; the Artifact checklist; credibility, metadata and Artifacts read from the original by the engine; the copy's cover and graphs; Add Source apart from Clear date.

## 2. User stories

**US-1.** As a researcher copying a Source, I see its date, description and Private already filled in, and change any of them, so that the copy starts right without a second visit to its page.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Original "1880 census, Ward 4, Altona", private, dated 1 Jun 1880, described "Enumeration district 12"; open Copy | Before the parts load: Title "Copy of 1880 census, Ward 4, Altona", Type Census, Private ticked, Description "Enumeration district 12", the date form Year 1880 Month 6 Day 1; no Published date or Description tick |
| AC-1.2 | AC-1.1, change Year to 1881, Description to "District 13", untick Private; Copy | The copy's page header shows 1 Jun 1881 and Private off; its Description reads "District 13"; the original still reads 1 Jun 1880, private, "Enumeration district 12" |
| AC-1.3 | AC-1.1, press Clear date; Copy | The form is empty, Clear date hides, focus is on Year; the copy is undated |
| AC-1.4 | An undated, undescribed, public original; open Copy | Description and the date form empty, no Clear date, Private unticked; Copy makes an undated, public copy with no description |
| AC-1.5 | AC-1.1, type Month 13 | The form's month error shows; Copy is disabled |
| AC-1.6 | Original dated by a range 1879–1880, or a phrase "Spring 1880" | The form opens on that range or phrase; Copy unchanged makes a copy with the same date |

**US-2.** As a researcher, a copy keeps the original's date mark, and the engine settles it against the date I send.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Original dated 1880 marked supplied; Copy unchanged | The copy's date is 1880, marked supplied |
| AC-2.2 | AC-2.1, Clear date; Copy | The copy is undated with no mark |
| AC-2.3 | Original marked unknown (no date); Copy unchanged | The copy is undated, marked unknown |
| AC-2.4 | AC-2.3, type 1880; Copy | The copy is dated 1880 with no mark |

**US-3.** As a researcher, the sheet asks before discarding only real changes.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | Open Copy, open More options, change Kind with nothing typed; Cancel | Closes with no confirm |
| AC-3.2 | Open Copy, change the description, or untick Private, or press Clear date on a dated original; Cancel | The kit's discard confirm |
| AC-3.3 | Change Year 1880 → 1881 → 1880; Cancel | Closes with no confirm |

**US-4.** As a researcher adding a Source, once I type a date I can clear it in one press.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-4.1 | Add Source, type 1880 in Year | Clear date shows under the form; pressing it empties the form, hides the button, focuses Year |

## 3. Scope

| In | Covered by |
| --- | --- |
| CS-1, CS-2: the shared fields on Copy, filled from the original on open | STEP-4, STEP-5, AC-1.1, AC-1.4, AC-1.6 |
| CS-3, CS-4: only Metadata and Credibility ticks; the checklist stays | STEP-4, STEP-5, AC-1.1 |
| CS-5: 560 pt, scrolling body | STEP-5 |
| CS-6: Clear date in `SourceFields`, both sheets | STEP-5, AC-1.3, AC-4.1 |
| CS-7: a date that does not parse disables Copy | STEP-4, AC-1.5 |
| CS-8: Copy writes the sheet's values; dirty against the opened values | STEP-1 – STEP-5, AC-1.2, AC-3.1 – AC-3.3 |
| CS-W1: same dialog at Wide | STEP-5 |
| `CopySourceRequest` carries description, date, `date_mark`, `is_private`; `copy_description` and `copy_date` reserved | STEP-2, AC-2.1 – AC-2.4 |
| `SourceTitleTypeFields` folds into `SourceFields` | STEP-5 |

| Out | Home |
| --- | --- |
| The metadata board on the Copy sheet; the Metadata tick going | S16-75 |
| A control that shows or edits the date mark; `date_mark` on `CreateSourceRequest` | S15-42 |
| The Source date dialog's own Clear date (it sets `clears`, which its Save needs) moving onto `SourceFields`' button | not planned |
| Copy Source Type's ticks (`SourceTypeCopyDialog`) | not planned |
| Credibility as editable fields on the Copy sheet | not planned |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Copy request | `api/proto/engine.proto` `CopySourceRequest` | `bool copy_description = 6`, `bool copy_date = 10`: ticks; no Private |
| Copy handler | `api/ffi/handlers/sources.go` `CopySource` | Maps the bools into `sourcecopy.CopyInput` |
| Copy write | `core/database/sourcecopy/sourcecopy.go` `CopyInput`, `apply`, package doc | `Description`, `Date` bools keep or drop the original's; `Private` never set, doc says "A copy is public" |
| Create handler (pattern) | `api/ffi/handlers/sources.go` `CreateSource` | Reads `valuecodec.OptionalDateFromProto(req.GetDate())` and `GetIsPrivate()` into a `sourcecopy.Draft`: the shape to copy |
| Date write | `core/database/sources` `SetDate` | Settles the mark with `valuemark.Settle(mark, date != nil)` (S16-76) |
| Store API | `macos/App/Platform/GenealogyStore.swift` `copySource(...copyDescription:copyMetadata:copyCredibility:copyDate:artifactIDs:)` | Bools for description and date; no Private, no mark |
| GoStore | `macos/App/Platform/GoStore.swift` `copySource` | Sets the bools; `createSource` shows `mapDateValueToProto`; `CatalogValueMark.wire` maps a mark out |
| FakeStore | `macos/App/Platform/FakeStore.swift` `copySource` | Copies the original's description and date when ticked; always public |
| Store stubs and callers | `macos/ProvenenciaTests/OnboardingModelTests.swift` (stub `copySource`), `EvidenceGraphStoreTests.swift` (three calls), `SourceCopyModelTests.swift` `fakeCopyCarriesTheDateMark` | Old signature |
| Draft | `macos/App/Features/Sources/SourcesModel.swift` `SourcesModel.Draft` | Title, type, description, `date: DateValueDraft`, `isPrivate`; no mark |
| Copy model | `macos/App/Features/Sources/SourceCopyModel.swift` `SourceCopyChoices`, `SourceCopyModel` | `prefill` is a `let` with an empty description and blank date; `includeDate`, `includeDescription`, `dateLine`, `dateAvailable`, `descriptionAvailable`; `isDirty` is `choices != prefill`, so opening More options (`DateValueDraft.showAdvanced`) would count |
| Copy sheet | `macos/App/Features/Sources/SourceCopyDialog.swift` `SourceCopyDialogModifier`, `SourceCopyForm` | Width 520, no scroll; `SourceTitleTypeFields`; four `PVCopyPartTick`s |
| Shared fields | `macos/App/Features/Sources/SourceFields.swift` `SourceFields` | Add Source's only; composes `SourceTitleTypeFields` with Private as its `typeTrailing`; focus order `[.description, .date]`; no Clear date |
| Title and Type | `macos/App/Features/Sources/SourceTitleTypeFields.swift` `SourceTitleTypeFields` | Generic over `TypeTrailing`, plus an `EmptyView` init kept for Copy |
| Add sheet | `macos/App/Features/Sources/SourcesListView.swift` `SourcesAddDialog` | 560 pt, `scrollsBody: true`, `scrollTarget: Self.topID`, `scrollRequest: model.createErrorScrollRequest`: the pattern for CS-5 |
| Date dialog Clear (pattern) | `macos/App/Features/Sources/SourceDateDialog.swift` `SourceDateForm.clearControls` | `PVButton(L10n.Sources.sourceDateClear, variant: .ghost, size: .sm, icon: .trash)` |
| Strings | `macos/App/Platform/L10n.swift` `L10n.Sources.copySourceDate`, `.copySourceDescription`, `.copySourceDescriptionHint` | Tick copy that goes |
| Comment | `macos/App/Features/SourceTypes/SourceTypeDraft.swift:32` | Names `SourceTitleTypeFields` |
| Tests | `core/database/sourcecopy/sourcecopy_test.go` `TestCopy` (`allParts`, "carries the date as its own row", "carries the date's mark with the date", "date chosen on an undated original", "a stored phrase over the cap is refused", "date not chosen"); `api/ffi/handlers/sources_test.go` `TestCopySource` ("copy carries the date when chosen and stays public", "copy without the date is undated", helper `notPublicDatedCopyRequest`); `macos/ProvenenciaTests/SourceCopyModelTests.swift` | Assert the ticks |

**Precedent.** S16-73 ([#1019](https://github.com/Jake-Robins-Studios/provenencia/pull/1019)) added the date and `is_private` to `CreateSourceRequest`: copy its handler read, `GoStore` mapping, `FakeStore` shape and `draft.date.value`. S16-76 ([#1032](https://github.com/Jake-Robins-Studios/provenencia/pull/1032)) mapped marks with `CatalogValueMark(wire:)` / `.wire` and `parseValueMark`: copy that.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `sourcecopy.CopyInput` holds values for the parts the sheet shows: `Description string`, `Date *datevalue.Value`, `DateMark valuemark.Mark`, `Private bool`; `Metadata` and `Credibility` stay bools. `apply` sets them on the draft unconditionally; `ReadDraft` is unchanged | Working rule "The Copy request carries values, not ticks"; `sources.Create` trims, `SetDate` settles the mark | Keeping the bools beside values — two ways to say one thing |
| D-2 | Proto: `reserved 6, 10; reserved "copy_description", "copy_date";` then `string description = 11; DateValueInput date = 12; ValueMark date_mark = 13; bool is_private = 14;`. The handler reads them as `CreateSource` and `SetSourceDate` do | Working rule; field numbers never reused | Renumbering |
| D-3 | The sheet fills from `original` (the `CatalogSource` its opener passes) in `SourceCopyModel.init`; `prefill` stays a `let`. The workspace read still gates Copy, the ticks and the checklist | `original` comes from the same `sourceProto` as the workspace's Source, with description, date, `isPublic` and `dateMark`; filling at init needs no one-shot flag and lets the fields be edited while the parts load (CS-2) | Filling at the first ready load — a one-shot flag, a race with early typing, and blank fields while loading |
| D-4 | `SourcesModel.Draft` gains `dateMark: CatalogValueMark? = nil`. Copy fills it from `original.dateMark` and sends it unchanged; Swift never edits it. Add Source leaves it nil and `createSource` does not send it | Working rule "Swift carries the marks it reads"; gives S15-42 its slot on the Draft (Spike 15's S15-42 context names the Draft) | A mark on `SourceCopyModel` — S15-42 would move it |
| D-5 | Dirty compares values: `SourcesModel.Draft.hasSameValues(as:)` compares `title`, `sourceTypeID`, `description`, `date.value`, `isPrivate`, `dateMark`; `SourceCopyChoices.hasSameChoices(as:)` is `draft.hasSameValues(as:)` and equal `includeMetadata`, `includeCredibility`, `excludedArtifactIDs`; `isDirty` is `!choices.hasSameChoices(as: prefill)`. `SourceCopyChoices` keeps `Equatable`. `DateValueDraft.value` is nil whenever `isBlank`, which ignores kind, qualifier and zone | S16-73 D-9: a date edit is a change of `value`; AC-3.1, AC-3.3 | Synthesized `==` — opening More options would ask to discard |
| D-6 | `SourceTitleTypeFields` folds into `SourceFields`: its Title and Type rows, display rule (`showErrors`) and doc move in; the file, the `TypeTrailing` generic and the `EmptyView` init go | Scope entry; Copy was its last other caller | Keeping the sibling — one caller, a generic slot for one view |
| D-7 | Clear date lives in `SourceFields`, under the date `PVField`, shown while `!draft.date.isBlank`: `PVButton(L10n.Sources.sourceDateClear, variant: .ghost, size: .sm, icon: .trash, focus: …)`; its action sets `draft.date = .empty()` and `focus = .date`. Identifier `<prefix>.dateClear` (outside `<prefix>.date.`, the form's own prefix). The focus `Field` gains `.clearDate`; the `static let order` becomes an instance `var order`: `[.description, .date]`, plus `.clearDate` when shown, and both existing `PVFieldFocus(…, in:)` calls take it. Tab out of the form's last field reaches Clear date; Shift-Tab from Clear date returns to the form through the `.date` handle, which is Year | CS-6 (user, 2026-11-29); one rule in the shared view; S16-83 rule "A kit button takes the field focus handle" | A flag to show it on Copy only — the user chose both sheets |
| D-8 | Clearing does not touch `dateMark`; the engine settles it against the empty date (supplied drops, unknown stays) | Working rule: Swift never decides a mark; AC-2.2 | Dropping the mark in Swift |
| D-9 | The Copy sheet takes `SourceFields.dialogWidth`, `scrollsBody: true`, and the Add sheet's scroll-to-error: `SourceCopyModel.copyErrorScrollRequest` *(new)*, bumped on a failed copy, with a top id in `SourceCopyForm` | CS-5; the same pattern as `SourcesAddDialog` | A fixed height for the checklist — not in the brief |
| D-10 | `copy()` sends `description` trimmed (as `create()` does), `date: draft.date.value`, `dateMark: draft.dateMark`, `isPrivate: draft.isPrivate` | AS parity with Add | — |
| D-11 | `FakeStore.copySource` builds the copy from the sent values as sent: `description`, `date` (the sent `CatalogDateValueInput`, `dateSortKey = date == nil ? nil : nextSourceDateSortKey` as `createSource`), `dateMark` (stored whether or not a date is sent), `isPublic = !isPrivate`. It does not settle the mark; Swift tests assert what the model sends, Go tests the settle (T-1) | `.cursor/rules/swift-tests.mdc`: FakeStore does not re-implement engine rules | Settling in the fake — a second copy of `valuemark.Settle` |

**Rules this plan bends.** None. (D-3 changed the scope entry's wording, not a working rule; the entry was updated with this plan.)

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `CopySourceRequest.description`, `.date`, `.date_mark`, `.is_private` *(new)* | proto fields | `CreateSourceRequest.date`, `.is_private`; `SetSourceDateRequest.mark` | Same types, same reads |
| `SourcesModel.Draft.dateMark` *(new)* | field | `CatalogSource.dateMark` | The draft holds what the sheet sends |
| `SourcesModel.Draft.hasSameValues(as:)` *(new)* | func | `addSheetIsDirty` (compares to blank), `SourceDateFormModel.isDirty` | Neither compares two filled drafts by value |
| `SourceCopyChoices.hasSameChoices(as:)` *(new)* | func | synthesized `==` | Must compare the date by value |
| `SourceCopyModel.copyErrorScrollRequest` *(new)* | property | `SourcesModel.createErrorScrollRequest` | Same pattern, the Copy model's own |
| `SourceFields` Clear date *(new)* | view part | `SourceDateForm.clearControls` | That one sets the dialog's `clears`; this one empties the draft |

**Builds on.** `sourcecopy.CreateFromDraft` (the one composer), `valuecodec.OptionalDateFromProto`, `parseValueMark`, `CatalogValueMark.wire`, `DateValueDraft(from:)`, `PVButton(focus:)`, `PVFormDialog`'s scrolling body.
**Deletes.** `SourceTitleTypeFields.swift` (whole); `SourceCopyChoices.includeDate`, `.includeDescription`; `SourceCopyModel.dateLine`, `.dateAvailable`, `.descriptionAvailable`; the two `PVCopyPartTick`s for date and description; `L10n.Sources.copySourceDate`, `.copySourceDescription`, `.copySourceDescriptionHint` and their catalog entries; `copy_description`, `copy_date` (reserved); `CopyInput.Description bool`, `.Date bool`; the store parameters `copyDescription`, `copyDate`.
**Next adds.** S16-75 replaces the Metadata tick with the board on this sheet and reserves `copy_metadata`. S15-42 edits `Draft.dateMark` from the date form and adds `date_mark` to `CreateSourceRequest`.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| An original deleted while the sheet is open, Copy pressed | `sourcecopy.Copy` → `sources.ErrNotFound` | The save Callout shows the error, as today |
| A sent date the engine refuses (a phrase over the cap) | `sources.SetDate` → `datevalue.ErrInvalid` | Nothing written; the save Callout, as today |

### Scale

At Batch 8's Scale (60 metadata values, 200 Artifacts): unchanged. The copy is one write; the request gains four scalar fields; the sheet does no new read. The body scrolls, so 200 Artifacts no longer push the buttons off screen.

### Edges

- **Assumptions.** `apply` assumes title and type come from the request; it now assumes the same of description, date, mark and Private. `ReadDraft` still reads them; `apply` overwrites, so the original's values never reach the copy unless sent (T-1 "sent values win").
- **Neighbors.** No date sent with a supplied mark → undated, no mark; no date with unknown → unknown kept; a date with unknown → date, no mark (T-1, T-2). An empty description sent on a described original → no description (T-1).
- **Removed inputs.** None — nothing is decided or excluded meanwhile.
- **Real data.** None — no table-driven rule.
- **Untrusted size.** The sent phrase is capped by `datevalue` validation (`MaxPhraseBytes`) in `SetDate` (T-1).

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/database/sourcecopy` | `CopyInput` per D-1; `apply` sets `d.Source.Description = in.Description`, `d.Date = in.Date`, `d.DateMark = in.DateMark`, `d.Source.Private = in.Private`. Package doc: a copy takes the sheet's description, date with its mark and Private; drop "A copy is public" |

### FFI

`api/proto/engine.proto` `CopySourceRequest` per D-2, comment "absent date: undated; the store settles date_mark (valuemark.Settle)". Handler `CopySource`: `Description: req.GetDescription()`, `Date: valuecodec.OptionalDateFromProto(req.GetDate())`, `DateMark: parseValueMark(req.GetDateMark())`, `Private: req.GetIsPrivate()`. Regenerate with `./scripts/generate-proto.sh`.

### macOS

Store signature (GenealogyStore, GoStore, FakeStore, the `OnboardingModelTests` stub):

```swift
func copySource(
    projectDir: String, userID: String, sourceID: String,
    title: String, sourceTypeID: String,
    description: String, date: CatalogDateValueInput?, dateMark: CatalogValueMark?, isPrivate: Bool,
    copyMetadata: Bool, copyCredibility: Bool, artifactIDs: [String]
) async throws -> (CatalogSource, CatalogWriteEffects)
```

GoStore: `req.description_p = description` (SwiftProtobuf renames `description`), `if let date { req.date = Self.mapDateValueToProto(date) }`, `if let dateMark { req.dateMark = dateMark.wire }`, `req.isPrivate = isPrivate`.

Prefill (D-3): `SourcesModel.Draft(sourceTypeID: original.sourceTypeID, title: L10n.Sources.copySourceTitlePrefill(original.title), description: original.description, date: original.date.map(DateValueDraft.init(from:)) ?? .empty(), isPrivate: !original.isPublic, dateMark: original.dateMark)`.

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Copy sheet | `pvFormDialog` | `SourceCopyDialog.swift` | `SourceFields.dialogWidth`, `scrollsBody: true`, scroll target and request (D-9) |
| Source fields | `SourceFields` | `SourceFields.swift` | `accessibilityIdentifierPrefix: "sources.copy"`; Title, Type | Private, Description, Published date (with its `PVField` error `draft.validation.dateError`), Clear date |
| Clear date | `PVButton` | `SourceFields.swift` | D-7 |
| Ticks | `PVCopyPartTick` ×2 | `SourceCopyDialog.swift` | Metadata, Credibility, inside `PVFormLoadArea` under "Copy from the original" |
| Artifacts | `PVArtifactChecklist` | unchanged | |

`SourceFields` doc: the Source fields of the Add and Copy sheets; `dialogWidth` doc: the width of both sheets. States: loading — the fields filled, the ticks' place loading, Copy disabled; read failure — the fields kept, the Callout with Read again; save failure — the Callout at the top, scrolled to. Accessibility: Clear date is a Tab stop after the date form; after it, focus lands on Year.

**Frames.** Once the board is agreed, this section describes each S16-D16 frame in words.

### Strings

Removed: `L10n.Sources.copySourceDate` ("Published date" tick), `.copySourceDescription`, `.copySourceDescriptionHint`. Reused: `L10n.Sources.sourceDateClear`. No new key. Old-scope copy: `copySourcePartsHeading` "Copy from the original" now heads two ticks; it stays.

## 7. Steps

**STEP-1 — The copy write takes values**
Files: `core/database/sourcecopy/sourcecopy.go`, `sourcecopy_test.go`. Skill: `add-date-value`.
Do: D-1; package doc. Rewrite `TestCopy`'s `allParts` to send the original's values and the date cases as T-1.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/sourcecopy/` passes (the handler does not compile until STEP-2; run only this package).

**STEP-2 — The request carries values**
Files: `api/proto/engine.proto`, the Go and Swift generated files the script writes (`macos/App/Platform/Generated/engine.pb.swift` among them), `api/ffi/handlers/sources.go`, `sources_test.go`. Skill: `add-ffi-handler`.
Do: D-2; `./scripts/generate-proto.sh` (needs `protoc`, `protoc-gen-go` and `protoc-gen-swift`; where `protoc-gen-swift` is missing, run this step on the Mac); the handler read. In `sources_test.go`: the "copies a source with its Artifact" case drops `CopyDescription: true`; `notPublicDatedCopyRequest(t, date *engine.DateValueInput)` sends `Date: date`, `IsPrivate: true`, `CopyMetadata: true, CopyCredibility: true` and no description; T-2.
Check: `CGO_ENABLED=1 go test -tags fts5 ./api/ffi/handlers/ -run 'TestCopySource'` passes.

**STEP-3 — Go suite**
Check: `CGO_ENABLED=1 go test -tags fts5 ./...` passes; `rg "GetCopyDescription|GetCopyDate|CopyDate:|CopyDescription:" api/ffi/handlers/sources.go api/ffi/handlers/sources_test.go core/database/sourcecopy` finds nothing (`CopySourceTypeRequest` keeps its own `copy_description`).

**STEP-4 — The store and the Copy model take values**
Files: `GenealogyStore.swift`, `GoStore.swift`, `FakeStore.swift`, `SourcesModel.swift` (`Draft.dateMark`, `hasSameValues(as:)`), `SourceCopyModel.swift`, `SourceCopyDialog.swift` (the date and description ticks go), `macos/ProvenenciaTests/OnboardingModelTests.swift` (stub), `EvidenceGraphStoreTests.swift` (three calls pass `description: "", date: nil, dateMark: nil, isPrivate: false`), `SourceCopyModelTests.swift`. Skill: `add-swift-test`.
Do: the signature in §6 macOS; D-3, D-4, D-5, D-9 (the request counter), D-10, D-11; the model deletes in §6; the §8 test changes. One step, so the tree builds at its end.
Check: T-3 to T-6 pass; the app builds.

**STEP-5 — One Source fields view with Clear date, on both sheets**
Files: `SourceFields.swift`, delete `SourceTitleTypeFields.swift`, `SourceCopyDialog.swift`, `SourceTypeDraft.swift:32` (the comment names `SourceFields`). Skill: `add-ui-component`.
Do: D-6, D-7; doc comments per §6 macOS; `SourceCopyForm` draws `SourceFields` with `sources.copy`; D-9 width, scroll and top id.
Check: the app builds; §10 steps 1–5.

**STEP-6 — Strings**
Files: `macos/App/Platform/L10n.swift` (the keys with ids `sources.copy.date`, `sources.copy.description`, `sources.copy.descriptionHint`), `macos/App/Resources/Localizable.xcstrings` (the same three ids). Skill: `add-localized-string`.
Do: remove the three keys.
Check: `rg 'copySourceDate\b|copySourceDescription|"sources\.copy\.(date|description|descriptionHint)"' macos/App` finds nothing; `python3 scripts/check-localizable-xcstrings.py` passes.

**STEP-7 — Version**
Files: `VERSION`, `core/version.go`, `macos/Provenencia.xcodeproj/project.pbxproj` (every `MARKETING_VERSION`).
Do: the header's bump.
Check: `rg -c "0\.55\.0" VERSION core/version.go macos/Provenencia.xcodeproj/project.pbxproj` counts every place.

**STEP-8 — Docs**
Files: `docs/source-layer-data-model.md` § 4.2 and its date-mark line ("Copy Source carries the mark with the Published date tick" → "Copy Source carries the mark with the date the Copy sheet sends"); `docs/deployment-plan/spike-16/deployment-plan.md` (map row status; in the Batch 9 rule "The date form shows no Reads as", ", the published-date recipe and the Copy sheet's line" → " and the published-date recipe", nothing else); `docs/deployment-plan/spike-16/completed.md` (one paragraph); this plan (Status and Landed note, written once the PR number exists); `design/S16-D16-copy-source-fields.md` → `design/archive/` with its relative links one level deeper, and its row moved to **Archived** in `design/README.md`.
Do: § 4.2: description, date (with its mark) and Private are the sheet's values, filled from the original; drop "the not-public flag" from **Never copied**.
Check: `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-16/design/archive/S16-D16-copy-source-fields.md` passes.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period ("Let Copy Source edit the date, description and Private."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/database/sourcecopy/sourcecopy_test.go` `TestCopy` | "sent values win": original 1880-07-04, described, public; send 1881, "District 13", Private → copy 1881, "District 13", not public; original unchanged. "no date sent is undated": dated original, `Date: nil` → no date, no new `date_values` row. "a supplied mark with no date settles away" → no mark. "an unknown mark with no date is kept" → unknown. "a date with an unknown mark drops it". "range" and "phrase" sent → stored as their own row. "a sent phrase over the cap is refused": nothing written | AC-1.2, AC-1.3, AC-1.4, AC-1.6, AC-2.1, AC-2.2, AC-2.3, AC-2.4, D-1, D-8 |
| T-2 | Go | `api/ffi/handlers/sources_test.go` `TestCopySource` | "copy carries the sent date, description and Private": 1880-03-12 with `date_mark` supplied, `is_private` → response date, `date_mark.supplied`, `!is_public`; "copy with no date is undated and public"; audit `copy_source` | AC-1.2, AC-2.1, D-2 |
| T-3 | Swift | `macos/ProvenenciaTests/SourceCopyModelTests.swift` `prefillsFromTheOriginal` *(new)* | private original dated 4 Jul 1881, mark supplied, before the load → draft description "From the Herald", `date.value` the date, `isPrivate`, `dateMark == .supplied`; `!isDirty` | AC-1.1, D-3, D-4 |
| T-4 | Swift | same · `copySendsTheSheetsValues` *(new)* | change year, description, untick Private, copy → the FakeStore copy has them; clear the date → undated | AC-1.2, AC-1.3, D-10 |
| T-5 | Swift | same · `dirtyComparesValues` *(replaces `isDirtyTracksChanges`)* | `showAdvanced = true` → not dirty; kind range with no year → not dirty; year 1881 → dirty; back to 1881's original → not dirty; untick Credibility → dirty | AC-3.1, AC-3.2, AC-3.3, D-5 |
| T-6 | Swift | same · `copySendsTheHeldMark` *(replaces `fakeCopyCarriesTheDateMark`)*, `unparsedDateBlocksCopy` *(new)* | original marked supplied, Clear date, copy → the FakeStore copy has `dateMark == .supplied` and no date (the model sent the held mark); month 13 → `!canCopy` | AC-1.5, D-8, D-11 |

Remove `dateTickIsOnWhenDatedAndCarried`, `untickedDateIsNotCarried`; drop the `descriptionAvailable`, `dateAvailable`, `dateLine`, `includeDescription` and `includeDate` lines from `allPartsOnWhenLoaded`, `uncheckedPartsAreNotCopied`, `absentPartsAreUnavailableAndNotSent`. T-3 to T-6 build their original with the file's `original(date:)` helper, given `isPublic: Bool = true` and `dateMark: CatalogValueMark? = nil` parameters (the defaults keep every other test as it is); its description "From the Herald" is already there. AC-4.1, CS-5 and the focus after Clear date are §10's.

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `SourcesModelTests` (the Add draft), `EvidenceGraphStoreTests`, `SourceCopyModelTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` (not `docs/deployment-plan/`, whose landed plans keep old names as a record) and `L10n.swift` with no hit left (`SourceTitleTypeFields`, `copySourceDate`, `copySourceDescription`, `CopySourceRequest.copy_date`, `CopySourceRequest.copy_description`); `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status and the Batch 9 rule line (STEP-8); completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated
- [ ] Domain doc updated: docs/source-layer-data-model.md § 4.2 and the date-mark line
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. A project with a Source "1880 census, Ward 4, Altona", Census, dated 1 Jun 1880, described "Enumeration district 12", Private on, two metadata values, a credibility grade, three Artifacts. Open its page, **Copy…**: the fields show the original's values at once; only Metadata and Credibility ticks; the checklist (AC-1.1).
2. Year 1881, Description "District 13", untick Private, Copy: the copy's page shows 1 Jun 1881, Private off, "District 13"; Back to the original: unchanged (AC-1.2, bar 45).
3. Copy again, press Clear date: the form empties, the button hides, focus on Year; Copy: the copy is undated (AC-1.3). Open More options on a range: the body scrolls, the buttons stay in view (CS-5). At a Wide window, the same 560 pt dialog, centered (CS-W1).
4. Open Copy, open More options, Cancel: no confirm; change the description, Cancel: the confirm (AC-3.1, AC-3.2).
5. Add Source: type 1880, Clear date shows; press it: the form empties, focus on Year (AC-4.1). Tab from Description: Year …, then Clear date, then out of the form.
6. Copy from the Sources list row's menu: the same filled sheet.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A list row's `CatalogSource` lacks a value the page's has | Both come from `sourceProto`; §10 step 6 checks the list path |
| The computed focus order breaks the date form's Tab loop | §10 step 5; `PVFieldFocus` neighbours come from the order passed in |
| A stored date does not round-trip through `DateValueDraft(from:)` (a zone, a phrase with parts) | AC-1.6; the Source date dialog already opens stored dates this way |

**Stop and report if:**

- `sourceProto` (`api/ffi/handlers/sources.go`) no longer sends description, date, `is_public` or `date_mark` on list rows.
- `SourceFields`' focus order cannot include a button that appears and disappears without breaking `DateValueEditorForm`'s `.hostNext`.
- The agreed board draws something CS-1 – CS-8 do not say (a tick for the date, a mark control, a different order).
- `SourcesModel.Draft` or `CopySourceRequest` has changed since the planning base (S16-75 or S15-42 landed first).

## 12. Open questions

None. The board is the only block.

## 13. PR

**Title:** S16-74 — Copy Source edits the date, description and Private
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-16/prs/S16-74-copy-source-fields.md`.
