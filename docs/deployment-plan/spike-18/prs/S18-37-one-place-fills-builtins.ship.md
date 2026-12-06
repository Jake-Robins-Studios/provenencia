# Ship log — S18-37 A board and its citation fill built-ins from one place

**Plan:** [`S18-37-one-place-fills-builtins.md`](S18-37-one-place-fills-builtins.md) · **Branch:** `s18-37-one-place-fills-builtins` · **PR:** #1179
**State:** ready

## Round 0 — implement
Stopped at STEP-4, gate not run. Two local commits (GetManyTx readers; `readBuiltinsTx` in `buildBoards`, T-1/T-4 pass); STEP-4 renderer move uncommitted in the working tree, builds and vets clean.

- **Stop:** `citationrender/render_test.go` "a Citation's Source is its graph's" crafts Artifact on Source B, graph on Source A, and expects "Source A: from B". Under D-3 the type read goes through the Artifact and renders "Source B: from B". "a Citation with a missing graph row has no format to render" now renders "Family Bible": the type read no longer needs the graph row. Plan does not say what happens to either test. → To user.
- **User (2026-12-06):** rewrite both. "Source is its graph's" → expects "Source B: from B", renamed to say the Source comes through the Artifact; missing graph row → still renders from the Artifact's Source. Crafted rows need no right text (working rule). Version bump 0.74.1 → 0.74.2.
- **Drift:** plan base 340ef4b, main now 6d95f9d6e; Current-state rows still hold. VERSION is 0.74.1, so STEP-5's 0.72.2 → 0.72.3 becomes 0.74.1 → 0.74.2.
- `TestRenderScale` measures 13 / 19 SELECTs, T-5's numbers; only the test's old 10 / 14 constants are pending.

Resumed after the user's call: head `e10fcf1b5`. Gate PASS (orchestrator run). Report: both tests rewritten to D-3 as decided; version 0.74.1 → 0.74.2; plan Status written as `Landed in [#1179](…)` because check-plan-docs rejects the bare form.

## Round 1 — review
Reviewers: CON, MNT, SEC+PRF. Skipped: UX (no `macos/App/**`, strings, or error codes; the pbxproj change is the version line only).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-1 | MNT | minor | "Owner, then owners above" built three times in `path.go` | Fix now → F-1 | verified: `path.go:30` and both loops in `readBuiltinsTx` each `append([]Owner{x.owner}, x.ancestors()...)` |
| MNT-2 | MNT | minor | Skill step 7 says a new level's built-in is "one line in `readBuiltinsTx`" | Fix now → F-2 | verified: `readBuiltinsTx` reads each level with a named `GetManyTx` and a per-level `switch`; plan §6 "Next adds" says so, the skill line drops it |
| CON-2 | CON | nit → minor | Plan header's **Version bump** still 0.72.2 → 0.72.3 | Fix now → F-3 | stale line in a file this PR changes; real bump is 0.74.1 → 0.74.2 |

SEC+PRF: no findings. CON: no findings beyond nits.

Nits (logged): `CON-1 · artifacts_test.go:1256 (and citations, evidencegraphs TestGetManyTx) · "no ids → no query" not asserted` · `MNT-3 · annotation.go:177 · rewrap CitationValues comment` · `MNT-4 · path.go:62-71 · map → slice → map for readBuiltinsTx` · `MNT-5 · preview.go:123 · TypeID nil guard differs from render.go` · `MNT-6 · evidencegraphs.go:679 · name the GetMany SQL in a var like the others` · `MNT-7 · owner_test.go:31 · TestOwnersAbove name vs unexported ownersAbove`

### Fix plan 1
**F-1 — One owner list per board** (from MNT-1)
Files: `core/database/sourcemetadata/annotation.go`, `core/database/sourcemetadata/path.go`.
Failing test first: none (refactor; behavior pinned by `TestReadPathsTx`, `TestCitationBoardBuiltins`, `TestBoardAgreesWithRender`).
Do: add `func (a ownerAbove) owners() []Owner` beside `ancestors()` returning the owner then its ancestors. `path()` uses it. In `readBuiltinsTx`, compute each board's `owners()` once and use it in both the collection and fill loops.
Check: `rg -n "append\(\[\]Owner\{[a-z.]*owner\}" core/database/sourcemetadata/` prints only the line inside `owners()`; scripts/check-pr.sh PASS.

**F-2 — Skill step 7 names what a new level's built-in needs** (from MNT-2)
Files: `.agents/skills/add-catalog-model/SKILL.md`.
Do: replace "a built-in it adds is one line in `readBuiltinsTx`" with: "a built-in it adds is read where its level's row is read in `readBuiltinsTx`: a new level adds its package's `GetManyTx` call and one `case` there."
Check: scripts/check-pr.sh PASS (guidance-names).

**F-3 — Plan header names the real version bump** (from CON-2)
Files: `docs/deployment-plan/spike-18/prs/S18-37-one-place-fills-builtins.md`.
Do: the **Version bump** line reads patch, 0.74.1 → 0.74.2 (STEP-5), keeping its reason.
Check: `rg -n "0\.72\.[23]" docs/deployment-plan/spike-18/prs/S18-37-one-place-fills-builtins.md` finds no header hit; scripts/check-pr.sh PASS.

## Round 1 — fix
Head `4b8aaac09`. Gate PASS (orchestrator run). F-1, F-2, F-3 done, one commit each. Read by the orchestrator: MNT-1 **Resolved** (`owners()` in `annotation.go`, computed once per board in `readBuiltinsTx`; the grep prints only that line). MNT-2 **Resolved** (skill step 7 names the `GetManyTx` call and `case`). CON-2 **Resolved** (header reads 0.74.1 → 0.74.2; STEP-5's text keeps the planned numbers, and the Landed note records the change).

## Round 2 — review
Not run: no Fix-now blocker or major in round 1.

## Result
Merged `origin/main` (d7f8235, plan docs only); gate PASS after the merge. Open: none · follow-ups: none · to user: answered (stop at STEP-4, 2026-12-06).

## Cost
Plan: 4,058 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 181k |
| 0 | implementer (resume) | sonnet | 198k |
| 1 | CON | opus | 87k |
| 1 | MNT | opus | 89k |
| 1 | SEC+PRF | opus | 75k |
| 1 | implementer (fix) | sonnet | 69k |
| | **Total** | | **697k** |
