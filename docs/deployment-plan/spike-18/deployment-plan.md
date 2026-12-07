# Deployment plan — Spike 18

Spike 18 is an odds-and-ends spike ([odd and even spikes](../README.md#odd-and-even-spikes)): small fixes, UX refinements and follow-ups, in batches, each a slice with its own Check. Batches 1 to 11 (2026-12-01) take what the user kept from the [app-wide audit](app-audit.md) of the same day: an area audit of the whole app through the five [`review-pr`](../../../.agents/skills/review-pr/SKILL.md) lenses, weighted toward Spike 15's Source page and Spike 16's caches. The user's triage (2026-12-01): the high items stay, less the Citation composer's; a medium item rides a high item it shares files or a concern with, and otherwise one is picked per area (cache, Source page, Evidence graph, engine, UX, maintainability) and brings the medium items that overlap it; a low item ships only inside a kept PR it overlaps; everything else is dropped. One finding, one PR, unless two edit the same code for the same concern. The map review's findings and answers are in [the review](deployment-plan.review.md).

**A brief covers one view.** A PR that adds, changes or removes chrome waits on a brief for each view it touches; a removal is gated too. Briefs and PR plans are written just before the PR ([`add-design-brief`](../../../.agents/skills/add-design-brief/SKILL.md), [`plan-pr`](../../../.agents/skills/plan-pr/SKILL.md)). A bugfix or a behavior change with no new chrome is not gated.

## Status

**Open.** Per-PR status is the [PR map](#pr-map).

> **Goal of this spike:** a run of small, independent improvements, each batch landing on its own.

## Goal (dogfood bar)

**By spike close**, each of these is true on a real project. A batch adds its outcomes here when it is cut.

**Batch 1 — Unsaved work** (user, 2026-12-01; [design](unsaved-work.md)):

1. **An open edit survives another save.** On a Source page, start editing the description and type a sentence, then rename the title and press Return: the description editor is still open with the sentence. Adding a note while another note is being edited leaves that edit open.
2. **Leaving asks, whichever way you leave.** With unsaved work anywhere in the window, ⌘Q, ⌘W, Sign out, Back and a sidebar click each ask before anything is lost: a dirty sheet asks its own Discard changes question, a Citation draft the composer's own, and everything else (an inline edit, Promote decisions, a Source type draft) one confirm that names what is unsaved. No draft is asked about twice. Keep editing returns to it.
3. **A save finishes before a leave.** Press Done on Promote and at once press ⌘[ or ⌘Q: the app waits for the save. On success it goes where it was asked to go and does not jump back to the graph. On failure it stays on Promote with the error shown and spoken.

**Batch 2 — Source page cache writes** (user, 2026-12-01; [design](unsaved-work.md#4-a-pages-own-save-changes-its-rows-in-the-cache)):

4. **A small save does not reload the page.** On a Source with 500 Artifacts, adding, editing or deleting a note, saving the credibility assessment, or renaming an Artifact shows at once and issues no read of the whole page. Adding a metadata field reads the field list at most once.
5. **A failed read says so and stays owed.** A Source page whose read fails for a reason other than "not found" stays on the page with the error and Try again. A list whose reload failed is still owed that reload after another write patches one of its rows: its next visit reloads it.

**Batch 3 — Evidence graph snapshot** (user, 2026-12-01):

6. **A move or a new line costs one rebuild.** Dropping a card rebuilds no card text. Saving a Citation that adds an Observation rebuilds the graph's snapshot once. The Properties page's "used by" counts still move. Deleting an Evidence graph, or its Source, leaves none of the graph's rows, positions or card text in the cache.

**Batch 4 — Opening and closing a project** (user, 2026-12-01):

7. **A damaged identity file is a first run.** With `identity.json` cut in half, the app opens at onboarding as on a new Mac; opening the project offers "Continue as …"; the damaged file is kept beside the new one.
8. **A project that will not open stays on choose-file.** With the active project's catalog replaced by a file that is not SQLite, relaunch shows choose-file with a message that names the folder and what to do. Close project returns to choose-file and keeps the identity. Sign out asks first. Leaving a project and reopening it at once never says it is already open.

**Batch 5 — Files** (user, 2026-12-01):

9. **An original is not changed from outside by accident.** Open an image Artifact with Open, rotate it in Preview and close the window: the stored file's SHA-256 still equals its name.
10. **A hard original costs one thumbnail, and a saved write is never reported as failed.** A Source with one original that cannot be read opens with the plain tile for it, and renaming an Artifact on that Source saves with no error. A cache update that panics after the commit still returns the write as saved. An 8000×8000 16-bit PNG stays inside the decode budget.
11. **A commit is on disk when it returns.** The catalog opens with full sync, and a card drop still feels instant.

**Batch 6 — Search and Promote** (user, 2026-12-01):

12. **A pasted paragraph does not freeze the catalog.** Paste 2,000 words into Find on a project of 3,000 Sources: results come in under half a second and other pages keep loading.
13. **Promoting a page one Subject at a time stays fast.** At 16,000 persons, the proposal after promoting one Subject of the same graph, whose name no other Subject on the page shares, is no slower than 1.75 times a warm one. A Subject whose surname others on the page share re-ranks those others (user, 2026-12-03).
14. **Two links to the same person still place them.** A record where two people are joined twice, with one fixed, proposes the other's match whatever order the bridges were drawn in.

**Batch 7 — Effects registry rows** (user, 2026-12-01):

15. **A move, a rename and a grade change reach what shows them.** After moving a graph to another Source, its composer shows the new Source's inherited values. After renaming a metadata field or an event type, searching the new word finds the records. With verify mode on, a credibility change reports no difference.

**Batch 8 — Cache self-checks** (user, 2026-12-01):

16. **The cache check is a gate.** The whole Go suite passes with `PROVENENCIA_GRAPH_VERIFY=1` and the gate runs it; Verify covers the vocabulary, the labels and the activity map; a cache read inside a write returns an error instead of hanging.

**Batch 9 — Guidance and gates** (user, 2026-12-01):

17. **The skills teach what the code does.** No skill names a write that skips `writes.Run` or a hand-called cache drop; `rg "func Invalidate" core` finds nothing; `rg -n "db\.Exec" core` lists only the open-time fix-ups; `route-reviewers.py` sends the session cache to a performance reviewer and the image decoders and `core/citationformat` to a security reviewer; the guidance check reads the client docs.

**Batch 10 — Kit VoiceOver** (user, 2026-12-01):

18. **VoiceOver hears errors, choices and invalid fields.** With VoiceOver on: a failed bind toggle on Properties is spoken; ↓ in Find speaks each highlighted hit and its position; an invalid Year field reads as invalid with its message, and shows a mark that is not only colour.

**Batch 11 — Boards and the test fake** (user, 2026-12-01):

19. **A board agrees with its citation.** With a full format that falls back to the Citation's label and a labelled Citation, the Citation's board does not flag the field as needed.
20. **The fake holds no engine rule.** `FakeStore` has no name reconciliation, record count or list order of its own, and one scripting hook serves a new RPC.

**Scale.** 16,000 persons; 3,000 Sources; a census Source with 60 household graphs, 100 Subjects on the proposed graph and 300 Citations on one page; a Source page with 500 Artifacts; 100,000 Observations; an omnibar query of 2,000 words. Plans write their fan-out against it.

## Where the notes went

Labels are the audit's ([`app-audit.md`](app-audit.md)).

| Audit item | PR | Brief |
| --- | --- | --- |
| H3 Stored originals can be edited in place | S18-16 | — |
| H4 A file purge can run ahead of a commit that is not on disk | S18-17 | — |
| H5 Saving one field on the Source page closes other open edits | S18-02 (on S18-01) | — |
| H6 Quit, close-window and Sign out never ask about unsaved work | S18-01, S18-03, S18-05 | — |
| H7 Leaving Promote while Done is saving | S18-04 | — |
| H8 A damaged `identity.json` locks the researcher out | S18-12 | — |
| H9 Relaunch enters the workspace on a project that failed to open | S18-13 (stay on choose-file), S18-14 (Close project, Sign out asks) | S18-D1 (S18-13), S18-D4 (S18-14) |
| H10 A long omnibar query freezes the catalog | S18-21Q | — |
| H11 One unreadable original fails its Source page | S18-18 | — |
| H12 Any save to an Evidence graph discards every Subject's Promote ranking | S18-22 | — |
| H13 A move does not report the Citation boards it changes | S18-24Q (the read), S18-38 (the fake's composed effects) | — |
| H14 Skills teach the wrong write and cache patterns | S18-29 (the write path), S18-30 (the cache signal) | — |
| H15 `add-workspace-place` teaches the Source page's second copy | S18-06 | — |
| H16 Reviewer routing misses the Swift cache and the image decoders | S18-32 | — |
| M1 A panic after commit reports a saved write as failed | S18-19 | — |
| M2 Closing a project while a call runs makes the next open fail | S18-15 | — |
| M3 The cache verify run is not a gate | S18-27 | — |
| M4 A cache read inside a write hangs | S18-28 | — |
| M5 Composer saves reload the Properties workspace | S18-11 | — |
| M6 A patch on a list whose reload failed hides the failure | S18-07 | — |
| M7 A Citation's board and its rendered citation disagree | S18-37 | — |
| M9 Any failed Source page load bounces to the Sources list | S18-08 | S18-D3 |
| M10 Renaming a metadata field or an event type leaves search stale | S18-25 | — |
| M14 Moving one card rebuilds the graph's snapshot and text | S18-10 | — |
| M16 Promote leaves a strong match blank depending on bridge order | S18-23 | — |
| M20 16-bit images use eight times the planned memory | S18-20Q | — |
| M24 Errors are silent to VoiceOver unless each site opts in | S18-34 | — (spoken only) |
| M25 VoiceOver never hears the highlighted option | S18-35 | — (spoken only) |
| M26 An invalid field is only a red border | S18-36 | S18-D2 |
| M28 The test fake re-implements engine rules | S18-38 | — |
| M31 The Metadata page hand-patches its list | S18-09 | — |
| M32 The fake's three scripting conventions | S18-39 | — |
| L1 A credibility change misses Subjects with no Observations | S18-26Q | — |
| L2 The caches doc test holds only names | S18-27 | — |
| L5 Leaving the workspace cancels nothing | S18-15 | — |
| L7 The thumbnail refusals map is not in the caches doc | S18-18 | — |
| L13 A fifth metadata level would drop from renders | S18-37 | — |
| L18 A corrupt object is re-read on every page load | S18-18 | — |
| L22 A new thumbnail re-projects search outside a transaction | S18-18 | — |
| L23 Suggested-field writes skip `writes.Run` | S18-31Q | — |
| L29 Promote's Done is live before the first load | S18-04 | — |
| L32 The Metadata fields page has no leave guard | S18-05 | — |
| L36, L38 Onboarding failures are toasts that say "catalog" | S18-13 | S18-D1 |
| L39 (part) Functions nothing in production calls | S18-29, S18-30 | — |
| L40 The guidance check skips paths and the client docs | S18-33 | — |
| The audit's review classes | S18-32 | — |
| The sheets' date line is not announced (from [`ideas/source-page-followups.md`](../../ideas/source-page-followups.md), 2026-12-01) | S18-34 | — |
| A term rename leaves handle documents on the old label (from [`ideas/search-index-followups.md`](../../ideas/search-index-followups.md), 2026-12-01; the same finding as M10's term half) | S18-25 | — |
| Evidence graph keys live for the window (from [`ideas/catalog-query-layer.md`](../../ideas/catalog-query-layer.md), 2026-12-01) | S18-10 | — |
| A remote combo box highlights nothing when its results arrive (from [`ideas/kit-layering.md`](../../ideas/kit-layering.md), 2026-12-01) | S18-35 | — |
| The popup list tests' copied `option` helper (from [`ideas/swift-test-fixtures.md`](../../ideas/swift-test-fixtures.md), 2026-12-01) | S18-35 | — |
| The large fixture cannot show participation inputs (from [`ideas/person-page-performance.md`](../../ideas/person-page-performance.md), 2026-12-01) | S18-27 | — |
| The fake answers a missing Source with a blank one (from [`ideas/source-page-followups.md`](../../ideas/source-page-followups.md), 2026-12-01) | S18-08 | — |
| Person key tests and fake reads (from [`ideas/swift-test-fixtures.md`](../../ideas/swift-test-fixtures.md), 2026-12-01) | S18-38 | — |
| Navigation tests leave temp folders (from [`ideas/swift-test-fixtures.md`](../../ideas/swift-test-fixtures.md), 2026-12-01) | S18-01 | — |

**Dropped** (user, 2026-12-01) — every Citation composer item (H1, H2, M11, M12, M13, M27, L35), the medium items not picked (M8, M15, M17, M18, M19, M21, M22, M23, M29, M30) and the low items no kept PR overlaps. They are listed in [the audit](app-audit.md#dropped) and are not parked in idea files.

**Left in the ideas folder** (user, 2026-12-01: an idea note moves in only when an existing PR carries it; no new PRs) — notes that overlap a PR here but need more than it carries: search kinds owning their columns ([`search-index-followups.md`](../../ideas/search-index-followups.md), beside S18-25); the Conclusion lists' hidden refresh failure, which needs a brief for three list pages ([`person-page-followups.md`](../../ideas/person-page-followups.md), beside S18-07); the client mutations sent beside a write's effects ([`catalog-query-layer.md`](../../ideas/catalog-query-layer.md), beside S18-09); the invariant rules past input order ([`matching-test-suite.md`](../../ideas/matching-test-suite.md), beside S18-23); alike pairs on the graph's memo ([`promote-ranking.md`](../../ideas/promote-ranking.md), beside S18-22); missing-Source errors outside the page context ([`source-page-followups.md`](../../ideas/source-page-followups.md), beside S18-06 and S18-08); a Property rename reaching a visited canvas ([`evidence-graph-followups.md`](../../ideas/evidence-graph-followups.md), beside S18-10 and S18-11); the value row owner check and the hardening caps ([`value-row-owner-check.md`](../../ideas/value-row-owner-check.md), [`share-packages.md`](../../ideas/share-packages.md), beside S18-29 and S18-30); anchors and a link gate over every doc ([`plan-docs-tooling.md`](../../ideas/plan-docs-tooling.md), beside S18-33); more trap shapes in `check-patterns.py` ([`workflow-token-reduction.md`](../../ideas/workflow-token-reduction.md), beside S18-32); a refused image's glyph ([`depictions-and-likenesses.md`](../../ideas/depictions-and-likenesses.md), beside S18-18).

## Working rules

These are the calls for this spike. PR plans treat them as binding.

### Spike-wide

- **The Citation composer gets no new work** (user, 2026-12-01; reworded 2026-12-02). It is redesigned in a later spike, so no composer finding is fixed and no PR adds a feature to it or improves it. A PR may change composer code where its own work needs it. App-level infrastructure reaches the composer only through hooks it already has (rule "The composer and the metadata board are bridged, not changed").
- **Dropped means dropped** (user, 2026-12-01). An audit item not in the map is not parked in an idea file. A PR that finds one of them in its way says so in its ship log and leaves it.
- **A crafted cost gets one cap, not a design** (user, 2026-11-07). The caps this spike adds (S18-20Q, S18-21Q) are checked before the work and set well above real data at the Scale.
- **No migration carries stored data** (user, 2026-11-22). Where existing files or rows need changing (S18-16), the PR gives a one-off command for the dogfood project.

### Batch 1 — Unsaved work

- **(Batch 1) One list of unsaved work for the window** (user, 2026-12-01: "a signal to the top of the app that there is unsaved work somewhere, and … all the pages hook into that"). It holds an entry for each draft and each save in flight while it lasts. The entry type and the list are kit types beside `PVDiscardGate` (`Components/Confirm/`), in the shape of `PVToastList`, reached through an environment value, so a kit control adds an entry without importing a higher layer ([`design-system-layers.md`](../../design-system-layers.md)). One list serves the app's one window; its leave check is one of the app-wide objects in `WindowCoordinators` (with `SignOutCoordinator`, `NavigationCoordinator` and `OmnibarFocusCoordinator`), which the app delegate owns and the Scene reads, so Quit, the menu and the window reach the same one (user, 2026-12-01, S18-03). [Design](unsaved-work.md#1-one-list-of-unsaved-work-for-the-window). Binds S18-01 to S18-05.
- **(Batch 1) An entry is asked by the check, or asks itself.** An entry the check asks gives words for the confirm, its state (dirty or saving), how to discard it and how to show it; showing reuses `pvScrollsRowIntoView(_:whenRequested:)` and `FocusClaim`. An entry that asks itself is handed the step to continue with, shows the question it already has, and later runs or drops the step: a sheet through `PVSheetCloseState`, the composer through `WorkspaceLeaveGuard`. Entries that ask themselves are asked innermost first: a presented sheet before the place beneath it. The place's guard is then read again, live; the sheet's Discard has already dropped the draft the place also counted, so the place asks only about what is left and no draft is asked about twice. Binds S18-01, S18-05.
- **(Batch 1) Every way of leaving asks one check, which holds one step.** `go(to:)`, Back, Forward, the history menu, Close project (S18-14), Sign out, the window's close and Quit. `fallbackToSectionRoot` and `attachProject` do not ask. The held leave is one step in a `PVDiscardGate`, the kit's held-step type: perform the navigation, reply to `terminateLater`, sign out, or close the project. The gate gains an optional second half, run on Keep editing, because a held Quit must be answered either way; its existing callers pass none. `WorkspaceNavigation.heldNavigation` goes; `hold` asks the check, and `resumeHeldNavigation()` and `cancelHeldNavigation()` stay only as the composer's way in, forwarding to the check. The check lives in `Features/Workspace` and is the only part that knows `PendingNavigation`. Its order: a save in flight holds the leave until it settles (success continues, failure cancels the leave and is shown and spoken where the save was made; nothing new is drawn while it waits, and a wait past 30 seconds ends as Keep editing, user 2026-12-02); then each entry that asks itself, in turn; then the dirty entries it asks, in one confirm, the kit's `pvConfirm` in the danger tone as `workspaceLeaveConfirm` draws today, whose sentence names what is unsaved through `L10n.list`. Discard changes discards those entries and continues; Keep editing cancels and shows the first. Binds S18-01, S18-03, S18-04.
- **(Batch 1) A leave that is not a navigation is refused while another leave is held and a sheet is up** (user, 2026-12-01; changed by the user, 2026-12-02: "Sheet answers"). A window draws one sheet, so the leave check's question cannot show over another. With nothing held every sheet answers a leave itself, as an entry that asks itself: a clean sheet closes and the leave goes on, a dirty one asks its own question. While a leave is held and a sheet is up, that sheet is the question, so Sign out beeps and does nothing. Quit and the window's close never reach the check with a sheet up: macOS itself refuses Quit while a sheet is attached (⌘Q beeps, the menu item does nothing) and greys the window's close button, so neither reaches the check with a sheet up (user, 2026-12-02, S18-05 USR-1/USR-2). Binds S18-03, S18-05, S18-14.
- **(Batch 1) An inline draft outlives a reload** (user, 2026-12-01: fix inline edits at the page level, not by patching). One shared type beside `PVInlineEdit` (`Components/InlineEdit/`) holds an inline editor's draft from Begin until its own Save or Cancel, and has an entry while the draft differs from the saved value or its save is in flight. A saved value that changes under an open draft leaves the draft. A draft whose row is deleted elsewhere closes. Drafts held in view `@State` move into it. `SourceIdentitySection.resetIfChanged` and the note and credibility resets in `SourcePageModel.apply` go. Binds S18-02, S18-05.
- **(Batch 1) Saving is reported where the state already is.** The Source type page's entry reads its `isSaving`, an inline draft its own save, a sheet its `isRunning`. Promote's Done is the one hand-written saving entry. Binds S18-01, S18-02, S18-04, S18-05.
- **(Batch 1) The composer and the metadata board are bridged, not changed.** `CitationComposerModel` joins as an entry that asks itself, through `WorkspaceLeaveGuardInstall` and its existing conformance; `PendingNavigation` gains at most one case, for a leave that is not a navigation. The composer's saves in flight are not tracked. The Source page's live metadata board joins from the page's side: an entry read from `MetadataBoardModel.hasUnsavedChanges`, saving while the board's `savingFieldID` or `isSavingAddRow` is set. Its discard needs no call: every leave unmounts the page's model and the board's typed rows with it (`resetDrafts()` keeps an open add row, so it is not the discard). The board keeps its own reset, which follows its own rows. No file under `Features/CitationComposer` or `Features/MetadataBoard` changes. Binds S18-01, S18-02, S18-03.
- **(Batch 1) A guard per page is refused.** Adding up each page's dirty flags behind the existing guard would take three hand-written guards to about seven and leave sheets and saves in flight outside.
- **(Batch 1) Save on blur is refused.** There would be no Cancel, it does not suit multi-line text, and Promote and the Source type page would still need the check.

### Batch 2 — Source page cache writes

- **(Batch 2) A page's own save changes its rows in the cache and reloads nothing** (user, 2026-12-01). Each Source page write returns the row it wrote; its mutation carries the row, and `.sourceWorkspace` declares one patch for every page row beside `.updatedSourceShell()`: a note added, edited or deleted, the credibility assessment, an Artifact added, edited or deleted, and a metadata board's rows (user, 2026-12-01: the board's rows join the one mutation; `.wroteMetadataBoard` and `.metadataBoard()` go). `.mutatedSourceWorkspace` goes once nothing posts it. The write's effects still reload what they name. Binds S18-06.
- **(Batch 2) The page reads the cached value.** `SourcePageContext.workspace` becomes a read of the `sourceWorkspace` handle; `setWorkspace` and the sections' hand patches go (cache contract rule 5 in [`macos-client-patterns.md`](../../macos-client-patterns.md)). Binds S18-06.
- **(Batch 2) Only a whole reload clears a failure.** `QueryHandle.modifyValue` bumps `revision` and leaves `status` and `error`; a reload that fails behind a value marks the key stale. Binds S18-07.
- **(Batch 2) A page leaves only when its entity is gone.** The Source page leaves for the list on `sources.not_found` and on its own delete; any other failed read shows the error with Try again, through `PVRetryCallout`, placed as brief S18-D3 draws it. Binds S18-08.
- **(Batch 2) A list's own write uses a declared patch.** `.metadataFieldsList` takes the slots `.sourceTypesList` has; `MetadataModel.patchFieldsList` goes. Binds S18-09.

### Batch 3 — Evidence graph snapshot

- **(Batch 3) A derived value's inputs are the keys whose change it shows.** Card positions are a cached value apart from a graph's content, read by the placed snapshot beside the content (user, 2026-12-02), so a move changes placement and nothing else. The Properties page's "used by" counts are a key apart from the vocabulary, `.markStale` when hidden; `.propertiesWorkspace` no longer follows `property_usage`. Binds S18-10, S18-11.
- **(Batch 3) A graph's cached values leave with the graph.** `evidence_graphs` reports its delete in the write's effects (`Deleted`, as a Source and a Source type do), `CatalogDeletedEntity` gains the Evidence graph, the graph's keys and its positions declare `deletedWith` for it, and the hidden-entity cap counts graph keys as it counts handle pages. Binds S18-10.

### Batch 4 — Opening and closing a project

- **(Batch 4) An unreadable identity file is a missing one** (user, 2026-12-01: "it should probably just fall back to what would happen if the file wasn't there"). `identity.Load` answers `ErrNotFound` for a file that does not decode or validate, after moving it aside in the same folder (one kept copy; a later one replaces it). `active-project.json` reads the same way. Both are written through a temp file in the same folder, synced, then renamed. There is no "Start over" control: first run is the fallback, and opening a project offers the researcher's own User from its catalog ([`user-identity-model.md`](../../user-identity-model.md)). Binds S18-12.
- **(Batch 4) The workspace mounts only on an opened project.** `OnboardingModel.load` enters home only when `projectInfo` succeeded. A failure clears the active project, as a missing folder does, and stays on choose-file with an inline, announced message that names the folder and the action. Researcher-facing copy says "project", not "catalog". Binds S18-13.
- **(Batch 4) Close project keeps the identity; Sign out asks.** A Close project command returns to choose-file through the leave check. Sign out asks about unsaved work first, then shows the confirm of brief S18-D4, saying this Mac forgets who the researcher is and the projects stay. Binds S18-14.
- **(Batch 4) A session closes before it is forgotten.** `catalogsession.Close` and `CloseAll` close the session while it is still registered, then forget it, the order `runLocked` uses. `WorkspaceSession` gains a close that cancels its tasks, makes later store calls no-ops, then closes the engine's session. Close project and Sign out await it after their own call succeeds and before they read or reset; `WorkspaceView.onDisappear` calls it for any other leave. Binds S18-15.

### Batch 5 — Files

- **(Batch 5) Stored originals are read-only, and Open uses a copy.** `installTemp` sets the temp read-only before the rename. Open copies the object to a temporary folder outside the project and hands that copy, read-only, to the other app; the copies are removed at launch and at quit. Read-only alone is not enough: the owner can unlock the file in Preview. Existing objects are not migrated; the PR gives a one-off `chmod` for the dogfood project. Binds S18-16.
- **(Batch 5) A commit is on disk when COMMIT returns.** `_sync=FULL` in `dsn` and full fsync on macOS. The plan measures a card drop and a Promote Done before and after, and reports both; a cost the user can feel goes back to the user before the PR ships. Binds S18-17.
- **(Batch 5) After COMMIT, nothing fails the call.** A thumbnail that cannot be staged is that thumbnail skipped and logged, as `derivatives.refuse` logs. A panic in a commit listener or an after-commit step is handled as an error is: every listener dropped, the stack logged, the write returned as saved. A search document written for a new thumbnail is written inside the transaction. Binds S18-18, S18-19. The one exception is verify mode, which the app never runs: there a Verify mismatch is returned as the write's error, so the test that made it fails (user, 2026-12-04, S18-27).
- **(Batch 5) The decode budget is bytes, not pixels.** `raster.decode` scales its 64 MP budget by the decoded bytes a pixel from the colour model, against the 4 bytes it assumes: 16-bit colour (8 bytes a pixel) counts double, and 16-bit gray (2 bytes) does not (user, 2026-12-04: a 16-bit gray scan over 32 MP fits the 256 MB buffer). Swift's `ImageHeaderDecode.depthFactor` counts bytes per component, since ImageIO decodes into its own buffers. Binds S18-20Q.

### Batch 6 — Search and Promote

- **(Batch 6) Search reads the first 16 words.** `FTSSearcher.Search` keeps the first 16 tokens and 512 characters before it does any work, so every caller is bounded and Swift keeps no copy of the tokenizer. The plan confirms the numbers with a timing at the Scale. Binds S18-21Q.
- **(Batch 6) A ranking is kept with the values it ranked.** `promotealign.candidates` keeps, with each Subject's ranking, the layer values it ranked; `loadCandidatesMemo` re-ranks only a Subject that is new or whose values differ; the entry no longer drops on `Set.EvidenceGraphs`. The match index still empties it through `DerivedFrom`. A budget test proposes after a save on the same graph at 4,000 and 16,000 persons. Binds S18-22.
- **(Batch 6) Alignment does not depend on the order of its inputs.** `place` gathers every link's nominations before it rescores a neighbour; `seed` queues a listed candidate it already holds; `TestAlignInvariants` shuffles each input list on its own with a seeded generator and includes pairs joined by several bridges. Binds S18-23.

### Batch 7 — Effects registry rows

- **(Batch 7) A read, a search document and a handle path follow every write that changes what they show.** The rows this batch adds: `citation_boards` on a graph's or an Artifact's change of Source; a Source document on a metadata field's label; the handles that read a term on its label; a credibility assessment's handles through `subjects.source_id`. A registry test holds that every column a search projector copies from a vocabulary table has a path. Binds S18-24Q, S18-25, S18-26Q.

### Batch 8 — Cache self-checks

- **(Batch 8) Verify covers every cache and is a gate.** `Verify` compares the vocabulary, the label map and each loaded activity map with a fresh read. Test fixtures are valid under Verify, and a test that claims "equals a reload" compares after `Graph().Drop()`. The gate is a `go-verify` step after `go-test` in `check-pr.sh` and in CI, over the same packages: budgets skip in verify mode, so the normal run stays (user, 2026-12-04; measured 323 s against 176 s on 4 vCPU). It adds no clean build (user, `check-pr` stays incremental). Binds S18-27.
- **(Batch 8) A cache read inside a write is an error.** While a write is open, a read on the catalog's own graph or on `Catalog.DB()` returns an error instead of waiting for the connection the transaction holds. Binds S18-28.

#### S18-41 — The Promote timing project looks like real data

**Ships.** `TestLargeSourceBudgets` is closer to end-to-end than integration: about twenty timed actions on one 4,000-person project. Each case a unit or integration test on a small catalog can cover moves to one, and the large project keeps only what needs its size. The project is rebuilt from the dogfood project's shape: 135 persons, 202 events, 135 places and 10 organizations, 87% of events located (user, 2026-12-05), at the map's Scale (16,000 persons: about 24,600 events, 16,000 places, 1,140 organizations), with a realistic tree depth in place of 12 generations, and no single place holding most events unless the plan chooses a busiest place on purpose. Budgets and `BenchmarkCacheSizes` baselines are set from it. The large-project timing tests (`TestLargeSourceBudgets`, `TestListMergeMatchesReload`, `TestSameGraphBudgets`, `TestHouseholdBudgets`) rejoin the verify run that S18-27 skips them in. S18-41 re-measures the city timings S18-27 raised on a place of 2,000 events (a country-level place at the Scale) and sets each from its figure; a research-label edit is timed at a niche place (user, 2026-12-05).
**Not this PR.** A cheaper re-read at a busy place (S18-40Q, S18-42).
**Check.** Bar 16; `go-verify` runs the large-project tests inside the package timeout; normal `promotealign` time does not grow.
**Context.** Found by S18-27 (user, 2026-12-05): in verify mode every commit on the large project costs about 20 s (`TestLargeSourceBudgets` 80 s normal, 386 s verify, M1), so the package passed Go's 10-minute limit; today's project has 51 places, one holding 6,000 of 8,000 events, and organizations only as households. The tree depth and the busiest place's size are open for the plan. See the [S18-27 ship log](prs/S18-27-cache-verify-gate.ship.md). `core/database/promotealign/perf_test.go`, `bench_test.go`, `listmerge_test.go`, `docs/catalog-caches.md`.

#### S18-40Q — A write at a busy place re-reads less

**Ships.** The wrong cost: locating an event at a place with thousands of events, unpromoting one there or deleting a location at it re-reads every event at that place, because `searchindex` `dependentsOf` (`sqlDependentsOfKeys` in `core/database/searchindex/inputs.go`) returns every location association recorded against the place. The fix keeps location associations out of that lookup (`dependent_is_association = 0`), after a test shows an association's search text does not read the place it points at. `TestBusyPlaceBudgets`' locate, unpromote and delete go back under 500 ms and `TestListMergeMatchesReload` W2 under 30 ms, and S18-41's loose ceilings for them are removed.
**Not this PR.** The warm proposal at a busy place (S18-42). W4 and W5 (250 ms, S18-41), unless the same change brings them under 30 ms. A research-label edit at a busy place: labels go on niche places (user, 2026-12-05); S18-41 times it there and keeps a 2 s guard at the busy place. A new name at the top of the tree (15–17 s at the country, S18-41 D-17): its cause is not traced yet.
**Re-sized quick (2026-12-05):** the map scoped one re-read for the writes and the proposal; S18-41's research found two causes. The writes' cause is one filter in one query; the proposal's is the matcher (S18-42).
**Check.** Bar 16; the four budgets at their old ceilings on S18-41's busy-place project; `TestListMergeMatchesReload` passes on both projects.
**Context.** Found by S18-27 (user, 2026-12-05): once `bulkCanon` was valid, these took 1.19–1.32 s (500 ms ceiling) and 99–135 ms (30 ms) on an M1, against 36–39 ms and 0.4 ms on the old fixture; the city's ~6,000 events are reached through the filled input index. S18-41 measured it on a place of 2,000 events, the size of a country-level place at the Scale: locate 635 ms, unpromote 586 ms, delete 472 ms, W2 40.7 ms (M-series Mac, worst of three); the cost stays (user, 2026-12-05). See the [S18-27 ship log](prs/S18-27-cache-verify-gate.ship.md). With the filter in place, unpromote, delete and W2 came back under their old ceilings and `TestListMergeMatchesReload` passed (S18-41 research, not committed). `core/database/searchindex/inputs.go`, `core/database/promotealign/perf_test.go`, `listmerge_test.go`.

#### S18-42 — A proposal at a busy place compares less

**Ships.** A repeat (warm) proposal of a Source whose births sit at a place with thousands of events comes under `budgetWarm` (150 ms) on `TestBusyPlaceBudgets`: about 300 ms at 2,000 events against 18 ms on the realistic project (S18-41 review, PRF-2). `graphalign` compares an unplaced neighbor against every canonical link at the place (30 × 2,000 through `segmentcompare.CompareNeighbor`); it narrows those candidates before comparing.
**Not this PR.** The writes at a busy place (S18-40Q).
**Check.** Bar 16; the warm proposal under `budgetWarm` on S18-41's busy-place project, and S18-41's one-place proposal ceilings (1 s cold, 750 ms warm) back at their old values.
**Descoped (2026-12-05):** about 270 ms warm and 340 ms cold at a place of 2,000 events is fast enough (user). The finding is in [performance possibilities](../../ideas/performance-possibilities.md#a-proposal-at-a-busy-place-compares-every-canonical-link-there).
**Context.** Split from S18-40 (2026-12-05). `core/graphalign/align.go` `corresponding`, `segments`, `compareSegments`; `core/segmentcompare`. Load `add-match-rule`.


### Batch 9 — Guidance and gates

- **(Batch 9) A skill names only what production calls.** The value skills name `PutTx` inside `writes.Run`. `datevalues.Insert`, `datevalues.UpdateTx`, `namevalues.Insert` and `namevalues.UpdateTx` are deleted or moved to their test packages, and `TestBeginOnlyInDatabaseAndWrites` exempts `core/database` itself plus a named list, not every package under it. Binds S18-29.
- **(Batch 9) Every cache updates from a signal; none is dropped by hand.** The name format and name alias tables report an effect, and `namealiases.index` and `nameformats.default` drop on it; the match index and the layers follow through `DerivedFrom`. Both `Invalidate` functions and `AddProductNicknames` go. Nothing writes these tables after create today; the signal exists so the first editor cannot skip it, and that editor's plan weighs the match index rebuild it causes. Binds S18-30.
- **(Batch 9) Every handler write goes through `writes.Run`.** The suggested-field writes return a change through `RunChanges`. Binds S18-31Q.
- **(Batch 9) An unrouted folder is a finding against the table.** `route-reviewers.py` routes by folder where a concern lives in one, and `ship-pr` says so. Binds S18-32.

### Batch 10 — Kit VoiceOver

- **(Batch 10) The kit speaks; call sites do not opt in.** A danger `PVCallout`, `PVErrorText` and a `PVField`'s error announce when their text appears or changes after the first render; `announces: false` stays for a static explanation present on load. The shared popup list speaks the highlighted row with its position, and the result count or "No matches" when results land, once for the omnibar and every combo box. A kit text control inside a `PVField` exposes its error to VoiceOver and shows a mark that is not colour. Binds S18-34, S18-35, S18-36.

### Batch 11 — Boards and the test fake

- **(Batch 11) One place fills a citation's built-ins.** A `sourcemetadata` helper fills every built-in for the boards and the renderer, and reads a Citation's owners from `catalogmodel`, not a literal. Binds S18-37.
- **(Batch 11) The fake holds data, not rules.** `FakeStore` returns what a test seeded and composes no write effects (`.cursor/rules/swift-tests.mdc`). A test that needs an engine rule reads a Go-written fixture, as `MetadataDraftHostParityTests` reads `draft_board_scenarios.json`. New fake scripting uses one hook keyed by `CoreMethod`; existing callers move when next touched. Binds S18-24Q, S18-38, S18-39.

## PR map

| PR | Title | Slice | Scope | Brief | Depends on | Plan | Status |
| --- | --- | --- | --- | --- | --- | --- | --- |
| S18-01 | One list of unsaved work behind navigation | 1 | Preparatory, Swift: the kit's list of unsaved work and the leave check, which holds the one held leave; `WorkspaceNavigation` asks the check; Promote and the Source type page add entries in place of their guards; the composer joins as an entry that asks itself. Navigation behaves as today | — | — | [plan](prs/S18-01-unsaved-work-list.md) | Landed #1075 |
| S18-02 | An inline edit keeps its draft through a reload | 1 | Swift: the shared inline draft; the Source page's title, type, description, note and credibility editors use it and add entries; the live metadata board joins from the page's side; the reload resets go; leaving with a dirty edit asks | — | S18-01 | [plan](prs/S18-02-inline-drafts.md) | Landed #1081 |
| S18-03 | Quit, close-window and Sign out ask before discarding | 1 | Swift: `applicationShouldTerminate`, the window's close and Sign out each give the check a step | — | S18-01 | [plan](prs/S18-03-leaving-the-window-asks.md) | Landed #1083 |
| S18-04 | A save in flight holds a leave | 1 | Swift: the check holds a leave while an entry is saving; Promote's Done adds a saving entry and navigates only when still on Promote; Done is off until the first load | — | S18-01, S18-34 | [plan](prs/S18-04-saves-hold-a-leave.md) | Landed #1093 |
| S18-05 | Sheets and the Metadata fields page join the list | 1 | Swift: a dirty sheet joins as an entry that asks itself, through `PVSheetClose`; the Metadata fields page's draft becomes an inline draft | — | S18-01, S18-02 | [plan](prs/S18-05-sheets-join-the-list.md) | Landed #1101 |
| S18-06 | A Source page save changes only its rows in the cache | 2 | Swift: one declared patch for notes, credibility, Artifacts and board rows on `.sourceWorkspace`; the page reads the handle; `.mutatedSourceWorkspace` and `setWorkspace` go; `add-workspace-place` rewritten | — | S18-02, S18-07 | [plan](prs/S18-06-source-page-cache-patches.md) | Landed #1089 |
| S18-07 | A patch does not hide a failed reload | 2 | Swift: `QueryHandle` clears an error only on a whole value; a failed reload behind a value marks the key stale | — | — | quick-pr | Landed #1077 |
| S18-08 | A failed Source page read shows its error and Try again | 2 | Swift: the page leaves only when the Source is gone; any other failure, first read or reload behind the page, shows the retry callout of brief S18-D3; the Conclusion pages' read fold becomes shared | [S18-D3](design/archive/S18-D3-source-page-read-failure.md) | S18-06, S18-34, S18-D3 | [plan](prs/S18-08-source-page-read-failure.md) | Landed #1096 |
| S18-09 | The Metadata fields list uses the declared row patch | 2 | Go and Swift: a field delete reports `Deleted`; `.metadataFieldsList` gains the row and deleted-row slots; `patchFieldsList` and `.deletedMetadataField` go | — | — | [plan](prs/S18-09-metadata-fields-row-patch.md) | Landed #1109 |
| S18-10 | Card positions are their own cached value | 3 | Go and Swift: the live cells are their own cached value and a move patches only them, so a move rebuilds no card text; a deleted graph's cached values leave with it, and hidden graph keys count toward the cap | — | — | [plan](prs/S18-10-card-positions.md) | Landed #1106 |
| S18-11 | Property usage counts are their own key | 3 | Go and Swift: the Properties page's "used by" counts get their own read and key; `.propertiesWorkspace` stops following `property_usage` | — | — | [plan](prs/S18-11-property-usage-key.md) | Landed #1111 |
| S18-12 | An unreadable identity file reads as no identity | 4 | Go: `identity.Load` moves an unreadable file aside and answers not found; both identity files are written atomically | — | — | quick-pr | Landed #1113 |
| S18-13 | A project that fails to open stays on choose-file | 4 | Swift and Go: relaunch enters the workspace only on an opened project; the failure, on relaunch or on a picked folder, is an inline message naming the folder with Try again; a catalog that is not SQLite reads as not a project; the copy says "project" | S18-D1 | S18-34, S18-39, S18-D1 | [plan](prs/S18-13-open-failure-stays-on-choose-file.md) | Landed #1123 |
| S18-14 | Close project, and Sign out asks first | 4 | Swift: a Close project command back to choose-file, keeping the identity; Sign out confirms, after the unsaved-work question | [S18-D4](design/archive/S18-D4-sign-out-and-close-project.md) | S18-01, S18-03, S18-D4 | [plan](prs/S18-14-close-project-and-sign-out-asks.md) | Landed #1129 |
| S18-15 | Closing a project waits for its running call | 4 | Go and Swift: `Close` and `CloseAll` close before they forget; `WorkspaceSession` cancels its tasks on leave | — | — | [plan](prs/S18-15-close-waits-for-running-call.md) | Landed #1137 |
| S18-16 | Stored originals are read-only, and Open uses a copy | 5 | Go and Swift: objects installed read-only; Open hands the other app a temporary copy; a one-off command for existing objects | — | — | [plan](prs/S18-16-read-only-originals.md) | Landed #1117 |
| S18-17 | A commit is on disk before its files are purged | 5 | Go: full sync in `dsn`, asserted; the measured cost of a card drop and a Promote Done | — | — | quick-pr | Landed #1126 |
| S18-18 | A hard original never fails the page or a saved edit | 5 | Go: a thumbnail that cannot be staged is skipped and logged; a corrupt object is remembered; the new thumbnail's search document is written in the transaction; the caches doc lists the refusals | — | — | [plan](prs/S18-18-hard-original-never-fails.md) | Landed #1133 |
| S18-19 | A panic after commit is handled like an error | 5 | Go: `Notify` and the after-commit step recover a panic, drop every listener, log the stack and return the write as saved | — | — | quick-pr | Landed #1138 |
| S18-20Q | The decode budget counts bit depth | 5 | An 8000×8000 16-bit PNG allocates 490 MiB for one thumbnail, because `raster.decode` caps pixels and assumes 4 bytes each; scale the budget by bytes per component | — | — | `quick-pr` | Landed #1142 |
| S18-21Q | Search reads the first 16 words | 6 | A 2,000-word omnibar query holds the catalog session for 42 s to 2 min, because `tokenize` has no cap; keep the first 16 tokens and 512 characters, in Go | — | — | `quick-pr` | Landed #1144 |
| S18-22 | Promote keeps each Subject's ranking across a save | 6 | Go: the candidates memo keeps each ranking with the values it ranked and no longer drops per graph; a same-graph budget test | — | — | [plan](prs/S18-22-promote-keeps-rankings.md) | Landed #1121 |
| S18-23 | Promote queues every nomination | 6 | Go: `graphalign.place` queues a second bridge's nominations; the invariant test shuffles each list; the row carries its bridge and the page names its role (proto, Swift) | — | — | [plan](prs/S18-23-promote-queues-every-nomination.md) | Landed #1147 |
| S18-24Q | A move reports the Citation boards it changes | 7 | After a move, the composer's cached Citation lists keep the old Source's inherited values, because `evidence_graphs` and `artifacts` report no `citation_boards` read on a change of Source; add the read to both entries | — | — | `quick-pr` | Landed #1150 |
| S18-25 | Search follows a renamed field or event type | 7 | Go: search paths from a metadata field's label and a term's label to the documents that copy them; a registry test | — | S17-01 | [plan](prs/S18-25-search-follows-renames.md) | Landed #1154 |
| S18-26Q | A credibility change reaches every member | 7 | A grade change leaves the old credibility on a handle whose Subject has no Observations, because the signal follows Observations and the stored value follows `subjects.source_id`; follow the Subject | — | — | `quick-pr` | Landed #1163 |
| S18-27 | The cache verify run is a gate | 8 | Go and scripts: the list-merge fixture valid under Verify and compared after a drop; Verify covers the vocabulary, labels and activity; the gate runs verify mode; the caches doc test holds Lifetime and Cap; the fixture files non-subject roles, with new baselines | — | — | [plan](prs/S18-27-cache-verify-gate.md) | Landed #1157 |
| S18-28 | A cache read inside a write fails instead of hanging | 8 | Go: a read on the catalog's graph or `Catalog.DB()` while a write is open returns an error | — | — | [plan](prs/S18-28-read-in-write-errors.md) | Landed #1165 |
| S18-41 | The Promote timing project looks like real data | 8 | Go tests: `TestLargeSourceBudgets` splits into smaller tests where a unit or integration test covers the case; the large project is rebuilt in the dogfood project's shape at the Scale with a realistic tree depth; budgets are set from it; the large-project tests rejoin the verify run | — | S18-27 | [plan](prs/S18-41-realistic-timing-project.md) | Landed #1161 |
| S18-40Q | A write at a busy place re-reads less | 8 | Locating, unpromoting or deleting a location at a place with thousands of events re-reads every event there, because the search index's dependents lookup returns every location association at the place; leave associations out, in Go | — | S18-41 | `quick-pr` | Landed #1162 |
| S18-42 | A proposal at a busy place compares less | 8 | Go: `graphalign` narrows the canonical links it compares an unplaced neighbor against at a busy place, so a warm proposal located there comes under `budgetWarm` | — | S18-41 | — | Descoped (2026-12-05) |
| S18-29 | Skills name the audited write path | 9 | Docs and Go: the value skills name `PutTx` in `writes.Run`; the unused `Insert` and `UpdateTx` go; the `Begin` test's exemption narrows; five stale skill and README lines corrected | — | — | [plan](prs/S18-29-skills-name-audited-write.md) | Landed #1169 |
| S18-30 | Name formats and aliases update from a signal | 9 | Go and docs: a `name_rules` list on the name tables that both entries drop on (and its Swift `CatalogList` case); `Invalidate` and `AddProductNicknames` go; `use-catalog-session` and the caches doc corrected | — | — | [plan](prs/S18-30-name-rules-signal.md) | Landed #1175 |
| S18-31Q | Suggested-field writes go through `writes.Run` | 9 | Go: `AppendSuggestion` and `DeleteSuggestion` take a transaction and return a change | — | — | `quick-pr` | Landed #1177 |
| S18-32 | Reviewer routing and the lenses learn from the audit | 9 | Scripts and skills: routes for the session cache, the Swift decoders and `core/citationformat`; an unrouted folder is a finding; the audit's review classes added to the lenses' Known traps | — | — | `quick-pr` | Landed #1181 |
| S18-33 | The guidance check resolves paths and reads the client docs | 9 | Scripts: `check-guidance-names.py` resolves backticked repo paths and reads the patterns doc, the layers doc and the kit README | — | — | — | Scoped |
| S18-34 | Errors are spoken by default | 10 | Preparatory, Swift kit: danger callouts, error text and a field's error announce unless told not to; the per-site opt-ins go | — | — | [plan](prs/S18-34-errors-spoken-by-default.md) | Landed #1087 |
| S18-35 | The highlighted option is spoken in Find and combo boxes | 10 | Swift kit: the shared popup list speaks the highlighted row, its position and the result count, for the omnibar, every combo box and the format completion list; a remote combo box highlights its first hit when results arrive | — | — | [plan](prs/S18-35-highlighted-option-spoken.md) | Landed #1171 |
| S18-36 | An invalid field says so | 10 | Swift kit: a text control in a `PVField` exposes its error to VoiceOver and shows a mark that is not colour | S18-D2 | S18-D2, S18-34 | — | Scoped |
| S18-37 | A board and its citation fill built-ins from one place | 11 | Go: one `sourcemetadata` helper fills the built-ins for boards and renders; a Citation's owners come from `catalogmodel` | — | — | [plan](prs/S18-37-one-place-fills-builtins.md) | Landed #1179 |
| S18-38 | The fake seeds what Go composes | 11 | Swift tests: `FakeStore`'s name reconciliation, title choice (S17-16), record counts, list order, composed move effects, Property delete rules (S18-11) and invented subject type presentations (S17-02) go; tests seed values or read a Go-written fixture; one seeded read and the typed not-found code | — | S17-02, S17-16 | [plan](prs/S18-38-fake-seeds-what-go-composes.md) | Planned |
| S18-39 | One scripting hook for the fake | 11 | Preparatory, Swift tests: an error, hold and call hook keyed by `CoreMethod`; `add-swift-test` names it | — | — | [plan](prs/S18-39-fake-script-hook.md) | Landed #1103 |
| S18-99 | Spike close / docs | — | The ship logs' follow-ups triaged, [`archive-docs`](../../../.agents/skills/archive-docs/SKILL.md) | — | all | — | Scoped |

## Design track

| Brief | View | Gates | Notes |
| --- | --- | --- | --- |
| S18-D1 | Onboarding choose-file: the state after the saved project failed to open (the folder named, the reason, the way forward), in place of the toast | **S18-13** | Reuses the kit callout |
| S18-D2 | The kit's text controls when invalid: a mark that is not colour, on `PVInput`, `PVTextArea`, `PVSelect` and `PVComboBox` | **S18-36** | Kit only. S18-34 and S18-35 change what is spoken and nothing drawn, and are not gated |
| [S18-D3](design/archive/S18-D3-source-page-read-failure.md) | Source page: the state when its read failed for a reason other than "not found", first read or reload behind the page (where the error and Try again sit, at Regular and Wide) | **S18-08** | Reuses `PVRetryCallout`. The Source page has no section host to place it, as the Conclusion pages have |
| [S18-D4](design/archive/S18-D4-sign-out-and-close-project.md) | Sign out: its confirm, over the workspace and over onboarding's footer; the Close project command | **S18-14** | The kit confirm with new copy, and a menu item |

Not gated: the leave confirm (S18-01, S18-03) is today's `workspaceLeaveConfirm` with a longer sentence, which is copy only. S18-04's Done, off until the first load, is not gated: Promote already draws Done disabled (user, 2026-12-02).

## Slices

**✎ = design brief**, just before the PR it gates. **Check** = what you can verify in the app when the slice lands.

```text
BATCH 1 — Unsaved work
  S18-01  One list of unsaved work behind navigation      (preparatory)
  S18-02  An inline edit keeps its draft through a reload
  S18-03  Quit, close-window and Sign out ask before discarding
  S18-04  A save in flight holds a leave
  S18-05  Sheets and the Metadata fields page join the list
  Check: bar 1, 2 and 3.

BATCH 2 — Source page cache writes
  S18-07  A patch does not hide a failed reload
  S18-06  A Source page save changes only its rows in the cache
  ✎ S18-D3 ──▶ S18-08  A failed Source page read shows its error and Try again
  S18-09  The Metadata fields list uses the declared row patch
  Check: bar 4 and 5.

BATCH 3 — Evidence graph snapshot
  S18-10  Card positions are their own cached value
  S18-11  Property usage counts are their own key
  Check: bar 6.

BATCH 4 — Opening and closing a project
  S18-12  An unreadable identity file reads as no identity
  ✎ S18-D1 ──▶ S18-13  A project that fails to open stays on choose-file
  ✎ S18-D4 ──▶ S18-14  Close project, and Sign out asks first
  S18-15  Closing a project waits for its running call
  Check: bar 7 and 8.

BATCH 5 — Files
  S18-16  Stored originals are read-only, and Open uses a copy
  S18-17  A commit is on disk before its files are purged
  S18-18  A hard original never fails the page or a saved edit
  S18-19  A panic after commit is handled like an error
  S18-20Q The decode budget counts bit depth                (quick-pr)
  Check: bar 9, 10 and 11.

BATCH 6 — Search and Promote
  S18-21Q Search reads the first 16 words                   (quick-pr)
  S18-22  Promote keeps each Subject's ranking across a save
  S18-23  Promote queues every nomination
  Check: bar 12, 13 and 14.

BATCH 7 — Effects registry rows
  S18-24Q A move reports the Citation boards it changes     (quick-pr)
  S18-25  Search follows a renamed field or event type
  S18-26Q A credibility change reaches every member         (quick-pr)
  Check: bar 15.

BATCH 8 — Cache self-checks
  S18-27  The cache verify run is a gate
  S18-28  A cache read inside a write fails instead of hanging
  S18-41  The Promote timing project looks like real data
  S18-40Q A write at a busy place re-reads less          (quick-pr)
  S18-42  A proposal at a busy place compares less         (descoped)
  Check: bar 16.

BATCH 9 — Guidance and gates
  S18-29  Skills name the audited write path
  S18-30  Name formats and aliases update from a signal
  S18-31Q Suggested-field writes go through writes.Run
  S18-32  Reviewer routing and the lenses learn from the audit
  S18-33  The guidance check resolves paths and reads the client docs
  Check: bar 17.

BATCH 10 — Kit VoiceOver
  S18-34  Errors are spoken by default                    (preparatory: before S18-04, S18-08, S18-13)
  S18-35  The highlighted option is spoken in Find and combo boxes
  ✎ S18-D2 ──▶ S18-36  An invalid field says so
  Check: bar 18.

BATCH 11 — Boards and the test fake
  S18-37  A board and its citation fill built-ins from one place
  S18-38  The fake seeds what Go composes
  S18-39  One scripting hook for the fake                 (preparatory: before S18-13)
  Check: bar 19 and 20.

S18-99 — Spike close / docs
```

Which PRs can run in parallel: the batches are independent of each other except for these links. S18-06 waits on S18-02, since the page's resets must be gone before its saves patch the cache. S18-14 waits on S18-01 and S18-03, whose check and non-navigation leave it uses. S18-04, S18-08 and S18-13 wait on S18-34, so none adds an announce opt-in that S18-34 then deletes. S18-13 waits on S18-39, so its fake error uses the hook. S18-34 and S18-39 are small and land first. Inside Batch 1, S18-03 and S18-04 can run side by side once S18-01 lands. The four quick PRs (S18-20Q, S18-21Q, S18-24Q, S18-26Q) can ship at once. Files two PRs edit, where whichever lands second rebases: `core/database/effects/registry.go` (S18-24Q, S18-25, S18-26Q), `docs/catalog-caches.md` (S18-27, S18-30), `WorkspaceView`'s close path (S18-14, S18-15), `MetadataModel.swift` (S18-05, S18-09).

**Spike 17 is open beside this one** ([map](../spike-17/deployment-plan.md)). Overlapping PRs, ordered in both maps:
- S18-25 after S17-01, because both change `searchindex` `handles.go`.
- S18-21Q and S17-20 both change `FTSSearcher.Search` in `core/search/fts.go`; neither needs the other, and the second to land rebases.
- S18-38 after S17-02 and S17-16, because both change what `FakeStore` composes.
- S17-17, S17-07 and S17-15 wait for S18-01, S18-22 and S18-04, because both spikes change Promote.

**Spike 20 is open beside this one** ([map](../spike-20/deployment-plan.md)). S18-33 and S20-15Q both touch what `check-guidance-names.py` reads, and neither needs the other: if S18-33 lands first, its path check fails on the stale file name in `.cursor/rules/seeded-vocabulary.mdc` until S20-15Q corrects it, so S18-33's plan allows that line or S20-15Q goes first. S18-38 rewrites what `FakeStore` composes and the tests that seed it; S20-07Q, S20-09Q, S20-10, S20-11 and S20-12 add tests to the same files (`EvidenceGraphModelTests`, `PromoteModelTests`, `PropertiesModelTests`, `WorkspaceSessionTests`, `SourceMoveModelTests`, `CatalogQueryRegistryTests`, `CitationComposerModelTests`) and add no rule to the fake. Neither side needs the other, and the second to land rebases.

### Dependencies at a glance

```text
S18-01 ──▶ S18-02 ──▶ S18-05
S18-01 ──▶ S18-03 ──▶ S18-14
S18-01 ──▶ S18-04
S18-01 ──▶ S18-05
S18-01 ──▶ S18-14
S18-02 ──▶ S18-06 ──▶ S18-08
S18-07 ──▶ S18-06
S18-34 ──▶ S18-04
S18-34 ──▶ S18-08
S18-34 ──▶ S18-13
S18-34 ──▶ S18-36
S18-39 ──▶ S18-13
S18-D1 ──▶ S18-13
S18-D2 ──▶ S18-36
S18-D3 ──▶ S18-08
S18-D4 ──▶ S18-14
```

---

## PR scopes

Input to [`plan-pr`](../../../.agents/skills/plan-pr/SKILL.md). Each names its audit items; the evidence, the failing tests and the line numbers are in [the audit](app-audit.md).

### Batch 1 — Unsaved work

Design: [`unsaved-work.md`](unsaved-work.md).

#### S18-01 — One list of unsaved work behind navigation

**Ships.** The entry type and the list of unsaved work in the kit, beside `PVDiscardGate`, and the leave check in `Features/Workspace`, which holds the one held leave as a `PVDiscardGate` step; the gate gains its optional Keep editing half. `WorkspaceNavigation.hold` asks the check; `heldNavigation` goes, and `resumeHeldNavigation()` and `cancelHeldNavigation()` forward to it. `PromoteModel` and `SourceTypePageModel` add entries the check asks (the Source type page's reads its `isSaving`), and the check presents one confirm. `CitationComposerModel` joins as an entry that asks itself, through `WorkspaceLeaveGuardInstall`. Deleted: `WorkspaceLeaveAsk`, `PromoteModel.PendingLeave`, `PromoteFlow.pendingLeave`, `requestLeave` and `cancelLeave`, `L10n.Promote.leaveTitle`, `leaveDetail`, `leaveConfirm` and `leaveCancel`, and the test `leaveDetailCountsRows`. Navigation behaves as it does today; Promote's confirm takes the shared wording. `WorkspaceNavigationTests`' helpers remove the temp folders they make.
**Not this PR.** Quit, the window's close and Sign out (S18-03); holding a leave for a save in flight (S18-04); inline edits (S18-02); sheets (S18-05).
**Check.** With Promote decisions, a Source type draft or a Citation draft open, a sidebar click still asks, and each answer does what it did.
**Context.** Audit H6; rules "One list of unsaved work for the window", "An entry is asked by the check, or asks itself", "Every way of leaving asks one check, which holds one step", "The composer and the metadata board are bridged, not changed"; `macos/App/Features/Workspace/WorkspaceNavigation.swift`, `macos/App/DesignSystem/Components/Confirm/PVDiscardGate.swift`, `macos/App/DesignSystem/Components/Toast/PVToastList.swift` (the shape), `macos/App/App/ProvenenciaApp.swift`, `PromoteModel.swift`, `PromoteFlow.swift`, `SourceTypePageModel.swift`; [`add-ui-component`](../../../.agents/skills/add-ui-component/SKILL.md), [`add-workspace-location`](../../../.agents/skills/add-workspace-location/SKILL.md). Lines this makes false, updated here: [`macos-client-patterns.md`](../../macos-client-patterns.md) "Leave guard and row commits"; `add-workspace-location` on the leave guard; [`promote-graph-alignment.md`](../../promote-graph-alignment.md) on Promote's guard; the kit README's sheet dismissal section ("A place's `WorkspaceLeaveGuard` still holds the navigation that follows"); item 4 of [`ideas/multiple-windows-and-sync.md`](../../ideas/multiple-windows-and-sync.md), which lists the app-wide coordinators.

#### S18-02 — An inline edit keeps its draft through a reload

**Ships.** The shared inline draft, beside `PVInlineEdit`. The Source page's title, type, description, note and credibility editors hold their drafts in one each, and each has an entry while dirty or saving; the description's and notes' view `@State` drafts move into it. The live metadata board joins from the page's side, by an entry read from `MetadataBoardModel.hasUnsavedChanges`. `SourceIdentitySection.resetIfChanged` and the note and credibility resets in `SourcePageModel.apply` go. Leaving the page with a dirty edit asks.
**Not this PR.** The page's cache patches (S18-06); the Metadata fields page (S18-05); Properties' rename (dropped); any change under `Features/MetadataBoard`, whose own reset stays.
**Check.** Bar 1. With a description edit open, or a half-typed metadata row, a sidebar click asks; Keep editing returns to it with its text.
**Context.** Audit H5 and its failing test; rules "An inline draft outlives a reload", "Saving is reported where the state already is", "The composer and the metadata board are bridged, not changed"; `macos/App/Features/Sources/SourcePageModel.swift`, `SourceIdentitySection.swift`, `SourceNotesSection.swift`, `SourceCredibilitySection.swift`, `SourcePageDescriptionView.swift`, `SourcePageNotesView.swift`; `macos/App/DesignSystem/Components/InlineEdit/PVInlineEdit.swift`; `add-ui-component`. Updated here: `macos-client-patterns.md` (inline drafts); the kit README's row for the inline edit.

#### S18-03 — Quit, close-window and Sign out ask before discarding

**Ships.** `ProvenenciaAppDelegate.applicationShouldTerminate` (answering `.terminateLater`, and replying false on Keep editing or a failed save through the gate's second half), the window's close and Sign out each give the check a step. The window's close is caught by a router over the window's delegate, a representable beside `TrafficLightAligner`, and asks as Quit, since closing the one window quits. Sign out asks in `SignOutCoordinator.signOut()`. The composer continues a leave that is not a navigation through the one new `PendingNavigation` case. With a sheet open, the three beep and do nothing (rule "A leave that is not a navigation is refused while a sheet is open").
**Not this PR.** Holding a leave for a save in flight (S18-04); the Sign out confirm about the identity (S18-14).
**Check.** Bar 2 for ⌘Q, ⌘W and Sign out, on Promote, the Source type page, a Source page edit and a Citation draft. With nothing unsaved, each leaves at once.
**Context.** Audit H6; rules "Every way of leaving asks one check, which holds one step", "The composer and the metadata board are bridged, not changed"; `macos/App/App/ProvenenciaApp.swift`, `macos/App/Platform/SignOutCoordinator.swift`, `macos/App/Platform/TrafficLights.swift`, `macos/App/Features/Workspace/WorkspaceView.swift`.

#### S18-04 — A save in flight holds a leave

**Ships.** The check holds any leave while an entry is saving, until the save settles. Promote's Done adds a saving entry; on success it goes to the graph only when the researcher is still on Promote, else the held leave continues; on failure the leave is cancelled and the error is shown and spoken on Promote. Quit waits the same way. A wait past 30 seconds ends as Keep editing, with nothing new drawn (user, 2026-12-02). Done is off until the first load.
**Not this PR.** The composer's saves (composer: no new work). A loading state on Promote (dropped).
**Check.** Bar 3. A quick Done on opening Promote no longer says the catalog changed.
**Context.** Audit H7, L29; rules "Every way of leaving asks one check, which holds one step", "Saving is reported where the state already is"; `macos/App/Features/Promote/PromoteFlow.swift`, `PromoteModel.swift`, `PromoteView.swift`. Fan-out: one entry per save.

#### S18-05 — Sheets and the Metadata fields page join the list

**Ships.** A dirty sheet joins the list as an entry that asks itself: the check hands it the step, and the sheet shows its own Discard changes question through `PVSheetClose`, so Sign out or ⌘[ with a dirty Add Source sheet asks (macOS refuses ⌘Q while a sheet is up); a running sheet reports saving. A presented sheet is asked before the place beneath it. No call site of `pvSheet(isDirty:)` changes. `MetadataModel`'s draft becomes an inline draft: selecting another field with an unsaved edit asks, and a reload of the fields list does not replace the draft.
**Moved here from S18-04.** The after-save navigation of `SourcesListView` Add Source, `SourceCopyDialog`, `SourceMoveDialog` and `SourceTypePageModel.open(copy:)` moves to `WorkspaceNavigation.goAfterSave(from:to:)`, so a leave asked during their save is not overridden. The Metadata page's Add field joins them (plan).
**Not this PR.** Any composer file: its dialogs join as every sheet does and are asked before the composer's own guard, which then asks about what is left. The fields list's patch (S18-09).
Since S18-01 a self-asking entry's `PVUnsavedReply` answers only for its own turn (`WorkspaceLeaveCheck` `turn` token), but the composer's bridge (`WorkspaceNavigation.resumeHeldNavigation` / `cancelHeldNavigation`) calls `proceed()` and `keepEditing(showing:)` with no token: with a dirty sheet or asked entry beside the composer, the composer's confirm writing nil after its Discard can clear the next question. Route the bridge through a turn-scoped reply without touching a composer file, with a test (S18-01 ship log, CON-3 round 2).
Navigation (⌘[, ⌘], the history menu) asked while a sheet is open holds the move behind a question the window cannot draw over that sheet; this PR settles how every leave meets an open sheet, Quit and Sign out included, which S18-03 refuses outright (user, 2026-12-01).
**Check.** Bar 2 with a dirty sheet up. On Metadata, edit a field's description and click another field: the confirm; Keep editing keeps the text.
**Context.** Audit L32; rules "An entry is asked by the check, or asks itself", "An inline draft outlives a reload", "Saving is reported where the state already is"; `macos/App/DesignSystem/Components/Panel/PVSheet.swift`, `macos/App/Features/Metadata/MetadataModel.swift`, `MetadataListPane.swift`. Updated here: the kit README's sheet dismissal section.

### Batch 2 — Source page cache writes

Design: [`unsaved-work.md`](unsaved-work.md#4-a-pages-own-save-changes-its-rows-in-the-cache).

#### S18-07 — A patch does not hide a failed reload

**Ships.** `QueryHandle.modifyValue` bumps `revision` and leaves `status` and `error`; only a whole value clears them. A reload that fails behind a value marks the key stale, so the next `query` reloads.
**Not this PR.** New patches (S18-06); showing a refresh failure on the Persons, Events and Places lists, which hide one today and need a brief ([idea](../../ideas/person-page-followups.md)).
**Check.** The audit's `aPatchKeepsAFailedReloadOwed` passes: a key whose reload failed is still failed and stale after one of its rows is patched, and its next visit reloads it.
**Context.** Audit M6; rule "Only a whole reload clears a failure"; `macos/App/Features/Workspace/Session/QueryHandle.swift`, `WorkspaceSession.swift`. Updated here: the `QueryHandle` row in `macos-client-patterns.md`.

#### S18-06 — A Source page save changes only its rows in the cache

**Ships.** One mutation that carries the written note, credibility assessment, Artifact or metadata board rows, and one declared patch for it on `.sourceWorkspace`; `.wroteMetadataBoard`, `.metadataBoard()` and `applySavedMetadata` go. `SourcePageContext.workspace` reads the handle; `setWorkspace`, the sections' hand patches and `.mutatedSourceWorkspace` go. The metadata board's reset still compares against the rows the board last showed; those rows are kept without a page copy (`SourcePageMetadataHost`'s `entries` setter writes into the page's copy today). At 500 Artifacts a note save issues no read.
**Not this PR.** The Sources list; any file under `Features/MetadataBoard`; `inherited_values` and `source_holdings`, which still reload what they name.
**Check.** Bar 4, with a model test that counts `getSourceWorkspace` calls across a note add, edit and delete, a credibility save and an Artifact rename.
**Context.** Audit H15; rules "A page's own save changes its rows in the cache and reloads nothing", "The page reads the cached value"; `macos/App/Features/Sources/SourcePageContext.swift`, `SourcePageModel.swift`, `SourceNotesSection.swift`, `SourceCredibilitySection.swift`, `SourceArtifactsSection.swift`, `SourcePageMetadataHost.swift`, `macos/App/Features/Workspace/Session/CatalogQueryRegistry.swift`, `CatalogQueryPatch.swift`, `CatalogMutation.swift`. Lines this makes false, updated here: [`add-workspace-place`](../../../.agents/skills/add-workspace-place/SKILL.md) lines 40, 167–168 and 177; cache contract rule 2 in `macos-client-patterns.md`; the Swift rows of [`catalog-caches.md`](../../catalog-caches.md).

#### S18-08 — A failed Source page read shows its error and Try again

**Ships.** The page leaves for the Sources list only when its read or a reload answers `sources.not_found`, or `model.gone` is set. Any other failed first read shows `PVRetryCallout`, placed as brief S18-D3 draws it, whose Try again re-reads the page key; a reload that fails behind the shown page shows the same notice in the header above the rows (user, 2026-12-02). The fold the Conclusion pages use (`ConclusionDetailPresentation`) becomes the shared `ReadPresentation` that both read. `FakeStore.getSourceWorkspace` answers an id it does not hold with `sources.not_found`, as the engine does, in place of a blank Source; the session test that relied on the blank one seeds a Source.
**Not this PR.** Missing-Source errors raised outside the page context ([idea](../../ideas/source-page-followups.md)).
**Check.** Bar 5's first sentence, by a model test that a failed read with `internal.unknown` does not leave, and one that a failed reload keeps the rows with the error beside them.
**Context.** Audit M9; rule "A page leaves only when its entity is gone"; `macos/App/Features/Sources/SourcePageView.swift`, `SourcePageModel.swift`.

#### S18-09 — The Metadata fields list uses the declared row patch

**Ships.** `.metadataFieldsList` gains a row patch for a created or updated field and the deleted-rows slot, as `.sourceTypesList` has; `MetadataModel.patchFieldsList` goes. One write issues at most one list read. A field delete reports `Deleted` in its effects, and `.deletedMetadataField` goes: the Source pages and Citation lists that hold the field follow the effects (user, 2026-12-02).
**Not this PR.** Whether the page's own write still needs the `source_vocabulary` reload: the plan decides after counting. Turning `.updatedMetadataField` into a registry line, which needs the engine to report the Source pages a relabel restates ([idea](../../ideas/catalog-query-layer.md)).
**Check.** A `MetadataModel` test counts `listMetadataFields` calls for a create, an edit and a delete.
**Context.** Audit M31; rule "A list's own write uses a declared patch"; `macos/App/Features/Metadata/MetadataModel.swift`, `CatalogQueryRegistry.swift`.

### Batch 3 — Evidence graph snapshot

#### S18-10 — Card positions are their own cached value

**Ships.** Positions are a cached value of their own (`.evidenceGraphPositions`), which the placed snapshot reads beside the content snapshot; `EvidenceGraphRows` keeps the cells read with the content, which a move never writes, so a Subject the rows hold is placed before the positions load (the composer awaits only the rows). A move changes placement only; `evidenceGraphText` and the composer vocabulary keep their value. The confirming patch after a position write is skipped when the cell already matches. A drop of k cards issues k position writes, as today, and rebuilds no card text. A graph's cached values leave with it: `evidence_graphs` reports its delete, the graph's keys and positions declare `deletedWith` for it, and the hidden-entity cap counts graph keys, so a visited graph's rows, snapshot and card text no longer stay until the window closes. A Source delete names each of its graphs: 60 for a census Source.
**Not this PR.** Drag performance inside `GraphCanvas`; a keyboard model for the canvas (dropped); a Property rename reaching a visited canvas ([idea](../../ideas/evidence-graph-followups.md)).
**Check.** The audit's build-count test reads 1; dragging a card on a large graph draws as before; a session test that deleting a graph, or its Source, evicts the graph's hidden keys.
**Context.** Audit M14; the note "Evidence graph keys live for the window" (S16-27 review); rules "A derived value's inputs are the keys whose change it shows", "A graph's cached values leave with the graph"; `core/database/effects/registry.go`, `macos/App/Features/Workspace/Session/CatalogQueryRegistry.swift`, `CatalogMutation.swift`, `WorkspaceSession.swift`; `macos/App/Features/EvidenceGraph/EvidenceGraphModel.swift`, `macos/App/Features/Workspace/Session/EvidenceGraphSnapshot.swift`, `WorkspaceSession+EvidenceGraphs.swift`. Updated here: cache contract rule 5 in `macos-client-patterns.md`; `catalog-caches.md`.

#### S18-11 — Property usage counts are their own key

**Ships.** The Properties page's "used by" counts come from their own read and key, which follows `property_usage` and is `.markStale` when hidden. `.propertiesWorkspace` follows only labels and structure, so a Citation save that adds an Observation reloads no vocabulary and rebuilds the graph's snapshot once. The counts read is one grouped count over Observations (5.6 ms at 100,000), run only while the Properties page is shown or next shown. The read takes a vocabulary kind (`GetUsedBy`), and a term write reports `property_usage` too; Source types and metadata fields keep their in-row counts (user, 2026-12-02).
**Not this PR.** The Properties page's loading state (dropped).
**Check.** Bar 6's last two sentences; a session test that an Observation write leaves `.propertiesWorkspace` settled.
**Context.** Audit M5; rule as S18-10; `CatalogQueryRegistry.swift`, `PlaceRegistry.swift`, `macos/App/Features/Properties/PropertiesModel.swift`, `core/database/properties/properties.go`, `api/ffi/handlers/subject_defs.go`; [`add-ffi-handler`](../../../.agents/skills/add-ffi-handler/SKILL.md), [`add-workspace-place`](../../../.agents/skills/add-workspace-place/SKILL.md).

### Batch 4 — Opening and closing a project

#### S18-12 — An unreadable identity file reads as no identity

**Ships.** `identity.Load` moves a file that does not decode or validate aside and answers `ErrNotFound`; the active-project file reads the same way. `writeJSONFile` writes a temp file in the same folder, syncs it and renames it. The existing "corrupt identity json" tests change to expect a first run.
**Not this PR.** Any new onboarding control or notice: first run is the fallback.
**Check.** Bar 7.
**Context.** Audit H8; rule "An unreadable identity file is a missing one"; `core/identity/identity.go`, `active.go`, `jsonfile.go`, `core/onboarding/complete.go`, `open.go`. Updated here: [`user-identity-model.md`](../../user-identity-model.md) lifecycle.

#### S18-13 — A project that fails to open stays on choose-file

**Ships.** `OnboardingModel.load` enters home only when `projectInfo` succeeded. On a failure it clears the active project and stays on choose-file, in open mode with the folder preselected, with the message of brief S18-D1 and Try again. A hand-picked folder that fails to open shows the same message, not a toast (user, 2026-12-03). `database.Open` answers a catalog file that is not SQLite with `catalog.not_a_project` (user, 2026-12-03). The open failures' copy says "project" and names the next step. The fake's `projectInfo` error is scripted through the hook of S18-39; `installIdentity` joins the hook and the tests' `ThrowingStore` goes.
**Not this PR.** Close project and the Sign out confirm (S18-14); toast lifetime in the kit (dropped).
**Check.** Bar 8's first sentence; the audit's `loadWhenActiveProjectFailsToOpenStaysOnChooseFile` passes, with the inline failure in place of its toast expectation.
**Context.** Audit H9, L36, L38; rule "The workspace mounts only on an opened project"; `macos/App/Features/Onboarding/OnboardingModel.swift`, `OnboardingChooseFileView.swift`, `macos/App/Platform/L10n.swift`; [`add-localized-string`](../../../.agents/skills/add-localized-string/SKILL.md). Updated here: `macos-client-patterns.md` on relaunch.

#### S18-14 — Close project, and Sign out asks first

**Ships.** A Close project command that returns to choose-file through the leave check and keeps the identity, with the closed project selected (user, 2026-12-03). Sign out, from the menu and from onboarding's footer, asks about unsaved work first and then shows the confirm of brief S18-D4.
**Not this PR.** A project switcher in the sidebar.
**Check.** Bar 8's second and third sentences.
**Context.** Audit H9; rule "Close project keeps the identity; Sign out asks"; `macos/App/App/ProvenenciaApp.swift`, `OnboardingModel.swift`, `OnboardingChooseFileView.swift`, `api/ffi/handlers/session.go`. Updated here: [`use-catalog-session`](../../../.agents/skills/use-catalog-session/SKILL.md) on the paths that close a session.

#### S18-15 — Closing a project waits for its running call

**Ships.** `catalogsession.Close` and `CloseAll` close a session while it is registered, then forget it. `WorkspaceSession` gains a close that cancels its tasks, gates later calls, then closes the engine's session; Close project and Sign out await it before they read or reset, and `WorkspaceView.onDisappear` calls it otherwise, so no late call reopens the catalog.
**Not this PR.** The registry lock held through the open-time warm (not raised as an item).
**Check.** Bar 8's last sentence; the audit's `TestCloseDuringDoThenDoWaits` passes; a session test that a refresh after close reaches no store call.
**From S18-14 review (PRF-1).** Close Project (`OnboardingModel.closeProject()`) reads the closed folder's info right after `removeActiveProject`, which reopens and warms the session as a click on choose-file does; `WorkspaceView.onDisappear`'s `closeCatalogSession` is not ordered against that read and can drop the warmed session, so Continue opens it again. Order the workspace close before the choose-file read, and have `FakeStore.projectInfo` mark the session held as Go does, so a test checks the held state after Close Project.
**Context.** Audit M2, L5; rule "A session closes before it is forgotten"; `core/catalogsession/session.go`, `macos/App/Features/Workspace/Session/WorkspaceSession.swift`, `WorkspaceView.swift`. Updated here: [`use-catalog-session`](../../../.agents/skills/use-catalog-session/SKILL.md) Lifecycle.

### Batch 5 — Files

#### S18-16 — Stored originals are read-only, and Open uses a copy

**Ships.** `installTemp` sets a new object read-only before the rename. Open copies the object to a temporary folder outside the project and opens the read-only copy; copies are removed at launch and at quit. The PR body gives the one-off `chmod` for the dogfood project's existing objects.
**Not this PR.** A sweep of staged temps; the Swift path walk (both dropped).
**Check.** Bar 9. Re-attaching the same file still succeeds over a read-only object.
**Context.** Audit H3; rule "Stored originals are read-only, and Open uses a copy"; `core/objectstore/objectstore.go`, `macos/App/Platform/ProjectFiles.swift`. Updated here: [`source-layer-data-model.md`](../../source-layer-data-model.md#content-addressed-storage) (`artifact-file-storage.md` is a pointer to it).

#### S18-17 — A commit is on disk before its files are purged

**Ships.** `_sync=FULL` in `dsn` and full fsync on macOS, asserted in `TestDSN`. The plan measures a card drop and a Promote Done before and after and reports both. One sync per commit.
**Not this PR.** Checking the schema before migrating (dropped).
**Check.** Bar 11; the audit's `TestCommitIsDurable` passes.
**Context.** Audit H4; rule "A commit is on disk when COMMIT returns"; `core/database/catalog.go`, `core/database/files/purge.go`. Updated here: [`catalog-deletes.md`](../../catalog-deletes.md) Policy 1.

#### S18-18 — A hard original never fails the page or a saved edit

**Ships.** `thumbnailPass.run` treats a per-job `Stage` or `Commit` failure as that thumbnail skipped, and logs the cause; once the response is built the pass fails no call, and only `SetSourceCover`'s session, before its write, can. `ErrCorruptObject` is remembered for the process until the object on disk is replaced. The search document for a new thumbnail is written inside the transaction, by `writes.RunChanges` from the effects registry: the flag `None` becomes `Unaudited` and may declare Search (user, 2026-12-03). `catalog-caches.md` lists the refusals map, held by a test.
**Not this PR.** The decode budget (S18-20Q); the two-transaction attach (dropped).
**Check.** Bar 10's first sentence; a handler test with an unreadable original where `GetSourceWorkspace` succeeds with an empty thumbnail path and `UpdateArtifact` returns its effects.
**Context.** Audit H11, L7, L18, L22; rule "After COMMIT, nothing fails the call"; `api/ffi/handlers/thumbnail_pass.go`, `core/derivatives/ensure.go`. Updated here: `use-catalog-session` Thumbnails; `catalog-caches.md`.

#### S18-19 — A panic after commit is handled like an error

**Ships.** `Catalog.Notify` recovers a listener panic and `RunChanges` recovers one from `RunAfterCommit`; each drops every listener, logs the stack and returns the write as saved, as the error path does.
**Not this PR.** A panic before commit, which still closes the session.
**Check.** A test beside `TestRunDropsListeners` with a panicking listener: the write returns no error, every listener is dropped, and the revision is saved.
**Context.** Audit M1; rule "After COMMIT, nothing fails the call"; `core/writes/run.go`, `core/database/listen.go`. Updated here: `core/writes/README.md`; `use-catalog-session` "A panicking callback".

#### S18-20Q — The decode budget counts bit depth

**Ships.** The wrong result: an 8000×8000 16-bit PNG, a 2.3 MiB file, allocates 490 MiB for one thumbnail, because `raster.decode` caps `width*height` at 64 MP and assumes 4 bytes a pixel. The fix derives the decoded bytes a pixel from `cfg.ColorModel` (16-bit colour counts double; 16-bit gray, at 2 bytes, does not), scales the budget by it, and corrects the "≈ 256 MiB" comment. A comment on each side names the other.
**Check.** Bar 10's last sentence.
**Context.** Audit M20; rule "The decode budget is bytes, not pixels"; `core/raster/raster.go`. Updated here: [`source-layer-data-model.md`](../../source-layer-data-model.md) on the decode budget.

### Batch 6 — Search and Promote

#### S18-21Q — Search reads the first 16 words

**Ships.** The wrong result: 2,000 words in the omnibar hold the catalog session for 42 s to 2 min at 3,000 Sources, because `tokenize` has no cap and each token adds queries. The fix keeps the first 16 tokens and 512 characters at the start of `FTSSearcher.Search`, in Go only, so every caller is bounded and Swift keeps no copy of the tokenizer. At most 16 trigram queries a search.
**Check.** Bar 12.
**Context.** Audit H10; rule "Search reads the first 16 words"; `core/search/fts.go`, `core/search/registry.go`.

#### S18-22 — Promote keeps each Subject's ranking across a save

**Ships.** The candidates memo keeps each Subject's ranking with the layer values it ranked. `loadCandidatesMemo` re-ranks only a Subject that is new or whose values differ, and the entry no longer drops on `Set.EvidenceGraphs`. A budget test proposes after a save on the same graph at 4,000 and 16,000 persons. After promoting one of 100 Subjects whose name no other shares, none is re-ranked; the Subjects sharing a promoted Subject's keys still re-rank through `Narrow`.
**Not this PR.** Ranking quality ([idea](../../ideas/promote-ranking.md)).
**Check.** Bar 13; the suggestions are the same as today's; the suite passes in verify mode.
**Context.** Audit H12; rule "A ranking is kept with the values it ranked"; `core/database/promotealign/index.go`, `canon.go`, `perf_test.go`, `bench_test.go`. Updated here: the `promotealign.candidates` row of `catalog-caches.md`.

#### S18-23 — Promote queues every nomination

**Ships.** `graphalign.place` gathers every link's nominations before it rescores an unplaced neighbour, and `seed` queues a listed candidate it already holds. The row carries the bridge that recorded its nominating link (`kinship.Recording.Bridges`), and the page names that bridge's role instead of the first bridge between the two Subjects (user, 2026-12-04). `TestAlignInvariants` shuffles each input list on its own with a seeded generator and includes pairs joined by several bridges.
**Not this PR.** Editing a filed bridge's type (dropped).
**Check.** Bar 14; the audit's `TestSecondBridgeNominationIsQueued` passes.
**Context.** Audit M16; rule "Alignment does not depend on the order of its inputs"; `core/graphalign/align.go`, `invariants_test.go`; [`add-match-rule`](../../../.agents/skills/add-match-rule/SKILL.md); [`promote-graph-alignment.md`](../../promote-graph-alignment.md) §5. The seeded generator is the first rule of [`ideas/matching-test-suite.md`](../../ideas/matching-test-suite.md) §2; its other rules stay there.

### Batch 7 — Effects registry rows

#### S18-24Q — A move reports the Citation boards it changes

**Ships.** The wrong result: after Move to Source, a composer opened before the move shows the old Source's inherited values and requirement flags, because `evidence_graphs` and `artifacts` report no `citation_boards` read when `source_id` changes. The fix adds the read on both entries. One read id per moved graph: 60 for a census Source moved whole.
**Not this PR.** The fake's composed move effects, which go (S18-38).
**Check.** Bar 15's first sentence; the audit's `TestMoveReportsCitationBoards` passes.
**Context.** Audit H13; rule "A read, a search document and a handle path follow every write that changes what they show"; `core/database/effects/registry.go`. Updated here: `core/database/effects/README.md`.

#### S18-25 — Search follows a renamed field or event type

**Ships.** A Source document path from a metadata field's label to the Sources that hold a value of it, and a path from a term's label to the handles that read the term. A registry test holds that every column a projector copies from a vocabulary table has a path. A rename of a field held by every Source reprojects up to 3,000 Source documents in its transaction; the plan measures that and the term case at the Scale.
**Not this PR.** Drift detection in `NeedsRebuild` (the audit raised no fix for it; dropped). Search kinds owning their columns ([idea](../../ideas/search-index-followups.md)): the registry test here lists the copied vocabulary columns by hand.
**Check.** Bar 15's second sentence; the audit's two rename tests pass against `RebuildAll`.
**Context.** Audit M10, which is also the parked term-rename note (Spike 14 map review K-12); rule as S18-24Q; `core/database/effects/registry.go`, `core/database/searchindex/searchindex.go`, `handles.go`; [`add-searchable-kind`](../../../.agents/skills/add-searchable-kind/SKILL.md).

#### S18-26Q — A credibility change reaches every member

**Ships.** The wrong result: after a grade change, a handle whose Subject has no Observations keeps the old credibility on its node, because the signal finds handles through Observations and the stored value follows `subjects.source_id`. The fix makes the assessment's `Handles` follow the Subject's Source and drops `sqlHandlesForSource` if nothing else reads it. A grade change reloads the handles with a member Subject in that Source: every promoted person of 60 household graphs for a census Source.
**Check.** Bar 15's last sentence.
**Context.** Audit L1; rule as S18-24Q; `core/database/effects/registry.go`, `core/database/graphcache/load.go`.

### Batch 8 — Cache self-checks

#### S18-27 — The cache verify run is a gate

**Ships.** `bulkCanon`'s rows are valid under Verify, and it files a share of non-subject roles (a witness, an informant), so `catalog_search_inputs` and the event key count show a participation's input; the benchmark baselines in `catalog-caches.md` are taken again, once, in this PR. `TestListMergeMatchesReload` compares against a reload after `Graph().Drop()`; W4 and W5, which re-read the city's events once the fixture is valid, get a 250 ms ceiling (user, 2026-12-04). `Verify` compares the vocabulary, the label map and each loaded activity map with a fresh read, and in verify mode a mismatch fails the write. The fixtures that write behind the cache in five other packages are made valid. `check-pr.sh` and CI run the Go suite in verify mode. `TestCacheDocListsEveryEntry` also holds each row's Lifetime and Cap.
**Not this PR.** A clean build in the gate.
**Check.** Bar 16's first two clauses.
**Context.** Audit M3, L2; the fixture note from S16-19 (CON-5); rule "Verify covers every cache and is a gate"; `core/database/graphcache/verify.go`, `core/database/promotealign/listmerge_test.go`, `bench_test.go`, `core/catalogsession/cache_doc_test.go`, `scripts/check-pr.sh`. Updated here: `catalog-caches.md`.

#### S18-28 — A cache read inside a write fails instead of hanging

**Ships.** While a write is open, a read on the catalog's own graph, or on `Catalog.DB()`, returns an error.
**Not this PR.** The write's own graph (`graphcache.Over`), which is unchanged.
**Check.** Bar 16's last clause; a test that reads the vocabulary inside `writes.Call` gets an error within a second.
**Context.** Audit M4; rule "A cache read inside a write is an error"; `core/database/graphcache/graph.go`, `core/database/catalog.go`, `core/writes/run.go`. Updated here: `core/writes/README.md`.

### Batch 9 — Guidance and gates

#### S18-29 — Skills name the audited write path

**Ships.** `add-date-value`, `add-name-value`, `.cursor/rules/date-values.mdc` and `.cursor/rules/name-values.mdc` name `PutTx` inside `writes.Run`, and so do the proto comments and the name model doc. `datevalues.Insert`, `datevalues.UpdateTx`, `namevalues.Insert` and `namevalues.UpdateTx` go, or move to their test packages. `TestBeginOnlyInDatabaseAndWrites` exempts `core/database` itself and a named list. Every multi-query read under `core/database` runs through `Catalog.Read` (user, 2026-12-05), and `add-catalog-query` and the writes README teach it. The stale lines in `add-ffi-handler`, `add-searchable-kind`, `add-workspace-location`, and `core/database/effects/README.md` are corrected; `registry.go:10` went with S18-25.
**Not this PR.** The cache signal (S18-30); `add-workspace-place` (S18-06).
**Check.** Bar 17's first clause; `go vet` and the suite pass with the functions gone.
**Context.** Audit H14, L39; rule "A skill names only what production calls"; `core/database/datevalues/datevalues.go`, `core/database/namevalues/namevalues.go`, `core/writes/begin_test.go`.

#### S18-30 — Name formats and aliases update from a signal

**Ships.** The name format and name alias tables report an effect, a `name_rules` catalog-wide list, mirrored by one Swift `CatalogList` case nothing follows yet (planning, 2026-12-06); `namealiases.index` and `nameformats.default` drop on it, and on `Graph.Drop`, the failure reset (planning, 2026-12-06). `namealiases.Invalidate`, `nameformats.Invalidate` and `AddProductNicknames` go; tests that called `Invalidate` drop the entry directly. `use-catalog-session` line 62 and the two rows and the "Known exceptions" line of `catalog-caches.md` say what the code does.
**Not this PR.** A name format or alias editor.
**Check.** Bar 17's second clause; a write to an alias table in a test drops both entries and the match index.
**Context.** Audit H14; rule "Every cache updates from a signal; none is dropped by hand"; `core/database/namealiases/namealiases.go`, `add.go`, `core/database/nameformats/nameformats.go`, `core/database/effects/registry.go`, `core/database/graphcache/commit.go`.

#### S18-31Q — Suggested-field writes go through `writes.Run`

**Ships.** `sourcevocab.AppendSuggestion` and `DeleteSuggestion` take a transaction and return a `source_type_metadata_fields` change; their handlers call `RunChanges`. Behavior is the same.
**Check.** `rg -n "db\.Exec" core` lists only the open-time fix-ups; the handler tests pass unchanged.
**Context.** Audit L23; rule "Every handler write goes through `writes.Run`"; `core/database/sourcevocab/sourcevocab.go`, `api/ffi/handlers/source_defs.go`. Updated here: `core/writes/README.md`.

#### S18-32 — Reviewer routing and the lenses learn from the audit

**Ships.** `route-reviewers.py` routes `macos/App/Features/Workspace/Session/` and `Platform/Memo.swift` to performance, and `BoundedImageDecode.swift`, `ImageHeaderDecode.swift`, `CachedThumbnail.swift` and `core/citationformat/` to security. `ship-pr` says an unrouted folder is a finding against the table. Each [review class](app-audit.md#review-classes) is one line in its lens's Known traps.
**Check.** Bar 17's third clause, by running the script's `path_hits` over the named paths.
**Context.** Audit H16 and its review classes; rule "An unrouted folder is a finding against the table"; `scripts/route-reviewers.py`, [`ship-pr`](../../../.agents/skills/ship-pr/SKILL.md), [`review-pr`](../../../.agents/skills/review-pr/SKILL.md) lenses.

#### S18-33 — The guidance check resolves paths and reads the client docs

**Ships.** `check-guidance-names.py` resolves backticked repo paths instead of skipping them, and `guide_files()` reads `docs/macos-client-patterns.md`, `docs/design-system-layers.md` and `macos/App/DesignSystem/README.md`.
**Check.** Bar 17's last clause: the check fails on a path that does not exist in one of the three docs, and passes on `main`.
**Context.** Audit L40; `scripts/check-guidance-names.py`, `scripts/check-guidance-names.allow`.

### Batch 10 — Kit VoiceOver

#### S18-34 — Errors are spoken by default

**Ships.** A danger `PVCallout`, `PVErrorText` and a `PVField`'s error announce when their text appears or changes after the first render. `announces: false` stays for a static explanation. The call sites that opted in drop the argument; the Properties page, the Metadata detail pane and the omnibar's failure are spoken with no edit of their own. It lands first, so S18-04, S18-08 and S18-13 add no opt-in of their own.
**Not this PR.** A Try again on the Properties load (dropped).
**Check.** Bar 18's first clause; the Add Source sheet's date line is spoken.
**Context.** Audit M24; the parked note in [`ideas/source-page-followups.md`](../../ideas/source-page-followups.md); rule "The kit speaks; call sites do not opt in"; `macos/App/DesignSystem/Components/Callout/PVCallout.swift`, `PVRetryCallout.swift`, `ErrorText/PVErrorText.swift`, `Field/PVField.swift`, `Announce/PVAnnounce.swift`; [`add-ui-component`](../../../.agents/skills/add-ui-component/SKILL.md). Updated here: the kit README on Announce.

#### S18-35 — The highlighted option is spoken in Find and combo boxes

**Ships.** The shared popup list speaks the highlighted row's label with its position when the highlight moves, and the result count or "No matches" when results land. The omnibar and every `PVComboBox` get it from the kit. A remote combo box highlights its first hit when its results arrive, as the omnibar does, so there is a row to speak; today `PVComboBox.resetActiveRow` runs before the options exist. The citation format editor's completion list speaks by the same rule, and its `announce` opt-in goes (user, 2026-12-06: the kit's copy replaces its own opening sentence). The two test suites' private `option` helpers go.
**Not this PR.** Reopening the omnibar's results with ↓ after Escape (dropped).
**Check.** Bar 18's second clause; Promote's record picker lands on its first hit when its results arrive.
**Context.** Audit M25; the kit note on a remote combo box (S16-52 review M-9); rule as S18-34; `macos/App/DesignSystem/Components/PopupList/PVPopupList.swift`, `ComboBox/PVComboBox.swift`, `macos/App/Features/Workspace/OmnibarResultsModel.swift`.

#### S18-36 — An invalid field says so

**Ships.** `PVField` passes its error down as it passes `pvFieldLabel`; `PVInput`, `PVTextArea`, `PVSelect` and `PVComboBox` expose it to VoiceOver when invalid and draw the mark of brief S18-D2.
**Not this PR.** The inline name editor's one-off hint, which the composer hosts (composer: no new work).
**Check.** Bar 18's last clause.
**Context.** Audit M26; rule as S18-34; `macos/App/DesignSystem/Components/Input/PVInput.swift`, `Field/PVField.swift`.

### Batch 11 — Boards and the test fake

#### S18-37 — A board and its citation fill built-ins from one place

**Ships.** One `sourcemetadata` helper fills every built-in from the Source, the Artifact, the graph and the Citation's label and locator; `buildBoards` and `citationrender.fillValues` both call it. A new Citation's draft board keeps no label or locator: the composer would have to send them (user, 2026-12-06: composer gets no new work). A Citation's owners are read from `catalogmodel`. Table cases cover a chain that falls back to `citation.label` and to `citation.image`, unset and set.
**Not this PR.** The board's UI (redesign idea); the reorder of dismissed rows (dropped).
**Check.** Bar 19; the audit's case passes as `TestCitationBoardBuiltins`.
**Context.** Audit M7, L13; rule "One place fills a citation's built-ins"; `core/database/sourcemetadata/sourcemetadata.go`, `annotation.go`, `core/database/citationrender/load.go`; [`citation-formats.md`](../../citation-formats.md) Rendering. Updated here: [`add-catalog-model`](../../../.agents/skills/add-catalog-model/SKILL.md) step 7 on a new metadata level.

#### S18-38 — The fake seeds what Go composes

**Ships.** `FakeStore.nameField`, `nameKey`, `recordCounts(of:)` and the derived Persons order go, and so do the default effects `moveToSource` composes; a test that needs effects sets `moveToSourceEffects`. Tests seed `seededConclusionDetails`, `seededConclusionSummaries[.person]` and the provenance replies; `ReconciledValueDisplayTests` feeds the counts it means, or reads a Go-written fixture where it needs the rule. The four seeded-read stubs become one `FakeStore.seededRead(_:entityID:)`, the thirteen raw `"conclusiondetails.not_found"` strings become `EngineErrorCode.conclusionNotFound`, and the per-key tests in `CatalogQueryRegistryTests` become one test over (key, value). The fake's Property delete refusals and impact go (tests seed `deleteImpactByID`), and `syntheticPresentation` goes: Go writes `subject_type_presentations.json` and tests that need presentations read it (user, 2026-12-07: S18-11's and S17-02's Out rows fold in here). Every fake method the PR changes moves to `FakeStore.script`.
**Not this PR.** Coded not-found errors across the rest of the fake (dropped); the fake's other delete-impact composers (idea file).
**Check.** Bar 20's first clause; the Swift suite passes.
**Context.** Audit M28, H13; the note "Person key tests and fake reads" (P-27, Person page audit); rule "The fake holds data, not rules"; `macos/App/Platform/FakeStore.swift`, `macos/ProvenenciaTests/ReconciledValueDisplayTests.swift`, `macos/ProvenenciaTests/CatalogQueryRegistryTests.swift`, `macos/ProvenenciaTests/PersonDetailTests.swift`, `.cursor/rules/swift-tests.mdc`; [`add-swift-test`](../../../.agents/skills/add-swift-test/SKILL.md).

#### S18-39 — One scripting hook for the fake

**Ships.** An error, a hold and a recorded-call hook keyed by `CoreMethod`. `add-swift-test` and `.cursor/rules/swift-tests.mdc` name the shape. It lands first, so S18-13's `projectInfo` error is its first user and adds no new `…Error` var.
**Not this PR.** Moving every existing `xError` var and hold, which move when next touched; splitting `GenealogyStore`, `GoStore` and `FakeStore` by area (dropped).
**Check.** Bar 20's last clause.
**Context.** Audit M32; rule "The fake holds data, not rules"; `macos/App/Platform/FakeStore.swift`, `CoreInvoke.swift`.
