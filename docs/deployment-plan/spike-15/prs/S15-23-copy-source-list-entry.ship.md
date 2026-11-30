# Ship log — S15-23 The Source page copies its source-list entry

**Plan:** [`S15-23-copy-source-list-entry.md`](S15-23-copy-source-list-entry.md) · **Branch:** `s15-23-copy-source-list-entry` · **PR:** #1060
**State:** ready

Base: `main` @ `55f67210b`.

## Round 0 — implement
Head `291a6aa45`. Gate PASS (orchestrator run). Report deviations: Swift field is `hasListFormat_p` (protobuf `has` collision); `main` moved `0988172`→`55f67210b` with no Current-state row changed; version 0.61.0 → 0.62.0; page suites keep their own extras after `makeSourcePageStore`; S15-D19 moved to `design/archive/`.

## Round 1 — review
Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers: all RUN).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| SEC-1 | SEC | major | Every Source type read loads the whole stored `citation_list` unbounded | Fix now → F-1 | verified: `sourcetypes.columns` reads `COALESCE(citation_list,'')` with no bound; `deleteimpact.formatText` already bounds the same column. Crafted-catalog-only cost: one cap, the existing rule (memory: caps for adversarial-only costs). Same-pass cleanup: the bound moves to one shared helper |
| MNT-1 | MNT | major | Seven `SourcePageModel` inits still built by hand beside the new fixture | Fix now → F-2 | verified: `git grep "SourcePageModel(" macos/ProvenenciaTests` lists 6 in `SourcePageModelTests` + 1 in `SourceMoveModelTests`. Same-pass cleanup |
| UX-1 | UX | minor | ⋮ menu opens at kit 180pt; "Building source-list entry…" truncates | Fix now → F-3 | board SL-1 says 220pt; measured 166.6pt title vs 148pt room. Small, agreed (board), reversible |
| UX-2 | UX | minor | Row change while open drops the arrow-key highlight (also MNT outside-lens note) | Fix now → F-4 | verified: `PVActionMenu.swift:110-112` reseeds to `.opened` with `activeIndex -1`. Code this PR adds |
| MNT-2 | MNT | minor | `PVActionMenu.swift` header still says the keyboard seeds only on open | Fix now → F-4 | stale comment in a file this PR changes |
| CON-1 | CON | minor | Archived S15-D19 brief has three broken relative links | Fix now → F-5 | reviewer resolved every link; docs file this PR moves |

Nits (logged): `MNT-3 · L10n.swift:6528 · menu keys mix two naming orders` · `MNT-4 · PVActionMenu.swift:107 · two seeders each compute keyboard(items)` · `MNT-5 · SourceListEntryTests.swift:20 · Writes recorder repeats PVClipboardButtonTests.Pasteboard` · `CON-2 · archive/S15-D19…md:8 · Review link text still reads ../prs/` · `CON-3 · SourceListEntryTests copiesTheRenderedEntry · check the italic run's text is the title`

### Fix plan 1

**F-1 — Bound the stored list format on every Source type read** (from SEC-1)
Files: `core/database/sqlin.go` (or beside `Columns`), `core/database/sourcetypes/sourcetypes.go`, `core/database/deleteimpact/formatrefs.go`, `core/database/sourcetypes/sourcetypes_test.go`. Skill: `add-catalog-query`.
Failing test first: `TestHasListFormat` gains a row — a non-blank `citation_list` longer than `citationformat.MaxFormatBytes` gives `HasListFormat == false`.
Do: one shared SQL helper for "a text column read as NULL past N bytes", e.g. `database.BoundedText(column string, maxBytes int) string` → `CASE WHEN length(CAST(col AS BLOB)) <= <maxBytes> THEN col END` with the limit inlined (no bind; `columns` takes none). `sourcetypes.columns` reads `citation_list` through it with `citationformat.MaxFormatBytes` (build that column outside `database.Columns`'s single `%s` substitution if needed). Move `deleteimpact.formatText` onto the same helper and drop its `MaxFormatBytes` bind arguments from both queries (keep its comment's reason). Leave `StoredFormatsTx` as is: the formats editor needs the too-long text to report `CodeTooLong`.
Check: `grep -rn "length(CAST(" core` prints only the helper. `go test ./core/database/...` passes; scripts/check-pr.sh PASS.

**F-2 — Move every hand-built Source page model onto the fixture** (from MNT-1)
Files: `macos/ProvenenciaTests/SourcePageModelTests.swift`, `macos/ProvenenciaTests/SourceMoveModelTests.swift`. Skill: `add-swift-test`.
Do: replace the six `SourcePageModel(` inits in `SourcePageModelTests` (lines ~610, 710, 1175, 1791, 1913, 1953) with `makeModel(store: store, session: session)` (or `makeSourcePageModel(...)` where a test needs a different source id), and `SourceMoveModelTests.pageModel` with `makeSourcePageModel(store:projectDir:sourceID:session:)`. Drop any `userID` that becomes unused.
Check: `grep -rn "SourcePageModel(" macos/ProvenenciaTests` prints only `SourcePageFixtures.swift`. scripts/check-pr.sh PASS.

**F-3 — Open the Source menu at the board's 220pt** (from UX-1)
Files: `macos/App/DesignSystem/Components/ContextMenu/PVMenuButton.swift` (wherever `PVMenuButton` lives), `PVActionMenu.swift`, `macos/App/Features/Sources/SourcePageIdentityHeader.swift`. Skill: `add-ui-component`.
Do: add `width: CGFloat = PVContextMenuPanel.defaultWidth` to `PVMenuButton` and pass it through `.pvActionMenu` → `PVActionMenuModifier` → `PVContextMenuPanel(width:)`; `PVMenuButton.menuOrigin`'s `panelWidth` uses the same value. `SourcePageIdentityHeader` passes `width: 220`. Every other caller keeps the default.
Check: existing `PVContextMenuTests` pass; scripts/check-pr.sh PASS.

**F-4 — Keep the arrow-key highlight when the rows change while open** (from UX-2, MNT-2)
Files: `macos/App/DesignSystem/Components/ContextMenu/PVActionMenu.swift`, `macos/ProvenenciaTests/PVContextMenuTests.swift`.
Failing test first: extend `actionMenuKeyboardFollowsRowChanges` (or a sibling kit test) — highlight on row 1, rows change from "Building…" (disabled) to "Copy source-list entry" (enabled); the reseeded keyboard keeps `activeIndex == 1`. Put the merge in a small pure function on `PVActionMenuItem` / `PVContextMenuKeyboard` so the test reaches it.
Do: on the rows-changed seed, keep the current `activeIndex` when it is in range of the new keyboard and not in its `disabledRows`; else the new keyboard's -1. Update the file header line 10 to "its seed on open and when its rows change while open".
Check: the test passes; scripts/check-pr.sh PASS.

**F-5 — Fix the archived brief's links** (from CON-1, nit CON-2)
Files: `docs/deployment-plan/spike-15/design/archive/S15-D19-copy-source-list-entry.md`.
Do: `archive/S15-D1-source-page.md` → `S15-D1-source-page.md`; `archive/S15-D22-value-mark-control.md` → `S15-D22-value-mark-control.md`; `../../../macos-client-patterns.md` → `../../../../macos-client-patterns.md`; make the Review link's visible text match its target.
Check: every relative link in the file resolves from `design/archive/`.

## Round 1 — fix
Head `bf7c3bb69`. Gate PASS (orchestrator run). F-1 to F-5 done. Deviations: F-1 test is a sibling `TestHasListFormatTooLong` (the table runs `Parse`, which refuses the over-long text); helper is `database.BoundedText` in `sqlin.go`, and `database.Columns` now substitutes every `%s`; F-3 `menuOrigin` gained `panelWidth` with the old default; F-4 merge is `PVActionMenuItem.keyboard(_:keeping:)`.
Minors read by the orchestrator: UX-1 **Resolved** (`width: 220` passed through `PVMenuButton` → `.pvActionMenu` → panel and `menuOrigin`); UX-2 **Resolved** (`keyboard(_:keeping:)` keeps an in-range enabled highlight); MNT-2 **Resolved** (header updated); CON-1 **Resolved** (three links now resolve from `design/archive/`).

## Round 2 — review
Reviewers: MNT (MNT-1 major), SEC+PRF (SEC-1 major). Scope `291a6aa45...bf7c3bb69`.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-1 | MNT | major | (round 1) | Resolved | only `SourcePageFixtures.swift:32` inits `SourcePageModel` |
| SEC-1 | SEC | major | (round 1) | Resolved | `columns` reads `citation_list` through `database.BoundedText`; `grep "length(CAST(" core` → helper only |

No new findings from either reviewer.

## Result
Gate PASS at `bf7c3bb69` · `main` unmoved since base · CI green (test, localizable) · open: none · follow-ups: none · to user: —

## Cost
Plan: 4,538 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 195k |
| 1 | CON | opus | 95k |
| 1 | MNT | opus | 81k |
| 1 | UX | opus | 95k |
| 1 | SEC+PRF | opus | 77k |
| 1 | implementer (fix) | sonnet | 104k |
| 2 | MNT | opus | 42k |
| 2 | SEC+PRF | opus | 40k |
| | **Total** | | **729k** |
