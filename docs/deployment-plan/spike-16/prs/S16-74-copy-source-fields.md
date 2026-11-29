# S16-74 — Copy Source edits the date, description and Private

**Status:** Landed in [#1038](https://github.com/Jake-Robins-Studios/provenencia/pull/1038) (2026-11-29)
**Landed:** As planned, except: the version is 0.56.0 (main was 0.55.0, not 0.54.1) and all four `MARKETING_VERSION` lines moved; `sourcecopy_test.go`'s "damaged" date subtests re-read the original after the damage so `allParts` sends what the damaged row reads as, "date chosen on an undated original" became "an undated original sends no date", "date not chosen" became "no date sent is undated" and the "tick off" mark subtests became "not sent"; `FakeStore.copySource` records `copySourceCalls` before it throws a scripted error, and treats a missing original as the fake's usual boom; the date dialog keeps its "Save will clear" caption in a `VStack` with the editor (the editor draws Clear date, the caption sits under it); `SourceDateForm` passes its Clear action through a small computed property because a closure in a ternary did not compile; `SourceFields` draws Title and Type itself (the folded `SourceTitleTypeFields` rows) with the same display rule. STEP-1's restart path (`restartsAt:whenChanged:` on the scrolling body) is checked by §10 step 6, not by a unit test. D-1's "`ReadDraft` is unchanged" changed in review (user, 2026-11-29): `ReadDraft` no longer reads the original's head (title, type, description, date, mark), only metadata, credibility and Artifacts, since `apply` always overwrote it; the board's one-line Description field became a `PVTextArea` (2 to 6 lines) on both sheets (user, 2026-11-29); the Copy load-error message reads "Your entries are kept…"; the dead `BodyScrollRequest` struct is gone (the scroll request is `bodyHeight > 0`). §10's manual check is the user's, run before merge
**Spike / slice:** Spike 16 · Slice 8a — The Add and Copy Source sheets
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S16-D16](../design/archive/S16-D16-copy-source-fields.md), board agreed 2026-11-29
**Board:** [Claude Design — Source Detail](https://claude.ai/artifact/443NPNYmGErAmxgV1fBsFK), page *Dialogs*, section "S16-D16 · Copy Source" (frames `cs-0` today, `cs-1a` / `cs-1b` on open Regular / Wide, `cs-2` still reading, `cs-3` an original with less, `cs-4` a range, `cs-5` edited then Clear date, `cs-6` a date that does not parse, `cs-7` Add Source with a date, `cs-8` Cancel after edits, `cs-9` range with More open, scrolled), drawn by the board's Source.dc.html page script near "S16-D16"; read it with the Artifact tool's `read` and a `path`. §6 macOS describes each frame in words, so the implementer does not need to open it. Where the board and this plan differ, the plan wins (user, 2026-11-29): the board still draws the dropped Reads as strip, with Clear date on its row (here Clear date sits alone under the form, trailing, as drawn); frame `cs-8`'s discard text is the board's (here the kit's shared discard confirm); the board shows a "Source copied" toast after Copy (here none: not in scope)
**Depends on:** S16-73 (landed [#1019](https://github.com/Jake-Robins-Studios/provenencia/pull/1019)), S16-76 (landed [#1032](https://github.com/Jake-Robins-Studios/provenencia/pull/1032)), S16-83 (landed [#1027](https://github.com/Jake-Robins-Studios/provenencia/pull/1027)), S16-D16 (agreed 2026-11-29)
**Blocks:** S16-75, S15-42 (which now only edits the mark this PR carries)
**Branch:** `s16-74-copy-source-fields`
**Version bump:** minor, 0.54.1 → 0.55.0 — the Copy sheet edits three more parts; `CopySourceRequest` replaces two fields with four and `CreateSourceRequest` gains one, which old clients can leave out ([`docs/versioning.md`](../../../versioning.md)); if `main` has moved, the next minor from it
**Skills to load:** [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md), [`add-date-value`](../../../../.agents/skills/add-date-value/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`, `.cursor/rules/swift-tests.mdc` (no `GoStore` or protobuf tests; FakeStore re-implements no engine rule)
**Context:** map scope entry [S16-74](../deployment-plan.md#s16-74--copy-source-edits-the-date-description-and-private); working rules "(Batch 8) The Add and Copy sheets share one set of Source fields", "(Batch 8) The Copy request carries values, not ticks", "(Batch 8) A copy carries Private", "(Batch 8) Swift carries the marks it reads", "(Batch 9) One date form, every host"; bar 45, bar 47's date half, bar 52's Copy half; [`docs/source-layer-data-model.md` § 4.2](../../../source-layer-data-model.md#42-copy-source); the S16-73 plan's **Landed** note (the field order)
**Runs on:** macOS with Xcode, `protoc`, `protoc-gen-go` and `protoc-gen-swift` (STEP-2 regenerates both languages, and its Swift half must build in the same step). Only STEP-2's Go tests run anywhere with Go
**Planned:** 2026-11-29 against `main` @ `0678ce7`
**Review:** [`S16-74-copy-source-fields.review.md`](S16-74-copy-source-fields.review.md) — Fits with changes / Ready with changes, 2 rounds; every blocker Fixed, every To user item answered (2026-11-29)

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

Two shared pieces move to where they belong on the way (user, 2026-11-29): Add and Copy send one Source fields value through the store, with the date mark on both requests; and the kit's form dialog scrolls its body back to the top after a refusal shown there, instead of each sheet counting requests.

**Why now.** User request (2026-11-26), Batch 8. S16-73 built the shared fields and the one composer, S16-76 gave Swift the date mark, S16-83 condensed the date form. S16-75 hosts the metadata board on this sheet next, and S15-42 edits the mark.

**What stays.** The Copy sheet's title, subtitle, buttons, Callouts and load states; the Metadata and Credibility ticks; the Artifact checklist; credibility, metadata and Artifacts read from the original by the engine; the copy's cover and graphs; Add Source apart from Clear date; every sheet's behaviour after a refusal.

## 2. User stories

**US-1.** As a researcher copying a Source, I see its date, description and Private already filled in, and change any of them, so that the copy starts right without a second visit to its page.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Original "1880 census, Ward 4, Altona", private, dated 1 Jun 1880, described "Enumeration district 12"; open Copy | Before the parts load: Title "Copy of 1880 census, Ward 4, Altona", Type Census, Private ticked, Description "Enumeration district 12", the date form Year 1880 Month 6 Day 1; no Published date or Description tick |
| AC-1.2 | AC-1.1, change Year to 1881, Description to "District 13", untick Private; Copy | The copy's page header shows 1 Jun 1881 and Private off; its Description reads "District 13"; the original still reads 1 Jun 1880, private, "Enumeration district 12" |
| AC-1.3 | AC-1.1, press Clear date; Copy | The form is empty, Clear date hides, focus is on Year; the copy is undated |
| AC-1.4 | An undated, undescribed, public original; open Copy | Description and the date form empty, no Clear date, Private unticked; Copy makes an undated, public copy with no description |
| AC-1.5 | AC-1.1, type Day 32 (Month is a menu) | The form's day error shows under its side; Copy is disabled |
| AC-1.6 | Original dated by a range 1879–1880, or a phrase "Spring 1880" | The form opens on that range or phrase; Copy unchanged makes a copy with the same date |
| AC-1.7 | A copy refused by the engine while the body is scrolled to the Artifacts | The body scrolls to the save Callout at the top |

**US-2.** As a researcher, a copy keeps the original's date mark, and the engine settles it against the date I send.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Original dated 1880 marked supplied; Copy unchanged | The copy's date is 1880, marked supplied |
| AC-2.2 | AC-2.1, Clear date; Copy | The copy is undated with no mark |
| AC-2.3 | Original marked unknown (no date); type 1880; Copy | The copy is dated 1880 with no mark |

**US-3.** As a researcher, a sheet asks before discarding only real changes.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | Open Copy, open More options, change Kind with nothing typed; Cancel | Closes with no confirm |
| AC-3.2 | Open Copy, change the description, or untick Private, or press Clear date on a dated original; Cancel | The kit's discard confirm |
| AC-3.3 | Change Year 1880 → 1881 → 1880, or add a trailing space to the description; Cancel | Closes with no confirm |
| AC-3.4 | The Source date dialog on a dated Source, open More options; Cancel | Closes with no confirm |

**US-4.** As a researcher adding a Source, once I type a date I can clear it in one press.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-4.1 | Add Source, type 1880 in Year | Clear date shows under the form; pressing it empties the form, hides the button, focuses Year |

## 3. Scope

| In | Covered by |
| --- | --- |
| CS-1, CS-2: the shared fields on Copy, filled from the original on open | STEP-3, STEP-4, AC-1.1, AC-1.4, AC-1.6 |
| CS-3, CS-4: only Metadata and Credibility ticks; the checklist stays | STEP-3, AC-1.1 |
| CS-5: 560 pt, scrolling body, scroll to the error | STEP-1, STEP-4, AC-1.7 |
| CS-6: Clear date in the shared date block, both sheets | STEP-4, AC-1.3, AC-4.1 |
| CS-7: a date that does not parse disables Copy | STEP-3, AC-1.5 |
| CS-8: Copy writes the sheet's values; dirty against the opened values | STEP-2, STEP-3, AC-1.2, AC-3.1, AC-3.2, AC-3.3 |
| CS-W1: same dialog at Wide | STEP-4 |
| `CopySourceRequest` carries description, date, `date_mark`, `is_private`; `copy_description` and `copy_date` reserved; `CreateSourceRequest` gains `date_mark` | STEP-2, AC-2.1, AC-2.2, AC-2.3 |
| One Source fields value for `createSource` and `copySource`, read and written once on each side of the wire | STEP-2 |
| The kit's form dialog owns scroll-to-top after a refusal | STEP-1 |
| The Source date dialog's dirty compares the date by value | STEP-3, AC-3.4 |
| `SourceTitleTypeFields` folds into `SourceFields` | STEP-4 |

| Out | Home |
| --- | --- |
| The metadata board on the Copy sheet; the Metadata tick going | S16-75 |
| A control that shows or edits the date mark (Add and Copy keep sending the held mark, nil on Add) | S15-42 |
| Copy Source Type's ticks (`SourceTypeCopyDialog`) | not planned |
| Credibility as editable fields on the Copy sheet | not planned |
| A shared proto message for the Source fields of both requests | not planned |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Copy request | `api/proto/engine.proto` `CopySourceRequest` | `bool copy_description = 6`, `bool copy_date = 10`: ticks; no Private |
| Create request | `api/proto/engine.proto` `CreateSourceRequest` | Fields 1–7; no mark |
| Handlers | `api/ffi/handlers/sources.go` `CreateSource`, `CopySource` | `CreateSource` builds `sources.CreateInput` + `OptionalDateFromProto`; `CopySource` maps the bools into `sourcecopy.CopyInput` |
| Copy write | `core/database/sourcecopy/sourcecopy.go` `CopyInput`, `apply`, package doc | `Title`, `SourceTypeID` beside `Description`, `Date` bools; `Private` never set (S16-73 added `sources.CreateInput.Private` and `CopyInput` missed it); doc says "A copy is public" |
| Date write | `core/database/sources` `SetDate` | Settles the mark (`valuemark.Settle`); `sources_test.go` "a mark is settled against the date" tables it |
| Store API | `macos/App/Platform/GenealogyStore.swift` `createSource(…sourceTypeID:title:description:date:isPrivate:)`, `copySource(…copyDescription:copyMetadata:copyCredibility:copyDate:artifactIDs:)` | Loose parameters; `copySource`'s doc says "each only when chosen, the original's description, date…" |
| GoStore | `macos/App/Platform/GoStore.swift` `createSource`, `copySource` | `req.description_p`, `mapDateValueToProto`; `CatalogValueMark.wire` maps a mark out |
| FakeStore | `macos/App/Platform/FakeStore.swift` `createSource`, `copySource` | Two copies of the new-Source block; `copySource` copies the original's ticked description and date, always public |
| Store stubs and callers | `macos/ProvenenciaTests/OnboardingModelTests.swift` (stub), `EvidenceGraphStoreTests.swift` (`createSource` ×1, `copySource` ×3), `CatalogCountsTests.swift:162` (`createSource`), `SourceCopyModelTests.swift` | Old signatures |
| Add draft | `macos/App/Features/Sources/SourcesModel.swift` `SourcesModel.Draft`, `create()`, `addSheetIsDirty`, `createErrorScrollRequest` | Each derives the sent values itself (trims, `date.value`); `create()` passes them loose; a hand-rolled scroll counter |
| Copy model | `macos/App/Features/Sources/SourceCopyModel.swift` `SourceCopyChoices`, `SourceCopyModel` | `prefill` has an empty description and blank date; `includeDate`, `includeDescription`, `dateLine`, `dateAvailable`, `descriptionAvailable`; `isDirty` is `choices != prefill` (would count More options); docs say "One value … one comparison" and "(the Sources list) later" |
| Copy sheet | `macos/App/Features/Sources/SourceCopyDialog.swift` | Width 520, no scroll; `SourceTitleTypeFields`; four `PVCopyPartTick`s |
| Shared fields | `macos/App/Features/Sources/SourceFields.swift` `SourceFields` | Add Source's only; Private as `SourceTitleTypeFields`' `typeTrailing`; `static let order` `[.description, .date]` |
| Title and Type | `macos/App/Features/Sources/SourceTitleTypeFields.swift` | Generic over `TypeTrailing`, plus an `EmptyView` init kept for Copy |
| Date block | `macos/App/Features/Sources/SourceDateEditor.swift` `SourceDateEditor` | The shared date form for the date dialog and Add Source; no Clear |
| Date dialog | `macos/App/Features/Sources/SourceDateDialog.swift` `SourceDateForm.clearControls`; `SourceDateFormModel.isDirty` | Draws its own Clear date `PVButton` (ghost, sm, trash) and caption; `isDirty` is `clears \|\| storedDraft != prefill`, so More options counts |
| Form dialog | `macos/App/DesignSystem/Components/FormDialog/PVFormDialog.swift` `PVFormDialogContent`, both `pvFormDialog` | `scrollTarget` + `scrollRequest` from the caller |
| Scroll counters | `ArtifactSheetModel` (`scrollTarget`, `scrollRequest`, `scrollToTop()`), `SourceGraphFormModel` (same), `CitationMetadataSheetModel` (same; no `opensAt`, its `Section` has only `.top`), `SourcesModel.createErrorScrollRequest` + `SourcesListView` `SourcesAddDialog.topID`; anchors `.id(…Section.top)` in `ArtifactSheet.swift:90`, `SourceGraphFormDialog.swift:83`, `CitationMetadataSheet.swift:59`; the `#Preview` in `PVFormDialog.swift` passes `scrollTarget: 3`; `macos/App/DesignSystem/README.md` FormDialog row documents `scrollTarget` | Four copies of one mechanism. The Artifact and graph `Section.top` is also the `opensAt` default and stays |
| Scroll restart | `macos/App/DesignSystem/Components/ScrollRowIntoView/PVScrollRowIntoView.swift` `pvScrollsRowIntoView(_:…restartsAt:whenChanged:whenRequested:)` | The kit's "error shown, back to the top" path (`restartTop`, `restartKey`); the form dialog does not use it yet |
| Strings | `macos/App/Platform/L10n.swift` `L10n.Sources.copySourceDate`, `.copySourceDescription`, `.copySourceDescriptionHint` | Tick copy that goes |
| Comment | `macos/App/Features/SourceTypes/SourceTypeDraft.swift:32` | Names `SourceTitleTypeFields` |
| Tests | `core/database/sourcecopy/sourcecopy_test.go` `TestCopy`; `api/ffi/handlers/sources_test.go` `TestCopySource` (and helper `notPublicDatedCopyRequest`), `TestCreateSourceAndWorkspace` (its `create` helper); `macos/ProvenenciaTests/SourceCopyModelTests.swift` (`copyFailureKeepsChoices` compares `model.choices == before` at 196); `SourcePageModelTests.swift` (`scrollTarget`/`scrollRequest` at 2347–2358, `dateFormSetsChangesAndClears`); `SourceGraphFormModelTests.swift` (380, 547–553); `CitationComposerModelTests.swift` (1100–1104); in `sourcecopy_test.go`, `allParts`, `in.Date = true` at 680, 743, 792, 813, 828, 857, and `CopyInput{…Title…SourceTypeID…}` at 564 and 1008 | Assert the ticks and the counters |

**Precedent.** S16-73 ([#1019](https://github.com/Jake-Robins-Studios/provenencia/pull/1019)) added the date and `is_private` to `CreateSourceRequest`: copy its handler read and GoStore mapping. S16-76 ([#1032](https://github.com/Jake-Robins-Studios/provenencia/pull/1032)) mapped marks with `CatalogValueMark(wire:)` / `.wire` and `parseValueMark`. `CatalogObservationDraft` (`Platform/`) is the precedent for one write-input value instead of loose store parameters.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `sourcecopy.CopyInput` carries the head as the `Draft` does: `Source sources.CreateInput`, `Date *datevalue.Value`, `DateMark valuemark.Mark`, beside `SourceID`, `Metadata`, `Credibility`, `ArtifactIDs`. `apply` sets `d.Source`, `d.Date`, `d.DateMark` from it; `ReadDraft` is unchanged | Working rule "The Copy request carries values, not ticks"; the next `CreateInput` field reaches Copy with no `apply` edit | Field-by-field values — how `Private` was missed |
| D-2 | Proto: `CopySourceRequest` `reserved 6, 10; reserved "copy_description", "copy_date";` then `string description = 11; DateValueInput date = 12; ValueMark date_mark = 13; bool is_private = 14;`. `CreateSourceRequest` gains `ValueMark date_mark = 8;`. Both requests then have the same six getters, read once: `sourceHeadFromProto(r sourceHeadRequest) (sources.CreateInput, *datevalue.Value, valuemark.Mark, error)` *(new)* in `api/ffi/handlers/sources.go`, over `type sourceHeadRequest interface { GetSourceTypeId() string; GetTitle() string; GetDescription() string; GetIsPrivate() bool; GetDate() *engine.DateValueInput; GetDateMark() *engine.ValueMark }` *(new)*; it parses the type id (`parseID`), reads the date with `valuecodec.OptionalDateFromProto` and the mark with `parseValueMark`. In Swift, `GoStore` writes a `CatalogSourceFieldsInput` into either request through one file-private protocol `SourceHeadRequest` *(new)* (the six settable properties), conformed by an extension on each generated request, and one `static func write(_ fields:, into:)` | Working rule; one Source fields value both requests can carry (user, 2026-11-29) | A shared proto message — reserves `CreateSourceRequest`'s fields for no reader |
| D-3 | The Copy sheet fills from `original` (the `CatalogSource` its opener passes) in `SourceCopyModel.init`; `prefill` stays a `let`. The workspace read still gates Copy, the ticks and the checklist (user, 2026-11-29; the Batch 8 rule was rewritten with this plan) | `original` comes from the same `sourceProto` as the workspace's Source, with description, date, `isPublic` and `dateMark`; no one-shot flag, fields usable while the parts load (CS-2) | Filling at the first ready load — a flag, a race with early typing, blank fields while loading |
| D-4 | One value for what a Source draft sends: `CatalogSourceFieldsInput` *(new)*. `createSource(projectDir:userID:fields:)` and `copySource(projectDir:userID:sourceID:fields:copyMetadata:copyCredibility:artifactIDs:)` take it; `SourcesModel.Draft.sent` builds it (title and description trimmed, `date.value`, `dateMark`, `isPrivate`); `create()` and `copy()` send `draft.sent` (user, 2026-11-29) | One definition of the sent values; S15-42 sets one field | Loose parameters — parallel lists on two calls and four conformers |
| D-5 | `SourcesModel.Draft` gains `dateMark: CatalogValueMark? = nil`. Copy fills it from `original.dateMark`; Swift never edits it; Add leaves it nil | Working rule "Swift carries the marks it reads" | A mark on `SourceCopyModel` — S15-42 would move it |
| D-6 | Dirty compares what is sent. Copy: `SourceCopyChoices.hasSameChoices(as:)` *(new)* is `draft.sent == other.draft.sent` and equal `includeMetadata`, `includeCredibility`, `excludedArtifactIDs`; `isDirty` is `!choices.hasSameChoices(as: prefill)`; `SourceCopyChoices` drops `Equatable` (`copyFailureKeepsChoices` asserts `hasSameChoices(as: before)`). Add: `addSheetIsDirty` is `draft.sent != Draft(sourceTypeID: types.count == 1 ? draft.sourceTypeID : "", title: "").sent`. Date dialog: `SourceDateFormModel.isDirty` is `clears \|\| storedDraft.value != prefill.value` | S16-73 D-9: a date edit is a change of `value`; `value` is nil whenever `isBlank` (kind, qualifier, zone alone); one rule for every Source draft | Synthesized `==` — opening More options asks to discard |
| D-7 | Clear date lives in `SourceDateEditor`: it takes `onClear: (@MainActor () -> Void)? = nil` and `clearFocus: PVFieldFocus? = nil`, and draws `PVButton(L10n.Sources.sourceDateClear, variant: .ghost, size: .sm, icon: .trash, focus: clearFocus)` under the form while `onClear` is non-nil, identifier `<prefix>.clear`. The host decides when and what. `SourceFields` passes an action while `!draft.date.isBlank` that sets `draft.date = .empty()` and `focus = .date`, with `clearFocus` from its order. `SourceDateForm` passes `model.clear` while `model.initial != nil` and no `clearFocus` (its Tab order is unchanged), and keeps its "Save will clear" caption under the editor | CS-6 (user, 2026-11-29); rule "One date form, every host"; S15-42's controls join the same block | A button in `SourceFields` — a second drawing of the dialog's control |
| D-8 | `SourceFields`' focus `Field` gains `.clearDate`; `static let order` becomes an instance `var order`: `[.description, .date]` plus `.clearDate` while the date is not blank; both existing `PVFieldFocus(…, in:)` calls take it. Tab out of the form's last field reaches Clear date; Shift-Tab from it returns to the form through the `.date` handle (Year) | S16-83 rule "A kit button takes the field focus handle" | — |
| D-9 | Clearing does not touch `dateMark`; the engine settles it (supplied drops, unknown stays) | Swift never decides a mark; AC-2.2 | Dropping the mark in Swift |
| D-10 | The kit owns scroll-to-top: `PVFormDialogScroll` *(new)* replaces the `scrollTarget` and `scrollRequest` parameters of `PVFormDialogContent` and both `pvFormDialog` with one `scroll: PVFormDialogScroll? = nil`. Its `opensAt` is fixed at init; `toTop()` only bumps `request`. The scrolling body wraps `form()` in `VStack(alignment: .leading, spacing: 0) { Color.clear.frame(height: 0).id(PVFormDialogScroll.topAnchor); form() }` inside the `PVFittedScrollView` (before `.frame(maxWidth:)`), and calls `pvScrollsRowIntoView(scroll?.opensAt, anchor: .top, animated: false, restartsAt: PVFormDialogScroll.topAnchor, whenChanged: scroll.map { AnyHashable($0.request) }, whenRequested: AnyHashable(BodyScrollRequest(measured: bodyHeight > 0, caller: nil)))`: the kit's own restart path for "an error shown". A model holds `private(set) var scroll` and calls `scroll.toTop()` where it called `scrollToTop()` or bumped `createErrorScrollRequest`; each model decides which refusals scroll, as today (user, 2026-11-29: in this PR) | Four copies of one counter become one value type; the Copy sheet gets it with no fifth | Scrolling on every `false` from `onConfirm` — a board-row refusal (`showRefusal`) must not scroll away from its row |
| D-11 | The Copy sheet takes `SourceFields.dialogWidth`, `scrollsBody: true`, `scroll: model?.scroll`. `SourceCopyModel` declares `private(set) var scroll = PVFormDialogScroll()` and `copy()` calls `scroll.toTop()` in its `catch` only: a title or type error shows under its field, not at the top | CS-5; AC-1.7 | — |
| D-12 | `FakeStore` builds a new Source in one private helper `makeSource(fields:)` *(new)*, returning the unsaved `CatalogSource` with a new id, used by `createSource` and `copySource` (which keys metadata, credibility and Artifacts by `copy.id`, then inserts): `description`, `date` as sent, `dateSortKey = date == nil ? nil : nextSourceDateSortKey`, `dateMark` as sent, `isPublic = !isPrivate`. It settles nothing. `copySource` also appends the sent fields to `copySourceCalls: [CatalogSourceFieldsInput]` *(new)*, as `setMetadataCalls` does; the Swift tests assert on what was sent | `.cursor/rules/swift-tests.mdc`; one block | Settling in the fake — a copy of `valuemark.Settle` |
| D-13 | `SourceTitleTypeFields` folds into `SourceFields`: its Title and Type rows, display rule (`showErrors`) and doc move in; the file, the `TypeTrailing` generic and the `EmptyView` init go | Scope entry; Copy was its last other caller | Keeping the sibling — one caller |

**Rules this plan bends.** The Batch 8 rule "The Add and Copy sheets share one set of Source fields" said the Copy sheet fills "once the original's workspace has loaded"; D-3 fills at open. The user agreed (2026-11-29), and the rule was rewritten with this plan ("fills it from the Source that opened it, when it opens").

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `CopySourceRequest.description`, `.date`, `.date_mark`, `.is_private`; `CreateSourceRequest.date_mark` *(new)* | proto fields | `CreateSourceRequest.date`, `SetSourceDateRequest.mark` | Same types, same reads |
| `CatalogSourceFieldsInput` *(new)*, `GenealogyStore.swift` | type | `CatalogObservationDraft` | Its shape, for the Source head |
| `SourcesModel.Draft.dateMark`, `.sent` *(new)* | field, property | `create()`'s inline derivation | `create()` now uses `sent` |
| `SourceCopyChoices.hasSameChoices(as:)` *(new)* | func | synthesized `==` | Compares what is sent |
| `PVFormDialogScroll` *(new)*, `PVFormDialog.swift` | kit type | the four counters in §4 | Replaces them |
| `SourceDateEditor` `onClear`, `clearFocus` *(new)* | parameters | `SourceDateForm.clearControls` | Moves its button into the shared block |
| `FakeStore.makeSource(fields:)`, `copySourceCalls` *(new)* | helper, record | `FakeStore.createSource`'s body; `setMetadataCalls` | Shared by both writes; the recording pattern |
| `sourceHeadRequest`, `sourceHeadFromProto` *(new)* | Go interface, func | `CreateSource`'s inline read | Read once for both requests |
| `SourceHeadRequest`, `GoStore.write(_:into:)` *(new)* | Swift protocol, func | `GoStore.createSource`'s inline writes | Written once for both requests |

```swift
struct CatalogSourceFieldsInput: Sendable, Equatable {
    var sourceTypeID: String
    var title: String              // trimmed
    var description: String        // trimmed
    var date: CatalogDateValueInput?
    var dateMark: CatalogValueMark?
    var isPrivate: Bool
}

/// Where a form dialog's scrolling body goes: the section it opens at, and its top after a refusal shown there.
struct PVFormDialogScroll: Equatable {
    static let topAnchor = "pv.formDialog.top"  // the kit's own anchor id
    let opensAt: AnyHashable?                    // nil: opens at the top
    private(set) var request = 0                 // each change scrolls to topAnchor
    init(opensAt section: AnyHashable? = nil)
    mutating func toTop()                        // request += 1
}
```

**Builds on.** `sourcecopy.CreateFromDraft` (the one composer), `valuecodec.OptionalDateFromProto`, `parseValueMark`, `CatalogValueMark.wire`, `DateValueDraft(from:)`, `PVButton(focus:)`, `PVFormDialog`'s scrolling body and `pvScrollsRowIntoView`.
**Deletes.** `SourceTitleTypeFields.swift`; `SourceCopyChoices.includeDate`, `.includeDescription` and its `Equatable`; `SourceCopyModel.dateLine`, `.dateAvailable`, `.descriptionAvailable`; two `PVCopyPartTick`s; `SourceDateForm.clearControls`' button (the caption stays); `L10n.Sources.copySourceDate`, `.copySourceDescription`, `.copySourceDescriptionHint`; `scrollTarget`/`scrollRequest` parameters of the form dialog; `scrollTarget`, `scrollRequest` and `scrollToTop()` in `ArtifactSheetModel`, `SourceGraphFormModel`, `CitationMetadataSheetModel` (each holds `scroll`); `CitationMetadataSheetModel.Section` (nothing reads it after the anchor goes); `SourcesModel.createErrorScrollRequest`; `SourcesAddDialog.topID`; the three `.id(…Section.top)` anchors; `copy_description`, `copy_date` (reserved); `CopyInput.Title`, `.SourceTypeID`, `.Description`, `.Date`; the store's loose Source parameters.
**Next adds.** S16-75 replaces the Metadata tick with the board and reserves `copy_metadata`. S15-42 edits `Draft.dateMark` in the date block beside Clear date; both requests already carry it. Any form dialog scrolls to a top refusal with `scroll.toTop()`.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| An original deleted while the sheet is open, Copy pressed | `sourcecopy.Copy` → `sources.ErrNotFound` | The save Callout, scrolled to |
| A sent date the engine refuses (a phrase over the cap) | `sources.SetDate` → `datevalue.ErrInvalid` | Nothing written; the save Callout |
| A mark on Add's create request | `CreateSource` → `sources.SetDate` settles | Add sends nil, so nothing changes until S15-42 |

### Scale

At Batch 8's Scale (60 metadata values, 200 Artifacts): unchanged. Each copy is one write with four more scalar fields; the sheet does no new read. The Copy body scrolls, so 200 Artifacts no longer push the buttons off screen.

### Edges

- **Assumptions.** `apply` assumes the head comes from the request; it now does for the whole `CreateInput`, the date and the mark. `ReadDraft` still reads the original's head; `apply` overwrites it, so nothing of the original's head reaches the copy unless sent (T-1).
- **Neighbors.** An empty description sent on a described original → no description; no date sent on a dated original → undated, no new `date_values` row; a sent mark reaches `SetDate` (T-1). A trailing space typed → not dirty, since `sent` trims (T-5).
- **Removed inputs.** None — nothing is decided or excluded meanwhile.
- **Real data.** None — no table-driven rule.
- **Untrusted size.** A sent phrase is capped by `datevalue` validation in `SetDate` (T-1).

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/database/sourcecopy` | `CopyInput` per D-1; `apply`; package doc: a copy takes the sheet's head (title, type, description, Private, date with its mark), and the chosen metadata, credibility and Artifacts; drop "A copy is public" |

### FFI

`api/proto/engine.proto` per D-2, with the comments "absent date: undated; the store settles date_mark (valuemark.Settle)". Handlers: `CreateSource` and `CopySource` both call `sourceHeadFromProto(&req)`; `CreateSource` puts the result in its `sourcecopy.Draft`, `CopySource` in `CopyInput.Source`, `.Date`, `.DateMark`. Regenerate with `./scripts/generate-proto.sh`.

### macOS

GoStore: `write(_:into:)` sets `sourceTypeID`, `title`, `description_p` (SwiftProtobuf renames `description`), `date` (`if let date = fields.date { req.date = Self.mapDateValueToProto(date) }`), `dateMark` (`if let mark = fields.dateMark { req.dateMark = mark.wire }`) and `isPrivate`; `createSource` and `copySource` call it.

Copy prefill (D-3): `SourcesModel.Draft(sourceTypeID: original.sourceTypeID, title: L10n.Sources.copySourceTitlePrefill(original.title), description: original.description, date: original.date.map(DateValueDraft.init(from:)) ?? .empty(), isPrivate: !original.isPublic, dateMark: original.dateMark)`.

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Copy sheet | `pvFormDialog(item:)` | `SourceCopyDialog.swift` | D-11; `SourceCopyForm` keeps `PVDivider()` between the fields and the ticks |
| Source fields | `SourceFields` | `SourceFields.swift` | `sources.copy` prefix on Copy; Title, Type \| Private, Description, Published date |
| Date block with Clear date | `SourceDateEditor` + `PVButton` | `SourceDateEditor.swift` | D-7; the editor's body becomes `VStack(alignment: .leading, spacing: PVSpacing.space3) { DateValueEditorForm(…); HStack { Spacer(minLength: 0); clear button } }` (Clear date trailing, as the board draws it), inside the host's `PVField` content as the form is today; `SourceFields` passes `accessibilityIdentifierPrefix: "<prefix>.date"`, so Clear is `sources.copy.date.clear` / `sources.add.date.clear`; the dialog's stays `sources.page.sourceDate.clear` |
| Ticks | `PVCopyPartTick` ×2 | `SourceCopyDialog.swift` | Metadata, Credibility, in `PVFormLoadArea` under "Copy from the original" |
| Artifacts | `PVArtifactChecklist` | unchanged | |
| Scroll | `PVFormDialogScroll` | `PVFormDialog.swift` | D-10; Artifact, graph, Citation metadata, Add and Copy sheets |

Docs that change: `macos/App/DesignSystem/README.md` FormDialog row (`scroll: PVFormDialogScroll` opens at its section and returns to the top when a model calls `toTop()` after a refusal shown there), `SourceFields` (the Source fields of the Add and Copy sheets), `SourceFields.dialogWidth` (both sheets), `SourceDateEditor` (draws Clear date when the host passes one), `SourceCopyChoices` and `SourceCopyModel` (no "one comparison", no "later"), `GenealogyStore.copySource` (the sheet's head, and the chosen metadata, credibility and Artifacts). States: loading — the fields filled, the ticks' place loading, Copy disabled; read failure — the fields kept, the Callout with Read again; save failure — the Callout at the top, scrolled to.

**Frames** (board S16-D16; the original is "1880 census, Ward 4, Altona", Census, private, 1 Jun 1880, "Enumeration district 12", two metadata values, a credibility grade, three Artifacts):

| Frame | What it shows |
| --- | --- |
| `cs-0` | Today's sheet, the starting point only |
| `cs-1a` / `cs-1b` | 560 pt over the Source page. The save Callout's place, then the shared fields as Add Source draws them: Title "Copy of 1880 census, Ward 4, Altona" focused; Type Census with Private ticked beside it and its info icon; Description "Enumeration district 12"; Published date, the condensed form holding 1 Jun 1880 (Single, As stated), Clear date (ghost, small, trash) trailing under it. A `PVDivider`, then the micro-caps "Copy from the original", the Metadata and Credibility ticks with today's hints, then "Artifacts" with its count, the All Artifacts checkbox and three ticked rows with thumbnails. Buttons Cancel and Copy. Wide: the same dialog, centered |
| `cs-2` | As `cs-1a` with the fields filled and editable; the ticks' place shows the loading lines and "Reading the original's parts and Artifacts"; no checklist; Copy disabled |
| `cs-3` | No date, no description, no credibility, public: Description and the date form empty, no Clear date, Private unticked; Credibility disabled with "None on this Source" |
| `cs-4` | The form on Bounded with 1879 and 1880 filled, Clear date under it |
| `cs-5` | After editing (year 1881, description changed, Private unticked) and pressing Clear date: the form empty, Clear date gone, focus ring on Year |
| `cs-6` | Day 32 typed: the form's own error under its side; Copy disabled; no other line |
| `cs-7` | Add Source with 1880 typed: Clear date trailing under the form, as on Copy |
| `cs-8` | Cancel after `cs-5`'s edits: the kit's discard confirm |
| `cs-9` | A range with Calendar and Phrase open, the checklist below: the body scrolls; title and buttons stay in view |

### Strings

Removed: `L10n.Sources.copySourceDate` ("Published date" tick), `.copySourceDescription`, `.copySourceDescriptionHint`. Reused: `L10n.Sources.sourceDateClear`. No new key. `copySourcePartsHeading` "Copy from the original" now heads two ticks; it stays.

## 7. Steps

**STEP-1 — The kit scrolls a form dialog to its top**
Files: `PVFormDialog.swift` (the type, the three signatures, `formBody`, the `#Preview`'s `scrollTarget: 3` → `scroll: PVFormDialogScroll(opensAt: 3)`); `macos/App/DesignSystem/README.md` (FormDialog row); `ArtifactSheetModel.swift`, `ArtifactSheet.swift`; `SourceGraphFormModel.swift`, `SourceGraphFormDialog.swift`; `CitationMetadataSheetModel.swift`, `CitationMetadataSheet.swift`; `SourcesModel.swift`, `SourcesListView.swift`; `SourcePageModelTests.swift`, `SourceGraphFormModelTests.swift`, `CitationComposerModelTests.swift`. Skill: `add-ui-component`.
Do: D-10. The Artifact and graph models: `scroll = PVFormDialogScroll(opensAt: opensAt == .top ? nil : AnyHashable(opensAt))`; the Citation metadata model and `SourcesModel`: `PVFormDialogScroll()`; `SourcesModel.openAdd()` resets it. `scroll.toTop()` where each called `scrollToTop()` or bumped `createErrorScrollRequest`. Delete the three `.id(…top)` anchors, `SourcesAddDialog.topID` and `CitationMetadataSheetModel.Section`. Tests: `scroll.opensAt == AnyHashable(ArtifactSheetModel.Section.copyDetails)` (and the graph's) where they read `scrollTarget`; `scroll.request != opened` where they read `scrollRequest`; drop the `scrollTarget == .top` lines.
Check: the app builds; `SourcePageModelTests`, `SourceGraphFormModelTests` and `CitationComposerModelTests` pass; `rg "scrollToTop|createErrorScrollRequest|scrollRequest:|scrollTarget" macos/App` finds nothing.

**STEP-2 — The engine and the store take one Source head**
Files: `core/database/sourcecopy/sourcecopy.go`, `sourcecopy_test.go`; `api/proto/engine.proto`, the generated Go and Swift files the script writes (`macos/App/Platform/Generated/engine.pb.swift` among them); `api/ffi/handlers/sources.go`, `sources_test.go`; `GenealogyStore.swift`, `GoStore.swift`, `FakeStore.swift`; `SourcesModel.swift` (`Draft.dateMark`, `.sent`, `create()`, `addSheetIsDirty`); `SourceCopyModel.swift` (`copy()` sends `choices.draft.sent`, and D-3's prefill); `OnboardingModelTests.swift` (stub), `EvidenceGraphStoreTests.swift`, `CatalogCountsTests.swift`, `SourceCopyModelTests.swift` (its two direct `copySource` calls). Skills: `add-date-value`, `add-ffi-handler`.
Do: D-1, D-2, D-3's prefill, D-4, D-5, D-12, the Add half of D-6; the store doc; `./scripts/generate-proto.sh`. In `sourcecopy_test.go`: `allParts` returns `CopyInput{SourceID: orig.ID, Source: sources.CreateInput{SourceTypeID: orig.SourceTypeID, Title: "Copy of Obituary of Ann Smith", Description: orig.Description, Private: !orig.IsPublic}, Date: <orig.Date copied with its ID nil, as ReadDraft does>, DateMark: orig.DateMark, Metadata: true, Credibility: true, ArtifactIDs: …}`; every `in.Date = true` goes (`allParts` already sends the date); a case that wants an undated or undescribed copy sets `in.Date = nil` or `in.Source.Description = ""`; the `CopyInput{…}` at 564 and 1008 move `Title` and `SourceTypeID` into `Source`; T-1. In `sources_test.go`: "copies a source with its Artifact" drops `CopyDescription: true`; `notPublicDatedCopyRequest(t, date *engine.DateValueInput, private bool)` sends `Date: date`, `IsPrivate: private`, `CopyMetadata: true, CopyCredibility: true` and no description; T-2. The date and description ticks stay in the view until STEP-3; they no longer change what is sent. STEP-2 and STEP-3 land as one commit: `SourceCopyModelTests` is green at STEP-3's end.
Check: `CGO_ENABLED=1 go test -tags fts5 ./...` passes; `rg "GetCopyDescription|GetCopyDate|CopyDate:|CopyDescription:" api/ffi/handlers/sources.go api/ffi/handlers/sources_test.go core/database/sourcecopy` finds nothing (`CopySourceTypeRequest` keeps its own `copy_description`); the app and tests build; `SourcesModelTests` passes.

**STEP-3 — The Copy model holds the original's values**
Files: `SourceCopyModel.swift`, `SourceCopyDialog.swift` (the date and description ticks go), `SourceDateFormModel.swift`, `SourceCopyModelTests.swift`, `SourcePageModelTests.swift`. Skill: `add-swift-test`.
Do: the Copy and date-dialog halves of D-6, D-11's `scroll`; the model deletes in §6; the docs in §6 macOS; §8's test changes.
Check: T-3 to T-7 pass; `SourceCopyModelTests` passes.

**STEP-4 — One Source fields view, Clear date in the date block, on both sheets**
Files: `SourceDateEditor.swift`, `SourceDateDialog.swift`, `SourceFields.swift`, delete `SourceTitleTypeFields.swift`, `SourceCopyDialog.swift`, `SourceTypeDraft.swift:32` (the comment names `SourceFields`). Skill: `add-ui-component`.
Do: D-7, D-8, D-13; D-11's width, scroll and `SourceFields` with `sources.copy`.
Check: the app builds; §10 steps 1–6.

**STEP-5 — Strings**
Files: `macos/App/Platform/L10n.swift` (the keys with ids `sources.copy.date`, `sources.copy.description`, `sources.copy.descriptionHint`), `macos/App/Resources/Localizable.xcstrings` (the same three ids). Skill: `add-localized-string`.
Do: remove the three keys.
Check: `rg 'copySourceDate\b|copySourceDescription|"sources\.copy\.(date|description|descriptionHint)"' macos/App` finds nothing; `python3 scripts/check-localizable-xcstrings.py` passes.

**STEP-6 — Version and docs**
Files: `VERSION`, `core/version.go`, `macos/Provenencia.xcodeproj/project.pbxproj` (every `MARKETING_VERSION`); `docs/source-layer-data-model.md` § 4.2 and its date-mark line ("Copy Source carries the mark with the Published date tick" → "Add and Copy Source send the mark with the date"); `docs/deployment-plan/spike-16/deployment-plan.md` (map row status; in the Batch 9 rule "The date form shows no Reads as", ", the published-date recipe and the Copy sheet's line" → " and the published-date recipe", nothing else); `docs/deployment-plan/spike-16/completed.md` (one paragraph); this plan (Status and Landed note, once the PR number exists); `design/S16-D16-copy-source-fields.md` → `design/archive/` with its relative links one level deeper, and its row moved to **Archived** in `design/README.md`.
Do: the header's bump. § 4.2: title, type, description, date (with its mark) and Private are the sheet's values, filled from the original; drop "the not-public flag" from **Never copied**.
Check: `rg -c "0\.55\.0" VERSION core/version.go macos/Provenencia.xcodeproj/project.pbxproj` counts every place; `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-16/design/archive/S16-D16-copy-source-fields.md` passes.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period ("Let Copy Source edit the date, description and Private."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/database/sourcecopy/sourcecopy_test.go` `TestCopy` | `allParts` sends the original's head. "sent head wins": original 1880-07-04, described, public; send 1881, "District 13", `Private` → copy 1881, "District 13", not public; original unchanged. "no date sent is undated": dated original, `Date: nil` → no date, no new `date_values` row. "the sent mark reaches the date": 1880 with `Supplied` → copy supplied (the settle table stays in `sources_test.go`). "range" and "phrase" sent → each its own row. "a sent phrase over the cap is refused": nothing written | AC-1.2, AC-1.3, AC-1.4, AC-1.6, AC-2.1, D-1, D-9 |
| T-2 | Go | `api/ffi/handlers/sources_test.go` `TestCopySource`, `TestCreateSourceAndWorkspace` | Copy: "copy carries the sent date, description and Private": 1880-03-12 with `date_mark` supplied, `is_private` → response date, `date_mark.supplied`, `!is_public`; "copy with no date is undated and public"; audit `copy_source`. Create: a subtest "a sent date mark is stored": the `create` helper gains a `mark *engine.ValueMark` argument; 1880 with supplied → response `date_mark.supplied` | AC-1.2, AC-2.1, AC-2.2, AC-2.3, D-2 |
| T-3 | Swift | `macos/ProvenenciaTests/SourceCopyModelTests.swift` `prefillsFromTheOriginal` *(new)* | private original dated 4 Jul 1881, mark supplied, before the load → draft description "From the Herald", `date.value` the date, `isPrivate`, `dateMark == .supplied`; `!isDirty` | AC-1.1, D-3, D-5 |
| T-4 | Swift | same · `copySendsTheSheetsValues` *(new)* | change year, description, untick Private, copy → `store.copySourceCalls.last` has them; clear the date → sent `date == nil` | AC-1.2, AC-1.3, D-4 |
| T-5 | Swift | same · `dirtyComparesWhatIsSent` *(replaces `isDirtyTracksChanges`)* | `showAdvanced = true` → not dirty; kind range with no year → not dirty; description + " " → not dirty; year 1882 → dirty; back to 1881 → not dirty; untick Credibility → dirty | AC-3.1, AC-3.2, AC-3.3, D-6 |
| T-6 | Swift | same · `copySendsTheHeldMark` *(replaces `fakeCopyCarriesTheDateMark`)*, `unparsedDateBlocksCopy` *(new)* | original marked supplied, Clear date, copy → `store.copySourceCalls.last` has `dateMark == .supplied` and `date == nil` (the engine settles it, T-1/T-2); `startDay = 32` → `!canCopy` | AC-1.5, D-9, D-12 |
| T-7 | Swift | same · `refusedCopyScrollsToTop` *(new)*; `SourcePageModelTests.swift` `dateFormMoreOptionsIsNotDirty` *(new)* | `copySourceError` set, copy → `scroll.request` changed; a title cleared, copy → `scroll.request` unchanged; the date dialog on a dated Source, `showAdvanced = true` → `!isDirty` | AC-1.7, AC-3.4, D-6, D-10 |

Remove `dateTickIsOnWhenDatedAndCarried`, `untickedDateIsNotCarried`; drop the `descriptionAvailable`, `dateAvailable`, `dateLine`, `includeDescription` and `includeDate` lines from `allPartsOnWhenLoaded`, `uncheckedPartsAreNotCopied`, `absentPartsAreUnavailableAndNotSent`; `copyFailureKeepsChoices` asserts `model.choices.hasSameChoices(as: before)`. T-3 to T-7 build their original with the file's `original(date:)` helper, given `isPublic: Bool = true` and `dateMark: CatalogValueMark? = nil` parameters (the defaults keep every other test as it is); its description "From the Herald" is already there. AC-4.1, CS-5 and the focus after Clear date are §10's.

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `SourcesModelTests`, `SourcePageModelTests`, `SourceGraphFormModelTests`, `EvidenceGraphStoreTests`, `CatalogCountsTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` (not `docs/deployment-plan/`, whose landed plans keep old names as a record) and `L10n.swift` with no hit left (`SourceTitleTypeFields`, `copySourceDate`, `copySourceDescription`, `CopySourceRequest.copy_date`, `CopySourceRequest.copy_description`, `createErrorScrollRequest`, `scrollRequest:`, `scrollTarget`), plus `macos/App/DesignSystem/README.md`; `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status and the Batch 9 rule line (STEP-6); completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated
- [ ] Domain doc updated: docs/source-layer-data-model.md § 4.2 and the date-mark line
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. A project with a Source "1880 census, Ward 4, Altona", Census, dated 1 Jun 1880, described "Enumeration district 12", Private on, two metadata values, a credibility grade, three Artifacts. Open its page, **Copy…**: the fields show the original's values at once; only Metadata and Credibility ticks; the checklist (AC-1.1).
2. Year 1881, Description "District 13", untick Private, Copy: the copy's page shows 1 Jun 1881, Private off, "District 13"; Back to the original: unchanged (AC-1.2, bar 45).
3. Copy again, press Clear date: the form empties, the button hides, focus on Year; Copy: the copy is undated (AC-1.3). Open More options on a range: the body scrolls, the buttons stay in view (CS-5). At a Wide window, the same 560 pt dialog, centered (CS-W1).
4. Open Copy, open More options, Cancel: no confirm; change the description, Cancel: the confirm (AC-3.1, AC-3.2). On the original's page, open the date dialog, open More options, Cancel: no confirm (AC-3.4); its Clear date still clears and shows "Save will clear".
5. Add Source: type 1880, Clear date shows; press it: the form empties, focus on Year (AC-4.1). Tab from Description: Year …, then Clear date, then out of the form.
6. Copy from the Sources list row's menu: the same filled sheet. An Artifact sheet whose label is emptied, Save: the body scrolls to the error at the top, as before.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A list row's `CatalogSource` lacks a value the page's has | Both come from `sourceProto`; §10 step 6 checks the list path |
| The computed focus order breaks the date form's Tab loop | §10 step 5; `PVFieldFocus` neighbours come from the order passed in |
| A stored date does not round-trip through `DateValueDraft(from:)` (a zone, a phrase with parts) | AC-1.6; the Source date dialog already opens stored dates this way |
| A sheet's scroll on open moves | `PVFormDialogScroll(opensAt:)` keeps the first-measured-height scroll; §10 step 6 |

**Stop and report if:**

- `sourceProto` (`api/ffi/handlers/sources.go`) no longer sends description, date, `is_public` or `date_mark` on list rows.
- `SourceFields`' focus order cannot include a button that appears and disappears without breaking `DateValueEditorForm`'s `.hostNext`.
- A sheet in STEP-1 scrolls to its top for a refusal it did not scroll for before, or `pvScrollsRowIntoView`'s `restartsAt:whenChanged:` does not scroll a `PVFittedScrollView` body to the anchor.
- `SourcesModel.Draft`, `CopySourceRequest` or `CreateSourceRequest` has changed since the planning base (S16-75 or S15-42 landed first).

## 12. Open questions

None.

## 13. PR

**Title:** S16-74 — Copy Source edits the date, description and Private
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-16/prs/S16-74-copy-source-fields.md`.
