# S15-23 — The Source page copies its source-list entry

**Status:** Blocked — on board S15-D19
**Spike / slice:** Spike 15 · Slice 9 — Needed fields, unknown and supplied values
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S15-D19](../design/S15-D19-copy-source-list-entry.md), board not agreed yet
**Board:** — (to be drawn on the [Source page board](https://claude.ai/artifact/443NPNYmGErAmxgV1fBsFK), page *Source page*, frames `d19-1a`, `d19-1b`, `d19-2`, `d19-3`, `d19-4`; the implementer reads it with the Artifact tool's `read`). Until the board is agreed, the brief's § 4 and § 6 are the design
**Depends on:** S15-16 (landed [#914](https://github.com/Jake-Robins-Studios/provenencia/pull/914)), S15-21 (landed [#930](https://github.com/Jake-Robins-Studios/provenencia/pull/930)), S15-03 (landed [#766](https://github.com/Jake-Robins-Studios/provenencia/pull/766)), S15-D19
**Blocks:** —
**Branch:** `s15-23-copy-source-list-entry`
**Version bump:** minor (the next minor after `main`'s `VERSION`, 0.60.1 → **0.61.0** at planning; if S15-46 took 0.61.0 first, the next one): a new action on the Source page ([`docs/versioning.md`](../../../versioning.md)); `VERSION`, `core/version.go`, every `MARKETING_VERSION` line in `macos/Provenencia.xcodeproj/project.pbxproj`
**Skills to load:** [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** —
**Context:** [`evidence-explained-citation-map.md` § 6.10](../evidence-explained-citation-map.md); working rules "Boards flag needed fields; the engine decides the rows", "One render request for previews and the list entry", "Citations render on demand, from SQL", "One engine, in Go"
**Planned:** 2026-11-30 against `main` @ `0988172`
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

A researcher on a Source page copies the Source's source-list entry (the bibliography line its type's list format renders) with one click, as rich text with its italics and as plain text, to paste into a write-up. The button sits in the Metadata section's header and is absent when the type has no list format. This replaces S15-D1's citation preview, which is not built (user, 2026-11-13).

**Why now.** S15-16 renders a Source's list form and S15-21 writes rich text to the pasteboard; nothing in the app shows or copies the list entry yet.

**What stays.** The rest of the Source page, its boards and their flags; the Go engine and the wire (no Go, proto or FFI change); full and short notes stay copied on the provenance sheet.

## 2. User stories

**US-1.** As a researcher on a Source page whose type has a list format, I click **Source list** in the Metadata header and paste the entry into a rich-text editor with its italics.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | A Book Source: Author sort "Andreas, Alfred Theodore", title "History of the State of Kansas", Place of publication "Chicago", Publisher "A. T. Andreas", dated 1883; click Source list | The pasteboard holds "Andreas, Alfred Theodore. History of the State of Kansas. Chicago: A. T. Andreas, 1883." as plain text and as RTF with the title in italics |
| AC-1.2 | A Census Source: Jurisdiction "Kansas. Ottawa County", Creator "U.S.", Schedule "population schedule", dated 1880 | Source list copies "Kansas. Ottawa County. 1880 U.S. census, population schedule." |
| AC-1.3 | The page asks for the entry | One `renderCitationPreview(form: .list, format: nil, fieldChoices: [:], sourceID: <this Source>)` |
| AC-1.4 | After a click | The glyph is a green check for 1.6 seconds; VoiceOver hears "Source-list entry copied" (the kit's behavior) |

**US-2.** As a researcher, the button follows the Source as I edit it, and is absent when there is nothing to copy.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | The type has no list format (the render's `plain` is "") | No Source list button; Add field unchanged |
| AC-2.2 | The page has not received its first render | No Source list button |
| AC-2.3 | The Census Source's Schedule is cleared on its board | The page renders again; the next click copies "Kansas. Ottawa County. 1880 U.S. census." |
| AC-2.4 | The type is changed to one with no list format | The page renders again; the button goes |
| AC-2.5 | An Artifact's label or an Artifact's metadata changes | No new render |

**US-3.** As a researcher, a failure to build the entry tells me so.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | The render fails with `citations.invalid` | A danger toast titled "Couldn't build the source-list entry" with `L10n.Errors.message(for:)` as its message; no button |
| AC-3.2 | The render fails with `sources.not_found` | No toast (the page's own read reports the deleted Source); no button |
| AC-3.3 | A render is superseded by a newer one before it returns | The older result is not applied and raises no toast |

## 3. Scope

| In | Covered by |
| --- | --- |
| The button in the Metadata header, before Add field (SL-1) | STEP-3, AC-1.1, AC-1.2 |
| Rich and plain copy with the check and announcement (SL-2) | STEP-3, AC-1.1, AC-1.4 |
| No entry, no button (SL-3) | STEP-1, STEP-3, AC-2.1, AC-2.2 |
| Re-render after page edits (SL-4) | STEP-1, STEP-3, AC-2.3 – AC-2.5 |
| Failure toast (SL-5) | STEP-1, AC-3.1 – AC-3.3 |
| Wide: unchanged, the button in Metadata's header in the side column (SL-W1) | STEP-3, manual check 4 |
| Four strings | STEP-2 |

| Out | Home |
| --- | --- |
| S15-D1's citation preview (rendered entry, full and short notes, Citation picker, Missing callout) | not planned (user, 2026-11-13) |
| Copying several Sources' entries from the Sources list | not planned (descoped in the map) |
| Full and short notes on the Source page | not planned: copied on the provenance sheet (S15-21) |
| Re-rendering when the type's list format, or a field's unknown text, is edited in another place while this page is open | not planned: working rule "Citations render on demand, from SQL" (catches up the next time the page is shown) |
| A Go, proto or FFI change, or `inputs` on the preview reply | not planned (S15-16: the preview holds no key) |
| The list-below hint on Artifact and graph boards | S15-66 |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Render call | `macos/App/Platform/GenealogyStore.swift` `renderCitationPreview(projectDir:form:format:fieldChoices:sourceID:)`, `GoStore.swift` | Renders `.list` against a Source; a type with no list format answers an empty `CatalogCitationPreview` (`core/database/citationrender/preview.go` `RenderPreview`). Only the format editor calls it |
| Render value | `CatalogCitationRender` (`runs`, `plain`); `macos/App/Platform/CitationLineDisplay.swift` `styled` | The runs as an `AttributedString` with italics `.emphasized`, ready for the clipboard |
| Copy button | `macos/App/DesignSystem/Components/ClipboardButton/PVClipboardButton.swift` `PVClipboardButton(text:rich:word:label:copiedAnnouncement:size:)` | Synchronous: copies the text it was built with. The provenance sheet's Full and Short use its `word:` form |
| Metadata header | `macos/App/Features/Sources/SourcePageMetadataView.swift` `SourcePageMetadataView` | `PVSectionHeader` actions hold only Add field |
| Page state | `macos/App/Features/Sources/SourcePageContext.swift` `SourcePageContext.workspace`, `session.toasts` | `workspace.source` and `workspace.metadata` are the Source's own values; identity saves and board writes patch them in place without `SourcePageModel.apply` |
| Page model | `macos/App/Features/Sources/SourcePageModel.swift` `SourcePageModel` | Composes section models over one context (`identity`, `notes`, …); none renders citations |
| Fake | `macos/App/Platform/FakeStore.swift` `previewReplies`, `previewCalls`, `previewError` | Ready for tests |
| Tests | `macos/ProvenenciaTests/SourcePageModelTests.swift` | `makeStore`, `makeModel` build a page over `FakeStore` |

**Precedent.** [#930](https://github.com/Jake-Robins-Studios/provenencia/pull/930) (S15-21): `PVProvenanceRecordRow.copyButton` builds `PVClipboardButton(text: render.plain, rich: render.styled, word:, label:, copiedAnnouncement:)`; copy that call. `SourceNotesSection` is the shape of a section model over `SourcePageContext`.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | The page renders the entry when the Metadata section shows and holds it on a section model; the button copies the held render synchronously | `PVClipboardButton` copies what it holds; working rule "Citations render on demand" | Render on click: an async clipboard button is a kit change for one call site |
| D-2 | The render reruns when `Inputs` (`workspace.source` and the Source's own `workspace.metadata`) changes, through `.task(id:)` on `SourcePageMetadataView` | The list form reads the Source alone; board and identity writes patch the workspace without `apply` | The whole workspace as key: Artifact and graph edits would re-render |
| D-3 | The previous render stays shown until the new one applies; a render whose task was cancelled applies nothing | No flicker on each edit; `.task(id:)` cancels the older task | Clearing on each change: the button blinks on every save |
| D-4 | The button shows when the held render's `plain` is not empty | An empty render is "no format" or "renders nothing" (`RenderPreview`) | A separate `citationFormats` read: a second call for the same answer |
| D-5 | A failure sets no render and adds a danger toast through `session.toasts` (title from `L10n.Sources.listEntryFailed`, message `L10n.Errors.message(for:)`), except `sources.not_found` and `CancellationError`, which add none | User, 2026-11-30: a toast; the page's read already reports a deleted Source | Page error banner, a disabled button |
| D-6 | The call is `form: .list, format: nil, fieldChoices: [:], sourceID: context.sourceID` | Working rule "One render request for previews and the list entry" | — |
| D-7 | Placement and look are SL-1: `PVClipboardButton(word:)` before Add field in `PVSectionHeader`'s actions | User, 2026-11-30 | Page header; icon only |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `SourceListEntrySection` *(new)*, `macos/App/Features/Sources/SourceListEntrySection.swift` | type | `SourceNotesSection`; `SourceTypeFormatsModel.applyPreview` | The format editor previews unsaved text with debounce and diagnostics; this holds one saved render per Source |
| `SourceListEntrySection.Inputs` *(new)* `{ source: CatalogSource; metadata: [CatalogMetadataEntry] }`, `var inputs: Inputs?` (nil without a workspace) | type | `CatalogSourceWorkspace` | The workspace includes Artifacts and graphs the list form never reads (D-2) |
| `render(_ inputs: Inputs) async`; `private(set) var entry: CatalogCitationRender?`; `var copyable: CatalogCitationRender?` (entry when `plain` is not empty) | func | `SourceTypeFormatsModel` `latest(form).start` | `.task(id:)` already cancels the older call |
| `SourcePageModel.listEntry` *(new)* | property | `SourcePageModel.notes` | — |
| `L10n.Sources.listEntryWord`, `listEntryLabel`, `listEntryCopied`, `listEntryFailed` *(new)* | key | `L10n.Sources.copySourceEntry` ("Copy…", duplicates the Source) | Different action |
| `macos/ProvenenciaTests/SourceListEntrySectionTests.swift` *(new)* | test file | `SourcePageModelTests` | Reuses its `makeStore` shape |

**Builds on.** `PVClipboardButton`'s rich, labelled form (S15-21); `CatalogCitationRender.styled`; `FakeStore.previewReplies`.
**Deletes.** None — nothing becomes dead.
**Next adds.** S15-66's Move to Source changes the Source's metadata, so the entry re-renders through D-2 with no extra wiring.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| A Source page now calls `renderCitationPreview` | `RenderPreview` with a Source target | One section model per page model, so a new Source starts with no entry; a deleted Source answers `sources.not_found` (D-5); a type with no list format answers empty (D-4) |

### Scale

At the map's Scale: one small read per Metadata section show and per Source edit on the page (title, date, description, type, a Source value); Artifact and graph writes (up to 60 Artifacts) cause none (D-2). No cache, no key.

### Edges

- **Assumptions.** `.task(id:)` cancels the previous task when `Inputs` changes; `render` checks `Task.isCancelled` after the await before writing (T-5).
- **Neighbors.** Description edit re-renders (harmless, part of `CatalogSource`); an Artifact value does not (T-4).
- **Removed inputs.** Type changed to one with no format → empty render → no button (T-2). Source deleted → no toast (T-3).
- **Real data.** Of the seed's 26 types, the list form is set on the seeded ones that `core/database/sourcevocab/registry.go` gives a `List:`; Census has no italics; Book and Church register italicize the title (AC-1.1, AC-1.2).
- **Untrusted size.** None — one Source's values; the engine bounds the render.

### Schema

None — no catalog change.

### Go core

None — S15-16's `RenderPreview` already renders the list form against a Source.

### FFI

None — `RenderCitationPreview` exists.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Source list button | `PVClipboardButton(text: copyable.plain, rich: copyable.styled, word: L10n.Sources.listEntryWord, label: L10n.Sources.listEntryLabel, copiedAnnouncement: L10n.string(L10n.Sources.listEntryCopied))`, `.fixedSize(horizontal: true, vertical: false)`, identifier `sources.page.copyListEntry` | `SourcePageMetadataView` header actions, before Add field | Only when `copyable != nil` |
| Render trigger | `.task(id: model.listEntry.inputs) { if let inputs { await model.listEntry.render(inputs) } }` | `SourcePageMetadataView` body | D-2 |
| Failure | `PVToast` via `context.session.toasts.add(tone: .danger, …)` | `SourceListEntrySection.render` | D-5 |

States: loading → no button; no format → no button; failed → toast, no button. Wide: unchanged (Metadata sits in the side column). Accessibility: the kit's label, tooltip and announcement.

### Strings

L10n keys *(new)* in `L10n.Sources`, with `Localizable.xcstrings` entries:
- `listEntryWord` (`sources.listEntry.word`) = "Source list"
- `listEntryLabel` (`sources.listEntry.label`) = "Copy source-list entry"
- `listEntryCopied` (`sources.listEntry.copied`) = "Source-list entry copied"
- `listEntryFailed` (`sources.listEntry.failed`) = "Couldn't build the source-list entry"

## 7. Steps

**STEP-1 — The section model**
Files: `macos/App/Features/Sources/SourceListEntrySection.swift` *(new)*, `SourcePageModel.swift`, `macos/ProvenenciaTests/SourceListEntrySectionTests.swift` *(new)*. Skill: `add-swift-test`.
Do: the type, `Inputs`, `render`, `copyable` per Codebase fit and D-1 – D-6; `SourcePageModel.listEntry` built from the context in `init`. Use a placeholder string for the toast title until STEP-2.
Check: T-1 – T-5 pass in `xcodebuild test -project macos/Provenencia.xcodeproj -scheme Provenencia -destination 'platform=macOS' -only-testing:ProvenenciaTests/SourceListEntrySectionTests CODE_SIGNING_ALLOWED=NO`.

**STEP-2 — Strings**
Files: `macos/App/Platform/L10n.swift`, `macos/App/Resources/Localizable.xcstrings`. Skill: `add-localized-string`.
Do: the four keys in § 6 Strings; the toast title reads `listEntryFailed`.
Check: the app builds; T-3 asserts the title.

**STEP-3 — The button**
Files: `macos/App/Features/Sources/SourcePageMetadataView.swift`. Skill: `add-ui-component`.
Do: the trigger and the button per § 6 macOS.
Check: manual check 1 – 4.

**STEP-4 — Docs**
Files: `../completed.md`, `../deployment-plan.md` (map row), this plan (status), `../design/S15-D19-copy-source-list-entry.md` → `../design/archive/`, `../design/README.md`.
Do: per the Definition of done; version bump.
Check: `python3 scripts/check-plan-docs.py` passes.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `SourceListEntrySectionTests` `rendersTheListFormForThisSource` *(new)* | `previewReplies[.list]` with runs "Andreas, Alfred Theodore. " + italic "History of the State of Kansas" + ". Chicago: A. T. Andreas, 1883." → one call `(.list, nil, [:], sourceID)`; `copyable?.plain` is the whole line; `copyable?.styled` has one `.emphasized` run | AC-1.1, AC-1.3, D-6 |
| T-2 | Swift | `noFormatOffersNothing` *(new)* | empty reply → `copyable == nil`; a non-empty reply then an empty one → nil | AC-2.1, AC-2.4, D-4 |
| T-3 | Swift | `failureToastsExceptNotFound` *(new)* | `previewError` `citations.invalid` → one danger toast titled "Couldn't build the source-list entry", `copyable == nil`; `sources.not_found` → no toast | AC-3.1, AC-3.2, D-5 |
| T-4 | Swift | `inputsFollowOnlyTheSource` *(new)* | changing `workspace.source.title` or a Source metadata row changes `inputs`; changing `artifactMetadata` or `artifacts` does not; no workspace → nil | AC-2.3, AC-2.5, D-2 |
| T-5 | Swift | `cancelledRenderAppliesNothing` *(new)* | a render task cancelled before it runs, with a held entry and `previewError` set → entry unchanged, no toast | AC-3.3, D-3 |
| T-6 | Swift | `beforeTheFirstRenderNothingIsOffered` *(new)* | a new section → `copyable == nil` | AC-2.2 |

AC-1.2 and AC-1.4 are the manual check (the engine's census render is covered by S15-16's Go tests; the check and announcement by `PVClipboardButton`'s tests).

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `SourcePageModelTests`.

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
- [ ] Domain doc updated if a rule in docs/*.md changed: none expected
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

Use the seeded Book and Census types (they carry list formats) and a type you add with no formats.

1. Book Source per AC-1.1. Click **Source list** in Metadata's header; the glyph turns to a check. Paste into TextEdit (rich text): the title is italic. Paste into a plain-text field: the same line, no styling.
2. Census Source per AC-1.2: Source list copies "Kansas. Ottawa County. 1880 U.S. census, population schedule.". Clear Schedule on the board; click again: "Kansas. Ottawa County. 1880 U.S. census.".
3. Change the Census Source's type to the one with no formats: the button goes. Change it back: it returns.
4. Widen the window past 1600pt pane width: Metadata sits in the side column with the button in its header; a copy's check survives the resize.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A board write does not change `workspace.metadata` for the Source owner | T-4; Stop condition below |
| The button blinks during re-render | D-3 keeps the old render |

**Stop and report if:**

- A Source metadata write on the page leaves `context.workspace?.metadata` unchanged (the entry would not re-render).
- `RenderPreview` answers a non-empty render for a type with no list format.
- The agreed board places or labels the button differently from SL-1 – SL-5 and the plan has not been updated.

## 12. Open questions

None.

## 13. PR

**Title:** S15-23 — The Source page copies its source-list entry
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-15/prs/S15-23-copy-source-list-entry.md`.
