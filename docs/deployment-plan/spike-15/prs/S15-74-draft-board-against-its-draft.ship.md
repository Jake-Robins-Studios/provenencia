# Ship log — S15-74 A draft board is annotated against its draft

**Plan:** [`S15-74-draft-board-against-its-draft.md`](S15-74-draft-board-against-its-draft.md) · **Branch:** `s15-74-draft-board-against-its-draft` · **PR:** #1031
**State:** ready

## Round 0 — implement
Head `f8c1d58c2`. Gate PASS (orchestrator run). Report deviations: plan's Landed note not added; T-6 parity draft is empty for 19 of the first 20 seeded types (one-value draft for one), test not widened since the plan binds.

## Round 1 — review
Reviewers: CON, MNT, UX, SEC+PRF. Skipped: none. (UX routed on store/protocol Swift files only; no view or string changes.)

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1 | CON | major | T-6 parity check is empty for 28 of 29 seeded types | Fix now → F-1 | confirmed by the implementer's own round-0 report (19 of 20 empty); reviewer's overlay probe (261 random cases, 0 mismatches) shows the code is right, the test is not |
| CON-2 (+ MNT outside-lens) | CON | major | Plan has no Landed note; DoD requires one | Fix now → F-2 | `grep "^## Landed"` in the plan finds nothing; differences to record: `draftRows` settle (gone after F-3), T-4 extra case, T-5 extras via `runFieldCreate`, T-6 widened (F-1), `haveLayout` kept in `apply` |
| MNT-1 | MNT | minor | `draftRows` re-settles marks already settled | Fix now → F-3 | verified: `normalizeFor` runs `valuemark.Validate(mark, trimmed != "")`; `Settle` (`core/valuemark/valuemark.go:43`) returns a valid mark unchanged; stored rows come settled from `readByOwners` |
| MNT-2 | MNT | minor | `seededField` is a third copy of the field lookup in tests | Fix now → F-4 | same-pass cleanup: this PR adds the copy; `vocabField`, `seededField`, `mustField` and inline `metadatafields.Lookup` calls |
| UX-1 | UX | minor | One refused draft value makes the whole draft read fail, so S15-39's marks pause silently | Later PR (S15-39) | written into S15-39 plan § 6 Edges (new last row), for its round-2 plan review to settle against its D-10 |
| SEC/PRF | SEC+PRF | — | No findings | — | 30-field read ≈ 0.4 ms |

Nits (logged): `UX-2 · sourcemetadata.go:936 · deleted owner reads "This metadata change can't be saved." (matches saved board read)` · `MNT-3 · sourcemetadata.go:376 · normalizeDraftTx drops checkFieldIDs' seen-set; apply rebuilds it as kept` · `MNT-4 · sourcemetadata.go:948 · add-mode parent checks in an else; a checkParents helper would pair the modes` · `CON-3 · sourcemetadata_test.go TestListDraftWorkspaceOwner · comment that x2 precedes x1 on purpose (reverse field-id order)`

### Fix plan 1

**F-1 — T-6 checks a real draft on every seeded type** (from CON-1)
Files: `core/database/sourcemetadata/sourcemetadata_test.go` `TestDraftBoardMatchesApply`.
Failing test first: none (test strength; the code is right). Before the change, log the count of types whose draft is empty; after it, assert none is.
Do: keep the plan's alternatives rule and also put every board entry's own field in the draft (value "x", or `https://example.org/x` for a url field), plus one layout row per entry (dismiss every other one). Run each seeded type at Artifact, graph and Citation owners. Then a second pass on the same owner after the first `Apply`, so edit mode with stored values is covered. Compare the draft read with the post-`Apply` board as today; both must refuse the same drafts.
Check: the test fails if no type has a non-empty draft (assert it); passes; scripts/check-pr.sh PASS.

**F-2 — The plan's Landed note** (from CON-2)
Files: `docs/deployment-plan/spike-15/prs/S15-74-draft-board-against-its-draft.md`.
Do: add a `## Landed` section after the header, shaped like `S15-29-records-load-when-the-sheet-opens.md`'s, listing every difference from the plan: T-4's extra case "a draft naming no field"; T-5's extras made with `runFieldCreate`; T-6 widened per F-1 (owners, entry fields, layout rows, second pass); `haveLayout` kept in `apply` (needed to compare each row with the stored one) though the plan said it is deleted; the test-helper consolidation of F-4.
Check: `grep -n "^## Landed"` finds it; scripts/check-plan-docs.py clean.

**F-3 — `draftRows` takes marks as they are** (from MNT-1)
Files: `core/database/sourcemetadata/sourcemetadata.go` `draftRows`.
Do: copy `in.Mark` unchanged; doc comment says the marks are already settled (by `ReadDraftTx` through `readByOwners`, or validated by `normalizeDraftTx`), matching `ownerAbove.draft`'s comment. Drop the `strings` import if it goes unused.
Check: `rg -n "valuemark.Settle\(" core/database/sourcemetadata` prints only the `readByOwners` line; `TestDraftBoardMatchesApply`, `TestListDraftWorkspaceOwner` pass; scripts/check-pr.sh PASS.

**F-4 — One field lookup helper in the sourcemetadata tests** (from MNT-2)
Files: `core/database/sourcemetadata/*_test.go`.
Do: one helper `lookupField(t, c, key, origin)` over `metadatafields.Lookup`; `vocabField` and `seededField` become one-line calls of it or go; `TestSourceMetadata`'s `mustField` closure and the inline lookups (around `:1152`, `:1269`, `:1327`, `:2346`) move onto it.
Check: `rg -n "metadatafields.Lookup\(c, " core/database/sourcemetadata/*_test.go` prints only the helper's line; tests pass; scripts/check-pr.sh PASS.

## Round 1 — fix
Head `ba3370969`. Gate PASS (orchestrator run). F-1, F-2, F-3, F-4 done. Implementer notes: F-1 had no red test to run first (test strength); F-1 and F-4 share one commit for `sourcemetadata_test.go`.
- MNT-1 **Resolved** (orchestrator read `2c603a2bc`): `rg "valuemark.Settle\(" core/database/sourcemetadata` prints only `sourcemetadata.go:777` (`readByOwners`).
- MNT-2 **Resolved**: `rg "metadatafields.Lookup\(c, " core/database/sourcemetadata/*_test.go` prints only the helper at `sourcemetadata_test.go:2881`.

## Round 2 — review
Reviewers: CON (CON-1, CON-2 majors). MNT not re-sent (minors only, read above). Scope: `f8c1d58c2...ba3370969`.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1 | CON | major | T-6 empty drafts | Resolved | `fullDraft` covers every entry and alternative at three owners, two passes; empty draft is fatal; reviewer confirmed no pass skips the comparison |
| CON-2 | CON | major | Landed note | Resolved | `## Landed` lists every difference; check-plan-docs clean |
| CON-4 | CON | minor | No board-read test carries a marked value (`draftRows`' `Mark: in.Mark` unpinned) | Later PR (S16-76) | below blocker, so round 2 adds no fix; written into the S16-76 scope entry's **Check** in the Spike 16 map |

Nits (logged): none new. Remaining T-6 gaps (base-only layout rows, value order) are covered by T-2 and T-5, per the reviewer.

## Result
Gate PASS · CI — · open: none · follow-ups: none · later PRs: UX-1 → S15-39 plan § 6 Edges; CON-4 → S16-76 map scope entry · to user: —

## Cost
Plan: 5,353 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 197k |
| 1 | CON | opus | 86k |
| 1 | MNT | opus | 86k |
| 1 | UX | opus | 53k |
| 1 | SEC+PRF | opus | 74k |
| 1 | implementer (fix) | sonnet | 92k |
| 2 | CON | opus | 59k |
| | **Total** | | **647k** |
