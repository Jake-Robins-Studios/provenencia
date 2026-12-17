# Review — S20-44 Promoted means every card is promoted

**Verdict:** Fits with changes — Ready with changes
**Rounds:** 1 (no blocker; no round 2). **Reviewers:** maintainability (opus), executability (sonnet)

## To user
None.

## Writer's own calls
- The status stays decided in Swift (`SourcesGraphCounts.status`) from two engine counts, as Batch 23's working rule says; no status on the wire (M-5).
- The new count is named `promotable_count` / `PromotableCount`: `primary_count` is reserved in `engine.proto` (M-6).
- Version bump minor: an additive proto field.
- `SourcesGraphCounts.counts` carries the promotable count as an Int, not a Bool (M-4).

## Round 1

### X-1 · major · Several Swift fixtures are left for the implementer to settle
`.counts(…)` sites without a promotable value, and the 780–781 asserts.
**Answer:** Fixed — STEP-4 names each site and gives `promotable: 0`; the 780–781 asserts are replaced by T-4.

### X-2 · major · T-5 does not say how to build the new Source
**Answer:** Fixed — T-5 names `s3`/`g-nine`, `s4`/`g-done`, gives `g-smith` `promotableCount: 7, filedCount: 7`, and the filter expectations.

### X-3 · minor · FakeStore needs a type-id mapping
**Answer:** Superseded by M-1: FakeStore is not changed.

### X-4 · minor · `generate-proto.sh` needs protoc and plugins
**Answer:** Fixed — STEP-2's check names the tools; a missing tool is a stop condition.

### X-5 · minor · The Swift `filedCount` comment is stale too
**Answer:** Fixed — STEP-5.

### X-6 · minor · Translator-comment text disagrees with the map and Current state
**Answer:** Fixed — §4 quotes the comments as written; the map's Changes line points at the plan's words.

### X-7 · minor · STEP-6 paths and version files
**Answer:** Fixed — full `completed.md` path; `MARKETING_VERSION` lines in `project.pbxproj`; T-2 names `wantOne`.

### M-1 · major · D-7 copies an engine rule into FakeStore, and nothing can see it
**Answer:** Fixed — D-7 removed; FakeStore unchanged; tests seed `graphProgressByGraph` (`.cursor/rules/swift-tests.mdc`).

### M-2 · major · The comment sweep misses comments this change makes untrue
**Answer:** Fixed — STEP-5 adds `GenealogyStore.filedCount`, `effects.ReadEvidenceGraphProgress`'s comment; FFI gives the proto field a comment.

### M-3 · major · The rule would live only in the spike's working rules
**Answer:** Fixed — the DoD and STEP-6 add one line to `docs/promote-graph-alignment.md` §9.

### M-4 · minor · D-5 keeps an Int payload for a next add the plan rules out
**Answer:** Fixed (second option) — the Next adds line and the "later" reason are gone; D-5's Rejected now says a Bool in `init` would split the rule from `status`.

### M-5 · minor · D-4 decides in the client from two engine numbers
**Answer:** Logged — Batch 23's working rule ("the engine sends the count beside `FiledCount` so the app compares the two") settles it; listed under Writer's own calls.

### M-6 · nit · "promotable" beside "primary"
**Answer:** Fixed (comment only) — the Go comment names `vocabkey.IsPrimaryType`.

## Cost
Plan: 2,955 words at round 1; see the check-plan-docs info line at the verdict.

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 121k |
| 1 | executability | sonnet | 111k |
