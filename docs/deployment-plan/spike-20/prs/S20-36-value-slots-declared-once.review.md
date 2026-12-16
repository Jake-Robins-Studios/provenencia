# Review — S20-36 A value's slots are declared once

**Verdict:** Fits — Ready with changes (all fixed)
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user

- **M-5: should each slot form also hold the text, integer and yes/no parts?** Batch 16's rule puts the slot types "beside `propertymeta.Scalar`", so `Decode`, `valueOf` and `Equal` take a `Scalar` and a slot value as a pair. The alternative embeds `Scalar` in both forms and rewords the rule. **Recommendation: keep the rule as written.** **Answered (user, 2026-12-16):** keep it; the slot types sit beside `Scalar`. `Scalar` is compared with `==` and is filled by its own scan (`scalarcols`). Putting it inside the slot types would mix two fills in one type and rename a rule the map just set.

## Writer's own calls

- D-1: the types live in `core/propertymeta`, and the codec in `core/valuecodec`.
- D-5: `EvidenceObservation` carries an always-nil `EntityID` (24 bytes per Observation), with a stop at 24 MB on `BenchmarkGraphRecords`.
- D-9: the details and Promote values gain `EntityID` and `Depiction`, which no reader reads, instead of clearing them per reader.
- D-7: `graphfill` keeps `MarshalDate` and `MarshalName` for looked-up dates and names.
- Out "not planned": the row-id form (`observationrow`, `observations.Listed` and `Input`), `valuecompare.Value`, the one-slot decoders, and `autoreconciler.load`'s candidate build.

## Round 1

### M-1 · blocker · The guard's "carries" switches duplicate `autoreconcile.Carries`
`autoreconcile.Carries` is already the production switch from type to slot. The plan's two test-local switches would make three copies.
**Answer:** Fixed. D-11 now adds `propertymeta.Carries(valueType, Scalar, Slots)`, and `autoreconcile.Carries` keeps only its subject case. T-3 reads that function, with no switches of its own. T-1 gains `TestCarries`, and the Codebase fit, STEP-1 and STEP-3 rows are added.

### M-2 · major · No skill learns the new "add a value type" steps
**Answer:** Fixed. STEP-7 adds a line to `add-match-rule` step 3, STEP-2 updates the `valuecodec` package comment, and the DoD sweep names both.

### M-3 · minor · D-6 misses the writer's column list (`insertRow`)
**Answer:** Fixed. D-6 now names both the read side and the write side, and keeps the decision with that reason.

### M-4 · minor · `autoreconciler.load` is missing from Current state
**Answer:** Fixed. It has a §4 row and is named in Next adds. The near-copy with `loadGraphObservations` is logged here, for S20-99 to triage: both build an Observation's value from the same joins.

### M-5 · minor · Embed `Scalar` in each form
**Answer:** To user, answered 2026-12-16: keep D-1 as written.

### M-6 · minor · The `conclusiondetails` row rewrote a literal that compiles
**Answer:** Fixed. The clause is removed, and the literal stays.

### X-1 · major · `autoreconciler.load` is not named in In or Out
**Answer:** Fixed. It has an Out line (it builds from row ids) and a §4 row.

### X-2 · major · T-3 leaves test-building choices open
**Answer:** Fixed. §8 now names the `graphID` expression, how each Observation id is found (`f.cite(…)[0].ID`; for the subject case, a scan of `EvidenceGraph.Observations`), the Property ids, and the date case's records. It also says why a `truthRow` drop fails check 1.

### X-3 · minor · T-2's values are under-specified
**Answer:** Fixed. The date and name literals and the 16-byte ids are given, and the zero-date case is excluded.

### X-4 · minor · The bare `go build` and `go vet` lacked `-tags fts5`
**Answer:** Fixed in STEP-3.

### X-5 · minor · STEP-4 is large
**Answer:** Fixed. STEP-4 now gives a build order (a, b, c) within the step. It stays one step, because `Decode` and its callers must change together.

### X-6 · minor · Small gaps
**Answer:** Fixed where it applies. STEP-7's check runs `scripts/lint.sh`. The Mac-only checks stay with the orchestrator's full gate and the manual check, by design.

## Cost

Plan: 4,199 words at round 1, 4,724 at the verdict (+12.5%). The growth is the new `Carries` decision and T-3's named lookups that the executability review asked for. It stays inside the 4,500–5,500 band, so it was not trimmed.

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 171k |
| 1 | executability | sonnet | — |
| 2 | maintainability | opus | 147k |
| 2 | executability | sonnet | 140k |

## Round 2

Maintainability, round 2: Fits, with no new blocker. Below the bar: the two `Carries` functions answer `subject` differently (`EntityID` for the slot forms, `SubjectID` for a candidate). **Answer:** Fixed. `propertymeta.Carries`' comment now says so and points a candidate to `autoreconcile.Carries`, and D-11 no longer says "answered once". The stale Review line is fixed too.

Executability, round 2: Ready with changes.


### X-7 · minor · The source of T-3's `terms` map is not named
**Answer:** Fixed. §8 check 1 names `f.C.Graph().Vocabulary()` and `TermsByID()`.

### X-8 · minor · The date case's Observation index
**Answer:** Fixed. The date row reads `f.cite(…)[1].ID`.

### X-9 · minor · "James's id" is ambiguous
**Answer:** Fixed. The row reads `james.ID`.

### X-10 · minor · How T-3 finds the Field
**Answer:** Fixed. It finds the Field by `PropertyID`. The `age` and `toponym` Properties are already bound to their subject types, and `boolean` uses `f.bind`.

### X-11 · minor · STEP-4's build points
**Answer:** Fixed. After (a), only `graphcache` builds; after (b) and (c), the whole module does. STEP-4 now says to keep no compatibility field.

### X-12 · nit · Copying date and name in `StoredValues`
**Answer:** Fixed. They are copied as today.
