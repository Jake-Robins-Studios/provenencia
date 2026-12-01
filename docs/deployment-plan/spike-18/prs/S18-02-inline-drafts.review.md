# Review — S18-02 An inline edit keeps its draft through a reload

**Verdict:** Ready. Round 2 raised one blocker (M-9), fixed in the kit type; no blocker is open and nothing is with the user.
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet), fresh context.
**Cost:** 4,994 words at round 1, 5,486 at the verdict (+10%), within the warning line. The new text is the failure rule (X-2), the note-edit rule (X-3), the type and credibility view wiring (X-4, X-5) and two ACs.

## To user

None.

## Writer's own calls

Decisions no source dictated, so the user can veto them.

- **The new-note box counts as unsaved work.** A half-typed new note asks on leave ("the new note").
- **Edit on another note while one is dirty** opens nothing and scrolls to and focuses the open one. Today it silently drops the open edit; the working rule says a draft ends only by its own Save or Cancel.
- **Copy.** "the edit to the title / type / description / a note", "the new note", "the changes to the credibility assessment", "the changes to the metadata".
- **Keep editing focuses the editor** as well as scrolling to it; the board only scrolls.
- **`appliedWorkspace` goes here**, since this PR makes it dead; S18-06's scope loses that item.

## Round 1

### Maintainability

| ID | Severity | Finding | Answer |
| --- | --- | --- | --- |
| M-1 | major | `add-workspace-place` "Source-style detail" says the fingerprint skips section resets; false after this PR | Fixed — STEP-7 rewrites the line |
| M-2 | major | The open note recorded twice (`editingNoteID` and the draft); a settable `saved` set after init with `[unowned self]`; S18-05 would copy the trap | Fixed — D-3: `saved` is an init `let` given the open value; `edit` is `PVInlineDraft<SourceNoteEdit>`; `editingNoteID` is computed from it; the Risk row goes; T-1 `goneRowReadsClosed` |
| M-3 | minor | `pvShowsOnRequest` filed under `InlineEdit` | Fixed — `Components/ScrollRowIntoView/PVShowsOnRequest.swift`; the README's ScrollRowIntoView row names it |
| M-4 | minor | The page model hand-lists every section's drafts and labels | Fixed — D-6: each section has `unsavedEntries`; the page concatenates and adds the board's |
| M-5 | minor | The new doc rule is false for the Properties identity editor | Fixed — STEP-7's doc line names it as an exception, not planned (Properties' rename is dropped in the map) |
| M-6 | minor | Two show tokens | Fixed — D-7 says the board's token exists only because the board is bridged |
| M-7 | minor | D-4, D-5, D-6 repeat the table, Edges and Reach | Fixed — the Decisions point there |
| M-8 | nit | Promote's and the Source type page's `show` still do nothing | Logged — no map row names it; `pvShowsOnRequest` is their slot when one does |

### Executability

| ID | Severity | Finding | Answer |
| --- | --- | --- | --- |
| X-1 | blocker | STEP-3 to STEP-5 delete methods `apply` still calls until STEP-6 | Fixed — each step removes its own `apply` reset; STEP-5 removes `appliedWorkspace`; STEP-6 is entries only |
| X-2 | blocker | How a failed save keeps the draft is undecided | Fixed — `save` takes an `Outcome` (`.saved`, `.kept(error:)`); §6 "Failure" says each editor's return; AC-1.7 |
| X-3 | major | `editingNoteID` lifecycle; Edit on B while A is dirty silently drops A | Fixed — `editingNoteID` is computed from the draft (M-2); §6 "Note edit"; AC-1.6; T-4 |
| X-4 | major | The header's three type usages not named | Fixed — the `typeDraft` table row names each line and its replacement |
| X-5 | major | No credibility binding recipe | Fixed — `selectedKey` and `argument` accessors over `draft.current` |
| X-6 | minor | No step for the version bump | Fixed — STEP-7 names `VERSION`, `core/version.go`, the three `MARKETING_VERSION` lines |
| X-7 | minor | The install row reads as if `[Kind]` exists | Fixed — the row says it changes |
| X-8 | minor | The map's Batch 2 rule and S18-06 scope still list `appliedWorkspace` | Fixed — STEP-7 |
| X-9 | minor | Unnamed credibility tests; `session.reread` spelled loosely; hold name | Fixed — §8 names them and spells the calls |
| X-10 | nit | `PVInlineDraft<String>()` beside a defaulted init could be ambiguous | Fixed — `PVInlineDraft.text(saved:)` |

## Round 2

### Executability

| ID | Severity | Finding | Answer |
| --- | --- | --- | --- |
| X-11 | major | The plan calls `edit.show()`, which the sketch lacks | Fixed — `show()` in the sketch; the entry calls it |
| X-12 | major | Section `unsavedEntries` have no step | Fixed — STEP-3, STEP-4, STEP-5 add them; STEP-6 concatenates |
| X-13 | major | Focus handle not passed to the `PVTextArea` | Fixed — Show row: the same handle goes to `focus:`; `activateOnAppear` stays |
| X-14 | major | The identity helper cannot tell success from a gone Source | Fixed — §6 Failure: the helper returns `Outcome`, with the one empty-title check |
| X-15 | minor | Credibility `isSaving`; a clean open draft that goes stale | Fixed — `isSaving` is `draft.isSaving` (Deletes); Edges "Clean open draft" accepts the edge |
| X-16 | minor | `isDashedUnset` is a static; check 4 at Wide | Fixed — table wording; manual check 6 |

### Maintainability

Round-1 answers M-1 to M-8 checked and hold.

| ID | Severity | Finding | Answer |
| --- | --- | --- | --- |
| M-9 | blocker | `editingNoteID` read `edit.value`, so a note keystroke re-evaluated the whole notes list, against §6 Scale | Fixed — `PVInlineDraft.opened`, written only by `begin` and `close`; `isOpen` and `saved` read it; `editingNoteID` is `edit.opened?.id`; T-1 `openedIsStableWhileTyping` |
| — | minor | The credibility `saved` captured `self` through `savedKey` / `savedArgument` | Fixed — reads `context.workspace?.credibility` |
