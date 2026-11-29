# Ship log — S15-40 Source page rows mark a missing citation field

**Plan:** [`S15-40-rows-mark-missing-field.md`](S15-40-rows-mark-missing-field.md) · **Branch:** `s15-40-rows-mark-missing-field` · **PR:** #1039
**State:** ready

## Round 0 — implement
Head `86bdaa95e`. Gate PASS. Report: base moved `0325db6` → `4c6f8891a` (Current state rows still hold); `main` was already 0.56.0 so the bump is 0.57.0; graph row's leading frame moved to the new wrapper; added a leading `.frame(maxWidth:)` on the mark's `PVButton` for truncation (unverified on screen; manual check 4). Stop conditions 1, 3, 4 left to manual checks 2, 4, 6.

## Round 1 — review
Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers: every reviewer RUN).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| UX-1 | UX | major | Artifact mark's VoiceOver hint "Opens its copy details" names a section the sheet labels "Artifact metadata" | To user → Fix now → F-3 (user, 2026-11-29: "Opens its metadata") | verified: `ArtifactSheet.swift:84` labels the section `artifactCopyDetailsLabel` = "Artifact metadata" (`L10n.swift:7460`); the hint string is the plan's § 6 Strings row and AC-2.2, so a change contradicts the plan |
| MNT-1 (+UX-2) | MNT | minor | Graph row builds owner, rows and opener twice (owner 4×) | Fix now → F-1 | verified: `SourcePageGraphsView.swift:100-113`; file this PR changes |

Nits (logged): `MNT-2 · SourcePageMissingMark.swift:26 · pass onOpen directly, not { onOpen() }` · `CON-1 · SourcePageMissingMark.swift:35 · trailing leading .frame not in the Landed note`

SEC+PRF: no findings. CON: no findings beyond the nit.

**UX-1 answered** (user, 2026-11-29): both marks use "Opens its metadata"; one hint key serves both rows.

### Fix plan 1
**F-1 — Build the graph row's owner, rows and opener once** (from MNT-1, UX-2)
Files: `macos/App/Features/Sources/SourcePageGraphsView.swift`.
Failing test first: none (refactor, no behavior change).
Do: at the top of `SourcePageGraphRow.body`, beside `location` and `reason`, add `let owner = MetadataOwner(level: .graph, id: graph.id)`, `let rows = model.metadataRows(for: owner)` and `let openMetadata = { model.graphs.openEdit(id: graph.id, at: .metadata) }`; pass them to both `SourcePageMissingMark` and `MetadataDetailsColumn`, as `SourcePageArtifactRow` passes its `owner`.
Check: `grep -c "MetadataOwner(level: .graph" macos/App/Features/Sources/SourcePageGraphsView.swift` prints 1 for the row; scripts/check-pr.sh PASS.

**F-2 — Landed note names the mark's leading frame** (from CON-1, nit riding along)
Files: the plan's Landed note. Do: one clause saying the mark's `PVButton` carries `.frame(maxWidth: .infinity, alignment: .leading)` for § 6's leading alignment.

**F-3 — One hint for both marks: "Opens its metadata"** (from UX-1; user, 2026-11-29)
Files: `macos/App/Platform/L10n.swift`, `macos/App/Resources/Localizable.xcstrings`, `macos/App/Features/Sources/SourcePageArtifactRow.swift`, `macos/App/Features/Sources/SourcePageGraphsView.swift` (or wherever the hints are passed), `macos/ProvenenciaTests/L10nResolutionTests.swift`, the plan, the brief `design/archive/S15-D21-rows-mark-missing-field.md`.
Failing test first: `L10nResolutionTests/missingForCitationCopy` — expect the one hint `metadataMissingForCitationHint` → "Opens its metadata" and drop the graph-hint expectation.
Do: keep `sources.page.metadataMissingForCitationHint` with defaultValue "Opens its metadata" and a comment covering both rows; delete `metadataMissingForCitationGraphHint` from `L10n.swift` and `Localizable.xcstrings`; both rows pass the one hint (if `SourcePageMissingMark` takes the hint as a parameter and both now pass the same value, drop the parameter and use the key inside the view). Update the plan's § 6 Strings table, AC-2.2, T-2 row and D-3's hint sentence, the brief's MM-7, and add to the Landed note: "UX-1 (user, 2026-11-29): one hint, 'Opens its metadata', on both rows; supersedes D-3's two hints". Leave AC/step text about which section the sheet opens at unchanged.
Check: `rg -n "metadataMissingForCitationGraphHint|Opens its copy details" macos docs/deployment-plan/spike-15` prints nothing except this ship log; `python3 scripts/check-localizable-xcstrings.py` OK; scripts/check-pr.sh PASS.

## Round 1 — fix
Head `8debce387`. Gate PASS. F-1, F-2, F-3 done. F-3 failing test first (`missingForCitationCopy` red on "Opens its metadata", then green). Deviations: `SourcePageMissingMark` drops its `hint` parameter and reads the one key itself; `completed.md` and the archived brief's hint lines also updated. MNT-1 **Resolved** (orchestrator read `SourcePageGraphsView.swift` diff: owner, rows, opener built once and shared).

## Round 2 — review
Reviewers: UX (UX-1 was the only Fix-now major). Scope `86bdaa95e...8debce387`.

UX-1 **Resolved** (both rows read "Opens its metadata"; graph-hint key gone; catalog OK, 2028 keys). UX-2 **Resolved** with MNT-1. No new findings.

## Finish
Merged `origin/main` @ `1907762aa` (docs only: S16-77 plan). Gate PASS against `1907762aa`.

## Result
Gate PASS · CI — · open: none · follow-ups: none · to user: UX-1 (answered 2026-11-29: "Opens its metadata")

## Cost
Plan: 4,670 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 125k |
| 1 | CON | opus | 58k |
| 1 | MNT | opus | 63k |
| 1 | UX | opus | 61k |
| 1 | SEC+PRF | opus | 37k |
| 1 | implementer | sonnet | 84k |
| 2 | UX | opus | 24k |
| | **Total** | | **535k** |
