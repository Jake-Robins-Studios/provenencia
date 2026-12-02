# Review — S18-05 Sheets and the Metadata fields page join the list

**Verdict:** Fits with changes — Ready with changes (round-2 blockers answered Fixed; not reviewed a third time)
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user

- Asked while planning, answered (2026-12-02): a leave with a sheet up is answered by the sheet ("Sheet answers"), which bends the working rule "A leave that is not a navigation is refused while a sheet is open" (D-4); Add field with an unsaved edit stays as today (Out, not planned).

## Writer's own calls

- The plan is about 5,350 words, over the 4,500 budget and under the 5,500 warning; the sheet's timing rules (D-2, D-3, D-6) carry most of the extra. Left as is for the user to accept or ask for a trim.

- Every `pvSheet` joins the list, clean ones and the two leave confirms included (D-1); a leave closes a clean sheet through its binding, which is what Cancel does.
- An open inner edit inside a sheet counts as dirty for a leave (D-1, AC-1.8).
- From `close()` until the sheet has gone, its entry reports saving, so the check's next question waits for it (D-3).
- A sheet's failed save is a run that ended while its binding still reads presented, read live when the check settles (D-3).
- `pvFormDialog(item:…onSave:)`, a new overload returning the step to run once the sheet has gone (D-6).
- Move stops navigating through `leavingPage` (D-7).
- Metadata: the add form counts as unsaved when not blank (D-11); `formError` goes, errors go through the draft (D-10); an add that saves closes the draft.
- Add field joins the four after-save navigations the map named.

## Round 1

### Maintainability

| ID | Sev | Finding | Answer |
| --- | --- | --- | --- |
| M-1 | blocker | The sheet holds the leave's reply beside its `PVDiscardGate`, and runs after-close steps at two moments (`Task` after `close()` and `closed()`) | Fixed — D-2, D-3: one gate holds the step (a leave's proceed, Keep editing as its half, newest replaces); every after-close step runs from `closed()`; the rule gains `leave:` and `.keepQuestion`; T-3 |
| M-2 | blocker | Each site clears its sheet before navigating, when `pvFormDialog(item:)` owns save-then-clear | Fixed — D-6: new overload `pvFormDialog(item:…onSave:)` returning the after-close step; the `onConfirm` overload forwards to it, so the composer's call compiles unchanged (a kit signature change would touch a frozen file) |
| M-3 | blocker | Move's `goAfterSave` inside `apply(_:leavingPage:)`, which empties `visibleKeys` | Fixed — D-7: Move applies with `apply(_:)` and returns its target; T-12, Reach row |
| M-4 | blocker | Validation errors kept outside the draft, unlike every `PVInlineDraft` user | Fixed — D-10: label checks and refusals return `.kept(error:)`; `formError` goes |
| M-5 | major | `proceed()` stays public after the bridge answers by reply | Fixed — D-5, STEP-4 check, Deletes |
| M-6 | major | Failure guessed from a run ending while presented misreads the success order | Fixed — D-3: `saveFailed` reads the binding live when the check settles, and closing counts as saving until gone, so on success the entry has left before saving reads false; T-4 adds the "run ends, then binding clears" case |
| M-7 | minor | `joinsUnsavedWork:` on four presenters for one caller | Fixed — dropped: a leave confirm's binding reads nil once its holder clears it, so it is closing and asks nothing (Reach row); D-4 refuses `leave` while one is up |
| M-8 | minor | `form` goes around `PVInlineDraft.current`, wrong on this draft | Fixed — `saved(nil)` is nil and the plan says `current`, `binding(else:)` and bare `begin()` are not used on this draft; `form` is sketched |
| M-9 | minor | Two vocabulary forms on two draft mechanisms | Fixed — Out row, not planned |
| M-10 | minor | The inline-draft definition becomes too narrow | Fixed — STEP-8 widens both sentences |
| M-11 | nit | `unsavedKind` beside `unsavedEntry` siblings | Logged — returns a `Kind`, not a `PVUnsavedAsked` |

### Executability

| ID | Sev | Finding | Answer |
| --- | --- | --- | --- |
| X-1 | blocker | No rule for a clean sheet with an open inner edit | Fixed — D-1: counts as dirty for a leave; AC-1.8, T-2 |
| X-2 | blocker | After a successful save closes the sheet, the check's confirm can present while it animates out | Fixed — D-3: closing reports saving until `closed()`; T-4 |
| X-3 | major | `form`, `fieldID` stamping, its default and the add re-begin unspecified | Fixed — `form` sketch; `fieldID` defaults to nil; an add that saves closes the draft (no re-begin) |
| X-4 | major | Other `draft` readers not named | Fixed — the readers listed under the `form` sketch |
| X-5 | major | Tests not writable from their rows | Fixed — fixture line above §8; T-4 reads `unsavedKind.isSaving`; the collision error exists in `FakeStore.createMetadataField`; the typed-during-save case went with the re-begin; Add/Copy/Move after-save stay manual (check 7) beside T-11, T-12 |
| X-6 | major | How Move clears its sheet | Fixed — by M-2 and M-3: `onSave` returns the step, the kit clears |
| X-7 | minor | `heldGuardReply` access and shape | Fixed — `fileprivate(set)`; kept only when the guard holds (D-5) |
| X-8 | minor | Confirms and notices closed by a leave skip their cancel side effects | Fixed — a leave closes through the binding, which is Cancel (`DeleteImpactFlow.applyRequest(nil)` cancels) |
| X-9 | minor | `State(initialValue:)`, `PVFieldFocus`, `unsaved-work.md` sweep | Fixed — macOS sketch paragraph, D-12, STEP-8 |
| Current state | — | `PVFormDialog.swift` path; README section name | Fixed — full path; the paragraph is named by its first words |

## Round 2

### Maintainability

| ID | Sev | Finding | Answer |
| --- | --- | --- | --- |
| M-12 | blocker | `onSave`'s step has no route to `closed()`; `PVSheetClose` would ask "Discard changes?" after a successful save | Fixed — D-6: `PVSheetClose.afterSave(_:)` → `PVSheetCloseState.closeSaved(then:)`, no dirty rule; Codebase fit, Reach, T-3 |
| M-13 | blocker | Add Source keeps a second after-save route | Fixed — D-6: `onSave` on the `isPresented:` overload too; Add Source uses it (`create()` keeps clearing `isAdding`; `closeSaved` closes only if still presented) |
| M-8 | blocker (reopened) | `form` re-implements `PVInlineDraft.current` | Fixed — `form` is `draft.current ?? savedForm` / `draft.current = newValue`; the "not used" sentence goes |
| M-9 | major (answer check) | "not planned" is not a home | Fixed — a section in `docs/ideas/kit-layering.md`; the Out row links it |

### Executability

| ID | Sev | Finding | Answer |
| --- | --- | --- | --- |
| X-10 | blocker | `ask` on a sheet whose binding is already nil would write the binding and end the new leave | Fixed — D-3: closing is derived from the binding; a leave asked while closing holds its step for `closed()` and writes nothing; T-3 |
| X-11 | blocker | Nothing marks closing or defers the step when the kit's save-then-clear closes the sheet | Fixed — closing is derived (binding nil, not yet `closed()`), so no route has to mark it; the step goes through `afterSave` (M-12); T-4 covers the run ending before and after the binding clears |
| X-12 | major | STEP-4's `rg` cannot pass | Fixed — checks `leaveCheck.proceed(` has no hit and `private func proceed` exists |
| X-13 | major | `PVSheetCloseState` API gaps | Fixed — sketch: `closeSaved`, `appeared()`/`closed()` and `gone`, `ask` reads the last `update`, `keepEditing` runs `keepEditingStep()`, `leave:` defaults to false |
| X-14 | major | `submit`'s location; typed text during an add's save | Fixed — D-10: a captured variable; `submit` closes the draft after an add, dropping text typed during it |
| X-15 | minor | `open(copy:)`'s `from` and step shape | Fixed — D-7 |
| X-16 | minor | A non-`pvSheet` sheet would now let a leave through | Fixed — Edges line |
| — | — | `completed.md` path; AC-1.6 manual | Fixed — STEP-8 path; manual check 7 |

## Cost

Plan: 5,296 words at round 1, 5,090 after the round-1 answers, 5,354 at the verdict (check-plan-docs info line).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 189k |
| 1 | executability | sonnet | 158k |
| 2 | maintainability | opus | 171k |
| 2 | executability | sonnet | 176k |
