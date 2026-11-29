# S15-40 — Source page rows mark a missing citation field

**Status:** Blocked — on board S15-D21
**Spike / slice:** Spike 15 · Slice 9 — Needed fields, unknown and supplied values
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S15-D21](../design/S15-D21-rows-mark-missing-field.md), board not drawn yet
**Board:** not drawn yet. When agreed: [Claude Design — Source Detail](https://claude.ai/artifact/443NPNYmGErAmxgV1fBsFK), frames `D21-1a` – `D21-7`; the planner records the frames and the board's decisions here and in § 6 macOS before the status moves to Planned
**Depends on:** S15-39 (landed [#1035](https://github.com/Jake-Robins-Studios/provenencia/pull/1035)), S15-35 (landed [#824](https://github.com/Jake-Robins-Studios/provenencia/pull/824)), S15-11 (landed [#834](https://github.com/Jake-Robins-Studios/provenencia/pull/834)), S15-D21
**Blocks:** —
**Branch:** `s15-40-rows-mark-missing-field`
**Version bump:** minor, 0.55.0 (today's `VERSION`) → **0.56.0** (or the next minor after `main`'s `VERSION` when you rebase): a new mark on the Source page's rows ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/macos-l10n.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/design-system-layers.mdc`, `.cursor/rules/versioning.mdc`
**Context:** working rules "Boards flag needed fields; the engine decides the rows" (its 2026-11-29 answer on Source page rows), "A format's fields are needed or used" ([`../deployment-plan.md`](../deployment-plan.md#working-rules)); S15-39's plan [`S15-39-boards-flag-needed-fields.md`](S15-39-boards-flag-needed-fields.md) (D-3, its **Landed** note on `MetadataBoardMarkKind`, **Next adds**); S15-35's plan [`S15-35-artifact-list-rows.md`](S15-35-artifact-list-rows.md) (the row and its copy-details column)
**Planned:** 2026-11-29 against `main` @ `0325db6`
**Review:** [`S15-40-rows-mark-missing-field.review.md`](S15-40-rows-mark-missing-field.review.md) — Fits with changes — Not ready until the board is agreed; one round; every other finding Fixed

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

Every metadata board flags an empty field its citation needs (S15-39), but a board is seen only when its sheet is open. After this PR, an Artifact row on the Source page whose own board flags at least one field carries one mark in its copy-details column, "Missing for citation: Jurisdiction", and the mark opens the Artifact sheet at Copy details. An Evidence graph row does the same and opens the graph form at its metadata. The mark follows the boards exactly: a census Source with no Jurisdiction marks every Artifact and graph row under it, and saving Jurisdiction on the Source clears them all (user, 2026-11-29).

**Why now.** S15-39 put the requirement on every Swift board entry and the one mark rule in Platform (`CatalogCitationRequirement.mark(hasValue:)`), and the Source page's workspace read already carries every Artifact's and graph's board, so the list needs only a filter and a control.

**What stays.** Each row's thumbnail, text, actions and menu; the copy-details column's width, its first four saved values and "+n more"; the boards, the sheets, the Source's own Metadata section; every read, write and cache key. No Go, proto or schema change.

## 2. User stories

**US-1.** As a researcher, I see on the Source page which Artifacts and graphs would print a citation with a hole, so I fill them before I cite.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Census Source "1880 census, Calder County" with no Jurisdiction, Artifacts Page 12 image 1 (five values), image 2 (one value), Page 13 (none), graph "Household of Ada Robins"; open the Source page | Every Artifact row and the graph row shows "Missing for citation: Jurisdiction" at the top of its copy-details column; image 1 also shows four values and "+1 more"; Page 13 shows the mark alone (MM-1, MM-5, MM-6) |
| AC-1.2 | AC-1.1; save "Calder County" in the Source's Jurisdiction | No row shows a mark; trash the value (confirm) → every row's mark is back (MM-4) |
| AC-1.3 | Court report Source "Kansas Reports, vol. 12" with Published in "Kansas Reports"; Artifact "Smith v. Calder" holds Pages "112–118", "Doe v. Ashby" holds nothing | Smith v. Calder: no mark. Doe v. Ashby: "Missing for citation: Page" (MM-1, MM-4) |
| AC-1.4 | AC-1.3; click Doe v. Ashby's mark | The Artifact sheet opens scrolled to Copy details; type "112" in Page, row ✓, Save → the row has no mark (MM-3, MM-4) |
| AC-1.5 | AC-1.1; click the graph row's mark | The graph form opens at its metadata (MM-5) |
| AC-1.6 | Voters list Source holding nothing, Artifact "Ward 3" | "Missing for citation: Jurisdiction, Election, and Repository" on one line; narrow the window until the column cuts it: it ends in "…" and hover shows the whole text (MM-2, MM-W1) |
| AC-1.7 | A Source of type Photograph (needs nothing) with Artifacts | No mark on any row |

**US-2.** As a keyboard or VoiceOver user, the mark says what is missing and where it goes.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | AC-1.1; Tab through image 1's row | Focus reaches the mark before "+1 more"; Space opens the sheet at Copy details (MM-3, MM-7) |
| AC-2.2 | VoiceOver on AC-1.1's Page 13 mark | Reads "Missing for citation in ART-…: Jurisdiction", button, hint "Opens its copy details"; the icon is not read on its own (MM-7) |

## 3. Scope

| In | Covered by |
| --- | --- |
| The rule: a row's flagged fields are its board entries with `citationMark == .needed`, in board order (D-1) | STEP-1, T-1 |
| MM-1, MM-2, MM-6: the mark at the top of the copy-details column | STEP-3, AC-1.1, AC-1.6 |
| MM-3, MM-5: the mark opens the row's sheet where "+n more" does, on Artifact and graph rows | STEP-3, AC-1.4, AC-1.5 |
| MM-4: the mark follows the cached boards | D-5, AC-1.2, AC-1.4 |
| MM-7: spoken label and hint | STEP-2, STEP-3, T-2, AC-2.1, AC-2.2 |
| MM-W1: nothing moves at Wide | Manual check 6 |
| Copy | STEP-2, T-2 |

| Out | Home |
| --- | --- |
| Unknown and Supplied; an unknown value clearing the mark on screen | S15-41 (a marked value is a value, so it clears the mark with no change here) |
| The Source date's flag in the header | S15-42 |
| The list-below hint and Move to Source | S15-66 |
| A mark on the Sources list, the Person page's Sources section or the composer | not planned (brief § 2.2) |
| Focusing the flagged field when the sheet opens; a "marked only" filter; a count in the section header | not planned (brief § 2.2) |
| A UI test of the mark; a different mark for Possibly required | not planned (one mark per row, MM-1) |
| Skipping a field the Source's own board also flags | not planned (D-1) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Mark rule | `macos/App/Platform/GenealogyStore.swift` `CatalogCitationRequirement.mark(hasValue:)`, `CatalogMetadataEntry.citationMark` | The one rule (S15-39 D-3): `.needed` for a needed field with no value that nothing else answers, `.used` otherwise, nil for a value or no requirement. Nothing outside a board reads it |
| Board kinds | `macos/App/Features/MetadataBoard/MetadataBoardMarkKind.swift` `CatalogMetadataEntry.boardMarkKind` | `.needed` splits into `.required` and `.possiblyRequired` (alternatives); both are the board's flag. Display only |
| Column | `macos/App/Features/Sources/MetadataDetailsColumn.swift` `MetadataDetailsColumn`, `shown(_:)`, `onMore` | One view for an Artifact row and a graph row: the first four rows with a value and "+n more", which calls `onMore`. Draws nothing inside its fixed-width frame when no row has a value. Reads no requirement |
| Artifact row | `macos/App/Features/Sources/SourcePageArtifactRow.swift` `SourcePageArtifactRow` | Passes `model.metadataRows(for: owner)` and `onMore: { model.artifacts.openSheet(artifactID:at: .copyDetails) }` |
| Graph row | `macos/App/Features/Sources/SourcePageGraphsView.swift` `SourcePageGraphRow` | Passes the graph's rows and `onMore: { model.graphs.openEdit(id:at: .metadata) }` |
| Rows | `macos/App/Platform/GenealogyStore.swift` `CatalogSourceWorkspace.metadataRows(for:)` (optional; the rows call `SourcePageModel.metadataRows(for:)`, which unwraps it to `[]`); `api/ffi/handlers/sources.go` `GetSourceWorkspace` | Each Artifact's and graph's whole board (suggested empty entries included), every entry mapped with its `requirement` by `GoStore.mapMetadataEntry` |
| Refresh | `core/database/effects/registry.go` `source_metadata` → `ReadInheritedValues`; `docs/catalog-caches.md` (the Source page's workspace revalidates on `inherited_values`); `SourcePageContext.applySavedMetadata` (`.wroteMetadataBoard`) | A Source value write re-reads the workspace, so every Artifact's and graph's annotation follows; a sheet's Save replaces its owner's rows with the reply's |
| Openers | `macos/App/Features/Sources/SourceArtifactsSection.swift` `openSheet(artifactID:at:)`; `SourceGraphsSection.swift` `openEdit(id:at:)` | Open the sheet at `.copyDetails` / `.metadata`; do nothing while a sheet is open |
| Copy | `macos/App/Platform/L10n.swift` `L10n.Sources.metadataDetailsMore`, `metadataDetailsMoreLabel`; `L10n.list(_:locale:)` | No missing-field copy. `L10n.list` joins names as the locale lists them |
| Tests | `macos/ProvenenciaTests/SourcePageModelTests.swift` `copyDetailsShowFourThenMore`; `macos/ProvenenciaTests/L10nResolutionTests.swift` `boardRequirementCopy`; `macos/ProvenenciaTests/CatalogFixtures.swift` `catalogMetadataEntry(…, requirement:)` | `shown` is tested as a pure function; the fixture already takes a requirement |

**Precedent.** S15-35 ([#824](https://github.com/Jake-Robins-Studios/provenencia/pull/824)) added `MetadataDetailsColumn.shown(_:)` as a static pure function tested in `copyDetailsShowFourThenMore`, and "+n more" as a kit `PVButton` that opens the sheet at Copy details. Copy its pure-function test shape for `flaggedForCitation`, and "+n more" for the mark. The truncated one-line text with its whole text in `.help` is `SourcePageArtifactRow.graphLineView`'s.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | A row's flagged fields are its entries whose `citationMark == .needed`, in the rows' order. Swift reads nothing else: not `boardMarkKind`, alternatives, `inherited` or the Source's rows. A field the Source's board also flags marks every row below it (user, 2026-11-29) | The engine decides the need (rule "Boards flag needed fields; the engine decides the rows"); S15-39 D-3 named this filter for S15-40 | Skipping a field the Source also flags (a cross-board rule in Swift) |
| D-2 | The filter is `[CatalogMetadataEntry].flaggedForCitation` in Platform beside `citationMark`; the mark is drawn by `MetadataDetailsColumn`, so the Artifact row and the graph row get it with no change of their own | The "which fields does the board flag" fact sits beside the one mark rule; the column is already one view for both rows | `MetadataDetailsColumn.missing(_:)` on the view ("missing" already names the composer's unanswered chains, `CatalogCitationPreview.missing`); a predicate and a control in each row |
| D-3 | The mark calls the column's existing opener. `onMore` is renamed `onOpenDetails` (two controls now call it); both callers pass the closure they pass today | One way into the sheet for both controls; the openers already guard an open sheet | A second closure parameter |
| D-4 | The mark is the kit `PVButton` with the parameters in § 6 macOS, one line, its whole visible text as `.help`, as the graph line does. Modifiers on the `PVButton`, in this order: `.lineLimit(1)`, `.truncationMode(.tail)` (both reach its title through the environment), `.help(…)`, `.accessibilityLabel(…)`, `.accessibilityHint(…)`, `.accessibilityIdentifier(…)` | Brief inventory; the button's fixed height holds one line | A wrapping two-line control (the kit button has a fixed height); a Badge (not an action); `PVStatusDot` (the list has no legend) |
| D-5 | The mark reads the workspace's cached rows and nothing else: no new read, mutation or invalidation | A Source value write already revalidates the workspace through `inherited_values`, and a sheet Save patches its owner's rows (§ 4 Refresh) | A Swift-side refresh after a Source write |
| D-6 | Names are `field.label`, joined once in `body` as `names = L10n.list(flagged.map(\.field.label), locale: L10n.formattingLocale)` (`add-localized-string`: names a sentence lists go through `L10n.list`); the title, `.help` and the spoken label all use that one string. English reads "Jurisdiction, Election, and Repository" | The one list join the skill and `scripts/check-patterns.py` teach, with the locale's list grammar | `L10n.DesignSystem.spokenJoin(_:)` (joins unlike spoken parts, not a list of names); a hard-coded `", "` |
| D-7 | `body` calls `content(shown:more:flagged:)` when `shown` or `flagged` is not empty. `content` is one `VStack(alignment: .leading, spacing: PVSpacing.space2)` holding, in order, the mark (when `flagged` is not empty), the `Grid` (only when `shown` is not empty) and "+n more" (when `more > 0`); its `.accessibilityElement(children: .contain)` and `.accessibilityIdentifier(idPrefix)` stay on that `VStack`. The mark does not count against `shownCount` | Brief MM-6 | Replacing a value with the mark |

**Rules this plan bends.** None. The user's 2026-11-29 answer (D-1) is in the rule "Boards flag needed fields; the engine decides the rows" and the S15-40 scope entry.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `extension [CatalogMetadataEntry] { var flaggedForCitation: [CatalogMetadataEntry] }` *(new)*, in `GenealogyStore.swift` beside `CatalogMetadataEntry` | computed | `CatalogMetadataEntry.citationMark`; `MetadataDetailsColumn.shown(_:)` | Calls `citationMark`, adds no rule; on the entries so any later list reads the same filter |
| `MetadataDetailsColumn.onOpenDetails` *(renamed from `onMore`)* | property | `onMore` | Renamed; same closure |
| `L10n.Sources.metadataMissingForCitation(names:)`, `metadataMissingForCitationLabel(names:ref:)`, `metadataMissingForCitationHint` *(new)* | key | `L10n.Sources.metadataDetailsMore`, `metadataDetailsMoreLabel` | New copy beside the column's |

Searched: "missing", "needed", "flagged", "citationMark" across `macos/App/Features/Sources/` and `Platform/` (no list-side reader; "missing" is taken by `CatalogCitationPreview.missing` and `L10n.CitationFormats.missing`); list joins in `L10n.swift` (`L10n.list(_:locale:)` is the one for names; `spokenJoin`, `summaryJoin`, `lineJoin` join unlike parts).

**Builds on.** `CatalogMetadataEntry.citationMark` (S15-39's one rule); `MetadataDetailsColumn` as the one column for both rows; the openers `openSheet(artifactID:at:)` and `openEdit(id:at:)`; the workspace's `inherited_values` revalidation.
**Deletes.** None — nothing becomes dead; `onMore` is renamed, not removed.
**Next adds.** S15-41's unknown value is a value, so it clears the mark with no change here. If S15-D23 draws the Source date's header flag as this same "Missing for citation: …" button, S15-42 extracts the mark into one feature view shared by the column and the header, rather than copying its `PVButton` configuration and spoken label.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| The mark opens the Artifact sheet | `SourceArtifactsSection.openSheet(artifactID:at: .copyDetails)` | The path "+n more" takes today: a gone Artifact or an open sheet does nothing |
| The mark opens the graph form | `SourceGraphsSection.openEdit(id:at: .metadata)` | The same as "+n more"; a gone graph does nothing (`SourceGraphFormModelTests` covers `g-gone`) |
| A column with no values and a mark | `MetadataDetailsColumn.body` | Draws the mark alone in its frame (D-7) |
| A graph whose board predates the read | `CatalogSourceWorkspace.metadataRows(for:)` | Empty rows: no mark |

### Scale

At the map's Scale (60 Artifacts and 60 household graphs, boards of up to 30 entries): `flaggedForCitation` is one pass over a row's entries per render, about 3,600 entry checks for the page, and each marked row builds one list string. No read, write or cache key changes (D-5).

### Edges

- **Assumptions.** `citationMark` is nil for a value and for a field no format reads (S15-39 T-2), so a saved value never lists. A board holds one entry per field, so a name lists once.
- **Neighbors.** Required (needed, empty, not met) → listed. Possibly required (needed, empty, alternatives, not met) → listed. Covered (needed, met by the Source or a chain option) → not listed. Optional (used, empty) → not listed. Needed with a value → not listed. No requirement → not listed (T-1).
- **Removed inputs.** A Source value cleared → the workspace revalidates and the rows below list the field again (AC-1.2). An Artifact's own value cleared in its sheet → its Save's reply lists it again.
- **Real data.** Planning evidence, not a step: a temporary internal test at the planning base, not committed (in `core/database/sourcemetadata`, `seededWorld`, then per `sourcetypes.List` type `newSource` and `newLevelOwner(…, vocabkey.LevelArtifact)`, then `ListWorkspaces` over both, printing each entry with `Annotation.Need == "needed"`): 22 of the 29 seeded types flag 1 – 3 fields on the Artifact, and every one is a field the Source's own board also flags (Jurisdiction on census, the certificates, Case file, Record book and Statute; Author on Book; Published in on Newspaper item; Jurisdiction, Election and Repository on Voters list); Court report also flags Page, which Pages answers. 7 flag none (Border crossing, Family Bible, GEDCOM file, Map, Passenger list, Photograph, Private papers). So with the Source's needed fields filled, only Court report's Page can still mark a seeded Artifact.
- **Untrusted size.** None — the rows are the engine's board read, bounded by the board.

### Schema

None — no catalog change.

### Go core

None — the engine already annotates every board on the workspace read (S15-38, S15-55).

### FFI

None — no proto change.

### macOS

From the brief's inventory (S15-D21 § 6). The board is not drawn yet; this section is refreshed from it before the status moves to Planned.

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| The mark | `PVButton(L10n.Sources.metadataMissingForCitation(names:), variant: .ghost, size: .sm, icon: .circleAlert, flushLeading: true, iconTint: PVColor.danger)` | `MetadataDetailsColumn.swift` | Above the value grid, leading-aligned; `.lineLimit(1)`, `.truncationMode(.tail)`, `.help` its visible text; action `onOpenDetails` |
| Values, "+n more" | as today | `MetadataDetailsColumn.swift` | Unchanged; "+n more" calls `onOpenDetails` |
| Artifact row, graph row | as today | `SourcePageArtifactRow.swift`, `SourcePageGraphsView.swift` | Pass `onOpenDetails:` where they passed `onMore:` |

States: no flagged field → no mark (the column as today); flagged and no values → the mark alone; flagged and values → the mark, then the values. Accessibility: `.accessibilityLabel(metadataMissingForCitationLabel(names:ref:))`, `.accessibilityHint(metadataMissingForCitationHint)`; the icon is inside the button's label, so it is not its own element. The column's `.accessibilityElement(children: .contain)` and identifier stay on its content. Identifier `"\(idPrefix).missing"`.

### Strings

L10n keys *(new)*, in `L10n.Sources` beside `metadataDetailsMore`, each in `Localizable.xcstrings`:

| Key | English |
| --- | --- |
| `sources.page.metadataMissingForCitation` | "Missing for citation: %@" (argument: the names, joined) |
| `sources.page.metadataMissingForCitationLabel` | "Missing for citation in %2$@: %1$@" (arguments: the names, the ART- or GPH- ref) |
| `sources.page.metadataMissingForCitationHint` | "Opens its copy details" |

Changed: none.

## 7. Steps

**STEP-1 — The rule**
Files: `macos/App/Platform/GenealogyStore.swift`, `macos/ProvenenciaTests/MetadataRequirementMappingTests.swift`. Skill: `add-swift-test`.
Do: D-1, D-2: `flaggedForCitation`.
Check: T-1 passes.

**STEP-2 — Copy**
Files: `macos/App/Platform/L10n.swift`, `macos/App/Resources/Localizable.xcstrings`, `macos/ProvenenciaTests/L10nResolutionTests.swift`. Skill: `add-localized-string`.
Do: § 6 Strings; D-6.
Check: T-2 passes; `python3 scripts/check-localizable-xcstrings.py` passes.

**STEP-3 — Draw the mark**
Files: `macos/App/Features/Sources/MetadataDetailsColumn.swift`, `SourcePageArtifactRow.swift`, `SourcePageGraphsView.swift`, `macos/ProvenenciaTests/SourcePageModelTests.swift`. Skill: `add-ui-component`.
Do: § 6 macOS; D-3, D-4, D-6, D-7. The label's `ref` is the column's `ref`.
Check: T-3 passes; the app builds with no warning; manual check 1 – 6. The one-line truncation (stop condition 1) is checked by manual check 4 only.

**STEP-4 — Docs**
Files: `docs/deployment-plan/spike-15/completed.md`, `deployment-plan.md` (map row status), this plan (status), `design/S15-D21-rows-mark-missing-field.md` → `design/archive/`, `design/README.md`.
Do: per the Definition of done. `git mv` the brief to `design/archive/`, then repoint every link to `design/S15-D21-rows-mark-missing-field.md`: the map row and the Design track row in `deployment-plan.md`, this plan's **Brief:** line, and `design/README.md` (the row moves from Scheduled to Archived, with the Board line's text, as S15-D20's row). `completed.md`: one paragraph in the shape of S15-39's.
Check: `python3 scripts/check-plan-docs.py` on the changed docs passes; `rg -n 'design/S15-D21' docs/` finds only `design/archive/` links.

**STEP-5 — Version**
Files: `VERSION`, `core/version.go`, `MARKETING_VERSION` in `macos/Provenencia.xcodeproj/project.pbxproj`.
Do: the next minor.
Check: `scripts/check-pr.sh` prints `check-pr: PASS`.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Mark a Source page row whose citation is missing a field."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `MetadataRequirementMappingTests.swift` `flaggedForCitationFollowsTheMark` *(new)*, a pure table | Entries built with `catalogMetadataEntry(…, suggested: true, requirement:)`: needed, not met, empty → listed; needed with alternatives, not met, empty → listed; needed, `metElsewhere`, empty → not; used, empty → not; needed with a value → not; no requirement, empty → not; three flagged in rows order [jurisdiction, election, repository] → that order | D-1, D-2, AC-1.1, AC-1.3, AC-1.7 |
| T-2 | Swift | `L10nResolutionTests.swift` `missingForCitationCopy` *(new)* | `metadataMissingForCitation(names: "Jurisdiction")` → "Missing for citation: Jurisdiction"; with `L10n.list(["Jurisdiction", "Election", "Repository"], locale: Locale(identifier: "en"))` → "Missing for citation: " + that list; `metadataMissingForCitationLabel(names: "Jurisdiction", ref: "ART-7K2QD")` → "Missing for citation in ART-7K2QD: Jurisdiction"; the hint → "Opens its copy details" | D-6, AC-1.6, AC-2.2 |
| T-3 | Swift | `SourcePageModelTests.swift` `copyDetailsShowFourThenMore` (changed) | Five values plus two flagged empty suggestions → `shown` four, `more` 1: the mark takes no value's place | D-7, AC-1.1 |

No unit test reaches the view: the mark opening its sheet (AC-1.4, AC-1.5, AC-2.1) is manual checks 2, 3 and 5, over the openers `SourcePageModelTests` and `SourceGraphFormModelTests` already test with `at: .copyDetails` and `at: .metadata`; a Source value write reloading the page's workspace (AC-1.2, D-5) is `SourcePageModelTests`' existing `inherited_values` cases ("T-11: a Source's value write reports `inherited_values`…"), and the marks following it is manual check 2; the spoken text (AC-2.2) is T-2 plus manual check 5. No UI test is added.

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: the sheet-opening tests (they call the openers, not the column, so the rename does not reach them), `L10nResolutionTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left (`MetadataDetailsColumn` `onMore`); `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated (none)
- [ ] UI matches the agreed board and the brief inventory; no new kit primitive
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

Use a new project (the seed's types). Make: Source "1880 census, Calder County" (Census) with Creator and Provider and no Jurisdiction, Artifacts "Page 12, image 1" (Line, Dwelling, Family, Item cited, Accessed), "Page 12, image 2" (Line) and "Page 13" (nothing), and a graph "Household of Ada Robins" (Item cited); Source "Kansas Reports, vol. 12" (Court report) with Published in "Kansas Reports", Artifacts "Smith v. Calder" (Pages "112–118") and "Doe v. Ashby" (nothing); Source "1884 voters list, Calder County" (Voters list) with Artifact "Ward 3"; Source "Studio portrait" (Photograph) with one Artifact.

1. The census Source page: every Artifact row and the graph row shows "Missing for citation: Jurisdiction"; image 1 shows four values and "+1 more"; Page 13 the mark alone (AC-1.1).
2. Save "Calder County" in the Source's Jurisdiction: every mark goes. Trash it, confirm: every mark is back. Click the graph row's mark: the graph form opens at its metadata; Cancel (AC-1.2, AC-1.5).
3. The Kansas Reports page: Smith v. Calder unmarked; Doe v. Ashby marked "Missing for citation: Page". Click it: the sheet opens at Copy details; type "112" in Page, row ✓, Save: no mark (AC-1.3, AC-1.4).
4. The voters list page: Ward 3's mark is one line; at the narrowest window it ends in "…" and hover shows the whole text. The Photograph page: no mark (AC-1.6, AC-1.7).
5. Keyboard only on step 1's page: Tab to image 1's mark (focus ring), Space opens the sheet at Copy details; Escape. VoiceOver on Page 13's mark (AC-2.1, AC-2.2).
6. Repeat steps 1 and 4 with the window at 2560pt: nothing moves; Ward 3's mark reads whole in the 440pt column; the scroll survives a resize across 1600pt (MM-W1).

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| Every row of a Source with a missing field is marked, which repeats the Source's own flag | D-1; filling the field on the Source clears them all |
| The mark's danger icon on many rows reads loud | The board decides its tone (S15-D21 § 6); this section is refreshed from it |
| A long name list truncates | One line by design (D-4); `.help` and the spoken label hold every name; Wide's 440pt column fits more |

**Stop and report if:**

- `PVButton` does not truncate its title on one line under `.lineLimit(1)` in a 320pt column (then the kit button needs a change this plan does not name).
- `CatalogMetadataEntry.citationMark` or `MetadataDetailsColumn` no longer reads as § 4 says (S15-41, S15-66 or another PR changed them).
- Saving a Source value does not remove the marks below it without a page reload (then the `inherited_values` revalidation does not reach the workspace, and D-5 is wrong).
- The agreed board places the mark outside `MetadataDetailsColumn`, uses a control other than `PVButton`, or changes the copy: then the plan is refreshed before it is Planned, not implemented around.

## 12. Open questions

None.

## 13. PR

**Title:** S15-40 — Source page rows mark a missing citation field
**Body:** objective in one sentence; what shipped against US-1 and US-2; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-15/prs/S15-40-rows-mark-missing-field.md`.
