# Ship log — S20-30 Conclusion list rows drop their +N badges

**Plan:** [`S20-30-list-rows-drop-badges.md`](S20-30-list-rows-drop-badges.md) · **Branch:** `s20-30-list-rows-drop-badges` · **PR:** #1296
**State:** ready

Base: `main` @ `b81a54a`.

## Round 0 — implement
Head `601918b`. lint PASS. Report deviations: version bump 0.88.0 → 0.88.1 (plan said 0.83.1; `main` had moved); bump commit precedes the "Record S20-30 as landed" docs commit (needs the PR number); STEP-1–3 in one commit (tree does not compile between them); T-3 head computed from `eventRowAccessibility`; T-1 sets `titleSource = .name`; docs commit also archived S20-D2/S20-D5 and fixed their links. Base had moved far past the Planned `75d7dda`; Current state rows held.

## Round 1 — review
Gate (beside review): PASS (no perf). Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers: all RUN). SEC+PRF: no findings.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1, MNT-1, UX-1, UX-2 | CON, MNT, UX | minor | `placeRowAccessibility` / `organizationRowAccessibility` docs still say "Extra names … omitted" after D-3 removed `extra` | Fix now → F-1 | verified: `L10n.swift:1289`, `:1336`; signatures are `(title:chain:ref:)` / `(title:type:ref:)` |
| UX-3 | UX | minor (raised from nit) | `designSystem.badge.moreCount` comment dropped "Argument is the count." | Fix now → F-2 | verified: base comment ended "Argument is the count."; head comment does not; translator context for `%lld` |

Nits (logged): `MNT-2 / CON-2 · PersonsListView.swift:57 · wrap the PersonLifeLine doc to two lines` · `CON-3 · completed.md:5 · S20-30 paragraph does not end "Version 0.88.1." like S20-25`

### Fix plan 1
**F-1 — Drop "Extra names" from the two row-label docs** (from CON-1, MNT-1, UX-1, UX-2)
Files: `macos/App/Platform/L10n.swift`.
Failing test first: none (comment only).
Do: line 1289–1290 → "VoiceOver label for one Places row. The chain is omitted when the row has none."; line 1336–1337 → "VoiceOver label for one Organizations row. The type is omitted when the row has none."
Check: `rg -n "Extra names" macos/App/Platform/L10n.swift` prints nothing; scripts/lint.sh PASS.

**F-2 — Put "Argument is the count." back on the moreCount comment** (from UX-3)
Files: `macos/App/Platform/L10n.swift` (`badgeMoreCount`), `macos/App/Resources/Localizable.xcstrings` (`designSystem.badge.moreCount` comment). Skill: `add-localized-string`.
Failing test first: none (translator comment).
Do: append " Argument is the count." to the comment in both places, keeping them identical.
Check: the two comments match; scripts/lint.sh PASS (localizable step).

Round 2: no reviewer goes back (no Fix-now blocker or major); orchestrator reads the fix commit.

## Round 1 — fix
Head `51aa575`. lint PASS. F-1 `0dc3649`, F-2 `51aa575`.

## Round 2 — orchestrator read (no reviewers)
F-2: **Resolved** (L10n and xcstrings comments match). F-1: **Not resolved** — the two docs are right, but `0dc3649` also dropped " Argument is the count." from the `sources.graphLock.citations` comment in `L10n.swift` (~line 6630), which no finding asked for; `Localizable.xcstrings:8630` still has it, so the two comments now disagree and `scripts/lint.sh` did not catch it.

### Fix plan 2
**F-3 — Restore the `sources.graphLock.citations` comment** (from the round-2 read of F-1)
Files: `macos/App/Platform/L10n.swift`.
Failing test first: none (translator comment).
Do: put the comment back to "Hint under a locked Artifact row: how many of the graph's Citations are on the Artifact. Argument is the count.", identical to `Localizable.xcstrings:8630`.
Check: `git diff b81a54a -- macos/App/Platform/L10n.swift | grep graphLock` prints nothing; scripts/lint.sh PASS.

## Fix round 2
Head `396ab15`. lint PASS. F-3 **Resolved** (orchestrator read: the comment matches base and `Localizable.xcstrings`; the round-1 diff is now only F-1 and F-2).

## Result
`main` unchanged since the branch was cut (no merge). Full gate PASS at `396ab15` (perf included). Open: none · follow-ups: none · to user: —

## Cost
Plan: 3,311 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 148k |
| 1 | CON | opus | 74k |
| 1 | MNT | opus | 61k |
| 1 | UX | opus | 56k |
| 1 | SEC+PRF | opus | 44k |
| 1 | implementer (Fix plan 1) | sonnet | 64k |
| 2 | implementer (Fix plan 2) | sonnet | 63k |
| | **Total** | | **510k** |
