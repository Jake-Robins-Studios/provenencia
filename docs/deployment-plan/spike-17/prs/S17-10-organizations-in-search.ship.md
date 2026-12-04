# Ship log — S17-10 Organizations in search

**Plan:** [`S17-10-organizations-in-search.md`](S17-10-organizations-in-search.md) · **Branch:** `s17-10-organizations-in-search` · **PR:** #1141
**State:** ready

## Round 0 — implement
Head `c9adbdc2e` (base `5e31e7646`). Report: AC-1.2 not met as worded — the query "Smith family" also matches the title "Smith", and the scorer (`core/search/fts.go`, `alternateMatch` only when reason is "other") reports reason `title`, so no "Name: Smith family" line; T-1 uses the query "family" instead (reason `name`). T-8 appends its organization hit inside `filtersSeededHitsByRequestedKinds`, not `seededStore()`. Version 0.70.2 → 0.71.0 (`main` had moved past the plan's 0.70.0). STEP-2 is its own commit; `TestMatcherByKindIsBuilt` fails at that commit only.

## Round 1 — review
Gate PASS at `c9adbdc2e`. Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers: all RUN). CON's first dispatch died before reading anything; re-dispatched fresh.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1, UX-2 | CON, UX | major | AC-1.2 and §10 step 3 promise "Name: Smith family" for the query "Smith family"; the scorer reports `title` (title token "smith" matches) and shows no match line | To user → Fix now → F-4 | User (2026-12-04): keep the scorer, the check searches "family". Contradicts AC-1.2 as written. Implementer's report says the same; `core/search/fts.go:158` runs `alternateMatch` only when reason is `other`. Options: amend AC-1.2 and step 3 to the query "family" (scorer unchanged, same rule as persons and places), or change the scorer for every kind |
| UX-1 | UX | major | A label-titled hit is drawn plain, not italic; AC-1.4 and §10 step 5 fail | Fix now → F-1 | verified: `PVSearchHitRow.title` is a `String` drawn semibold; `CatalogSearchHitPresentation.title(for:)` returns `.text` and drops `PVTitleSource.label`. `PVTitleText` already draws label italic |
| MNT-1 | MNT | major | `archive/spike-3/omnibar-search.md` (named "Authoritative behavior" by `add-searchable-kind`) still lists person, event, place hit kinds and their priority | Fix now → F-2 | verified by the skill's link; precedent `a66a849a0` (S12-15) |
| MNT-2 | MNT | minor | `writeInputs` doc comment still says "person, event or place" | Fix now → F-2 | minor in a file this PR changes |
| MNT-3 | MNT | minor | `titleValues` decodes events' `event_name` blobs that the event matcher ignores | Fix now → F-3 | small, agreed: SEC+PRF measured no cost and a damaged blob fails as other name blobs do; the reviewer's cheapest option, a comment on the event entry, makes the unread `cached` explicit |

Nits (logged): `MNT-4 · core/database/searchindex/handles.go:796 · person/event/place matchers could read through RowOf like organization` · `MNT-5 · core/database/autoreconciler/autoreconciler_test.go:1210 · handleDocs filters kind IN ('person','event','place')` · `UX-3 · Localizable.xcstrings workspace.omnibar.placeholder · names neither events nor organizations` · `CON-2 · core/search/registry.go:852 · init doc comment wider than its neighbours`

SEC+PRF: clean.

### Fix plan 1
**F-1 — Draw a search hit's title through its title source** (from UX-1)
Files: `macos/App/DesignSystem/Components/SearchHitRow/PVSearchHitRow.swift`, `macos/App/Features/Catalog/Search/CatalogSearchHitPresentation.swift`, `macos/App/Features/Catalog/Search/CatalogSearchHitRow.swift`, their tests under `macos/ProvenenciaTests`. Skill: `add-ui-component`, `add-swift-test`.
Failing test first: a `CatalogSearchHitPresentation` test that a hit whose summary's title source is the research label returns `PVTitleSource.label("the Brown household")`, and a name-titled hit returns `.name(…)`; and that the accessibility label reads `spokenText`.
Do: `PVSearchHitRow` takes `title: PVTitleSource` and draws it with the existing `PVTitleText` at the row's current size and weight, one line, tail truncation (no new layout). `CatalogSearchHitPresentation` returns `ConclusionSummaryDisplay.titleSource(summary, style: .sorted, orders:)`, falling back to `.name(hit.title)` for a hit with no summary (sources, files, others). The accessibility label uses `spokenText`. Update the two previews. This changes labelled persons, events and places in search too, matching their lists.
Check: the test passes; scripts/check-pr.sh PASS.

**F-2 — Docs and comments that still list three kinds** (from MNT-1, MNT-2)
Files: `docs/deployment-plan/archive/spike-3/omnibar-search.md` (lines ~75, 116, 149, 238, 239), `core/database/searchindex/inputs.go:36-38`.
Do: add Organization (`ORG-…`) to the Conclusion-hit rows and answers; priority lists read "persons, events, places and organizations, sources, then everything else" as `core/search/registry.go` orders them. `writeInputs` comment: "the composed keys of a primary-kind handle that is not merged".
Check: `rg -n -i "person, event(,)? (and|or) place|persons, events, places, sources" docs/deployment-plan/archive/spike-3/omnibar-search.md core/database/searchindex` prints nothing.

**F-3 — Say the event matcher leaves `cached` unread** (from MNT-3)
Files: `core/database/searchindex/handles.go` (event entry of `matcherByKind`).
Do: one comment line: events' alternate names are not match text (plan Out line), so `cached` is unread.
Check: scripts/check-pr.sh PASS.

**F-4 — AC-1.2 and manual-check step 3 search "family"** (from CON-1, UX-2; user, 2026-12-04)
Files: `docs/deployment-plan/spike-17/prs/S17-10-organizations-in-search.md` (AC-1.2 row, T-1 row, §10 step 3, Landed note).
Do: the query becomes "family" and the expected hit reads "Name: Smith family"; the scorer is unchanged. Say in the Landed note that the AC changed with the user's approval.
Check: `python3 scripts/check-plan-docs.py` on the plan passes.

Later PR: S17-19's map scope entry now notes that its omnibar italic check relies on F-1 (written by the orchestrator, `deployment-plan.md` S17-19 **Context**).
Follow-up (ask the user at finish): show the alternate-name match line whenever the alternate covers more query tokens than the title (UX-2), a scorer change for every kind.

## Round 1 — fix
Head `bfb359620`. F-1 to F-4 done. F-1: `title(for:)` kept as a wrapper over `titleSource(for:).text` for `PromoteView`'s combo-box label; the new test could not compile before the fix, so no separate red run. F-2: the check regex still prints `core/database/searchindex/searchindex.go:32`, the schema-version 6 history note, left as history. F-4 also moved T-1's query to "family"; T-6 keeps "Smith family" (asserts no reason). `completed.md` notes the italic search title.

## Round 2 — review
Gate PASS at `bfb359620`. Reviewers: CON, MNT, UX (each had a Fix-now major). Scope `c9adbdc2e...bfb359620`. Main had not moved (no merge needed).
CON-1 Resolved (AC-1.2, T-1, step 3 and Landed note search "family"). UX-1 Resolved (`PVSearchHitRow` draws `PVTitleText`; label italic; VoiceOver reads `spokenText`). UX-2 Resolved with CON-1. MNT-1 Resolved; MNT-2, MNT-3 Resolved (read by MNT and the orchestrator). No new findings.

Nits (logged): `MNT-6 · PVSearchHitRow.swift:100 · second preview draws a source type as .label (italic); the app draws it as .name` · `MNT-7 · PVSearchHitRow.swift:43-44 · emphasized: true and .semibold both set the weight` · `MNT-8 · PVTitleText.swift:4 · PVTitleSource doc names only Persons, Events and Places`

## Result
Gate PASS · open: none · follow-ups: none (UX-2 dropped by the user, 2026-12-04) · to user: — (CON-1 answered 2026-12-04)

## User round 1 — quick fix
Batch: USR-1, USR-2, USR-3 (user, 2026-12-04). Path chosen by the user: quick fix.

| ID | Note | Decision |
| --- | --- | --- |
| USR-1 | "Smith household" should find the household: an organization's type is searchable | Fixed in `e84b2de7e` (type term as hidden match text; `ProjectionVersion` 15) |
| USR-2 | An event's type should be searchable when a recorded name or research label titles it | Fixed in `bdc94e459` |
| USR-3 | Typing "person", "event", "place" or "organization" should lift that kind, not filter (a filter would drop hits whose text holds the word) | Fixed in `f4eef606b` (kind word as hidden match text in `handleDocument`); docs `cb8df19c2` |

Tests: `TestHandleSearchFindsTheType`, `TestHandleSearchReadsTheKindWord`, each red without its change. The first draft of the kind-word rank check passed without the change (`refsOf` sorts, and persons already outrank on "Smith person"); rewritten to "Smith organization" over a person and an organization both titled "Smith", red without the change.
Gate PASS at `cb8df19c2`.

Follow-ups: place type searchable — dropped by the user (2026-12-04; places have no type yet). UX-2's match-line change — dropped by the user (2026-12-04).

## User round 2 — quick fix
Batch: USR-4 (user, 2026-12-04). Path chosen by the user: quick fix.

| ID | Note | Decision |
| --- | --- | --- |
| USR-4 | "Robins org" listed a household with no "Robins" above Robins people; a kind word should only float its kind within the real matches | Fixed in `05bfd0a5c`. Cause: every ref's prefix was FTS text, so "org" matched every `ORG-` ref at the ref weight (12, over the title's 10), and the USR-3 kind word was document text. Now the FTS ref columns and the scorer read a ref's token alone (`searchindex.RefMatchText`); whole and partial refs keep the ref path. The kind word left the documents: `KindSpec.Words` ("person", "people", "event", "place", "organization", "org", or a start at least four letters long), beside another word, sorts the kind's hits first (`namedKinds`, `sortHits`); alone it is only text. `ProjectionVersion` 16. Tests: `TestHandleSearchSkipsTheRefPrefix`, `TestHandleSearchReadsTheKindWord` (rewritten) |

Gate at `05bfd0a5c`: FAIL in `SourcesOutlineHostedTests.theTablesOwnSelectionBecomesTheAnchor` (its harness timed out loading the table rows under the full gate; the suite passed alone in 6.8s; no Swift in the commit). The user chose to delete the test (Sources list to be reworked; gap accepted): `84db420d9`. Gate PASS at `84db420d9`.

## User round 3 — quick fix
Batch: USR-5 (user, 2026-12-04). Path chosen by the user: quick fix.

| ID | Note | Decision |
| --- | --- | --- |
| USR-5 | "Robins org" listed the URL metadata field (its description holds "example.org") above Robins sources | Fixed in `691a78618`: a kind word beside another word leaves the text tokens (`readKindWords`), so it only sorts its kind first. The URL field outranked the sources through BM25's rarity and short-field factors; the user dropped word rarity from ranking and kept shortness: mapped as S17-20 (`07c5b2d20`), not this PR |

Gate PASS at `07c5b2d20`.

## Cost
Plan: 4,231 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 185k |
| 1 | CON (died before reading) | opus | 15k |
| 1 | CON | opus | 90k |
| 1 | MNT | opus | 86k |
| 1 | UX | opus | 64k |
| 1 | SEC+PRF | opus | 63k |
| 1-fix | implementer | sonnet | 100k |
| 2 | CON | opus | 41k |
| 2 | MNT | opus | 44k |
| 2 | UX | opus | 39k |
| U1 | orchestrator (quick fix) | — | — |
| U2 | orchestrator (quick fix) | — | — |
| U3 | orchestrator (quick fix) | — | — |
| | **Total** | | **727k** |
