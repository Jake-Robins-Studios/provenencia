# Ship log — S19-10 Edit a saved row on the card

**Plan:** [`S19-10-edit-saved-row.md`](S19-10-edit-saved-row.md) · **Branch:** `s19-10-edit-saved-row` · **PR:** #1246
**State:** ready

## Round 0 — implement
Head `f7d300e2b`. Lint PASS. Report: deviations — `selectRowCitation` async (started in a `Task`, uses `cachedCitation`); `FakeUpdateObservationCall` gains `depictionFileWasPresent`; `EvidenceSubjectCardLayout.stack`/`restacked` `@MainActor`; a saved edit calls `end()`; `liveOpenRow` reads `draft.opened`; T-11 forces `getCitation` via `listCitationsByArtifactError`; T-5–T-9 use a Birth date harness Property; layout tests unwrap `card.add`.

## Round 1 — review
Gate (beside review): PASS (no perf). Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers: all RUN).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1, UX-1 | CON, UX | major | A term row's edit opens with an empty field when the Property's terms are not loaded yet | Fix now → F-1 | verified: `termsLoaded()` sets only `picker.options`; `rebuild()` sets text only on a loaded match; `warmTerms(for:)` is in flight from `enterValueStep`. CON carries a failing test |
| CON-2 | CON | major | No test edits a term or yes-or-no row (AC-1.8, AC-1.9); `entryOccupation` is a text Property | Fix now → F-2 | verified: no `chooseTerm`/`chooseBoolean` after `// MARK: Editing a saved row` |
| MNT-2 | MNT | major | `submitEdit` copies `submitAdd`'s save body (announce, refusal, saved-without-row, error mapping) | Fix now → F-3 | same-pass cleanup; code this PR adds |
| MNT-1 | MNT | major | `docs/macos-client-patterns.md:152` still says `PVInlineDraft<ObservationRowValues>`, add-only, dirty vs empty | Fix now → F-4 | verified: `rg "PVInlineDraft<ObservationRowValues>" docs` |
| UX-2, UX-4 | UX | major | The card's VoiceOver named action reads "Edit citation" (comment: opens the composer) but now edits the first row in place | Fix now → F-5 (call made in review) | verified: `L10n.swift:2024`. The plan's Strings and D-2 call this action "Edit property"; the value becomes that, same key, no new string, so D-13 holds |
| PRF-1, MNT-5 | PRF, MNT | minor | `cachedCitation` warms every Artifact's Citations list on a row edit; plan Scale says one `getCitation`. Preferred-first order and fallback copied in each caller | Fix now → F-6 | verified: `query(key)` warms (`WorkspaceSession.swift:225-231`); same-pass cleanup for MNT-5 |
| CON-3 | CON | minor | Edit with no click during another card's save: `open` before `selectSubject` drops `reopenOn` | Fix now → F-7 | verified: `EvidenceGraphModel+CardActions.swift:37-40` opens then selects; `addProperty` selects first |
| MNT-3 | MNT | minor | The saved Observation lookup is written four times with drifting checks; the add's empty draft built three times | Fix now → F-8 | code this PR adds |
| MNT-4 | MNT | minor | Unreachable Add property fallback in `stack`'s uncited branch makes `stack`/`restacked` `@MainActor` | Fix now → F-9 | verified: `EvidenceSubjectCardLayout.swift` uncited branch `addPart ?? .add(...)` |
| MNT-6 | MNT | minor | `open(.edit)` returns a Bool that S19-11/S19-12 must split by reason | Fix now → F-10 | code this PR adds (Fit named S19-11 → Fix now) |
| UX-3 | UX | minor | `try? await store.getCitation` in `selectRowCitation` hides a failed read | Fix now → F-6 | small: keep behavior, log the error |
| CON-4 | CON | minor | AC-1.14's bridge case has no test | Fix now → F-11 | verified: no `performCardAction` test with a bridge id |
| CON-OUT-1 | UX (from CON) | minor | A single click on a saved row still shows the hover chip though it runs nothing now | Logged → manual check | a look call against `cd-9`; added to the PR's manual check |

Nits (logged): `MNT-7 · EvidenceCardOpenRow.swift:630 · move(…isEditing: Bool = false) Bool default for one caller` · `MNT-8 · EvidenceCardView.swift:773 · bridge wraps every row into .saved each paint` · `CON-5 · EvidenceCardLiveRowHostedTests.swift:155 · Negative checkbox doc comment sits above editKeyFlow; move it back over negativeKeyFlow` · `CON-6 · CitationComposerModelTests.swift:1319 · script.fail(getCitation) fails every id; check the test still reaches only cit-2`

### Fix plan 1

**F-1 — A term edit shows its saved term when the terms load late** (from CON-1, UX-1)
Files: `macos/App/Features/EvidenceGraph/EvidenceCardLiveRowView.swift`, `macos/ProvenenciaTests/EvidenceCardLiveRowHostedTests.swift`. Skill: `add-swift-test`.
Failing test first: `EvidenceCardLiveRowHostedTests/aTermEditShowsItsTermWhenTheTermsLoadLate` — a Role row (`entryRole`, `valueTermID = entryWitnessTerm.id`) opened as an edit with `warmsTerms: false`; settle until `picker.options` is non-empty; expect `picker.text == "Witness"` (today "").
Do: in `termsLoaded()`, when the picker's typed text is empty and the draft holds a `valueTermID`, set `picker.text` to that option's label, as `showChosenTerm(id:)` does. Keep the existing rule that text the user typed is kept.
Check: the test passes; `scripts/lint.sh` PASS.

**F-2 — Edit tests for a term row and a yes-or-no row** (from CON-2)
Files: `macos/ProvenenciaTests/EvidenceCardEntryControllerTests.swift`, `ObservationEntryFixtures.swift` if a fixture needs a term value.
Do: add (a) an edit of a Role row (term `entryWitnessTerm`) that `chooseTerm(id:)`s another term and submits → exactly one `updateObservation` with the new `valueTermID` on the row's own Citation; (b) an edit of a Can read row (`valueBoolean: true`) that `chooseBoolean(false)` and submits → `valueBoolean == false`; (c) Return on each unchanged writes nothing.
Check: the tests pass; `scripts/lint.sh` PASS.

**F-3 — One save path for add and edit** (from MNT-2)
Files: `macos/App/Features/EvidenceGraph/EvidenceCardEntryController.swift`; `macos/App/Features/Catalog/ObservationEntry/ObservationRowValues.swift`.
Do: add one private helper (e.g. `saveRow(build:write:)`) that owns the entry/spoken/announce/orders preamble, the refusal → `.kept(error:)` branch, the "Saving" announce, and the `CatalogSavedWithoutRow` / `L10n.Errors.message` mapping. `submitAdd` and `submitEdit` pass only their build step and store call. Add an `updated(id:ref:citationID…:vocabulary:)` overload on `ObservationRowValues` beside `observation(vocabulary:)` that resolves the Property and returns the same refusal, so `submitEdit` no longer resolves it by hand. No behavior change; existing T-5–T-9 and add tests stay green.
Check: `rg -n "CatalogSavedWithoutRow" macos/App/Features/EvidenceGraph/EvidenceCardEntryController.swift` prints one catch; tests pass; `scripts/lint.sh` PASS.

**F-4 — Client-patterns doc names the new draft** (from MNT-1)
Files: `docs/macos-client-patterns.md` (line ~152).
Do: the open row is a new row (Add property) or an edit of a saved row; its draft is `PVInlineDraft<EvidenceCardRowDraft>` (target and values); it is dirty when it differs from empty (add) or from the saved row (edit, `differsAsEdit`).
Check: `rg -n "PVInlineDraft<ObservationRowValues>" docs` prints nothing.

**F-5 — The card's VoiceOver action reads "Edit property"** (from UX-2, UX-4)
Files: `macos/App/Platform/L10n.swift` (`evidenceGraph.subject.editPropertyAccessibility`), `macos/App/Localizable.xcstrings`. Skill: `add-localized-string`.
Do: change the default value from "Edit citation" to "Edit property" (the name the plan's D-2 and Strings line use) in both files, same key. Comment: "VoiceOver action on a Subject card that opens its first property row for editing in place, or in the citation composer for a name, date or picture row." No new key (D-13).
Check: `rg -n '"Edit citation"' macos/App/Platform/L10n.swift` no longer matches this key; `scripts/lint.sh` PASS (localizable).

**F-6 — A row's Citation: loaded lists, then one read; one rule shared with the composer** (from PRF-1, MNT-5, UX-3)
Files: `macos/App/Features/Workspace/Session/WorkspaceSession+EvidenceGraphs.swift` (`cachedCitation`), `macos/App/Features/EvidenceGraph/EvidenceGraphModel+CardActions.swift` (`selectRowCitation`), `macos/App/Features/CitationComposer/CitationComposerModel.swift` (~1141-1195).
Do: give the session helper `preferring: String?` and `among: [String]` so it builds the preferred-first, de-duplicated order itself, and a `warm: Bool` (or two named entry points): the card path reads only lists already loaded (no `query(key)`), the composer keeps its warming walk. Callers drop their hand-built order. On a miss the card makes the one `store.getCitation`; replace its `try?` with `do`/`catch` that logs the error with the app's logger and leaves the selection (T-11's behavior). If the getCitation fallback can be shared by both callers without changing what the composer reads, share it.
Failing test first: in `EvidenceGraphModelTests`, editing a row cited on a non-shown Artifact whose Citations list is not loaded makes one `getCitation` call and no `listCitationsByArtifact` call (today it lists).
Check: the test and T-11 pass; composer tests pass; `scripts/lint.sh` PASS.

**F-7 — Select the Subject before opening its edit** (from CON-3)
Files: `macos/App/Features/EvidenceGraph/EvidenceGraphModel+CardActions.swift` (edit-property `default:` branch), `macos/ProvenenciaTests/EvidenceGraphModelTests.swift`.
Failing test first: a second Subject's add row saving (hold `addObservationsToCitation`, submit); `performCardAction(subjectID: "s1", actionID: editPropertyActionID("obs-occupation"))`; release; expect `entry.editingObservationID == "obs-occupation"` (today nil).
Do: call `selectSubject(id:)` (when not already the only selection) before `entry.open(.edit…)`, as `addProperty` does.
Check: the test passes; `scripts/lint.sh` PASS.

**F-8 — One read of the edited saved Observation; one empty add draft** (from MNT-3)
Files: `macos/App/Features/EvidenceGraph/EvidenceCardEntryController.swift`, `EvidenceGraphModel+CardActions.swift`.
Do: add one controller read (e.g. `savedObservation(_ target:) -> CatalogObservation?`, or for the open edit) used by `start(of:)`, the draft's `saved:` closure, `submitEdit` and `selectRowCitation`. Build the add's empty `EvidenceCardRowDraft` in one static used by `start`, `saved:` and `submit()`'s fresh row.
Check: `rg -n 'first\(where: \{ \$0.id == observationID' macos/App/Features/EvidenceGraph` prints one line (the helper); tests pass; `scripts/lint.sh` PASS.

**F-9 — Drop the unreachable Add property fallback** (from MNT-4)
Files: `macos/App/Features/EvidenceGraph/EvidenceSubjectCardLayout.swift`.
Do: make the uncited branch take a non-optional part (so the type says it is always there), drop `addPart ?? .add(EvidenceCardAddRowLayout(...))`, and remove the `@MainActor` on `stack` and `restacked` if nothing else needs it.
Check: layout tests pass; `scripts/lint.sh` PASS.

**F-10 — `open(.edit)` says why it did not open** (from MNT-6)
Files: `EvidenceCardEntryController.swift`, `EvidenceGraphModel+CardActions.swift`, the tests that read the Bool.
Do: return a small enum (e.g. `.opened`, `.sheet` for a row whose editor is not inline, `.unavailable` for Subject/Observation/Property gone). `performCardAction` sends `.sheet` and `.unavailable` to the composer as today; S19-11 then presents its sheet on `.sheet`. No behavior change.
Check: tests pass; `scripts/lint.sh` PASS.

**F-11 — Pin AC-1.14's bridge case** (from CON-4)
Files: `macos/ProvenenciaTests/EvidenceGraphModelTests.swift` (`editPropertyOpensInPlaceOrInTheComposer`).
Do: assert a bridge card's row returns `composerLocation(forObservationID:subjectID:)` and leaves `entry.editingObservationID` nil.
Check: the test passes.

Nits ride along: CON-5 (move the doc comment back over `negativeKeyFlow`), CON-6 (if `script.fail(getCitation)` can scope to `cit-2`, scope it).

## Round 1 — fix
Head `80e4374ef` (one commit for the round). Lint PASS; 277 targeted Swift tests pass. F-1, F-6, F-7 red first. F-1–F-11 done. F-8 partly: the lookup is one helper in the controller; `EvidenceGraphLocations.swift:92,:101` still hold their own (outside the fix plan's files). CON-6 not done: `FakeScript.fail` takes no id. Deviations: `saveRow` generic over the write; `cachedCitation(preferring:among:warming:)`, composer warms, card does not; failed `getCitation` logged with `NSLog` (no app logger); F-7 also selects the Subject before a composer route; F-9 split into `stackCited`/`stackUncited`; F-10 `EvidenceCardOpening`; F-11 assertion in `bridgeCitationEditOpensExistingCitation`.

Resolved by the orchestrator's read (minors, reviewer not sent back): PRF-1, MNT-5 (F-6) — Resolved: card path reads `queryHandle(key)?.value` only, order built in the session helper; UX-3 — Resolved: `do`/`catch` + `NSLog`, selection left.

## Round 2 — review
Gate: none beside it (step 8 runs the full gate). Reviewers: CON, MNT, UX (each had a Fix-now major). All Clean.
CON-1, CON-2, MNT-1, MNT-2, UX-1, UX-2 Resolved. MNT-3 Resolved by the orchestrator's read: the two lookups left in `EvidenceGraphLocations.swift:92,:101` predate this PR (file untouched) and also read bridges, which the controller helper does not. CON-3, CON-4, MNT-4, MNT-6 Resolved (CON reviewer checked F-7, F-9, F-10). No Fix plan 2.

Nits (logged): `CON-7 · EvidenceGraphModelTests.swift · editingARowOnAnUnloadedArtifactReadsOnlyItsCitation checks one getCitation but not zero listCitationsByArtifact`

## Result
Full gate PASS at the head (perf SKIP: no change under `api/`, `core/`, `go.mod`, `go.sum` or the perf scripts) · open: none · follow-ups: none · to user: — · calls made in review: UX-2 wording "Edit property".

## Cost
Plan: 4,963 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 326k |
| 1 | CON | opus | 150k |
| 1 | MNT | opus | 109k |
| 1 | UX | opus | 100k |
| 1 | SEC+PRF | opus | 85k |
| 1 | implementer (fix) | sonnet | 166k |
| 2 | CON | opus | 58k |
| 2 | MNT | opus | 47k |
| 2 | UX | opus | 36k || | **Total** | | **1,183k** |
