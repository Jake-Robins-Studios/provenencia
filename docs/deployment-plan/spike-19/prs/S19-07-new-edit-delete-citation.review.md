# Review — S19-07 New, Edit and Delete Citation from the control

**Verdict:** Fits with changes — Ready with changes (round 2 blockers fixed)
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (opus); round 2 one combined reviewer (opus)

## To user
- **The board.** Agreed 2026-12-10; its corner (bottom-right) is overridden by the app's top-right from S19-06's manual check. Plan Planned.
- Answered 2026-12-10: (A) the selection becomes location state in this PR, the session the only holder; (B) Edit and Delete live on each Citation row's right-click menu and act on the row clicked (user, 2026-12-10, correcting an earlier ⋯-menu reading of "the Source page's menu"; R2-3's disabled-button fix fell away with the button); (C) the graph form's link may open a blank Citation until S19-31Q; no map reorder (S19-28 first would delay bar 2 behind S19-16 and S19-30).

## Writer's own calls
- Right-click does not select; Edit lets the composer's location select the Citation (D-3), so no select-first code.
- One composer view key for Add property, Edit and New on the same Subject (D-5): switching Citation never remounts.
- The count is a muted mono caption, not a Badge (D-11).
- Reconciler and delete-impact links with no Subject also save back to the graph and read "Citations" in the crumb.

## Round 1
Executability (Not ready) and maintainability (Reshape), summarized:
- X-1 `.pvRightClickMenu` has no sections — **Fixed**: a flat `.pvRightClickMenu` per row, no sections (user, 2026-12-10).
- X-2 Current state misnamed the subjectless `.edit` source — **Fixed**: reconciler and delete-impact links.
- X-3 Edit then an Artifact switch left a location matching no place — **Fixed**: an Artifact-only location is the new-Citation entry (D-1).
- X-4 STEP-2 tests needed STEP-3 — **Fixed**: steps reordered around the hook.
- X-5 / M-8 a model save method — **Fixed**: `CitationComposerModel.saveCitation()` (D-6).
- X-6 T-11 tested a view closure — **Fixed**: actions on `EvidenceGraphModel` (D-9).
- X-7 split STEP-5 — **Fixed**.
- X-8 `loadCitation` order — **Fixed** by D-2's single hook on `citationID`.
- X-9 `selecting` signature — **Fixed**.
- X-10 navigation tests and the persisted kind — **Fixed**: `WorkspaceNavigationTests` T-3/T-4; no persisted kind.
- X-11 count path — **Fixed**: `ListedText` (D-11).
- X-12 delete title twice — **Fixed** (one home in §6 macOS).
- X-13 the graph form's link — **Fixed**: opens a blank Citation (user C), S19-31Q follows.
- X-14, X-15 nits — **Fixed** (AC-1.6: Back after a new save reopens it).
- M-1 location as truth now — **Fixed** (user A): D-2, D-3, D-5.
- M-2 session the only holder — **Fixed**: D-4.
- M-3 menu items as a pure function — **Fixed**: `CitationsMenu.items` as `SourcePageMenu`.
- M-4 no persisted `newCitation` — **Fixed**: D-1.
- M-5 model methods — **Fixed**: D-9.
- M-6 count in `ListedText`, caption — **Fixed**: D-11.
- M-7 typed delete kind — **Fixed**: D-10.
- M-9 Edit's location carries no ref — **Fixed**: D-7.

## Round 2
- R2-1 · blocker · `goAfterSave` page compare fails after a create rewrites the entry — **Fixed**: D-6 builds the expected page; risk row; T-11 create case.
- R2-2 · blocker · parse order changes an entry's kind and key when the Citation is written (Connect, pencil, bridge new-cite) — **Fixed**: D-5 parses Connect first and gives every non-Connect entry one key; T-6 extended.
- R2-3 · should-fix · ⋯ enabled while loading — **Fixed**: `hasSelection` needs a ready list; T-12, T-13.
- R2-4 · should-fix · STEP-6 called a method STEP-7 made; missing `EvidenceGraphModel.swift` — **Fixed**.
- R2-5 · should-fix · Artifact-only composer location ignored — **Fixed**: D-3 applies `showing`; T-3.
- R2-6 · should-fix · delete title source — **Fixed**: label from `ListedText`, else `untitledCitation`; T-15.
- R2-7 · nit · wrong file for the `selectedArtifactID` setter — **Fixed**.
- R2-8 · nit · T-8 under the wrong step — **Fixed**.
- R2-9 · nit · crumb change reaches other links — **Fixed**: Reach row.

## Cost
Plan: 3,757 words at round 1, 4,698 at the verdict.

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | — |
| 1 | executability | opus | — |
| 2 | combined | opus | 150k |
