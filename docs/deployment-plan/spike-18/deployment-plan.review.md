# Review — Spike 18 PR map

**Verdict:** Fits with changes. No blocker is open; one question is with the user.
**Rounds:** 2. **Reviewers:** maintainability (opus), a fresh one each round

## To user

- **Does S18-04's Done, off until the first load, need a brief?** (K-7) Recommendation: no. `PromoteView.swift:202` already draws Done disabled through `canFinish` whenever a target is unset, so the page shows a state it already has, for the moment before its first load. If you would rather not waive it, drop L29 from S18-04. **Answered** (user, 2026-12-02): no brief.

## Writer's own calls

Decisions the writer made that no source dictated, so the user can veto them.

- **Picks.** The Evidence graph pick is M14 (card positions), not M15 (the canvas from the keyboard), because M15 needs its own brief and bar. The engine pick is M16. M13 (PDF Find) and M27 (name-part shortcuts) were read as composer items, since only the composer hosts them.
- **H3.** Objects are read-only and Open uses a temporary copy, since the owner can unlock a read-only file in Preview.
- **H4.** Full fsync on macOS as well as `_sync=FULL`, with the cost measured before the PR ships.
- **H8.** The unreadable identity file is moved aside, one kept copy, not deleted.
- **H10.** The cap is 16 tokens and 512 characters.
- **S18-32** also writes the audit's review classes into the lenses' Known traps, as the `review-pr` audit procedure asks.
- **The metadata board joins from the page's side** (K-4), by an entry read from `MetadataBoardModel.hasUnsavedChanges`, with no change under `Features/MetadataBoard`. The alternative was to leave the board out and lose a half-typed row on ⌘Q.
- **Briefs S18-D3 and S18-D4** were added (K-7) rather than asking for a waiver.
- **S18-34 and S18-39 land first** (K-8), as preparatory PRs.
- **Names** (K-13): "inline draft" for the shared draft type and "leave check" for what every exit asks. The PR plans name the types.

## Round 1

### K-1 · blocker · The leave gate adds a second held-leave state beside `WorkspaceNavigation.heldNavigation`, when `PVDiscardGate` should hold it

**Plan:** Rule "Every way of leaving asks one gate"; "`PendingNavigation` gains a case for a leave that is not a navigation, which `resumeHeldNavigation` continues".
**Codebase:** `WorkspaceNavigation.swift` holds a leave in `heldNavigation`, with `hold(_:)`, `resumeHeldNavigation()` and `cancelHeldNavigation()`. The kit README (lines 273–276) names `PVDiscardGate` "the one held-step type for every 'ask, then do'". More copies exist: `PromoteFlow.pendingLeave`, `SourceTypePageModel.pendingLeave`, `CitationComposerModel.leaveGate`, `PVSheetChrome.gate`.
**Better shape:** One held leave, owned by the gate as a `PVDiscardGate` step. `heldNavigation` goes; the two navigation functions stay only as the composer's way in. At most one opaque `PendingNavigation` case.
**Answer:** Fixed — rule "Every way of leaving asks one check, which holds one step"; [`unsaved-work.md`](unsaved-work.md#2-one-leave-check) "One held leave"; S18-01's scope builds it, so S18-03 only adds steps.

### K-2 · blocker · S18-05's sheet entries collide with the composer bridge and with the sheet's own discard question

**Plan:** Rule "A sheet's `isDirty` is its entry"; bar 2 ("one … confirm").
**Codebase:** `CitationComposerModel.hasUnsavedDocumentWork` already counts `editSession?.isDirty` and `metadataSheetIsChanged`, the drafts its sheets pass to `pvFormDialog(isDirty:)`. `PVSheetChrome` has its own in-sheet question (`confirmingDiscard`, `PVSheetClose.run(next)`). With a sheet entry the check asks, ⌘Q over the composer's dirty dialog would ask twice, and the map did not say where a confirm presents over a sheet.
**Better shape:** Two kinds of entry: one the gate asks, and one that asks itself when handed the step. The composer and a sheet are the second kind. A sheet inside a place whose guard asks itself is covered by that guard.
**Answer:** Fixed — new rule "An entry is asked by the check, or asks itself" replaces "A sheet's `isDirty` is its entry"; bar 2 reworded so no draft is asked about twice; `unsaved-work.md` §1 and "Considered and refused" (a second confirm over a dirty sheet); S18-05's scope.

### K-3 · blocker · `pvSheet` cannot add an entry to a list that lives in the Scene or Workspace layer

**Plan:** The list "owned at the Scene"; "`pvSheet(isDirty:)` adds and removes its own entry"; the edit session with no home named.
**Codebase:** `docs/design-system-layers.md:17` ("Lower layers must not import higher ones"). `PVSheetChrome` is in `DesignSystem/Components/Panel/`. The precedent is `PVToastList`, injected through `\.pvSheetToasts`.
**Better shape:** The entry type and the list in the kit, in the `PVToastList` shape, beside `PVDiscardGate`; the gate in `Features/Workspace`; the inline draft beside `PVInlineEdit`; an entry's "show" through `pvScrollsRowIntoView(_:whenRequested:)` and `FocusClaim`.
**Answer:** Fixed — rules "One list of unsaved work for the window" and "An inline draft outlives a reload" name the homes; `unsaved-work.md` §1 "Where it lives".

### K-4 · blocker · S18-02 leaves the Source page's metadata board drafts outside the edit session and outside the list

**Plan:** S18-02 covers "title, type, description, note and credibility editors".
**Codebase:** `SourcePageModel.apply` also calls `metadata.resetIfChanged(…)`; `MetadataBoardView.swift:639` is a `PVInlineEdit` caller with drafts in `MetadataBoardModel.drafts`; `MetadataBoardModel.hasUnsavedChanges` exists.
**Better shape:** Give the board's rows an entry from `hasUnsavedChanges`, or state that the board is out and why.
**Answer:** Fixed — rule "The composer and the metadata board are bridged, not changed": the Source page adds the entry from its side and no board file changes; the board keeps its own reset, which follows its own rows. S18-02's scope and Check name the half-typed metadata row. Listed under Writer's own calls.

### K-5 · blocker · S18-24Q adds WriteEffects composition to the fake

**Plan:** S18-24Q: "makes `FakeStore.moveToSource`'s default effects mirror Go's".
**Codebase:** `.cursor/rules/swift-tests.mdc:23`: the fake "does not re-implement … WriteEffects composition". The map's own Batch 11 rule. The quick-pr fit list: "no … map working rule reversed".
**Better shape:** S18-24Q is the Go registry fix. The fake's composed default goes; tests set `moveToSourceEffects`.
**Answer:** Fixed — S18-24Q is Go only; the composed default is removed in S18-38; rule "The fake holds data, not rules" says the fake composes no write effects; audit H13's Fix line corrected.

### K-6 · blocker · S18-21Q keeps a Swift copy of the engine's token cap

**Plan:** "`CatalogSearchModel` sends no more".
**Codebase:** The tokenizer is `core/search/registry.go` `tokenize`; capping tokens in Swift means copying it.
**Better shape:** Ship the Go half only.
**Answer:** Fixed — rule "Search reads the first 16 words", S18-21Q's row and scope, and audit H10's Fix line.

### K-7 · blocker · Not-gated rulings that change how a view looks

**Plan:** "Not gated, by rule" for S18-08 and S18-14.
**Codebase:** `plan-pr` §3 and `plan-spike` §4: only a PR whose views look the same before and after is not gated. S18-08 draws a state the Source page never had, with no section host to place it. S18-14 adds a confirm with new copy and a menu command. S18-04's Done, off until the first load, changes Promote's footer while it loads. S18-03's longer sentence is copy only.
**Better shape:** A brief each for S18-08 and S18-14, or the user's waiver.
**Answer:** Fixed for S18-08 (brief S18-D3) and S18-14 (brief S18-D4): Design track, PR map, slices, dependencies, `design/README.md`. **To user** for S18-04's Done.

### K-8 · major · Infrastructure the spike builds lands after the PRs that need it

**Plan:** S18-39 and S18-34 are in the last batches; S18-13 adds a fake error var; S18-04, S18-08 and S18-13 each add per-site announcing.
**Codebase:** `FakeStore.swift` has 51 `…Error` vars. `PVRetryCallout.swift:46` passes `announces: true`; S18-34 then deletes such opt-ins.
**Better shape:** Make S18-39 and S18-34 preparatory, in Depends on.
**Answer:** Fixed — S18-04, S18-08 and S18-13 depend on S18-34; S18-13 depends on S18-39; both are marked preparatory in the map, the slices and the parallel paragraph.

### K-9 · major · Saving entries are deferred where the state already exists

**Plan:** S18-04: "Saving entries for other pages' writes: each page adds its own when it is next changed."
**Codebase:** `SourceTypePageModel.shouldHoldNavigation` has `guard isDirty, !isSaving else { return false }`, the same shape as H7; `PVSheetChrome` takes `isRunning`.
**Better shape:** Report saving once per shared type.
**Answer:** Fixed — new rule "Saving is reported where the state already is"; S18-01 (the Source type page's entry reads `isSaving`), S18-02 (the inline draft), S18-05 (`isRunning`). The deferral line is gone from S18-04.

### K-10 · major · S18-14 needs S18-03, and overlapping files are not named

**Answer:** Fixed — S18-14 depends on S18-01 and S18-03; the rebase sentence names `WorkspaceView`'s close path (S18-14, S18-15) and `MetadataModel.swift` (S18-05, S18-09); rule "Close project keeps the identity; Sign out asks" gives the order: the unsaved-work question, then the identity confirm.

### K-11 · minor · Docs and skills the Batch 1 and Batch 4 PRs make false are not listed, and some deferrals have no home

**Answer:** Fixed — S18-01 and S18-05 update the kit README's sheet dismissal section; S18-01 updates item 4 of `ideas/multiple-windows-and-sync.md`; S18-14 updates `use-catalog-session` on the paths that close a session; S18-25's drift detection is marked dropped.

### K-12 · minor · "Per window" contradicts "owned at the Scene"

**Answer:** Fixed — `unsaved-work.md` "Left for later" says the list joins the app-wide coordinators; the rule says one list serves the app's one window.

### K-13 · minor · "Edit session" and "leave gate" already name other things

**Codebase:** `CitationEditSession`, `CitationComposerModel.editSession`, `WorkspaceSession`; `CitationComposerModel.leaveGate` is a `PVDiscardGate`.
**Answer:** Fixed — "inline draft" and "leave check" throughout the map, the design and the audit.

### K-14 · minor · S18-01 does not list its deletes, and S18-03 needs a window hook that already exists

**Answer:** Fixed — S18-01's scope lists `WorkspaceLeaveAsk`, `PromoteModel.PendingLeave`, `PromoteFlow.pendingLeave`, `requestLeave` and `cancelLeave`, the four `L10n.Promote.leave…` strings and `leaveDetailCountsRows`; the confirm's sentence joins through `L10n.list`; S18-03 catches the window's close through `TrafficLightAligner`.

### K-15 · minor · S18-20Q's parity test has no single quantity to hold

**Codebase:** `ImageHeaderDecode.depthFactor` is bytes per component; `TestSwiftVocabularyMatchesGo` compares string enum cases, not a numeric rule.
**Answer:** Fixed — Go derives bytes per component, as Swift does; the parity pin is dropped for a comment on each side naming the other.

## Round 2

A fresh reviewer checked each round-1 answer against the map, the design and the code.

- **K-1 to K-10: Resolved.** Three notes came with them, each fixed in place:
  - K-4: `MetadataBoardModel.resetDrafts()` keeps an open add row and the typed flags, so it is not the board entry's discard. The rule now says leaving unmounts the page's model, which is the discard, and names the board's `savingFieldID` and `isSavingAddRow` for saving (also K-9's note).
  - K-4, for S18-06: the board's reset is fed from `SourcePageModel.apply` comparing against `context.workspace`, which `SourcePageMetadataHost`'s `entries` setter writes into. S18-06's scope now says the rows the board last showed are kept without a page copy, and its Context names the file.
  - K-10: the parallel paragraph named "three links" and left out S18-02 → S18-06. It now lists the links.

### K-16 · blocker · "A sheet inside a place whose own guard asks itself is covered by that guard" cannot be built without a composer edit, and is false for two composer dialogs

**Plan:** Rule "An entry is asked by the check, or asks itself"; `unsaved-work.md` §1; S18-05.
**Codebase:** In `CitationComposerView.swift`, `.workspaceLeaveGuard(model)` is at line 58 and all four `pvFormDialog`s are attached after it, so nothing the install sets reaches their `PVSheetChrome`. `hasUnsavedDocumentWork` does not count `customTermDialogIsDirty` or `newSubjectDialogIsDirty`. The composer's own confirm is a `pvSheet` on the same chain, so it cannot present over one of its dialogs.
**Better shape:** Drop the "covered" rule. Ask the entries that ask themselves innermost first, a presented sheet before the place beneath it, then read the place's guard again, live.
**Answer:** Fixed — the rule and `unsaved-work.md` §1 and §2 say innermost first and re-read; S18-05's scope states the order and that no composer file changes.

### K-17 · blocker · `PVDiscardGate` holds only the continue half of a held Quit

**Plan:** "The held leave is one step in a `PVDiscardGate`: … reply to `terminateLater`".
**Codebase:** `PVDiscardGate` holds one step; `keepEditing()` drops it and runs nothing. A `.terminateLater` must be answered on both outcomes.
**Better shape:** The gate holds both halves, the second optional; existing callers pass none. No separate pending reply beside the gate.
**Answer:** Fixed — rule "Every way of leaving asks one check, which holds one step"; `unsaved-work.md` "One held leave"; S18-01 adds the half to the kit type and S18-03 replies false through it.

## After the verdict (2026-12-01)

The user asked for every idea note that fits an existing PR to move into the map, with no new PRs. Eight notes or part-notes moved, each into the PR that already edits the same code ([Where the notes went](deployment-plan.md#where-the-notes-went)); S18-10 gained a working rule and became Go and Swift. The notes that overlap a PR but need more than it carries stayed in the ideas folder and are named there too. Two map lines were corrected with it: bar 5 and S18-07's Check said a list keeps its Try again, but the Persons, Events and Places lists show no refresh failure today; both now say the reload stays owed. These changes were not sent through another review round.

## Cost

Map: 10,856 words at round 1, about 11,900 at the verdict (two more Batch 1 rules, two more briefs, the deletes S18-01 lists).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 161k |
| 2 | maintainability | opus | 126k |
