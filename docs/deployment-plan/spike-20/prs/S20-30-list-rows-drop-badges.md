# S20-30 — Conclusion list rows drop their +N badges

**Status:** Blocked — on boards S20-D2 and S20-D5
**Spike / slice:** Spike 20 · Batch 11 — Conclusion lists show what was chosen
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S20-D2](../design/S20-D2-list-rows-no-badges.md) (the four Conclusion lists) and [S20-D5](../design/S20-D5-timeline-row-no-badge.md) (the Person page's Timeline rows); boards not yet agreed
**Board:** the user writes the board link, section and frames here for each brief once agreed; the implementer opens them. Each frame is also described in words in § 6 macOS
**Depends on:** S20-D2, S20-D5
**Blocks:** —
**Branch:** `s20-30-list-rows-drop-badges`
**Version bump:** patch — a Mac-only change to how shipped rows look and read ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/macos-l10n.mdc`, `.cursor/rules/design-system-layers.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/versioning.mdc`
**Context:** working rule "(Batch 11) A Conclusion list row shows what the reconciler chose, and nothing about the rest" in [`../deployment-plan.md`](../deployment-plan.md#batch-11--conclusion-lists-show-what-was-chosen); the map's [S20-30 scope entry](../deployment-plan.md#s20-30--conclusion-list-rows-drop-their-n-badges); bar 23
**Planned:** 2026-12-12 against `main` @ `75d7dda`
**Review:** [`S20-30-list-rows-drop-badges.review.md`](S20-30-list-rows-drop-badges.review.md)

### Implementer — read this first

1. **This file is the whole task.** Read it top to bottom before you change code. Then read every file under **Current state** and load every skill under **Skills to load**.
2. **Check the base.** Compare `main` with the **Planned** commit. If a file under **Current state** has changed so a row is no longer true, stop and report which rows.
3. **Decisions are made.** Do not reopen a **Decision** or a **Scope** line, and do not swap in a design you like better. If one cannot work, stop: say which ID it is, what you found (path, line, output), and what you would need. Do not improvise around it.
4. **Do only In.** Out stays out, even when it is one line away. Do not refactor, rename, or tidy code the plan does not name.
5. **Work the Steps in order.** Run each step's check before you start the next. A failing check is fixed in that step.
6. **Hit a Stop condition → stop.** Report it. Do not work around it.
7. **Done is the Definition of done.** Report each box with its evidence: the command and its result, the test name, or the manual check you ran.
8. **Docs-only lines in the DoD are part of the PR.** Do not skip them.

---

## 1. Objective

A Conclusion list row and a Person page's Timeline event row show what reconciliation chose: one title, one place. The "+1" / "+2" badge after a Place's or an Organization's title (other kept names) and after a Person's birth or death place or an Event's place (competing places) goes, with its VoiceOver words ("and 1 other name", "1 more place"). The counts, parameters and strings only the badge used go with it.

**Why now.** Batch 11 (`ideas/conclusion-list-name-badge.md`, user 2026-12-06, pulled in 2026-12-11): neither number says what it counts or leads to an action. The Timeline row shares the Events row's line and was added to the batch while planning (user, 2026-12-11).

**What stays.** The detail pages' mixed mark on a competing place (`DerivedPlace.extra`), their lists of other names, and `PVBadge.moreCount` on the Source page's Artifact row.

## 2. User stories

**US-1.** As a researcher reading a Conclusion list, I see one title and one place per row, with no unexplained number.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Places list; "Montréal" keeps "Montreal" too, in Québec, Canada | The row's title reads "Montréal" with no badge; VoiceOver reads "Montréal, in Québec, Canada, PLC-…" and the updated time |
| AC-1.2 | Organizations list; "Smith" keeps "Smith family", type Household | Title "Smith", no badge; VoiceOver "Smith, Household, ORG-…" |
| AC-1.3 | People list; James Robins born in York, Leeds also competing | The *b.* line reads "1817 · York" with no badge; VoiceOver has no "more place" |
| AC-1.4 | Events list; a marriage at Bremen, Hamburg and Lübeck also competing | The line reads "4 Jun 1844 · Bremen" with no badge; VoiceOver ends the place part at "Bremen" |

**US-2.** As a researcher on a Person's page, the Timeline's event rows show one place.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Johann Weber's Timeline; the marriage at Bremen with Hamburg and Lübeck competing | The row's line reads "4 Jun 1844 · Bremen", no badge; VoiceOver "Marriage of …, 4 Jun 1844, Bremen, as Subject, age 27" |
| AC-2.2 | James Robins' page, birth places York and Kingston | The Birthplace row still reads "York" with the mixed mark |

## 3. Scope

| In | Covered by |
| --- | --- |
| CL-1, CL-2: no title badge on Places and Organizations rows, nor in their labels | STEP-1, STEP-2, AC-1.1, AC-1.2 |
| CL-3, CL-4: no place badge on People and Events rows, nor in their labels | STEP-3, AC-1.3, AC-1.4 |
| TL-1, TL-2: no place badge on a Timeline event row, nor in its label | STEP-3, AC-2.1 |
| CL-5, CL-W1, TL-W1: nothing takes the badge's place; Wide as today | Manual check |
| The kit's `extraCount` parameters and their README lines go | STEP-4 |
| The look tests on `PVTitleText` and `PVDatePlaceLine` go (plan-pr: a PR that touches code with look tests removes them) | STEP-5 |

| Out | Home |
| --- | --- |
| The detail pages' mixed mark, other-names lists, `DerivedPlace.extra` | not planned (stays, Batch 11's rule) |
| `PVBadge.moreCount` and `SourcePageArtifactRow`'s graph-line badge | not planned (stays) |
| A mark, hint or tooltip in the badge's place | not planned (S20-D2 § 2.2) |
| `L10n.Properties.boundOverflow` folded onto `PVBadge.moreCount` | [`ideas/kit-layering.md`](../../../ideas/kit-layering.md) |
| Look tests on code this PR does not touch (`TextEmphasisRenderingTests` `inTheBodyFont`, `inTheDisplayFontAtRegularWeight`, `anEmphasizedRunInASectionHeaderTitleDrawsHeavier`, `anEmphasizedRunInACompactCardTitleDrawsItalic` (a bare `Text` through the untouched `PVTitleText.italicizingEmphasis`), `newsreaderMediumItalicResolvesToTheBundledFace`) | not planned |
| The per-kind row-label keys folded onto `L10n.DesignSystem.spokenJoin` | not planned (`add-localized-string`: one translatable format per sentence) |
| The engine's `PersonSummary.name_value_count`, `EventSummary.event_name_count` and `event_type_count`, whose proto comments say "the list's +N" and which no Swift view reads | [`ideas/summary-wire-counts.md`](../../../ideas/summary-wire-counts.md) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| List page | `macos/App/Features/Conclusions/ConclusionListPage.swift` `ConclusionListKind.extraCount`, its default, `ConclusionListBody` `primary:` | Passes `extraCount: Kind.extraCount($0)` to `PVTitleText` |
| Places | `macos/App/Features/Conclusions/PlacesListView.swift` `PlacesList.extraCount`, `accessibilityLabel` | Count from `extraNameCount`; label passes `extra:` |
| Organizations | `macos/App/Features/Conclusions/OrganizationsListView.swift` `OrganizationsList.extraCount`, `accessibilityLabel` | Count from `KeptNames.extraCount`; label passes `extra:` |
| People | `macos/App/Features/Conclusions/PersonsListView.swift` `PersonsList.accessibilityLabel`, `PersonLifeLine` | Label appends `L10n.Conclusions.morePlaces`; line draws `PVDatePlaceLine(line, …, showsExtraPlaces: true)` |
| Events, Timeline | `macos/App/Features/Conclusions/EventsListView.swift` `EventsList.placeTail`, `spokenLine`, `EventSecondaryLine` | `placeTail` adds `morePlaces`; `EventSecondaryLine` passes `extraCount: content.extraPlaces`. `PersonTimelineSection.swift` (row line) and `PersonTimelineContent.swift` (`Row.line`, `spokenLabel` via `EventsList.spokenLine`) reuse both, so the Timeline row shows and speaks the count too |
| Counts | `macos/App/Platform/EventSecondaryDisplay.swift` `Content.extraPlaces`; `macos/App/Platform/PersonLifeDisplay.swift` `LifeLine.extraPlaces`, `lifeLines`, `lifeLine(_:date:place:extraPlaces:…)`, `eventLine`, `PVDatePlaceLine.init(_:dateTone:showsExtraPlaces:)`; `macos/App/Platform/KeptNames.swift` `extraCount` (beside `first`, whose one caller is `ConclusionSummaryDisplay.titleSource(_:entity:names:)`); `macos/App/Platform/PlaceTitleDisplay.swift` `CatalogPlaceSummary.extraNameCount` | Read only by the badge and the labels above |
| Kit | `macos/App/DesignSystem/Components/TitleText/PVTitleText.swift` `extraCount`; `macos/App/DesignSystem/Components/DatePlaceLine/PVDatePlaceLine.swift` `extraCount`; `macos/App/DesignSystem/Components/List/PVList.swift` preview "Selected row ink"; `macos/App/DesignSystem/Components/Badge/PVBadge.swift` `moreCount` doc; `macos/App/DesignSystem/README.md` rows Badge, DatePlaceLine, TitleText | Each names the "+N" after a title or a line |
| Strings | `macos/App/Platform/L10n.swift` `L10n.Workspace.placeRowAccessibility(title:extra:chain:ref:)`, `organizationRowAccessibility(title:extra:type:ref:)`, `L10n.Conclusions.morePlaces`; `macos/App/Resources/Localizable.xcstrings` | Keys `workspace.places.rowAccessibilityExtra`, `…ExtraInChain`, `workspace.organizations.rowAccessibilityExtra`, `…ExtraTyped`, `conclusions.a11y.morePlaces` |
| Mixed mark | `PersonDetailContent.swift` and `EventDetailContent.swift` read `DerivedPlace.extra` | Unchanged |
| Tests | `PersonsListTests.swift` (`ConclusionListKindTests` `onlyPlacesBadgeNames`, `eventsRowSecondLine`, `rowLabelsSpeakThePlacesTheBadgeCounts`); `OrganizationsListTests.swift` `rowShowsTypeAndExtra`, `rowAccessibilityNamesExtraAndType`; `PlacesListTests.swift` `rowAccessibilityNamesTheExtraAndTheChain`; `PlaceTitleDisplayTests.swift` (four `extraNameCount` lines); `PersonDetailTests.swift` (three `lifeLines(…).map(\.extraPlaces)` lines, near line 504–543); `PersonLifeDisplayTests.swift` `eventLineKeepsTheExtraPlaces`; `PersonTimelineContentTests.swift` line 54 | Assert the counts or the "more" words |
| Look tests | `PVListTests.swift` `datePlaceLineTakesTheOnSelectionInk`; `TextEmphasisRenderingTests.swift` `aLabelInTheDisplayFaceDrawsItalic`, `anEmphasizedRunInAHeadingNameDrawsItalic`, helper `titleBitmap` | Render a `PVTitleText` or `PVDatePlaceLine` view, whose `body` this PR changes, and compare pixels |
| Stale comments | `PVTitleText.swift` type doc ("Draws a `+N` badge…"); `macos/App/Platform/DerivedPlace.swift` `extra` doc ("the list's +N"); `EventsListView.swift` `placeTail` doc; `EventSecondaryDisplay.swift` header; the `designSystem.badge.moreCount` comment in `L10n.swift` and `Localizable.xcstrings` ("after a list row title or line") | Name the list's badge |

**Precedent.** None of this shape: a parameter removed from a kit component with its callers. Follow `add-ui-component` for the kit and `add-localized-string` for removed keys.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | The Timeline event row loses its badge and spoken count with the Events row (user, 2026-12-11). | Same number, same line code; the Event page marks the place mixed | Keeping it — leaves the parameter alive for one caller |
| D-2 | `extraCount` is removed from `PVTitleText` and `PVDatePlaceLine` outright, with every count that fed it (Deletes). | No caller is left; `add-ui-component`: no dead kit parameters | Leaving a defaulted parameter — dead code |
| D-3 | `placeRowAccessibility` becomes `(title:chain:ref:)` and `organizationRowAccessibility` becomes `(title:type:ref:)`; the remaining keys and their text are unchanged. | Two branches each are all that is left | A new key set — the copy does not change |
| D-4 | `KeptNames.first` moves into `ConclusionSummaryDisplay` as a private helper beside its one caller, and `KeptNames.swift` is deleted. | Its other member goes; the type's doc already owns the title rule | Keeping a one-function type |
| D-5 | The look tests in §4 are deleted, not rewritten; `anEmphasizedRunInARowTitleKeepsTheCallersFontSize` stays (text that must fit the compact card's 38pt tile). | `add-swift-test` "No committed look tests" | Rewriting them — the user checks the look by hand |
| D-6 | Two briefs gate this PR, one per view: S20-D2 the lists, S20-D5 the Timeline (user, 2026-12-11). | The map's rule: a brief covers one view | One brief for both — breaks the rule |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| None — the PR only removes | — | — | — |

**Builds on.** `add-ui-component` (kit parameters), `add-localized-string` (removing keys).
**Deletes.** `ConclusionListKind.extraCount` and its default; `PlacesList.extraCount`; `OrganizationsList.extraCount`; `KeptNames.extraCount` and the file `macos/App/Platform/KeptNames.swift` (D-4); `EventsList.placeTail` (its callers pass `line.place`; `spokenJoin` drops an empty part); `CatalogPlaceSummary.extraNameCount`; `PVTitleText.extraCount`; `PVDatePlaceLine.extraCount`; the `showsExtraPlaces` argument of `PVDatePlaceLine.init(_:dateTone:showsExtraPlaces:)`; `PersonLifeDisplay.LifeLine.extraPlaces` and the `extraPlaces` arguments of `lifeLine`; `EventSecondaryDisplay.Content.extraPlaces`; the `extra` branches of `placeRowAccessibility` and `organizationRowAccessibility`; `L10n.Conclusions.morePlaces`; the five keys in §4 from `Localizable.xcstrings`; the `extraCount:` uses in the `PVList` preview; the "+N" wording in the Stale comments row of §4, in `PVBadge.moreCount`'s doc and in the kit README's Badge, TitleText and DatePlaceLine rows; the tests and look tests named in §4.
**Next adds.** None named.

### Reach

None — no new path into existing code, no new state reachable.

### Scale

None — no write, list or loop changes; each row draws less.

### Edges

None — no rule, comparison or algorithm changes. `DerivedPlace.name` and `DerivedPlace.extra` are untouched.

### Schema

None — no catalog change.

### Go core

None — Swift only.

### FFI

None —

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Row title | `PVTitleText` | `DesignSystem/Components/TitleText/PVTitleText.swift` | `.row` / `.rowLink`: the text alone, its line limit and tail cut as today; no `HStack` badge slot |
| Date · place line | `PVDatePlaceLine` | `DesignSystem/Components/DatePlaceLine/PVDatePlaceLine.swift` | Ends at the place (or the trailing part) |
| "+N" badge | `PVBadge.moreCount` | `DesignSystem/Components/Badge/PVBadge.swift` | Stays for `SourcePageArtifactRow`; doc names that use only |

Frames in words (S20-D2 `cl-1a` – `cl-4`, S20-D5 `tl-1a`, `tl-1b`): each row exactly as today with the badge gone and nothing in its place; row heights, columns, selected ink and Wide arrangement unchanged. Where the agreed board differs, the board wins and its **Board** line says how.

Accessibility: row labels as AC-1.1 – AC-2.1.

### Strings

Removed keys: `workspace.places.rowAccessibilityExtra`, `workspace.places.rowAccessibilityExtraInChain`, `workspace.organizations.rowAccessibilityExtra`, `workspace.organizations.rowAccessibilityExtraTyped`, `conclusions.a11y.morePlaces`. No new key. `designSystem.badge.moreCount` stays.

## 7. Steps

**STEP-1 — Places and Organizations titles.**
Files: `ConclusionListPage.swift`, `PlacesListView.swift`, `OrganizationsListView.swift`, `KeptNames.swift` (deleted), `ConclusionSummaryDisplay.swift`, `PlaceTitleDisplay.swift`, `L10n.swift`, `Localizable.xcstrings`, the tests below. Skill: `add-localized-string`.
Do: drop `extraCount` from `ConclusionListKind`, its default and the `primary:` call; drop both kinds' `extraCount`; D-3 on the two label functions and their four keys; D-4; delete `extraNameCount`. Update T-1, T-2, T-5, and delete `ConclusionListKindTests.onlyPlacesBadgeNames` (`PersonsListTests.swift` line 150), which calls the removed `extraCount`.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/PlacesListTests -only-testing:ProvenenciaTests/OrganizationsListTests -only-testing:ProvenenciaTests/PlaceTitleDisplayTests -only-testing:ProvenenciaTests/ConclusionListKindTests` passes (it builds the app and the test target).

**STEP-2 — The title badge leaves the kit.**
Files: `PVTitleText.swift`, `PVList.swift` (preview). Skill: `add-ui-component`.
Do: remove `extraCount` (D-2); `.row` / `.rowLink` draw `rowText` with `.fontWeight`, `.lineLimit`, `.truncationMode` in today's order and no `HStack`; the type doc drops its badge sentence.
Check: `rg -n "extraCount" macos/App/DesignSystem/Components/TitleText` prints nothing; `scripts/test.sh swift -only-testing:ProvenenciaTests/PersonTitleDisplayTests` passes.

**STEP-3 — Place counts on People, Events and the Timeline.**
Files: `PersonsListView.swift`, `EventsListView.swift`, `EventSecondaryDisplay.swift`, `PersonLifeDisplay.swift`, `DerivedPlace.swift`, `PVDatePlaceLine.swift`, `PVList.swift` (preview), `L10n.swift`, `Localizable.xcstrings`, the tests below. Skill: `add-ui-component`, `add-localized-string`.
Do: per Deletes; `lifeLines` still reads `DerivedPlace.name`; `accessibilityLabel` is `L10n.DesignSystem.spokenJoin([head, line.place]) ?? head` (the array form drops an empty place) and `spokenLine` joins `[title, line.date, line.place]`; `PersonsList.accessibilityLabel` ends after the life lines. Reword each doc comment that names the list's +N (`PersonLifeLine`, `EventSecondaryLine`, `EventsList.spokenLine`, `EventSecondaryDisplay`, `LifeLine`, `PVDatePlaceLine`); `DerivedPlace.extra` reads "Places beyond the one `name` shows; a place with any is mixed." Update T-3 (including `PersonsListTests.swift` lines 174, 177, 180), T-4, T-6, T-7, T-8.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/PersonsListTests -only-testing:ProvenenciaTests/ConclusionListKindTests -only-testing:ProvenenciaTests/PersonTimelineContentTests -only-testing:ProvenenciaTests/PersonDetailTests -only-testing:ProvenenciaTests/PersonLifeDisplayTests` passes.

**STEP-4 — Kit docs.**
Files: `PVBadge.swift` (`moreCount` doc), `L10n.swift` and `Localizable.xcstrings` (the `designSystem.badge.moreCount` comment), `macos/App/DesignSystem/README.md` (Badge, DatePlaceLine, TitleText rows).
Do: `moreCount`'s doc reads "The \"+N\" after the Source page's Artifact row's graph line: graphs beyond those shown. Hidden from VoiceOver: the graph line's label names every graph."; the key's comment reads "Badge after an Artifact row's graph line: how many more graphs it is in"; the README's Badge row says the same and the other two rows drop "+N".
Check: `rg -n "extraCount|showsExtraPlaces|extraPlaces|extraNameCount|morePlaces|KeptNames|placeTail" macos docs .agents .cursor` prints hits only under `docs/deployment-plan/`; `rg -n '\+N' macos/App --glob '*.swift'` prints only `PVBadge.swift`, `SourcePageArtifactRow.swift` and `Generated/`.

**STEP-5 — Look tests.**
Files: `PVListTests.swift`, `TextEmphasisRenderingTests.swift`. Skill: `add-swift-test`.
Do: delete the tests and helper in §4 Look tests (D-5).
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/PVListTests -only-testing:ProvenenciaTests/TextEmphasisRenderingTests` passes.

**STEP-6 — Gate and docs.**
Files: `VERSION`, `core/version.go`, `macos/Provenencia.xcodeproj/project.pbxproj` (every `MARKETING_VERSION`); `completed.md`, `deployment-plan.md` (map row), this plan, `spike-20/design/` (both briefs → `archive/`, `design/README.md`).
Do: bump 0.83.1 → 0.83.2 in its own last commit (or the version `main` has then, plus one patch); per the Definition of done.
Check: `scripts/lint.sh` prints `lint: PASS`.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `PlacesListTests.swift` `rowAccessibilityNamesTheChain` (renamed from `…TheExtraAndTheChain`) | `placeRowAccessibility(title: "Montréal", chain: "", ref: "PLC-2MT40")` → "Montréal, PLC-2MT40"; with chain "Québec, Canada" → "Montréal, in Québec, Canada, PLC-2MT40"; `PlacesList.accessibilityLabel` of names ["Montréal", "Montreal"] with that chain → the same | AC-1.1, D-3 |
| T-2 | Swift | `OrganizationsListTests.swift` `rowShowsType` (renamed from `rowShowsTypeAndExtra`, `extraCount` lines dropped), `rowAccessibilityNamesType` (renamed) | `(title: "Smith", type: "Household", ref: "ORG-1")` → "Smith, Household, ORG-1"; type "" → "Smith, ORG-1"; `OrganizationsList.accessibilityLabel` of ["Smith", "Smith family"] → "Smith, Household, ORG-1" | AC-1.2, D-3 |
| T-3 | Swift | `PersonsListTests.swift` `ConclusionListKindTests`: `eventsRowSecondLine` compares `Content(date:place:)`; `rowLabelsSpeakOnlyTheShownPlace` (renamed from `rowLabelsSpeakThePlacesTheBadgeCounts`) | Person born York with Kingston competing → label does not contain the literal "more place" and the existing order check holds; Event at York with Kingston → `accessibilityLabel(event)` and `spokenLine(event, orders: NameFormatOrders(), locale: Locale(identifier: "en_US"))` end with "York"; an Event with no place → `accessibilityLabel` == the head alone, no trailing ", "; the two `morePlaces` literal checks go | AC-1.3, AC-1.4 |
| T-4 | Swift | `PersonTimelineContentTests.swift` line 54 | Row 13's `line` == `Content(date: "", place: "")` | D-2 |
| T-5 | Swift | `PlaceTitleDisplayTests.swift` | The four `extraNameCount` lines go; titles unchanged | D-2 |
| T-6 | Swift | `PersonDetailTests.swift` | The three `map(\.extraPlaces)` lines go; `twoPlaces` still → `rows[2].shown.badge == .mixed`; the comment reads "not mixed" without "+N" | AC-2.2 |
| T-7 | Swift | `PersonLifeDisplayTests.swift` `eventLineKeepsTheExtraPlaces` | Deleted | D-2 |
| T-8 | Swift | `PersonTimelineContentTests.swift` `aCompetingPlaceIsNotCounted` *(new)* | `Data.johann` with event "4"'s places = [Bremen, a second `CatalogChainedPlace` "Hamburg" (id `pl-hamburg`)] → row "4"'s `line.place` == "Bremen" and its `spokenLabel` does not contain "more place" and contains "Bremen, as Subject" | AC-2.1 |

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `PersonTimelineContentTests` and `PersonsListTests`, which build `EventSecondaryDisplay.Content` by hand.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (go-perf runs when the branch changes `api/`, `core/` (`core/version.go` aside), `go.mod`, `go.sum`, or the scripts the perf run goes through (`scripts/perf.sh`, `scripts/perf-report.py`, `scripts/test.sh`, `scripts/lib/checks.sh`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep (renamed tests: T-1, T-2, T-3; deleted: `KeptNames`, `placeTail`, `morePlaces`): each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together) — or none
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to spike-N/design/archive/ and spike-N/design/README.md updated (if gated): S20-D2 and S20-D5
- [ ] Domain doc updated if a rule in docs/*.md changed: none (macos/App/DesignSystem/README.md is STEP-4)
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. Places list: a Place with two kept names ("Montréal", "Montreal") reads one title, no badge. Turn on VoiceOver: the row reads no "other name". Same on the Organizations list with "Smith" / "Smith family".
2. People list: a Person with competing birth places reads "*b.* 1817 · York", no badge; VoiceOver reads no "more place". Events list: an event with competing places, the same.
3. Open that Person: the Birthplace row still shows the mixed mark. Open the Timeline: the event with competing places reads its date · place with no badge; VoiceOver reads no "more places".
4. Each list and the Timeline at Regular and at Wide (pane 1600pt and up), selected and not: row heights, columns and ink as the boards draw them; a long title or place still ends in an ellipsis.
5. A Source page whose Artifact sits in more graphs than its line shows still shows its "+N" on the graph line.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A caller of `EventSecondaryDisplay.Content` or `lifeLine(extraPlaces:)` outside §4 | The compiler lists it; it passes nothing in place of the count |
| `PVTitleText`'s `.row` layout shifts without its `HStack` | Manual check 4 |

**Stop and report if:**

- `rg -n "extraCount|extraPlaces|morePlaces|extraNameCount" macos/App` at the base finds a reader §4 does not name.
- An agreed board draws anything in the badge's place, or changes a row beyond removing it.
- `DerivedPlace.extra` would have to change for a test to pass.

## 12. Open questions

None.

## 13. PR

**Title:** S20-30 — Conclusion list rows drop their +N badges
**Body:** objective in one sentence; what shipped against US-1 and US-2; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-20/prs/S20-30-list-rows-drop-badges.md`.
