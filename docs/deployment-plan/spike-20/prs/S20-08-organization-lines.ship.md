# Ship log — S20-08 Organization lines say what they mean

**Plan:** [`S20-08-organization-lines.md`](S20-08-organization-lines.md) · **Branch:** `s20-08-organization-lines` · **PR:** #1240
**State:** ready

## Round 0 — implement
Head `a7a54de94`. lint PASS; Swift tests (13 suites) and `go ./core` PASS. Report deviations: version 0.79.0 → 0.79.1 (main moved past the plan's 0.77.3); `PromoteFlow.hasUnsavedDecisions` kept per D-9 though only tests read it now; added `unsavedEntriesNameDecisionsAndLabelsApart`; `aTypedLabelIsUnsavedWork` reads `unsavedEntries[1]`; also updated `dateRow`'s doc comment and `.agents/skills/add-workspace-location/SKILL.md`; four code commits, not one per Step.

## Round 1 — review
Gate (beside review): PASS (no perf) at `a7a54de94`. Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers: all four RUN).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-1, CON-2 | MNT, CON | major | Promote's unsaved rule lives twice; `hasUnsavedDecisions` and T-8 cover code no screen reads | To user → Fix now → F-1 | verified: `PromoteModel.entry(label:has:)` gates `flow.manual && has(flow)`; `hasUnsavedDecisions` has no reader in `macos/App`. User (2026-12-11) chose counts in `PromoteFlow`, deleting `hasUnsavedDecisions` and `Row.hasUnsavedWork`. This supersedes D-9's "stays" but keeps its `manual` gate |
| PRF-1 | PRF (+ CON outside-lens) | major | `factsJoin` builds an AttributedString per fold step, quadratic, in `SourcePageArtifactRow` `body` | Fix now → F-2 | verified: `L10n.swift:418-424` resolves the format and runs `StyledFormat.attributed` on the whole joined text each step. Reviewer timed 3 ms at Scale (60 graphs), 54 ms at 4× |
| CON-1, UX-1 | CON, UX | minor | Marriage life line now reads "m. from 1849" / "m. until 1851"; plan never named it; translator comments say "the date" | To user → Fix now → F-3 | verified: `PersonLifeDisplay.eventLine` → `EventSecondaryDisplay.content` → `DateRowDisplay.line(dating:)`. User (2026-12-11) kept from/until |
| MNT-2 | MNT | minor | `StyledFormat.around` is taught by no guide | Fix now → F-4 | `rg StyledFormat .cursor/rules .agents/skills` finds only `attributed` |

Nits (logged): `MNT-3 · DateRowDisplay.swift:121 · .asOf arms build an unreached joined closure` · `MNT-4 · StyledFormat.swift:34 · say around(format:) is public for tests` · `UX-2 · EventDetailContent.swift:76-79 · "Other values" lists bare starts on a one-sided row` · `CON-3 · commit 5372f0ff4 leaves "via %@" visible until the next commit` · `CON-4 · commit 4008ad2f1 holds two behaviors`

### Fix plan 1
**F-1 — One unsaved rule for Promote, read from the flow** (from MNT-1, CON-2)
Files: `macos/App/Features/Promote/PromoteFlow.swift`, `PromoteModel.swift`, `macos/ProvenenciaTests/PromoteFlowTests.swift`, `PromoteModelTests.swift`. Skill: `add-swift-test`.
Failing test first: `PromoteFlowTests` `hasUnsavedDecisionsOnlyAfterAChange` rewritten onto the counts: after a decision and a typed label, `unsavedDecisionCount == 1` and `unsavedLabelCount == 1`; with `manual = false`, both are 0; a decided row that left the proposal counts 0. Add `PromoteModelTests` `aRowThatLeftTheProposalIsNoUnsavedEntry`: decide a row, reload the proposal without it, then `#expect(model.unsavedEntries.allSatisfy { $0.state() == nil })`.
Do: in `PromoteFlow`, add `unsavedDecisionCount` (`manual ? decidedRows.count : 0`) and gate `unsavedLabelCount` the same way (`manual ? rows.filter(\.hasTypedLabel).count : 0`). Delete `hasUnsavedDecisions` and `Row.hasUnsavedWork`. In `PromoteModel`, `entry` takes one `count: (PromoteFlow) -> Int` and a `label: (Int) -> String`. It is dirty when the count is above 0, and its label is built from that same count. Update the doc comments that name the deleted members, and the plan's Landed note: D-9's "`hasUnsavedDecisions` stays" is superseded by the user's call (2026-12-11), and the `manual` gate stays inside the counts.
Check: `rg -n "hasUnsavedDecisions|hasUnsavedWork" macos .agents .cursor docs/*.md` prints nothing outside `docs/deployment-plan/`; the tests pass; scripts/lint.sh PASS.

**F-2 — `factsJoin` in one pass** (from PRF-1)
Files: `macos/App/Platform/L10n.swift`, `macos/App/Platform/StyledFormat.swift` if a helper is needed, `macos/ProvenenciaTests/L10nResolutionTests.swift`.
Failing test first: none reaches the cost. Add `L10nResolutionTests` `factsJoinJoinsManyPartsInOrder`: 60 parts `"g0"…"g59"` (with an empty one in the middle) join to the same string as `parts.filter{!$0.isEmpty}.joined(separator: " · ")`. This pins the behavior across the rewrite.
Do: resolve `factsJoinFormat` once per call. Run `StyledFormat` once with two marker arguments (the trick `StyledFormat.around` uses) to get the separator and the order of the two slots. Then join in one pass: `joined(separator:)` when argument 1 comes first, a reversed join otherwise. Leave `SourcePageArtifactRow` alone.
Check: the test passes; existing `factsJoin` expectations in `L10nResolutionTests` unchanged; scripts/lint.sh PASS.

**F-3 — The marriage line's one-sided date** (from CON-1, UX-1)
Files: `macos/App/Platform/L10n.swift`, `macos/App/Resources/Localizable.xcstrings`, `macos/ProvenenciaTests/PersonLifeDisplayTests.swift`, the plan's §10. Skill: `add-localized-string`.
Failing test first: `PersonLifeDisplayTests` `aStartOnlyMarriageSaysFrom`: a product-origin marriage `CatalogEventSummary` with `dating = .span(low: 1849, openHigh: true)` → `eventLine(…)?.date == "from 1849"`. Also an end-only marriage → `"until 1851"`. These pin the reading the user kept, and pass once written.
Do: in the comments of the `lifeLine.marriage.*` keys that take a date (`dateAndPlace`, `dateOnly`, `withSpouse.dateAndPlace`, `withSpouse.dateOnly`), add in both files: "The date may be a one-sided period ('from 1849', 'until 1851')." Add a §10 Manual check step: a marriage dated by its start only reads "m. from …" on the Person page's Family section.
Check: tests pass; scripts/lint.sh PASS (localizable).

**F-4 — Teach `StyledFormat.around`** (from MNT-2)
Files: `.agents/skills/add-localized-string/SKILL.md`, `.cursor/rules/macos-l10n.mdc`.
Do: add one bullet beside the `NamePartDecoration` line in both: "A format whose argument is drawn by a view (a `PVTitleText`) is one format split with `StyledFormat.around(_:)`; its spoken copy formats the same resource (`L10n.Conclusions.timelineVia`)."
Check: scripts/lint.sh PASS (guidance-names).

## Round 1 — fix
Head `5caf04c2e`. lint PASS; Swift (PromoteFlow, PromoteModel, L10nResolution, PersonLifeDisplay: 113 tests) PASS. F-1 to F-4 done. Deviations: F-1's red run was a compile error; F-3 test is `aOneSidedMarriageSaysFromOrUntil` (both sides); F-1 test renamed `unsavedCountsOnlyAfterAChange`; three commits (F-2 and F-3 share `L10n.swift`).

## Round 2 — review
Gate: none beside it (step 8 runs the full gate). Reviewers: CON, MNT, SEC+PRF (each had a Fix-now major). UX-1 and MNT-2 read by the orchestrator: MNT-2 **Resolved** (same bullet in both guides); UX-1 **Not resolved** in form: the appended comments lack a sentence break ("2 = the place The date may be…"), so it goes to F-6.

Round-1 status: MNT-1/CON-2 Resolved (CON, MNT). PRF-1 Resolved (SEC+PRF; linear join read from code).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-5 | MNT | blocker | `factsJoin` adds a second marker-split beside `StyledFormat.around` | Fix now → F-5 | verified: `StyledFormat.swift:34-40` and `L10n.swift:423-431` each run `attributed` over markers and split the result, with different trim and fallback rules |
| CON-5, MNT-6, SEC outside-lens | CON, MNT | minor | `guard let first` unused in `factsJoin` (Swift warning) | Fix now → F-5 | `L10n.swift:420` |
| CON-6 | CON | minor | `factsJoin` doc comment still says "two at a time" | Fix now → F-5 | `L10n.swift:414-415` |
| MNT-7, CON/SEC outside-lens | MNT | minor | Marriage-key comments missing a period | Fix now → F-6 | `L10n.swift:2917,2922,2938,2943` and xcstrings |
| MNT outside-lens (PRF) | PRF | — | `spokenJoin` folds per step | Rejected | untouched by this PR (`git diff` of `L10n.swift` has no `spokenJoin` line); folds `String` through `L10n.format`, not AttributedString; callers join ≤5 fixed parts |

### Fix plan 2
**F-5 — One marker splitter in `StyledFormat`** (from MNT-5, CON-5, CON-6, MNT-6)
Files: `macos/App/Platform/StyledFormat.swift`, `macos/App/Platform/L10n.swift`, `macos/ProvenenciaTests/StyledFormatTests.swift`.
Failing test first: none reaches it; the existing `StyledFormatTests` `around` cases and `L10nResolutionTests` `factsJoinDropsEmptyParts` / `factsJoinJoinsManyPartsInOrder` pin the behavior through the rewrite. Add `StyledFormatTests` `piecesReadLiteralsAndSlotOrder`: `"%2$@ – %1$@"` with 2 arguments gives literals `["", " – ", ""]` and order `[1, 0]` (0-based argument indices); `"%1$@ · %2$@"` gives order `[0, 1]`.
Do: add one splitter to `StyledFormat`, e.g. `static func pieces(format: String, arguments: Int) -> (literals: [String], order: [Int])`. It runs `attributed(format:)` once over N distinct private-use markers and returns the literal text around them and the order the slots appear in (a slot the format drops is left out of `order`). Rewrite `around(format:)` as its one-argument case, keeping today's trimming and empty-string results. Have `factsJoin` read its separator (the middle literal) and order from it; when `order` is not two slots, fall back to `joined(separator:)` with that middle literal, or with the whole shape minus markers if none. No English `" · "` in Swift. Replace `guard let first = facts.first` with `guard !facts.isEmpty`. Rewrite `factsJoin`'s doc comment: one pass, separator and order from the format.
Check: `rg -n "FFFC|FFFD" macos/App/Platform` prints only `StyledFormat.swift`; tests pass; scripts/lint.sh PASS.

**F-6 — Sentence break in the marriage-key comments** (from MNT-7, UX-1)
Files: `macos/App/Platform/L10n.swift`, `macos/App/Resources/Localizable.xcstrings`.
Do: in the four `lifeLine.marriage.*` comments F-3 changed, put ". " before "The date may be…" in both files.
Check: `rg -n "[a-z] The date may be" macos/App` prints nothing; scripts/lint.sh PASS (localizable).

## Round 2 — fix
Head `31c52327b`. lint PASS; Swift (StyledFormat, L10nResolution, PromoteFlow, PersonLifeDisplay) PASS. F-5, F-6 done. Deviations: `StyledFormat.pieces` uses private-use markers from U+E000, so the `FFFC|FFFD` check prints nothing; `factsJoin`'s fallback (order not two slots) joins with `literals[1]` or all literals, never an English separator. Orchestrator read F-5: `around` is the one-argument case of `pieces`, no trap on a dropped or repeated slot.

## Finish
Merged `origin/main` (`f4f3fb8ec`, docs only) → `ec87696cc`. Full gate: PASS; go-perf SKIP (no change under `api/`, `core/`, `go.mod`, `go.sum` or the perf scripts).

## Result
Gate PASS · open: none · follow-ups: none · to user: MNT-1/CON-2 (answered: counts in the flow, supersedes D-9's "stays"), CON-1/UX-1 (answered: marriage line keeps from/until)

## Cost
Plan: 5,060 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | default | 201k |
| 1 | CON | opus | 121k |
| 1 | MNT | opus | 93k |
| 1 | UX | opus | 98k |
| 1 | SEC+PRF | opus | 69k |
| 1 | implementer (fix) | default | 94k |
| 2 | CON | opus | 40k |
| 2 | MNT | opus | 43k |
| 2 | SEC+PRF | opus | 37k |
| 2 | implementer (fix) | default | 70k |
| | **Total** | | **866k** |
