# S18-99 — Close Spike 18 as a decisions note

**Status:** Planned
**Spike / slice:** Spike 18 · Spike close
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: docs only; no view changes)
**Board:** —
**Depends on:** every other Spike 18 row, all Landed or Descoped at the planning base (last landed: S18-38, [#1184](https://github.com/Jake-Robins-Studios/provenencia/pull/1184); S18-36 descoped 2026-12-07); the Spike 20 plan, [#1187](https://github.com/Jake-Robins-Studios/provenencia/pull/1187), merged 2026-12-07 (user: the close lands after it, so its two new idea files take the leftovers)
**Blocks:** —
**Branch:** `s18-99-close-spike-18`
**Version bump:** none — docs only; no product change ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`archive-docs`](../../../../.agents/skills/archive-docs/SKILL.md)
**Rules that bind:** —
**Context:** [`archive-docs`](../../../../.agents/skills/archive-docs/SKILL.md) "Spike close — checklist" and "Retarget"; [`ship-pr`](../../../../.agents/skills/ship-pr/SKILL.md) § 8 "Finish" step 2 (the close's last commit); working rule "Dropped means dropped"; precedent commits `9131d48` (the S17-99 plan), `3ab72f3` (its close) and `68ade3d` (its ship-pr step 2); [`archive/spike-16/README.md`](../../archive/spike-16/README.md) (the last odds-and-ends note, shape to match)
**Planned:** 2026-12-07 against `main` @ `df905a2` (Spikes 19 and 20 open)
**Review:** [`S18-99-close-spike-18.review.md`](S18-99-close-spike-18.review.md) — Fits with changes / Ready with changes, one round, no blocker open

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

Spike 18 is finished: every row of its map has landed or been descoped. This PR closes it as Spike 17 was closed. `docs/deployment-plan/spike-18/` becomes `docs/deployment-plan/archive/spike-18/README.md` *(new)*, a short decisions note and nothing beside it. Nothing graduates: the unsaved-work design's rules, the composer bridge included, are already in `docs/macos-client-patterns.md` and the kit README, and the other batches' rules are in the live docs the note names. Six open ship-log follow-ups move to idea files, two of them created by the Spike 20 plan; three are already rows in the open Spikes 19 and 20; the rest are dropped with a reason. Every link into the deleted folder is retargeted.

**Why now.** S18-38 (#1184) was the last open feature row, and the user dropped S18-36 on 2026-12-07 ("not planned"). #1187 merged the same day.

**What stays.** No product code, test, string or schema changes. Code comments that name a Spike 18 PR, brief or audit item stay: they link nothing.

## 2. User stories

**US-1.** As a contributor, I find Spike 18 among the completed spikes as one decisions note.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | `ls docs/deployment-plan/archive/spike-18/` | Exactly `README.md` |
| AC-1.2 | `find docs/deployment-plan/spike-18 -type f` after STEP-5 | Only `prs/S18-99-close-spike-18.md` and `prs/S18-99-close-spike-18.review.md`; `ship-pr` step 2 removes them |
| AC-1.3 | `docs/deployment-plan/README.md` § Current and § Completed | Current has no "Spike 18"; the first Completed row is Spike 18, above Spike 17 |
| AC-1.4 | The note | 30 – 80 lines; headings Decisions, Refused, Leftovers |

**US-2.** As a contributor, when I follow any link in the repo, it does not land on a deleted Spike 18 file.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | T-1 at STEP-6 | No broken link the base did not already have, outside `docs/deployment-plan/spike-18/` |
| AC-2.2 | T-2 at STEP-6 | No Markdown link outside `docs/deployment-plan/spike-18/` targets `spike-18/` without `archive/spike-18` |

**US-3.** As a contributor, no follow-up a Spike 18 review left open disappears with the ship logs.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | Each Key of §6 Re-home | Found once in its file |
| AC-3.2 | Each phrase of §6 Drop phrases | Found in the note |

## 3. Scope

| In | Covered by |
| --- | --- |
| Decisions note `archive/spike-18/README.md` *(new)* | STEP-1, AC-1.1, AC-1.4 |
| Open follow-ups re-homed; `docs/ideas/README.md` summaries | STEP-2, AC-3.1 |
| Inbound links retargeted | STEP-3, STEP-4, AC-2.1, AC-2.2 |
| `docs/deployment-plan/README.md` Current and Completed | STEP-4, AC-1.3 |
| Delete the rest of `spike-18/`: map, map review log, `README.md`, `completed.md`, `unsaved-work.md`, `app-audit.md`, `design/`, the other plans with their review and ship logs | STEP-5, AC-1.2 |

| Out | Home |
| --- | --- |
| A dogfood bar pass | Not planned ([`plan-spike`](../../../../.agents/skills/plan-spike/SKILL.md) "`S{N}-99`": a merged PR is checked) |
| An invalid field's mark and VoiceOver error (S18-36, brief S18-D2) | Dropped (user, 2026-12-07: not planned); recorded under the note's Refused |
| Fixing any re-homed follow-up or dropped nit, including the stale "S18-42 brings it under budgetWarm" comment in `core/database/promotealign/perf_test.go` | The idea files in §6 Re-home (the comment: R-3's clause) / not planned |
| Links broken before this PR outside `spike-18/` | Not planned: T-1 compares against the base |
| Removing `docs/deployment-plan/spike-18/` with this plan and its log | `ship-pr` § 8 "Finish" step 2 (D-6), not the implementer |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Map | `docs/deployment-plan/spike-18/deployment-plan.md` | Every PR row Landed or Descoped except S18-99. Its Working rules are the source of the note's Decisions |
| Spike folder | `docs/deployment-plan/spike-18/` | `README.md`, `deployment-plan.md`, `deployment-plan.review.md`, `completed.md`, `unsaved-work.md`, `app-audit.md`, `design/` (`README.md`, `archive/` with three briefs), `prs/` (28 plans besides this one, each with a review log and a ship log) |
| Unsaved-work rules | `docs/macos-client-patterns.md` (paragraph "Unsaved work and row commits" under `### Workspace session & place registry (Spike 4)`); `macos/App/DesignSystem/README.md` (sheet close and leave check) | Already hold the list, the leave check, inline drafts and the page patch; nothing outside the spike folder links `unsaved-work.md` at the base |
| Inbound links | `rg -n -o '\[[^]]*\]\([^)]*spike-18/[^)]*\)' --glob '!docs/deployment-plan/spike-18/**' .` | 10 links in 5 files, each in §6 Retarget: the index (3), Spike 20's map (2), Spike 19's map (3) and feature doc (1), `unsaved-work-followups.md` (1). Plain-text mentions (`docs/ideas/README.md:73`, `scripts/check-guidance-names.py:11`) link nothing and stay |
| Index | `docs/deployment-plan/README.md` § Current | The Spike 19, Spike 18 and Spike 20 paragraphs, in that order. § Completed starts at Spike 17 |
| Ideas | `docs/ideas/evidence-graph-followups.md`, `performance-possibilities.md`, `performance-tests.md`, `metadata-board-redesign.md`; `project-open-and-close.md`, `unsaved-work-followups.md` | None names the six follow-ups in §6 Re-home. Spike 19 took the rows reading positions (S19-16) and the composer's saves in flight (S19-17); Spike 20 took a deleted graph's citation lists and camera (S20-11). `performance-possibilities.md` ends with #1187's "## Un-promoting a hub, and a new spelling on a busy organization"; its "## A proposal at a busy place compares every canonical link there" section does not mention the stale comment |

**Precedent.** `3ab72f3` and `68ade3d` closed Spike 17 the same way: one `archive/spike-N/README.md` with Decisions, Refused, Leftovers; re-homes; retargets; one Completed row; the folder emptied but for the plan and its review log. Spike 18 graduates no domain section, so S17-99's STEP-1 has no counterpart here.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | The archive holds `README.md` only; `unsaved-work.md` and `app-audit.md` are deleted. The note's Refused carries the design's refused options with their reasons; links to the design point at its rules in `macos-client-patterns.md`. | Its rules are in `macos-client-patterns.md` and the kit README; only its refusals were not; the audit is triaged. | Keeping `unsaved-work.md`: three refusals do not need a file |
| D-2 | The note is §6 Decisions note, copied as written; `YYYY-MM-DD` is the date the file is written. | Distilled from the map's Working rules; the implementer transcribes. | Distilling during the PR |
| D-3 | Follow-ups are re-homed and dropped exactly as §6 Leftovers says. | Triaged against the code at the planning base. | Re-triaging during the PR |
| D-4 | Retargets follow §6 Retarget in `archive-docs` "Retarget"'s forms. A link T-1 or T-2 finds that §6 does not list is fixed the same way: the map → the note's `#decisions`; `unsaved-work.md` (any anchor) → `macos-client-patterns.md#workspace-session--place-registry-spike-4`, the section holding the paragraph "Unsaved work and row commits"; `app-audit.md` → plain text "the 2026-12-01 app-wide audit (at `973812f`; deleted when Spike 18 closed, in git history)"; a plan, brief or ship log → plain text naming its PR. | Plans and briefs have no archive copy. | Linking git commits |
| D-5 | § Current loses the Spike 18 paragraph and its blank line; the Spike 19 and Spike 20 paragraphs stay unchanged. § Completed gets §6 Index text as its first row. | Spikes 19 and 20 are open. | — |
| D-6 | Commits: STEP-1 to STEP-5 "Close Spike 18 as a decisions note."; a STEP-6 fix is its own commit. The last commit is `ship-pr` § 8 step 2's, which records the ship log and removes `docs/deployment-plan/spike-18/` with this plan. The implementer does not delete this plan. | `ship-pr` owns that commit. | A separate delete commit |
| D-7 | This plan reaches `main` before the branch is cut from `origin/main`, and the implementer does not edit it. `YYYY-MM-DD` in the note and in §6 Retarget is one date, the day the note is written. Gate evidence: `scripts/check-pr.sh` PASS on macOS; elsewhere every step but xcode-test and swift-warnings, plus CI's macOS job green. | No Swift change; xcode-test fails off macOS by design. | Requiring a Mac for a docs PR |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `docs/deployment-plan/archive/spike-18/README.md` *(new)* | file | `docs/deployment-plan/archive/spike-16/README.md` | Same shape, another spike |
| Five idea sections, a paragraph and a clause (§6 Re-home) | doc text | The idea files they join | Each joins the file of its theme; no new idea file |

**Builds on.** `archive-docs` close checklist and its link comparison; `ship-pr` step 2; `9131d48`.
**Deletes.** Everything in `docs/deployment-plan/spike-18/` but this plan and its review log; the Spike 18 paragraph of `docs/deployment-plan/README.md`.
**Next adds.** Spike 20's close follows `archive-docs` the same way.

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

STEP-1. Write `docs/deployment-plan/archive/spike-18/README.md` *(new)* with this text:

```markdown
# Spike 18 — Odds and ends

**Done** (closed YYYY-MM-DD). The third odds-and-ends spike: eleven batches taken from the 2026-12-01 app-wide audit, each landing on its own. Unsaved work is asked about however the researcher leaves, a page's own save patches the cache, a project that will not open stays on choose-file, stored originals are read-only, and the cache check is a gate. Live models: [`macos-client-patterns.md`](../../../macos-client-patterns.md), [`catalog-caches.md`](../../../catalog-caches.md), [`source-layer-data-model.md`](../../../source-layer-data-model.md), [`application-stack.md`](../../../application-stack.md), [`user-identity-model.md`](../../../user-identity-model.md), [`promote-graph-alignment.md`](../../../promote-graph-alignment.md), [`citation-formats.md`](../../../citation-formats.md), [`design-system-layers.md`](../../../design-system-layers.md), the kit's [`README.md`](../../../../macos/App/DesignSystem/README.md), [`add-workspace-place`](../../../../.agents/skills/add-workspace-place/SKILL.md), [`add-workspace-location`](../../../../.agents/skills/add-workspace-location/SKILL.md), [`add-catalog-query`](../../../../.agents/skills/add-catalog-query/SKILL.md), [`add-searchable-kind`](../../../../.agents/skills/add-searchable-kind/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md), the [maintainability lens](../../../../.agents/skills/review-pr/lenses/maintainability.md), [`catalog-queries.mdc`](../../../../.cursor/rules/catalog-queries.mdc), [`swift-tests.mdc`](../../../../.cursor/rules/swift-tests.mdc).

## Decisions

- **One list of unsaved work for the window, and one leave check.** Every way of leaving asks it: navigation, Close project, Sign out, the window's close and Quit. An entry is asked by the check or asks itself (a sheet, the composer), innermost first; a save in flight holds the leave until it settles.
- **An inline draft outlives a reload.** It lives in one kit type from Begin to its own Save or Cancel; a saved value that changes underneath leaves the draft.
- **A page's own save patches its rows in the cache and reloads nothing.** The page reads the cached value and keeps no copy; a list's own write uses a declared patch; only a whole reload clears a failure.
- **A page leaves only when its entity is gone.** Any other failed read stays on the page with the error and Try again.
- **A derived value's inputs are the keys whose change it shows.** Card positions are cached apart from a graph's content, and usage counts apart from the vocabulary; a graph's cached values leave with the graph.
- **An unreadable identity file is a missing one.** The workspace mounts only on an opened project; Close project keeps the identity; Sign out asks; a session closes before it is forgotten.
- **Stored originals are read-only, and Open hands the other app a copy.** A commit is on disk when COMMIT returns; after COMMIT nothing fails the call, except a Verify mismatch in verify mode.
- **A crafted cost gets one cap, checked before the work.** The decode budget counts bytes, not pixels; search reads the first 16 words.
- **A Promote ranking is kept with the values it ranked,** and alignment does not depend on the order of its inputs.
- **A read, a search document and a handle path follow every write that changes what they show,** held by a registry test over the search projectors' columns.
- **Verify covers every cache and is a gate,** and a cache read inside a write is an error. Timing tests run on a project in the dogfood project's shape at the Scale.
- **Guidance names only what production calls.** Every cache updates from a signal, every handler write goes through `writes.Run`, and an unrouted folder is a finding against the reviewer routes.
- **The kit speaks; call sites do not opt in.** Error text, danger callouts and the popup list's highlighted row announce themselves.
- **One place fills a citation's built-ins.** The test fake holds data, not rules, and is scripted through one hook keyed by `CoreMethod`.

## Refused

- **A guard per page:** about seven hand-written guards, with sheets and saves in flight still outside.
- **Save on blur:** no Cancel, unfit for multi-line text, and Promote and the Source type page would still need the check.
- **A second confirm over a dirty sheet:** the sheet's own question is the one the researcher already knows.
- **An invalid field's mark that is not colour, and its VoiceOver error:** dropped by the user (2026-12-07); the brief was never written.
- **Narrowing a busy place's proposal comparisons:** fast enough (user, 2026-12-05); in [`performance-possibilities.md`](../../../ideas/performance-possibilities.md).
- **The audit items the user did not keep** (2026-12-01): every Citation composer item, the medium items not picked and the low items no kept PR overlapped. The audit is in git history (2026-12-01, at `973812f`).

## Leftovers

| Item | Home |
| --- | --- |
| A card dropped before the graph's positions load snaps back with no loading sign | [`evidence-graph-followups.md`](../../../ideas/evidence-graph-followups.md) |
| Close project can re-warm the catalog it is closing | [`project-open-and-close.md`](../../../ideas/project-open-and-close.md) |
| Close project's busy state untested | [`unsaved-work-followups.md`](../../../ideas/unsaved-work-followups.md) |
| The composer's saves in flight; the graph rows reading positions | Spike 19 (S19-17, S19-16) |
| A deleted graph's citation lists and camera | Spike 20 (S20-11) |
| A cancelled omnibar search still runs in Go | [`performance-possibilities.md`](../../../ideas/performance-possibilities.md) |
| A timing test in `CatalogListMergeTests` that failed once | [`performance-tests.md`](../../../ideas/performance-tests.md) |
| A leave reporting the metadata board's earlier refusal | [`metadata-board-redesign.md`](../../../ideas/metadata-board-redesign.md) |
| A second form draft on the Source type page; a successful Try again dropping the keyboard | Already in [`kit-layering.md`](../../../ideas/kit-layering.md) |
| The Artifact delete's client mutation; a format write's field usage | Already in [`catalog-query-layer.md`](../../../ideas/catalog-query-layer.md) |
| A silent "Used on" failure | Already in [`properties-and-terms.md`](../../../ideas/properties-and-terms.md) |
| The common-surname re-rank | Already in [`promote-ranking.md`](../../../ideas/promote-ranking.md) |
| Search kinds owning their columns | Already in [`search-index-followups.md`](../../../ideas/search-index-followups.md) |
| The fake's remaining engine rules | Already in [`swift-test-fixtures.md`](../../../ideas/swift-test-fixtures.md) |
| The Conclusion lists' refresh failure | Already in [`person-page-followups.md`](../../../ideas/person-page-followups.md) |
| A new name at the top of a place tree | Already in [`performance-possibilities.md`](../../../ideas/performance-possibilities.md) |
| A slow crafted-places test | Already in [`performance-tests.md`](../../../ideas/performance-tests.md) |
| More trap shapes; anchors and a link gate | Already in [`workflow-token-reduction.md`](../../../ideas/workflow-token-reduction.md), [`plan-docs-tooling.md`](../../../ideas/plan-docs-tooling.md) |
| Dropped by the user: focus after Keep editing on the metadata board (2026-12-01); a failed note add scrolled to with no error, Add field replacing an open edit, Source types and fields on the used-by key (2026-12-02); folding the graph's two connections (2026-12-05); Sign out keeping damaged identity copies (2026-12-03); a schema check before migrating; a descriptor walk for object paths | Dropped (user; dated where the log gave a date) |
| Dropped: the metadata board's own announce shape (the board is being redone); code, comment and test nits; manual checks the logs left to the user, whose PRs merged | Not worth a PR; no behavior change (2026-12-07) |
```

**Drop phrases** (T-4 greps each in the note with `rg -F`): `invalid field's mark`, `Keep editing on the metadata board`, `failed note add`, `Add field replacing`, `used-by key`, `two connections`, `damaged identity copies`, `schema check before migrating`, `descriptor walk`, `announce shape`, `test nits`.

### Leftovers

**Re-home** (STEP-2). Each row puts the block into its file; the Key is what T-3 greps.

| File · where | Do | Key |
| --- | --- | --- |
| `docs/ideas/evidence-graph-followups.md`, section "## No reloading sign on a revisited canvas" | Replace the section's heading and paragraph with Block R-1 | `A drop before the positions load snaps back` |
| `docs/ideas/project-open-and-close.md`, at the end | Add Block R-2 | `Close project can re-warm the catalog it is closing` |
| `docs/ideas/performance-possibilities.md`, at the end | Add Block R-3 | `A cancelled omnibar search still runs in Go` |
| `docs/ideas/performance-possibilities.md`, section "## A proposal at a busy place compares every canonical link there", its paragraph's last sentence "It was map row S18-42, descoped that day." | Append " The comment on `TestBusyPlaceBudgets`' proposal ceilings in `core/database/promotealign/perf_test.go` still says S18-42 brings it under `budgetWarm`." | `still says S18-42` |
| `docs/ideas/performance-tests.md`, section "## What went wrong in the S17-07 run", after its last paragraph | Add Block R-4 as a new paragraph | `listRowsLargeWriteTakesTheOnePass` |
| `docs/ideas/metadata-board-redesign.md`, before "## Parked scope: S15-51" | Add Block R-5 | `A leave can report an earlier refusal` |
| `docs/ideas/unsaved-work-followups.md`, at the end | Add Block R-6 | `Close project's busy state is untested` |

R-1:

```markdown
## No loading sign on a canvas's first open or revisit

`isRereadingGraph` is drawn only in the error callout (`EvidenceGraphView.swift`), so a revisited stale canvas shows its old cards with no sign that it is rereading. A drop before the positions load snaps back the same way: on a canvas's first open the cards draw from the rows' cells, and a card dropped before the `.evidenceGraphPositions` key's first read lands returns to where it was with no loading sign (S18-10 review). Needs a brief, for both cases.
```

R-2:

```markdown
## Close project can re-warm the catalog it is closing

`OnboardingModel.closeProject()` closes the workspace (`takeCloseWorkspace()`) only after `removeActiveProject` returns, so a load the workspace starts during that call can open and warm the catalog again before the workspace closes. The end state is right; the cost is a wasted open, as with the thumbnail pass above. Closing the workspace before the call reverses S18-15's order, which waits for the call to succeed so a failed call leaves the workspace working. (S18-15 review)
```

R-3:

```markdown
## A cancelled omnibar search still runs in Go

A Find query the researcher has typed past is cancelled in Swift, but its `SearchCatalog` call still runs to the end in Go and holds the catalog session meanwhile. The 16-word cap bounds each call; cancelling would also drop the stale ones. (S18-21Q)
```

R-4:

```markdown
A Swift case came up on 2026-12-03, during S18-12 (#1113), which does not touch list merging: `CatalogListMergeTests.listRowsLargeWriteTakesTheOnePass` failed once on the gate and passed on the next run.
```

R-5:

```markdown
## A leave can report an earlier refusal

The Source page's unsaved-work entry for the live board reads `MetadataBoardModel.fieldError` to say a save failed, and `clear(fieldID:)` never clears it, so a leave after a later save can report an older field's refusal. The leave ends as Keep editing with the board's standing error shown; nothing is lost. The fix is in `Features/MetadataBoard`, which Spike 18 left unchanged. (S18-04 review)
```

R-6:

```markdown
## Close project's busy state is untested

`LeaveCommandsTests.leaveCommandsFollowTheModel` checks that Sign out and Close project are available after the model loads, but not that they are off while `OnboardingModel.isBusy`. The case was skipped for want of a store hold, and `FakeStore`'s scripting hook now holds a call. (S18-18)
```

**`docs/ideas/README.md` summaries** (STEP-2):

| File's line | Change |
| --- | --- |
| `evidence-graph-followups.md` | `reloading sign` becomes `a loading sign on first open or revisit` |
| `project-open-and-close.md` | Insert `, Close project re-warming the catalog` before ` (2026-12-07 audit)` |
| `unsaved-work-followups.md` | Insert `; Close project's busy state untested` at the end of the line |
| `performance-possibilities.md` | Append `; a cancelled search still running in Go` at the end of the line |
| `metadata-board-redesign.md` | Append `; a leave reporting an earlier refusal` at the end of the line |

`performance-tests.md` keeps its summary line.

**Already homed** and **dropped**: as the note's Leftovers table says; no action.

### Retarget

"Link L → X" is the Markdown link with label L and target X. Each row changes only that text. `YYYY-MM-DD` is the note's date (D-7).

| File · where | Today | Becomes |
| --- | --- | --- |
| `docs/deployment-plan/README.md` § Current | The Spike 18 paragraph, three links | Removed; STEP-4 (D-5) |
| `docs/deployment-plan/spike-20/deployment-plan.md`, the line starting "**Spike 18 is open beside this one" | "**Spike 18 is open beside this one; Spike 17 closed on 2026-12-07** (" + link "Spike 18's map" → `../spike-18/deployment-plan.md` + ", " | "**Spike 18 closed on YYYY-MM-DD and Spike 17 on 2026-12-07** (" + link "Spike 18's decisions" → `../archive/spike-18/README.md#decisions` + ", " — the rest of the line stays |
| `docs/deployment-plan/spike-20/deployment-plan.md`, S20-10's **Context.** line | link "Spike 18's unsaved-work design" → `../spike-18/unsaved-work.md` + " and S18-05's plan, whose Out line said" | link "the unsaved-work rules" → `../../macos-client-patterns.md#workspace-session--place-registry-spike-4` + " and S18-05's plan (in git with #1101), whose Out line said" |
| `docs/deployment-plan/spike-19/deployment-plan.md`, the working rule "The row's key flow…" and S19-08's **Context.** line | link "`unsaved-work.md`" → `../spike-18/unsaved-work.md`, in each | link "unsaved-work rules" → `../../macos-client-patterns.md#workspace-session--place-registry-spike-4`, in each |
| `docs/deployment-plan/spike-19/deployment-plan.md`, S19-17's **Context.** line | link "`unsaved-work.md` \"The Citation composer\"" → `../spike-18/unsaved-work.md#the-citation-composer` | link "the composer bridge" → `../../macos-client-patterns.md#workspace-session--place-registry-spike-4` |
| `docs/deployment-plan/spike-19/evidence-entry-on-cards.md`, item 5 "**Clicking off closes it.**" | link "Spike 18" → `../spike-18/unsaved-work.md` | link "the unsaved-work rules" → `../../macos-client-patterns.md#workspace-session--place-registry-spike-4` |
| `docs/ideas/unsaved-work-followups.md`, the **Status:** line | "unsaved-work batch (" + link "design" → `../deployment-plan/spike-18/unsaved-work.md` + ")" | "unsaved-work batch (" + link "decisions" → `../deployment-plan/archive/spike-18/README.md#decisions` + ")" |

### Index text

§ Completed in `docs/deployment-plan/README.md` gets, as its first row, above Spike 17; the other rows keep their order:

```markdown
| [Spike 18](archive/spike-18/) | Odds and ends from the 2026-12-01 audit: one list of unsaved work behind every way of leaving, inline drafts, a page's own save patching the cache, a project that fails to open stays on choose-file, read-only originals, the cache check as a gate. |
```

## 7. Steps

**STEP-1 — Write the decisions note**
Files: `docs/deployment-plan/archive/spike-18/README.md` *(new)*. Skill: `archive-docs`.
Do: §6 Decisions note (D-1, D-2).
Check: T-5's `ls` and `wc` lines; `python3 scripts/check-plan-docs.py --links docs/deployment-plan/archive/spike-18/README.md` exits 0.

**STEP-2 — Ideas files**
Files: the seven idea files of §6 Re-home, `docs/ideas/README.md`.
Do: §6 Leftovers Re-home and the README changes (D-3).
Check: T-3. Links are compared against the base by T-1 at STEP-6.

**STEP-3 — Retarget the Spike 19 and 20 links**
Files: `docs/deployment-plan/spike-20/deployment-plan.md`, `docs/deployment-plan/spike-19/deployment-plan.md`, `docs/deployment-plan/spike-19/evidence-entry-on-cards.md`, `docs/ideas/unsaved-work-followups.md`.
Do: their §6 Retarget rows, and D-4 for any other T-2 hit outside `docs/deployment-plan/README.md`.
Check: T-2 lists only `docs/deployment-plan/README.md` hits.

**STEP-4 — The deployment-plan index**
Files: `docs/deployment-plan/README.md`.
Do: D-5; add §6 Index text.
Check: T-6.

**STEP-5 — Delete the spike folder's contents**
Files: `docs/deployment-plan/spike-18/`.
Do: `git ls-files docs/deployment-plan/spike-18 | grep -v '/prs/S18-99-close-spike-18\.' | xargs git rm -q`. Commit STEP-1 to STEP-5 (D-6) with a body in the shape of `3ab72f3`'s: the archive keeps only the note; what is deleted (28 other plans with their review and ship logs); where the follow-ups went.
Check: T-5's `find` line.

**STEP-6 — Sweep**
Files: none, unless the sweep finds a miss.
Do: run T-1 and T-2, which leave out `docs/deployment-plan/spike-18/` (this plan and its log still link the deleted map; `ship-pr` step 2 removes them and reruns T-1). Run T-7.
Check: all pass. A miss D-4 decides is fixed in its own commit; otherwise stop (§11). `ship-pr` step 2 makes the last commit (D-6).

Commits: as D-6 says, which replaces one per behavior here. T-3 to T-6 run on the working tree; T-1 reads git, so it runs only at STEP-6, after the STEP-5 commit. The subject is one full imperative sentence ending in a period. No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Script | The comparison block of `archive-docs` "Retarget", then `grep -v '^docs/deployment-plan/spike-18/'` on its output | Prints nothing | AC-2.1, D-4 |
| T-2 | Script | `rg --hidden -n '\]\([^)]*spike-18/' --glob '!.git/**' --glob '!docs/deployment-plan/spike-18/**' --glob '!docs/deployment-plan/archive/spike-18/**' .` | Every hit's target contains `archive/spike-18` | AC-2.2, D-4 |
| T-3 | Script | `rg -F -c '<Key>' <file>` for each §6 Re-home Key; `rg -F -c 'reloading sign on a revisited' docs/ideas/evidence-graph-followups.md`; `rg -F -c 'a loading sign on first open or revisit' docs/ideas/README.md` | 1 each; 0; 1 | AC-3.1, D-3 |
| T-4 | Script | `rg -F` each §6 Drop phrase in the note | Each found | AC-3.2, D-3 |
| T-5 | Script | `ls docs/deployment-plan/archive/spike-18/`; `wc -l` and `grep '^## '` on the note; after STEP-5, `find docs/deployment-plan/spike-18 -type f` | `README.md` only; 30 – 80 lines; Decisions, Refused, Leftovers; only this plan and its review log | AC-1.1, AC-1.2, AC-1.4, D-1, D-2 |
| T-6 | Script | `sed -n '/^## Current/,/^## Completed/p' docs/deployment-plan/README.md`, and the first two rows under `## Completed` | No "Spike 18" in Current; first Completed row Spike 18, second Spike 17 | AC-1.3, D-5 |
| T-7 | Script | `scripts/check-pr.sh` | D-7 | D-7 |

Must stay green: everything `scripts/check-pr.sh` runs (D-7). Most likely to break: plan-docs link checks on the edited idea files.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or check line for each
- [ ] Every T-# in §8 passes
- [ ] Gate per D-7: check-pr.sh PASS on macOS, or every step but xcode-test and swift-warnings elsewhere plus CI's macOS job green
- [ ] No Out line was implemented; no file outside §6 and D-4's hits was changed
- [ ] Sweep: T-1 and T-2 at STEP-6; `rg -n 'unsaved-work\.md|app-audit\.md' docs .agents .cursor macos` shows no link into spike-18; scripts/check-guidance-names.py passes (check-pr runs it)
- [ ] Version bump: none
- [ ] Note, Re-home blocks, README changes, Retarget rows and Index text applied as §6 says
- [ ] This plan and its review log left in place for ship-pr step 2; no Landed note, no completed.md paragraph, no map status change (archive-docs)
- [ ] PR description: what shipped, AC evidence, deviations, the drop list, and that no bar pass ran
```

## 10. Manual check

1. Open `docs/deployment-plan/README.md` on the branch in GitHub's file view. Spike 18 is the first Completed row, and its link opens the decisions note.
2. In the note, open each Live models link and each Leftovers link. Each opens.
3. Open `docs/ideas/unsaved-work-followups.md` and follow the Status line's link: it opens the note's Decisions.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A link into `spike-18/` added on `main` after the planning base | T-1 and T-2 run on the branch; D-4's forms |
| A Spike 19 or 20 PR edits a Retarget or Re-home line before this branch is cut | The anchors are checked at the base (Stop conditions); T-1 and T-2 catch a moved link |

**Stop and report if:**

- Any PR-map row other than S18-99 is not `Landed …` or `Descoped …` on the branch's base.
- A place §6 Re-home or §6 Retarget names (a heading, a sentence, a "Today" cell) does not match its file at the base.
- A symbol a Re-home block quotes no longer exists at the base (`rg` it): skip that block, leave its note row out, and list it in the PR body.
- T-1 shows a broken link that D-4 does not decide.

## 12. Open questions

None.

## 13. PR

**Title:** S18-99 — Close Spike 18 as a decisions note
**Body:** objective in one sentence; what shipped against each US; AC evidence (T-1 – T-7 output); deviations; the drop list; "No bar pass"; `Plan: docs/deployment-plan/spike-18/prs/S18-99-close-spike-18.md (deleted in this PR)`.
