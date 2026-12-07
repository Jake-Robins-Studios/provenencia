# Review — S18-38 The fake seeds what Go composes

**Verdict:** Fits (maintainability) — Ready with changes (executability)
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user

None.

## Writer's own calls

- The origin lock goes from the fake's Property delete with the in-use check, since both live in the same two functions (D-10).
- A scripted `listConclusionSummaries` failure fails every kind (D-9).
- The composer-only tests are deleted, not re-seeded (D-13).
- The presentation file lives with the handler that maps the wire (D-11).
- The fake's other delete-impact composers, `unpromoteSubject`'s bridge rule, `moveToSource`'s Default graph, the handle count and `productMatrix` go to `ideas/swift-test-fixtures.md`.

## Round 1

### X-1 · blocker · `CatalogSessionStoreTests` reads `provenanceRecordsCalls` but no step lists it
**Answer:** Fixed — STEP-4's Files name it; D-8 gives the reader conversion.

### X-14 · blocker · The composer step deleted `recordCounts(of:)` before the counts step stopped calling it
**Answer:** Fixed — the counts step is STEP-3 and prints today's counts before anything is deleted; the composer step is STEP-4.

### X-2 · major · Hook payload types and readers unstated
**Answer:** Fixed — D-8 names each payload type and the reader shape.

### X-3 · major · Counts read while a hold waits
**Answer:** Fixed — Edges: adjust to the record-first order; not a Stop.

### X-4 · major · `listCalls` and the per-kind error setters
**Answer:** Fixed — D-8 gives `listCalls`' body; D-9 names its setters.

### X-5 · major · Seeding the Property delete reports
**Answer:** Fixed — STEP-6: a literal of the report `propertyDeleteImpact` builds today.

### X-6 · major · Wrong test name; `refreshes` per key
**Answer:** Fixed in part — the name in §4 was already `personRecordLinksLoadThroughTheStore`. All five per-entity keys are `.entityPage` in `CatalogQueryRegistry.swift`, so T-2 asserts one list for all five.

### X-7 · major · T-1/T-2 key list and seeds
**Answer:** Fixed — D-14 and T-1/T-2 name the keys; the four value types are `Equatable` (`GenealogyStore.swift`); seeds are the replaced tests' fixtures.

### X-8 · major · No `xcodebuild` line
**Answer:** Fixed — STEP-2's check gives the `-only-testing` line; later steps reuse it; Swift checks need the Mac.

### X-9 · major · Go row struct, imports, failure print
**Answer:** Fixed — Codebase fit names `presentationRow`; Design gives imports, sort and the printed text.

### X-10 · major · `repoFileURL` signature
**Answer:** Fixed — Codebase fit gives the signature and root depth.

### X-11, X-12 · minor · Move seeds and held-marking order
**Answer:** No change — STEP-5 gives the seed; the Stop condition covers held-marking.

### X-13 · minor · Hand-computing nine counts
**Answer:** Fixed — STEP-3 prints them from today's code first.

### X-15 · minor · "Persons exception" not in `swift-tests.mdc`
**Answer:** Fixed — clause removed.

### X-16, X-17, X-18 · minor · Edges, helpers, DoD
**Answer:** Fixed — `observationImpactGroup` stays (three callers); `nameObservation`/`part` go when `rg` finds no caller; the brief box reads "none"; STEP-9 runs `check-plan-docs.py`; the audit rows are not edited.

### M-1 · blocker · `repoFileURL(_:)` as a third repo-root lookup
**Answer:** Fixed — `GoFixtures.swift` holds it; STEP-1 moves `MetadataDraftHostParityTests` and `CatalogListMergeTests` onto it; the Out row is gone.

### M-2 · major · `catalogSubjectTypePresentation` keeps the invented rules
**Answer:** Fixed — D-15: it starts from Go's row and overrides `paletteSort`; `role:` goes (every caller passes Go's role).

### M-3 · minor · `productMatrix` has no recorded destination
**Answer:** Fixed — STEP-8's idea entry and the first Out row.

### M-4 · minor · T-6 in the wrong suite, repeating Go's values
**Answer:** Fixed — T-6 is in `PropertiesModelTests` and checks structure; the unseeded half joins T-3.

### Option · decode through the proto and `GoStore`'s mapper
**Answer:** Declined — `swift-tests.mdc` says "No GoStore, dylib, or generated protobuf tests"; the plan bends no rule. The file is eight plain fields.

### Written once · minor
**Answer:** Fixed in part — D-14 now points at T-1/T-2. D-7 lists methods, Deletes lists vars; the Precedent paragraph says which part to copy.

### Maintainability round 2 · Fits
No new blockers. Wording: the root depth was already corrected in X-22; D-15 now says the helper stays non-throwing.

## Cost

Plan: 4,422 words at round 1, about 4,750 at the verdict (+7%).

## Round 2

### X-19 · major · `applyTriggerStales…` seed order
**Answer:** Fixed — STEP-4 says what is seeded before the first load and what is replaced before `session.apply`.

### X-20 · minor · STEP-1 has no Swift check
**Answer:** Fixed — STEP-1's check runs the five touched suites; an icon or label assertion takes Go's value.

### X-21 · minor · `wired`
**Answer:** Fixed — D-7: each method joins `wired`.

### X-22 · minor · `String` payloads per method; repo-root depth
**Answer:** Fixed — D-8 maps each method; Codebase fit gives the `deletingLastPathComponent` count.
