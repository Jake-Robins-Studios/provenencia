# Ship log — S20-12 Record places come from the kind list

**Plan:** [`S20-12-record-places-kind-list.md`](S20-12-record-places-kind-list.md) · **Branch:** `s20-12-record-places-kind-list` · **PR:** #1244
**State:** ready

## Round 0 — implement
Head `39056b0e3`. Lint PASS. Report: no deviations from Decisions, Scope or Out. Implementation details: `WorkspacePresentationID` cases `.conclusionList(EvidencePrimaryKind)` / `.conclusionDetail(EvidencePrimaryKind)`; `PlaceRegistry.fixedSpecs` + per-kind specs; T-3's coverage loop folded into an exhaustive `location(for:)` helper; two empty host tests that asserted only `destinationKind` deleted. Version 0.80.1.

## Round 1 — review
Base `0726527`. Gate (beside review): PASS (no perf). Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers: all four RUN).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-1 | MNT | major | `add-workspace-place` (diagram :50, §4 :123) and `macos-client-patterns.md:81` still teach a separate "place id" and an optional presentation case | Fix now → F-1 | verified: `grep -i 'place id'` hits both lines; §4 first bullet says "if the host needs a distinct view family" |
| MNT-2 | MNT | minor | `CatalogQueryDescriptor.conclusionList(kind:list:)` takes a key kind that can disagree with its list | Fix now → F-2 | verified at `CatalogQueryRegistry.swift:111`. Fixed within D-10 (keep the `List` generic, derive the kind from `List.primaryKind`), not the reviewer's Row-only signature, which would move off D-10's named shape. Call made in review |
| MNT-3 | MNT | minor | `registryPresentationsAreKnown`'s `known.contains` loop cannot fail | Fix now → F-3 | verified: `resolve` returns `spec.presentation` from the same specs `allPresentations()` maps |
| CON-1 | CON | minor | Plan has no Landed note | Fix now → F-4 | verified: only the Status line changed |
| CON-2 | CON | nit | `.placeID` → `.presentation` substitution left duplicated `#expect` lines in `PlaceRegistryTests` | Fix now → F-3 (rides along) | verified at `PlaceRegistryTests.swift:16-17`; stale lines in a file this PR changes |
| SEC/PRF | SEC+PRF | — | No findings | — | — |
| UX | UX | — | No findings | — | — |

Nits (logged): `UX-1 · WorkspaceDestinationHost.swift:116-121 · destination accessibility ids now interpolated; no test pins them (none did before)` · `MNT-4 · PlaceRegistryTests.swift:318 · organizationsRootResolvesTheList and list half of eventsListWarmsTheSummaryRead repeat the kind loop (D-13 kept them)`

### Fix plan 1

**F-1 — The place-registry docs teach one identity** (from MNT-1)
Files: `.agents/skills/add-workspace-place/SKILL.md`, `docs/macos-client-patterns.md`.
Do: In the skill's Architecture diagram (line ~50) and the patterns-doc `PlaceRegistry` row (line ~81), change "place id, presentation" to "presentation (the place's identity)". Rewrite §4's first bullet: every new place adds its own `WorkspacePresentationID` case and a host arm; two places never share one (the duplicate check in `registryCoversEveryPresentation` fails otherwise). Keep the master–detail bullet (that is one place).
Check: `grep -rni 'place id' .agents docs/*.md .cursor/rules` prints nothing; scripts/lint.sh PASS.

**F-2 — The list descriptor takes its kind from its list** (from MNT-2)
Files: `macos/App/Features/Workspace/Session/CatalogQueryRegistry.swift` and its caller(s).
Do: Drop the `kind:` parameter from `CatalogQueryDescriptor.conclusionList(kind:list:)`; derive `kind` as `.conclusionList(List.primaryKind)` inside. Keep the `List: ConclusionListKind` generic and the `.conclusionList(let kind)` arm opening `kind.listKind` (D-10 unchanged). Update callers and any test that passes `kind:`.
Check: `CatalogQueryRegistryTests.conclusionListKeysNameTheirKind` passes; scripts/lint.sh PASS.

**F-3 — Tests assert things that can fail, once** (from MNT-3, CON-2)
Files: `macos/ProvenenciaTests/WorkspaceDestinationHostTests.swift`, `macos/ProvenenciaTests/PlaceRegistryTests.swift`.
Do: In `registryPresentationsAreKnown`, delete the `known` set and the resolve loop that checks `known.contains`; move the `allPresentations().count == 17` check into `registryCoversEveryPresentation` (in `PlaceRegistryTests` or wherever it lives) and delete the emptied test. In `PlaceRegistryTests`, delete the second of each back-to-back duplicate `#expect(… .presentation == …)` (lines near 17, 28, 33, 38, 49, 72, 90, 94, 131, 402, 473, 492).
Check: `grep -nA1 '#expect(.*presentation ==' macos/ProvenenciaTests/PlaceRegistryTests.swift` shows no line followed by an identical line; the two test files pass; scripts/lint.sh PASS.

**F-4 — Landed note** (from CON-1)
Files: `docs/deployment-plan/spike-20/prs/S20-12-record-places-kind-list.md`.
Do: Add a `**Landed:**` line under Status naming the base commit (`0726527`) and the differences: `CatalogQueryPatch.swift` changed under D-2 though no Step lists it; T-3's loop is the exhaustive `location(for:)` switch; two empty host tests deleted; F-2's signature (no `kind:` argument); F-3's test consolidation.
Check: scripts/lint.sh PASS (plan-docs).

## Round 1 — fix
Head `202fd630b`. Lint PASS. F-1–F-4 done. F-3 deleted `registryPresentationsAreKnown` whole (its `count == 17` moved into `registryCoversEveryPresentation`); 12 duplicate `#expect`s removed. MNT-2, MNT-3, CON-1, CON-2: read by the orchestrator, **Resolved**.

## Round 2 — review
Gate: none beside it (step 8 runs the full gate). Reviewers: MNT (MNT-1 was a Fix-now major). Scope `39056b0e3...202fd630b`.
MNT-1 Resolved. No findings. No Fix plan 2.

## Result
Merged `origin/main` (`06e310e22`) → head `ff3a707c6`. Full gate PASS (perf ran, PASS) · open: none · follow-ups: none · to user: —

## Cost
Plan: 4,727 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 225k |
| 1 | CON | opus | 119k |
| 1 | MNT | opus | 109k |
| 1 | UX | opus | 61k |
| 1 | SEC+PRF | opus | 78k |
| 1 | implementer (fix) | sonnet | 75k |
| 2 | MNT | opus | 38k |
| | **Total** | | **705k** |
