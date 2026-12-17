# Ship log — S19-28 The composer becomes a page of the graph

**Plan:** [`S19-28-composer-page-of-graph.md`](S19-28-composer-page-of-graph.md) · **Branch:** `s19-28-composer-page-of-graph` · **PR:** #1302
**State:** ready

## Round 0 — implement
Head `b42cf5e3a`. lint PASS. Report deviations (all in the plan's Landed note): (1) `deleteimpact.projectListed` fills `Location.Title` only when the location has no graph (T-11); (2) graph crumb off the cards uses `showingCards()` for the composer only, Promote keeps the plain location; (3) `followingCitation` / `followCitation` deleted as dead, test became `followComposerWritesOnlyItsOwnEntry`; (4) old composer entry tests replaced, `oldHistoryOpensWithoutLegacyCode` decodes a `WorkspaceLocation`; (5) `seedEvidenceGraph` fixture added, call sites converted; (6) T-15 waits for the remounted canvas's camera; (7) new `EvidenceGraphOpenRequest` struct per D-6.

## Round 1 — review
Gate (beside review): PASS (no perf) at `b42cf5e3a`. Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers: all RUN). SEC+PRF: no findings.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1 | CON | major | Relaunch with a graph-on-Subject entry no longer selects or centres the Subject: `attachProject` commits before `connect(to:)` wires the hook, so `applyGraphLocation` never sees the restored entry | Fix now → F-1 | verified: `WorkspaceView.init` calls `attachProject` (which `apply`s `store.current`) before `connect(to:)`; `onAppear` replays only `session.apply(location:)` |
| UX-1 + MNT-3 | UX, MNT | major | `evidenceGraphIsRead` uses `read.isLoading`, so Read again after a failed first read unmounts the callout for a spinner; and it hand-lists the four keys beside `EvidenceGraphSnapshotKeys.all` | Fix now → F-2 | verified: `QueryHandle.read` returns `.loading` on a retry with no value; `reading` holds the error; `AnyQueryHandle` has no answered state |
| UX-2 | UX | major | A cold composer mount replays the graph's last Subject request, so Done centres on an old Subject instead of keeping the camera (AC-1.3) | Fix now → F-3 | verified: `applyGraphLocation`'s composer arm leaves `graphOpenRequests`; root `.onChange(..., initial: true)` replays it; `requestOpen` sets `pendingFocus`. Adds one line to D-6's composer arm — listed under Calls made in review |
| CON-2 + MNT-2 | CON, MNT | major | `docs/catalog-caches.md:65` names the deleted `followCitation`; `check-guidance-names.py` does not scan that doc | Fix now → F-4 | verified: `rg followCitation` one hit; the check's scan list omits `docs/catalog-caches.md` |
| MNT-1 | MNT | major | `followArtifact` keeps `surface:` and `adjust:` only the deleted composer call used | Fix now → F-5 | verified: one production caller, `.graph`, no `adjust` |
| CON-4 | CON | minor | A composer location change during `prepare()` is dropped, then `prepare()` writes the opening Citation into the newer entry | Fix now → F-6 | read: `follow` guards `phase != .loading`; `writeLocation` guards only cancellation |
| UX-3 | UX | minor | An identity switch still running at Done can write into the next composer entry and reload its stale Citation | Fix now → F-6 | read: nothing cancels `identitySwitch` on disappear |
| CON-3 | CON | minor | T-15's camera-kept check passes on its first poll and never makes an open request | Fix now → F-7 | read: nothing writes the camera between set and assert |
| MNT-4 | MNT | minor | `openFollowed` copies `prepare()`'s missing-Citation gate | Fix now → F-8 | identical four lines |
| MNT-5 | MNT | minor | Two graph-model tests seed positions twice | Fix now → F-8 | leftover `setQueryValue` after `seedEvidenceGraph` |
| CON-5, CON-6 | CON | nit → minor | Inaccurate lines in `docs/catalog-caches.md:66` and `add-workspace-location/SKILL.md:101`, files this PR changed | Fix now → F-4 | stale comment in a changed file |

Nits (logged): `MNT-6 · CitationComposerModel.swift:324 · openBlankCitation(on:) overloads the sync one; a distinct name reads clearer` · `MNT-7 · WorkspaceSession.swift:1059 · EvidenceGraphOpenRequest.request reads request.request` · `MNT-8 · EvidenceGraphModelTests.swift · redundant parentheses around cellsBySubject` · `UX-4 · Localizable.xcstrings citationComposer.accessibilityTitle · VoiceOver "Citation composer" vs crumb "Citations"` · `UX-5 · L10n.swift:4909 · "Back to evidence graph" capitalisation`

### Fix plan 1

**F-1 — A restored graph entry asks for its Subject** (from CON-1)
Files: `macos/App/Features/Workspace/WorkspaceNavigation.swift` (`connect(to:)`), `macos/ProvenenciaTests/WorkspaceNavigationTests.swift`.
Failing test first: `WorkspaceNavigationTests.aRestoredGraphLocationAsksForItsSubject` — the test in CON-1: attach a project whose history holds `.evidenceGraph(sourceId: "s1", graphId: "g1", subjectId: "sub-1")`, then `connect(to: session)`; expect `session.graphOpenRequest(for: "g1").subjectID == "sub-1"`.
Do: at the end of `connect(to:)`, replay the graph part of the current entry once: `session.applyGraphLocation(currentLocation, kind: .history)`. Update `connect(to:)`'s doc comment.
Check: the test passes; `WorkspaceNavigationTests` pass; scripts/lint.sh PASS.

**F-2 — The canvas read gate holds a failed first read through a retry, and reads the snapshot keys' own list** (from UX-1, MNT-3)
Files: `macos/App/Features/Workspace/Session/QueryHandle.swift` (`AnyQueryHandle`), `macos/App/Features/Workspace/Session/WorkspaceSession+EvidenceGraphs.swift` (`evidenceGraphIsRead`), T-14's test file.
Failing test first: extend T-14 — positions fail on first load, then `session.reread` the positions key while its loader is gated: `evidenceGraphIsRead(graphID:)` stays true.
Do: add `var hasAnswered: Bool { get }` to `AnyQueryHandle`, true when `reading` is not `.loading` (a value, or an error held through a retry). Rewrite `evidenceGraphIsRead` as `keys.all.allSatisfy { <erased handle for $0>?.hasAnswered == true }` using the session's existing erased-handle lookup. No list of the four keys remains in it. Leave `EvidenceGraphView.cardsPage`'s two-handle unwrap as it is.
Check: T-14 passes, including the new case; `rg "positions\?\.read\.isLoading" macos` prints nothing; scripts/lint.sh PASS.

**F-3 — A composer arrival clears the graph's Subject request** (from UX-2)
Files: `macos/App/Features/Workspace/Session/WorkspaceSession.swift` (`applyGraphLocation`), `WorkspaceNavigationTests` (T-6).
Failing test first: extend T-6 — `go` to the graph on S, then `go` to its composer: `session.graphOpenRequest(for:).subjectID == nil`, `request` count unchanged; then an `.inPlace` composer write leaves it unchanged.
Do: in the `.citationComposer` arm, after the memory write, when `kind != .inPlace` and the graph's request has a `subjectID`, set it to nil (count unchanged). Doc comment says why: a cold mount on the composer page must not replay an old Subject, so Done keeps the camera (AC-1.3).
Check: the tests pass; scripts/lint.sh PASS.

**F-4 — Cache doc and skill name the live functions; the names check reads the cache doc** (from CON-2, MNT-2, CON-5, CON-6)
Files: `docs/catalog-caches.md`, `.agents/skills/add-workspace-location/SKILL.md`, `scripts/check-guidance-names.py`.
Do: line 65 → "`WorkspaceNavigation.followArtifact` writes it on the cards, and `followComposer` writes the Citation and Artifact the composer has open". Line 66 → the request count rises at a commit that names a Subject. SKILL.md:101 → the commit hook `connect(to:)` wires calls `session.applyGraphLocation`. Add `docs/catalog-caches.md` to the check's scanned docs (list and its docstring). Fix each stale name it then reports in that doc (doc text only); a name meant as history goes in the allow file with its reason.
Check: `rg -n '\bfollowCitation\b' macos .agents .cursor docs/*.md` prints nothing; scripts/lint.sh PASS (guidance-names reads catalog-caches.md).

**F-5 — `followArtifact` drops the composer's parameters** (from MNT-1)
Files: `macos/App/Features/Workspace/WorkspaceNavigation.swift`, `EvidenceGraphCitationsModel.swift:202`, `macos/ProvenenciaTests/EvidenceGraphCitationsTests.swift` (`followArtifactWritesOnlyItsOwnEntry`).
Do: remove `adjust:` and `surface:` (always `.graph`); update the doc comment, the one caller, and the test so it no longer passes either.
Check: `rg -n "followArtifact\(.*(surface|adjust)" macos` prints nothing; the test passes; scripts/lint.sh PASS.

**F-6 — A composer's stray writes after its page moved on** (from CON-4, UX-3)
Files: `macos/App/Features/CitationComposer/CitationComposerModel.swift`, `CitationComposerView.swift`, `CitationComposerModelTests`.
Failing tests first: (a) `CitationComposerModelTests.aFollowDuringTheFirstLoadWins` — open on composer(CIT-1) with `getCitation` gated, start `prepare()`, `navigation.go(to:)` composer(CIT-2) and call `follow(location:)`, release: `navigation.currentLocation.citationId == "CIT-2"` and the model shows CIT-2. (b) `aCancelledSwitchWritesNothing` — start a gated identity switch, call the model's new cancel entry, release: the current entry is unchanged.
Do: (a) at the end of `prepare()`, if `navigation.currentLocation` is this graph's composer and names a different Citation/Artifact than the one loaded, `follow(location:)` it instead of `writeLocation()`. (b) add a model method that cancels `identitySwitch` (`LatestCall.cancel()`), called from `CitationComposerView.onDisappear`; the existing `Task.isCancelled` guards then stop the write.
Check: both tests pass; `CitationComposerModelTests` pass; scripts/lint.sh PASS.

**F-7 — T-15 proves the camera is kept after a request** (from CON-3)
Files: `macos/ProvenenciaTests/EvidenceGraphKeyRoutingHostedTests.swift`.
Do: before opening the composer, `model.requestOpen(subjectID:)` on a placed Subject, wait for `pendingFocus == nil`, then record the camera. After Done, wait until the remounted canvas reports its camera (its viewport, not the session memory's first poll) and assert it equals the recorded one. Check it would fail if `clearPendingFocus()` were not called (run once with the call commented out, then restore; do not commit that).
Check: the test passes; scripts/lint.sh PASS.

**F-8 — Small cleanups** (from MNT-4, MNT-5)
Files: `CitationComposerModel.swift`, `EvidenceGraphModelTests.swift`.
Do: pull the missing-Citation gate's four lines into one private `showMissingCitation()` used by `prepare()` and `openFollowed`; delete the two leftover `setQueryValue(.evidenceGraphPositions…)` calls at ~1827 and ~3260.
Check: `CitationComposerModelTests`, `EvidenceGraphModelTests` pass; scripts/lint.sh PASS.

## Round 1 — fix
Head `0e5e944a0`. lint PASS; targeted Swift suites (380 tests) PASS. F-1 to F-8 done; F-1, F-2, F-3, F-6(a) red first. Deviations: F-2 adds `WorkspaceSession.hasAnswered(_:)` and `FakeStore.listSubjectPositionsHold`; F-3 clears before the `artifactId` guard; F-6(a) compares the location at `prepare()`'s start, not the loaded identity (the Artifact default is a legitimate write); F-6 tests hold `listCitationsHold` (the cached list is read before `getCitation`); F-7's red check (no `clearPendingFocus()`) fails at the `pendingFocus == nil` wait, before the camera assertion. Four commits grouped by file.

## Round 2 — review
Gate: none beside it (step 8 runs the full gate). Reviewers: CON, MNT, UX (each had a Fix-now major); SEC+PRF not sent (no findings). Scope `b42cf5e3a...0e5e944a0`.

| ID | Lens | Round 1 | Status |
| --- | --- | --- | --- |
| CON-1 | CON | major | Resolved (reviewer) |
| CON-2 + MNT-2 | CON, MNT | major | Resolved (reviewer) |
| MNT-1 | MNT | major | Resolved (reviewer) |
| MNT-3 + UX-1 | MNT, UX | major | Resolved (reviewer) |
| UX-2 | UX | major | Resolved (reviewer) |
| CON-3 | CON | minor | Resolved (orchestrator read: T-15 serves a request and compares the remounted canvas's viewport) |
| CON-4, UX-3 | CON, UX | minor | Resolved (orchestrator read: `prepare()` follows a moved location; `onDisappear` cancels the switch) |
| MNT-4, MNT-5 | MNT | minor | Resolved (orchestrator read and MNT reviewer) |
| CON-5, CON-6 | CON | minor | Resolved (CON reviewer) |

New findings: none from any reviewer.

## Result
Merged `origin/main` (`2cad4e68f`, docs only). Full gate PASS at `0045a4a16` (third run: the first two skipped perf on a busy Mac, the second also lost swift-build to an Xcode build holding the build database; the user quit Xcode) · open: none · follow-ups: none · to user: none. Calls made in review: UX-2's fix adds a Subject-request clear to D-6's composer arm (F-3).

## Cost
Plan: 4,892 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 190k |
| 1 | CON | opus | 131k |
| 1 | MNT | opus | 126k |
| 1 | UX | opus | 94k |
| 1 | SEC+PRF | opus | 92k |
| 1 | implementer (fix 1) | sonnet | 163k |
| 2 | CON | opus | 62k |
| 2 | MNT | opus | 54k |
| 2 | UX | opus | 48k |
| | **Total** | | **960k** |
