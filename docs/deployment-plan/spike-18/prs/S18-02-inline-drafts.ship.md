# Ship log — S18-02 An inline edit keeps its draft through a reload

**Plan:** [`S18-02-inline-drafts.md`](S18-02-inline-drafts.md) · **Branch:** `s18-02-inline-drafts` · **PR:** #1081
**State:** ready

## Round 0 — implement
Head `558e07cf9`. Base `4dd5dd8d0`. Report: gate PASS (implementer). Deviations: version bump touches four `MARKETING_VERSION` lines (plan said three); `SourceCredibilitySection.savedKey`/`savedArgument` kept (not in Deletes, still used); `SourceNotesSection.beginEdit(id:)` is a no-op on the already-open note and refuses another note's Edit while the open one saves; two extra tests (`anOpenEditorWithNoChangeDoesNotAsk`, `PVInlineDraftTests.trimmedTextIsNotDirty`); version bump landed in its own commit after a failed `sed`. Manual check not run (user runs app checks).

Gate (orchestrator) at `558e07cf9`: PASS.

## Round 1 — review
Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers.py: UX on `macos/App/**` and strings; PRF on `SourcePageModel.swift`).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-1, CON-2 | MNT, CON | major | Credibility saved value defined twice; `savedKey`/`savedArgument` dead; Landed note wrong about them | Fix now → F-2 | verified: `rg savedKey\|savedArgument macos` → definitions plus one test assert (`SourcePageModelTests.swift:70`) |
| MNT-2 | MNT | major | "Trimmed text differs" rule written three times (kit `.text`, notes, credibility) | Fix now → F-3 | same-pass cleanup: all three copies added here; S18-05 would add a fourth |
| CON-1 | CON | minor | Text typed into a draft while its save runs is dropped by `.saved` → `close()` | Fix now → F-1 | verified: `PVInlineDraft.save` closes on `.saved` whatever `value` holds; credibility editor not disabled while saving. Small, agreed (plain correctness), reversible. Covers UX-3 |
| PRF-1 | PRF | minor | Note list reads `editingNoteID` (a linear lookup) once per row | Fix now → F-4 | verified: `editingNoteID` → `edit.isOpen` → `saved(opened)` → `notes.first(where:)` |
| UX-2 | UX | minor | A refused note Edit gives no reason | Fix now → F-5 | small: one string plus the kit's `pvAnnounce`; adds to AC-1.6, contradicts nothing. Call made in review (wording) |
| CON-3 | CON | minor | Landed note omits two departures (install on `SourcePageContent`; `deletedNoteReadsClosed` uses `warmFromSession`) | Fix now → F-6 | verified in diff; doc-only |
| UX-1 | UX | minor | Keep editing on the metadata board moves no focus | Rejected | user, 2026-12-01: dropped; the metadata board is being redone |
| UX-3 | UX | nit | New-note box text typed during Add note is cleared | Logged; fixed by F-1 | composer's saved is `""`, so with F-1 the typed text keeps the draft open |
| PRF (security) | SEC | — | no findings | — | — |

Nits (logged): `MNT-3 · PVInlineDraft.swift:104 · hoist Outcome to top-level PVInlineDraftOutcome` · `MNT-4 · SourceCredibilitySection save()/cancel() · redundant guard !isSaving` · `MNT-5 · SourceNotesSection.saveEdit() · only save that clears edit.error inside write` · `MNT-6 · SourcePageModelTests pageSession(_:) beside ~10 inline copies` · `CON-4 · SourcePageModelTests.swift:3532,3554,3575 · assert labels via L10n.string, not raw English`

### Fix plan 1

**F-1 — A save keeps text typed while it ran** (from CON-1, UX-3)
Files: `macos/App/DesignSystem/Components/InlineEdit/PVInlineDraft.swift`, `macos/App/Platform/FakeStore.swift`, `macos/ProvenenciaTests/SourcePageModelTests.swift`, `macos/ProvenenciaTests/PVInlineDraftTests.swift`. Skill: `add-swift-test`.
Failing test first: `SourcePageModelTests.typingDuringACredibilitySaveIsKept` — hold the credibility write (add `FakeStore.upsertSourceCredibilityHold`, built like `updateSourceHold`), select "high_trust", argument "Film", start `save()`, wait for the hold, set argument "Film and more", release → `model.credibility.argument == "Film and more"` (today "Film"). Plus a kit-level `PVInlineDraftTests` case: a value changed during `save` leaves the draft open and dirty after `.saved`.
Do: in `PVInlineDraft.save`, on `.saved`, `close()` only when the draft's current value equals the value written (compare with `differs`, so trimmed-equal text still closes); otherwise leave it open, `error` nil. Update the doc comment.
Check: both tests pass; existing save tests unchanged.

**F-2 — One definition of the saved assessment** (from MNT-1, CON-2)
Files: `macos/App/Features/Sources/SourceCredibilitySection.swift`, `macos/ProvenenciaTests/SourcePageModelTests.swift`, plan Landed note.
Do: delete `savedKey` and `savedArgument`; point `SourcePageModelTests.swift:70` at `model.credibility.selectedKey` (or `displayedGrade?.key`, whichever the section exposes for a closed draft). Remove the Landed-note line saying they stay.
Check: `rg -n "savedKey|savedArgument" macos` prints nothing.

**F-3 — The kit owns the trimmed-text rule** (from MNT-2)
Files: `PVInlineDraft.swift`, `SourceNotesSection.swift`, `SourceCredibilitySection.swift`.
Do: add `static func textDiffers(_ a: String, _ b: String) -> Bool` on `PVInlineDraft` (or a free kit function if a generic static is awkward to call); `.text` uses it; the notes draft uses `textDiffers($0.body, $1.body)`; credibility uses `$0.key != $1.key || textDiffers($0.argument, $1.argument)`. `SourceNotesSection.trimmed` stays only if the save path still needs it.
Check: `rg -n "trimmingCharacters\(in: \.whitespacesAndNewlines\)\s*!=" macos/App` prints only the line inside `textDiffers`; `rg -n "!= .*trimmingCharacters|trimmed\(\$1" macos/App/Features/Sources` prints nothing.

**F-4 — Read the open note once per list** (from PRF-1)
Files: `macos/App/Features/Sources/SourcePageNotesView.swift`.
Do: `let editingID = model.notes.editingNoteID` before the `ForEach`; each row compares `editingID == note.id`.
Check: build; tests pass.

**F-5 — A refused note Edit says why** (from UX-2)
Files: `SourceNotesSection.swift`, `SourcePageNotesView.swift`, `L10n.swift`, `Localizable.xcstrings`, tests. Skill: `add-localized-string`.
Failing test first: in T-4's refusal case, assert a new section token (e.g. `refusedEditAnnouncement`, a `String?` or counter the view reads) is set after `beginEdit(id: B)` with A dirty, and not set when A is unchanged.
Do: when `beginEdit(id:)` refuses, set the announcement; the notes view speaks it with the kit's `pvAnnounce(_:)` (`Components/Announce/PVAnnounce.swift`). Copy: `L10n.Sources.noteEditRefused` = "Save or cancel the open note edit first." Scroll and focus stay as today. Make sure a second refusal of the same text speaks again (counter or reset after announce, per how `pvAnnounce` observes changes).
Check: test passes; localizable checks PASS.

**F-6 — Landed note lists every departure** (from CON-3)
Files: `docs/deployment-plan/spike-18/prs/S18-02-inline-drafts.md` (Landed note).
Do: add: the list install sits on `SourcePageContent`, not the root `Group` in `SourcePageView`; `deletedNoteReadsClosed` uses `warmFromSession()` (which calls `session.reread`) rather than `session.reread` plus `followWorkspace`. Also note F-1 (a save keeps text typed during it) and F-5 (refused Edit announcement) as calls made in review.
Check: `python3 scripts/check-plan-docs.py` on the plan: 0 errors.

## Round 1 — fix
Head `a63c484a6`. F-1 to F-6 done (code `6abe44004`, docs `a63c484a6`). F-1 red first: `typingDuringACredibilitySaveIsKept`, `PVInlineDraftTests.aValueChangedDuringSaveLeavesTheDraftOpen`; extra `trimmedEqualTextDuringSaveStillCloses`. F-5's test could not fail at run time (new property did not compile before). F-3 check still prints `Properties/PropertiesModel.swift:248-249`: a non-draft label/description compare outside F-3's files, left as is. `textDiffers` is `PVInlineDraft<String>.textDiffers`.
Minors read by the orchestrator: CON-1 **Resolved** (`save` closes only when typed equals written); PRF-1 **Resolved** (`editingID` read once); UX-2 **Resolved** (`refusedEditAnnouncement` + `pvAnnounce`; nil→text speaks, cleared after so a repeat speaks); CON-3 **Resolved** (Landed note).

Gate (orchestrator) at `a63c484a6`: PASS.

## Round 2 — review
Reviewers: MNT (only lens with a Fix-now major). Scope `558e07cf9...a63c484a6`. MNT-1, MNT-2 **Resolved**.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-7 | MNT | blocker → major | F-5 repeats an announcement through a one-shot `String?` on the section, cleared back by the view; a second shape beside `MetadataBoardView.announceValue`'s nil-then-async | Fix now → F-7 (notes side only) | verified: `SourcePageNotesView.swift:41-44`, `SourceNotesSection.swift:27-29`. Re-rated major: a duplicated pattern, nothing breaks. Small, agreed, reversible. `MetadataBoardView` is not moved: working rule "The composer and the metadata board are bridged, not changed" forbids edits under `Features/MetadataBoard`, and the board is being redone (user, 2026-12-01) |

### Fix plan 2

**F-7 — `pvAnnounce` speaks again on a trigger** (from MNT-7)
Files: `macos/App/DesignSystem/Components/Announce/PVAnnounce.swift`, `macos/App/DesignSystem/README.md` (Announce row), `SourceNotesSection.swift`, `SourcePageNotesView.swift`, `SourcePageModelTests.swift`.
Do: add `pvAnnounce(_ text: String?, trigger: some Equatable, priority:)` to the kit: speaks `text` when `trigger` changes (not on appear). Replace `refusedEditAnnouncement` with `private(set) var refusedEditCount = 0`, incremented on refusal (shape of `PVInlineDraft.showRequest`). The notes view calls `.pvAnnounce(L10n.string(L10n.Sources.noteEditRefused), trigger: model.notes.refusedEditCount)` and drops the clear-back `onChange`. The test asserts the count rises by one per refusal and not when A is unchanged, with no manual reset. Do not touch `Features/MetadataBoard`.
Check: `rg -n "refusedEditAnnouncement" macos` prints nothing; tests pass; scripts/check-pr.sh PASS.

## Round 2 — fix
Head `b9311b4a3`. F-7 done: `pvAnnounce(_:trigger:priority:)` in the kit; `refusedEditCount` replaces `refusedEditAnnouncement`; `Features/MetadataBoard` untouched. Not red first (new property; test could not compile before). Implementer pushed from a detached HEAD; orchestrator reset the local branch to the pushed tip. Gate (orchestrator) at `b9311b4a3`: PASS. `origin/main` unmoved since the branch was cut.

## Result
Gate PASS · CI green · open: none · follow-ups: none · to user: UX-1 (dropped by the user)

## User round 1 — quick fix
Batch: USR-1 (user, 2026-12-01). Path chosen by the user: quick fix.

| ID | Note | Decision |
| --- | --- | --- |
| USR-1 | With the description open, saving the title flickers the Save description button. Cause: the title, type and description editors read the section's shared `identity.isSaving`; notes and credibility read their own draft | Fixed in `b918a11a4`: each editor reads its own draft's `isSaving`; the section's guard against overlapping identity saves stays. No test: the cause is view wiring that no model test reaches |

Gate PASS at `b918a11a4`.

CI at `3e8c4a4a9`: Go tests red on `TestLargeSourceBudgets` (one-place warm 3.23 s vs 3 s; compose every summary 968 ms vs 900 ms), with no Go change since the green run on `51652ee8f`. Re-run once by the user's choice (2026-12-01): green.

## Cost
Plan: 5,486 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 236k |
| 1 | CON | opus | 118k |
| 1 | MNT | opus | 105k |
| 1 | UX | opus | 102k |
| 1 | SEC+PRF | opus | 75k |
| 1 | implementer (fix) | sonnet | 102k |
| 2 | MNT | opus | 41k |
| 2 | implementer (fix) | sonnet | 76k |
| U1 | orchestrator (quick fix) | — | — |
| | **Total** | | **855k** |
