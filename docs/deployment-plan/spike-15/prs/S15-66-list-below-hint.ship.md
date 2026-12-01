# Ship log — S15-66 Boards flag a list field set below the Source

**Plan:** [`S15-66-list-below-hint.md`](S15-66-list-below-hint.md) · **Branch:** `s15-66-list-below-hint` · **PR:** #1062
**State:** ready

## Round 0 — implement
Head `bdc1f09bc`. Gate PASS (orchestrator run). Report deviations: version 0.62.0 → 0.63.0 (`main` was already 0.62.0, plan allows); name and icon built as `Text(name) + Text(" ") + Text(icon)`; version bump shares the view/L10n commit; map row reads `Landed #1062` like S15-23 and S15-39; S15-D35's relative links adjusted for `design/archive/`. AC-1.11 and §10 manual check not run (need the app and VoiceOver).

## Round 1 — review
Reviewers: CON, MNT, UX, SEC+PRF. Skipped: none. (route-reviewers: UX on `macos/App/**` and strings; SEC+PRF on `sourcemetadata`, `effects/registry.go`, `api/ffi/handlers/metadata.go`.)

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1 | CON | minor | Map row and plan review still link the brief's old path | Fix now → F-1 | verified: map row 185 Brief cell and `S15-66-list-below-hint.review.md:3` point at `design/S15-D35-list-below-hint.md`, moved to `design/archive/` |
| MNT-1, CON-2, CON-3 | MNT, CON | minor | New tests inserted between an existing test's doc comment and its func | Fix now → F-2 | verified: `metadata_test.go:803`, `MetadataDraftHostTests.swift:531` |
| CON-4 | CON | minor (raised from nit) | T-6 lacks "A and B in turn the only marked row" | Fix now → F-3 | plan T-6 names the B case; `listBelowShowsAtRest` covers A only |
| MNT-2 | MNT | minor (raised from nit) | `annotate` doc comment breaks mid-sentence | Fix now → F-4 | stale comment in a file this PR changes |
| UX-1 | UX | minor | Legend copy differs from the app's words ("source list citation format", lower-case "source", "cannot be read") | To user | D-8 fixes the board's copy word for word; a rewording contradicts it |
| UX-2 | UX | minor | The icon has no hover text; meaning lives in a legend that can scroll away | To user | `.help` on macOS also sets the AX help, so on the label it would speak the sentence on the name too, against AC-1.11; the board chose the legend |
| UX-3 | UX | minor | On a URL value, the link's `.help` and the list-below `.accessibilityHint` may collide | To user (manual check) | low confidence; only VoiceOver / Accessibility Inspector settles it. Added to the hand-off's manual check: flag `url` on a website-type Artifact |
| UX-4 | UX | minor | Editing the only marked row hides the legend and shifts the rows | To user | LB-5 and AC-1.10 decide the legend hides in that case |
| SEC+PRF | SEC, PRF | — | No findings | — | — |

### Fix plan 1

**F-1 — Point the two stale links at the archived brief** (from CON-1)
Files: `docs/deployment-plan/spike-15/deployment-plan.md` (S15-66 map row, Brief column), `docs/deployment-plan/spike-15/prs/S15-66-list-below-hint.review.md` (line 3).
Do: `design/S15-D35-list-below-hint.md` → `design/archive/S15-D35-list-below-hint.md` in the map row; `../design/S15-D35-list-below-hint.md` → `../design/archive/S15-D35-list-below-hint.md` in the review file.
Check: `grep -rn "design/S15-D35-list-below-hint.md" docs/deployment-plan/spike-15` prints only `archive/` paths; scripts/check-pr.sh PASS.

**F-2 — Give each test its own doc comment** (from MNT-1, CON-2, CON-3)
Files: `api/ffi/handlers/metadata_test.go`, `macos/ProvenenciaTests/MetadataDraftHostTests.swift`.
Do: move `TestMetadataBoardListBelow` above `TestMetadataBoardInherited`'s doc comment (or below that test), and `aReReadCopiesTheListFlag` likewise relative to `aReReadCopiesWhatTheEngineSettles`'s `/// T-3` comment. Give each new test a one-line comment of its own (e.g. `// TestMetadataBoardListBelow: an Artifact's own value of a field the list form reads is flagged until the Source holds it.` and `/// T-5: a re-read copies the engine's list-below flag onto every row, cleared rows included.`).
Check: each comment sits directly above the test it describes; scripts/check-pr.sh PASS.

**F-3 — Complete T-6** (from CON-4)
Files: `macos/ProvenenciaTests/MetadataBoardModelTests.swift` `listBelowShowsAtRest`.
Do: add the plan's B case: B the only marked row (A cleared or not flagged), B in edit → `showsListBelowLegend` false.
Check: the test passes; scripts/check-pr.sh PASS.

**F-4 — Reflow the `annotate` doc comment** (from MNT-2)
Files: `core/database/sourcemetadata/annotation.go:384-385`.
Do: reflow the paragraph so it does not break after "The head's own".
Check: gofmt clean; scripts/check-pr.sh PASS.

## Round 1 — fix
Head `0a6eee0e9`. Gate PASS (orchestrator run). F-1 – F-4 done, one commit each. F-3 added a case that passed on the existing code (no fail-first). The plan's own Step text (line 201) still names the brief's old path; it describes the move, left as is. Orchestrator read the fix commits: CON-1, MNT-1/CON-2/CON-3, CON-4, MNT-2 **Resolved**. No round 2: no Fix-now blocker or major in round 1.

## Result
Gate PASS · CI green · open: none · follow-ups: none · to user: UX-1, UX-2, UX-4 left as is (user, 2026-11-30); UX-3 in the manual check

## Cost
Plan: 4,464 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 183k |
| 1 | CON | opus | 79k |
| 1 | MNT | opus | 64k |
| 1 | UX | opus | 70k |
| 1 | SEC+PRF | opus | 61k |
| 1 fix | implementer | sonnet | 74k |
| | **Total** | | **531k** |
