# S17-14 — Working label editor

**Status:** Blocked — on board S17-D9
**Spike / slice:** Spike 17 · Slice 6 — Working labels
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S17-D9](../design/S17-D9-working-label-editor.md), board not agreed yet
**Board:** — (recorded here when S17-D9 is agreed: the artifact link and the frames `wl-1a` to `wl-7`; the implementer runs locally and opens it)
**Depends on:** S17-16 (landed [#1080](https://github.com/Jake-Robins-Studios/provenencia/pull/1080)), S17-D9
**Blocks:** S17-15
**Branch:** `s17-14-working-label-editor`
**Version bump:** minor — a new researcher-facing editor and a new FFI method ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-audit-scope`](../../../../.agents/skills/add-audit-scope/SKILL.md), [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md), [`use-catalog-session`](../../../../.agents/skills/use-catalog-session/SKILL.md), [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`
**Context:** [`../working-labels.md`](../working-labels.md), [`conclusion-layer-data-model.md`](../../../conclusion-layer-data-model.md) (§6, `label`), [`catalog-caches.md`](../../../catalog-caches.md), working rule "A working label is one audited write for every kind"
**Planned:** 2026-12-03 against `main` @ `001091d`
**Review:** [`S17-14-working-label-editor.review.md`](S17-14-working-label-editor.review.md) — Fits / Ready, 2 rounds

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

A researcher gives any Conclusion a research label from its page header: "Mother of James" on a nameless Person, "the Smith homestead" on a Place with no toponym. The label titles the handle in italic wherever no recorded name does (page, lists, omnibar, graph footers), and clearing it brings the ref back. On a named handle the label stays visible and editable under the name (user, 2026-12-03).

**Why now.** `canonical_entities.label` is read everywhere but nothing writes it ([`working-labels.md`](../working-labels.md) § What's missing). Bar outcome 6 needs it, and S17-15 reuses this write.

**What stays.** The title rule (`core/conclusiontitle`, S17-16); how lists, search and graph cards draw a label; the header's thumbnail, badge, ref and member count; Promote.

## 2. User stories

**US-1.** As a researcher, when a Person, Event or Place has no recorded name, I type a research label in its page header so that I can find and recognise it.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Person `PER-K7M2Q`, no name, no label (title is the ref). Press "Add research label", type ` Mother of James `, press Return | The header title reads *Mother of James* in italic with the WL-1 note; `PER-K7M2Q` shows at the right; the Persons list row reads *Mother of James*; the omnibar query `Mother` finds it |
| AC-1.2 | AC-1.1's Person. Edit the title, delete all text, Save | The title reads `PER-K7M2Q`, the ref leaves the right column, the "Add research label" action shows (WL-6) |
| AC-1.3 | Person *John Smith* (name recorded), no label. Add `Johnny of Mill Lane` | The title stays John Smith; the WL-2 line reads the label in italic with its edit control |
| AC-1.4 | Place `PLA-H2N6D`, no toponym; Event *Birth of John Smith* (participant title) | The Place gets the WL-1 title editor; the Event gets the WL-2 line. Same editor, same write |
| AC-1.5 | Open the editor on *Mother of James*, Save without a change (or with only added spaces) | No write is sent; the editor closes |
| AC-1.6 | The write fails (`canonicalentities.invalid`) | The editor stays open, the localized message under it, the typed text kept |
| AC-1.7 | Type `Mother` in the editor, then click Persons in the sidebar | The window's unsaved-work question names the research label; Keep editing returns to the editor |

**US-2.** As the engine, one audited write sets or clears any handle's label.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | `SetLabel(tx, user, person, " Mother of James ")` | Stores `Mother of James`; one `canonical_entity` Updated change, `label` before `null` → after `Mother of James`; the revision's action is `set_research_label`; the effects name the handle in `handles` and `handle_scopes` |
| AC-2.2 | Same label again; or `""` / `"  "` on a handle with no label | No change; no revision |
| AC-2.3 | `""` on a labeled handle | Stores NULL; Updated change → after `null` |
| AC-2.4 | Unknown id, merged handle, id not 16 bytes, nil tx, empty user | `canonicalentities.invalid` (`ErrInvalid`) |

## 3. Scope

| In | Covered by |
| --- | --- |
| `canonicalentities.SetLabel`, audited, effects reach graph cache and search | STEP-1, STEP-2, AC-2.1, AC-2.2, AC-2.3, AC-2.4 |
| FFI `SetResearchLabel` and the store method | STEP-2, STEP-3 |
| Label slot and editor in the shared header (WL-1 – WL-6, WL-W1) | STEP-4, STEP-5, AC-1.1 – AC-1.6 |
| Unsaved-work entry (WL-7) | STEP-5, AC-1.7 |
| Copy (L10n) | STEP-5 |
| Domain doc and spike doc lines | STEP-6 |

| Out | Home |
| --- | --- |
| Label field on Promote rows; `SetLabel` in the Promote batch | S17-15 |
| Merge's label choice | not planned (with handle merge, [`working-labels.md`](../working-labels.md) § Decided) |
| Organization page | S17-08 (gets the header for free) |
| A length cap or line-break rule for labels | not planned |
| Editing a label from lists or the graph | not planned |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Handle table access | `core/database/canonicalentities/canonicalentities.go` `InsertTx`, `SetPreferredLikeness` | `InsertTx` trims a label through `conclusiontitle.Label`; no update of `label` exists |
| Label normalizer | `core/conclusiontitle/conclusiontitle.go` `Label`, `Choose` | The one trim; blank reads as none |
| Effects | `core/database/effects/registry.go` `"canonical_entities"` entry | `Handles: self()`, `HandleScope: self()`, `Lists` only on `merged_into_id`. A label update already recomputes the handle, reprojects its search document (`autoreconciler.RecomputeReported` → `searchindex.ReprojectChanged` `written`) and reloads its graph node (`graphcache.Graph.OnCommit`). Nothing to change |
| Search | `core/database/searchindex/handles.go` `sqlHandleHeads`, title by `conclusiontitle.Choose` | Reads `label` |
| FFI precedent | `api/ffi/handlers/conclusion_detail.go` `SetPreferredLikeness`; `api/ffi/dispatch.go` `MethodSetPreferredLikeness`; `api/proto/engine.proto` `SetPreferredLikenessRequest` | The shape to copy. Highest `Method` value is `METHOD_GET_USED_BY = 130` |
| Detail read | `engine.ConclusionDetail.entity` (`CanonicalEntity.label`) → Swift `CatalogConclusionDetail.entity.label` (`CatalogCanonicalEntity`) | The saved label reaches the page already |
| Header | `macos/App/Features/Conclusions/ConclusionDetailPage.swift` `ConclusionDetailHeader`, `ConclusionDetailPage` (owns `@State lead: ConclusionLeadModel`) | Title is `PVTitleText(content.title, style: .display)`; no editor |
| Title source | `ConclusionDetailBody.title: PVTitleSource` (`PersonDetailContent`, `EventDetailContent`, `PlaceDetailContent`) | `.label` when the label titles the page |
| Store | `macos/App/Platform/GenealogyStore.swift` `setPreferredLikeness`; `GoStore.swift`; `FakeStore.swift` (records the call, `setPreferredLikenessError`); `CoreInvoke.swift` `CoreMethod.setPreferredLikeness` | The four places a store method lives |
| Inline edit precedent | `macos/App/Features/Sources/SourceIdentitySection.swift` `titleDraft`, `saveTitle`, `unsavedEntries`; `SourcePageIdentityHeader.swift` `titleCluster`; `SourcePageView.swift` `.pvUnsavedWork` | `PVInlineDraft` + `PVInlineEdit` + `pvUnsavedWork`, commit `791ff33` |
| Write model precedent | `macos/App/Features/Conclusions/ConclusionLeadModel.swift` `write` | Store call → `session.apply(effects)` → `session.readyValue(.conclusionDetail…)` |
| App refresh | `CatalogWriteEffects.touchedHandles`; list keys `mergedRows(…, follows: .touchedHandles)`; pages `followsInputs` | A write naming the handle refreshes its page, its list rows (re-sorted by `listKey`), and pages whose inputs name it |
| Tests | `core/database/canonicalentities/canonicalentities_test.go` `TestCanonicalEntities`; `api/ffi/handlers/conclusion_detail_test.go` `TestSetPreferredLikeness`; `macos/ProvenenciaTests/PVInlineDraftTests.swift` | Patterns to copy |

**Precedent.** `SetPreferredLikeness` end to end (Go function, handler with `writes.RunChanges`, proto, four store files, a model that applies effects and waits for the detail). The Source title (`791ff33`) for the draft, editor and unsaved entry. Copy both; do not copy the lead model's success toast (WL-5: no toast).

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `SetLabel` is shaped like `SetPreferredLikeness` except the read: one row through `GetTx`, not the graph node. `rowchange.Updated` with the `label` field only, nil on no change. It refuses a missing or merged handle | Working rule (Working labels) one write; precedent | A generic `Update(fields)` — one field has one caller |
| D-2 | `SetLabel` normalizes with `conclusiontitle.Label` and stores blank as NULL. Swift never trims a label: it reads `entity.label` as sent | `conclusiontitle.Label` is the one normalizer (S17-16 D-2) | Trimming in Swift — two normalizers |
| D-3 | `SetLabel` accepts any unmerged handle of any type, primary or association | The column and the title rule are per handle, not per kind | A primary-kind check — nothing gains |
| D-4 | No effects registry change beyond its comment | Current state, Effects row | A `Search` entry — duplicates `ReprojectChanged` |
| D-5 | FFI `SetResearchLabel` = 131, audit action `set_research_label`; response carries `WriteEffects` only | Precedent; the app reads the label back through the detail | Returning the entity — the detail already carries it |
| D-6 | The header picks one of three slots through `ResearchLabelSlot.of`: `.label` title → `.title`; else a non-empty label → `.line`; else `.add`. `showsRef` leaves the protocol's requirements and becomes one rule in its extension, beside `sections` and `badge`; the kind tests that read it stay as they are | Every kind, every title (user, 2026-12-03); a pure rule is testable | Per-kind header code |
| D-7 | `ResearchLabelModel(session:userID:entityId:)` is owned by `ConclusionDetailPage` as `@State`, beside `lead`. `var saved: String?` reads `(session.queryHandle(.conclusionDetail(…)) as QueryHandle<CatalogConclusionDetail>?)?.value?.entity.label`: nil only while unloaded, `""` for no label. Its `draft` is `PVInlineDraft.text(saved: { self.saved })`; the header draws only with loaded content, so `saved` is non-nil whenever a slot shows. The header gets the model and computes the slot from `content.title` and `saved ?? ""`; `ConclusionDetailBody` does not change | A reload keeps an open draft; the page is keyed by entity id, so the model resets with it | A `label` on `ConclusionDetailBody` — three content types and `make`s change for one field the detail already carries |
| D-8 | Save sends the typed text as is. When it equals the saved label under `textDiffers`, it returns `.saved` with no call. On success: `session.apply(effects)`, await `readyValue` for the detail, `.saved`. On failure: `.kept(error: L10n.Errors.message(for:))` | AC-1.5, AC-1.6; Source title and lead precedents | A toast — WL-5 |
| D-9 | The editor is `PVInlineEdit` (horizontal) with `isEditing: draft.isOpen`: in `.title`, `PVTextArea(typography: .display, lineLimit: 1...1)` with `.onSubmit`, as the Source title; in `.line` and `.add`, `PVInput`. `.title` and `.line` open with `begin()`; `.add` is a ghost `PVButton` that calls `begin()` (saved is `""`) and, while `draft.isOpen`, draws the `.line` editor in its place. `saveDisabled` is false in every slot: an empty field saves, as a clear (AC-1.2). A slot change after a save redraws from the new slot with the draft closed | Brief inventory; one display-size field mechanism, shared with the Source title | A font size on `PVInput` — a second typography mechanism |
| D-10 | `ResearchLabelModel.unsavedEntry: PVUnsavedAsked` is `draft.unsavedEntry(label: { L10n.string(L10n.Conclusions.unsavedResearchLabel) })`; the page installs `.pvUnsavedWork(.asked(label.unsavedEntry))` on `ConclusionDetailPage`'s body | Source page precedent; WL-7 | A custom confirm |
| D-11 | Copy is the board's final wording; key names are fixed in Strings | Brief § 7 writes the final copy into the brief | — |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `canonicalentities.SetLabel(tx *database.Tx, userID, entityID []byte, label string) ([]rowchange.Change, error)` *(new)* | func | `SetPreferredLikeness` | Different column; same shape |
| `sqlSetLabel` *(new)* `UPDATE canonical_entities SET label = ? WHERE id = ?` | const | `sqlSetPreferred` | — |
| `SetResearchLabelRequest { project_dir, user_id, entity_id, label }`, `SetResearchLabelResponse { WriteEffects effects }`, `METHOD_SET_RESEARCH_LABEL = 131` *(new)* | FFI | `SetPreferredLikeness*` | Separate RPC per write, as today |
| `handlers.SetResearchLabel` *(new)* in `api/ffi/handlers/conclusion_detail.go` | func | `SetPreferredLikeness` in the same file | — |
| `GenealogyStore.setResearchLabel(projectDir:userID:entityID:label:) -> CatalogWriteEffects` *(new)*, in `GoStore`, `FakeStore` (`setResearchLabelError`), `CoreMethod.setResearchLabel` | store | `setPreferredLikeness` | — |
| `ResearchLabelModel` *(new)* `macos/App/Features/Conclusions/ResearchLabelModel.swift`: `saved`, `draft` (internal), `begin()`, `cancel()`, `save()`, `unsavedEntry` | class | `ConclusionLeadModel`, `SourceIdentitySection` | Lead model chooses pictures; one model per concern, as today |
| `ResearchLabelSlot` *(new)* enum `title`, `line(String)`, `add`, `static func of(title: PVTitleSource, label: String)`, in `ResearchLabelModel.swift` | type | — | Searched `PVTitleSource` uses: no slot rule exists |
| Header label view *(new, private)* in `ConclusionDetailPage.swift` | view | `SourcePageIdentityHeader.titleCluster` | Feature header, not a kit piece |

**Builds on.** `writes.RunChanges`, the `canonical_entities` effects entry, `conclusiontitle.Label`, `PVInlineDraft`/`PVInlineEdit`, `pvUnsavedWork`, `touchedHandles` refresh.
**Deletes.** The Swift label trims in `ConclusionSummaryDisplay.unsummarized` (also read by `PVProvenanceSheetContent`) and `ReconciledValueRowModel.Opens.event`: both writers store the label normalized, so an empty test replaces the trim; the `showsRef` copies in `PersonDetailContent`, `EventDetailContent` and `PlaceDetailContent`.
**Next adds.** S17-15 calls `SetLabel` in the Promote batch for an existing handle. S17-08's Organization page gets the editor through `ConclusionDetailPage`.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| A handle whose title flips between label and ref | `ConclusionDetailHeader` (`showsRef`), lists, search | `showsRef` already reads `content.title`; list rows re-sort by `listKey` on merge |
| Page swapped to another entity while a draft is open | `ConclusionDetailPage` `@State label` | The page is keyed by entity id, so the model and its unsaved entry go with it; the leave check asks first |
| Handle deleted (Unpromote) while editing | `ConclusionDetailLoaded` `.gone` | The page leaves for its list; `SetLabel` on the gone id returns `ErrInvalid` (AC-1.6) |

### Scale

At the map's Scale (2,000 organizations, Persons in the thousands): one write updates one row and recomputes one handle; `ReprojectChanged` reprojects its own search document only, since a label change does not move its displayed values. The app refreshes one list row, the open page, and pages whose inputs name the handle. No list or loop grows with catalog size.

### Edges

- **Assumptions.** Readers already treat a blank label as none (`conclusiontitle.Choose`), so NULL and `""` agree. The draft's `textDiffers` trims only to decide dirty and no-op saves; the stored value is the engine's. Both trim Unicode white space — T-4 holds the case.
- **Neighbors.** A named Person with a label keeps its name title (AC-1.3); an Event titled by participants keeps them ahead of its label (AC-1.4); a Place with a toponym likewise. A label equal to the ref is stored and titles in italic.
- **Removed inputs.** Clearing a label returns the title to the ref, or for an Event to its type and place (`eventtitle.Choose`). Nothing else reads the label.
- **Real data.** None — no table-driven rule.
- **Untrusted size.** None — one string from the app's own field, stored as typed (Out: length cap).

### Schema

None — `canonical_entities.label` exists.

### Go core

| Package | Change |
| --- | --- |
| `core/database/canonicalentities` | `SetLabel` *(new)*: `tx == nil` or `len(entityID) != 16` → `ErrInvalid`; `database.RequireUserID`; `GetTx(tx.Tx, entityID)`, `sql.ErrNoRows` or `MergedIntoID != nil` → `ErrInvalid`; `next := conclusiontitle.Label(label)`; equal to `e.Label` → `nil, nil`; else exec `sqlSetLabel` with `database.NullString(next)`, return `rowchange.Updated("canonical_entity", id, {"label": NullString(prev)}, {"label": NullString(next)})` |

Errors: `canonicalentities.invalid` → AC-2.4.

### FFI

`api/proto/engine.proto`: `METHOD_SET_RESEARCH_LABEL = 131;` and the two messages beside `SetPreferredLikenessRequest`, with a comment: "Sets or clears a handle's research label (S17-14). Blank clears. An unchanged label writes nothing." Handler `SetResearchLabel` copies `SetPreferredLikeness`: `parseUserID`, `parseID(entity_id)`, `withProjectCatalog`, `writes.RunChanges(c, writes.Op{Action: "set_research_label", UserID: userID}, …)`, `Effects: writeEffectsProto(wrote)`. Route in `dispatch.go`. Regenerate with `./scripts/generate-proto.sh`.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Label slot rule | `ResearchLabelSlot.of` | `ResearchLabelModel.swift` | D-6 |
| Title editor (`.title`) | `PVInlineEdit` horizontal + `PVTextArea(typography: .display)`, display `PVTitleText(.label, style: .display)` | `ConclusionDetailHeader` | WL-1; the note under it is caption text in `PVColor.textMuted` |
| Label line (`.line`) | `PVInlineEdit` horizontal + `PVInput`, display italic caption with prefix | `ConclusionDetailHeader`, under `secondary(content)` | WL-2 |
| Add action (`.add`) | `PVButton` ghost small | same place as the line | WL-3 |
| Draft and save | `ResearchLabelModel` | D-7, D-8 | Editor disabled while saving; error via `PVInlineEdit.error` |
| Unsaved | `pvUnsavedWork` | `ConclusionDetailPage` | D-10 |

Positions, spacing and the final copy follow frames `wl-1a`–`wl-7`. States: saving (Save spins, field disabled), error (message under the editor), Regular and Wide identical (WL-W1). Accessibility: identifiers `"\(pageIdentifier).label"`, `.label.edit`, `.label.add`, `.label.field` (prefix via `accessibilityIdentifierPrefix`); the edit control's label is `L10n.Conclusions.researchLabelEdit`; the line is one element whose label is `researchLabelLine(label)`. Return saves and Escape cancels as `PVInlineEdit` and the Source title already do.

### Strings

L10n keys *(new)* in `L10n.Conclusions`, values from the agreed board (draft values here): `researchLabelNote` = "Research label — not a recorded name"; `researchLabelLine(_ label:)` = "Research label: %@"; `researchLabelAdd` = "Add research label"; `researchLabelEdit` = "Edit research label"; `researchLabelPlaceholder` = "Research label"; `researchLabelHint` = "Your own name, to find this again. It is not evidence and shows in italic."; `researchLabelSave` = "Save"; `researchLabelCancel` = "Cancel"; `unsavedResearchLabel` = "the research label". Removed: none.

## 7. Steps

**STEP-1 — `SetLabel`**
Files: `core/database/canonicalentities/canonicalentities.go`, `canonicalentities_test.go`. Skill: `add-audit-scope`.
Do: add `sqlSetLabel` and `SetLabel` per Go core; T-1. Reword the `"canonical_entities"` comment in `core/database/effects/registry.go` to "an update of any other field does not".
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/canonicalentities/...` passes.

**STEP-2 — FFI**
Files: `api/proto/engine.proto`, generated Go and Swift, `api/ffi/dispatch.go`, `api/ffi/handlers/conclusion_detail.go`, `conclusion_detail_test.go`. Skills: `add-ffi-handler`, `use-catalog-session`.
Do: proto, `./scripts/generate-proto.sh`, route, handler; T-2.
Check: `CGO_ENABLED=1 go test -tags fts5 ./api/ffi/...` passes, `TestEveryAuditedWriteReturnsEffects` included.

**STEP-3 — Store**
Files: `macos/App/Platform/GenealogyStore.swift`, `GoStore.swift`, `FakeStore.swift`, `CoreInvoke.swift`.
Do: `setResearchLabel` in all four, copying `setPreferredLikeness`; FakeStore records `"setResearchLabel entity=… label=…"`, throws `setResearchLabelError` when set, writes the label as sent into `seededConclusionDetails[entityID]?.entity.label` when that entry exists (no trim: the engine owns it), and returns `nextWriteEffects`.
Check: the app target builds.

**STEP-4 — Model and slot rule**
Files: `macos/App/Features/Conclusions/ResearchLabelModel.swift` *(new)*, `macos/ProvenenciaTests/ResearchLabelModelTests.swift` *(new)*. Skill: `add-swift-test`.
Do: `ResearchLabelSlot`, `ResearchLabelModel` per D-6–D-8; T-3, T-4.
Check: `xcodebuild test` runs the new suite green.

**STEP-5 — Header**
Files: `ConclusionDetailPage.swift`, `PersonDetailContent.swift`, `EventDetailContent.swift`, `PlaceDetailContent.swift`, `macos/App/Platform/ConclusionSummaryDisplay.swift`, `ReconciledValueRowModel.swift`, `macos/App/Platform/L10n.swift`, `Localizable.xcstrings`. Skills: `add-ui-component`, `add-localized-string`.
Do: own the model as `@State`; pass it to `ConclusionDetailHeaderBand` and `ConclusionDetailHeader`; draw the slot per D-6, D-9 and the board; install the unsaved entry; add the keys; make the Deletes. `PVInlineEdit`'s resting alignment and the note's spacing follow the frames.
Check: build; the manual check's steps 1–4 look like `wl-1a`–`wl-6` at Regular and Wide.

**STEP-6 — Docs**
Files: `docs/conclusion-layer-data-model.md` (§6 `label` line), `../working-labels.md` (§ What's missing), `completed.md`, `deployment-plan.md` (map row), this plan, `design/` (S17-D9 → `design/archive/`, `design/README.md`).
Do: per the Definition of done. The data-model line adds: "The researcher sets and clears it from the Conclusion page header (`canonicalentities.SetLabel`)." `working-labels.md` § What's missing says the page editor shipped in S17-14 and Promote's prompt is S17-15.
Check: `python3 scripts/check-plan-docs.py` passes; links resolve.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/database/canonicalentities/canonicalentities_test.go` `TestSetLabel` *(new, table)* | set ` Mother of James ` → stored trimmed, one Updated change before null after value; same again → no change; `"  "` on unlabeled → no change; `""` on labeled → NULL; unknown id, merged handle, 15-byte id, nil tx, nil user → `ErrInvalid`; an association handle → set | AC-2.1, AC-2.2, AC-2.3, AC-2.4, D-1, D-2, D-3 |
| T-2 | Go | `api/ffi/handlers/conclusion_detail_test.go` `TestSetResearchLabel` *(new)* | promoted nameless Person: set → effects `handles` and `handle_scopes` hold it; detail `entity.label` = `Mother of James`, summary `title_source` = label; a promoted Place with no toponym and an Event with no participants and no name, each labeled → `title_source` label; `SearchCatalog` `Mother` returns the hit; repeat → revision 0; clear → `title_source` ref; unknown id → `canonicalentities.invalid`; bad proto → error | AC-1.1, AC-1.2, AC-1.4, AC-2.1, AC-2.2, D-4, D-5 |
| T-3 | Swift | `macos/ProvenenciaTests/ResearchLabelModelTests.swift` *(new)* `slot` (parameterized) | `.label("x")`, "x" → `.title`; `.name("John Smith")`, "Johnny" → `.line("Johnny")`; `.name`, "" → `.add`; `.ref("PER-…")`, "" → `.add` | D-6, AC-1.3 |
| T-4 | Swift | `macos/ProvenenciaTests/ResearchLabelModelTests.swift` *(new)* `save*`; fixture: a copy of `UnpromoteFlowTests`' private `makeFixture()` and `personPage()` in the new file, with `seededConclusionDetails["h-maria"]` set before `navigation.go` (a `CatalogConclusionDetail` with `entity.label` the test's saved value and no summary) | saved "", open, type ` Mother `, save → FakeStore records the label as typed, draft closes; saved "Mother", type "Mother  " → no call, closes; `setResearchLabelError` set → draft open, `error` is the localized message; typed differs → `unsavedEntry.state()` is `.dirty` | AC-1.5, AC-1.6, AC-1.7, D-8, D-10 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `TestEveryAuditedWriteReturnsEffects`, `ConclusionContentTests`.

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
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together) — or none
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated (if gated)
- [ ] Domain doc updated if a rule in docs/*.md changed: conclusion-layer-data-model.md §6 label line; working-labels.md § What's missing
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. Promote a Person whose record gives no name. Its page is titled by its ref. Press "Add research label", type `Mother of James`, press Return. The title reads *Mother of James* in italic with the note, the ref at the right. Open Persons: the row is italic. Type `Mother` in the omnibar: the hit opens the page (AC-1.1).
2. On the same page, edit the label, clear it, Save. The title is the ref again and "Add research label" is back (AC-1.2).
3. Open a named Person, add `Johnny of Mill Lane`. The name stays the title; the label line shows under it (AC-1.3).
4. Open a Place with no toponym and an Event titled by its participants; add a label on each. Resize the window across 1600pt: nothing moves (AC-1.4).
5. Start typing a label and click another sidebar section. The unsaved-work question names the research label (AC-1.7).

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A label change does not refresh a page that shows the handle's title | Pages follow `inputs.handles`; T-2 checks the effects carry the handle |
| The header grows per-kind branches | D-6: one slot rule, tested |

**Stop and report if:**

- The `canonical_entities` effects entry no longer recomputes `self()` handles, or `T-2`'s search hit fails without an effects change (D-4 wrong).
- The agreed board needs a new kit component, a toast, or a per-kind editor.
- The board's frame and an AC disagree (for example, the label not offered on a named handle).
- `PVInlineEdit` cannot host the editors horizontally without changing the component, or the board's title editor needs a field typography `PVTextArea.Typography` lacks.

## 12. Open questions

None. Status stays Blocked until the user agrees S17-D9.

## 13. PR

**Title:** S17-14 — Working label editor
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-17/prs/S17-14-working-label-editor.md`.
