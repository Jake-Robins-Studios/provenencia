# Ship log — S20-39 A shared list's failed read is reported once

**Plan:** [`S20-39-shared-lists-read-once.md`](S20-39-shared-lists-read-once.md) · **Branch:** `s20-39-shared-lists-read-once` · **PR:** #1351
**State:** ready

## Round 0 — implement
Head `8ff2c28e4`. lint PASS. Report deviations: palette refactor on main replaced `toggleConnect`/`connectTool`, Connect gated in `isEnabled(_:)` and `handleConnectPick`; added `WorkspaceSession.hasAnswered(_ list:)` for D-3; `PropertiesModel.openCreate()` also refuses while unloaded; three previews (plan's manual check said two); graph Empty state padded `PVSpacing.gutterPage`; `listSourceTypes` now in `FakeStore.script`; version 0.99.6.

## Round 1 — review
Gate (beside review): PASS (no perf). Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers.py; none added).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| UX-1 | UX | major | Toast promises "Pages that need it say so"; Connect greys with no reason, credibility grades never say so | To user → Fix now → F-9 | user (2026-12-19): keep the toast's sentence and add a canvas notice for an unavailable Connect; credibility grades stays as is (Out line) |
| CON-1 | CON | major | T-2 / T-5 cannot see a repeated toast: `replacing:` keeps the count at one while the card is listed | Fix now → F-1 | verified: `PVToastList.add` swaps in place (PVToastList.swift:45-56) |
| MNT-1 | MNT | major | `hasAnswered(_ list:)` overload means "has value or failed", unlike `hasAnswered(_ key:)` (held through retry) | Fix now → F-2 | verified: WorkspaceSession.swift:254, 267 |
| MNT-2 | MNT | major | Third stored toast id passed back as `replacing:` | Fix now → F-3 (same-pass cleanup; supersedes the plan's Out line) | verified: CatalogCounts.swift:64, WorkspaceView.swift:124/131, WorkspaceSession.swift:781 |
| MNT-3 | MNT | major | `SourceTypePageContent.typesHandle` now unread; doc comment wrong | Fix now → F-4 | verified: only lines 40, 67 |
| MNT-4 | MNT | minor | Graph's shared lists declared twice (keys and `contentLists`) | Fix now → F-5 | file this PR changes |
| UX-2 | UX | minor | Toast and Empty state stay singular naming two lists | Fix now → F-6 | plain correctness; plural variation |
| UX-3 | UX | minor | Graph header reads "0 subjects" above the Empty state | Fix now → F-7 | small, agreed, reversible |
| UX-4 | UX | minor | Manual check step 3 unreachable in "Properties list fails" preview | Fix now (orchestrator, PR body manual check) | `promoteAllLocation()` nil with no cards |

Nits (logged): `MNT-5 · WorkspaceView.swift:778 · preview closure takes unused project dir` (rides F-8) · `MNT-6 · add-workspace-place/SKILL.md:68 · readNotice row stale` (rides F-8) · `CON-2 · spike-20/completed.md:5 · says the Connect toast no longer names the lists; it is deleted` (rides F-8) · `UX-5 · PromoteView.swift:37 · maxHeight .infinity inside ScrollView does nothing; check in manual pass`

### Fix plan 1
**F-1 — Prove a repeated failure adds no toast after the card left** (from CON-1)
Files: `macos/ProvenenciaTests/WorkspaceSessionTests.swift`, `macos/ProvenenciaTests/EvidenceGraphModelTests.swift`.
Failing test first: none (the guard exists); show the new test red with the `!heldFailure` guard in `ensureQuery` removed, then restore it.
Do: in T-2 dismiss every toast before the read that fails again, then assert `toasts.entries.isEmpty`; same shape for T-5's repeat check. Add `aRepeatedFailureAfterTheToastLeftSaysNothing` as CON-1 gives it if T-2 cannot hold it.
Check: tests pass; scripts/lint.sh PASS.

**F-2 — Rename the list overload** (from MNT-1)
Files: `WorkspaceSession.swift`, `WorkspaceSession+EvidenceGraphs.swift`, tests that call it.
Do: rename `hasAnswered(_ list: WorkspaceSharedList)` to `hasLoadedOrFailed(_:)`; doc comment says how it differs from `hasAnswered(_ key:)` (false during a retry after a failure).
Check: `grep -rn "hasAnswered(\.\|hasAnswered(\$0)" macos` prints nothing for a `WorkspaceSharedList`; lint PASS.

**F-3 — One keyed slot on `PVToastList`** (from MNT-2; supersedes the plan's Out line "One keyed slot on `PVToastList` … a quick-pr after this PR")
Files: `DesignSystem/Components/Toast/PVToastList.swift`, `Features/Catalog/CatalogCounts.swift`, `Features/Workspace/WorkspaceView.swift`, `Features/Workspace/Session/WorkspaceSession.swift`, their tests. Skill: `add-ui-component`.
Failing test first: `PVToastList` test — `add(…, key: "k")` twice while listed → one entry, same id; after dismiss, `add(…, key: "k")` → one new entry.
Do: add a `key:` (Hashable or String) parameter to `PVToastList.add` that replaces the card held under that key, as `replacing:` does today; move the three callers onto it; delete `failureToastID`, `historyIssueToastID`, `sharedFailureToastID`. Remove `replacing:` if no caller is left. Behavior unchanged.
Check: `rg -n "failureToastID|historyIssueToastID|sharedFailureToastID|replacing: .*ToastID" macos/App` prints nothing; existing CatalogCounts / WorkspaceView toast tests pass; lint PASS.

**F-4 — Drop the dead `typesHandle` from `SourceTypePageContent`** (from MNT-3)
Files: `Features/SourceTypes/SourceTypePageView.swift`.
Do: remove the parameter and its call-site argument; rewrite the struct's doc comment (the page repaints through the model). Keep `SourceTypePageModel.typesHandle`.
Check: builds; lint PASS.

**F-5 — Declare the graph's shared lists once** (from MNT-4)
Files: `Features/Workspace/Session/CatalogQueryKey.swift`.
Do: build `EvidenceGraphSnapshotKeys.properties`/`rules` from `WorkspaceSharedList.properties.key(project:)` / `.connectRules.key(project:)`; doc-comment `contentLists` as the source.
Check: graph tests pass; lint PASS.

**F-6 — Plural toast and Empty state** (from UX-2)
Files: `Platform/L10n.swift`, `Resources/Localizable.xcstrings`, callers. Skill: `add-localized-string`.
Failing test first: a test that two unloaded lists give the plural title/message (where a test reaches the L10n call; otherwise skip).
Do: pass the count; add plural variations: title "Lists this page needs have not loaded"; "Open this page again to read them again"; the toast's "A list did not load" → "Lists did not load" for two or more. The toast's second sentence stays (user, UX-1); its plural is "Pages that need them say so until they load."
Check: lint PASS (localizable).

**F-7 — Hide the graph's subject count while a list has not loaded** (from UX-3)
Files: `Features/EvidenceGraph/EvidenceGraphView.swift`, `EvidenceGraphHeader.swift`.
Do: make `subjectCount` optional and pass nil while `model.unloadedLists` is not empty; the header leaves the count out.
Check: builds; lint PASS.

**F-8 — Stale words** (from MNT-5, MNT-6, CON-2)
Do: `failingListsPreview` closure takes `(FakeStore) -> Void`; add-workspace-place SKILL.md Stale-while-revalidate row points to the shared-list paragraph; spike-20 `completed.md` says the Connect toast is gone.
Check: lint PASS.

**F-9 — Say why Connect is unavailable** (from UX-1, user's answer)
Files: `Features/EvidenceGraph/EvidenceGraphCanvasNotices.swift`, `EvidenceGraphModel+Tools.swift` if needed, `Platform/L10n.swift`, `Localizable.xcstrings`, `EvidenceGraphModelTests.swift`.
Failing test first: `EvidenceGraphModelTests` — connect rules failed, `prepare()` → the canvas notice is the new connect-rules case (warning tone).
Do: add a canvas notice case shown while `.connectRules` has not loaded, placed before `.noArtifact`, warning tone, using the existing `sharedListNotLoadedMessage` wording with the connect rules named (or one new string if that message reads wrong on a canvas). Uses the existing canvas notice view, no new chrome.
Check: test passes; lint PASS.

## Round 1 — fix
Head `4ff17603f`. lint PASS; 9 Swift suites (458 tests) PASS. F-1 to F-9 done. F-1: T-2 red with the `!heldFailure` guard removed, then green; T-5's repeat check guards the refused Edit and was not red (that path never reaches `ensureQuery`). F-3: `PVToastList.add(key:)`, `replacing:` removed. F-6: plural `%#@…@` substitutions. F-9: `.connectRulesNotLoaded` warning callout before `.noArtifact`, one new string "Connect is unavailable". UX-4 handled in the PR body's manual check.

## Round 2 — review
Gate: none beside it (step 8 runs the full gate). Reviewers: CON, MNT, UX (each had a Fix-now major). Round-1 majors: CON-1, MNT-1, MNT-2, MNT-3, UX-1 Resolved. Minors MNT-4, UX-2, UX-3 Resolved (MNT and UX reread them). No new blockers.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-7 | MNT | minor | DesignSystem README Toast row still teaches `replacing` | Fix now → F-10 | README.md:172 |
| UX-7 | UX (+CON outside-lens) | minor | `.connectRulesNotLoaded` ranks above `.noArtifact` and armed `.placing`/`.connecting`: hides the Place hint, its Cancel, and "Open the Source" | Fix now → F-11 | EvidenceGraphCanvasNotices.swift:24-26; small, agreed (a notice must not hide an armed tool's Cancel), reversible |
| UX-6 | UX (+CON outside-lens) | nit → minor | "the connect rules … read it again" / "Pages that need it": the noun is plural, the count is one | Fix now → F-12 | L10n.swift:1528; only plural noun among the five names. Call made in review: name it "the connect rules list" like the other four |

Nits (logged): `MNT-8 · CatalogCounts.swift:61, WorkspaceView.swift:123/130, WorkspaceSession.swift:777 · toast keys are literals in three files; consider one declared set`

### Fix plan 2
**F-10 — README Toast row** (from MNT-7)
Files: `macos/App/DesignSystem/README.md` (Toast row).
Do: say a caller adds under a `key`, and a card still listed under that key takes the new text and keeps its id; a key whose card has left starts a new card. Drop `replacing`.
Check: `grep -n "replacing" macos/App/DesignSystem/README.md` has no Toast hit; lint PASS.

**F-11 — Rank the connect-rules notice below an armed tool and No artifacts** (from UX-7)
Files: `Features/EvidenceGraph/EvidenceGraphCanvasNotices.swift`, `EvidenceGraphModelTests.swift`.
Failing test first: `EvidenceGraphModelTests` — connect rules failed, a Place tool armed → `canvasNotice` is the armed placing case; no Artifact cited → `.noArtifact`.
Do: move `.connectRulesNotLoaded` after `.noArtifact`, `.placing` and `.connecting` in the notice order; it shows only when none of those applies.
Check: test passes; lint PASS.

**F-12 — "the connect rules list"** (from UX-6)
Files: `Platform/L10n.swift`, `Resources/Localizable.xcstrings`, tests that assert the name.
Do: change `workspace.sharedLists.name.connectRules` to "the connect rules list" so every name is singular and the count matches the pronoun; update the asserting tests (T-3, the connect notice test, any other).
Check: tests pass; lint PASS (localizable).

## Round 2 — fix
Head `d65baaa3b`. lint PASS; EvidenceGraphModelTests and WorkspaceSessionTests PASS. F-10, F-11 (red first: `theConnectRulesNoticeYieldsToAnArmedToolAndNoArtifact`), F-12 done. Read by the orchestrator: MNT-7, UX-7, UX-6 Resolved.

## Result
origin/main already merged at `d65baaa3b`. Full gate PASS (go-perf, swift-perf ran). Open: none · follow-ups: none · to user: UX-1 (answered: keep the sentence, add the Connect notice).

## Cost
Plan: 4,540 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 282k |
| 1 | CON | opus | 93k |
| 1 | MNT | opus | 97k |
| 1 | UX | opus | 95k |
| 1 | SEC+PRF | opus | 78k |
| 1 fix | implementer | sonnet | 141k |
| 2 | CON | opus | 58k |
| 2 | MNT | opus | 57k |
| 2 | UX | opus | 53k |
| 2 fix | implementer | sonnet | 79k |
| | **Total** | | **1,286k** |
