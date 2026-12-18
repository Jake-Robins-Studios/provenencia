# Ship log — S20-35 Kinship results drop through their inputs

**Plan:** [`S20-35-kinship-inputs.md`](S20-35-kinship-inputs.md) · **Branch:** `s20-35-kinship-inputs` · **PR:** #1323
**State:** ready

## Round 0 — implement
Head `9462a9e50` (local, not pushed). Lint PASS. STEP-1–7 done, every AC has a passing test (`--verify` too). **Stopped on STEP-8:** `kinship-B` at 16,000 persons is 108.6 MB against STEP-1's 31.2 MB, 3.48×, over D-11's 3× (4,000 persons: 26.0 vs 7.6 MB, 3.40×). Key counts equal (9,907 / 39,420). Cause per the implementer: each result holds its own copy of its `InputKey`s (slice header plus two strings). STEP-9 (docs, version bump), PR and sweep not done.
Deviations: STEP-5/6 in one commit (tests confirmed red first); T-4's "other kind" world files Ann as parent of B1 rather than standing in B1; one helper builds `events`/`inputs` for both `recording.result` and `check`.

## Replan (2026-12-17)
User chose to replan around the cache's principle: a result's dependency record is the size of its outline. Plan refreshed with plan-pr and review-plan (2 rounds): kinship inputs from id and kind (own keys, not indexed), every link change moves its ends (`Set.LinkEnds`), one follow rule (`BridgeKey`) for every caller, place entries' stored inputs go. Budget 1.5×. Plan commit `a01e3bd8c`.

## Round 0 (replanned) — implement
Head `2d1fa6cd2`, PR #1323 (draft). Lint PASS; `go ./core/...` and `--verify` pass. STEP-7: `kinship-B` 43.4 MB at 16,000 persons, 1.39× (limit 1.5×); 10.5 MB at 4,000; key counts equal. T-6 shown red before the `commit.go` change.
Deviations: existing tests re-pointed to the new rule (association ids gone from inputs; `TestPlaceEntries` "remove link" now also drops the city's entry, which shares the removed link's list key; own keys not indexed); `TestComposedAnswersReusePivots` `build` commits its setup writes (pending link ends otherwise dropped everything on the first commit); `placeInputs` declares list keys for a place not found; landing docs done.

## Round 1 — review
Gate (beside review): PASS (no perf). Reviewers: CON, MNT, SEC+PRF. Skipped: UX (no `macos/App/**`, strings, or error codes).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-1 | MNT | blocker | Two reverse indexes; the general input index has no production user | Fix now → F-1 | verified: `rg "^\s+Inputs:"` finds only `pivotInputs` and `placeInputs`, both own keys; D-15 skips them, so `byInput` is test-only |
| MNT-2, PRF-1 | MNT, PRF | major | Built-from names stored three times, a map per named event | Fix now → F-2 | code read (`sources`, `builtOn map[string]map[string]bool`); +12.2 MB at Scale |
| MNT-3 | MNT | major | Commit has two sources for link ends | Fix now → F-3 | verified `commit.go:104-106` beside `set.LinkEnds`; `RunChanges` is the only production writer |
| PRF-2 | PRF | minor | A chain hit does not touch its events, so eviction takes chains in use | Fix now → F-4 | small, agreed, reversible; `hit` touches only the key |
| PRF-3 | PRF | minor | `closureSize` builds keys to count them | Fix now → F-5 | `placeInputs` is fixed-size |
| CON-1 | CON | minor | No test drops a chain through a removed relationship with nodes unloaded | Fix now → F-6 | `TestKinshipDropsThroughInputs` cases touch participation only |
| CON-2 | CON | minor (raised from nit) | "moves only its own" left in a test comment | Fix now → F-7 | the DoD sweep forbids it in `core/` |
| MNT-4 | MNT | minor | Place fill comments describe stored inputs | Fix now → F-7 | stale comment in a changed file |
| MNT-5 | MNT | minor | `pivotInputs`' relationship key names one end | Fix now → F-7 | comment; endpoints are not matched |
| MNT-6 | MNT | minor | Place rows' sizes measured with stored inputs | Fix now → F-8 | re-measured after F-2 |

Nits (logged): `CON-3 · inputs_test.go:303 · "edited" passes without LinkEnds; say so` · `MNT-7 · reader.go:396 · chain inlines event's pivot call` · `MNT-8 · reader.go:91 · check sets rec.complete, never reads it`
Outside my lens (PRF → MNT): compose chains on read and drop `BuiltFrom` — Rejected for this PR: the plan's D-1/D-8 (the user's 2026-12-16 call) settle chains as stored pieces that name events.

### Fix plan 1

**F-1 — One input mechanism: own keys only** (from MNT-1)
Files: `core/database/graphcache/cache.go`, `export_test.go`, `cache_test.go`, `inputs_test.go`, `graph.go` or `verify.go` (where `Verify` walks entries), `docs/catalog-caches.md` line 5.
Failing test first: a `TestKeyedInputs` case where an entry's `Inputs` returns `{other, b}` for key `id` → `Verify` returns an error.
Do: `Inputs` declares a value's own keys only; `Verify` fails a held value whose input `ID` is not its key. Delete `inputs`, `byInput`, `index`, `unindex`, `inputsOf`'s indexing role and `InputIndexSizeForTest`; `dropMoved` is the own-key probe alone. Move the foreign-key cases of `TestKeyedInputs` and `TestKeyedInputLinks` onto own keys or delete them. `KeyedEntry.Inputs`' comment and line 5 say an entry's inputs are its own keys and other pieces are named through `BuiltFrom`.
Check: `rg -n "byInput|InputIndexSizeForTest" core` prints nothing; `scripts/lint.sh` PASS.

**F-2 — Built-from names held once** (from MNT-2, PRF-1)
Files: `core/database/graphcache/cache.go`, `export_test.go`.
Do: drop `sources`; `unbuild` recomputes names from `kv.from(key, it.v)` (in `replace`, before `it.v = v`); `builtOn` becomes `map[string][]string` with linear removal (fan-in is an event's parents-between). `BuiltFromIndexSizeForTest` counts list lengths.
Check: `TestKeyedBuiltFrom` passes; `scripts/lint.sh` PASS.

**F-3 — One source of link ends** (from MNT-3)
Files: `core/database/graphcache/commit.go`.
Do: delete the `for _, end := range touched` append (lines 104-106); `detachAssociation` keeps its reload and roots. If any test fails with `--verify`, restore the loop instead, with a comment naming the case and a test that fails without it.
Check: `scripts/test.sh go --verify ./core/database/graphcache ./core/database/canonlinks ./core/database/conclusionsummaries ./core/database/persondetail` passes.

**F-4 — A chain hit keeps its events fresh** (from PRF-2)
Files: `core/database/graphcache/cache.go`, `cache_test.go`.
Failing test first: `TestKeyedBuiltFrom` case "hit keeps sources": cap 3, A, B built from A, C; `Get(B)`; store D → B and A held, C evicted.
Do: in `hit`, when `kv.from != nil`, touch each held name of the value before the key itself.
Check: the case passes; `scripts/lint.sh` PASS.

**F-5 — `closureSize` counts without building** (from PRF-3)
Files: `core/database/conclusionsummaries/placechains.go`, its test.
Do: `n += 1 + len(entryHops)` per reached place; a test that `closureSize(seeds) == len(closure(seeds))` on a chain of three places.
Check: `scripts/test.sh go ./core/database/conclusionsummaries` passes.

**F-6 — Relationship removal drops the chain** (from CON-1)
Files: `core/database/canonlinks/reader_test.go`.
Do: `TestKinshipDropsThroughInputs` case "relationship removed": `buildKin` returns the G–P relationship id; after `DropNodesForTest`, `Remove` + `Commit` of it → P's chain not held; `For(G)` equals the fresh world's.
Check: the case passes, with `--verify`.

**F-7 — Comments** (from CON-2, MNT-4, MNT-5)
Files: `core/database/canonlinks/reader_test.go:1234`, `core/database/conclusionsummaries/placeentries.go:162-166, 191-193`, `core/database/canonlinks/reader.go` `pivotInputs`.
Do: reword the test comment without "moves only its own"; the place comments say inputs are `placeInputs(id, hops)`, found or not; `pivotInputs` says the relationship key stands for the whole relationship list because endpoints are not matched.
Check: `rg -n "moves only its own" core` prints nothing.

**F-8 — Measure again** (from MNT-6)
Do: after F-1–F-7, `scripts/test.sh go ./core/database/promotealign -run '^$' -bench 'BenchmarkCacheSizes' -benchtime 1x -timeout 60m` in the background; update the kinship and three place rows' size cells and the plan's Landed note.
Check: `kinship-B` ≤ 46,850,772 at 16,000 persons; key counts equal.

## Round 1 — fix
Head `a6cc9b55e` (pushed). Lint PASS; `graphcache`, `canonlinks`, `conclusionsummaries`, `persondetail` pass, `--verify` too. F-1–F-8 done. F-3: the `touched` loop deleted, `--verify` green without it. F-4 shown red first; F-1's `Verify` test written after the code. F-8: `kinship-B` 35.4 MB at 16,000 persons, 1.13× (8.6 MB at 4,000); `placeEntries-B` 31.3 MB, `placeSuccessions-B` 2.4 MB, `placePages-B` reads negative (GC), written as such; key counts equal.
CON minors read by the orchestrator: CON-2, MNT-4, MNT-5 **Resolved** (`rg "moves only its own|FollowKeys|byInput" core` empty). CON-1 **Resolved**, with one gap: "relationship removed" also drops B1's event result, which reads no relationship. Cause: `buildKin` never commits its setup, so the kit's pending link ends from the setup's joins ride the case's first commit. Test-only; goes to Fix plan 2 (commit the setup, assert B1 stays held).

## Round 2 — review
Gate: none beside it (step 8 runs the full gate). Reviewers: MNT, SEC+PRF. Both Clean: MNT-1, MNT-2/PRF-1, MNT-3 **Resolved**; PRF-2, PRF-3 present. No new findings.

### Fix plan 2

**F-9 — The kinship test world commits its setup** (from CON-1's gap)
Files: `core/database/canonlinks/reader_test.go`.
Failing test first: in `TestKinshipDropsThroughInputs` "relationship removed", assert B1's event result is still held (set `onlyChain`'s case to require B1 held) → fails today.
Do: `buildKin` commits its setup writes (`w.k.Commit(w.all...)`, as `TestComposedAnswersReusePivots`' `build` does) before returning, so the kit's pending link ends do not ride a case's first commit. The "relationship removed" case asserts P's chain gone and B1 held; the other cases keep asserting both gone.
Check: `scripts/test.sh go ./core/database/canonlinks` and the same with `--verify` pass; `scripts/lint.sh` PASS.

## Round 2 — fix
Head `9f09ea4b6`. Lint PASS. F-9 done, red shown first (`B1 false, P false`). Deviation: the "relationship removed" case is skipped in verify mode, as "an event deleted alone" is: B1's result stays held with its nodes dropped, and `check` reads cached nodes only. `DropNodesForTest` is test-only, so no production path holds a result without its node. **Resolved.**

## Finish
`origin/main` moved 21 commits (docs only); merged cleanly. Full gate on the merged head (against `94c90b4e7`): lint, swift-build, go-test, go-verify, xcode-test, swift-warnings PASS; go-perf and swift-perf skipped, the Mac busy (CPU 56–66% after waiting). Not a gate failure; asked the user before running perf again.
Full gate again on the user's word, head `c44f9b1ff`: **PASS**, go-perf and swift-perf included.

## Result
Gate PASS · open: none · follow-ups: Relationships page inputs (map row, home asked at hand-off) · to user: —

## Cost
Plan: 4,850 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 170k |
| replan | plan reviewers (2 rounds) | opus / sonnet | 408k |
| 0' | implementer | sonnet | 222k |
| 1 | CON | opus | 117k |
| 1 | MNT | opus | 121k |
| 1 | SEC+PRF | opus | 106k |
| 1 | implementer (fix) | sonnet | 143k |
| 2 | MNT | opus | 57k |
| 2 | SEC+PRF | opus | 54k |
| 2 | implementer (fix) | sonnet | 81k |
| finish | orchestrator | opus | — |
