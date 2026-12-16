# Ship log — S19-35 Observation links open the graph

**Plan:** [`S19-35-observation-links-open-graph.md`](S19-35-observation-links-open-graph.md) · **Branch:** `s19-35-observation-links-open-graph` · **PR:** #1295
**State:** ready

## Round 0 — implement
Head `e6ff12728`. lint PASS. Report: STEP-2's Check names `PVDeleteImpactTests`, not a suite; ran its four suites instead (in the Landed note). Version 0.87.1 → 0.88.0 in its own commit. Swift run printed one warning, "expression is 'async' but is not marked with 'await'", on a `@Test` macro expansion, untraced. AC-1.5, AC-2.2 manual only.

## Round 1 — review
Base `c5a65f050`, head `e6ff12728`. Gate (beside review): PASS (no perf). Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers RUN for all four).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-1, CON-1 (+ SEC+PRF and UX outside-lens notes) | MNT | minor | `subjectGraphLocation` inserted between `graphOfSubject` and its doc; `graphOfSubject` lost its `withState` note | Fix now → F-1 | read `FakeStore.swift:3605-3615` at head: confirmed |
| MNT-2 | MNT | minor | `TestGoneRowsNameNoGraph` copies `TestLocationsNameTheirGraph`'s `listed` closure | Fix now → F-2 | same-pass cleanup: this PR adds the copy (`impact_test.go:1137`, `:1200`, bodies identical); supersedes T-3's "own copy" line |

SEC+PRF: no findings. UX: no findings.

Nits (logged): `MNT-3 · core/database/deleteimpact/impact_test.go:1139 · re-wrap the edited comment` · `UX-1 · SourcesListNavigation.swift:53 · graph locations from Observation links carry sourceRef "" so jump-menu rows show no Source ref; plan D-1 and Out leave this out`

### Fix plan 1
**F-1 — Put `graphOfSubject`'s doc comment back on it** (from MNT-1, CON-1)
Files: `macos/App/Platform/FakeStore.swift`.
Failing test first: none (comment only).
Do: move `/// The Evidence graph a Subject is on. Call inside \`withState\`.` back above `private func graphOfSubject`. End `subjectGraphLocation(sourceID:subjectID:)`'s own doc with "Call inside `withState`.", since it calls `graphOfSubject`.
Check: each function has exactly its own doc; scripts/lint.sh PASS.

**F-2 — One `listed` helper for both location tests** (from MNT-2; supersedes the plan's T-3 "own copy of the `listed` closure")
Files: `core/database/deleteimpact/impact_test.go`.
Failing test first: none (test refactor; both tests stay green).
Do: add one package-level test helper, e.g. `func listedOne(t *testing.T, tx *sql.Tx, kind catalogmodel.Kind, id []byte, ref string) deleteimpact.Listed` (with `t.Helper()`), holding the closure's body. Call it from `TestLocationsNameTheirGraph` and `TestGoneRowsNameNoGraph`; delete both closures. Re-wrap the comment at `:1139` (MNT-3) while there. Note the superseded T-3 line in the plan's Landed note.
Check: `rg -n 'listed := func' core/database/deleteimpact` prints nothing; `scripts/test.sh go ./core/database/deleteimpact` ok; scripts/lint.sh PASS.

## Round 1 — fix
Head `d55598f2a`. lint PASS; `scripts/test.sh go ./core/database/deleteimpact` ok. F-1 done (`567eb00e1`), F-2 done (`d55598f2a`, MNT-3 re-wrapped, T-3 supersession in the Landed note).

## Round 2 — review
None sent: round 1 had no Fix-now blocker or major. Orchestrator read the fix commits: F-1 **Resolved** (each function carries its own doc, both say `withState`); F-2 **Resolved** (`rg 'listed := func' core/database/deleteimpact` empty; both tests call `listedOne`).

## Result
Full gate PASS at `d55598f2a` (origin/main unmoved at `c5a65f050`) · open: none · follow-ups: none · to user: —

## Cost
Plan: 4,090 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 149k |
| 1 | CON | opus | 84k |
| 1 | MNT | opus | 69k |
| 1 | UX | opus | 73k |
| 1 | SEC+PRF | opus | 63k |
| 1 | implementer (fix) | sonnet | 69k |
| | **Total** | | **507k** |
