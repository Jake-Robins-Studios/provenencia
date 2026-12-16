# Ship log — S19-30 The composer joins the window's leave check

**Plan:** [`S19-30-composer-joins-leave-check.md`](S19-30-composer-joins-leave-check.md) · **Branch:** `s19-30-composer-joins-leave-check` · **PR:** #1298
**State:** ready

## Round 0 — implement
Head `0127e4be2`. lint PASS. Report deviations: deleted private `sheet(in:)` in `CitationComposerModel+Metadata.swift` (only caller was the removed `.leave` case); reworded `CitationComposerModel` header doc; Step 1 and Steps 2–3 tests folded into one commit each so the tree compiles; left `deployment-plan.md` working-rule line 85 quoting the replaced `macos-client-patterns.md` sentence ("The citation composer is bridged") since STEP-6 did not name it; pre-existing SourcesPointerTests "async but not await" warning noted.

## Round 1 — review
Gate (beside review): PASS (no perf) at `0127e4be2`. Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers: all RUN).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-1 | MNT | major | `PVDiscardGate.keepEditing()` lost its last production caller (the composer's `leaveGate`); type doc still names the composer's leave dialog | Fix now → F-1 | verified: `rg "keepEditing\(\)"` hits on a gate only in `PVDiscardGateTests`; `PVSheet.keepEditing()` is `PVSheetCloseState`'s own. `holdsStep` also test-only; same file, small, rides along |
| UX-1 | UX | minor | A stale `saveFailed` from an earlier failed save silently drops a Back that waited only on Auto Transcribe | Fix now → F-2 | verified by reading: `runAutoTranscribe` and `presentImpact` never clear `saveFailed`; `WorkspaceLeaveCheck.savesChanged:182` cancels on any covered `saveFailed`. Small, agreed (D-2: the flag is a save-only fact), reversible; the failing test proves it |
| CON-1 | CON | minor | T-2/T-3 compare the confirm label to raw English | Fix now → F-3 | `CitationComposerModelTests.swift:1080`, `:1285` |
| MNT-2 | MNT | minor | `citationComposer.done` translator comments still say "through the leave guard" | Fix now → F-4 | `L10n.swift:4428`, `Localizable.xcstrings:16100` |
| R0-dev | orch | minor | Working rule in `deployment-plan.md:85` quotes the replaced `macos-client-patterns.md` sentence ("The citation composer is bridged") | Fix now → F-4 | stale quote in a file this PR changes; the patterns doc now reads "The Citation composer is an asked entry" |
| MNT-3 | MNT | minor | `citationSaveBlocked` forwards to `isWorkInFlight` | Rejected | D-1 binds it: "`citationSaveBlocked` reads it" — one fact, two named readers |
| SEC+PRF | SEC+PRF | — | No findings | — | — |

Nits (logged): `CON-2 · WorkspaceNavigationTests.swift:1265 · T-1 counts discard/step but not their order` · `CON-3 · CitationComposerModelTests.swift:644 · rename/delete of two tests swapped vs plan; Landed note silent` · `MNT-4 · CitationFieldsDraft.swift:65-121 · saveFailed=false beside error=nil at five sites; a private clearError() would pair them`

### Fix plan 1

**F-1 — Drop the gate's dead Keep editing answer and fix its doc** (from MNT-1)
Files: `macos/App/DesignSystem/Components/Confirm/PVDiscardGate.swift`, `macos/ProvenenciaTests/PVDiscardGateTests.swift`.
Do: delete `PVDiscardGate.keepEditing()` and `holdsStep` (no production reader; `PVSheetCloseState.keepEditing()` in `PVSheet.swift` is a different method and stays). Delete the tests that only exercise them (`keepEditingDropsTheStep`, `keepEditingWithNothingHeld`, the last block of `keepEditingHandsOutTheHalfOnce`); where a remaining test used `holdsStep` to check nothing is held, check `gate.discard() == nil` instead. Rewrite the type doc: its owners are the sheet's close state (`PVSheetCloseState`) and the window's leave check (`WorkspaceLeaveCheck`); drop "a card's pending switch", "the composer's leave dialog" and the sentence about answering through `keepEditing()`.
Check: `rg -n "holdsStep|gate\.keepEditing\(\)|leave dialog" macos` prints nothing; `scripts/test.sh swift -only-testing:ProvenenciaTests/PVDiscardGateTests` passes; scripts/lint.sh PASS.

**F-2 — `saveFailed` describes only the save it covers** (from UX-1)
Files: `macos/App/Features/CitationComposer/CitationFieldsDraft.swift`, `CitationComposerModel.swift` (`presentImpact`), `CitationTranscriptionModel.swift` (`runAutoTranscribe`), `macos/ProvenenciaTests/CitationComposerModelTests.swift`.
Failing test first: a T-5 case `aStaleSaveFailureDoesNotDropALeaveThatWaitedOnTranscribe` — a failed save (as T-5 makes one, e.g. `selectedArtifactID = nil`), then the fields made dirty, then Auto Transcribe held in flight, then `check.hold(.back, step:…)` with the composer's entry; release the transcription → `check.ask != nil` (the "Discard changes?" question is up). On this head `ask` is nil.
Do: give `CitationFieldsDraft` an internal `clearSaveFailure()` (sets `saveFailed = false`) and call it when a transcription starts (just before `isTranscribing = true` in `runAutoTranscribe`) and in `presentImpact` beside `fields.error = nil`. Do not change `WorkspaceLeaveCheck`.
Check: the new test passes; `scripts/test.sh swift -only-testing:ProvenenciaTests/CitationComposerModelTests -only-testing:ProvenenciaTests/CitationAutoTranscribeTests` passes; scripts/lint.sh PASS.

**F-3 — Tests read the label from L10n** (from CON-1)
Files: `macos/ProvenenciaTests/CitationComposerModelTests.swift` (`:1080`, `:1285`).
Do: compare `navigation.leaveCheck.ask?.labels` against `[L10n.string(L10n.CitationComposer.unsavedChanges)]`.
Check: `rg -n "the changes to this citation" macos/ProvenenciaTests` prints nothing; tests pass (with F-2's run).

**F-4 — Stale wording** (from MNT-2, R0-dev)
Files: `macos/App/Platform/L10n.swift:4428`, `macos/App/Resources/Localizable.xcstrings:16100`, `docs/deployment-plan/spike-19/deployment-plan.md:85`.
Do: the two translator comments read "…returns to the Evidence graph; the window's leave check asks first" (match `CitationComposerEvidenceColumn.swift:17`). In the working rule, replace `("The citation composer is bridged")` with `("The Citation composer is an asked entry")`.
Check: `rg -n "leave guard" macos/App` and `rg -n "is bridged" docs/deployment-plan/spike-19` print nothing; `python3 scripts/check-localizable-xcstrings.py` OK; scripts/lint.sh PASS.

Round 2 goes to: MNT (MNT-1 major). F-2–F-4 minors read by the orchestrator.

## Round 1 — fix
Head `edd4e6900`. lint PASS; targeted Swift tests (PVDiscardGate, CitationComposerModel, CitationAutoTranscribe) PASS. F-1 to F-4 done, one commit each. F-2's test ran red first (`ask` nil), then green. Deviations: the F-2 test lives in `CitationAutoTranscribeTests.swift` (it has the fake OCR engine), named `aStaleSaveFailureDoesNotDropALeaveThatWaitedOnTranscribe`; the `holdsStep` asserts were dropped from the remaining gate tests.

## Round 2 — review
Gate: none beside it (step 8 runs the full gate). Reviewers: MNT, scope `0127e4be2...edd4e6900`.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-1 | MNT | major | (round 1) gate's dead Keep editing answer | Resolved | reviewer: `keepEditing()`/`holdsStep` gone; doc names `PVSheetCloseState` and `WorkspaceLeaveCheck`; no new findings |
| UX-1 | UX | minor | (round 1) stale `saveFailed` | Resolved | orchestrator read: `clearSaveFailure()` called in `runAutoTranscribe` before `isTranscribing = true` and in `presentImpact` |
| CON-1 | CON | minor | (round 1) raw-English label | Resolved | orchestrator read: the agent ran the check, `rg "the changes to this citation" macos/ProvenenciaTests` empty |
| MNT-2, R0-dev | MNT, orch | minor | (round 1) stale wording | Resolved | orchestrator read: `L10n.swift:4428` and `deployment-plan.md:85` reworded |

No Fix plan 2.

## Result
Gate PASS (full, at `edd4e6900`) · open: none · follow-ups: none · to user: —

## Cost
Plan: 4,563 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 179k |
| 1 | CON | opus | 87k |
| 1 | MNT | opus | 89k |
| 1 | UX | opus | 75k |
| 1 | SEC+PRF | opus | 57k |
| 1-fix | implementer | sonnet | 89k |
| 2 | MNT | opus | 42k |
| | **Total** | | **618k** |
