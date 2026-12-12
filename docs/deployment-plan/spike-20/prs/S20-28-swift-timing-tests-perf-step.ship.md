# Ship log — S20-28 The Swift timing tests check time only in the perf step

**Plan:** [`S20-28-swift-timing-tests-perf-step.md`](S20-28-swift-timing-tests-perf-step.md) · **Branch:** `s20-28-swift-timing-tests-perf-step` · **PR:** #1276
**State:** ready

## Round 0 — implement
Head `42bc153dc`. Lint PASS. Report deviations: both `…PerfTests` suites carry `@Suite(.serialized)`; `PerfTest` keeps a private `milliseconds(_:)`; STEP-1 deletes the three timed merge tests, STEP-3 restores their figures on `PerfTest`; a failed `swift-build` adds `swift-perf (swift-build failed)`; T-1's 200-id case is 1 replaced / 199 dropped; STEP-8 medians from direct `test.sh swift-perf` runs. Not run by the implementer: AC-1.1 (loaded run, in the manual check), AC-4.1/4.2/4.4 (need another branch shape or Linux).

## Round 1 — review
Gate (beside review): PASS (no perf). Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers: UX and SEC+PRF on `CatalogListMerge.swift` and its tests).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1, MNT-1 | CON, MNT | blocker | `1000 formatted strings` budget still the 250 ms placeholder; comment, Landed note and PR body say 40 ms | Fix now → F-1 | verified: `L10nResolutionPerfTests.swift:14-16` at head; `7e4326a2b` touches only the merge file |
| MNT-2 | MNT | major | `perf.sh` spells the Swift "branch moved this side" rule inline beside `go_changed` | Fix now → F-2 | verified `perf.sh:51` vs `checks.sh:60-63`; same behavior D-9 names, one home for it; small, agreed, reversible |
| MNT-3 | MNT | minor | Step name and skip reason kept in four places in `perf.sh`, `*)` catch-all | Fix now → F-3 | minor in a file this PR changes |
| MNT-4 | MNT | minor | `historyLine` swallows an encode failure; Go's `record` fails the test | Fix now → F-4 | verified `Timing.swift:117-120, 191-194`; D-7 copies Go's rule |
| UX-o1 | MNT (routed from UX's Outside my lens) | minor | `needPerfFile` issue reads `": a timing test…"` with no file when no current test | Fix now → F-5 | verified `Timing.swift:171-175`; minor in a file this PR adds |

UX: no findings. SEC+PRF: no findings.

Nits (logged): `MNT-5 · TimingRuleTests.swift:85 · use PerfTest.commitEnvName / dirtyEnvName` · `MNT-6 · CatalogListMergePerfTests.swift:10 · personList(_:) could move to CatalogListMergeFixtures.swift` · `CON-2 · CatalogListMergeTests.swift:169 · AC-2.2 says 100 replaced / 100 dropped; test writes 1 / 199 (Landed note records it)`

### Fix plan 1

**F-1 — Set the strings budget from the Mac medians** (from CON-1, MNT-1)
Files: `macos/ProvenenciaTests/L10nResolutionPerfTests.swift`.
Do: `budget: .milliseconds(40)`; replace the comment with `// decided: S20-28: 2.5 x the largest of three idle Mac medians (14.8 ms), 2026-12-12` (the shape of `CatalogListMergePerfTests.swift`'s). Do not re-measure; the medians are in the PR body.
Check: `rg -n "milliseconds\(250\)|re-set from the Mac" macos/ProvenenciaTests` prints nothing; scripts/lint.sh PASS.

**F-2 — `swift_changed` beside `go_changed`** (from MNT-2)
Files: `scripts/lib/checks.sh`, `scripts/perf.sh`.
Do: add `swift_changed()` to `checks.sh` right after `go_changed`, same doc-comment style: no base → true; else `branch_files macos "$@"` lists a file. In `perf.sh` replace the inline `if [[ -z "$base" || … ]]` line with `swift_changed "${perf_scripts[@]}" && want_swift=1`.
Check: `scripts/perf.sh --base HEAD` prints the three SKIP lines and `perf: PASS`; `rg -n 'branch_files macos' scripts` hits only `checks.sh`; scripts/lint.sh PASS.

**F-3 — One entry per perf step** (from MNT-3)
Files: `scripts/perf.sh`.
Do: name each step explicitly in `wanted` (`go-perf` → `want_go`; `swift-build|swift-perf` → `want_swift`; no `*)` catch-all — an unknown step returns failure). Add `skip_reason <step>` (same explicit cases) returning today's two SKIP texts, and use it in the loop in place of the `if [[ "$step" == go-perf ]]` branch. Messages unchanged.
Check: `scripts/perf.sh --base HEAD` output unchanged (three SKIP lines with today's texts, `perf: PASS`); scripts/lint.sh PASS.

**F-4 — A history line that cannot be encoded fails the test** (from MNT-4)
Files: `macos/ProvenenciaTests/Timing.swift`.
Do: make `historyLine` `throws` (drop the `try?`/`?? Data()`); in `record`, call it inside the existing `do`/`catch` that records the issue. `TimingRuleTests.historyLineMatchesGo` already uses `try`.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/TimingRuleTests` passes; scripts/lint.sh PASS.

**F-5 — The perf-file issue names a file** (from UX outside-lens note)
Files: `macos/ProvenenciaTests/Timing.swift`.
Do: in `needPerfFile`, fall back to the passed `sourceLocation.fileID` when `Test.current` is nil (`Test.current?.sourceLocation.fileID ?? sourceLocation.fileID`).
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/TimingRuleTests` passes; scripts/lint.sh PASS.

## Round 1 — fix
Head `8dee72e35`. Lint PASS. F-1 to F-5 done (3 commits). Deviation: `TimingRuleTests.historyLineMatchesGo` did not already use `try`; added with F-4.

## Round 2 — review
Gate: none beside it (step 8 runs the full gate). Reviewers: CON (CON-1 blocker), MNT (MNT-2 major). Scope `42bc153dc...8dee72e35`.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1, MNT-1 | CON, MNT | blocker | strings budget | Resolved | `L10nResolutionPerfTests.swift:16` 40 ms, D-11 comment |
| MNT-2 | MNT | major | `swift_changed` | Resolved | `checks.sh:65-71`; `perf.sh:51` |
| MNT-3, MNT-4, UX-o1 | MNT | minor | perf steps, encode failure, file name | Resolved | read by MNT round 2 and orchestrator: `perf.sh:54-70`, `Timing.swift:117-145, 171, 191-207` |

No new findings. Nits (logged): `MNT-7 · Timing.swift:178 · record's doc comment could also say "or a line that cannot be encoded"`

## Result
Full gate PASS at `8dee72e35` (swift-build, go-perf, swift-perf all ran; branch current with `main` @ `fb337124e`) · open: none · follow-ups: none · to user: —

## Cost
Plan: 5,121 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | default | 186k |
| 1 | CON | opus | 102k |
| 1 | MNT | opus | 102k |
| 1 | UX | opus | 37k |
| 1 | SEC+PRF | opus | 59k |
| 1 | implementer (fix) | default | 76k |
| 2 | CON | opus | 30k |
| 2 | MNT | opus | 40k |
| | **Total** | | **632k** |
