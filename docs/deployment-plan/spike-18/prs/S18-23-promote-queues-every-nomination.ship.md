# Ship log — S18-23 Promote queues every nomination

**Plan:** [`S18-23-promote-queues-every-nomination.md`](S18-23-promote-queues-every-nomination.md) · **Branch:** `s18-23-promote-queues-every-nomination` · **PR:** #1147
**State:** ready

## Round 0 — implement
Head `3f1d5136c`. Gate PASS (orchestrator run). Report deviations: version 0.71.3 → 0.71.4 (main already at 0.71.3); helpers the plan did not name (`state.links`, `state.linksBetween`, `state.nominate`, test `bothOrders`); `shuffledInputs` takes `cfg` and builds candidates via `withCandidates`; Swift `viaReason(kind:edgeKeys:term:)` wraps a general `viaReason(bridges:via:)`; T-1–T-3 not run red against the old code (old code would not compile with the new fields).

## Round 1 — review
Reviewers: CON, MNT, UX, SEC+PRF.

CON verdict Clean: ran T-1–T-3, T-9 and the four new invariant fixtures against the old `place`/`seed` in a scratch copy; all fail there, pass at head (closes the implementer's "not run red" deviation). UX verdict Clean. SEC verdict Clean.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-1, PRF-1 | MNT, PRF | major | `Recording.Bridges` deduped by linear scan beside `LinkSet`'s map-backed `assocs`; quadratic per link | Fix now → F-1 | verified: `links.go` `Add` and `kinship.go` `Merge` use `slices.ContainsFunc`; `assocs` comment says "so a merge does not rescan them"; PRF probe k=4000 27ms → k=16000 394ms. Same-pass: D-9 said "deduplicated, as `Associations` are" |
| MNT-2, CON-2 | MNT, CON | minor | Two rules for a link's bridge: `groupLinks` sorts by `Bridges[0]` (add order), `nominate` by least | Fix now → F-2 | verified: `align.go` sort uses `Bridges[0]`; small, agreed (the PR's own order-independence rule) |
| MNT-3 | MNT | minor | `cand` holds `via`/`viaKey`/`viaBridge` loose; `viaOf` returns a 3-tuple rebuilt as `Via` | Fix now → F-3 | verified; minor in code this PR changes |
| MNT-4 | MNT | minor | `add-match-rule` skill's `kinship.Recording` line omits `Bridges` | Fix now → F-4 | verified `.agents/skills/add-match-rule/SKILL.md:33`; stale doc this PR made stale |

Nits (logged): `MNT-5 · core/graphalign/invariants_test.go:137 · generic shuffled[T] would replace shuffle and six clone-and-shuffle stanzas` · `CON-1 · 98d537eca · STEP-1–4 landed in one commit, §7 asks one per behaviour` · `UX-1 · core/graphalign/align.go (D-3) · two links to one handle: row names whichever key sorts first; add to manual check`

### Fix plan 1

**F-1 — One dedupe rule for a link's bridges, map-backed** (from MNT-1, PRF-1)
Files: `core/kinship/links.go`, `core/kinship/kinship.go`, `core/kinship/links_test.go`.
Failing test first: none reaches behaviour (refactor + cost); keep `TestLinkSet` green, and add a `TestLinkSet` subtest that adds the same bridge through two same-key links and once twice within one link's `Associations`, asserting `Bridges` holds it once.
Do: keep a per-link bridge set in `LinkSet` parallel to `assocs` (`bridges []map[string]struct{}`, made on first use, same shape), filled where `assocs` is. In `Add`, build `Recording.Bridges` from `Associations` and dedupe through that set (a local map for the new-link branch), with no `slices.ContainsFunc` over bridges. `Recording.Merge` no longer dedupes bridges by scan: either it leaves `Bridges` to `LinkSet`, or it takes the set; one dedupe rule per link. Update the `Merge` and `Add` doc comments.
Check: `grep -nE "ContainsFunc\(.*Bridges" core/kinship` prints nothing; `go test -tags fts5 ./core/kinship/... ./core/graphalign/...` passes; scripts/check-pr.sh PASS.

**F-2 — One "bridge of a link" rule** (from MNT-2, CON-2)
Files: `core/graphalign/align.go`.
Do: add `func (l adjLink) bridge() []byte` returning `slices.MinFunc(l.Bridges, bytes.Compare)` (nil when empty). Use it in `groupLinks`' tie-break and in `nominate` (drop the hand-written min loop).
Check: `grep -n "Bridges\[0\]" core/graphalign` prints nothing; `TestAlignInvariants` passes.

**F-3 — `cand` carries a `*Via`** (from MNT-3)
Files: `core/graphalign/align.go`, `core/graphalign/rows.go`.
Do: replace `cand.via`, `viaKey`, `viaBridge` with `via *Via`. `nominate` builds it (cloned bytes); `viaOf` returns `*Via` (nil when it no longer supports the pair); `proposal` clones it into the row. No behaviour change.
Check: `go test -tags fts5 ./core/graphalign/... ./core/database/promotealign -run 'TestPropose|TestSameGraphBudgets'` passes; scripts/check-pr.sh PASS.

**F-4 — Skill line names `Bridges`** (from MNT-4)
Files: `.agents/skills/add-match-rule/SKILL.md`.
Do: extend the `kinship.Recording` parenthesis at line 33: "their shapes, whether only implied, and the bridge Subjects that record the link directly (`Bridges`; `Associations` also holds the bridges an implied link was derived from)".
Check: `python3 scripts/check-guidance-names.py` OK.

## Round 1 — fix
Head `b87114825`. Gate PASS (orchestrator run). F-1–F-4 done. F-1 in its own commit; F-2–F-4 in one commit. `Recording.Merge` no longer touches `Bridges`; `LinkSet.Add` dedupes through a `bridges` set parallel to `assocs`. Check greps (`ContainsFunc(.*Bridges` in `core/kinship`, `Bridges[0]` in `core/graphalign`) print nothing.

## Round 2 — review
Reviewers: MNT (had a Fix-now major). PRF-1 (minor, PRF lens): Resolved by orchestrator read — map-backed set in `LinkSet.Add`, no linear bridge scan left.

MNT verdict Clean: MNT-1 Resolved. Orchestrator read of the minors: MNT-2 Resolved (`adjLink.bridge()` used in `groupLinks` and `nominate`), MNT-3 Resolved (`cand.via *Via`), MNT-4 Resolved (skill line names `Bridges`). No new findings; no Fix plan 2.

Nits (logged): `MNT-6 · core/kinship/links.go:58 · newBridges map built then dropped on the merge branch` · `MNT-7 · core/graphalign/align.go:376 · place doc comment line overlong; reflow` · `MNT-8 · core/graphalign/rows.go:29 · a Via.Clone() would keep the copy in one place`

## Result
Merged `origin/main` (6 docs-only commits, S17-19 plan). Gate PASS · open: none · follow-ups: none · to user: —

## Cost
Plan: 4,142 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 172k |
| 1 | CON | opus | 89k |
| 1 | MNT | opus | 91k |
| 1 | UX | opus | 58k |
| 1 | SEC+PRF | opus | 61k |
| 1 | implementer (fix) | sonnet | 88k |
| 2 | MNT | opus | 44k |
| | **Total** | | **603k** |
