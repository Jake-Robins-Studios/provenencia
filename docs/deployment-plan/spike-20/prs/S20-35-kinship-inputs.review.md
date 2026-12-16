# Review — S20-35 Kinship results drop through their inputs

**Verdict:** Fits with changes — Ready with changes (round 2, every finding fixed; no blocker open)
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user

- M-3 / X-1 / X-5: copy every event key into each chain, or have chains name the event results they read and drop with them? Answered (user, 2026-12-16): the cascade, framed by the goal that cache pieces stay small and loosely coupled. The map's Batch 15 rule now reads "A chain result names the event results it reads"; the plan adds `KeyedEntry.BuiltFrom` to `graphcache` (D-1, D-2).

## Writer's own calls

- D-7: an event result derives over its participation edges only and records only `ParticipantsOfEvent`, since `kinship.Derive` reads only participation on an event. A place or organization edit no longer drops a birth.
- D-8: a chain that read an event result not held as an event result (its id held under the chain kind) is returned and not stored.
- D-1: a replaced value's dependents leave too, as on a drop.
- D-6: kinship records into a plain slice, not an `InputScope`, as `placeInputs` does.
- D-11: the heap budget is 3× STEP-1's figure on the implementer's machine.
- D-2: a value naming a key that is not held is returned but not stored.
- D-4: `Keyed.Held` (no use counted) for `check`.

## Round 1

Planning measured the key counts at Scale with a throwaway benchmark (deleted): 24,863 events with at most 4 links each, 16,020 persons, 39,420 kinship keys after the fill, and `kinship-B` 31.2 MB on the container. The figures in the plan are counted from those.

### X-1 · blocker · D-9's budget contradicts the plan's own Scale estimate
**Answer:** Fixed. With the cascade, chains no longer copy event keys, so the estimate (about 154,000 event keys plus about 8 per held chain) fits within D-11's 3×. The budget is stated against STEP-1's figure on the same machine.

### X-2 · major · Base figure from a different machine
**Answer:** Fixed. STEP-1 records the machine; D-11 is 3× STEP-1's figure; STEP-9 replaces the whole cost cell.

### X-3 · major · D-3/D-4 leave recording choices open
**Answer:** Fixed by M-1: each read records `FollowKeys(n.ID, hop, n.Follow(hop))` for named hops (D-5, D-7). The templates, the type lookup and the unreachable neighbour-read rule are gone.

### X-4 · major · D-8 does not list what `clearNodes` clears
**Answer:** Fixed. D-3 names `nodes`, `holders`, `kinds`, `kindOn`, `kindSet`, `displays`, and what stays.

### X-5 · major · Unbounded keys deferred
**Answer:** Fixed by the user's answer: no key is copied between results except D-8's unstored case; Edges → Untrusted size says so.

### X-6 · major · STEP-4 too large
**Answer:** Fixed in part. Graphcache (STEP-2), hops (STEP-3), failing tests (STEP-4), recording (STEP-5), input tests (STEP-6); commits are named per step. The recording stays one step: `Inputs` and `BuiltFrom` replace `Apply` in one registration, and a half state does not build.

### X-7 · minor · Test choices open
**Answer:** Fixed. T-2 uses `pivots.Held` over `w.all` and compares `w.shapes(For(G))` with a second world; T-5 makes `TestVerifyCatchesAStaleResult` a table; T-4 compares after `UniqueInputKeys`.

### X-8 · minor · Mac-only checks
**Answer:** Declined. The DoD's gate line is the orchestrator's, run on the Mac, as every plan in this spike says.

### M-1 · blocker · A second key builder beside `FollowKeys`
**Answer:** Fixed. D-5 adds two relationship hops to `core/hops`; D-7 records through `FollowKeys` with `(*Node).Follow`.

### M-2 · major · The event pivot reads every bridge
**Answer:** Fixed. D-7: participation edges only; a Stop condition names `TestForMatchesDerive` and `TestFor` if output changes.

### M-3 · major · Inherited keys with no bound
**Answer:** To user, answered: the cascade (above).

### M-4 · minor · `UniqueInputKeys(in.Keys())` redundant
**Answer:** Fixed: `inputs` is `in.Keys()`.

### M-5 · minor · Page inputs stay a separate record
**Answer:** Fixed: Out row homed in `docs/ideas/kinship-page-inputs.md`, written in STEP-9.

### M-6 · minor · Decisions restated in Codebase fit and Go core
**Answer:** Fixed: the Go core rows point at the D-#s.

### M-7 · nit · Key count differs from the caches document
**Answer:** Fixed: Scale cites the document's 39,506.

## Round 2

### M-8 · blocker · `.cursor/rules/catalog-queries.mdc` made false by `Held` and `BuiltFrom`
**Answer:** Fixed. STEP-2 updates the `cache.go` package comment; STEP-9 rewrites the rule's derived-cache line; the DoD sweep adds "a Check reads none of them".

### M-9 · major · Dependents kept on replacement
**Answer:** Fixed. D-1: `store` on a held key and `Update` drop the dependents; D-2: a refused replacement removes the old value; AC-3.3 and T-1 flipped.

### M-10 · major · The copy path for an unstored event
**Answer:** Fixed. D-8: such a chain is returned and not stored; D-10's throwaway branch, the Out row and the Edges exception are gone; T-4 case "other kind" (AC-3.6) covers it.

### M-11 · minor · `builtOn` tied to `inputsOf`
**Answer:** Fixed. D-1 builds `builtOn` from `BuiltFrom` alone; T-1 adds an `Apply`-only entry and `BuiltFromIndexSizeForTest`.

### M-12 · minor · Read with one selector, record with another
**Answer:** Fixed. D-7: the event's edges come from the links `d.follow` returned.

### M-13 · minor · A recording scope where the precedent collects a slice
**Answer:** Fixed. D-6: a `recording` slice; the `TestListsRecordNoInputs` Stop condition is gone.

### X-1 · major · Plumbing signatures
**Answer:** Fixed. Go core sketches `recording`, `scoped`, `pivotNode`, `follow`, `pivot` and the chain's wrapper.

### X-2 · major · STEP-5 one step
**Answer:** Fixed. STEP-5 orders (a) to (d) with a build-and-vet check after (a) to (c).

### X-3 · major · The unstored-event branch untested
**Answer:** Fixed by M-10 and T-4 "other kind".

### X-4 · major · STEP-3's check cannot fail
**Answer:** Fixed. It runs `./core/hops ./core/database/graphcache`.

### X-5 · minor · D-1/D-2 edges
**Answer:** Fixed in D-1 and D-2 (index independent of `Inputs`, replacement, own key, copy before removing) and T-1.

### X-6 · minor · Test claims
**Answer:** Fixed. `TestVerifyCatchesAStaleResult` left the unchanged list; "commit cal" and "commit a stranger" named there.

### X-7 · minor · Small test choices
**Answer:** Fixed in T-2 and T-3.

### X-8 · minor · Benchmark runtime and machine
**Answer:** Fixed. STEP-1 and STEP-8 run in the background on one machine; the cost cell names it.

### X-9 · minor · STEP-9 wording
**Answer:** Fixed. The insertion point in line 5 and the idea file's header are given.

### X-10 · nit · Unreachable Stop condition
**Answer:** Fixed with M-13: removed.

## Cost

Plan: 4,316 words at round 1, 4,841 at the verdict (check-plan-docs info line), 12% more: the user's cascade added `graphcache` work (D-1, D-2, D-4, T-1) and its signatures; the rest was trimmed.

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 170k |
| 1 | executability | sonnet | 146k |
| 2 | maintainability | opus | 150k |
| 2 | executability | sonnet | 212k |
