# Ship log — S15-42 The Source date can be unknown, supplied or flagged

**Plan:** [`S15-42-source-date-marks.md`](S15-42-source-date-marks.md) · **Branch:** `s15-42-source-date-marks` · **PR:** #1052
**State:** ready

## Round 0 — implement
Head `08d78cc23`. Gate PASS (orchestrator run). Report deviations: kind-rule file named `Platform/CitationRequirementMarkKind.swift` (duplicate stringsdata name); `pvFieldFocus` `returnAction` is a plain closure; dialog Clear date claims Year focus; `SourceDateFormModel` `initialMark` defaults nil; `main` drift (S16-75) checked, no Current-state row false. AC-4.4 has no unit test (manual check 6). Stale-phrase hits left in landed plans and review logs only.

## Round 1 — review
Reviewers: CON, MNT, UX, SEC+PRF.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| UX-1 | UX | major | Dialog's two boxes take no focus handle; unreachable by Tab without Full Keyboard Access, and an unknown Source's dialog has no keyboard way in | Fix now → F-1 | verified: `SourceDateDialog.swift:41` `enum Field { case year }`, no `unknownFocus`/`suppliedFocus`; `PVCheckbox` doc (this PR) says the handle is what makes it focusable without FKA. Brief DM-1 (agreed board): "the same in the dialog and both sheets". Supersedes plan § 6 row "Dialog focus", whose premise "the key loop reaches them" holds only with FKA on; not a D-#, AC or working rule |
| SEC-1 | SEC | minor | `shown`'s date branch skips `truncate`, so `Display` can exceed `MaxDisplayBytes` | Fix now → F-2 | verified: `render.go` `shown` date branch has no `truncate`; an in-app 4096-byte phrase supplied gives 4098 > cap the doc promises; one line |
| MNT-1 | MNT | minor | `DisplayBuiltin` repeats `printed`'s unknown-text pick; dead non-built-in path (D-2 rejected); redundant `!= ""` | Fix now → F-3 | verified `render.go:174,232`; one caller |
| MNT-2, CON-1 | MNT, CON | minor | Stale docs: `CatalogSource.dateMark` "sent back unchanged"; `SourceDateText` type doc says the header reads `line` | Fix now → F-4 | verified `GenealogyStore.swift:59` |
| MNT-3 | MNT | minor | Enum `MetadataBoardMarkKind` lives in `CitationRequirementMarkKind.swift`; the file named for it holds only extensions | Fix now → F-5 | verified; repo uses `Type+Facet.swift` for extension files |
| MNT-4 | MNT | minor | T-4 parity loop compares `markKind(hasValue:)` with itself | Fix now → F-6 | verified `MetadataBoardMarkKind.swift:7` delegates |
| CON-2 | CON | minor | AC-1.3 "untick Unknown, Save sends the date with no mark" not exercised | Fix now → F-6 | verified: no `save()` after `form.mark = nil` |
| UX-2 | UX | minor | Sheet hint "leave blank for an undated Source" points at the case the new box covers | Fix now → F-7 | small copy call; listed under Calls made in review |
| CON-3 | CON | nit | Map's S15-D22 row says the control is "reused by S15-42" | Fix now → F-4 | stale line in a file this PR changes |

Nits (logged): `MNT-5 · SourceDateMarks.swift:30 · inline ticked(_:on:)` · `MNT-6 · SourceDateMarks.swift · could live in Features/Sources` · `UX-3 · SourcePageIdentityHeader.swift:562 · amber ring shares the red dot's hover text (brief copy)`

### Fix plan 1
Supersedes: plan § 6 macOS row "Dialog focus" (F-1), per brief DM-1. Record it in the plan's Landed note.

**F-1 — The dialog's boxes take focus handles, as in the sheets** (from UX-1)
Files: `macos/App/Features/Sources/SourceDateDialog.swift`; manual check 6 in the plan. Skill: `add-ui-component`.
Do: `enum Field { case unknown, supplied, year }`; `order` is `[.unknown]` while `SourceDateMarks.formIsOff(model.mark)`, else `[.unknown, .supplied, .year]`. Pass `unknownFocus:`, `suppliedFocus:`, `yearFocus:` as `PVFieldFocus($focus, equals:, in: order)`, as `SourceFields.swift` does. `onAppear` claims `.unknown` when `formIsOff`, else `.year`. Add a dialog line to the plan's manual check 6 (Tab reaches both boxes; on an unknown Source focus starts on the first box).
Check: app builds; scripts/check-pr.sh PASS.

**F-2 — `Display` caps a date's text** (from SEC-1)
Files: `core/citationformat/render.go`, `render_test.go`.
Failing test first: `TestDisplay` case — a supplied date whose phrase is `MaxPhraseBytes` long; `len(Display(v)) <= MaxDisplayBytes`.
Do: in `shown`, pass the date text through `truncate(text, limit)`, as the text branch does.
Check: the test passes.

**F-3 — One place for a built-in's unknown text** (from MNT-1)
Files: `core/citationformat/render.go`.
Do: add `builtinUnknownText(row int) string` (or equivalent) used by `printed` and `DisplayBuiltin`. Drop `DisplayBuiltin`'s non-built-in path and its doc sentence (D-2 rejected it), and the redundant `t.Builtin != ""`.
Check: `rg -n "UnknownText" core/citationformat/render.go` shows the row read in one helper only; go tests pass.

**F-4 — Stale docs** (from MNT-2, CON-1, CON-3)
Files: `macos/App/Platform/GenealogyStore.swift:59`, `macos/App/Platform/SourceDateText.swift` type doc, `docs/deployment-plan/spike-15/deployment-plan.md` S15-D22 design row.
Do: `dateMark`: "The mark the engine settled for `date`; nil is no mark. The date dialog and the Add and Copy sheets edit it (`SourceDateMarks`)." `SourceDateText`: the header reads `shown(_:)`; `PVPublishedDate` and the Copy form read `line`. Map row: drop "reused by S15-42" (the Source date uses two checkboxes).
Check: `rg -n "back unchanged" macos` prints nothing.

**F-5 — The enum's file carries its name** (from MNT-3)
Files: `macos/App/Platform/CitationRequirementMarkKind.swift` → `Platform/MetadataBoardMarkKind.swift`; `Features/MetadataBoard/MetadataBoardMarkKind.swift` → `Features/MetadataBoard/MetadataBoardMarkKind+Board.swift`; `project.pbxproj`; plan Landed note.
Do: rename both (git mv), update the project, fix the Landed note's line about the file name.
Check: app builds; no duplicate basenames.

**F-6 — Tests that can fail** (from MNT-4, CON-2)
Files: `macos/ProvenenciaTests/MetadataRequirementMappingTests.swift`, `SourcePageModelTests.swift`.
Do: remove the 16-case loop at line ~114, keeping direct `markKind(hasValue:)` expectations (required, possiblyRequired, covered, optional, nil with a value, nil with no requirement). In `dateFormMarks`, after `form.mark = nil` expect `form.canSave`; then on a fresh form over a dated Source tick Unknown, untick, change the day, save, and expect the new day with `dateMark == nil`.
Check: tests pass.

**F-7 — The sheets' hint no longer points at the undated case** (from UX-2)
Files: `macos/App/Platform/L10n.swift` `formPublishedDateHint`, `Localizable.xcstrings`. Skill: `add-localized-string`.
Do: default value "Optional. If the source gives no date, tick Published date unknown." Update the comment if it names the old wording.
Check: localizable checks PASS.

## Round 1 — fix
Head `d4ee143ef`. Gate PASS (orchestrator run). F-1 – F-7 done. F-2 ran red first (len 4098 > 4096). F-5 needed no pbxproj edit (no per-file references). Minors read by the orchestrator: SEC-1, MNT-1 – MNT-4, CON-1, CON-2, UX-2 — see Round 2.

### Fix plan 1 addendum (user request, 2026-11-30)
**F-8 — `pvFieldFocus` takes `alwaysFocusable`** (user, for S16-84)
Files: `macos/App/DesignSystem/Components/Input/PVFieldFocus.swift`; plan Landed note; PR body deviations.
Do: add `alwaysFocusable: Bool = true` as the third parameter of `pvFieldFocus(_:returnAction:)`. true keeps today's body exactly (`.focusable()`, `PVFieldTabClaim`, `focus.apply`, and with a `returnAction` also `pvActivatesOnReturn(when:)` and `pvSheetTakesReturn`). false skips only `.focusable()`; the `.focused` binding, Tab claim and Return rules stay. Doc sentence: "`alwaysFocusable: false` leaves focusability to the key loop (a Tab stop only with Full Keyboard Access), for a link whose neighbours are not Tab stops of their own." Change no caller. One commit: "Let a kit control take a focus handle without becoming a Tab stop of its own." Landed note (and PR body if it lists deviations): "pvFieldFocus takes alwaysFocusable (default true) for S16-84's links." No VERSION change.
Check: app builds; PVFieldFocusTests and PVSegmentedControlTests pass; scripts/check-pr.sh PASS.

## Round 1 — fix (addendum)
Head `8df726d60`. Gate PASS (orchestrator run). F-8 done; no caller passes `alwaysFocusable`.

## Round 2 — review
Reviewers: UX (the only lens with a Fix-now major). Scope `08d78cc23...8df726d60`.
UX-1 **Resolved** (UX reviewer). Minors read by the orchestrator, all **Resolved**: SEC-1 (`shown` truncates the date; red-first test), MNT-1 (`builtinUnknownText`, non-built-in path gone), MNT-2/CON-1 (docs rewritten; `rg "back unchanged" macos` empty), MNT-3 (files renamed), MNT-4/CON-2 (tests), UX-2 (hint), CON-3 (map row). No new findings.

## Result
Gate PASS at `8df726d60` · `origin/main` unmoved since the branch was cut (`679f8450e`) · CI pending · open: none · follow-ups: none · to user: —

## Cost
Plan: 5,230 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 231k |
| 1 | CON | opus | 110k |
| 1 | MNT | opus | 100k |
| 1 | UX | opus | 83k |
| 1 | SEC+PRF | opus | 64k |
| 1 | implementer (fix) | sonnet | 112k |
| 1 | implementer (F-8) | sonnet | 75k |
| 2 | UX | opus | 32k |
| | **Total** | | **~907k** |
