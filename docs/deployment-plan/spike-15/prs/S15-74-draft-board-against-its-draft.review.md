# Review — S15-74 A draft board is annotated against its draft

**Verdict:** Fits with changes — Ready with changes
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
- None.

## Writer's own calls
- Owner or parents, never both: edit mode reads its parents from the owner's row (D-3).
- A draft value `Apply` would refuse makes the read fail the same way (D-1); S15-39's D-10 keeps the previous marks on a failed read.
- The reply carries the overlaid values, not only the requirements (D-6).
- `Overlay` is exported now for S16-77's `sourcecopy` (D-2).
- The Scale test logs its time and asserts no budget (D-8).
- The Swift parameter and the wire field are named `metadata`, as every other store write's draft is (D-7, FFI).

## Round 1

### M-1 · blocker · `Overlay` and `apply` each write down Apply's draft rule
`apply` encodes the draft rule inline; `Overlay` would be a second copy held in step only by T-6.
**Answer:** Fixed — D-2: `apply` diffs what is stored against `Overlay`'s result, keeping today's change rows and order; the Out row is gone; STEP-2 and the Stop conditions name `TestApply` and the `CreateAll` tests as the guard; **Deletes** lists `apply`'s inline rule.

### M-2 · major · Two signals for "this board's own rows are not read from the catalog"
`b.owner.ID != nil` and `b.draft` would both decide it.
**Answer:** Fixed — D-5: `b.draft != nil` replaces both id tests; the owner always joins the resolver; the two doc comments are rewritten; **Deletes** lists them.

### M-3 · major · The Spike 16 map would still tell S16-77 to add a second draft field
**Answer:** Fixed — in this planning commit: the Spike 16 Batch 8 rule "The engine lays out the Copy sheet's board" and the S16-77 scope entry now say the sheet's draft rides the request's one `metadata` field and `DraftBoard` gains the type id, seed and date. **Next adds** says so too.

### M-4 · minor · The new wire field is named `draft`; every other `MetadataDraft` field is `metadata`
**Answer:** Fixed — field 6 is `metadata` with the absent/present comment; Swift's parameter is `metadata:`; the Spike 15 scope entry follows.

### M-5 · minor · FakeStore's draft-board key gets a third hand-built copy
**Answer:** Fixed — D-7: one `draftBoardKey(parents:owner:level:)` used by both sites.

### M-6 · minor · Name `normalizeDraftTx` as S16-76's place to settle marks
**Answer:** Fixed — D-1's Why and **Next adds**.

### M-7 · minor · In edit mode, D-3 carries the level twice
**Answer:** Declined — the wire `level` stays required so every request names its board's level and the Swift `level:` stays non-optional; D-3 now says so in one clause.

### M-8 · minor · The plan carries a review ID
**Answer:** Fixed — §1 cites "user, 2026-11-28; S15-39's D-10".

### X-1 · blocker · D-5 does not say how the draft's rows enter `buildBoards`
**Answer:** Fixed — D-5 names the three edits and the injection point (after the reads, before the extras loop), each row's `Owner`, and says they are D-5 itself, not the Stop condition's branch. STEP-3 now does D-5 alone.

### X-2 · major · The "equals the saved board" comparison is undefined
**Answer:** Fixed — D-9 `boardView` (test helper) with its field list; AC-1.7, T-5 and T-6 use it; Codebase fit lists it and `runApplyOwner`.

### X-3 · major · T-6 needs choices the plan does not make
**Answer:** Fixed — T-6 names `sourcetypes.List` (origin `provenencia`), `newSource`, `newCitationOwners`, `runApplyOwner`, the field rule (every field in any entry's `Annotation.Alternatives`) and the value by data type (the seed has only text and url fields, checked in `registry_fields.go`).

### X-4 · major · AC-1.4 and T-3 disagree, and no suggested non-needed field is named
**Answer:** Fixed — AC-1.4 and AC-1.5 are a new Court report Citation dismissing `volume` (used, suggested) and `page` (needed). Page is needed at every level: `{meta.page|meta.page_range}` is outside every group and names no level (`needsAt`).

### X-5 · minor · T-7 and T-9 handler fixtures are underspecified
**Answer:** Fixed — T-7 uses `newUserField` "Leaf" / "Leaves" and Full `{meta.leaf|meta.leaves}.`; T-9 names `newUserField`, `researcherSource`, `SetMetadata` and `CreateArtifact` with a draft.

### X-6 · minor · Overlay and the layout, and one unstated edge in STEP-3
**Answer:** Fixed — T-2 asserts by field id and `SortOrder`; T-4 adds no owner and no parents with a draft.

### X-7 · minor · Checks I could not run
**Answer:** Declined — the checks are the repo's (`generate-proto.sh`, `check-pr.sh` xcode-test); the implementer runs them on macOS, as `ship-pr` does.

### X-8 · nit · Paths and wording
**Answer:** Fixed — STEP-7 says spike-15's `completed.md` and `deployment-plan.md`; D-7 says the fake answers without reading the draft.

## Round 2

Both reviewers checked every round-1 answer against the code; D-5's single `b.draft != nil` test holds (every saved board's owner comes from `readAbove` and has an id; an add-mode owner's key is unique and an empty row map resolves as a missing level).

### M-9 · blocker · `apply` calls `Overlay` but still writes the "unlisted layout row stays" rule itself
Walking `d.Layout` kept the rule in `apply`; `Overlay`'s base-first order was the only reason.
**Answer:** Fixed — D-2: `Overlay`'s layout is over's rows in over's order, then base-only rows; `apply` diffs `target` alone (a base-only row equals what is stored and never writes, so change rows and order are today's); "have as a Draft" uses `inputsOf`, pulled out of `ReadDraftsTx`; T-2 asserts the order; **Deletes** lists `haveLayout` and the moved loop.

### M-10 · blocker · Draft-valued extras come out in draft order, not field-id order
`buildEntries` places extras in `in.values` order; a stored read gives field-id order.
**Answer:** Fixed — D-5: `draftRows` returns field-id order; T-5 adds two extras in reverse field-id order with no layout, compared with the board after `Apply`.

### X-9 · minor · The wire field is still called `draft` in two places
**Answer:** Fixed — Scope and Codebase fit say `.metadata`.

### X-10 · minor · T-7 and T-8 leave fixture choices open
**Answer:** Fixed — T-7 names where the type id comes from and adds the present, empty draft over the wire; T-8 names `newField(..., "url")` and its parents.

Round 2 was the last round; no blocker is open.

## Cost

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 138k |
| 1 | executability | sonnet | 130k |
| 2 | maintainability | opus | 110k |
| 2 | executability | sonnet | 135k |
