# Ship log — S19-14 Move to Citation

**Plan:** [`S19-14-move-to-citation.md`](S19-14-move-to-citation.md) · **Branch:** `s19-14-move-to-citation` · **PR:** #1275
**State:** ready

## Round 0 — implement
Head `e8c591960`. lint PASS. Report deviations: T-1 asserts note/id/ref but no Identity Claim pin (pin keyed by unchanged id, no claim fixture); T-1 connection fixture is an organization membership (relationship bridge binds no Date); `EvidenceRowMenu.items(target:run:)` / `performRowMenuAction(menu:actionID:)` signatures chosen by the implementer (`Target` = `.row(observationID:)` | `.sentence`); `composerLocationForBridgeCitation` uses the first sentence row, "new cite" while the connect rule is unloaded (D-11); `beginMoveRow`/`beginMoveSentence` async, called via `Task`; `EvidenceMoveDraft` also holds `ref` and `choosesArtifact`; Citation selector empty (no placeholder copy in plan); composer test `menuRowReadsOwnPage` moved to `CitationLineDisplayTests.locatorWordsReadOwnPage` (`locatorText` deleted); S19-D6 moved to `design/archive/`; version 0.84.2 → 0.85.0. AC-1.6 dashed empty line and one-item `.pvActionMenu` / PVSelect two-line row: manual check only. No full Swift suite run after the last commit.

## Round 1 — review
Gate (beside review): PASS (no perf) at `e8c591960`. Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers: all four RUN).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1, MNT-1, SEC (outside-lens note) | CON | blocker | `moveSet` gates on `isEdgeTx` but lists `SubjectConnectionFacets`; a membership sentence names its role row first (label sort) and moves only that row | Fix now → F-1 | verified: `move.go` `if !edge { return [][]byte{named.ID} }`; `observationDisplayOrder` sorts by label; "Membership role" < "Organization" < "Person". CON's failing test carried |
| UX-1 | UX | major | Citation selector gets no focus when the Artifact's Citations load after open | Fix now → F-2 | verified: one `DispatchQueue.main.async` write in `onAppear`; loading and loaded branches are different `PVSelect`s; disabled `PVSelect` is not focusable |
| MNT-3 | MNT | minor | `Move` reads the named row twice and runs `isEdgeTx` twice | Fix now → F-1 | rides the F-1 rewrite |
| CON-2 | CON | minor | AC-1.4's Identity Claim pin has no test | Fix now → F-3 | test file this PR adds; T-1 names the pin |
| UX-3 | UX | minor | picture and sentence hints not spoken with their control | Fix now → F-4 | small, agreed (§6 VoiceOver); `EvidenceGraphRowValueForm` precedent |
| MNT-2 | MNT | minor | `PVCitationMenuRow` and `CitationLineDisplay` read `L10n.CitationComposer` keys | Fix now → F-5 | small, reversible; S19-16's composer string sweep would otherwise hit them |
| UX-2 | UX | minor | Move closes the open row, then a failed Citation read opens nothing with only a log | Rejected | D-15 sets the order (close, then read) and "opens nothing, logged, as `selectRowCitation`" |

Nits (logged): `MNT-4 = CON-3 · macos/App/Platform/FakeStore.swift:3693 · FakeUpdateObservationCall's doc comment now sits above FakeMoveObservationCall` · `MNT-5 · EvidenceGraphMoveForm.swift, CitationComposerEvidenceColumn.swift:497 · repeated PVCitationMenuRow(text:locator:) from CitationLineDisplay; a listed: convenience init` · `UX-4 · EvidenceGraphSheet.swift:184 · Cancel reuses createCancel, whose catalog comment says create-subject dialog` · `UX-5 · core/database/observations/move.go:33-35 · a target Citation deleted mid-sheet reads "That observation isn't valid."`

### Fix plan 1

**F-1 — A sentence's type row moves the whole connection** (from CON-1, MNT-1, MNT-3)
Files: `core/database/observations/move.go`, `move_test.go`; `macos/ProvenenciaTests` (the T-8 test for `beginMoveSentence`).
Failing test first: `TestMove/the type row moves the connection`: CON-1's case (`f.join(t)`, move `m.typeRow.ID` to a second Citation, expect 3 rows and `edgeA`, `edgeB`, `typeRow` all on the target). Today it returns 1 row.
Do: in `moveSet`, use one rule: list `deleteimpact.SubjectConnectionFacets` for the named row's Subject; if `named.ID` is among them, take the facets on `named.CitationID`, otherwise the row moves alone. Drop the `isEdgeTx` gate from `moveSet`. Reuse `named` for its own id instead of a second `getRowTx`, and keep one `isEdgeTx` per row, in `checkMove` (D-2's `requireSameGraph`). In the Swift T-8 (`beginMoveOpensOnTheRowsArtifact`), add a membership bridge whose first sentence row is the role row, and assert the `observationID` sent is that row's (the engine now expands it).
Check: the new subtest and `TestMove` pass; T-8 passes; scripts/lint.sh PASS.

**F-2 — The Citation selector takes focus when its list arrives** (from UX-1)
Files: `macos/App/Features/EvidenceGraph/EvidenceGraphMoveForm.swift`.
Do: replace the `onAppear` `DispatchQueue.main.async` write with `FocusClaim.claim($citationFocus, true)` (the `EvidenceGraphRowValueForm` pattern), and claim again when the open Artifact's Citations finish loading (e.g. `.onChange(of: handle?.value != nil)` or `.task(id:)` keyed on the loaded state and `draft.artifactID`). D-14 / MV-3.
Check: builds; the Move sheet's model tests pass; scripts/lint.sh PASS. The look and focus go to the manual check.

**F-3 — Test the Identity Claim pin across a move** (from CON-2)
Files: `core/database/observations/move_test.go`.
Do: in "a text row keeps its id, ref and note", create an Identity Claim with the row as evidence (reuse the existing claim fixture helpers in the observations or identityclaims tests), then after the move assert its `identity_claim_evidence` row for the id is still there.
Check: the subtest passes; scripts/lint.sh PASS.

**F-4 — VoiceOver reads the hints with their control** (from UX-3)
Files: `macos/App/Features/EvidenceGraph/EvidenceGraphMoveForm.swift`.
Do: `.accessibilityHint(Text(L10n.EvidenceGraph.movePictureHint))` on the Artifact select when `draft.moving == .picture`; `.accessibilityHint(Text(L10n.EvidenceGraph.moveSentenceHint))` on the Citation select when `.sentence`.
Check: builds; scripts/lint.sh PASS.

**F-5 — The Citation menu row owns its strings** (from MNT-2)
Files: `macos/App/Platform/L10n.swift` (or the L10n file holding `CitationComposer`), `Localizable.xcstrings`, `PVCitationMenuRow.swift`, `CitationLineDisplay.swift`, the composer files that read the three keys. Skill: `add-localized-string`.
Do: move `noTranscriptionLine`, `menuRegion` and `citationClosed` from `L10n.CitationComposer` to a `L10n.CitationMenuRow` namespace (the per-Recipe pattern, e.g. `L10n.DeleteImpact`), English unchanged; repoint every reader, the composer included. `grep -rn "CitationComposer\.\(noTranscriptionLine\|menuRegion\|citationClosed\)" macos` prints nothing after.
Check: the grep is empty; scripts/lint.sh PASS (localizable).

## Round 1 — fix
Head `1ea5b56db`. lint PASS. F-1, F-2, F-4, F-5 done (F-1's Go test red first with `rows 1`, then green; F-5's grep empty). F-1's Swift T-8 case not added: the client forwards the first sentence row and the engine expands it, so the Go subtest covers it; accepted. F-3 not done: `identity_claim_evidence` was dropped in migration `000058.sql` and nothing recreates it, so there is no Identity Claim pin on an Observation to test → **CON-2 Rejected** (premise gone; the plan's AC-1.4 / T-1 "Identity Claim pin" wording is stale, noted for the PR body as a deviation).

## Round 2 — review
Gate: none beside it (step 8 runs the full gate). Reviewers: CON (CON-1), MNT (MNT-1), UX (UX-1). Scope `e8c591960...1ea5b56db`.

CON: CON-1 **Resolved** (one rule in `moveSet`; `TestMove/the type row moves the connection` passes). Notes F-1's Swift T-8 case and F-3 missing; both settled in Round 1 — fix (accepted; premise gone). MNT: MNT-1 and MNT-3 **Resolved**; MNT-2 (F-5) **Resolved** (no old key left). UX: UX-1 **Resolved** (`FocusClaim` on appear and on list load, retry included); UX-3 (F-4) **Resolved**. No new blockers. No Fix plan 2.

## Result
Full gate PASS at `1ea5b56db` (main unmoved since the branch was cut) · open: none · follow-ups: none · to user: —

## User round 1 — quick fix
Batch: USR-1 (user, 2026-12-12). Path chosen by the user: quick fix.

| ID | Note | Decision |
| --- | --- | --- |
| USR-1 | Right-clicking a bridge card's sentence draws a ring tight around the words with no visible fill; not like a row. User chose to remove the targeted look rather than match a row (supersedes D-13) | Fixed: `EvidenceCardView` paints nothing for the targeted sentence; look is a manual check (no test) |

## User round 2 — to the map
Batch: USR-2 (user, 2026-12-12). Path chosen by the user: a quick PR later.

| ID | Note | Decision |
| --- | --- | --- |
| USR-2 | With a row's menu open, a right-click on another row only closes it; a second right-click opens the new menu | Not this PR (S19-13's shared menu path). Map row S19-34Q, `quick-pr`, Scoped |

## Cost
Plan: 5,989 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 112k |
| 1 | CON | opus | 116k |
| 1 | MNT | opus | 107k |
| 1 | UX | opus | 89k |
| 1 | SEC+PRF | opus | 66k |
| 1 | implementer (fix) | sonnet | 94k |
| 2 | CON | opus | 34k |
| 2 | MNT | opus | 43k |
| 2 | UX | opus | 32k |
| U1 | orchestrator (quick fix) | — | — |
| | **Total** | | **693k** |
