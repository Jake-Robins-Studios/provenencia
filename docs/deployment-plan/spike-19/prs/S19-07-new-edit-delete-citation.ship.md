# Ship log — S19-07 New, Edit and Delete Citation from the control

**Plan:** [`S19-07-new-edit-delete-citation.md`](S19-07-new-edit-delete-citation.md) · **Branch:** `s19-07-new-edit-delete-citation` · **PR:** #1228
**State:** ready

## Round 0 — implement
Head `60990356f`. Lint PASS; targeted Swift run (6 suites, 329 tests) PASS. Report deviations:
- No right-click menu heading: `pvRightClickMenu(title:)` takes a localized resource, the ref is runtime; D-8 allows no kit change.
- `saveCitation()` clears the saved page's Observation focus in `expected` only when the saved id differs (an update keeps it, else `goAfterSave` breaks for pencil Edit).
- `ListedText.observationWords` computed from `observationCount`.
- DoD names `docs/navigation-history.md`, which does not exist; rule recorded in `docs/catalog-caches.md` instead.
- `context.onCitationChange` set at the end of `CitationComposerModel.init` (captures `self`).
- Commits grouped in three code commits, not one per Step.
- Flagged: two pre-existing Swift warnings (`CitationComposerModelTests` unused `settleWrites()` result; `SourcesPointerTests` async-without-await) may trip the gate's warning check.

## Round 1 — review
Gate (beside review): FAIL swift-warnings → GATE-1. Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers: all four RUN). SEC+PRF: no findings.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| GATE-1 | gate | blocker | `CitationComposerModelTests.swift:1239:22: warning: expression of type 'Bool' is unused` | Fix now | gate output; caused by this PR: `saveCitation()` now returns `Bool`, so `Task { await model.fields.saveCitation() }` is `Task<Bool>` and `await saving.value` drops it |
| CON-1 | CON | blocker | Composer's own Delete Citation… sheet links to another Observation of the same Subject; D-5's shared key means no remount, screen stays on the old Observation while history names the new one | **To user → Later PR (S19-16)**. User 2026-12-10: a known deficiency, not accepted, to be solved later; the user avoids the path meanwhile. S19-16 removes the Observation `edit` entry and sends delete-impact Observation rows to the graph; written into S19-16's map Check. Not a data risk: nothing saves wrong | verified: `deleteimpact/projectors.go:137-148` builds a composer location with Subject, Citation, Observation; `CitationComposerView.swift:157` `navigation.go(to:)`; `CitationComposerEntry.identityKey` gives `.edit` and `.addProperty` one key `<src>-cite-<graph>-<subject>`. Plan §11 stop condition "A path pushes a composer location while the composer shows on the same Source, graph and Subject". Also Back across two such entries keeps one mount |
| MNT-1 | MNT | blocker→major | `saveCitation()` copies `followCitation`'s location rewrite to build `expected` | Fix now | verified: `CitationComposerModel.swift:591-600` vs `WorkspaceNavigation.swift:309-322`; same rule in two places (folds MNT-9) |
| MNT-2 | MNT, CON (outside lens) | major | Private `GraphDeleteKind` types half the round trip; `"subject"` literal beside it; no Go parity | Fix now (same-pass cleanup) | verified: `EvidenceGraphModel+CardActions.swift:46-49` vs `:62,70,104`. This PR adds a new copy of the kind vocabulary, so the shared `DeleteImpactKind` + parity row in `api/ffi/swift_vocabulary_test.go` + moving the other callers' literals is this PR's |
| MNT-3 | MNT | major | New/Edit Citation locations built outside `EvidenceGraphLocations` | Fix now | verified: `EvidenceGraphModel.swift:164-187` repeats `canCite` and `sourceTitle` that `makeLocations` already passes |
| MNT-4 | MNT | minor (rated major) | `init` re-derives `entry.artifactID` with an `if case` chain | Fix now | `CitationComposerEntry.artifactID` already covers every case |
| MNT-5 | MNT | minor (rated major) | Composer's Citation row bypasses `ListedText.observationWords` (D-11) | Fix now | `CitationComposerEvidenceColumn.swift:546` |
| MNT-6 | MNT | minor | `PlaceRegistry` composer match mixes field list with an entry parse | Fix now | `PlaceRegistry.swift:53-54` |
| MNT-7 | MNT | minor | `prepare()` `.subjectMissing` guard is a kind pile | Fix now | `CitationComposerModel.swift:462` |
| MNT-8 | MNT | minor | New tests hand-roll attached navigation and history count | Fix now | `TempFolders.attachedNavigation`; `WorkspaceNavigationTests.entryCount` |
| CON-2 | CON | major | AC-2.3 (Edit → change label → Save returns to the graph, Back to the composer) has no test | Fix now | no `model.saveCitation()` call on an `.edit` entry in the tests |
| UX-1 | UX | major | Save from the control's entries moves to the graph with no word | Fix now (call made in review) | small, reversible; Promote's Done posts a success toast before `goAfterSave` (`PromoteModel.swift:410-418`) |
| UX-2 | UX | minor | Save with an Observation draft open goes to the leave dialog | Fix now (call made in review) | `goAfterSave` → `go(to:)` → `shouldHoldLeave`; staying put after the save is plain correctness |
| UX-3 | UX | minor | Row help joins label and count with the list formatter ("… and No observations") | Fix now | `L10n.list` is `ListFormatter` |
| UX-4 | UX | minor | Delete Citation… success is silent (graph Subject delete too) | Fix now (call made in review) | the Source page's Artifact and graph deletes post toasts; same file, small |
| MNT-o1 | UX (from MNT) | minor | Delete sheet title differs graph (label) vs composer (snippet) | Rejected | composer side is under the composer redesign freeze; graph side follows the plan |
| CON-3 | CON | nit→minor | Stale comment `WorkspaceLocationLabels.swift:88` | Fix now | stale comment in a file this PR adds to |
| UX-5 | UX | nit | Compact count not locale-formatted | Fix now | `Text(count, format: .number)`; one line |

Nits (logged): `MNT-9 · WorkspaceNavigation.swift:309-322 · followCitation copies followArtifact's guard (folded into F for MNT-1)` · `MNT-10 · EvidenceGraphCitationsControl.swift:366-368, 478-481 · count style written twice` · `MNT-11 · CitationComposerEntry.swift:138-142 · -cite- key spelled twice` · `CON-4 · EvidenceGraphCitationsTests · raw English asserts` · `UX-6 · newCitationButton · .help repeats the visible label`

### Fix plan 1

**F-1 — Drop the unused save result in the test** (from GATE-1)
Files: `macos/ProvenenciaTests/CitationComposerModelTests.swift`.
Failing check first: `scripts/gate.sh --no-perf` printed `CitationComposerModelTests.swift:1239:22: warning: expression of type 'Bool' is unused [#NoUsage]` (`await saving.value`, where `saving` is `Task { await model.fields.saveCitation() }`, now `Task<Bool>`).
Do: `_ = await saving.value`, or assert on it where the test means the save's outcome. Grep the test target for other `Task { … saveCitation() }` whose `.value` is awaited bare.
Check: the build log shows no warning in that file; scripts/lint.sh PASS.

**F-2 — One location transform for "the composer now shows Citation X"** (from MNT-1, MNT-9)
Files: `macos/App/Features/Workspace/WorkspaceNavigation.swift`, the `WorkspaceLocation` type's file, `macos/App/Features/CitationComposer/CitationComposerModel.swift`.
Failing test first: `WorkspaceNavigationTests` — a pure test of the new transform: same id → unchanged location; new id → `citationId` set and `observationId` nil; `""` → nil.
Do: add `func followingCitation(_ id: String?) -> WorkspaceLocation` on `WorkspaceLocation` (normalize "" to nil, return `self` when equal, else set `citationId`, clear `observationId`). `followCitation` keeps its surface and graph guard and calls `replaceCurrent(with: current.followingCitation(value))`; `saveCitation()` builds `expected = page.followingCitation(context.citationID)`. Optional (MNT-9): one private guard helper shared by `followCitation` and `followArtifact`.
Check: T-11 and the new test pass; `rg -n "observationId = nil" macos/App/Features/CitationComposer` prints nothing.

**F-3 — Save of an existing Citation from the control's Edit returns to the graph** (from CON-2)
Files: `macos/ProvenenciaTests/CitationComposerModelTests.swift`.
Test: add a case to `saveReturnsToTheGraphOnlyFromTheControlsEntries` (or beside it): seed `cit-a` on `art-0`, entry with no Subject at `.citationComposer(sourceId:graphId:citationId: "cit-a", artifactId: "art-0")`, `prepare()`, change `fields.description`, `await model.saveCitation()`. Expect `currentLocation.sourceSurface == .graph`, `store.recordedCalls` contains `updateCitation`, and Back lands on the composer with `citationId == "cit-a"`. It should pass on the current code; if it fails, fix the code it names.
Check: the test passes.

**F-4 — Shared `DeleteImpactKind`, pinned to Go** (from MNT-2; same-pass cleanup: this PR added a new copy of the kind vocabulary)
Files: new enum beside `CatalogUsedByKind` in `macos/App/Features/Workspace/Session/CatalogMutation.swift`; `api/ffi/swift_vocabulary_test.go`; every Swift caller of `getDeleteImpact` / `deleteImpact.ask(kind:)` / `DeleteImpactTarget.kind`: `EvidenceGraphModel+CardActions.swift`, `CitationComposerModel.swift`, `PropertiesModel.swift`, `SourcePageModel.swift`, `SourceTypePageModel.swift`, `MetadataModel.swift`, and `GenealogyStore`/`GoStore`/`FakeStore` signatures if the kind is typed there.
Failing test first: a Go test like `TestSwiftUsedByKindsAreVocabKinds` (`swift_vocabulary_test.go:961`) that reads the enum's cases with `swiftEnumBody` and checks each with `deleteimpact.ParseKind`.
Do: `enum DeleteImpactKind: String, Sendable, CaseIterable` with exactly the kinds Swift sends. The graph's private `GraphDeleteKind` goes; `confirmPendingImpact` switches on `DeleteImpactKind(rawValue:)`. Move every literal kind string onto it (the composer's are refactor-only; the composer freeze allows it). Whether the store signatures take the enum or `.rawValue` is the implementer's call; prefer the enum if it is a small change.
Check: `rg -n 'kind: "' macos/App` prints no delete-impact call; the Go test passes; scripts/lint.sh PASS.

**F-5 — New and Edit Citation locations live in `EvidenceGraphLocations`** (from MNT-3)
Files: `macos/App/Features/EvidenceGraph/EvidenceGraphLocations.swift`, `EvidenceGraphModel.swift`.
Do: add `newCitationLocation()` and `editCitationLocation(_:)` to `EvidenceGraphLocations` from the fields it already holds; the model's two methods forward through `locations`; the private `citationLocation(citationID:)` goes. Move T-12's assertions or add a pure test on `EvidenceGraphLocations` like its existing ones.
Check: T-12 passes; no `canCite` check left in the model's builders.

**F-6 — Composer small cleanups** (from MNT-4, MNT-5, MNT-6, MNT-7)
Files: `CitationComposerModel.swift`, `CitationComposerEvidenceColumn.swift`, `PlaceRegistry.swift`, `PlaceRegistryTests.swift`.
Do: `init` sets `context.artifactID = entry.artifactID` (chain goes). The composer row uses `Text(verbatim: text.observationWords)`. `PlaceRegistry`'s composer match is the section check plus `CitationComposerEntry(location: $0) != nil`; first add `PlaceRegistryTests` cases for an empty `subjectId` and a partial Connect prefill on the current code, and keep them green after. `prepare()`'s `.subjectMissing` guard becomes `if case .addProperty(_, _, let subjectID, _, _) = entry, subjectID.isEmpty` (or a `switch`).
Check: the composer, PlaceRegistry and navigation suites pass.

**F-7 — Test helpers** (from MNT-8)
Files: `CitationComposerModelTests.swift`, `WorkspaceNavigationTests.swift`, a shared test extension file.
Do: replace `attach(_:at:)` with `TempFolders.attachedNavigation` (add `.tempFolders` to the tests that need it); move the history entry count into one test extension on `WorkspaceNavigation` used by both suites.
Check: both suites pass.

**F-8 — Save back to the graph says so, and stays when an Observation draft is open** (from UX-1, UX-2; calls made in review)
Files: `CitationComposerModel.swift`, `L10n.swift`, `Localizable.xcstrings`. Skill: `add-localized-string`.
Failing test first: in T-11's suite, (a) a create from `.newCitation` that returns to the graph posts one success toast naming the saved Citation's ref; (b) an `.edit` entry with no Subject and an Observation draft open (`shouldHoldLeave` true): Save writes the Citation, stays on the composer, shows no leave dialog, keeps the draft.
Do: in `saveCitation()`, after a successful save and when `savesBackToGraph`: if `shouldHoldLeave`, stay (still rewrite the entry as `followCitation` does); else `session.toasts.add(tone: .success, …)` like `PromoteModel.swift:410-418`, then `goAfterSave`. One new `L10n.CitationComposer` string, e.g. "Saved %@" with the ref (follow the Promote toast's wording shape).
Check: both tests pass; strings lint PASS.

**F-9 — Delete from the graph says so** (from UX-4; call made in review)
Files: `EvidenceGraphModel+CardActions.swift`, `L10n.swift`, `Localizable.xcstrings`.
Failing test first: `EvidenceGraphModelTests` — confirming a Citation delete posts one success toast naming its ref; same for a Subject delete.
Do: after `session.apply(effects)` in `confirmPendingImpact`'s Citation and Subject branches, post a success toast as the Source page's Artifact delete does (`L10n.Sources.toastArtifactDeletedTitle`); reuse an existing generic "deleted" string if one fits, else add one per kind.
Check: tests pass; strings lint PASS.

**F-10 — Control copy and count** (from UX-3, UX-5, CON-3)
Files: `EvidenceGraphCitationsControl.swift`, `L10n.swift`, `Localizable.xcstrings`, `WorkspaceLocationLabels.swift`.
Do: the row's help joins its label and count with a format string (`"%1$@ · %2$@"`, new key, e.g. `citationHelpCount`), not `L10n.list`. The compact count uses `Text(text.observationCount, format: .number)`. `WorkspaceLocationLabels.swift:88` comment: "a location with no title" (reconciler links and card locations whose Subject is gone reach it too).
Check: `EvidenceGraphCitationsTests` pass (update the help-text expectation); strings lint PASS.

Order: F-1, F-2, F-3, F-4, F-5, F-6, F-7, F-8, F-9, F-10. Add the three review calls (F-8 toast, F-8 stay, F-9 toasts) to the plan's Landed note.

## Round 1 — fix
Head `3ebf47f80` (4 commits). Lint PASS; `go ./api/ffi` ok; 14 Swift suites, 700 tests PASS, no test-target warning. F-1–F-10 done. F-3 passed on existing code (test added, no code change). Red runs seen: F-4 Go parity, F-9 toasts; F-2 and F-8 not seen red (written with the code / a `.noRoot` setup error). Deviations:
- `DeleteImpactKind` (9 cases) lives in `Platform/GenealogyStore.swift` beside `CatalogDeleteImpact`, not `CatalogMutation.swift`: guidance-names lint forbids design-system `DeleteImpactFlow` naming a `Features/` type. Go test `TestSwiftDeleteImpactKindsAreDeleteImpactKinds`. Store signatures and `DeleteImpactFlow.ask` take the enum; `PVDeleteImpactTarget.kind` stays `String`, previews keep literals.
- `followingCitation` also used for the Artifact-follow clear in `selectedArtifactID` (no longer clears an Observation focus when the Citation is already nil). MNT-9 helper `locationIfOn(_:graphID:)` shared by both follows.
- F-5: model forwards through `makeLocations(... selectedCitationID: nil)`; no separate pure `EvidenceGraphLocations` test (T-12 covers through the model).
- F-6 guard keeps "no Citation id": `.addProperty(_, _, let subjectID, _, nil)` with empty Subject.
- New strings: `CitationComposer.savedToast(ref:)` "Saved %@"; `EvidenceGraph.toastCitationDeletedTitle`, `toastSubjectDeletedTitle`, `toastDeletedBody(ref:)`; `EvidenceGraph.citationHelpCount(named:count:)` (no test: `helpText` is private).
- `WorkspaceNavigation.entryCount` test extension in `ProvenenciaTests/TempFolders.swift`.
- Plan Landed note and `completed.md` record the review calls.

## Round 2 — review
Gate: none beside it (step 8 runs the full gate). Reviewers: CON (CON-2), MNT (MNT-1/2/3), UX (UX-1). Not sent back: SEC+PRF (no findings). GATE-1 was test-only: read by the orchestrator.

CON: CON-2 **Resolved** (`saveOfAnEditedCitationReturnsToTheGraph`); CON-3 **Resolved**; fix commits checked for regressions, none. MNT: MNT-1, MNT-2, MNT-3 **Resolved**; MNT-4, MNT-5 done. UX: UX-1 **Resolved** (toast announced by `PVToast`). No new findings from any reviewer.

Orchestrator, minors not sent back: GATE-1 **Resolved** (`_ = await saving.value`, `CitationComposerModelTests.swift:1283`); UX-2, UX-3, UX-4 confirmed by the UX and CON reviewers' reads (`saveStaysWhileAnObservationDraftIsOpen`, `citationHelpCount`, delete toasts at `EvidenceGraphModelTests.swift:1409-1413`) **Resolved**; UX-5 **Resolved** (`EvidenceGraphCitationsControl.swift:366`); MNT-6, MNT-7 **Resolved** (CON read, `unparsableComposerLocationsAreNotTheComposer`); MNT-8 **Resolved** per implementer report.

Nits (logged): `CON-5 · CitationComposerModel.swift:597 · comment "A create wrote its Citation into the entry in place" now also covers updates`

No Fix plan 2. Merged `origin/main` (docs-only, 8 commits) at `d61285ad7`.

## Result
Full gate PASS at `d61285ad7` (perf ran). Open: none. Known deficiency: CON-1 (user, Later PR S19-16). Follow-ups: none. To user: —

## User round 1 — quick fix
Batch: USR-1 (user, 2026-12-10). Path chosen by the user: quick fix.

| ID | Note | Decision |
| --- | --- | --- |
| USR-1 | Double-clicking a Citation in the Citations control should open the composer on it (Edit) | Fixed in `24433fcf3`: `.simultaneousGesture(TapGesture(count: 2))` on `EvidenceGraphCitationRow` calls `menuActions.edit`; one row view serves expanded and compact. No unit test reaches a SwiftUI gesture; the Edit action it calls is covered (T-12, T-15). Manual check |

Gate PASS at `24433fcf3`.

## Cost
Plan: 5,025 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 259k |
| 1 | CON | opus | 127k |
| 1 | MNT | opus | 113k |
| 1 | UX | opus | 103k |
| 1 | SEC+PRF | opus | 77k |
| F1 | implementer | sonnet | 206k |
| 2 | CON | opus | 78k |
| 2 | MNT | opus | 64k |
| 2 | UX | opus | 39k |
| U1 | orchestrator (quick fix) | — | — |
| | **Total** | | **1,066k** |
