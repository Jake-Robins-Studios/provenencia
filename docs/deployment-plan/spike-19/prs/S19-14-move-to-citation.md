# S19-14 — Move to Citation

**Status:** Landed in #1275 (2026-12-11)
**Spike / slice:** Spike 19 · Slice 3 — Entry on the cards
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S19-D6](../design/archive/S19-D6-move-to-citation.md), board drawn 2026-12-12
**Board:** the Evidence graph board, https://claude.ai/artifact/VTZV29RdLdoNapYLDiEEZd, file `Sheets`, section "Move to Citation", frames `mv-1` – `mv-4` (2026-12-12). Its decisions: the sheet is 480 pt wide and keeps that width at Wide (no Wide frame: the canvas behind shows more cards); the Artifact selector is the Citations control's switcher; the Citation selector closed reads ref and label; hints are the field's help text, not a Callout; an empty Artifact shows the control's line in a dashed box. § 6 macOS describes each frame
**Depends on:** S19-13 ([#1268](https://github.com/Jake-Robins-Studios/provenencia/pull/1268)), landed; S20-19 ([#1225](https://github.com/Jake-Robins-Studios/provenencia/pull/1225)), landed; S19-D6 (board drawn)
**Blocks:** S19-16
**Branch:** `s19-14-move-to-citation`
**Version bump:** minor — a new action on the card: moving a saved row to another Citation ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md), [`use-catalog-session`](../../../../.agents/skills/use-catalog-session/SKILL.md), [`add-audit-scope`](../../../../.agents/skills/add-audit-scope/SKILL.md), [`add-depiction-value`](../../../../.agents/skills/add-depiction-value/SKILL.md), [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`, `.cursor/rules/macos-client.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/design-system-layers.mdc`
**Context:** [feature §3, the row's context menu](../evidence-entry-on-cards.md#the-rows-context-menu); [S19-13](S19-13-row-context-menu.md) (its **Landed** note); [canvas README, input mapping](../../../../macos/App/Features/GraphCanvas/README.md#input-mapping); working rules "A row's context menu holds Edit, Delete and Move to Citation…", "An Observation write patches its graph"
**Planned:** 2026-12-12 against `main` @ `a1597cb`
**Review:** [`S19-14-move-to-citation.review.md`](S19-14-move-to-citation.review.md) — Fits with changes, all answered — Ready with changes, all answered (2 rounds)

**Landed:** `main` was 0.84.2, so the bump is 0.84.2 to 0.85.0. Differences from the plan: `observations.Move` is checked per row by `checkMove` and the set by `moveSet`; the sheet's draft also holds the moved ref (`EvidenceMoveDraft.ref`) and `choosesArtifact`; `beginMoveRow`, `beginMoveSentence` and `performCardAction`'s Move cases are async (`Task { await … }`), as the delete's are; `performRowMenuAction(menu:actionID:)` and `EvidenceRowMenu.items(target:run:)` take the menu and its target, and `hasSentence(subjectID:)` is the one test of a sentence's rows; the control keeps a private `artifactSelect(_:iconOnly:)` that builds `EvidenceGraphArtifactSelect` (which also takes `citationCount`, `projectDir` and `closedHelp`); `locatorWords(_:)` and `closedLabel(_:)` take the listed Citation; the composer's `menuRowReadsOwnPage` test moved to `CitationLineDisplayTests.locatorWordsReadOwnPage`; T-1 pins a row's note and ids but no Identity Claim (`identity_claim_evidence` was dropped in migration `000058`, so no claim pin exists), and its connection is an organization membership (the relationship type binds no Date Property); `moveSet` expands any connection facet named, its type row included (review, CON-1); the Citation menu row's strings live in `L10n.CitationMenuRow`; the Citation selector shows an empty field with nothing chosen; a right-clicked sentence paints no targeted look, superseding D-13's fill and ring (user, 2026-12-12, manual check).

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
| Move to Citation… on the row menu (MV-1); the sentence's menu (MV-2); Edit Citation on the connection's own Citation | STEP-5, AC-1.1, AC-2.1, AC-2.4 |
| The Artifact select and the Citation menu row in shared homes | STEP-6 |
| The Move sheet (MV-3 – MV-9, MV-W1) | STEP-7, AC-1.2, AC-1.5 – AC-1.8, AC-2.2, AC-3.1 |
| Docs | STEP-8 |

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
| Observation writes | `core/database/observations/write.go` `Update`, `Delete`, `isEdgeTx`, `getRowTx`; `update.go` `sqlUpdateObservation`, `observationUpdateChange` | The update matches `WHERE id = ? AND citation_id = ?` and never changes `citation_id`; the change builder has no `citation_id` case; edge rows are refused with `ErrEdgeLocked` |
| Graph check | `core/database/observations/observations.go` `requireSameGraph`, `sqlCitationGraph`, `ErrOtherGraph`; `insertOne` (edge from `connectrules.Edge`) | Run on insert and update against the row's own Citation |
| Depiction check | `core/database/observations/depiction.go` `resolveDepiction`, `sqlCitationArtifactFile` (`a.file_id, c.locator_json`); `core/locator/depiction.go` `ValidateDepictionRegion`; `core/database/depictionvalues/depictionvalues.go` `LookupTx` | The Citation read and the region check live inside `resolveDepiction`; a mismatch returns `locator.ErrInvalid` (`observations_test.go` "region on another page") |
| Connection rows | `core/database/deleteimpact/connection.go` `sqlSubjectObservations`, `listSubjectObs`, `isConnectionFacet`, `subjectObsRow`; `facets.go` `releaseConnectionFacets` | deleteimpact's one listing of a Subject's connection rows (edges and type term); private, no `citation_id` |
| Effects | `core/database/effects/registry.go` `"observations"`; `path.go` `readChangeColumn` | A change carrying `citation_id` Old and New scopes to both; nothing sends one yet |
| Errors | `core/apperr/apperr.go` `CodeObservations*`; `macos/App/Platform/L10n.swift` `L10n.Errors.observationsOtherGraph` and the `message(for:)` switch | No code for a picture off its page |
| FFI | `api/proto/engine.proto` `DeleteObservationResponse`, `METHOD_GET_OPEN_HREF = 133`; `api/ffi/dispatch.go`; `api/ffi/handlers/observations.go` `UpdateObservation`, `listedWritten`; `write_effects_test.go` `TestSavedWriteIsNeverReportedFailed` (`len(rows) != 28`) | No move RPC |
| Store | `macos/App/Platform/GenealogyStore.swift`, `GoStore.swift` `deleteObservation`, `FakeStore.swift` `updateObservation` (`script.enter`), `CoreInvoke.swift` `CoreMethod` | No move |
| Entry model | `macos/App/Features/Catalog/ObservationEntry/ObservationEntryModel.swift` `updateObservation` | Each write applies `.wroteEvidenceGraph`; the patch replaces a row by id (`CatalogQueryPatch.evidenceGraphWrite()`) |
| Pointer | `macos/App/Features/GraphCanvas/GraphCanvasHitTarget.swift` `GraphCanvasActionTrigger`, `GraphCanvasPointerHitTesting.action(at:in:)`; `GraphCanvasPointerController.swift` `mouseDown`, `mouseUp`, `updateHoveredAction(at:)`, `secondaryClick(gridPoint:viewPoint:)` | Every action can be hovered, pressed and run by a click |
| Bridge card | `macos/App/Features/EvidenceGraph/EvidenceBridgeCard.swift` `actionTargets(for:availability:dragOffset:)`; `EvidenceBridgeCardLayout.swift` `body`, `editCitationHit`; `EvidenceCardView.swift` (bridge paint, `targeted:`) | The sentence (`body`) has no action |
| Sentence rows | `EvidenceCitedPropertyMarks.swift` `extraObservations(of:)`; `EvidenceGraphLocations.swift` `composerLocationForBridgeCitation(subjectID:)` | Extra rows are split off by `rule.sentencePropertyKeys`; Edit Citation takes `bridge.observations.first`, which sorts by Property label, so after a Date row moves alone it opens the Date's Citation |
| Row menu | `EvidenceRowMenu.swift` `EvidenceRowMenu` (`observationID`), `items(subjectID:observationID:run:)`, `targetedActionID(onCard:)`; `EvidenceSubjectCard.swift` `EvidenceRowAction`; `EvidenceGraphModel+CardActions.swift` `performCardAction`, `openRowMenu`, `performRowMenuAction(subjectID:observationID:actionID:)`, `rowCitation(id:)`, `finishDelete`; `EvidenceGraphView.swift` `rowMenuItems` | Edit and Delete on saved rows only |
| Sheets | `EvidenceGraphSheet.swift` (`form`, `badgeKind`, `canConfirm`, `copy`, `isRunning`, `isDirty`, `identifierPrefix`, `width`); `EvidenceGraphModel+Sheets.swift` `cancelSheet`, `cancelNewTerm`, `confirmNewTerm`; `EvidenceGraphView.swift` `.pvFormDialog`, `saveSheet()`; `ObservationNewTermDraft.swift`; `EvidenceGraphNewTermForm.swift` | One sheet presenter; New term is the draft-with-error precedent |
| Selectors | `EvidenceGraphCitationsControl.swift` private `artifactSelect(_:iconOnly:)`, `EvidenceGraphArtifactMenuRow`; `macos/App/Features/CitationComposer/CitationComposerEvidenceColumn.swift` `CitationStepMenuRow`; `CitationComposerModel+Authoring.swift` `citationStepLabel(for:)`; `macos/App/Platform/CitationLineDisplay.swift` | The Artifact select's setup is private to the control; the Citation menu row and its closed label are the composer's |
| Citations | `EvidenceGraphCitationsModel.swift` `listedCitationsHandle`, `warmShownCitations`, private `citationsKey(artifactID:)` | Lists are read for the shown Artifact only |
| Tests | `core/database/observations/observations_test.go` (fixtures with `subjectvocabtest.Install` and `connect.CreateCitedBridge`); `api/ffi/handlers/citations_test.go` `TestUpdateObservation`, `likenessFixture`; `macos/ProvenenciaTests/EvidenceGraphModelTests.swift` (S19-13's row menu tests read `rowMenu?.observationID`); `GraphCanvasPointerHitTestingTests.swift` | Precedents |

**Precedent.** S19-13 ([#1268](https://github.com/Jake-Robins-Studios/provenencia/pull/1268)) for the menu, its action ids and the targeted paint. `UpdateObservation` for the handler and its `listedWritten` reply. The New term sheet for a sheet with a draft and an error.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | One write, `observations.Move`. A connection row moves with every connection row of its Subject on the same Citation, read through deleteimpact's one listing, now exported as `SubjectConnectionFacets`; any other row moves alone (user, 2026-12-12) | One engine listing of a connection's rows | A second query in `observations` |
| D-2 | Each moved row passes `requireSameGraph` against the target, `edge` from `isEdgeTx` as Insert, Update and Delete take it. A target that does not exist is `ErrInvalid` | One edge test per package | `connectrules.IsEdgePair` beside `Edge` |
| D-3 | A depiction row is checked through `depictionCitationTx`, the Citation read and region check split out of `resolveDepiction`. Move refuses with `ErrPictureOffPage` when the target's Artifact differs (user, 2026-12-12) or the check fails: the region passed on its own Citation, so a failure is the target's page. The current Artifact comes from `depictionCitationTx` on the row's own Citation. Only `locator.ErrInvalid` maps; a target with no file stays `ErrInvalid`. Insert and Update keep the locator's error | One check; the move's refusal speaks of pages | A Swift page check (S19-12: no client copy of Go's region check) |
| D-4 | A target equal to the row's Citation writes nothing and returns the rows with no changes | As `Update`'s unchanged row | `ErrInvalid` |
| D-5 | Each moved row's change comes from `observationUpdateChange(prev, next)`, which gains the `citation_id` case; the effects registry is not edited (§4 Effects) | One change builder | A hand-built change |
| D-6 | The handler replies with the moved rows through `listedWritten` on the target Citation; an error after the commit is S20-19's `writes.saved_not_read` | The `GraphRowsInReply` contract | Ids only — the graph would reload |
| D-7 | `ObservationEntryModel.moveObservation(id:toCitation:)` runs the call in `session.saving` and applies `.wroteEvidenceGraph` with the returned rows | Working rule "An Observation write patches its graph" | The graph model calling the store |
| D-8 | `FakeStore.moveObservation` calls `script.enter(CoreMethod.moveObservation, …)` first and returns the named row with the new `citationID` and `nextWriteEffects`; `CoreMethod.moveObservation` joins `FakeStore.script`'s `wired` set. It does not expand a sentence or edit `observationsByGraph` | `.cursor/rules/swift-tests.mdc`: no engine rule in the fake, scripted failures | A `moveObservationError` var |
| D-9 | `GraphCanvasActionTrigger.secondaryClick`: only `secondaryClick(gridPoint:viewPoint:)` finds such an action. `mouseDown`, `mouseUp` and `updateHoveredAction(at:)` use `GraphCanvasPointerHitTesting.clickableAction(at:in:)`, which skips it, so it is never pressed, run, hovered or given help | The kit stays content-agnostic; the sentence's clicks select as before | A `.doubleClick` target the host ignores |
| D-10 | A cited bridge card has a sentence action, `EvidenceBridgeCard.sentenceActionID`, frame the layout's `body` rect, trigger `.secondaryClick`, appended before the pencil so the pencil wins | AC-2.4; the card's own hit map | — |
| D-11 | A bridge's sentence rows are `EvidenceCitedPropertyMarks.sentenceObservations(of:)`, the complement of `extraObservations(of:)`, in snapshot order. It is empty while `placed.rule` is nil. The sentence's Move and `composerLocationForBridgeCitation` take its first row. A bridge with none opens no menu | One client split; Edit Citation stays on the connection's Citation after an extra row moves | `bridge.observations.first` |
| D-12 | `EvidenceRowMenu` holds `target: Target` (`.row(observationID:)`, `.sentence`), Equatable. A row's items are Edit, Move to Citation…, Delete…; the sentence's is Move to Citation…. Move's ids are `EvidenceRowAction.move` and `EvidenceBridgeCard.moveSentenceActionID`, each a `performCardAction` case placed before its edit default; `EvidenceRowAction.parse` loops over `.move` too; `openRowMenu` gains a `sentenceActionID` branch. `performRowMenuAction(menu:actionID:)` checks the target is still there: the row through `savedRow(_:onCard:)`, the sentence through a non-empty `sentenceObservations` | S19-13's one action table and menu state | A second menu type |
| D-13 | The targeted sentence paints `PVColor.surfaceHover` under the body text and the 2 pt inset ring around `body`, as a bridge row does. A right-click on the pencil opens nothing (`cd-11` panel 3) | One targeted look | — |
| D-14 | The sheet is `EvidenceGraphSheet.moveRow(EvidenceMoveDraft)` through the one `.pvFormDialog`. The draft holds the Observation id sent, `moving` (`.row`, `.picture`, `.sentence`), the subtitle fixed at open, the current Citation and Artifact, the chosen Artifact and Citation, `error`, `isSaving`. `canConfirm`: a chosen Citation not the current one, no save running. `isDirty` is false (MV-9). `form` and `badgeKind` are nil; `isRunning` is `isSaving`; `cancelSheet` calls `cancelMove()`, which closes unless saving. The draft also holds the moved ref (`OBS-` or the bridge's) for the toast. The form calls `chooseMoveArtifact(_:)` (clears the chosen Citation, `warmCitations`) and `chooseMoveCitation(_:)`; the target's `CIT-` ref comes from its listed row. The Citation selector takes focus on open (MV-3) | The New term precedent | Two flags, which allow a picture sentence |
| D-15 | `beginMoveRow(observationID:subjectID:)` and `beginMoveSentence(subjectID:)` close an open row with no question, read the row's Citation through `rowCitation(id:)` and open the sheet at once on its Artifact; the subtitle is `EvidenceCardRowLayout.spoken(for:orders:)` or `EvidenceBridgeEdgeSummary.sentence(for:in:orders:)`. A Citation that cannot be found opens nothing, logged, as `selectRowCitation` | The researcher starts where the row is | Opening on the shown Artifact |
| D-16 | The sheet reads any Artifact's Citations through `EvidenceGraphCitationsModel.listedCitationsHandle(artifactID:)` and `warmCitations(artifactID:)`; the shown-Artifact members stay and call them. `rereadCitations(artifactID:)` backs the read-failure callout's retry, and `readCitationsAgain` calls it. Citations list in the order the control lists them. The Citation selector is off while its list loads | One keyed read per Artifact | A second key |
| D-17 | The Artifact selector is `EvidenceGraphArtifactSelect`, extracted from the control's `artifactSelect`, which then uses it; it takes the rows, a selection binding, `iconOnly`, `isDisabled` and an accessibility id (`evidenceGraph.move.artifactSelect` in the sheet); `closedHelp` stays the control's. The Citation selector is `PVSelect` with `PVCitationMenuRow`, the composer's `CitationStepMenuRow` promoted to a Recipe (two features call it; `add-ui-component`) with an optional trailing badge and its locator words from `CitationLineDisplay.locatorWords(_:)`, and its closed label `CitationLineDisplay.closedLabel(_:)`, from `citationStepLabel(for:)`'s listed branch, which then calls it | One Artifact menu and one Citation menu row in the app | Copies of each |
| D-18 | `confirmMove()` keeps the sheet on failure with `L10n.Errors.message(for:)` in `draft.error`; on success it closes the sheet and posts the toast: `toastObservationMovedTitle` or, for `.sentence`, `toastConnectionMovedTitle`, with the row's `OBS-` ref or the bridge Subject's ref and the target's `CIT-` ref. `CatalogSavedWithoutRow` counts as done. The selected Citation does not change (user, 2026-12-12) | The New term and delete precedents | — |

**Rules this plan bends.** None. S19-13's D-2 (no menu on a bridge's sentence) and the working rule's "moves every row of a bridge together" changed with the user's answers (2026-12-12); the working rule, the map's scope entry and feature §3 were rewritten with this plan.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `core/database/observations/move.go` *(new)*: `func Move(tx *database.Tx, userID, id, citationID []byte) ([]Observation, []rowchange.Change, error)` | func | `Update` | `Update` keeps the Citation and refuses edges |
| `deleteimpact.SubjectConnectionFacets(tx *sql.Tx, subjectID []byte) ([]ConnectionFacet, error)` *(new)*, `ConnectionFacet { ID, CitationID []byte }` *(new)* | func | private `listSubjectObs` + `isConnectionFacet` | Exported over them; `sqlSubjectObservations` gains `o.citation_id`; `releaseConnectionFacets` keeps its reader |
| `depictionCitationTx(tx *sql.Tx, citationID []byte, regionJSON string) (artifactID, fileID []byte, err error)` *(new)* | func | the read and check inside `resolveDepiction` | Split out; `sqlCitationArtifactFile` gains `c.artifact_id`; `resolveDepiction` calls it |
| `observations.ErrPictureOffPage`, `apperr.CodeObservationsPictureOffPage = "observations.picture_off_page"` *(new)*, `KindUser` | error | `ErrOtherGraph` | Its message names the graph |
| `METHOD_MOVE_OBSERVATION = 134`; `MoveObservationRequest { project_dir, user_id, observation_id, citation_id }`; `MoveObservationResponse { repeated Observation observations; WriteEffects effects }` *(new)* | FFI | `UpdateObservationRequest` | Other inputs |
| `handlers.MoveObservation`, `ffi.MethodMoveObservation` *(new)* | func | `UpdateObservation` | — |
| `GenealogyStore.moveObservation(projectDir:userID:observationID:citationID:) async throws -> ([CatalogObservation], CatalogWriteEffects)`; `CoreMethod.moveObservation` *(new)* | func | `updateObservation` | — |
| `ObservationEntryModel.moveObservation(id:toCitation:) -> [CatalogObservation]` *(new)* | func | `updateObservation` | — |
| `GraphCanvasActionTrigger.secondaryClick`, `GraphCanvasPointerHitTesting.clickableAction(at:in:)` *(new)* | case, func | `.doubleClick`, `action(at:in:)` | — |
| `EvidenceBridgeCard.sentenceActionID`, `moveSentenceActionID`; `EvidenceRowAction.move`; `EvidenceSubjectCard.movePropertyActionID(observationID:)` *(new)* | const, case, func | `editCitationActionID`, `delete` | — |
| `EvidenceCitedPropertyMarks.sentenceObservations(of:)` *(new)* | func | `extraObservations(of:)` | Its complement |
| `EvidenceRowMenu.Target` *(new)* | enum | `observationID` | A sentence names no row |
| `EvidenceMoveDraft` *(new)*, `Features/EvidenceGraph/EvidenceMoveDraft.swift`, with `Moving` | type | `ObservationNewTermDraft` | Other fields; nothing typed |
| `EvidenceGraphSheet.moveRow(EvidenceMoveDraft)`; `EvidenceGraphMoveForm` *(new)*, `Features/EvidenceGraph/EvidenceGraphMoveForm.swift` | case, view | `newTerm`, `EvidenceGraphNewTermForm` | — |
| `EvidenceGraphModel.beginMoveRow(observationID:subjectID:)`, `beginMoveSentence(subjectID:)`, `confirmMove()`, `cancelMove()` *(new)* | func | `beginDeleteObservation`, `confirmNewTerm`, `cancelNewTerm` | — |
| `EvidenceGraphCitationsModel.listedCitationsHandle(artifactID:)`, `warmCitations(artifactID:)` *(new)* | func | the shown-Artifact members | They call these |
| `EvidenceGraphArtifactSelect` *(new)*, `Features/EvidenceGraph/EvidenceGraphArtifactSelect.swift` | view | private `artifactSelect(_:iconOnly:)` | Extracted for a second caller |
| `macos/App/DesignSystem/Recipes/CitationMenuRow/PVCitationMenuRow.swift` *(new)*, `CitationLineDisplay.closedLabel(_:)` and `locatorWords(_:)` *(new)* | recipe, funcs | `CitationStepMenuRow`, its `locatorText(pageLabel:locator:)`, `citationStepLabel(for:)` | Promoted for a second feature; the Recipe takes `CitationLineDisplay.ListedText`, the locator words and the badge, and names no feature type |

**Builds on.** `writes.Run`, `listedWritten`, the effects registry, `withProjectCatalog`; S19-13's menu and action table; `.pvFormDialog`; the session's `citationsByArtifact` reads.
**Deletes.** `EvidenceRowMenu.observationID` (replaced by `target`); the control's private `artifactSelect`; `CitationStepMenuRow` and its `locatorText(pageLabel:locator:)` in `CitationComposerEvidenceColumn.swift` (promoted).
**Next adds.** S19-16 deletes the composer's Observation edit; `PVCitationMenuRow` stays for the composer's Citation picker. S19-19 lists `EvidenceRowMenu.items` as VoiceOver actions, the sentence's included.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| A moved row in the cached graph | `CatalogQueryPatch.evidenceGraphWrite()` | Replaces by id with the new `citationID`; T-10 |
| A bridge's rows on two Citations | `composerLocationForBridgeCitation` | Takes the sentence's first row (D-11); T-7 |
| A connection's own rows on two Citations | `Move` | Only the facets on the named row's Citation move; the sheet's Current is that Citation; T-1 |
| A row moved or deleted while its menu or sheet is open | `performRowMenuAction(menu:actionID:)`; `confirmMove` | The item does nothing; the write fails `observations.invalid`, shown in the sheet |

### Scale

At the map's Scale (110 Subjects, about 5 Citations on an Artifact): one write of up to three rows; the reply builds one graph's listed rows once (`listedWritten`, as every Observation write). The patch replaces rows; no reload. The sheet reads one `citationsByArtifact` list per Artifact chosen, cached by the session.

### Edges

- **Assumptions.** Connect writes a connection's facets on one Citation; Move keeps them together (T-1). `requireSameGraph` holds for every moved row (T-1).
- **Neighbors.** A non-facet row on a bridge moves alone (T-1, AC-1.9). `Update` and `Delete` still refuse an edge row. A click on the sentence still selects (T-4).
- **Removed inputs.** None — nothing is deleted; notes, claim evidence and the preferred likeness key on the Observation id (T-1).
- **Real data.** None — no table-driven rule.
- **Untrusted size.** None — a Subject has a handful of facet rows.

### Schema

None — no catalog change.

### Go core

`core/database/observations/move.go` *(new)* `Move`: `RequireUserID`; `getRowTx` (missing → `ErrInvalid`); the set (D-1); D-4; per row D-2 and, with a depiction, D-3 (its region from `depictionvalues.LookupTx`); `UPDATE observations SET citation_id = ? WHERE id = ?`; the changes (D-5); the rows with the new `CitationID`. `core/apperr`: the code.

### FFI

`api/proto/engine.proto`: the method and messages in Codebase fit, after `DeleteObservationResponse`. `MoveObservation` in `api/ffi/handlers/observations.go`, shaped as `UpdateObservation` with `withProjectCatalog` and no staging; `dispatch.go` routes it. Regenerate with `./scripts/generate-proto.sh`.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Row and sentence menus (MV-1, MV-2) | `.pvActionMenu` | `EvidenceGraphView.rowMenuItems` | Item id `evidenceGraph.rowMenu.move` *(new)* |
| Targeted sentence (MV-2) | painted | `EvidenceCardView` bridge paint | D-13 |
| Move sheet (MV-3) | `PVFormDialog` | `EvidenceGraphView`; `saveSheet()` gains `.moveRow` | Prefix `evidenceGraph.moveRow`; width 480 at Regular and Wide |
| Artifact selector (MV-4, MV-6) | `EvidenceGraphArtifactSelect` in `PVField(label:hint:)` | `EvidenceGraphMoveForm` | Off for `.picture`, with its hint |
| Citation selector (MV-5, MV-7) | `PVSelect` + `PVCitationMenuRow` (badge `PVBadge` neutral "Current" on the current row) in `PVField(label:hint:)` | same | The sentence's hint; off while loading |
| Empty Artifact (MV-4) | `PVCard(border: .dashed)` holding `L10n.EvidenceGraph.noCitations` | same | In place of the Citation selector; Move off |
| Read failure | `PVCallout` danger, `citationsReadFailedTitle` | same | Move off |
| Refusal (MV-8) | `PVCallout` danger above the buttons | same | `draft.error` |
| Toast (MV-9) | `session.toasts` success | `confirmMove` | D-18 |

Frames in words:

- **mv-1** — A right-click on a saved row targets it and opens Edit, Move to Citation…, Delete… at the pointer (an extra row on a connection card too). A right-click on a cited connection's sentence targets it and opens Move to Citation… alone; an uncited card opens nothing. The card's Edit Citation and Delete buttons are unchanged.
- **mv-2a** — The sheet centred over the graph: title, the row's words as subtitle, Artifact (the control's switcher, open on the row's Artifact), Citation (`PVCitationMenuRow` rows: ref, count and page; label; first line), Cancel and Move. The row's Citation carries "Current" at the trailing edge of its first line; the Citation selector has focus; the row stays targeted behind.
- **mv-3** — States: opening with nothing chosen and Move off; the Artifact switcher open; an Artifact with no Citations; a picture row with the Artifact selector off and its hint under it; a sentence with its hint under the Citation selector; Move running; a refusal in a danger Callout above the buttons with the choice kept. Cancel and Escape close with no question.
- **mv-4** — The sheet closed, the success toast, the card unchanged, the control's counts moved by one each and its selected Citation kept.

VoiceOver, as the board reads: "Occupation, Farmer. Actions, Edit, Move to Citation, Delete."; "John Hale married Mary Ward. Actions, Move to Citation."; "Move to Citation, Occupation, Farmer, dialog."; the badge reads "Current"; the picture row's Artifact reads "dimmed" with its hint.

### Strings

L10n keys *(new)*, in `L10n.EvidenceGraph` unless named:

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
| `L10n.Errors.observationsPictureOffPage` `error.observations.picture_off_page`, with its `message(for:)` case | A picture moves only to a Citation on its own page. |

`EvidenceRowMenu`'s doc ("Edit then Delete") becomes the three items.

## 7. Steps

**STEP-1 — The move write**
Files: `core/database/observations/move.go` *(new)*, `move_test.go` *(new)*, `update.go`, `depiction.go`, `observations.go`, `core/database/deleteimpact/connection.go`, `core/apperr/apperr.go`. Skills: `add-audit-scope`, `add-depiction-value`.
Do: D-1 – D-5.
Check: T-1, T-2; `scripts/test.sh go ./core/database/observations ./core/database/deleteimpact ./core/database/effects` passes.

**STEP-2 — The RPC**
Files: `api/proto/engine.proto`, generated Go and Swift, `api/ffi/dispatch.go`, `api/ffi/handlers/observations.go`, `citations_test.go`, `write_effects_test.go` (a `MoveObservation` row in `TestSavedWriteIsNeverReportedFailed`, 28 → 29). Skills: `add-ffi-handler`, `use-catalog-session`.
Do: D-6.
Check: T-3; `scripts/test.sh go ./api/ffi/...` passes.

**STEP-3 — The store and the entry model**
Files: `macos/App/Platform/GenealogyStore.swift`, `GoStore.swift`, `FakeStore.swift`, `CoreInvoke.swift`, `L10n.swift`, `Localizable.xcstrings`, `ObservationEntryModel.swift`. Skill: `add-localized-string`, `add-swift-test`.
Do: D-7, D-8.
Check: the app builds; `scripts/test.sh swift -only-testing:ProvenenciaTests/ObservationEntryModelTests` passes.

**STEP-4 — The kit's secondary-click-only action**
Files: `macos/App/Features/GraphCanvas/GraphCanvasHitTarget.swift`, `GraphCanvasPointerController.swift`, `README.md` (Input mapping).
Do: D-9.
Check: T-4; `scripts/test.sh swift -only-testing:ProvenenciaTests/GraphCanvasPointerHitTestingTests` passes.

**STEP-5 — The menus**
Files: `EvidenceBridgeCard.swift`, `EvidenceSubjectCard.swift`, `EvidenceCitedPropertyMarks.swift`, `EvidenceGraphLocations.swift`, `EvidenceRowMenu.swift`, `EvidenceGraphModel+CardActions.swift`, `EvidenceGraphDocument.swift`, `EvidenceCardView.swift`, `EvidenceGraphView.swift`, `L10n.swift`, `Localizable.xcstrings`. Skill: `add-ui-component`.
Do: D-10 – D-13; Move's case calls `beginMoveRow` / `beginMoveSentence`, added here as stubs that open nothing; STEP-7 fills them. `EvidenceGraphModelTests.swift` builds and reads `EvidenceRowMenu(subjectID:target:origin:)`.
Check: T-5 – T-7; S19-13's row menu tests pass.

**STEP-6 — The selectors move to shared homes**
Files: `EvidenceGraphArtifactSelect.swift` *(new)*, `EvidenceGraphCitationsControl.swift`, `macos/App/DesignSystem/Recipes/CitationMenuRow/PVCitationMenuRow.swift` *(new)*, `macos/App/DesignSystem/README.md` (a Recipes row), `CitationLineDisplay.swift`, `CitationComposerEvidenceColumn.swift`, `CitationComposerModel+Authoring.swift`.
Do: D-17. The control and the composer look and work as before.
Check: T-13; `EvidenceGraphCitationsTests` and the composer's tests pass.

**STEP-7 — The Move sheet**
Files: `EvidenceMoveDraft.swift` *(new)*, `EvidenceGraphMoveForm.swift` *(new)*, `EvidenceGraphSheet.swift`, `EvidenceGraphModel+Sheets.swift`, `EvidenceGraphModel+CardActions.swift`, `EvidenceGraphView.swift`, `EvidenceGraphCitationsModel.swift`, `L10n.swift`, `Localizable.xcstrings`. Skills: `add-ui-component`, `add-localized-string`.
Do: D-14 – D-16, D-18, per the board's frames.
Check: T-8 – T-12; the sheet in the app matches `mv-2a` and `mv-3` at Regular, and keeps 480 pt at Wide.

**STEP-8 — Docs**
Files: `docs/deployment-plan/spike-19/deployment-plan.md` (map row), `docs/interpretation-layer-data-model.md` (where `requireSameGraph` is described: a move is checked the same way), `docs/deployment-plan/spike-19/completed.md`, this plan, `docs/deployment-plan/spike-19/design/README.md` and the brief (to `design/archive/`).
Do: per the Definition of done.
Check: links resolve; `scripts/lint.sh` prints lint: PASS.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log`. No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/database/observations/move_test.go` `TestMove` *(new)*, table-driven; fixture with `subjectvocabtest.Install` and `connect.CreateCitedBridge` (a marriage with a type) | a text row with a note and an Identity Claim pin → same id and ref, new `citation_id`, both kept, one change with `citation_id` Old/New; a spouse row → both spouse rows and the type row move, the Date row stays; the Date row → it alone; another graph's Citation → `ErrOtherGraph`, nothing written; an unknown Citation → `ErrInvalid`; the same Citation → no changes; facets on two Citations (one spouse row re-pointed by `UPDATE` in the fixture) → only the named row's Citation's move | D-1, D-2, D-4, D-5, AC-1.4, AC-1.9, AC-2.3 |
| T-2 | Go | same · `TestMovePicture` *(new)*; a Likeness inserted with `observationstest.LikenessRegion` and `observationstest.Crop`, as `observations_test.go` does | a depiction on page 3 → a Citation on page 3 of its Artifact moves; page 4 → `ErrPictureOffPage`; another Artifact, page 3 → `ErrPictureOffPage`; an insert with a region on another page still → `locator.ErrInvalid` | D-3, AC-3.2, AC-3.3 |
| T-3 | Go | `api/ffi/handlers/citations_test.go` `TestMoveObservation` *(new)*, `runRPC` | a move → the row in `observations` with the new `citation_id`, the graph in `patched_evidence_graphs` (`requirePatched`); `likenessFixture` plus a Citation on another page → `observations.picture_off_page`; bad proto → error | D-6 |
| T-4 | Swift | `GraphCanvasPointerHitTestingTests.swift` `secondaryClickActionOnlyAnswersASecondaryClick` *(new)* | a `.secondaryClick` action: a click and a double-click → `onSelect`, no `onItemAction`, never pressed or hovered; a secondary click → reported with its id | D-9, AC-2.5 |
| T-5 | Swift | `EvidenceGraphModelTests.swift` `sentenceMenuOpensOnACitedBridge` *(new)* | secondary click on a cited bridge's sentence → target `.sentence`; an uncited bridge → nil | D-10 – D-12, AC-2.1, AC-2.4 |
| T-6 | Swift | same · `rowMenuItemsIncludeMove` *(new)* | a row → Edit, Move to Citation…, Delete…, Move running `movePropertyActionID`; a sentence → Move to Citation… alone, running `moveSentenceActionID`; `targetedActionID(onCard:)` → `sentenceActionID` on its card, nil on another | D-12, AC-1.1 |
| T-7 | Swift | same · `editCitationStaysOnTheConnection` *(new)* | a marriage whose Date row cites CIT-B and sentence CIT-A → `composerLocationForBridgeCitation` names CIT-A; `sentenceObservations(of:)` → the spouse and type rows | D-11 |
| T-8 | Swift | same · `beginMoveOpensOnTheRowsArtifact` *(new)* | a text row on CIT-A of Artifact 1 → `.moveRow` with Artifact 1, current CIT-A, subtitle "Occupation, Farmer", `canConfirm` false; choosing CIT-A keeps it false, CIT-B true; a likeness → `.picture`; the sentence → `.sentence`, its first sentence row's id, the sentence as subtitle; an open row closes first | D-14, D-15, AC-1.2, AC-2.2, AC-3.1 |
| T-9 | Swift | same · `moveSheetAsksNothingOnCancel` *(new)* | `.moveRow` with a Citation chosen → `isDirty` false; `cancelSheet()` → nil | D-14, AC-1.7 |
| T-10 | Swift | same · `confirmMoveMovesAndToasts` *(new)* | confirm → `script.calls` holds one `moveObservation`; the cached graph's row cites CIT-B; sheet nil; one toast "OBS-… now cites CIT-B."; the selected Citation unchanged | D-7, D-18, AC-1.3 |
| T-11 | Swift | same · `confirmMoveFailureKeepsTheSheet` *(new)* | `script.fail` on `moveObservation` → the sheet kept with the choice, `draft.error` the message, `isSaving` false | D-18, AC-1.8, AC-3.2 |
| T-12 | Swift | `EvidenceGraphCitationsTests.swift` `listsAnyArtifactsCitations` *(new)* | `warmCitations(artifactID:)` on a second Artifact → `listedCitationsHandle(artifactID:)` holds its rows; the shown members unchanged | D-16, AC-1.5 |
| T-13 | Swift | `CitationLineDisplayTests.swift` *(new)* `closedLabelReadsRefAndLabel` | a labelled Citation → ref and label; unlabelled → ref and first line; `locatorWords` on a page-3 locator → the words the composer row shows today | D-17 |

The targeted sentence, the sheet's look, the empty Artifact line and the hints are manual checks. Swift tests run on the Mac (`scripts/test.sh swift`).

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `EvidenceGraphModelTests` (S19-13's row menu tests), `GraphCanvasPointerHitTestingTests`, `TestSavedWriteIsNeverReportedFailed`, `TestResolversCoverEveryEntityType`, deleteimpact's tests.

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
| The sentence target swallows the pencil or the card's drag | D-10 orders the pencil last; T-4 holds that a click selects; manual check 4 drags the card from its sentence |
| The patch leaves a moved row under its old Citation in a per-Citation read | The `observations` effect names `ReadCitations` by graph; T-3, T-10 and manual check 2 |
| A connection's facets were written on two Citations | D-1 moves those on the named row's Citation; T-1 |

**Stop and report if:**

- A change carrying `citation_id` Old and New does not scope both Citations' Source in `effects` (D-5).
- `listedWritten` does not return a moved row under its new Citation (D-6).
- `.pvActionMenu` cannot show a one-item menu, or `PVSelect` cannot show the two-line Citation row without a kit change.
- The agreed board draws something this plan's Decisions forbid (a sentence menu with Edit or Delete, a choosable Artifact on a picture row).

## 12. Open questions

None.

## 13. PR

**Title:** S19-14 — Move to Citation
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-19/prs/S19-14-move-to-citation.md`.
