# Review — S19-23 An Observation write patches its graph

**Verdict:** Fits with changes — Ready with changes; every blocker fixed
**Rounds:** 2. **Reviewers:** maintainability (opus), executability (sonnet)

## To user
- None.

## Writer's own calls
- Go keeps naming the graph in `evidence_graphs` and adds a flagged subset, instead of the map's "the Observation effect stops naming the graph": Go's own graph caches (`graphcache` `Drop`, `evidencelayer`, `graphfill`) drop on that set and would go stale (D-1, D-3). The map's scope entry says so.
- Every Observation write reply (update, add, Citation create, Connect) goes through `listedWritten`, rebuilt on the graph read's builder (`graphfill.EvidenceGraph` + `listedProtosFromGraph`), so patched rows equal loaded rows by construction; `getListedTx` goes; Go refills its graph cache once per write (D-2).
- Memberships and Event titles are re-read as one part on a patched graph or a touched member handle, instead of a separate titles key; this replaces today's whole reload on member handles (D-5).
- The `dependsOn` filter moves from `.revalidate` onto `CatalogQueryRefresh`, so every refresh kind goes through one check (D-6).
- `merged(with:)` leaves patched graphs empty: a merged apply reloads (D-7).
- Patch version bump: a performance fix; the wire field is additive.
- Homes: bridge-write patch → S19-15 if its plan finds the reload slow; Move to Citation's mutation → S19-14.

## Round 1

### M-1 · blocker · Two reply builders that must be pinned equal
The draft kept the SQL reply builders and pinned them equal to the graph read with a test.
**Answer:** Fixed — D-2: both replies build from `graphfill.EvidenceGraph` + `listedProtosFromGraph` after the commit, as `GetCitation` does; T-4 checks the result.

### M-2 · blocker · A new patch helper beside `ownKey`
**Answer:** Fixed — `ownKey` gains `coveredBy:`; `evidenceGraphWrite()` is one `ownKey` call, as `sourcePageWrite()` is.

### M-3 · major · Copy the whole `wroteSourcePage` shape
**Answer:** Fixed — `CatalogEvidenceGraphWrite` (own file), `EvidenceGraphRows.write(_:)` over `upsert` / `removeAll(ids:)`, `.wroteEvidenceGraph(graphId:writes:)`.

### M-4 · blocker · A second key filter on `.run`
**Answer:** Fixed — D-6: `dependsOn` moves onto `CatalogQueryRefresh`; `concerns(_:_:reported:)` is read by `revalidatedKeys` and the `.run` loop.

### M-5 · minor · `.awaitingFirstValue` now has two meanings
**Answer:** Fixed — renamed `.needsReload` with both reasons in its doc; the sweep covers the old name.

### M-6 · minor · `followsInputHandles` left public with one caller
**Answer:** Fixed — private, doc fixed (Deletes).

### M-7 · minor · Names
**Answer:** Fixed — `patched_evidence_graphs` / `PatchedEvidenceGraphs` / `patchedEvidenceGraphs`, matching `evidence_graphs`.

### M-8 · minor · Facts written twice (Decisions re-listing types and tests)
**Answer:** Fixed — Decisions point at Codebase fit and §8.

### X-1 · blocker · T-9 asserts counters FakeStore does not have
**Answer:** Fixed — T-9 counts `script.calls(CoreMethod.listSubjectMemberships)` and `listSubjectsGraphIDs`; it says `listEvidenceGraphEventTitles` has no counter and is not asserted.

### X-2 · blocker · `mergedPart` and `concerns` signatures left to the implementer
**Answer:** Fixed — full signatures in §6 macOS rows One filter and `mergedPart`.

### X-3 · major · A recursive enum case needs `indirect`
**Answer:** Fixed — `indirect case anyOf([CatalogQueryFollows])`, with `requireRowIDs` behavior.

### X-4 · major · Tests placed in steps that cannot run them yet
**Answer:** Fixed — T-11 in STEP-5; T-10 in STEP-6, through the `.evidenceGraph` key (the registry takes no injected descriptors).

### X-5 · major · T-1 and T-3 entry points unclear
**Answer:** Fixed — T-1 at handler level in the named `_test.go` files; T-3 is `TestGraphRowsInReplyValidate`, table-driven like `TestListsValidate`.

### X-6 · major · Resolve change not spelled out
**Answer:** Fixed — §6 Go core row `resolve.go`: `runPath` once, `appendIDs` into the set and into `inReply` / `notInReply`.

### X-7 · minor · Where the Swift field goes
**Answer:** Fixed — right after `evidenceGraphs`; the pinned field-set test lists it there.

### X-8 · minor · How a write edits rows
**Answer:** Fixed — `upsert` / `removeAll(ids:)` from `IdentifiableRows.swift`.

### X-9 · minor · Ambiguous sentence in Reach
**Answer:** Fixed — sentence cut to what `patchCached` does.

### X-10 · minor · Delete of a row holding a value not tested
**Answer:** Fixed — T-1 deletes a row with a name value.

### X-11 · minor · The sweep would hit this plan file
**Answer:** Declined — the sweep covers `docs/*.md` at the top level only; this plan sits under `docs/deployment-plan/`.

## Round 2

### M-9 · blocker · The SQL reply builder survives beside the graph builder
`listedWritten` and `getListedTx` stayed on SQL for Connect, Citation create and the update reply, so two builders remained and S19-14 would add a third inline copy.
**Answer:** Fixed — D-2: `listedWritten` keeps its signature and builds from the graph; `UpdateObservation` calls it; `observations.Update` returns the stored `Observation`; `getListedTx` in Deletes and the sweep; the Out row is gone. `ListByCitation` / `ListBySubject` stay (tests in `core/search`, `promote`, `deleteimpact`, `citations` read them).

### C-1 · major · Steps 2–7 need protoc and Xcode
**Answer:** Fixed — §8 says Steps 2 to 7 need a macOS host; the ship loop runs there.

### C-2 · minor · How a test makes the graph key visible
**Answer:** Fixed — §8 note: `session.query(...)`, as the suite does.

### X-D1 · major · Filter to written ids not specified
**Answer:** Fixed — `listedWritten` does it (M-9); a missing id is skipped, as today.

### X-D2 · major · `reportedBySlot` and init signatures
**Answer:** Fixed — §6 One filter: inits take `dependsOn` defaulting to nil; each loop computes `reported` per slot in a local cache.

### X-D3 · minor · The `coveredBy` check
**Answer:** Fixed — `ids.contains(key.ownId)`.

### X-D4 · minor · Mutation for another graph, empty writes
**Answer:** Fixed — another `graphId` → `.needsReload`; matching with no writes → `.unchanged`.

### X-D5 · minor · Where in `add-ffi-handler`
**Answer:** Fixed — section "Catalog RPCs".

### X-D6 · minor · `completed.md` path
**Answer:** Fixed — full path.

### X-D7 · minor · Readers of `rows.observations` order
**Answer:** Fixed — Edges: readers work on the sorted snapshot (`EvidenceGraphLocations`, `EvidenceCanvasCard`) or look up by id.

### X-D8 · minor · Other writers touching a member handle
**Answer:** Fixed — new Stop condition: such a writer moving `subjects` or `observations` without naming the graph.

### X-1 · major · Map scope entry stale
**Answer:** Fixed — the map says `patched_evidence_graphs`, cites D-1 and D-5, and the row is Planned.

## Cost
Plan: 4,681 words at round 1, 5,140 at the verdict (over the 4,500 budget by the round-2 fixes; under the 5,500 warning) (check-plan-docs info line).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | opus | 192k |
| 1 | executability | sonnet | 148k |
| 2 | maintainability | opus | 146k |
| 2 | executability | sonnet | 170k |
