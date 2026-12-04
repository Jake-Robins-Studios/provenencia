# S17-15 — Working label on Promote

**Status:** Blocked — on board S17-D10 and on S17-19
**Spike / slice:** Spike 17 · Slice 6 — Working labels
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S17-D10](../design/S17-D10-promote-label-field.md), board not agreed yet
**Board:** the Promote board, https://claude.ai/artifact/GpPt9dr1dvjtqdCYmZNAFj (frames `pl-1a`, `pl-1b`, `pl-2`, `pl-3` once drawn). The implementer runs locally and opens it
**Depends on:** S17-19 (not landed; slice 6 runs it first), S17-14 (landed [#1122](https://github.com/Jake-Robins-Studios/provenencia/pull/1122)), S17-16 (landed [#1080](https://github.com/Jake-Robins-Studios/provenencia/pull/1080)), S18-04 (landed [#1093](https://github.com/Jake-Robins-Studios/provenencia/pull/1093)), S17-D10
**Blocks:** —
**Branch:** `s17-15-promote-label-field`
**Version bump:** minor — a new researcher-facing field and additive proto fields old clients ignore ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md), [`add-audit-scope`](../../../../.agents/skills/add-audit-scope/SKILL.md), [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`, `.cursor/rules/macos-client.mdc`, `.cursor/rules/swift-tests.mdc`
**Context:** [`../working-labels.md`](../working-labels.md) (§ Shape 2, § One rule); [`promote-graph-alignment.md`](../../../promote-graph-alignment.md) §3; working rules "Promote's label prompt reads the title rule", "A working label is one audited write for every kind", "The app calls a handle's label a research label", "A research label and a card label are separate inputs to the title rule"
**Planned:** 2026-12-04 against `main` @ `c17f9ce`
**Review:** [`S17-15-promote-label-field.review.md`](S17-15-promote-label-field.review.md) — fits with changes, all answered; 2 rounds; no open blocker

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

A researcher promoting a card that no record names (a census household, "the mother" on a baptism) can give the new record a research label on the Promote row, and Done saves it with the claims in one revision. The row offers the field exactly when the record it promotes to would otherwise be titled by its ref; the engine decides that with the title rule, so every kind gets the field with no per-kind branch.

**Why now.** S17-14 made the label editable on a page, but every record still arrives from Promote titled by its ref and must be opened to be named. Bar outcome 6 asks for the Promote field.

**What stays.** Promote's proposal, targets, captions, warnings, connection subrows, anchors and toast; the title rule (`core/conclusiontitle`); `canonicalentities.SetLabel`; the page header's editor.

## 2. User stories

**US-1.** As a researcher, when I promote a card no record names, I type a research label on its row so that the record arrives named.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | 1901 graph: organization card (card label "the Smith household", no `organization_name`) on New Organization | The row shows the field, empty, labelled "This organization has no organization name. Add a research label?" |
| AC-1.2 | AC-1.1, type `the Smith household`, Done | One revision files the claim and mints `ORG-…` with label `the Smith household`; the Organizations list titles it in italic |
| AC-1.3 | The same page: four persons with names, a Residence event with a type, 12 Mill Lane with a toponym | No field on those rows |
| AC-1.4 | Nameless person card on `PER-7KQ2M`, a record titled by its ref; type `Mother of James`, Done | The claim files and `PER-7KQ2M`'s label is `Mother of James` |
| AC-1.5 | AC-1.4's row: pick a record titled by its research label, then a named record, then Skip, then New | Field hidden, hidden, hidden, shown with `Mother of James` kept |
| AC-1.6 | A row with the field left empty, or holding `   `, Done | Promotes as today; no label is written |
| AC-1.7 | Type in a field, then Cancel or Back | The window's leave question asks, naming "1 Promote decision" |
| AC-1.8 | Event card with no `event_name`, no subject-role person, no type, no place, on New Event | Field: "This event has no name, people, type or place. Add a research label?" |

**US-2.** As the engine, Promote's proposal says which targets would leave a handle titled by its ref, and Done writes each label with the claims.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Propose: a nameless person row, a named person row, a nameless person row fixed onto a labelled handle | `new_titled_by_ref` true, false, true; the labelled handle is not in `titled_by_ref_handle_ids`; a ref-titled alternative is |
| AC-2.2 | Propose: an event card with a type and nothing else; an event card with nothing but a card label | `new_titled_by_ref` false; true (the card label is not the record's) |
| AC-2.3 | `SaveBatch` row New with label ` the Smith household ` | The minted handle's label is `the Smith household`, in the batch's changes |
| AC-2.4 | `SaveBatch` row joining a handle with no label, label `Mother of James` | Claim filed, then the handle's label set; one revision |
| AC-2.5 | `SaveBatch` row joining a handle that has label `X`, label `Y` | Claim filed; label stays `X`; no error |
| AC-2.6 | `SaveBatch` row Skip with label `Y` | `promote.invalid`; nothing written |

## 3. Scope

| In | Covered by |
| --- | --- |
| The engine's "titled by its ref" flag per row and target (D-1, D-2, D-3) | STEP-1, STEP-2, AC-2.1, AC-2.2 |
| The label in the Done batch, written in its revision (D-4) | STEP-3, STEP-4, AC-2.3 – AC-2.6 |
| Store, flow and model: the prompt, the draft, the batch label, unsaved work (D-5 – D-7) | STEP-5, STEP-6, AC-1.5, AC-1.6, AC-1.7 |
| The field on the row and its copy (PL-1 – PL-7, PL-W1) | STEP-7, AC-1.1 – AC-1.4, AC-1.8 |
| Docs | STEP-8 |

| Out | Home |
| --- | --- |
| A label on anchor rows | not planned — the record's page edits it (S17-14) |
| Prefilling the field from the card label | not planned (working-labels.md § Shape 2: starts empty) |
| A label on a bridge's minted association handle (`core/database/identityclaims/bridgefile.go`) | not planned — bridges are not rows |
| Event titles with the research label first | S17-19 |
| Merge's label choice | not planned (working-labels.md § Decided 1, with handle merge) |
| A field for a held search hit before its proposal returns | not planned — D-6: it shows once the proposal returns |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Title rule | `core/conclusiontitle/conclusiontitle.go` `Choose`, `Label`, `SourceRef` | Name, else trimmed label, else ref |
| Title Property per kind | `core/vocabkey/vocabkey.go` `TitleProperty`, `kindFacts` | person `name`, event `event_name`, place `toponym`, organization `organization_name` |
| Event matrix | `core/eventtitle/eventtitle.go` `Choose`, `Parts.Label`, `RuleRef`; `core/database/grapheventtitles/grapheventtitles.go` `FromStored(eg, propKey, terms)`; its one caller `api/ffi/handlers/event_titles.go` `ListEvidenceGraphEventTitles` builds both maps from `loadPropertyInfo` and `vocab.TermsByID()` | `FromStored` titles each Event Subject on a graph, filling `Parts.Label` with the card label (`subjects.label`). S17-19 splits that part from the research label |
| "Named" checks | `core/database/conclusionsummaries/compose.go` `keptName` (rank-1 kept row has `Name`), `keptText`, `keptTexts` (non-blank after trim); `core/database/observations/firsttext.go` `FirstText`; `grapheventtitles.FromStored` `usable` (text, `NameID` or term) and its `first` scan over `eg.Observations` | Four inline copies of "a value titles"; the graph side has one scan, for `name`, `event_name` and toponyms only |
| Graph read | `core/database/graphcache/evidence_graph.go` `EvidenceGraph` (`Subjects`, `Observations`: `PropertyID`, `Polarity`, `Scalar.Text`, `NameID`, `Name`); `graphfill.EvidenceGraph`; `graphcache.Vocabulary` `PropertyID`, `PropertiesByID`, `TermsByID` | What `Propose` already loads |
| Proposal | `core/database/promotealign/promotealign.go` `Propose`; `core/graphalign/types.go` `Row` (`HandleID` set for a placed or fixed row), `Row.Start` (empty for a fixed pair with no band) | No title facts |
| Propose handler | `api/ffi/handlers/promote_align.go` `proposalProto` | Reads summaries (`conclusionsummaries.ByIDs`, `Want`) for `Start().HandleID` and alternatives only; `Summaries.Row(kind,id)` gives `TitleSource()` |
| Wire | `api/proto/engine.proto` `PromoteGraphAlignmentRow` (last field 25), `ApplyPromoteGraphAlignmentRow` (fields 1–3, reserved 4–8) | No label, no prompt |
| Done write | `core/database/promote/batch.go` `BatchRow`, `SaveBatch`, `applyRow` (returns early, writing nothing, when the Subject is already on the target handle); `promote.go` `fileSubject` (`CreateInput{SubjectTypeID}` only; a join reads the handle through `joinTarget` and returns it), `Save` | Mints with no label |
| Label write | `core/database/canonicalentities/canonicalentities.go` `InsertTx` (trims `Label`), `SetLabel(tx, userID, entityID, label)` | Both exist (S17-14) |
| Apply handler | `api/ffi/handlers/promote_batch.go` `ApplyPromoteGraphAlignment` | Maps subject, target, entity |
| Swift types | `macos/App/Platform/GenealogyStore.swift` `CatalogPromoteGraphAlignmentFixed` (`subjectID`, `handleID`, `target`; used for proposal fixed rows and Done rows), `CatalogPromoteGraphAlignmentRow` | — |
| Store | `GoStore.swift` `proposePromoteGraphAlignment`, `mapFixed`, `applyPromoteGraphAlignment`; `FakeStore.swift` `promoteProposals`, `lastPromoteBatch`, `applyPromoteGraphAlignment` | — |
| Flow | `macos/App/Features/Promote/PromoteFlow.swift` `Row`, `makeRow` (an anchor branch; a decided row is kept whole; an undecided row is rebuilt), `merge`, `hold`, `batchRows`, `promotedRows`, `hasUnsavedDecisions` (`manual && !decidedRows.isEmpty`), `decidedRows` | No label |
| Model | `PromoteModel.swift` `unsavedEntry` (`dirty: flow.hasUnsavedDecisions`, `unsavedDecisions(count: decidedRows.count)`), `isSaving` | — |
| View | `PromoteView.swift` `PromoteAlignmentRow` (notes at `PromoteLayout.noteIndent`), `PromoteLayout.targetColumn(_:)` | — |
| Kind copy | `macos/App/Platform/L10n.swift` `L10n.PrimaryKindCopy` (`researchLabelSubtitle` precedent) | — |
| Tests | `core/database/promote/batch_test.go` (`newBatchFixture`, `f.save`); `core/database/evidencelayer/evidencelayertest` `Records` (`Person`, `Bare`, `Organization`, `Place`, `Birth`, `Labelled`, `Participation`); `api/ffi/handlers/promote_align_test.go` (`namedPersonOnNewSource`, `promoteInDir`, `soleGraphID`); `macos/ProvenenciaTests/PromoteFlowTests.swift` (`row(id:…)`, `proposal`), `PromoteModelTests.swift` | Patterns to copy |

**Precedent.** S17-07 added rows and a section to this page through the same flow and handler. S17-14's `SetLabel` is the write; call it, do not copy it.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | One predicate, `conclusiontitle.Names(hasName bool, text string) bool` *(new)*: a name value, or text that `Label` leaves non-blank. `keptName`, `keptText`, `keptTexts`, `observations.FirstText` and `FromStored`'s `usable` call it; each passes its own name test (`len(Name) > 0` for a summary row, `len(NameID) > 0` for a graph Observation) | One rule for "a value titles": the prompt cannot disagree with the title the record gets | A second inline check in `promotealign` |
| D-2 | A Subject **titles its handle** when `grapheventtitles.NamedSubjects` has it: its first positive Observation of `vocabkey.TitleProperty(kind)` passes `Names`, read by the scan `FromStored` already runs (a place through `FirstText`), or when it is an Event whose graph title, with the card label left out, is not `RuleRef`. The event part reads `grapheventtitles` as S17-19 lands it; the refresh on S17-19's landing names the exact call that titles an Event without its card label | Working rules "Promote's label prompt reads the title rule" and "A research label and a card label are separate inputs" | A per-kind table; reading `evidencelayer` values, whose text is `NormalizeForm`ed for matching, not trimmed for titles |
| D-3 | `promotealign.TitledByRef` owns the flag: New is flagged when the Subject does not title its handle; a handle is flagged when its summary's `TitleSource()` is `SourceRef` and the Subject does not. A handle with no summary is not flagged. Every non-anchor row is computed; the handler sends it | Engine owns the title rule; Swift draws what it is sent | Swift combining `title_source` with a subject bit |
| D-4 | `fileSubject` owns the label: a mint passes it to `CreateInput.Label`; a join calls `canonicalentities.SetLabel` with the entity `joinTarget` returned, only when that entity's label is blank and the row's is not. `applyRow` refuses a non-blank label on Skip (`ErrInvalid`). A row already on its handle writes nothing, label included. `SaveBatch` does not recheck the flag: `ErrStale` proves the catalog is as proposed | Working rule (Working labels) one write; never overwrite a label | Refusing a join onto a labelled handle — two rows on one handle would fail Done |
| D-5 | Done rows are `CatalogPromoteBatchRow { fixed: CatalogPromoteGraphAlignmentFixed; label: String }` *(new)*, as Go and proto split them (`promote.BatchRow`, `ApplyPromoteGraphAlignmentRow`); proposals keep the fixed type | The next Done field (`status`, `docs/ideas/provisional-identity-claims.md`) gets a slot | A Done-only field on the proposal's type |
| D-6 | A row's flag is rebuilt from every proposal, decided rows included; its typed label is carried on every merge, decided or not, whatever the target. The field shows when the row is not an anchor and its target is New with `titledByRef.new`, or a handle in `titledByRef.handles`; `.unset` and Skip never show it. A held search hit shows it once the next proposal returns | Every decision re-proposes; Done waits for it | Per-alternative flags only — a fixed low-band row has no start |
| D-7 | Typing a label sets `manual` and does not decide the row (no badge, not in `fixed(for:)`). `unsavedCount` counts rows decided or showing the field with a label `PVInlineDraft<String>.textDiffers` from empty; `hasUnsavedDecisions` is `manual && unsavedCount > 0` and the entry's count reads `unsavedCount`, copy unchanged. Swift sends the label as typed; the engine trims | S18-01 leave check; S17-14 D-2 (one normalizer) | A label that decides the row — it would pin the target |
| D-8 | Layout, copy and states are the agreed S17-D10 board's; the inventory is binding | Brief rule | — |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `conclusiontitle.Names(hasName bool, text string) bool` *(new)* | func | `keptName`, `keptTexts` inline checks | They call it (D-1) |
| `grapheventtitles.FromVocabulary(eg graphcache.EvidenceGraph, vocab graphcache.Vocabulary) []Title` *(new)* | func | the map building in `ListEvidenceGraphEventTitles` | The handler calls it instead; one converter |
| `promotealign.TitledByRef { New bool; Handles [][]byte }`, `TitledByRefRows(c *database.Catalog, graphID []byte, prop graphalign.Proposal, s conclusionsummaries.Summaries) (map[string]TitledByRef, error)`, *(new)* in `core/database/promotealign/titledbyref.go` | func | `conclusiontitle.Choose` | That takes a handle's facts; this predicts them from a Subject |
| `grapheventtitles.NamedSubjects(eg graphcache.EvidenceGraph, vocab graphcache.Vocabulary) map[string]bool` *(new)* | func | `FromStored`'s `first` scan | The scan moves into an unexported helper both call, and gains `organization_name`; one scan of a graph Subject's title value |
| `PromoteGraphAlignmentRow.new_titled_by_ref = 26`, `repeated string titled_by_ref_handle_ids = 27`; `ApplyPromoteGraphAlignmentRow.label = 9` *(new)* | proto | the row's `summary` | Additive |
| `promote.BatchRow.Label`; `applyRow(tx *database.Tx, userID, graphID []byte, row BatchRow)` and `fileSubject(tx *database.Tx, userID, subject, entityID []byte, label string)` *(new params)* | Go | `CreateInput.Label`; `SetLabel` takes `*database.Tx` and a user id | A `*sql.Tx` variant of `SetLabel` — a second write path |
| `CatalogPromoteGraphAlignmentRow.newTitledByRef: Bool = false`, `titledByRefHandleIDs: Set<String> = []`; `CatalogPromoteBatchRow` *(new)* | Swift | `CatalogPromoteGraphAlignmentFixed` | D-5 |
| `PromoteFlow.TitledByRef { new: Bool; handles: Set<String> }`, `Row.titledByRef`, `Row.label`, `Row.offersLabel`, `setLabel(subjectID:text:)`, `unsavedCount` *(new)*; `batchRows() -> [CatalogPromoteBatchRow]`; `PromoteModel.setLabel(subjectID:text:)` *(new)* | Swift | `Row.target`, `setTarget` | — |
| `L10n.PrimaryKindCopy.promoteLabelPrompt`, `L10n.Promote.labelPlaceholder` *(new)* | L10n | `researchLabelSubtitle` | Per-kind whole phrase |

**Builds on.** `conclusiontitle`, `vocabkey.TitleProperty`, `grapheventtitles`, `canonicalentities.SetLabel`, `CreateInput.Label`, the S18-01 leave entry, `PVField` + `PVInput`.
**Deletes.** The property-key and term map loops in `ListEvidenceGraphEventTitles` (replaced by `FromVocabulary`); the inline non-blank checks in `keptName`, `keptText`, `keptTexts`, `FirstText` and `FromStored`'s `usable` (replaced by `Names`).
**Next adds.** The provisional-claims `status` joins `CatalogPromoteBatchRow` and `BatchRow`. A later kind gets the field from `TitleProperty` and its copy line; a later generated-title kind from S17-19's shape.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| Field visibility follows the target | `PromoteAlignmentRow` | `offersLabel` reads `target` and `titledByRef`; hidden text kept (AC-1.5); anchors and unset rows never (D-6) |
| A handle merged or deleted after the proposal | `SaveBatch` | `ErrStale` before any write; `SetLabel` on a merged id is `ErrInvalid` |
| A row's flag after re-proposal | `PromoteFlow.makeRow` | Decided and undecided rows take the new flag and keep their label (D-6) |

### Scale

One graph per proposal: at most about 100 Subjects (the budget fixture behind `graphcache.maxWalkEdges`), 60 household graphs of 6 members each at the map's Scale. `TitledByRefRows` reads the graph and vocabulary from the graph cache `Propose` just filled (a hit), makes one pass over its Observations and one `FromVocabulary`; the handler's `Want` gains each row's placed handle, already read for most rows. Done adds one `SetLabel` per labelled join. No new list grows with catalog size.

### Edges

- **Assumptions.** A summary with no title value for a ref-titled handle stays ref-titled when a Subject with no title value joins it. A Subject's own positive value names the handle it files onto (one member's value is kept by the vote).
- **Neighbors.** A negative-polarity name names nothing. A person name Observation with any name blob names, as `keptName` counts it. An event with only a type names ("Unspecified baptism"). An event with only subject-role people names on the graph, but if those people are skipped the record has no subjects: then, with no type or place, it is ref-titled with no field (accepted, rare).
- **Removed inputs.** A held search hit's prompt is unknown until the proposal returns (Out row). Two rows joining one ref-titled handle each with a label: the first in batch order (`batchRows()` keeps page row order, the proposal's) writes; the second keeps none, as the duplicate warning already flags the pair.
- **Real data.** None — no table-driven rule beyond `kindFacts`, which T-1 runs for every primary kind.
- **Untrusted size.** None — one string per row from the app's own field.

### Schema

None — `canonical_entities.label` exists.

### Go core

| Package | Change |
| --- | --- |
| `conclusiontitle` | `Names` (D-1) |
| `conclusionsummaries`, `observations` | `keptName`, `keptText`, `keptTexts` and `FirstText` call `Names`; `FirstText` keeps its ref order |
| `grapheventtitles` | `NamedSubjects` and `FromStored` share one scan (Codebase fit); `usable` calls `Names`. `FromVocabulary` builds `FromStored`'s two maps from `PropertiesByID` (`Key`) and `TermsByID` (`Key`, `Origin`, `Label`) |
| `promotealign` | `titledbyref.go` (D-2, D-3): loads `graphfill.EvidenceGraph(c.Graph(), graphID)` and `c.Graph().Vocabulary()`; skips a row whose Subject is in the graph's `Members` (an accepted claim: an anchor); flags `row.HandleID` and each `Alternatives[i].HandleID` |
| `promote` | D-4 in `fileSubject` and `applyRow`, with the signatures in Codebase fit; `SaveBatch` passes its `tx` and `userID` through; `Save` passes `tx`, `userID` and `""` |

### FFI

`engine.proto`: the three fields, each commented. `proposalProto(c, graphID, prop)` *(new param, the request's graph id)* adds `r.HandleID` to `Want`, calls `promotealign.TitledByRefRows` and sets the two row fields (`database.UUIDString`). `ApplyPromoteGraphAlignment` maps `label`. `ListEvidenceGraphEventTitles` calls `FromVocabulary`. The two direct calls in `api/ffi/handlers/promote_align_test.go` pass their graph id; a hand-built proposal whose Subjects are not in the graph gets no flags. Regenerate with `./scripts/generate-proto.sh` (needs `protoc`, `protoc-gen-go`, `protoc-gen-swift`, as the README sets up).

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Field | `PVField(label: row.kind.descriptor.copy.promoteLabelPrompt)` over `PVInput(text:size: .sm, prompt: L10n.Promote.labelPlaceholder)` | `PromoteAlignmentRow` (gains `@Environment(\.pvWidthClass)`), under the row's grid line, before the Updated caption, at `noteIndent`, `maxWidth: PromoteLayout.targetColumn(widthClass)` | PL-1; `.disabled(model.isSaving)`; `.accessibilityIdentifier("promote.row.\(row.ref).label")` on the `PVInput` |
| Draft and batch | `PromoteFlow` | `PromoteFlow.swift` | D-5, D-6, D-7; `batchRows()` sends `row.label` when `offersLabel`, else `""`. A failed Done keeps rows, so typed text stays (PL-6) |
| Wire | `GoStore` maps the three fields; `FakeStore.applyPromoteGraphAlignment` takes `[CatalogPromoteBatchRow]`, keeps `lastPromoteBatch` as sent; its built proposals leave the new fields default | Platform | — |

Positions and states follow the frames `pl-1a`, `pl-1b`, `pl-2`, `pl-3`. Wide: no change (PL-W1).

### Strings

New, values from the brief, replaced by the agreed board's: `promote.labelPrompt.person` "This person has no name. Add a research label?"; `.event` "This event has no name, people, type or place. Add a research label?"; `.place` "This place has no toponym. Add a research label?"; `.organization` "This organization has no organization name. Add a research label?" (each a `PrimaryKindCopy.promoteLabelPrompt`); `promote.labelField.placeholder` "Research label". Changed copy: none; `promote.unsaved.decisions` now also counts labels.

## 7. Steps

**STEP-1 — One title predicate and the flag**
Files: `core/conclusiontitle/conclusiontitle.go`, `conclusiontitle_test.go`, `core/database/conclusionsummaries/compose.go`, `core/database/observations/firsttext.go`, `core/database/grapheventtitles/grapheventtitles.go`, `grapheventtitles_test.go`, `core/database/promotealign/titledbyref.go` *(new)*, `titledbyref_test.go` *(new)*.
Do: D-1, D-2, D-3 per Go core; T-0, T-1, T-2.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/...` passes.

**STEP-2 — Propose wire**
Files: `api/proto/engine.proto`, generated Go and Swift, `api/ffi/handlers/promote_align.go`, `promote_align_test.go`. Skill: `add-ffi-handler`.
Do: the two row fields, `proposalProto` and `ListEvidenceGraphEventTitles` per FFI; T-3.
Check: `CGO_ENABLED=1 go test -tags fts5 ./api/ffi/...` passes.

**STEP-3 — Label in the batch**
Files: `core/database/promote/batch.go`, `promote.go`, `batch_test.go`. Skill: `add-audit-scope`.
Do: D-4 per Go core; T-4.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/promote/...` passes.

**STEP-4 — Apply wire**
Files: `engine.proto`, generated code, `api/ffi/handlers/promote_batch.go`, `promote_batch_test.go`.
Do: `label = 9` and its mapping; T-5.
Check: `CGO_ENABLED=1 go test -tags fts5 ./api/ffi/...` passes, `TestEveryAuditedWriteReturnsEffects` included.

**STEP-5 — Store**
Files: `macos/App/Platform/GenealogyStore.swift`, `GoStore.swift`, `FakeStore.swift`.
Do: the fields, `CatalogPromoteBatchRow` and the apply signature per macOS and D-5; update the `lastPromoteBatch` reads in `PromoteModelTests`.
Check: the app target builds.

**STEP-6 — Flow and model**
Files: `PromoteFlow.swift`, `PromoteModel.swift`, `macos/ProvenenciaTests/PromoteFlowTests.swift`, `PromoteModelTests.swift`. Skill: `add-swift-test`.
Do: D-6, D-7; the model's `setLabel` forwards to the flow and never proposes; T-6, T-7.
Check: `xcodebuild test` runs both suites green.

**STEP-7 — The field**
Files: `PromoteView.swift`, `macos/App/Platform/L10n.swift`, `macos/App/Resources/Localizable.xcstrings`. Skills: `add-ui-component`, `add-localized-string`.
Do: the field and the keys per macOS and Strings.
Check: build; the manual check matches the frames at Regular and Wide.

**STEP-8 — Docs**
Files: `docs/promote-graph-alignment.md` §3 ("No claim fields" line: Promote asks for none, except a research label on a row whose record would be titled by its ref), `docs/conclusion-layer-data-model.md` (the `label` line gains: "A Promote row can name a handle it files, in the same Done (`promote.SaveBatch`)."), `../working-labels.md` (§ What's missing: Promote's mint passes the label and the field shipped in S17-15; the bridge mint in `bridgefile.go` stays label-less, since bridges are not rows), `completed.md`, `deployment-plan.md`, this plan, `design/`.
Check: `python3 scripts/check-plan-docs.py` passes.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log`. No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-0 | Go | `core/conclusiontitle/conclusiontitle_test.go` `TestNames` *(new)* | name → true; `" x "` → true; `"  "`, `""` → false | D-1 |
| T-1 | Go | `core/database/grapheventtitles/grapheventtitles_test.go` `TestNamedSubjects` *(new, table, `evidencelayertest.Records`)* | `Person(…,"Mary Smith")` names; `Bare(…,"person")` not; `Labelled(…,"person","the mother")` not; `Place(…,"Leeds")` names; `Bare` place not; `Organization(…,"the Smith household","","household")` not; `Organization(…,"","Smith household","")` names; `Birth` names; `Labelled(…,"event","the fire")` not; a name cited with `Polarity: observations.PolarityNegative` through `r.Cite` not; `Bare(…,"event")` not; every `vocabkey.PrimaryKinds()` kind has a case | D-2, AC-2.2, AC-1.8 |
| T-2 | Go | `titledbyref_test.go` `TestTitledByRefRows` *(new)* | nameless person row: New true; fixed onto a ref-titled handle (`promotetest.Save` of a bare person) → in `Handles`; onto a handle labelled by `canonicalentities.SetLabel` → not; named person → New false, `Handles` empty; an anchor row → absent | D-3, AC-2.1 |
| T-3 | Go | `promote_align_test.go` `TestProposeSendsTitledByRef` *(new)* | a bare person (`subjectstest.OfType`, no Observations) on a new Source, fixed onto a promoted bare person's handle (`promoteInDir`): the pair has no band, so `handle_id` is empty, and the handle is in `titled_by_ref_handle_ids`; `new_titled_by_ref` true. `newFoundRecordFixture`'s named incoming: false, empty | AC-2.1, D-6 |
| T-4 | Go | `batch_test.go` `TestSaveBatchWritesLabels` *(new, table)* | New + ` the Smith household ` → trimmed label on the minted handle, a Created change carrying it; join unlabelled + label → label set, Updated change, one revision; join labelled `X` + `Y` → `X`; two rows joining one unlabelled handle with `A` then `B` → `A`; `"  "` → no label; Skip + label → `ErrInvalid`, nothing written | AC-2.3, AC-2.4, AC-2.5, AC-2.6 |
| T-5 | Go | `promote_batch_test.go` `TestApplyPromoteGraphAlignment` *(extended)* | a New row with `label` → effects name the minted handle; the summary's `title_source` is label | AC-1.2 |
| T-6 | Swift | `PromoteFlowTests` `labelFieldFollowsTheTarget`, `labelSurvivesAProposal`, `batchSendsOnlyAShownLabel` *(new)*; `hasUnsavedDecisionsOnlyAfterAChange` *(extended)* | flag `new` + handles {e2}: New shows, e2 shows, e1 hides, Skip hides, unset hides, an anchor never, back to New keeps text; a decided and an undecided row each take a new proposal's flag and keep their text; typing does not decide the row; batch sends text for a shown field, `""` for a hidden one; a typed label alone makes `hasUnsavedDecisions` true | D-5, D-6, D-7, AC-1.5 |
| T-7 | Swift | `PromoteModelTests` `aTypedLabelIsUnsavedWork`, `doneSendsTheLabel` *(new)* | `setLabel` with text → `unsavedEntry` dirty, count 1, no proposal sent; `"  "` → clean; Done → `FakeStore.lastPromoteBatch` holds the label as typed | D-7, AC-1.6, AC-1.7 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `PromoteFlowTests`, `PromoteModelTests`, `TestEveryAuditedWriteReturnsEffects`, `promotealign` budget tests.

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
- [ ] Domain doc updated if a rule in docs/*.md changed: promote-graph-alignment.md §3; conclusion-layer-data-model.md label line; working-labels.md § What's missing
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. On a 1901 census graph with an unnamed household card, choose Promote all. The household row on New Organization shows the field; the named people, the Residence event and the named place show none. Type `the Smith household`, press Done. The Organizations list and the omnibar show *the Smith household* in italic (AC-1.1 – AC-1.3).
2. On a baptism graph, promote a nameless person card onto a ref-titled Person. Switch its target through a labelled record, a named record, Skip and New: the field hides and returns with its text. Done; the Person page header shows the label (AC-1.4, AC-1.5).
3. Type in a field and press Back: the leave question names "1 Promote decision" (AC-1.7).
4. Resize across 1600pt: nothing moves (PL-W1).

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| The prompt disagrees with the title the record then gets | T-2 against real summaries; T-5 reads `title_source` after Done |
| A per-kind branch creeps into the view | The view reads `offersLabel` and the descriptor's copy only |

**Stop and report if:**

- `grapheventtitles` reads the research label after S17-19, or offers no title with the card label left out (D-2 wrong).
- A Subject T-1 says titles gets a summary with `TitleSource()` `ref` after Done, or the reverse (D-1 or D-2 wrong).
- `canonicalentities.SetLabel` refuses a handle `applyRow` just joined.
- The board places the field anywhere but under the row, or needs a new kit component, a toast, or a per-kind control.
- The `promotealign` budget tests slow by more than 10% with `TitledByRefRows` in the handler.

## 12. Open questions

- The S17-D10 board is not drawn. When it is agreed, the Board line, Strings and §6 macOS take its frames and copy.
- S17-19 has not landed. When it lands, recheck D-2's event part against its `eventtitle.Parts` and `grapheventtitles` and name the call that leaves the card label out (plan-pr § Refresh); then the status moves to `Planned`.

## 13. PR

**Title:** S17-15 — Working label on Promote
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-17/prs/S17-15-promote-label-field.md`.
