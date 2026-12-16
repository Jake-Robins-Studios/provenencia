# Ship log — S19-16 Observations leave the composer

**Plan:** [`S19-16-observations-leave-composer.md`](S19-16-observations-leave-composer.md) · **Branch:** `s19-16-observations-leave-composer` · **PR:** #1291
**State:** ready

## Round 0 — implement
Head `53a5eb5ec`. lint PASS; `scripts/test.sh swift` SUCCEEDED; `scripts/test.sh go ./api/ffi` ok. Report deviations:
1. `ObservationEntryModel.warmTerms()` (no-arg) kept, not deleted: `ObservationEntryModelTests` and `EvidenceCardEntryFixtures` read it.
2. `L10n.BridgeKindCopy` `composerKind`, `composerPairHint`, `composerTermPlaceholder` now read only by tests (their keys are read inside `L10n.swift`, so the step-8 prune kept them).
3. `EvidenceGraphPlacement.maxCell(on:)` kept as planned; test-only readers.
4. Tests beyond `PlaceRegistryTests` changed because a Subject-only composer location now matches no place: `WorkspaceDestinationHostTests`, `WorkspaceNavigationTests`, `queryKeysMatchDesignTable` (+`citationsByArtifact`), `PersonDetailTests`, `SourcePageModelTests`, `L10nPluralTests`, `CitationComposerModelTests` artifact-switch load-failure tests rewritten.
5. `EvidenceGraphModelTests` gained private helper `seedSharedCitationRows` for T-4.
6. Composer, depiction and L10n work landed as one Swift commit (`99c4857a5`).

## Round 1 — review
Base `b288e9e2d`, head `53a5eb5ec`. Gate (beside review): PASS (no perf). Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers.py: all four RUN). SEC+PRF: no findings.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1, MNT-1 | CON, MNT | major | `L10n.BridgeKindCopy`, `BridgeKindDescriptor.copy` and 15 composer keys have no app reader; descriptor doc tells the next kind to add them | Fix now → F-1 | verified: `rg composerKind\|composerPairHint\|composerTermPlaceholder\|BridgeKindCopy macos` hits only L10n.swift, the descriptor decl/doc and `BridgeKindDescriptorTests`. D-11 "no dead strings" |
| CON-2 | CON | major | `add-seeded-vocabulary` SKILL.md:63 and `docs/seeded-vocabulary.md:402` still say terms are added in the composer | Fix now → F-2 | verified: both lines read as quoted |
| CON-3 | CON | major | T-4 passes on base; the D-6 case (saved row, unknown Property) has no test | Fix now → F-3 | base fallback guarded on `savedRow` too; red-first in the fix round verifies |
| CON-4 | CON | major | T-17 cannot tell page order from creation order; FakeStore `listCitationsByArtifact` is unordered | Fix now → F-4 | verified: `FakeStore.swift:3396` filters `citationsByID.values`; Go orders `ORDER BY c.id` |
| UX-2 | UX | minor | Card row Edit silently does nothing when the Properties list failed to load (D-6) | To user → **user (2026-12-16): toast on load failure** → F-5 | user chose the toast; D-6's silence stays for a genuinely unknown Property |
| CON-5 | CON | minor | D-17's `formTabOrder` test deleted, not rewritten | Fix now → F-6 | verified: `rg formTabOrder macos` empty |
| MNT-2 | MNT | minor | App members kept only for tests: `warmTerms()` (plan Deletes), `isNewCitation`, `maxCell(on:)` | Fix now → F-7 for `warmTerms()` and `isNewCitation`; `maxCell(on:)` Rejected | plan Deletes names `warmTerms()`; `maxCell` kept by the plan explicitly |
| MNT-3 | MNT | minor | Stored `armedRegionTool` settable around D-8's wrapper, skipping close-Find | Fix now → F-8 (`private(set)`; D-8's wrapper kept) | every model write is in `CitationComposerModel.swift`; `ArtifactViewer.armedRegionTool` is another type |
| UX-1 | UX | minor | Leave during Auto Transcribe on a clean Citation shows "Unsaved: " with nothing named | Fix now → F-9 (Calls made in review: new clause "a running transcription") | `shouldHoldLeave` includes `isTranscribing`; `unsavedSummary` reads only dirty state |
| MNT-4, UX-3, UX-4, CON-6 | MNT, UX, CON | nit | Stale comments in files this PR changes | Fix now → F-10 | stale comment in a changed file |

Nits (logged): `MNT-5 · CitationComposerEvidenceColumn.swift:86,413 · ordered / CitationStepMenu.ordered names a sort that no longer exists; rename listed or read from model`

### Fix plan 1

**F-1 — Delete the dead bridge-kind composer copy** (from CON-1, MNT-1)
Files: `macos/App/Platform/L10n.swift`, `macos/App/Resources/Localizable.xcstrings`, `macos/App/Features/Catalog/Connect/BridgeKindDescriptor.swift`, `macos/ProvenenciaTests/BridgeKindDescriptorTests.swift`, Landed note in the plan. Skill: `add-localized-string`.
Do: delete `L10n.BridgeKindCopy`, `BridgeKindDescriptor.copy` and every `copy:` argument. Delete the 15 keys and their catalog entries (`bridgeKindRelationship/Participation/Location/Place/OrganizationMembership/OrganizationParticipation`, `pairPersonPerson/PersonEvent/EventPlace/PlacePlace/PersonOrganization/OrganizationEvent`, `termPlaceholderRelationship/Role/Relation`). Keep `bridgeKindOther` and `bridgeEndsReading` (read by `.generic`). Drop `descriptorsCarryTheirCopy` and the `copy.composer*` expectations in `unknownBridgeReadsGeneric`. Rewrite the descriptor doc comment: a new kind is an `EvidenceBridgeKind` case, a static here and its arm in `descriptor`. Grep `.cursor/rules/`, `.agents/skills/` and `docs/` for `BridgeKindCopy` and fix any step that names it. Then rerun the D-11 fixpoint over `L10n.CitationComposer`: any member with no reader outside its own declaration goes too. Update the Landed note (it said these keys stay).
Check: `rg -n "BridgeKindCopy|composerKind|composerPairHint|composerTermPlaceholder" macos .agents .cursor docs` prints nothing; scripts/lint.sh PASS; `BridgeKindDescriptorTests` pass.

**F-2 — Two stale "added in the composer" lines** (from CON-2)
Files: `.agents/skills/add-seeded-vocabulary/SKILL.md:63`, `docs/seeded-vocabulary.md:402`.
Do: skill: "…via the card's New term sheet or the Connect sheet's New term field." Doc: name the card's New term sheet and the Connect sheet in place of the composer.
Check: `rg -n "composer" .agents/skills/add-seeded-vocabulary/SKILL.md docs/seeded-vocabulary.md` shows no term-entry claim; scripts/lint.sh PASS.

**F-3 — T-4 tests the case D-6 changed** (from CON-3)
Files: `macos/ProvenenciaTests/EvidenceGraphModelTests.swift`.
Failing test first: `editOfAnUnknownPropertyGoesNowhere`: `seedSharedCitationRows` plus an observation `obs-x` on `s1` whose `propertyID` is `"prop-unknown"` (not in the fields snapshot); `performCardAction(subjectID: "s1", actionID: EvidenceSubjectCard.editPropertyActionID(observationID: "obs-x"))`; `#expect(place == nil)`, `#expect(model.entry.editingObservationID == nil)`. Show it red against base `b288e9e2d` (it returns a composer location there), or say why that cannot be run.
Do: add it beside `editThatCannotOpenGoesNowhere` (keep that one).
Check: the test passes at head; scripts/lint.sh PASS.

**F-4 — Citations list in Go's order in FakeStore; T-17 tells page order from creation order** (from CON-4)
Files: `macos/App/Platform/FakeStore.swift` (`listCitationsByArtifact`), `macos/ProvenenciaTests/CitationComposerModelTests.swift` (`pickersListOldestFirst`, `stepperListsOnlyThisGraphsCitations`).
Failing test first: in T-17 seed `cit-a` (made first, smaller id) on page 3 and `cit-b` on page 1; expect `model.listedCitations.map(\.citation.id) == ["cit-a", "cit-b"]` and that the Artifact switch with no remembered Citation opens `cit-a`.
Do: FakeStore sorts `listCitationsByArtifact` by `id`, as Go does (`core/database/citations/citations.go:93`). Drop `.sorted()` from `stepperListsOnlyThisGraphsCitations` so it checks Go's order. Fix any other test the sort makes red by reading the new order, not by re-sorting.
Check: both tests pass; scripts/lint.sh PASS.

**F-5 — A card Edit posts the load-failure toast when the Properties list failed** (from UX-2; user decision 2026-12-16)
Files: `macos/App/Features/EvidenceGraph/EvidenceGraphModel+CardActions.swift` (~line 51), tests in `EvidenceGraphModelTests.swift`.
Failing test first: `editWhenPropertiesFailedToLoadPostsToast`: a FakeStore that fails the `propertiesWorkspace` read; `performCardAction` with an edit action id returns nil **and** `session.toasts` holds one danger toast.
Do: when `entry.open(.edit…)` refuses and the fields handle has a failure, post a danger toast with existing load-failure wording (reuse the graph's own load-failure copy if it has one, else `L10n.CitationComposer.catalogUnavailable`; no new key unless neither fits). A refusal with the fields loaded stays silent (D-6). Record the change in the plan's Landed note as a user call on D-6.
Check: the new test and F-3's test pass; scripts/lint.sh PASS.

**F-6 — `formTabOrder`** (from CON-5)
Files: `macos/ProvenenciaTests/CitationComposerModelTests.swift`.
Do: `@Test func formTabOrder() { #expect(CitationFormFocus.order == [.label, .transcription]) }` (adapt to the real API name).
Check: passes; scripts/lint.sh PASS.

**F-7 — Delete the test-only `warmTerms()` and `isNewCitation`** (from MNT-2)
Files: `macos/App/Features/Catalog/ObservationEntry/ObservationEntryModel.swift:79`, `macos/App/Features/CitationComposer/CitationComposerEntry.swift:44`, `macos/ProvenenciaTests/ObservationEntryModelTests.swift`, `macos/ProvenenciaTests/EvidenceCardEntryFixtures.swift`, `macos/ProvenenciaTests/CitationComposerModelTests.swift`.
Do: move the warm-every-term loop into a fixture helper that calls `warmTerms(for:)`, then delete the no-argument overload (as the plan's Deletes says). Replace `isNewCitation` assertions with `if case .newCitation = …` and delete the accessor. Remove deviation 1 from the Landed note if it mentions it. Leave `maxCell(on:)`.
Check: `rg -F "warmTerms()" macos` and `rg -F isNewCitation macos` print nothing; scripts/lint.sh PASS.

**F-8 — `armedRegionTool` set only through the model** (from MNT-3)
Files: `macos/App/Features/CitationComposer/CitationComposerModel.swift:141`.
Do: make `armedRegionTool` `private(set)`; D-8's `viewerArmedRegionTool` wrapper stays as the pane's binding. If anything outside the file must set it, stop on this item and report.
Check: app and tests build; scripts/lint.sh PASS.

**F-9 — The leave dialog names a running transcription** (from UX-1)
Files: `macos/App/Platform/L10n.swift` (`unsavedSummary`), `Localizable.xcstrings`, `CitationComposerModel.swift:280`, a test in `CitationComposerModelTests.swift`. Skill: `add-localized-string`.
Failing test first: `unsavedSummaryNamesRunningTranscription`: clean Citation, `isTranscribing` true → the summary contains the new clause and is not the bare "Unsaved: " prefix.
Do: `unsavedSummary(citationDirty:transcribing:)`, with new key `citationComposer.unsavedTranscribingPart` "a running transcription", joined with the citation clause the way the old clauses were joined. The model passes `isTranscribing`.
Check: test passes; scripts/lint.sh PASS.

**F-10 — Stale comments** (from MNT-4, UX-3, UX-4, CON-6)
Files: `macos/App/Features/Workspace/WorkspaceLocation.swift:44` (`observationId`: the composer ignores it now, as the `subjectId` comment says); `macos/App/Features/CitationComposer/CitationComposerEvidenceColumn.swift:23` (Done returns through the view's `.workspaceLeaveGuard`, or drop the clause); `Localizable.xcstrings` `citationComposer.done` comment ("Footer button" → the pinned Citation header's action); `api/ffi/swift_vocabulary_test.go:427-428` (drop the `return .placePartOf` composer wording).
Check: scripts/lint.sh PASS.

## Round 1 — fix
Head `9a5e4d31a`. lint PASS; `scripts/test.sh swift` SUCCEEDED (3003 tests); `go ./api/ffi` ok. F-1 to F-10 done. Red-first: F-5 shown red; F-4 `stepperListsOnlyThisGraphsCitations` red without the sort, `pickersListOldestFirst` not shown red (dictionary order matched by chance; it now pins the order); F-3 and F-9 not shown red (base lacks head's code paths / old signature). F-1 check: remaining `BridgeKindCopy` hits are only in history docs (spike-19 notes, S19-15 plan, this plan, ship log). Deviations: F-5 toast reuses `citationComposer.catalogUnavailable` (no graph copy existed), adds `EvidenceGraphModel.fieldsFailed`; F-7 makes `ObservationEntryModel.termPropertyIDs(in:)` internal for the test helper `warmEveryTerm()`; F-9 clauses joined with ", ".

Read by the orchestrator (minors, no reviewer back):
- UX-1 (F-9): **Resolved** — `unsavedSummary(citationDirty:transcribing:)`, key `citationComposer.unsavedTranscribingPart` "a running transcription".
- UX-2 (F-5): **Not resolved** — the toast reads "The catalog did not finish loading. Go back to the evidence graph and try again." while the researcher is on the evidence graph. Needs graph-own copy → Fix plan 2.
- MNT-3 (F-8): **Resolved** — `private(set) var armedRegionTool`.
- CON-5, MNT-2, the F-10 nits: left to round 2's CON and MNT, which read the same commits.

## Round 2 — review
Gate: none beside it (step 8 runs the full gate). Reviewers: CON (CON-1..4 Fix-now majors), MNT (MNT-1 Fix-now major). Skipped: UX (minors only, read above), SEC+PRF (no findings). Scope `53a5eb5ec...9a5e4d31a`.

Round 1 findings read again:
- CON-1, MNT-1: **Resolved** (CON and MNT). MNT notes the `bridgeKindOther` comment in `L10n.swift` still says "in the Citation composer and in Connect's pending title" → rides F-12.
- CON-2, CON-3, CON-5, CON-6, F-7, F-10 nits: **Resolved** (CON).
- CON-4: **Not resolved** (CON). The removed page sort read `locatorJSON` page, not `pageLabel`; both Citations have artifact-only locators, so the ref tie-break gives creation order and a restored page sort still passes.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-4 (round 2) | CON | major | T-17 still passes under the page sort | Fix now → F-11 | verified by reviewer from base `CitationComposerAuthoring.swift:263-275, 422-427` |
| UX-2 (round 2), MNT outside-lens | UX, MNT | minor | F-5 toast tells the researcher on the graph to go back to the graph; graph reads composer strings | Fix now → F-12 (Calls made in review: title "Can't edit this row") | `catalogUnavailable` text; the graph already words a failed handle via `errorMessage(_:)` with an `L10n.EvidenceGraph` title (`connectRulesError`) |

No new blockers.

### Fix plan 2

**F-11 — T-17 Citations carry locator pages** (from CON-4, round 2)
Files: `macos/ProvenenciaTests/CitationComposerModelTests.swift` (`pickersListOldestFirst` ~510, `stepperListsOnlyThisGraphsCitations` ~597).
Failing test first: seed `cit-a` (made first) with `locatorJSON: entryLocatorJSON(page: 3)` and ref `CIT-Z`, `cit-b` with `entryLocatorJSON(page: 1)` and ref `CIT-B` (helper `EvidenceCardEntryFixtures.swift:259`); same expectations (`["cit-a", "cit-b"]`, switch opens `cit-a`). Show it red by temporarily wrapping `listedCitations` in base's `stepperOrder` (`git show b288e9e2d:macos/App/Features/CitationComposer/CitationComposerAuthoring.swift` 263-275, 422-427), then revert that wrap. Give `stepperListsOnlyThisGraphsCitations` locator pages that reverse its id order the same way.
Check: both pass at head; scripts/lint.sh PASS.

**F-12 — The card-Edit load-failure toast speaks for the graph** (from UX-2 round 2, MNT outside-lens)
Files: `macos/App/Features/EvidenceGraph/EvidenceGraphModel.swift`, `EvidenceGraphModel+CardActions.swift` (~53), `macos/App/Platform/L10n.swift`, `Localizable.xcstrings`, `EvidenceGraphModelTests.swift` (`editWhenPropertiesFailedToLoadPostsToast`). Skill: `add-localized-string`.
Do: replace `fieldsFailed: Bool` with `fieldsError: String?` = `errorMessage(session.queryHandle(fieldsKey) as QueryHandle<PropertiesSnapshot>?)`, beside `connectRulesError`. The refusal posts a danger toast titled with a new `L10n.EvidenceGraph.editUnavailableTitle` (key `evidenceGraph.editUnavailableTitle`, "Can't edit this row", comment: toast title when a card row cannot open because the Properties list failed to load) and message `fieldsError`. The graph no longer reads `L10n.CitationComposer.catalogUnavailable`. Update the test to expect that title. Also fix the `bridgeKindOther` comment in `L10n.swift` (and its catalog comment if it says the same) to name Connect only. Update the Landed note's F-5 line.
Check: `rg -n "CitationComposer.catalogUnavailable" macos/App/Features/EvidenceGraph` prints nothing; tests pass; scripts/lint.sh PASS.

## Round 2 — fix
Head `8a9e5fed1`. lint PASS; `scripts/test.sh swift` (EvidenceGraphModelTests, CitationComposerModelTests, L10nPluralTests: 179 tests) passed. F-11: shown red under base's `stepperOrder` (both tests), then green. F-12: `fieldsError: String?` replaces `fieldsFailed`; toast titled `L10n.EvidenceGraph.editUnavailableTitle` "Can't edit this row" with the load error; `bridgeKindOther` comment fixed.
Read by the orchestrator: CON-4 **Resolved** (red shown); UX-2 **Resolved** (`EvidenceGraphModel+CardActions.swift:53-56`, no `CitationComposer` key read from the graph).

Nits (logged): `bridgeEndsReading` comment in `L10n.swift`/catalog still says "in the Citation composer and in Connect's pending title" · `EvidenceGraphModel.swift` ~line 190: removing `fieldsFailed` left two blank lines in a row.

## Result
Full gate PASS at `8a9e5fed1` (main unmoved since `b288e9e2d`; no merge). Open: none · follow-ups: S20-39 (Spike 20 Batch 19) · to user: UX-2 answered (toast on load failure; replaced in User round 1).

## User round 1 — quick fix
Batch: USR-1 (user, 2026-12-16). Path chosen by the user: quick fix.

| ID | Note | Decision |
| --- | --- | --- |
| USR-1 | A failed Properties load is a page-level failure, not an Edit one: every card reads the list | Fixed in `7dc6151b5`: the Properties read joins the graph's read-error callout with Read again; the F-5/F-12 toast and `evidenceGraph.editUnavailableTitle` removed; Edit refusals silent again (D-6). Test `aFailedPropertiesReadShowsTheCalloutAndReadsAgain`, shown red first |
| USR-1 follow-up | Shared lists fail once per project but each page reports them, if at all | Idea file `docs/ideas/shared-load-failures.md` (`0317c9e32`), then mapped by the user into Spike 20 as Batch 19, S20-39 gated by S20-D7, and the idea file deleted (2026-12-16) |
| GATE (`--no-perf`) | `GraphCanvasPickerHostedTests.clickOutsideCloses`: list still open after an outside click | The watcher read the Mac's own mouse (`NSEvent.pressedMouseButtons`) at arm and in `watchPress`; a held real button makes the test's mouse-up the opening press's release. A probe refuted the other path (a synthesized `NSApp.sendEvent` never becomes `NSApp.currentEvent`). User asked for the fix on this PR: `c8da8c50d` adds `PVPopupWatcherView.heldMouseButtons` (both reads), the picker rig sets none, new test `aButtonHeldAtOpenIsTheOpeningPress`, suite `.serialized` (its monitor is app-wide and saw the new test's clicks in parallel) |
Full gate PASS at `c8da8c50d` (main unmoved).

## Cost
Plan: 5,497 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 234k |
| 1 | CON | opus | 143k |
| 1 | MNT | opus | 103k |
| 1 | UX | opus | 107k |
| 1 | SEC+PRF | opus | 65k |
| 1 | implementer (fix) | sonnet | 143k |
| 2 | CON | opus | 57k |
| 2 | MNT | opus | 52k |
| 2 | implementer (fix) | sonnet | 87k |
| U1 | orchestrator (quick fix) | — | — |
| | **Total** | | **991k** |
