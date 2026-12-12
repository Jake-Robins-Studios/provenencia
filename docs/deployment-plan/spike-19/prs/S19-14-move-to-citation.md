# S19-14 — Move to Citation

**Status:** Blocked — on board S19-D6
**Spike / slice:** Spike 19 · Slice 3 — Entry on the cards
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S19-D6](../design/S19-D6-move-to-citation.md), board not drawn yet
**Board:** — (not drawn). When agreed: the Evidence graph board, https://claude.ai/artifact/VTZV29RdLdoNapYLDiEEZd, section "Spike 19 · S19-D6", frames `mv-1` – `mv-4`; this line then records the board's decisions and § 6 macOS describes each frame in words
**Depends on:** S19-13 ([#1268](https://github.com/Jake-Robins-Studios/provenencia/pull/1268)), landed; S20-19 ([#1225](https://github.com/Jake-Robins-Studios/provenencia/pull/1225)), landed; S19-D6 (board)
**Blocks:** S19-16
**Branch:** `s19-14-move-to-citation`
**Version bump:** minor — a new action on the card: moving a saved row to another Citation ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md), [`use-catalog-session`](../../../../.agents/skills/use-catalog-session/SKILL.md), [`add-audit-scope`](../../../../.agents/skills/add-audit-scope/SKILL.md), [`add-depiction-value`](../../../../.agents/skills/add-depiction-value/SKILL.md), [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`, `.cursor/rules/macos-client.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/design-system-layers.mdc`
**Context:** [feature §3, the row's context menu](../evidence-entry-on-cards.md#the-rows-context-menu); [S19-13](S19-13-row-context-menu.md) (its **Landed** note); [canvas README, input mapping](../../../../macos/App/Features/GraphCanvas/README.md#input-mapping); working rules "A row's context menu holds Edit, Delete and Move to Citation…", "An Observation write patches its graph"
**Planned:** 2026-12-12 against `main` @ `a1597cb`
**Review:** [`S19-14-move-to-citation.review.md`](S19-14-move-to-citation.review.md)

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

A researcher who saved a row on the wrong Citation moves it to the right one. Right-click a saved row: the menu reads Edit, Move to Citation…, Delete…. Right-click a connection card's sentence: a menu with Move to Citation… alone. Either opens the Move sheet: an Artifact selector and a Citation selector on the row's own Artifact, its current Citation marked Current. Move points the row at the chosen Citation in one audited write, keeping its ID, its `OBS-` ref, its notes, the Identity Claims that pin it and a portrait it sets; a toast says what moved. Each row moves on its own: a connection's extra row moves alone, and its sentence (the connection's edge and type rows) moves alone (user, 2026-12-12).

**Why now.** Dogfood bar 6's second half. S19-16 removes the composer's Observation editing, after which a row on the wrong Citation could only be deleted and typed again, losing what points at it.

**What stays.** The card's look: a moved row stays where it was, since a card shows every Citation's rows unmarked. The Citations control's selected Citation (user, 2026-12-12). Edit and Delete… on the row menu. The connection card's own Edit Citation and Delete buttons.

## 2. User stories

**US-1.** As a researcher, when a row cites the wrong Citation, I move it to the right one and keep everything attached to it.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Right-click John Hale's Occupation row (OBS-4K8TD, on CIT-7K2QM) | The menu reads Edit, Move to Citation…, Delete… |
| AC-1.2 | Choose Move to Citation… | The Move sheet opens titled "Move to Citation", subtitle "Occupation, Farmer", on Artifact "1880 census, page 23", CIT-7K2QM marked Current, nothing chosen, Move off |
| AC-1.3 | Choose CIT-9P4RX, then Move | One `MoveObservation` write; the sheet closes; toast "Observation moved" / "OBS-4K8TD now cites CIT-9P4RX."; the card is unchanged, with no graph reload; the control's counts read CIT-7K2QM 11, CIT-9P4RX 5 |
| AC-1.4 | The moved row had a note and was pinned by an Identity Claim | Afterwards it has the same id and ref, the note, and the claim's pin |
| AC-1.5 | In the sheet, choose Artifact "Marriage register, 1861" | Its Citations are listed, nothing chosen; choosing CIT-3MD6Q turns Move on |
| AC-1.6 | Choose Artifact "Family Bible, flyleaf" (no Citations) | "No Citations on this Artifact yet." shows in place of the Citation selector; Move stays off |
| AC-1.7 | Cancel, or Escape | The sheet closes with no question; nothing is written |
| AC-1.8 | The write fails | The sheet stays open with the choice kept and the engine's message in a danger callout above the buttons |
| AC-1.9 | Right-click a marriage card's extra Date row, Move to Citation…, Move | Only the Date row moves; the sentence keeps its Citation |

**US-2.** As a researcher, when a connection was written on the wrong Citation, I move it.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Right-click the marriage card's sentence "John Hale married Mary Ward" (CRL-2HW8M) | The sentence shows as targeted; a menu opens with Move to Citation… alone |
| AC-2.2 | Choose it | The sheet's subtitle is the sentence, with the hint "Moves the connection. Its other rows stay on their own Citations." under the Citation selector |
| AC-2.3 | Choose CIT-3MD6Q, then Move | Both spouse rows and the type row move in one write; the extra Date row stays; toast "Connection moved" / "CRL-2HW8M now cites CIT-3MD6Q." |
| AC-2.4 | Right-click an uncited connection card's note | No menu opens |
| AC-2.5 | Click or double-click the sentence | The card is selected; nothing else happens, as before |

**US-3.** As a researcher, a picture stays on the page it was cut from.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | Move to Citation… on John Hale's Likeness row (cut from page 23 of the census image) | The Artifact selector is off on "1880 census, page 23", with the hint "A picture stays on its Artifact." |
| AC-3.2 | Choose a Citation on another page of that Artifact, then Move | Refused: the sheet stays with "A picture moves only to a Citation on its own page." |
| AC-3.3 | Choose a Citation on the same page, then Move | The Likeness moves; its picture is unchanged |

## 3. Scope

| In | Covered by |
| --- | --- |
| `MoveObservation` write, RPC, audit and effects; the sentence moves as one; the picture rule | STEP-1, STEP-2, AC-1.3, AC-1.4, AC-2.3, AC-3.2, AC-3.3 |
| The store method and the entry model's move, patching the graph | STEP-3, AC-1.3 |
| The canvas kit's secondary-click-only action | STEP-4, AC-2.5 |
| Move to Citation… on the row menu (MV-1); the sentence's menu (MV-2) | STEP-5, AC-1.1, AC-2.1, AC-2.4 |
| The Move sheet (MV-3 – MV-9, MV-W1) | STEP-6, AC-1.2, AC-1.5 – AC-1.8, AC-2.2, AC-3.1 |
| Docs | STEP-7 |

| Out | Home |
| --- | --- |
| Moving a row to another Evidence graph | not planned |
| New Citation from the sheet | not planned |
| Edit or Delete on the sentence's menu | not planned (user, 2026-12-12: the card's buttons do those) |
| Marking on the card which Citation a row cites | not planned |
| The row and sentence menus from the keyboard; their VoiceOver actions | S19-18, S19-19, S19-22 |
| Removing the composer's Observation edit | S19-16 |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Observation writes | `core/database/observations/write.go` `Update`, `Delete`, `isEdgeTx`, `getRowTx`; `update.go` `sqlUpdateObservation`, `observationUpdateChange` | The update matches `WHERE id = ? AND citation_id = ?` and never changes `citation_id`; edge rows are refused with `ErrEdgeLocked` |
| Graph and picture checks | `core/database/observations/observations.go` `requireSameGraph`, `sqlCitationGraph`, `ErrOtherGraph`; `depiction.go` `resolveDepiction`, `sqlCitationArtifactFile`; `core/locator/depiction.go` `ValidateDepictionRegion` | Run on insert and update against the row's own Citation only |
| Connection rows | `core/connectrules/connectrules.go` `IsConnectionFacet`, `IsEdgePair`; `core/database/deleteimpact/connection.go` `isConnectionFacet` | The sentence's rows (edges and the type term) are told apart by Property; no write moves them |
| Effects | `core/database/effects/registry.go` `"observations"`; `path.go` `readChangeColumn` | A change carrying `citation_id` Old and New scopes to both; nothing sends one yet |
| Values | `core/database/depictionvalues/depictionvalues.go` `LookupTx` | Reads a depiction's region |
| Errors | `core/apperr/apperr.go` `CodeObservations*`; `macos/App/Platform/L10n.swift` `L10n.Errors.observations*` and the `message(for:)` switch | No code for a picture off its page |
| FFI | `api/proto/engine.proto` `UpdateObservationRequest`, `METHOD_GET_OPEN_HREF = 133`; `api/ffi/dispatch.go`; `api/ffi/handlers/observations.go` `UpdateObservation`, `listedWritten` | No move RPC |
| Store | `macos/App/Platform/GenealogyStore.swift`, `GoStore.swift` `deleteObservation`, `FakeStore.swift` `deleteObservation`, `CoreInvoke.swift` `CoreMethod` | No move |
| Entry model | `macos/App/Features/Catalog/ObservationEntry/ObservationEntryModel.swift` `updateObservation`, `deleteObservation` | Each write applies `.wroteEvidenceGraph`; the patch replaces a row by id (`CatalogQueryPatch.evidenceGraphWrite()`) |
| Pointer | `macos/App/Features/GraphCanvas/GraphCanvasHitTarget.swift` `GraphCanvasActionTrigger`; `GraphCanvasPointerController.swift` `mouseDown`, `mouseUp`, `secondaryClick(gridPoint:viewPoint:)` | `.click` and `.doubleClick`; every action can be pressed and run by a click |
| Bridge card | `macos/App/Features/EvidenceGraph/EvidenceBridgeCard.swift` `actionTargets(for:availability:dragOffset:)`; `EvidenceBridgeCardLayout.swift` `body`, `editCitationHit`; `EvidenceCardView.swift` (bridge paint, `targeted:`) | The sentence (`body`) has no action; only extra rows paint as targeted |
| Row menu | `EvidenceRowMenu.swift` `EvidenceRowMenu`, `items(subjectID:observationID:run:)`, `targetedActionID(onCard:)`; `EvidenceSubjectCard.swift` `EvidenceRowAction`; `EvidenceGraphModel+CardActions.swift` `performCardAction`, `openRowMenu`, `performRowMenuAction`, `rowCitation(id:)`, `finishDelete`; `EvidenceGraphView.swift` `rowMenuItems` | Edit and Delete on saved rows only |
| Sheets | `EvidenceGraphSheet.swift` (`newTerm`, `rowValue`, `copy`, `width`, `canConfirm`, `isDirty`, `isRunning`, `identifierPrefix`); `EvidenceGraphView.swift` `.pvFormDialog`, `saveSheet()`; `EvidenceGraphModel+Sheets.swift` `confirmNewTerm`; `ObservationNewTermDraft.swift`; `EvidenceGraphNewTermForm.swift` | One sheet presenter; New term is the draft-with-error precedent |
| Citations | `EvidenceGraphCitationsModel.swift` `artifactRows`, `citationCount(for:)`, private `citationsKey(artifactID:)`, `listedCitationsHandle`, `warmShownCitations`; `EvidenceGraphCitationsControl.swift` `artifactSelect`, `EvidenceGraphArtifactMenuRow`; `macos/App/Platform/CitationLineDisplay.swift` `listed(_:)` | Lists are read for the shown Artifact only |
| Snapshot | `macos/App/Features/Workspace/Session/EvidenceGraphSnapshot.swift` `savedRow(_:onCard:)`, `bridge(id:)`; `EvidenceCitedPropertyMarks.extraObservations(of:)`; `GenealogyStore.swift` `CatalogConnectRule.sentencePropertyKeys` | A bridge's sentence rows are found by `rule.sentencePropertyKeys` |
| Tests | `core/database/observations/observations_test.go` `TestObservationsStayInOneGraph`; `api/ffi/handlers/citations_test.go` `TestUpdateObservation`; `write_effects_test.go` `TestEveryAuditedWriteReturnsEffects`; `macos/ProvenenciaTests/EvidenceGraphModelTests.swift` (S19-13's row menu tests); `GraphCanvasPointerHitTestingTests.swift` | Precedents |

**Precedent.** S19-13 ([#1268](https://github.com/Jake-Robins-Studios/provenencia/pull/1268)) for the menu, its action ids and the targeted paint. `UpdateObservation` in `api/ffi/handlers/observations.go` for the handler and its `listedWritten` reply. The New term sheet (`newTerm` case, `ObservationNewTermDraft`, `confirmNewTerm`) for a sheet with a draft and an error.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | One write, `observations.Move`, in its own file. A row that `connectrules.IsConnectionFacet` calls a connection row moves with every connection row of its Subject that cites the same Citation; any other row moves alone (user, 2026-12-12) | The engine owns which rows make a connection; the client names one row | The client listing ids — a second copy of the facet rule |
| D-2 | Checks, in one transaction: the target Citation exists (`ErrInvalid`); each moved row passes `requireSameGraph` against it, `edge` from `connectrules.IsEdgePair`; a depiction row needs the target's `artifact_id` to equal its current Citation's and its region to pass `locator.ValidateDepictionRegion` with the target's `locator_json`, else `ErrPictureOffPage` | Feature §3's three checks; same Artifact (user, 2026-12-12) | Checking the page in Swift (S19-12 Next adds: no client copy of Go's region check) |
| D-3 | A target equal to the row's Citation writes nothing and returns the rows with no changes | An unchanged write returns no changes, as `Update` | `ErrInvalid` |
| D-4 | Each moved row's change is one `rowchange` update whose only field is `citation_id` with Old and New. The effects registry is not edited: `readChangeColumn` already scopes both Citations' Source (`add-audit-scope`: "A row that moves between parents… scopes to both") | One rule for audit and caches | A registry entry for moves |
| D-5 | RPC `MoveObservation` (method 134) replies with the moved rows through `listedWritten(c, citationID, rows)` and `writeEffectsProto(wrote)`; Action `move_observation`. An error after the commit is S20-19's `writes.saved_not_read`, which `withProjectCatalog` makes | The `GraphRowsInReply` contract, so the graph patches | A reply with ids only — the app would reload the graph |
| D-6 | `ObservationEntryModel.moveObservation(id:toCitation:)` runs the store call in `session.saving` and applies `.wroteEvidenceGraph(graphId:writes: rows.map { .observation($0) })` | Working rule "An Observation write patches its graph" | `store.moveObservation` from the graph model — skips the patch |
| D-7 | The canvas kit gains `GraphCanvasActionTrigger.secondaryClick`: only `secondaryClick(gridPoint:viewPoint:)` reports it; a click or double-click on it selects the item as off any action, and `mouseDown` does not set it pressed | The kit stays content-agnostic; the sentence needs a target that clicks do not run | A `.doubleClick` sentence target ignored by the host — a double-click would run an action that does nothing |
| D-8 | A cited bridge card gets a sentence action, `EvidenceBridgeCard.sentenceActionID` = `"sentence"`, frame the layout's `body` rect, trigger `.secondaryClick`, appended before the pencil so the pencil wins where they overlap. An uncited card has none | The card's own hit map; AC-2.4 | — |
| D-9 | `EvidenceRowMenu` holds `target: EvidenceRowMenu.Target` (`.row(observationID:)` or `.sentence`) in place of `observationID`. A row's items are Edit, Move to Citation…, Delete…; the sentence's is Move to Citation…. Move's ids are `EvidenceRowAction.move` (`moveProperty.<id>`) and `EvidenceBridgeCard.moveSentenceActionID` (`moveSentence`), each a `performCardAction` case. `openRowMenu` opens the sentence menu on a cited bridge with sentence rows; `targetedActionID(onCard:)` gives `sentenceActionID` for it | S19-13's one action table and menu state | A second menu type for the sentence |
| D-10 | The sentence paints as targeted when `State.targetedActionID == sentenceActionID`: the kind's chip fill and the 2 pt inset ring around the `body` rect, as a row does and frame `cd-11` panel 3 draws | One targeted look | — |
| D-11 | The sheet is `EvidenceGraphSheet.moveRow(EvidenceMoveDraft)` through the graph's one `.pvFormDialog`, 520 pt unless the board says otherwise. The draft holds the row, its current Citation and Artifact, the chosen Artifact and Citation, picture and sentence flags, `error`, `isSaving`. `canConfirm`: a chosen Citation not the current one and no save running. `isDirty` is always false, so Cancel asks nothing (MV-9) | The New term precedent; nothing is typed | A sheet presenter of its own |
| D-12 | `beginMoveRow(observationID:subjectID:)` and `beginMoveSentence(subjectID:)` close an open row with no question (as Delete), find the row's Citation with `rowCitation(id:)` and open the sheet on its Artifact; the sentence sends its first sentence row's id (`rule.sentencePropertyKeys`). When the Citation cannot be found nothing opens, logged, as `selectRowCitation` | The row's Artifact is where the researcher starts; the lists are cached in practice | Opening on the shown Artifact — the wrong start after an Artifact switch |
| D-13 | The sheet reads other Artifacts' Citations through `EvidenceGraphCitationsModel.listedCitationsHandle(artifactID:)` and `warmCitations(artifactID:)`; the shown-Artifact members call them | One keyed read per Artifact, shared with the control | A second key or read |
| D-14 | `confirmMove()` keeps the sheet on failure with `L10n.Errors.message(for:)` in `draft.error`; on success it closes the sheet and posts the success toast. `CatalogSavedWithoutRow` counts as done, as `finishDelete` does. The selected Citation does not change (user, 2026-12-12) | The New term and delete precedents | — |
| D-15 | The toast ref: a row's `OBS-` ref; a sentence's bridge Subject ref (`placed.subject.ref`); the target's `CIT-` ref from the chosen listed Citation | The brief's copy | — |

**Rules this plan bends.** None. S19-13's D-2 (no menu on a bridge's sentence) and the working rule's "moves every row of a bridge together" changed with the user's answers (2026-12-12); the working rule, the map's scope entry and feature §3 were rewritten with this plan.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `core/database/observations/move.go` *(new)*: `func Move(tx *database.Tx, userID, id, citationID []byte) ([]Observation, []rowchange.Change, error)` | func | `Update` | `Update` rewrites values on a fixed Citation and refuses edges |
| `observations.ErrPictureOffPage` *(new)*, `apperr.CodeObservationsPictureOffPage = "observations.picture_off_page"` *(new)*, `KindUser` | error | `ErrOtherGraph` | Its message names the graph |
| `METHOD_MOVE_OBSERVATION = 134`, `MoveObservationRequest { project_dir, user_id, observation_id, citation_id }`, `MoveObservationResponse { repeated Observation observations; WriteEffects effects }` *(new)* | FFI | `UpdateObservationRequest` | Different inputs |
| `handlers.MoveObservation` *(new)* in `api/ffi/handlers/observations.go`; `ffi.MethodMoveObservation` *(new)* | func | `UpdateObservation` | — |
| `GenealogyStore.moveObservation(projectDir:userID:observationID:citationID:) async throws -> ([CatalogObservation], CatalogWriteEffects)` *(new)*; `GoStore`, `FakeStore` (`moveObservationError: Error?` *(new)*), `CoreMethod.moveObservation` *(new)* | func | `updateObservation` | — |
| `ObservationEntryModel.moveObservation(id:toCitation:) -> [CatalogObservation]` *(new)* | func | `updateObservation` | — |
| `GraphCanvasActionTrigger.secondaryClick` *(new)* | case | `.doubleClick` | — |
| `EvidenceBridgeCard.sentenceActionID`, `moveSentenceActionID` *(new)* | const | `editCitationActionID` | — |
| `EvidenceRowAction.move` = `"moveProperty"` *(new)*; `EvidenceSubjectCard.movePropertyActionID(observationID:)` *(new)* | case, func | `delete` | — |
| `EvidenceRowMenu.Target` *(new)* | enum | `observationID` | A sentence names no row |
| `EvidenceMoveDraft` *(new)*, `Features/EvidenceGraph/EvidenceMoveDraft.swift` | type | `ObservationNewTermDraft` | Other fields; nothing typed |
| `EvidenceGraphSheet.moveRow(EvidenceMoveDraft)` *(new)* | case | `newTerm` | — |
| `EvidenceGraphMoveForm` *(new)*, `Features/EvidenceGraph/EvidenceGraphMoveForm.swift` | view | `EvidenceGraphNewTermForm` | — |
| `EvidenceGraphModel.beginMoveRow(observationID:subjectID:)`, `beginMoveSentence(subjectID:)`, `confirmMove()` *(new)* | func | `beginDeleteObservation`, `confirmNewTerm` | — |
| `EvidenceGraphCitationsModel.listedCitationsHandle(artifactID:)`, `warmCitations(artifactID:)` *(new)* | func | `listedCitationsHandle`, `warmShownCitations` | Those take the shown Artifact; they now call these |
| Keys *(new)*: see Strings | key | `rowMenuEdit`, `toastObservationDeletedTitle` | New words |

**Builds on.** `writes.Run`, `listedWritten`, the effects registry, `withProjectCatalog`; the S19-13 menu and action table; `.pvFormDialog`; `PVSelect` with `EvidenceGraphArtifactMenuRow`; the session's `citationsByArtifact` reads.
**Deletes.** `EvidenceRowMenu.observationID` (replaced by `target`).
**Next adds.** S19-16 deletes the composer's Observation edit; the card is then the only editor. S19-19 lists `EvidenceRowMenu.items` as VoiceOver actions, the sentence's included.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| A moved row in the cached graph | `CatalogQueryPatch.evidenceGraphWrite()` | Replaces by id with the new `citationID`; T-9 |
| Counts after a move | `ReadCitations` by graph (`observations` effect) | Both Citations of the graph refresh |
| A row with an open menu or sheet moved or deleted elsewhere | `performRowMenuAction`; `confirmMove` | The menu item does nothing (S19-13 D-11); the write fails with `observations.invalid`, shown in the sheet |
| A connection's rows on two Citations | `Move` | Only the facets on the named row's Citation move (D-1); T-1 |

### Scale

At the map's Scale (110 Subjects, about 5 Citations on an Artifact): one write of up to three rows; the reply builds one graph's listed rows once (`listedWritten`, as every Observation write). The patch replaces rows; no reload. The sheet reads one `citationsByArtifact` list per Artifact chosen, cached by the session.

### Edges

- **Assumptions.** Connect writes a connection's facets on one Citation; `Move` keeps them together on it (T-1). `requireSameGraph` holds for every moved row against the target, so a value Subject in another graph refuses (T-1).
- **Neighbors.** A non-facet row on a bridge moves alone (T-1, AC-1.9). An edge row stays refused by `Update` and `Delete` (unchanged). A click on the sentence still selects (T-5).
- **Removed inputs.** None — the move deletes nothing; notes, claim evidence and the preferred likeness key on the Observation id (T-1).
- **Real data.** None — no table-driven rule.
- **Untrusted size.** None — a Subject has a handful of facet rows.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/database/observations` | `Move` (D-1 – D-4) in `move.go` *(new)*: `RequireUserID`; read the row (`getRowTx`, missing → `ErrInvalid`); the set (D-1, one query over the Subject's rows with type key, property key and origin, as `deleteimpact.listSubjectObs`); D-3; D-2's checks per row, the depiction's region from `depictionvalues.LookupTx`; `UPDATE observations SET citation_id = ? WHERE id = ?` per row; return the rows with the new `CitationID` and their changes |
| `core/apperr` | `CodeObservationsPictureOffPage` |

### FFI

`api/proto/engine.proto`: `METHOD_MOVE_OBSERVATION = 134`, the two messages in Codebase fit, after `DeleteObservationResponse`. Handler `MoveObservation` in `api/ffi/handlers/observations.go`, shaped as `UpdateObservation` without staging (`withProjectCatalog`). `dispatch.go` routes it. Regenerate with `./scripts/generate-proto.sh`.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Row and sentence menus (MV-1, MV-2) | `.pvActionMenu` | `EvidenceGraphView.rowMenuItems` | Item ids `evidenceGraph.rowMenu.move` *(new)*, `.edit`, `.delete` |
| Targeted sentence (MV-2) | painted | `EvidenceCardView` bridge paint | D-10 |
| Move sheet (MV-3) | `PVFormDialog` | `.pvFormDialog` in `EvidenceGraphView`; `saveSheet()` gains `.moveRow` | Prefix `evidenceGraph.moveRow` |
| Artifact selector (MV-4, MV-6) | `PVSelect` + `EvidenceGraphArtifactMenuRow` in `PVField(label:hint:)` | `EvidenceGraphMoveForm` | As `artifactSelect`; off for a picture row, with the hint |
| Citation selector (MV-5, MV-7) | `PVSelect` with two-line rows from `CitationLineDisplay.listed`, or the board's list | `EvidenceGraphMoveForm` | Current marked with `PVBadge` neutral; the sentence's hint on its `PVField` |
| Empty Artifact (MV-4) | `Text` with `L10n.EvidenceGraph.noCitations` | same | In place of the selector |
| Read failure | `PVCallout` danger, `citationsReadFailedTitle` | same | Move off |
| Refusal (MV-8) | `PVCallout` danger above the buttons | same | `draft.error` |
| Toast (MV-9) | `session.toasts` success | `confirmMove` | D-14, D-15 |

Frames in words: § 6 records them when the board is agreed. States: loading (selector off), empty, read failure, refusal. Accessibility: the kit's menu and select speak their items; the badge reads "Current".

### Strings

L10n keys *(new)*, all in `L10n.EvidenceGraph` unless named:

| Key | Text |
| --- | --- |
| `rowMenuMove` `evidenceGraph.rowMenu.move` | Move to Citation… |
| `moveTitle` | Move to Citation |
| `moveArtifactField`, `moveCitationField` | Artifact · Citation |
| `moveCurrent` | Current |
| `movePictureHint` | A picture stays on its Artifact. |
| `moveSentenceHint` | Moves the connection. Its other rows stay on their own Citations. |
| `moveConfirm` | Move |
| `toastObservationMovedTitle`, `toastConnectionMovedTitle` | Observation moved · Connection moved |
| `toastMovedBody(ref:citationRef:)` | %1$@ now cites %2$@. |
| `L10n.Errors.observationsPictureOffPage` `error.observations.picture_off_page` | A picture moves only to a Citation on its own page. |

Old-scope copy: the comment of `rowMenuEdit` and `rowMenuDelete` keep their words; `EvidenceRowMenu`'s doc ("Edit then Delete") becomes the three items.

## 7. Steps

**STEP-1 — The move write**
Files: `core/database/observations/move.go` *(new)*, `move_test.go` *(new)*, `observations.go` (`ErrPictureOffPage`), `core/apperr/apperr.go`. Skills: `add-audit-scope`, `add-depiction-value`.
Do: D-1 – D-4.
Check: T-1, T-2; `scripts/test.sh go ./core/database/observations ./core/database/effects` passes.

**STEP-2 — The RPC**
Files: `api/proto/engine.proto`, generated Go and Swift, `api/ffi/dispatch.go`, `api/ffi/handlers/observations.go`, `api/ffi/handlers/citations_test.go`. Skills: `add-ffi-handler`, `use-catalog-session`.
Do: D-5.
Check: T-3; `scripts/test.sh go ./api/ffi/...` passes, `TestEveryAuditedWriteReturnsEffects` included.

**STEP-3 — The store and the entry model**
Files: `macos/App/Platform/GenealogyStore.swift`, `GoStore.swift`, `FakeStore.swift`, `CoreInvoke.swift`, `L10n.swift` (the error), `Localizable.xcstrings`, `ObservationEntryModel.swift`. Skill: `add-localized-string`.
Do: D-6. `FakeStore.moveObservation` moves the row, or a bridge's sentence rows on its Citation by `sentencePropertyKeys`, records `moveObservation id=… citation=…`, and throws `moveObservationError` when set.
Check: T-9.

**STEP-4 — The kit's secondary-click-only action**
Files: `macos/App/Features/GraphCanvas/GraphCanvasHitTarget.swift`, `GraphCanvasPointerController.swift`, `README.md` (Input mapping row).
Do: D-7.
Check: T-4; `scripts/test.sh swift -only-testing:ProvenenciaTests/GraphCanvasPointerHitTestingTests` passes.

**STEP-5 — The menus**
Files: `EvidenceBridgeCard.swift`, `EvidenceSubjectCard.swift`, `EvidenceRowMenu.swift`, `EvidenceGraphModel+CardActions.swift`, `EvidenceGraphDocument.swift`, `EvidenceCardView.swift`, `EvidenceGraphView.swift`, `L10n.swift`, `Localizable.xcstrings`. Skill: `add-ui-component`.
Do: D-8 – D-10. `performRowMenuAction` takes the menu and checks its target: a row as now, the sentence by a cited bridge.
Check: T-5, T-6, T-7; S19-13's row menu tests updated to `target` and passing.

**STEP-6 — The Move sheet**
Files: `EvidenceMoveDraft.swift` *(new)*, `EvidenceGraphMoveForm.swift` *(new)*, `EvidenceGraphSheet.swift`, `EvidenceGraphModel+Sheets.swift`, `EvidenceGraphModel+CardActions.swift`, `EvidenceGraphView.swift`, `EvidenceGraphCitationsModel.swift`, `L10n.swift`, `Localizable.xcstrings`. Skills: `add-ui-component`, `add-localized-string`.
Do: D-11 – D-15, per the board's frames.
Check: T-8 – T-12; the sheet in the app matches `mv-2a`, `mv-2b`, `mv-3`.

**STEP-7 — Docs**
Files: `docs/deployment-plan/spike-19/deployment-plan.md` (map row), `docs/interpretation-layer-data-model.md` (one sentence where `requireSameGraph` is described: a move is checked the same way), `macos/App/Features/GraphCanvas/README.md`, `completed.md`, this plan, `design/README.md` and the brief (to `design/archive/`).
Do: per the Definition of done.
Check: links resolve; `scripts/lint.sh` prints lint: PASS.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log`. No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/database/observations/move_test.go` `TestMove` *(new)*, table-driven | a text row with a note and an Identity Claim pin → same id and ref, new `citation_id`, note and pin kept, one change with `citation_id` Old/New; a marriage's spouse row → both spouse rows and the type row move, the Date row stays; the Date row → it alone; a Citation of another graph → `ErrOtherGraph`, nothing written; an unknown Citation → `ErrInvalid`; the same Citation → no changes; facets on two Citations → only the named row's Citation's move | D-1 – D-4, AC-1.4, AC-1.9, AC-2.3 |
| T-2 | Go | same · `TestMovePicture` *(new)* | a depiction on page 3 → a Citation on page 3 of the same Artifact moves; page 4 → `ErrPictureOffPage`; another Artifact, page 3 → `ErrPictureOffPage` | D-2, AC-3.2, AC-3.3 |
| T-3 | Go | `api/ffi/handlers/citations_test.go` `TestMoveObservation` *(new)*, `runRPC` | a move → the moved row in `observations` with the new `citation_id`, effects naming the graph in `patched_evidence_graphs`; a picture refusal → error code `observations.picture_off_page`; bad proto → error | D-5 |
| T-4 | Swift | `GraphCanvasPointerHitTestingTests.swift` `secondaryClickActionOnlyReportsASecondaryClick` *(new)* | a `.secondaryClick` action: a click → `onSelect`, no `onItemAction`; a double-click → the same; a secondary click → reported with its id; never pressed | D-7, AC-2.5 |
| T-5 | Swift | `EvidenceGraphModelTests.swift` `sentenceMenuOpensOnACitedBridge` *(new)* | secondary click on a cited bridge's `sentence` → `rowMenu` target `.sentence`; on an uncited bridge → nil | D-8, D-9, AC-2.1, AC-2.4 |
| T-6 | Swift | same · `rowMenuItemsIncludeMove` *(new)* | a row → Edit, Move to Citation…, Delete…, Move running `movePropertyActionID`; a sentence → Move to Citation… alone, running `moveSentenceActionID` | D-9, AC-1.1 |
| T-7 | Swift | same · `sentenceMenuTargetsTheSentence` *(new)* | `targetedActionID(onCard:)` → `sentenceActionID` on its card, nil on another | D-9, D-10 |
| T-8 | Swift | same · `beginMoveOpensOnTheRowsArtifact` *(new)* | a text row on CIT-A of Artifact 1 → `.moveRow` with Artifact 1, current CIT-A, nothing chosen, `canConfirm` false; choosing CIT-A keeps it false, CIT-B true; a likeness → picture flag; the sentence → sentence flag, its first sentence row's id; an open row closes first | D-11, D-12, AC-1.2, AC-2.2, AC-3.1 |
| T-9 | Swift | same · `confirmMoveMovesAndToasts` *(new)* | confirm → `moveObservation id=… citation=CIT-B` once; the cached graph's row cites CIT-B; sheet nil; one success toast "OBS-… now cites CIT-B."; the selected Citation unchanged | D-6, D-14, D-15, AC-1.3 |
| T-10 | Swift | same · `confirmMoveFailureKeepsTheSheet` *(new)* | `moveObservationError` set → sheet kept with the choice, `draft.error` the message, `isSaving` false | D-14, AC-1.8, AC-3.2 |
| T-11 | Swift | same · `moveSheetAsksNothingOnCancel` *(new)* | `.moveRow(...).isDirty(row:)` → false with a Citation chosen | D-11, AC-1.7 |
| T-12 | Swift | `EvidenceGraphCitationsTests.swift` `listsAnyArtifactsCitations` *(new)* | `listedCitationsHandle(artifactID:)` for a second Artifact after `warmCitations(artifactID:)` → its rows; the shown members unchanged | D-13, AC-1.5 |

The targeted sentence, the sheet's look, the empty Artifact line and the hints are manual checks.

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `EvidenceGraphModelTests` (S19-13's row menu tests), `GraphCanvasPointerHitTestingTests`, `TestEveryAuditedWriteReturnsEffects`, `TestResolversCoverEveryEntityType`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (go-perf runs when the branch changes `api/`, `core/` (`core/version.go` aside), `go.mod`, `go.sum`, or the scripts the perf run goes through (`scripts/perf.sh`, `scripts/perf-report.py`, `scripts/test.sh`, `scripts/lib/checks.sh`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] UI matches the brief inventory and frames mv-1 – mv-4; no new kit primitive
- [ ] Version bump minor (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to spike-19/design/archive/ and spike-19/design/README.md updated
- [ ] Domain doc updated: interpretation-layer-data-model.md (a move passes requireSameGraph)
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

Use the 110-Subject Source's graph, at Regular and at Wide, light and dark. Give a row a note and pin it from an Identity Claim first.

1. Right-click a text row: Edit, Move to Citation…, Delete… (AC-1.1). Move to Citation…: the sheet as frame `mv-2a` (AC-1.2).
2. Choose another Citation, Move: the toast; the card unchanged with no reload flash; the control's counts change. Open the Person's claim: the pin is there; the note is there (AC-1.3, AC-1.4).
3. In the sheet, switch Artifact; choose one with no Citations (AC-1.5, AC-1.6). Cancel and Escape (AC-1.7).
4. On a marriage card: right-click the sentence, which shows targeted as `cd-11` panel 3, and the one-item menu (AC-2.1); move it; the Date row stays (AC-2.3). Move the Date row alone (AC-1.9). Click and double-click the sentence: it only selects (AC-2.5). An uncited connection card: no menu (AC-2.4).
5. On a Likeness row: the Artifact selector is off with its hint (AC-3.1); a Citation on another page is refused in the sheet (AC-3.2); one on the same page moves (AC-3.3).

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| The sentence target swallows the pencil or the card's drag | D-8 orders the pencil last; T-4 holds that a click selects; manual check 4 drags the card from its sentence |
| The patch leaves a moved row under its old Citation in a per-Citation read | The `observations` effect names `ReadCitations` by graph; T-9 and manual check 2 |
| A connection's facets were written on two Citations | D-1 moves those on the named row's Citation; T-1 |

**Stop and report if:**

- A change carrying `citation_id` Old and New does not scope both Citations' Source in `effects` (D-4).
- `listedWritten` does not return a moved row under its new Citation (D-5).
- `.pvActionMenu` cannot show a one-item menu, or `PVSelect` cannot show the two-line Citation row without a kit change.
- The agreed board draws something this plan's Decisions forbid (a sentence menu with Edit or Delete, a choosable Artifact on a picture row).

## 12. Open questions

None. The board (S19-D6) is not agreed: status stays `Blocked — on board S19-D6` until it is; then the **Board** line and § 6 macOS take its decisions and frames in words.

## 13. PR

**Title:** S19-14 — Move to Citation
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-19/prs/S19-14-move-to-citation.md`.
