# S16-99 — Close Spike 16 as a decisions note

**Status:** Planned
**Spike / slice:** Spike 16 · Spike close
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: docs and skills only; no view changes)
**Board:** —
**Depends on:** every other Spike 16 row, all Landed or Descoped at the planning base (last: S16-84, landed [#1053](https://github.com/Jake-Robins-Studios/provenencia/pull/1053))
**Blocks:** —
**Branch:** `s16-99-close-spike-16`
**Version bump:** none — docs and skills only; no product change ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`archive-docs`](../../../../.agents/skills/archive-docs/SKILL.md)
**Rules that bind:** —
**Context:** [`archive-docs`](../../../../.agents/skills/archive-docs/SKILL.md) "Spike close — checklist" and "Retarget"; [`ship-pr`](../../../../.agents/skills/ship-pr/SKILL.md) § 8 "Finish" step 2 (the close's last commit); precedent commit `baa25e76a` "Close Spike 14 as a decisions note."; [`archive/spike-14/README.md`](../../archive/spike-14/README.md) (shape to match); the person page audit's [Close the loop](../person-page-audit.md#close-the-loop)
**Planned:** 2026-11-30 against `main` @ `55f67210b`
**Review:** [`S16-99-close-spike-16.review.md`](S16-99-close-spike-16.review.md) — Fits with changes / Ready with changes, one round, no blocker open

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

Spike 16 is finished: every row of its map has landed or been descoped. This PR closes it as Spike 14 was closed. `docs/deployment-plan/spike-16/` becomes `docs/deployment-plan/archive/spike-16/README.md` *(new)*, a short decisions note and nothing beside it. Every open ship-log follow-up moves to an ideas file or is dropped with a reason. The audit's Close the loop classes become lines in the review lenses' Known traps. Every link into the deleted folder is retargeted. The planning skills stop asking a close for a bar pass.

**Why now.** S16-84 (#1053) was the last open row before the close. Spike 18 takes one-off work next (user, 2026-11-30).

**What stays.** No product code, test, string or schema changes. Code comments that name a Spike 16 PR or brief id stay: they link nothing.

## 2. User stories

**US-1.** As a contributor, I find Spike 16 among the completed spikes as one decisions note.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | `ls docs/deployment-plan/archive/spike-16/` | Exactly `README.md` |
| AC-1.2 | `find docs/deployment-plan/spike-16 -type f` after STEP-7 | Only `prs/S16-99-close-spike-16.md` and `prs/S16-99-close-spike-16.review.md`; `ship-pr` step 2 removes them |
| AC-1.3 | `docs/deployment-plan/README.md` § Current and § Completed | Current holds the Spike 15 paragraph and the Spike 18 line of §6 Index text, no "Spike 16"; the first Completed row is Spike 16, above Spike 14 |
| AC-1.4 | The note | 30 – 80 lines; headings Decisions, Refused, Leftovers |

**US-2.** As a contributor, when I follow any link in the repo, it does not land on a deleted Spike 16 file.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | T-1 at STEP-8 | No broken link the base did not already have, outside `docs/deployment-plan/spike-16/` |
| AC-2.2 | T-2 at STEP-8 | No Markdown link outside `docs/deployment-plan/spike-16/` targets `spike-16/` without `archive/spike-16` |

**US-3.** As a contributor, no follow-up a Spike 16 review left open disappears with the ship logs.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | Each row of §6 Re-home | Its Key is found once in the named file |
| AC-3.2 | Each phrase of §6 Drop phrases | Found in the note's Leftovers table |

**US-4.** As a reviewer, the lenses warn me about the classes the Person page audit traced to a review gate.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-4.1 | Each Key of §6 Known traps | Found once in the named lens, between `## Known traps` and `## Good finding shape` |
| AC-4.2 | `.agents/skills/review-pr/lenses/conformance.md` | The "A Debug-only type in the Release build" bullet sits under `## Known traps`, not after `## Good finding shape` |

**US-5.** As the next planner, the skills do not ask a spike close for a bar pass (user, 2026-11-30: a merged PR is checked).

| AC | Given / when | Then |
| --- | --- | --- |
| AC-5.1 | `rg -n -i "dogfood pass|dogfood close|Bar pass, the ship" .agents docs/deployment-plan/README.md` | No hit |
| AC-5.2 | Each Key of §6 Skill changes | Found once in its file |

## 3. Scope

| In | Covered by |
| --- | --- |
| Decisions note `archive/spike-16/README.md` *(new)* | STEP-1, AC-1.1, AC-1.4 |
| Open ship-log follow-ups re-homed in ideas files; `docs/ideas/README.md` summaries | STEP-2, AC-3.1 |
| Inbound links retargeted | STEP-3, AC-2.1, AC-2.2 |
| `docs/deployment-plan/README.md` Current and Completed | STEP-4, AC-1.3 |
| Close the loop lines in five lenses; the misplaced conformance bullet moved | STEP-5, AC-4.1, AC-4.2 |
| The bar pass removed from `plan-spike`, its map template and `archive-docs` | STEP-6, AC-5.1, AC-5.2 |
| Delete the rest of `spike-16/`: map, map review log, `README.md`, `completed.md`, the audit, the six design docs, `design/`, the 64 other plans with their review and ship logs | STEP-7, AC-1.2 |

| Out | Home |
| --- | --- |
| A dogfood bar pass | Not planned (user, 2026-11-30: each merged PR's manual check covered its bar) |
| Keeping `cache-architecture.md` or any other design doc in the archive | Not planned (user, 2026-11-30); its principles are Decisions in the note, the rules are in `docs/catalog-caches.md` |
| Opening Spike 18's folder or map | Spike 18's `plan-spike` |
| Fixing any re-homed follow-up, or any dropped nit | The ideas file that holds it / not planned |
| Links broken before this PR outside `spike-16/` | Not planned: T-1 compares against the base |
| Removing `docs/deployment-plan/spike-16/` with this plan and its logs | `ship-pr` § 8 "Finish" step 2 (D-8), not the implementer |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Map | `docs/deployment-plan/spike-16/deployment-plan.md` | Every PR row Landed or Descoped except S16-99 (`Scoped`, "Bar pass; the ship logs' follow-ups triaged; the audit's Close the loop classes added to the lenses' Known traps; `archive-docs`"). Its Working rules are the source of the note's Decisions |
| Spike folder | `docs/deployment-plan/spike-16/` | `README.md`, `deployment-plan.md`, `deployment-plan.review.md`, `completed.md`, `person-page-audit.md`, six design docs (`cache-architecture.md`, `catalog-query-layer.md`, `date-value-form.md`, `event-as-of.md`, `graph-delete-leaves-no-graph.md`, `stacked-toasts.md`), `design/` (`README.md`, `S16-D11-web-kit-popup-list.md`, `archive/` with the other briefs and their review logs), `prs/` (64 plans besides this one, with their review and ship logs) |
| Graduated designs | the six design docs | Their rules live in `docs/catalog-caches.md`, `docs/structured-date-model.md`, `docs/matching-model.md`, `docs/macos-client-patterns.md`, `docs/seeded-vocabulary.md`, `macos/App/DesignSystem/README.md` and the code; the date form's rules (no Reads as, Tab starts at Year) are only in the code and the note |
| Audit | `person-page-audit.md` | Its unscheduled items are already in `docs/ideas/person-page-performance.md` and `person-page-followups.md`. § Close the loop lists eight classes "not yet added" to the lenses |
| Inbound links | `rg -n -o '\[[^]]*\]\([^)]*spike-16/[^)]*\)' --glob '!docs/deployment-plan/spike-16/**' .` | 20 links in 15 files, each in §6 Retarget, and one plain-text pointer (`spike-15/deployment-plan.md:69`) |
| Index | `docs/deployment-plan/README.md:53-55` | § Current: the Spike 15 paragraph, then the Spike 16 paragraph (line 55, four links into `spike-16/`). § Completed starts at Spike 14 |
| Lenses | `.agents/skills/review-pr/lenses/{conformance,ux,security,performance,maintainability}.md` § Known traps | None names the audit's classes. In `conformance.md` the "A Debug-only type in the Release build" bullet (lines 188 – 192) sits after `## Good finding shape` |
| Bar pass | `.agents/skills/plan-spike/map-template.md:97` (S#-99 row "Dogfood close / docs", "Bar pass, the ship logs' follow-ups triaged, …") and `:121` ("S#-99 — Dogfood close / docs" in the slice tree); `.agents/skills/plan-spike/SKILL.md:225` ("`S{N}-99` is spike close (dogfood pass, `archive-docs`).") | Asks every close for a pass the user does at each PR (user, 2026-11-30) |
| Close skill | `.agents/skills/archive-docs/SKILL.md:44` checklist "Spike is actually done…" | Says nothing about a bar pass |
| Ideas | `docs/ideas/README.md` lines 47, 52, 63 – 67, 69 | Summarize the §6 Re-home files |
| Ideas sweep | `docs/ideas/*.md` (17 files name a Spike 16 PR) | No idea file is finished by Spike 16. One line names a landed PR in the future tense: `history-menu-labels.md:29` |

**Precedent.** `baa25e76a` "Close Spike 14 as a decisions note." Copy its shape: one `archive/spike-N/README.md` with Decisions, Refused, Leftovers; ideas re-homes; retargets; one Completed row; the folder emptied but for this plan and its review log. Do not copy its kept design doc or its skill rewrites.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | The archive holds `README.md` only; every design doc and the audit are deleted. | User, 2026-11-30; their rules have graduated (§4). | Keeping `cache-architecture.md` stripped of ids |
| D-2 | The note is §6 Decisions note, copied as written; `YYYY-MM-DD` is the date the file is written. | Distilled from the map's Working rules and bars; the implementer transcribes. | Distilling from the map during the PR |
| D-3 | Follow-ups are re-homed and dropped exactly as §6 Leftovers says. | Triaged against the code at the planning base. | Re-triaging during the PR |
| D-4 | No bar pass, and the skills stop asking for one (§6 Skill changes). | User, 2026-11-30: "If I've merged a PR, then it's good." | Walking bars 1 – 54 |
| D-5 | § Current gets the Spike 18 line of §6 Index text, with no link. | User, 2026-11-30; no `spike-18/` folder exists. | Opening a Spike 18 skeleton here |
| D-6 | Retargets follow §6 Retarget, in `archive-docs` "Retarget"'s forms: a map or design-doc link goes to the note's `#decisions` or the live domain doc; a plan, brief, ship log or audit link becomes plain text with no link. A miss T-1 finds is fixed the same way. | Plans, briefs and the audit have no archive copy. | Linking git commits |
| D-7 | Known traps lines are §6 Known traps, copied as written, each added as the last bullet before `## Good finding shape`. | The audit traced each class to one lens ([`review-pr`](../../../../.agents/skills/review-pr/SKILL.md) "Close the loop"). | One shared list |
| D-8 | Commits: STEP-1 to STEP-7 "Close Spike 16 as a decisions note."; a STEP-8 fix is its own commit. The last commit is `ship-pr` § 8 step 2's, which records the ship log and removes `docs/deployment-plan/spike-16/` with this plan. The implementer does not delete this plan. | `ship-pr` owns that commit. | A separate delete commit |
| D-9 | This plan reaches `main` before the branch is cut, and the implementer does not edit it, so `check-pr.sh`'s plan-docs step never lints its links into the deleted map. Gate evidence: `scripts/check-pr.sh` PASS on macOS; elsewhere every step but xcode-test and swift-warnings, plus CI's macOS job green. | No Swift change; xcode-test fails off macOS by design. | Requiring a Mac for a docs PR |

**Rules this plan bends.** None. D-4 changes `plan-spike` and `archive-docs` in this PR at the user's word (2026-11-30).

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `docs/deployment-plan/archive/spike-16/README.md` *(new)* | file | `docs/deployment-plan/archive/spike-14/README.md` | Same shape, another spike |

**Builds on.** `archive-docs` close checklist and its link comparison; `ship-pr` step 2; `baa25e76a`.
**Deletes.** Everything in `docs/deployment-plan/spike-16/` but this plan and its review log; the Spike 16 paragraph of `docs/deployment-plan/README.md`; § Close the loop's "not yet added" (the audit goes); the bar pass in `plan-spike` and its template.
**Next adds.** Spike 15's and Spike 18's closes follow `archive-docs` with no bar pass.

### Reach

None — docs only; no new path into product code.

### Scale

None — no write, list or loop changes.

### Edges

None — no rule, comparison or algorithm changes.

### Schema

None — no catalog change.

### Go core

None — no Go change.

### FFI

None — no wire change.

### macOS

None — no Swift change.

### Strings

None — no copy changes.

### Decisions note

Write `docs/deployment-plan/archive/spike-16/README.md` *(new)* with this text, the Leftovers table below in place of `LEFTOVERS TABLE`.

```markdown
# Spike 16 — Odds and ends

**Done** (closed YYYY-MM-DD). The second odds-and-ends spike: nine batches of audit fixes, cache work, small features and dogfood UX, each landing on its own. Its largest batch made the catalog's caches entities and results per key, updated exactly on commit, so readers compose answers instead of rebuilding them. Live models: [`catalog-caches.md`](../../../catalog-caches.md), [`structured-date-model.md`](../../../structured-date-model.md), [`matching-model.md`](../../../matching-model.md), [`macos-client-patterns.md`](../../../macos-client-patterns.md), [`seeded-vocabulary.md`](../../../seeded-vocabulary.md), [`design-system-layers.md`](../../../design-system-layers.md), the kit's [`README.md`](../../../../macos/App/DesignSystem/README.md).

## Decisions

- **Crafted fan-out is capped, not engineered.** A cost only a crafted project reaches gets a fixed cap checked before the work: an event's places, a life row's owners, kin per role, a couple's marriages, records per Evidence graph. The record links read is bounded and says when it is partial.
- **A refresh failure is read beside its value.** A section that fails to reload keeps its rows and shows Try again above them; every outcome on a page is spoken.
- **A life marker's position is one value.** It sits after or before one row; a placeholder death sits before the person's own first dated burial or funeral.
- **One paged fold.** Show more reveals a page of 50 and moves focus to the first item it reveals; the Timeline builds only what it shows.
- **The point of a cache is simpler code.** The catalog caches entities and results per key in Go memory and composes answers at read time. More code in the cache layer is welcome when it moves construction out of the readers.
- **One cache registry, two ways to fill.** Every Go cache is a keyed or whole entry in `graphcache`; each names the signal that updates it and updates exactly; none empties itself on any write; Verify checks every cache; memory is budgeted and growth is measured.
- **No new persisted projections, and no Go cache for a view that is one query.**
- **Swift caches one value per view, follows the inputs it reports and shows it stale while refreshing.** A derived value is built once per change of its inputs.
- **A link with one record at both ends is crafted data,** refused where links are read.
- **A test run shows no window and touches no install.**
- **As of is a fourth event date Property,** not a new DateValue kind, on every event, any qualifier, new catalogs only. An as-of reads as "under way at x"; a closed as-of counts toward a lifespan, and none dates a birth or a death.
- **One dating per event, derived in Go and sent on the wire.** As-ofs alone make a span open on both sides; the Timeline, lists and order read the same dating.
- **One window, and closing it quits.** Nothing is built for a second window.
- **The kit owns popups and lists.** One popup presenter with shared closing rules; one popup list under the combo box and the omnibar; one toast stack per window; the Conclusion lists are native lists and the Sources list a native table; a repeated letter walks a select's matches; a section count is a localized plural, hidden at zero.
- **History restores a scroll offset, not a row.** Back restores a section's scroll and focus, not its folds.
- **One read querier and one write querier,** in a leaf package; every seed writes through `writes.Run`; one change builder.
- **A Source or Source type delete is learned from the engine only.** The effects memo lives for one change.
- **An event's places reconcile by their records;** a seeded citation format is written to find the record again.
- **Family groups siblings by their parents** and shows a couple's marriage from its events.
- **The Add and Copy sheets share one set of Source fields.** A new Source and its parts are one write; the Copy request carries values, not ticks; a copy's metadata is the original's with the sheet's draft over it; the engine lays out the board; Swift carries the marks it reads.
- **One date form in every host.** No Reads as, the time fields always show, the latest bound is typed and never filled in, and Tab starts at Year.

## Refused

Memoising and re-shaping the Person page for speed before real data shows the cost. Persisted projections (stored summary rows, a canonical links table, stored shortlist keys). A catalog-wide kinship index.

## Leftovers

LEFTOVERS TABLE
```

The Leftovers table, columns `| Item | Home |`, these rows in this order (links are relative to the note):

| Item | Home |
| --- | --- |
| Evidence graph keys that live for the window | [`catalog-query-layer.md`](../../../ideas/catalog-query-layer.md) |
| A depiction's Citation locator parsed per Observation | [`performance-possibilities.md`](../../../ideas/performance-possibilities.md) |
| The graph index's read-only rule and progress | [`graph-cache-followups.md`](../../../ideas/graph-cache-followups.md) |
| The sheets' unannounced date line; the Copy sheet's board stops | [`source-page-followups.md`](../../../ideas/source-page-followups.md) |
| The Family content's inline sibling groups; a value row's unnamed Show more | [`person-page-followups.md`](../../../ideas/person-page-followups.md) |
| A Platform formatter importing SwiftUI | [`value-formatting.md`](../../../ideas/value-formatting.md) |
| Pressed dim on focus-ring buttons; the context menu's key list | [`kit-layering.md`](../../../ideas/kit-layering.md) |
| Copied test helpers; unchecked bridge toast words; navigation temp folders | [`swift-test-fixtures.md`](../../../ideas/swift-test-fixtures.md) |
| A prefetch of a person's other sections (descoped, not refused) | [`person-page-performance.md`](../../../ideas/person-page-performance.md) |
| Several workspace windows and sync (parked, not refused) | [`multiple-windows-and-sync.md`](../../../ideas/multiple-windows-and-sync.md) |
| The Person page audit's unscheduled items | Already in [`person-page-performance.md`](../../../ideas/person-page-performance.md) and [`person-page-followups.md`](../../../ideas/person-page-followups.md) |
| Dropped by the user: notices failing together, focus after Try again (2026-11-10); a one-shot graph loading a city's links (2026-11-12); a held-error test hook (2026-11-15); a fuzz target for `CitationDisplay` (2026-11-29); `TestLargeSourceBudgets` wall-clock misses (2026-11-27); late rows taking the omnibar caret, a second Home/End handler, scroll to the top (2026-11-23); an AppKit table for exact heights, a height estimate (2026-11-25); focus restore after a failed save, a popup screen clamp, the early unsavable line (2026-11-28); flaky tests deleted | Dropped (user, dates given) |
| Dropped: the scroll memory's accepted simplifications (an AXPress, a remount, a late fit); the header band's notice gap on Event and Place; a visible list copying once on its first remove; two CI flakes on a 2 s `waitUntil`; `TestLifelineOrderLargeBudget` over 2 ms under load; code, comment and test nits | Not worth a PR; no measured cost (2026-11-30) |

**Drop phrases** (T-6 greps each in the note with `rg -F`): `notices failing together`, `CitationDisplay`, `TestLargeSourceBudgets`, `AppKit table`, `popup screen clamp`, `accepted simplifications`, `notice gap`, `copying once`, `TestLifelineOrderLargeBudget`, `test nits`.

### Leftovers

**Re-home** (STEP-2). Add each text as written: "Section" is a new `## Heading` at the end of the file with the text as its paragraph; "Append" adds the text, after one space, to the end of the named section's last paragraph. The Key is what T-5 greps.

| From | File · place | Form | Text | Key |
| --- | --- | --- | --- | --- |
| S16-27 PRF-1 | `docs/ideas/catalog-query-layer.md` | Section `## Evidence graph keys live for the window` | `.evidenceGraph` keys (`CatalogQueryRegistry.swift`) declare no `deletedWith` and are not counted by the hidden-entity cap (`isEntityPage` reads `deletedWith == .handle`), so a visited graph's rows, snapshot, card text and composer vocabulary stay until the window closes, even after the graph or its Source is deleted. The slot is S16-70's: `evidence_graphs` declares `Deleted: onDelete(self())` in `effects/registry.go`, `CatalogDeletedEntity` gains `evidenceGraph`, the key declares `deletedWith: .evidenceGraph`, and the hidden cap counts graph keys. (S16-27 review) | `Evidence graph keys live for the window` |
| S16-30 SEC-1 | `docs/ideas/performance-possibilities.md` | Section `## A depiction's Citation locator is parsed per Observation` | `depictionvalues.FromJoin` calls `depictionvalue.Readable`, which validates the Citation's locator JSON once for every depiction Observation (locator bytes × depictions), from `graphfill`, `observations`, `autoreconciler` and `api/ffi/handlers/source_read.go`. `graphfill/load.go` already parses each Citation's locator once (`locator.ArtifactPage`, the `citationWords` cache); the depiction read can take its region from there. | `Citation locator is parsed per Observation` |
| S16-15 CON-2 | `docs/ideas/graph-cache-followups.md` | Section `## The graph index's read-only rule misses progress` | `evidencegraphs.GraphIndex`'s doc says a reader treats it and its graphs' `ArtifactIDs` as read-only, but `Progress` and `AllProgress` (`index.go`) hand out held `Progress` values whose `GraphID` slice the rule does not name. Extend the doc sentence to cover them, as `Graph`, `OfSource` and `All` rely on it. | `read-only rule misses progress` |
| S16-73 UX-4 | `docs/ideas/source-page-followups.md` | Section `## The sheets' date line is not announced` | `SourceFields` passes `draft.validation.dateError` to `PVField(error:)` without `announcesError`, so VoiceOver does not hear the date line on Add or Copy Source. `SourceTypeLabelKeyFields` shows the pattern: `announcesError: check.announces`. | `date line is not announced` |
| S16-75 UX-2, UX-3 | `docs/ideas/source-page-followups.md` | Section `## The Copy sheet's board stops` | Four sheet models copy the board's pre-save guard (`unconfirmedInputMessage` → error, scroll to top, return): `ArtifactSheetModel.save`, `SourceGraphFormModel`, `CitationMetadataSheetModel` and `SourceCopyModel.copy()`; only the Copy sheet puts the stop under the save-failure prefix (`copySourceSaveErrorMessage`). One shared board guard would fix it for all. The Copy sheet's type-change re-read also dims the board (`SourceCopyDialog`, `.disabled(model.isReadingBoard …)`) with nothing for VoiceOver. | `The Copy sheet's board stops` |
| S16-81 MNT-6 | `docs/ideas/person-page-followups.md` | Section `## The Family content builds sibling groups inline` | `PersonFamilyContent.init` is about 230 lines; a sibling-groups builder beside it would leave the init to place the groups. | `builds sibling groups inline` |
| S16-44 UX-4 | `docs/ideas/person-page-followups.md` | Section `## A value row's Show more names no row` | `ReconciledValueRow` folds with `PVShowMoreRow`, whose label is only the count (`L10n.DesignSystem.showMoreRowLabel`), so VoiceOver hears "Show 20 more" with no field name. | `Show more names no row` |
| S16-81 MNT-7 | `docs/ideas/value-formatting.md` | Section `## A Platform formatter imports SwiftUI` | `macos/App/Platform/PersonLifeDisplay.swift` imports SwiftUI, though a Platform formatter needs Foundation only. | `A Platform formatter imports SwiftUI` |
| S16-46 UX-4 | `docs/ideas/kit-layering.md` § Hovering focus rings built by hand | Append | `PVFocusRingButtonStyle` also never reads `configuration.isPressed`, so its six callers (`PersonTimelineSection`, `ConclusionGallerySection`, `PlaceRelationshipRow`, `SourceTypeFormatsSection`, `SourcePageArtifactRow`, `PVTileCard`) lose the pressed dimming `.plain` gave them. (S16-46 review) | `never reads \`configuration.isPressed\`` |
| S16-51 MNT-7 | `docs/ideas/kit-layering.md` § The table writes its own movement keys | Append | `PVContextMenuKeyboard.handle` (`PVContextMenu.swift`) also lists the movement keys `moveIndex` owns. (S16-51 review) | `PVContextMenuKeyboard.handle` |
| S16-51 MNT-10, S16-44 MNT-10 | `docs/ideas/swift-test-fixtures.md` | Section `## Copied test helpers` | `PVPopupListTests` copies `PVComboBoxTests`' `option(...)` helper, and `EventDetailTests`' `year` and `day` copy `DateRowDisplayTests.point`. | `## Copied test helpers` |
| S16-59 | `docs/ideas/swift-test-fixtures.md` | Section `## The bridge toast's words go unchecked` | `savingABridgeAddsItsToastToTheWindowList` reads its expected message from the card, so the bridge toast's words are never checked. | `The bridge toast's words go unchecked` |
| S16-35 | `docs/ideas/swift-test-fixtures.md` | Section `## Navigation tests leave temp folders` | `WorkspaceNavigationTests.attachedNavigation()` and `tempNavigationFile()` leave their `nav-history-<UUID>` temp folders behind; one test cleans up. | `Navigation tests leave temp folders` |

`docs/ideas/README.md`: in the summary line of each file, add the text given at the end of the line, except on the `catalog-query-layer.md` line, where it goes just before `; the rest went to Spike 16 slice 6g`:

| File line | Add |
| --- | --- |
| `catalog-query-layer.md` | `; Evidence graph keys that live for the window` |
| `performance-possibilities.md` | `; a depiction's locator parsed per Observation` |
| `graph-cache-followups.md` | `, the graph index's read-only rule` |
| `source-page-followups.md` | `, the sheets' unannounced date line, the Copy sheet's board stops` |
| `person-page-followups.md` | `, the Family content's inline groups, a value row's unnamed Show more` |
| `value-formatting.md` | `, a Platform formatter importing SwiftUI` |
| `kit-layering.md` | `, the focus-ring button's pressed dim` |
| `swift-test-fixtures.md` | `, copied test helpers, unchecked bridge toast words, leftover navigation temp folders` |

**Made stale** (STEP-2): `docs/ideas/history-menu-labels.md:29`, "It is easiest after S16-53, which gives the menu a kit row to change." becomes "S16-53 gave the menu a kit row to change."

**Already homed** (no action): S16-13 PRF-2 (`person-page-performance.md` "A person past 64 graphs"), S16-16's composed-kinship memo (`promote-ranking.md`), S16-18 MNT-1 (`graph-cache-followups.md` "The kinship pivots walk cached neighbours"), S16-19 PRF-1 and CON-5 (`person-page-performance.md`), S16-71 QCK-3 and S16-72's far position (`source-page-followups.md` "A far Sources position opens at the top").

**Already fixed** (no action): S16-03 FU-1 (the host tests went in S16-35), S16-12 PRF-1 (S16-25), S16-18's self-looped place (S16-36), S16-40 SEC-3 and PRF-1 (S16-42), S16-26 MNT-5, MNT-7 and UX-1 (S16-37, S16-38), S16-73's time and UX-5 items (S16-83), S16-76 UX-1 (S15-41), S16-83 MNT-3 (S16-84).

### Known traps

STEP-5. A bullet row adds its bullet as the last of the lens's `## Known traps` list, wrapped at about 80 columns like its neighbours; an Append row adds its text to the named bullet. The Key is what T-7 greps.

| Lens file | Bullet | Key |
| --- | --- | --- |
| `conformance.md` | **An empty with two meanings.** A lifeline marker's empty "beside" meant both "nothing is dated" and "every dated row is a burial", and Swift read both as the first, so a death went after the burial. List each reason a returned empty can be empty, and check the consumer's fallback for each. | `An empty with two meanings` |
| `conformance.md` | **A value that grew, a key that did not follow.** The detail page's records gained Source titles and Citation labels while its key still followed only its own handle, so a Source rename never reached Vitals. For each field a PR adds to a cached value, name the write that changes it and check that its effects reach the key. | `a key that did not follow` |
| `ux.md` | **A read that hides a refresh failure.** A view that switches on `QueryHandle.read` sees the stale value and never the failure beside it. Check that it reads `failure` too. | `A read that hides a refresh failure` |
| `ux.md` | **A shortcut that swaps content.** ⌘1–⌘5 replaced the section and focus fell to the window's first key view with nothing spoken. Name where focus lands and what VoiceOver hears. | `A shortcut that swaps content` |
| `ux.md` | Append to the "Silent results" bullet: ` No Toast is a visual choice only: a Remove that kept the person posted nothing, and VoiceOver read the next button.` | `No Toast is a visual choice only` |
| `security.md` | **Few queries is not little work.** The Family read ran few queries, but each relative's walk re-read the person's whole link list: children × links. Count a per-item step that walks a shared node's list as items × that list. | `Few queries is not little work` |
| `performance.md` | **A fold bounds rows, not the work beside them.** The Timeline drew 50 rows but built every row and card for every event. Count each view and value built per item, not only the rows drawn. | `A fold bounds rows, not the work` |
| `maintainability.md` | Append the fence below to the "One more entry in hand-kept parallel lists" bullet, before " — Q2." (links relative to the lens) | `seven \`ConclusionPageSection\` switches` |

```markdown
; seven `ConclusionPageSection` switches and three ways to find the open section ([`add-workspace-place`](../../add-workspace-place/SKILL.md), [`add-workspace-location`](../../add-workspace-location/SKILL.md) `openPageSection`)
```

Also in `conformance.md`: move the "A Debug-only type in the Release build" bullet (five lines, after the `## Good finding shape` paragraph) unchanged to the end of the Known traps list, before the new bullets.

### Skill changes

STEP-6. Text in fences is final.

**Change 1** — `.agents/skills/plan-spike/map-template.md`, the S#-99 row becomes:

```markdown
| S#-99 | Spike close / docs | — | The ship logs' follow-ups triaged, [`archive-docs`](../../../.agents/skills/archive-docs/SKILL.md) | — | all | — | Scoped |
```

**Change 2** — `.agents/skills/plan-spike/SKILL.md:225` becomes:

```markdown
- `S{N}-99` is spike close (ship-log follow-ups triaged, `archive-docs`). It runs no bar pass: each PR's manual check made its slice's Check true ([`plan-pr`](../plan-pr/SKILL.md)), so a merged PR is checked (user, 2026-11-30).
```

**Change 3** — `.agents/skills/archive-docs/SKILL.md`, after the checklist line "Spike is actually done (or explicitly stopped). Honesty in the README.", a new line:

```markdown
- [ ] No bar pass ([`plan-spike`](../plan-spike/SKILL.md) "`S{N}-99`")
```

**Change 4** — `.agents/skills/plan-spike/map-template.md:121` becomes `S#-99 — Spike close / docs`.

Keys for T-8: `S#-99 — Spike close / docs`, `| S#-99 | Spike close / docs`, `It runs no bar pass`, `No bar pass ([`.

### Retarget

"The note" is `docs/deployment-plan/archive/spike-16/README.md` *(new)*. "Link L → X" is the Markdown link with label L and target X. Each row changes only that link.

| File:line | Link today | Becomes |
| --- | --- | --- |
| `docs/ideas/catalog-query-layer.md:3` | "design" → `../deployment-plan/spike-16/catalog-query-layer.md` | Link "decisions" → `../deployment-plan/archive/spike-16/README.md#decisions` |
| `docs/ideas/promote-ranking.md:3` | "S16-20, S16-22" → `…/spike-16/cache-architecture.md` | Plain "S16-20, S16-22, " then link "decisions" → `../deployment-plan/archive/spike-16/README.md#decisions` |
| `docs/ideas/organizations-and-residences.md:100` | "`event-as-of.md`" → `…/spike-16/event-as-of.md` | Link "`structured-date-model.md`" → `../structured-date-model.md`; the sentence's claim stays (as-ofs never conflict: `matching-model.md`'s period row) |
| `docs/ideas/event-as-of-followups.md:3` | "event as-of dates" → `…/spike-16/event-as-of.md` | Link "event as-of dates" → `../structured-date-model.md` |
| `docs/ideas/person-page-performance.md:3` | "2026-11-08 audit" → `…/spike-16/person-page-audit.md` | Plain "2026-11-08 audit (at `4f111efd9`; deleted when Spike 16 closed, in git history)" |
| `docs/ideas/person-page-followups.md:3` | same | same plain text |
| `docs/deployment-plan/README.md:55` | Spike 16 paragraph, four links | Removed; STEP-4 |
| `docs/deployment-plan/spike-15/deployment-plan.md:69` | Plain "Spike 16's rule "(Batch 7) Nothing is built for a second window" holds the details." | "Spike 16's " + link "decisions" → `../archive/spike-16/README.md#decisions` + " hold the rule "Nothing is built for a second window"." |
| `docs/deployment-plan/spike-15/deployment-plan.md:677` | "Spike 16's map" → `../spike-16/deployment-plan.md` | Link "Spike 16's decisions" → `../archive/spike-16/README.md#decisions` |
| `docs/deployment-plan/spike-15/prs/S15-74-draft-board-against-its-draft.md:14` | "scope entry S16-77 ([`../../spike-16/deployment-plan.md`](…))" | "scope entry S16-77 (in git with #1042; " + link "Spike 16's decisions" → `../../archive/spike-16/README.md#decisions` + ")" |
| `docs/deployment-plan/spike-15/design/archive/S15-D11-event-page-provenance-sheet.md:8` | "S16-D6" → `…/S16-D6-event-date-row.md` | Plain "S16-D6 (brief, in git with #881)" |
| `docs/deployment-plan/spike-15/prs/S15-30-show-more-row-kit.md:14` | "S16-07 ship log [`../../spike-16/prs/S16-07-paged-fold-focus.ship.md`](…)" | Plain "S16-07 ship log (in git with #761)" |
| `docs/deployment-plan/spike-15/prs/S15-41-metadata-row-marks.md:14` | "and [`S16-76-drafts-carry-marks.md`](…)" | Plain "and the S16-76 plan (in git with #1032)" |
| `docs/deployment-plan/spike-15/prs/S15-05-person-sources-date.md:15` | "S16-12's [plan](…)" | Plain "S16-12's plan (in git with #800)" |
| `docs/deployment-plan/spike-15/prs/S15-24-move-bundle.md:14` | "the landed plans [`S16-12-source-records.md`](…)" and the "[`S16-15-graph-catalog.md`](…)" after it | Plain "the landed plans of S16-12 (in git with #800)" and "S16-15 (in git with #805)" |
| `docs/deployment-plan/spike-15/prs/S15-24-move-bundle.md:382` | "as in [`S16-15-graph-catalog.md`](…)" | Plain "as in the S16-15 plan (in git with #805)" |
| `docs/deployment-plan/spike-15/prs/S15-28-records-load-on-their-own.md:123` | "S16-24 ([plan](…))" | Plain "S16-24 (its plan is in git with #839)" |

### Index text

`docs/deployment-plan/README.md` § Current keeps the Spike 15 paragraph and replaces the Spike 16 paragraph with:

```markdown
Spike 18 — Odds and ends is being planned. Until its map is open, a one-off PR goes through [`quick-pr`](../../.agents/skills/quick-pr/SKILL.md) or waits for it.
```

§ Completed gets, as its first row, above Spike 14:

```markdown
| [Spike 16](archive/spike-16/) | Odds and ends in batches: Person page audit fixes, caches updated exactly on commit, an event's As of date, one window, native lists, the Add and Copy Source sheets, a smaller date form. |
```

## 7. Steps

**STEP-1 — Write the decisions note**
Files: `docs/deployment-plan/archive/spike-16/README.md` *(new)*. Skill: `archive-docs`.
Do: §6 Decisions note with the Leftovers table.
Check: T-4; `python3 scripts/check-plan-docs.py --links docs/deployment-plan/archive/spike-16/README.md` exits 0.

**STEP-2 — Ideas files**
Files: `docs/ideas/catalog-query-layer.md`, `performance-possibilities.md`, `graph-cache-followups.md`, `source-page-followups.md`, `person-page-followups.md`, `value-formatting.md`, `kit-layering.md`, `swift-test-fixtures.md`, `README.md`.
Do: §6 Leftovers Re-home rows, the README additions and Made stale.
Check: T-5.

**STEP-3 — Retarget inbound links**
Files: every file in §6 Retarget but `docs/deployment-plan/README.md`.
Do: each row, exactly.
Check: T-2.

**STEP-4 — The deployment-plan index**
Files: `docs/deployment-plan/README.md`.
Do: §6 Index text (D-5).
Check: T-3.

**STEP-5 — Known traps**
Files: the five lens files of §6 Known traps. Skill: `review-pr` (read its "Close the loop").
Do: §6 Known traps.
Check: T-7.

**STEP-6 — No bar pass**
Files: `.agents/skills/plan-spike/map-template.md`, `.agents/skills/plan-spike/SKILL.md`, `.agents/skills/archive-docs/SKILL.md`.
Do: §6 Skill changes 1 – 4.
Check: T-8; `python3 scripts/check-guidance-names.py` passes.

**STEP-7 — Delete the spike folder's contents**
Files: `docs/deployment-plan/spike-16/`.
Do: `git rm -r` everything in it except `prs/S16-99-close-spike-16.md` and `prs/S16-99-close-spike-16.review.md`. Commit STEP-1 to STEP-7 (D-8) with a body in the shape of `baa25e76a`'s: the archive keeps only the note; what is deleted; where follow-ups went; the Known traps added; the bar pass removed from the skills.
Check: T-4's `find` line.

**STEP-8 — Sweep**
Files: none, unless the sweep finds a miss.
Do: run T-1 and T-2, which leave out `docs/deployment-plan/spike-16/` (this plan and its log still link the deleted map; `ship-pr` step 2 removes them and reruns T-1). Run T-9.
Check: all pass. A miss D-6 decides is fixed in its own commit; otherwise stop (§11). `ship-pr` step 2 makes the last commit (D-8).

Commits: one per behavior. The subject is one full imperative sentence ending in a period. No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Script | The comparison block of `archive-docs` "Retarget", then `grep -v '^docs/deployment-plan/spike-16/'` on its output | Prints nothing | AC-2.1, D-6 |
| T-2 | Script | `rg --hidden -n '\]\([^)]*spike-16/' --glob '!.git/**' --glob '!docs/deployment-plan/spike-16/**' --glob '!docs/deployment-plan/archive/spike-16/**' .` | Every hit's target contains `archive/spike-16` | AC-2.2 |
| T-3 | Script | `sed -n '/^## Current/,/^## Completed/p' docs/deployment-plan/README.md`, and the first row under `## Completed` | No "Spike 16" in Current; "Spike 18 — Odds and ends is being planned" found; first Completed row Spike 16, second Spike 14 | AC-1.3, D-5 |
| T-4 | Script | `ls docs/deployment-plan/archive/spike-16/`; `wc -l` and `grep '^## '` on the note; after STEP-7, `find docs/deployment-plan/spike-16 -type f` | `README.md` only; 30 – 80 lines; Decisions, Refused, Leftovers; only this plan and its review log | AC-1.1, AC-1.2, AC-1.4, D-1, D-2 |
| T-5 | Script | `rg -F -c` each Key of §6 Re-home in its file | 1 each | AC-3.1, D-3 |
| T-6 | Script | `rg -F` each §6 Drop phrase in the note | Each found | AC-3.2, D-3 |
| T-7 | Script | For each §6 Known traps row, `awk '/^## Known traps/,/^## Good finding shape/' <lens> \| rg -F -c '<Key>'`; the same with `A Debug-only type in the Release build` on `conformance.md` | 1 each | AC-4.1, AC-4.2, D-7 |
| T-8 | Script | `rg -n -i "dogfood pass\|dogfood close\|Bar pass, the ship" .agents docs/deployment-plan/README.md`; `rg -F -c` each §6 Skill changes Key in its file | No hit; 1 each | AC-5.1, AC-5.2, D-4 |
| T-9 | Script | `scripts/check-pr.sh` | D-9 | D-9 |

Must stay green: everything `scripts/check-pr.sh` runs (D-9). Most likely to break: guidance-names on the skill edits.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or check line for each
- [ ] Every T-# in §8 passes
- [ ] Gate per D-9: check-pr.sh PASS on macOS, or every step but xcode-test and swift-warnings elsewhere plus CI's macOS job green
- [ ] No Out line was implemented; no file outside §6 was changed
- [ ] Sweep: T-1 and T-2 at STEP-8; scripts/check-guidance-names.py passes (check-pr runs it)
- [ ] Version bump: none
- [ ] Note matches §6 text; every Re-home row, README append, Retarget row, Known traps line and Skill change applied
- [ ] This plan and its review log left in place for ship-pr step 2; no Landed note, no completed.md paragraph, no map status change (archive-docs)
- [ ] PR description: what shipped, AC evidence, deviations, the drop list, and that no bar pass ran (user, 2026-11-30)
```

## 10. Manual check

1. Open `docs/deployment-plan/README.md` on the branch in GitHub's file view. Spike 16 is the first Completed row and its link opens the decisions note.
2. In the note, open each Live models link and each Leftovers link. Each opens.
3. Open `docs/ideas/catalog-query-layer.md` and follow the decisions link on line 3. It opens the note's Decisions.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A link into `spike-16/` added on `main` after the planning base | T-1 and T-2 run on the branch, not on this plan's list |
| Spike 15's close later meets the plain-text retargets | They name a PR, so they stay true |

**Stop and report if:**

- Any PR-map row other than S16-99 is not `Landed …` or `Descoped …` on the branch's base.
- A "Link today" cell of §6 Retarget, or a line §6 Skill changes names, does not match its file at the base.
- T-1 shows a broken link §6 Retarget does not cover and D-6 does not decide.
- A Re-home item is fixed in code at the branch's base: skip it, list it in the PR body.
- A §6 Re-home section heading already exists in its file.

## 12. Open questions

None.

## 13. PR

**Title:** S16-99 — Close Spike 16 as a decisions note
**Body:** objective in one sentence; what shipped against each US; AC evidence (T-1 – T-9 output); deviations; the drop list; "No bar pass (user, 2026-11-30)"; `Plan: docs/deployment-plan/spike-16/prs/S16-99-close-spike-16.md (deleted in this PR)`.
