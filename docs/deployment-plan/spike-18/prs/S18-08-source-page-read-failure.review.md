# Review — S18-08 A failed Source page read shows its error and Try again

**Verdict:** Fits with changes — Ready with changes
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
- The board S18-D3 was not drawn (X-1). **Answered 2026-12-02:** the user shared the drawn board. It follows the brief except RF-3's placement: the reload notice sits at the top of the page, below the header line, across both Wide columns, not pinned in the header. The brief's RF-3, RF-5 and RF-W1, the plan's D-9, AC-2.1 and § 6 macOS now say so; the plan is `Planned`.

## Writer's own calls
- The Source page reuses the Conclusion pages' read fold, renamed `ReadPresentation` and moved to `Features/Workspace/Session/` (D-1), and one notice builder replaces five callers' hand-built notices (D-7). Both widen the PR past the Source page, so the next record page needs neither.
- The shared read copy (`readNoticeTryAgain`, `readNoticeStaleMessage`) moves from `L10n.Conclusions` to `L10n.Workspace`, re-keyed `workspace.readNotice.*`, same text (D-8).
- `.gone` shows the spinner while the page leaves, also when a write found the Source gone over shown rows (D-4), as the Conclusion page does.
- The stale notice sits above `SourcePageOverview` with `PVSpacing.space9`, the overview's row gap, `widthContentMax` at Regular and the full group at Wide (D-9, from the board).
- The failure states are checked in Xcode previews, since the app cannot make a read fail on demand (§ 10).

## Round 1

### M-1 · blocker · The Source page would decide "gone" in two places
`presentation(_:isFetching:)` and `goneNotice(reading:)` would each check `.sourceNotFound`; the Conclusion page derives the notice from the presentation alone.
**Answer:** Fixed — D-3: `presentation` is the one rule; `goneNotice(_ presentation:)` derives from its result (STEP-3, T-3).

### M-2 · major · The stale-read notice would become its third hand-built copy
Header band and section host compose the stale sentence by hand; every handle-init caller repeats `.accessibilityIdentifier(id)`.
**Answer:** Fixed — D-7, STEP-2: `PVRetryCallout.readNotice(…message:…)` and `readNotice(…refreshFailure:…)` put the id on the notice and compose the sentence; the handle init becomes `fileprivate`; the five callers in § 4 move.

### M-3 · minor · Shared record-page read copy stays in `L10n.Conclusions`
**Answer:** Fixed — D-8: both members move to `L10n.Workspace` (re-keyed in round 2, M-3 below).

### M-4 · minor · Codebase fit names the wrong preview precedent
**Answer:** Fixed — STEP-5 copies `PersonDetailNoticePreview` and `PersonSourcesPreviewData.failAfterFirstAnswer`; the file is `SourcePageNoticePreviews.swift`.

### M-5 · minor · `PageReadPresentation` is a page name for a fold sections also use
**Answer:** Fixed — the type is `ReadPresentation`.

### M-6 · nit · STEP-1's skill
**Answer:** Fixed — `add-workspace-place`.

### M-7 · nit · D-7 restated § 6 Strings
**Answer:** Fixed — the copy list lives only in § 6 Strings.

### X-1 · blocker · The board is not agreed
**Answer:** To user — status stays `Blocked — on board S18-D3`. The plan names the frames and describes each in § 6 macOS; D-9 sets the spacing where the board is silent.

### X-2 · major · The preview height
**Answer:** Fixed — STEP-5 uses 900, the board's pane height and `PersonDetailNoticePreview`'s.

### X-3 · major · The preview construction is unspecified
**Answer:** Fixed — STEP-5 names the store's fixtures, the view's init, the environments, the failure cases and the helper that fails after the first answer (the session, not the model, rereads).

### X-4 · major · T-2's `context.gone` setup
**Answer:** Fixed — T-2 names the setup (`setSourcePublicError` + `setPrivate(true)`, as the existing test does) and § 6 Edges gives `CoreInvokeError.failed(status: 1)`.

### X-5 · minor · The page key for `readAgain()`
**Answer:** Fixed — D-6: a private `workspaceKey` shared with `warmFromSession`; the handle is discarded.

### X-6 · minor · The spinner on `.gone` over shown rows
**Answer:** Fixed — D-4 states it.

### X-7 · minor · STEP-4 is open-ended
**Answer:** Declined — the Swift suite cannot run in the planning container; the Stop condition bounds it at five tests, and STEP-6 now names `#if DEBUG` fixtures too.

### X-8 · minor · The sweep's reach
**Answer:** Fixed — the DoD sweep adds `macos/App` and exempts plan and map files; `add-workspace-location` line 101 names only `leavesForSectionRoot`, which stays true.

### X-9 · minor · Doc step paths
**Answer:** Fixed — STEP-7 gives full paths, locates the skill sentence by its text, and says the README row moves under **Archived**.

### X-10 · nit · Confirmed rows
Logged.

## Round 2

Both reviewers found every round-1 answer resolved in the plan.

### M-3 (again) · minor · Old `conclusions.*` keys under `L10n.Workspace`
The catalog holds only `en`, so keeping the keys saves nothing, and every `L10n.Workspace` key starts with `workspace.`.
**Answer:** Fixed — D-8 and § 6 Strings re-key both to `workspace.readNotice.*`.

### X-5 (again) · major · The page key stays in three places
`SourcePageView.workspaceKey`, `warmFromSession` and `SourcePageContext.workspace` each build it.
**Answer:** Fixed — D-6: `SourcePageContext.workspaceKey` is the one home; STEP-3 lists the files.

### M-8 · blocker · Two guidance lines would teach the init D-7 hides
`add-workspace-place` (line 67) and `macos/App/DesignSystem/README.md` (line 182) name `PVRetryCallout(title:message:handle:id:onRetry:)`.
**Answer:** Fixed — STEP-7 rewrites both to the builders; STEP-2 rewrites the init's doc comment; the DoD sweep adds the old call and the old key prefix.

### X-1 (r2) · major · A test calls the moved stale message
`PersonDetailTests.readNoticeStaleMessageWrapsTheError`.
**Answer:** Fixed — STEP-2 lists the test file and `Localizable.xcstrings`; its check and the DoD sweep cover all of `macos`.

### X-2 (r2) · major · The preview fixture's seeds
**Answer:** Fixed — STEP-5 names every seed.

### X-3 – X-8 (r2) · minor/nit · Skill insertion point, archive links, the `sync` hooks, T-4/T-5 setup, the fixtures grep, AC-3.1's wording
**Answer:** Fixed — STEP-7 (a new paragraph; the docs lines spelled out; the three links and the moved brief's relative links), STEP-3 (the hooks stay), T-4 and T-5 (key, error and composer line), STEP-6 (a grep for preview fixtures), AC-3.1 (`sourcesByProject[projectDir]`).

## Cost
Plan: 3,985 words at round 1, 4,647 after round 2's answers, trimmed to 4,398 at the verdict (+10%): dropped table rows that repeated D-4, the init's behavior and § 8, and shortened § 1 and § 4.

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 98k |
| 1 | executability | sonnet | 67k |
| 2 | maintainability | opus | 100k |
| 2 | executability | sonnet | 72k |
