# Ship log — S18-34 Errors are spoken by default

**Plan:** [`S18-34-errors-spoken-by-default.md`](S18-34-errors-spoken-by-default.md) · **Branch:** `s18-34-errors-spoken-by-default` · **PR:** #1087
**State:** ready

## Round 0 — implement
Head `64e49156d`. Gate PASS (orchestrator re-ran). Report: version bumped 0.63.7 → 0.63.8 (main had moved to 0.63.7 after planning); code, docs and bump in one commit plus the landing commit; main moved past `05b8aff` but every Current state row held; sweep left only `SourceDateDialog.swift:70` `announces: true`, as planned. AC-1.4, AC-2.2–2.4 are the user's manual check.

## Round 1 — review
Base `b055f6929`, head `64e49156d`. Reviewers: CON, MNT, UX, SEC+PRF (SEC+PRF routed by path: `EvidenceGraphView.swift`, `SourcesListView.swift`).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| UX-1 | UX | major | Add Source speaks the untouched field's "required" error on the first edit of Title or Type | To user → Fix now → F-3 (user, 2026-12-01: "it shouldn't show a field-level error there unless you try to hit the Save or Submit button without filling it out … fix it here"; reverses `7c3e18fa0`) | verified: `SourceFields.showErrors()` sets both errors on either edit; `PVField` now speaks them at `.high`. Rule set deliberately in `7c3e18fa0` ("Show both Source field errors once either Title or Source type is edited."); the fix either changes what is drawn (plan: "Nothing drawn changes") or brings back a silent knob D-3 removed |
| UX-2 | UX | minor | Omnibar failure spoken twice: the hidden `PVPopupListMeasure` copy also mounts the danger callout | Fix now → F-1 | verified: `.hidden()`/`.accessibilityHidden` do not stop `onAppear`; `PVAnnounceModifier` posts on appear. Same measure copy in `PVComboBox.swift:453`. Regression this PR adds |
| MNT-1 (CON-1) | MNT, CON | minor | `add.editLabel("x")` left checking nothing after T-2 removed its assertion | Fix now → F-2 | verified: `SourceTypesModelTests.swift:249` |

SEC+PRF: no findings. CON: no findings beyond the nit deduped into MNT-1.

Nits (logged): `MNT-2 · PVErrorText.swift:24 · default announces: Bool = true instead of resolving through speaks(danger:announces:)`

### Fix plan 1

Order: F-3 (major) first, then F-1, F-2.

**F-3 — A Source field shows its own error only; the other field's error waits for Save** (from UX-1; user decision)
Files: `macos/App/Features/Sources/SourceFields.swift`, a test in `macos/ProvenenciaTests/` (`SourcesModelTests.swift` or a new `SourceFieldsTests.swift`). Skill: `add-swift-test`.
Failing test first: the rule moves out of the view's private `showErrors()` into a pure static function on `SourceFields` (or an extension of `SourcesModel.Draft.Validation`) that the test calls, e.g. `SourceFieldErrorsTests/editingTitleLeavesTypeErrorHidden` — empty Type, no errors shown, Title edited to "a": title error nil, type error stays nil (today it becomes `typeRequired`).
Do: on an edit to Title, `titleError = validation.titleError`; `typeError` is only cleared (set to nil when `validation.typeError == nil`), never set. Same the other way for an edit to Type. Save/submit keeps setting both (`SourcesModel.swift:487-488`, `SourceCopyModel.swift:250-251` unchanged), so an empty field shows its error only after Save; once shown, editing that field follows its validation (clears when filled, shows again if emptied). Rewrite the `SourceFields` header comment's display rule to say this. Applies to Add Source and Copy Source alike (shared view). Test cases: title edit with empty type → type stays hidden; type edit with empty title → title stays hidden; after Save showed both, filling Type clears type error and leaves title error; emptying Title after typing shows the title error.
Check: the new tests pass; `rg "showErrors" macos/App` shows no stale caller; scripts/check-pr.sh PASS. Note the reversal of `7c3e18fa0`'s rule in the plan's Landed note and the PR body under **Calls made in review** ("user's call").

**F-1 — The measuring copy of a popup list speaks nothing** (from UX-2)
Files: `macos/App/DesignSystem/Components/Announce/PVAnnounce.swift`, `macos/App/DesignSystem/Components/PopupList/PVPopupList.swift`. Skill: `add-ui-component`.
Failing test first: none reaches `onAppear` in a hidden view headlessly; prove by the manual check (omnibar search failure spoken once).
Do: add a kit environment value (e.g. `\.pvAnnounceSuppressed`, default false) that both `PVAnnounceModifier` and `PVTriggeredAnnounceModifier` read and skip posting when true; `PVPopupListMeasure` sets it on `rows`. Update the `PVAnnounce` doc comment and the README Popup row's measuring-copy sentence. No call-site change.
Check: `rg "pvAnnounceSuppressed" macos/App` shows only the env key, the two modifiers and `PVPopupListMeasure`; scripts/check-pr.sh PASS.

**F-2 — Drop the step that checks nothing** (from MNT-1, CON-1)
Files: `macos/ProvenenciaTests/SourceTypesModelTests.swift`.
Do: delete `add.editLabel("x")` at the end of `addingADuplicateUserKeySurfacesTheErrorUnderTheLabel` (`editingTheLabelShowsAndClearsItsError` already covers clearing).
Check: scripts/check-pr.sh PASS.

## Round 1 — fix
Head `ba9bdbddc`. Gate PASS (orchestrator re-ran). F-3 `a34232359` (rule moved to `SourceFields.errorsAfterTitleEdit`/`errorsAfterTypeEdit`, `SourceFieldErrorsTests`; tests written with the fix since the functions did not exist), F-1 `1dbcb805f` (`pvAnnounceSuppressed`; README Popup row also names it, as asked; manual check only), F-2 `ba9bdbddc`.

MNT-1 (F-2): **Resolved** — read the commit; only the dead `add.editLabel("x")` line removed.

## Round 2 — review
Scope `64e49156d...ba9bdbddc`. Reviewers: UX (UX-1 major Fix now). CON, MNT, SEC+PRF had no Fix-now blocker or major.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| UX-1 | UX | major | (round 1) | Resolved | `SourceFields.swift:161-169` sets only the edited field's error; Save paths unchanged; `SourceFieldErrorsTests` covers the four cases |

UX-2 (F-1): **Resolved** — the reviewer confirmed `PVPopupListMeasure` sets `pvAnnounceSuppressed` for both callers; no other `.hidden()` copy holds a speaking view.
No new blockers. Reviewer note (not a finding), taken to the user: Add Source and Copy Source disable Save while the draft is invalid (`SourcesListView.swift:374`, `SourceCopyModel.swift:176`), so after F-3 an untouched required field never shows its error — Save is disabled with no stated reason.

## Result
Merged `origin/main` (`542a32620`) → head `750a4bbbb`, gate PASS · CI: see PR · open: none · follow-ups: — · to user: — (disabled Save answered in User round 1).

## User round 1 — quick fix
Batch: USR-1 (user, 2026-12-01). Path chosen by the user: quick fix.

| ID | Note | Decision |
| --- | --- | --- |
| USR-1 | Add Source's Type "required" error serves nothing (Create is disabled until Title and Type are filled; the red star marks them) and showed under Type even with Census picked after Tab. Remove it | Fixed in `2c43ab30f`: `typeError` and `sources.add.typeRequired` removed; validation keeps `typeMissing` so Save still waits. Answers the round-2 note on the disabled Save (user: fine as is). The stray error after a Tab pick was not reproduced in code (commit writes the selection through the binding); moot now, Save enabling after a Tab pick is in the manual check |

Gate PASS at `2c43ab30f`.

## Cost
Plan: 3,259 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 111k |
| 1 | CON | opus | 66k |
| 1 | MNT | opus | 68k |
| 1 | UX | opus | 92k |
| 1 | SEC+PRF | opus | 61k |
| 1 | implementer (fix) | sonnet | 99k |
| 2 | UX | opus | 38k |
| U1 | orchestrator (quick fix) | — | — |
| | **Total** | | **535k** |
