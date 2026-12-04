# Ship log — S17-20 Search ranks without word rarity

**Plan:** [`S17-20-search-without-word-rarity.md`](S17-20-search-without-word-rarity.md) · **Branch:** `s17-20-search-without-word-rarity` · **PR:** #1145
**State:** ready (user round 1 done)

Base: `main` @ `98d2bc0` (S18-21Q landed since planning; it also changes `FTSSearcher.Search`, plan's map note says the second to land rebases).

## Round 0 — implement
Head `98d2bc0` (branch created, no commits, nothing pushed, no PR). Gate not run.

**Stopped on** §11: "T-1 or T-3 passes on `main`'s code". Base check: Current state rows still hold at `98d2bc0` (S18-21Q added only the query cap); version bump is now 0.71.2 → 0.71.3, not 0.71.1.
- T-3 red as planned: organization "Jones" (other name "Robins Farm", score 8.77) ranks above person "Robins" (title, 16.79) for "Robins org".
- T-1 green on `main`: AC-1.1's fixture exactly ("Robins family letters 0..9" + "Quiet title" with description "mentions Ilminster only here"; query "Robins Ilminster") puts the ten Robins Sources at 0–9 and "Quiet title" at 10. Probe scores: each Robins Source 6.82 vs Quiet title 6.81; with 20 unrelated filler Sources, 18.71 vs 8.67. §4's "measured with a throwaway probe" claim does not reproduce.
- Implementer's read: the user's defect needs a corpus where the second word is much rarer than the first with a weighted description/note match, likely a different shape than AC-1.1.
Taken to the user: the plan's T-1 / AC-1.1 needs fixing in `plan-pr`. The user chose plan-pr (2026-12-04).

**Plan refresh** (`6660313`, on this branch): a probe showed the ten-Source fixture ties within 0.01 on `main` (6.84 / 6.83), so its order is a coin flip; AC-1.1 and T-1 now use thirty Robins Sources ("Quiet title" first on `main`, 8.87 / 5.45). Version line 0.71.3. Logged in the review log's Refresh section.

## Round 0 — implement (second run)

Head `fed19fe04`. Gate PASS (orchestrator run). Report deviations: STEP-5's `main` probe ran by checking out `666031333 -- core` on the branch, not a worktree (classifier denied it; memory: ask before worktrees); STEP-4 tests are their own commit; trailing-space docs commit; `roleOf` (§6) not added, fields read `Role` directly; `mergeFTS` overwrites the row across AND/OR passes; `mergeTrigramCandidates` skips kinds with no spec. T-1 and T-3 shown red on `main`.

## Round 1 — review
Reviewers: CON, MNT, SEC+PRF. Skipped: UX (no `macos/App/**`, strings, or error codes).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| PRF-1 | PRF | major | Every FTS candidate builds a collation key; allocations per search double | Fix now → F-1 | verified: `fts.go:214` builds `TitleListKey` for every `byKey` row before `sortHits` and the `limit` cut; `TitleListKey` allocates a `collate.Buffer` per call (`order.go:44-51`). Reviewer's probe: 4.70 → 9.56 MB/op at N=1000, 19.6 → 39.2 MB at N=4000 |
| MNT-1 | MNT | major | Ref-path hits run `matchFields` for nothing; `matchTokens` fallback is dead and its comment false | Fix now → F-2 | verified: `fts.go:149-175`, `d.fromRef` overwrites `m`, `reason`, `snippet`; `tokenize` already lowercases and `readKindWords` returns the input when no text word is left |
| CON-1 | CON | minor | Equal-rank, equal-label hits with no ref (source types, fields) keep map order | Fix now → F-3 | verified: `sortHits` ends on `titleKey.Less`; `ReprojectSourceType`/`ReprojectMetadataField` set no `DisplayRef`; labels not unique (`000005.sql` `UNIQUE (key, origin)`). Not a regression; the plan's "ref makes ties stable" Edge misses two kinds |
| CON-2 | CON | minor | T-6 never puts a word in two fields of one role (D-6 first-declared rule untested) | Fix now → F-4 | verified: table cases read |
| MNT-2 | MNT | minor | T-1 and rewritten T-5 inline Source creation beside the new `addSource` helper | Fix now → F-5 | same-pass cleanup of copies this PR adds or rewrites; the ~30 older inline creates are untouched drift (logged) |
| MNT-3 | MNT | minor | Typo pass picks fields by a hard-coded name list beside the roles | Fix now → F-6 | small, agreed, reversible: a registry flag keeps today's set exactly (no product call on `description`); `fuzzy.go:101-104` |
| CON-3 | CON | nit→minor | Skill line "scores zero" | Fix now → F-7 | stale wording in a file this PR changes |
| CON-4 | CON | nit→minor | omnibar-search.md Deferred questions still say "weight" | Fix now → F-7 | stale wording in a file this PR changes |

Nits (logged): `MNT-4 · core/search/fts.go:418-420 · if _, ok := byKey[key]; ok` · `MNT-5 · core/search/fts.go:31-33 · fuzzyField.Role != 0 could replace fromFuzzy`

### Fix plan 1

**F-1 — Build title keys only for hits a tie can reorder** (from PRF-1)
Files: `core/search/fts.go`, `core/search/search_test.go`.
Benchmark first: add `BenchmarkSearchCommonWord` *(new)* in `search_test.go`: N Sources titled "Robins family letters from Ilminster i" (`b.Run` for N=1000 and N=4000), query "Robins letters", `b.ReportAllocs()`. Record its numbers before the change.
Do: `Search` leaves `titleKey` unset in the loop. `sortHits` sorts by `(rank, Kind)`; then find the end of the `(rank, Kind)` group that holds hit `limit-1` (or `len(hits)` when shorter); build `titleKey` (`conclusionsummaries.TitleListKey(h.Title, h.Ref)`) for that prefix only; stable-sort that prefix by the full order (rank, Kind, titleKey, then F-3's ID); cut to `limit`. Keep `sortHits`'s signature usable by T-4 (it may take the limit; T-4 passes `len(hits)`).
Check: T-4 and all `core/search` tests pass; benchmark after the change shows bytes/op back near base (the reviewer's base: 4.70 MB at N=1000); before and after numbers go in the PR body's benchmark section; scripts/check-pr.sh PASS.

**F-2 — Ref-path hits skip the matcher** (from MNT-1)
Files: `core/search/fts.go`.
Do: delete the `matchTokens` block and its comment; `qtoks := newQueryTokens(tokens)`. In the loop, handle `d.fromRef` first (D-4 rank, reason `ref`, empty snippet) and call `matchFields` only otherwise.
Check: `TestExactRefIsTopHit`, `TestPrefixRefPromotesSource` pass; scripts/check-pr.sh PASS.

**F-3 — Equal hits with no ref sort by ID** (from CON-1)
Files: `core/search/fts.go`, `core/search/handles_test.go`.
Failing test first: in `TestRankOrdersKeyByKey`, subtest "equal ranks with no ref sort by id" — two `KindSourceType` hits, same rank, Title "Book", no Ref, IDs "a" and "b", in both input orders → "a" first (code in CON-1).
Do: `sortHits` breaks a final tie on `a.ID < b.ID`. Update the plan's §6 Edges line ("`TitleListKey` ends in the ref, unique per record") to say ID ends the order for kinds with no ref.
Check: the subtest passes; scripts/check-pr.sh PASS.

**F-4 — Pin D-6's first-declared field** (from CON-2)
Files: `core/search/search_test.go`.
Do: add a `TestMatchFieldsMeasuresCover` case `{"notes and a filename", {"title": "Quiet", "notes": "Robins", "filename": "robins.pdf"}, {"robins"}, fieldMatch{share: 1, role: RoleBody, cover: 1}, "notes"}` (adjust `cover` to what D-5 gives for "Robins" in notes) and a `KindSourceType` case where key and description both hold the word → reason `key`.
Check: passes; scripts/check-pr.sh PASS.

**F-5 — T-1 and T-5 use `addSource`** (from MNT-2)
Files: `core/search/search_test.go`, `core/search/handles_test.go`.
Do: replace T-1's `create` closure with `addSource(t, c, userID, typeID, title, description, "")`; T-5's inline create with `addSource(t, f.C, f.user, typeID, "Robins parish", "", "")` (use the fixture's real field names). Check: `rg -n "sources.Create\(" core/search/search_test.go core/search/handles_test.go` lists no line inside T-1 or T-5.

**F-6 — The registry says which fields the typo pass reads** (from MNT-3)
Files: `core/search/registry.go`, `core/search/fuzzy.go`, `.agents/skills/add-searchable-kind/SKILL.md`.
Do: add `Typo bool` to `MatchField` ("the typo pass compares this field"); set it on exactly the fields named title, label, ref, key today; `bestFuzzyFieldScore` reads `f.Typo` instead of the name list. Behavior unchanged. One line in the skill's `Fields` row: set `Typo` on the fields a misspelled word should still find.
Check: `rg -n '"title" && f.Name|f.Name != "label"' core/search` prints nothing; typo tests (`TestSearchRecoversCommonTypo`, `TestSearchAccentedPlaceTypo`, T-8) pass; scripts/check-pr.sh PASS.

**F-7 — Stale weight wording** (from CON-3, CON-4)
Files: `.agents/skills/add-searchable-kind/SKILL.md:106` ("scores zero" → "matches nothing"); `docs/deployment-plan/archive/spike-3/omnibar-search.md:255-260` (Deferred questions: "full default weight", "weight note bodies" → role/order wording).
Check: `rg -n 'weight' docs/deployment-plan/archive/spike-3/omnibar-search.md .agents/skills/add-searchable-kind/SKILL.md` shows no ranking-weight wording; scripts/check-pr.sh PASS.

## Round 1 — fix
Head `5355a6034`. Gate PASS (orchestrator run). F-1 to F-7 done. F-1 benchmark `BenchmarkSearchCommonWord`: N=1000 9.49 → 4.68 MB/op; N=4000 38.9 → 18.0 MB/op. F-3's subtest red first (`got b a, want a b`). Deviations: F-1's benchmark landed in the F-3 commit; F-4's `KindSourceType` case is its own test (`TestMatchFieldsNamesTheFirstDeclaredField`); plan Landed note extended.
CON-1, CON-2: **Resolved** (orchestrator read `sortHits`' ID tie-break and the new cases). CON-3, CON-4: Resolved.

## Round 2 — review
Reviewers: MNT (MNT-1), SEC+PRF (PRF-1). Scope `fed19fe04...5355a6034`.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-1 | MNT | major | (round 1) ref-path matcher | Resolved | `fts.go:150`, `161-193`; ref tests pass |
| PRF-1 | PRF | major | (round 1) collation key per candidate | Resolved | `sortHits` two-pass; `rankKey ==` matches `less`; bench N=1000 4.67 MB, N=4000 18.0 MB |

No new findings. MNT-3 (F-6): Resolved per the MNT reviewer. Nits (logged): `MNT-6 · core/search/fts.go:259-295 · rank-then-kind comparison written twice in sortHits`.

## Result
Merged `origin/main` (docs-only: S18-23 plan) before finishing; gate re-run. Gate PASS · open: none · follow-ups: none · to user: —

## User round 1 — quick fix
Batch: USR-1 (user, 2026-12-04). Path chosen by the user: quick fix.

| ID | Note | Decision |
| --- | --- | --- |
| USR-1 | "robins doug" from the Sources list put photo Sources ("Robins Family Photo at Kevin Muir's Wedding", "Photo Album, Wedding of James Robins and Amy Long") above persons "Robins, Doug". The user proposed lowering the section; the orchestrator recommended fixing the role instead and the user agreed | Fixed in `9e4a452c7`. Cause: `matchFields` credited the best role any word reached, so "Robins" in a title plus "Doug" elsewhere tied a title holding both, and the section broke the tie. Now the role is the lowest of each matched word's best role. Red first: `TestATitleHoldingEveryWordOutranksTheSection`. T-6's "one word in the title, one in a note" case now expects role body, reason notes. `omnibar-search.md` ranking step 2 and the plan's Landed note updated |

Gate PASS at `9e4a452c7`.

## Cost
Plan: 4,900 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 133k |
| 0b | implementer | sonnet | 198k |
| 1 | CON | opus | 104k |
| 1 | MNT | opus | 91k |
| 1 | SEC+PRF | opus | 84k |
| 1 | implementer (fix) | sonnet | 104k |
| 2 | MNT | opus | 38k |
| 2 | SEC+PRF | opus | 40k |
| U1 | orchestrator (quick fix) | — | — |
