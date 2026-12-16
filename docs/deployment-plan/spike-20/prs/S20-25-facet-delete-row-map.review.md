# S20-25 review log

Plan: [`S20-25-facet-delete-row-map.md`](S20-25-facet-delete-row-map.md)

## Round 1 (2026-12-16)

Lint: 0 errors, 0 warnings. Maintainability: **Fits with changes**. Executability: **Ready with changes**.

### Maintainability

| ID | Sev | Finding | Answer |
| --- | --- | --- | --- |
| M-1 | blocker | The leaves add a second column list and scan beside the owner's reader (`sourcemetadata` `scanRow`/`scanLayoutRow` and the store SQL, `evidencegraphs` `scanGraph`/`sqlGet`, `sources` `getNote`) | **Fixed.** D-3 now routes every whole-row owner read through the leaf; Conversions in §6 name each one; the Out row for readers is gone |
| M-2 | blocker | Hand-written update maps stay beside `AuditFields` (`citations.Update`, `evidencegraphs.Update`, the `Upsert` update branch, `UpdateNote`) | **Fixed.** D-8: those four updates use `rowchange.Updated` over two `AuditFields`; the recorded keys stay the same. Layout and binding updates stay (Out), because they record the owner ids as `{x → x}` for `effects` (`layoutChange` comment, `bindingOrderChange`) and `Updated` would drop them |
| M-3 | major | `rowidScanner` is a second extra-destination mechanism | **Fixed.** D-9: every `Scan` takes `extra ...any`; the facet selects `<Columns>, rowid` |
| M-4 | major | Three copies of the note-insert loop; owner columns as string literals | **Fixed in part.** `noterow` declares the three tables once (`SourceNotes`, `CitationNotes`, `ObservationNotes`), so no literals. **Declined** for the shared `InsertTx`: the loops differ (`replaceNotes` deletes first), no row leaf holds a write (`observationrow` has none), and the rule is about the row map. Out row "not planned". Found in passing: `observations` `insertObservationNote` has no caller and is deleted |
| M-5 | major | `catalog-audit.mdc:12` names a `rowFacet` entity type | **Fixed.** STEP-9 rewrites it |
| M-6 | minor | `rowMap` would name two things | **Fixed.** Renamed `facetRow`/`facetRows`; both comments are rewritten; STEP-9 covers `catalog-deletes.md:10` and add-catalog-delete :90/:106 |
| M-7 | minor | The entity id is chosen in both the writer and the facet closure | **Fixed.** D-1 adds `EntityID()`; one generic `facetRowOf` builds every entry |
| M-8 | minor | `graphcache.VocabBinding`; `subjecttypes` as the binding home | **Declined** for `subjecttypes`: it owns `subject_types`, not the join; the working rule says owner, else a leaf. `VocabBinding` is a cache's own join read: Out, not planned |
| M-9 | minor | D-2 and Codebase fit both list the leaves | **Fixed.** D-2 now points at Codebase fit |

### Executability

| ID | Sev | Finding | Answer |
| --- | --- | --- | --- |
| X-1 | blocker | T-1's writers and fixtures cannot be written (`citations.Create` does not exist; no Observation fixture; "no Artifact" contradicts graph cases; one link per graph) | **Fixed.** §8 has a case table naming each writer, helper and parent delete; the link case links a second Artifact and matches the delete by `artifact_id` |
| X-2 | major | STEP-1 does not say how the shared return tail splits | **Fixed.** Go core: the create branch returns early; the update branch uses `rowchange.Updated` |
| X-3 | major | AC-1.3 has no base snapshot | **Fixed.** AC-1.3 now says the existing suites pass unedited; T-1 holds keys and values |
| X-4 | major | The sweep's `col{` cannot reach zero | **Fixed.** The sweep keeps `optionalPointer`'s example and qualifies `cols` |
| X-5 | major | The metadata conversion has no named home | **Fixed.** Conversions: `store.value`, `store.layoutOf` |
| X-6 | minor | How `facetRows` is built | **Fixed.** D-4: `var facetRows = buildFacetRows()` |
| X-7 | minor | The entity id column per table | **Fixed.** Codebase fit names each row's entity id; `EntityID()` (D-1) |
| X-8 | minor | STEP-7's rg wording | **Fixed** |
| X-9 | minor | Small notes | No change needed |

## Round 2 (2026-12-16)

Both reviewers checked the round-1 answers: all hold, except M-2 (the layout and binding updates had been moved to Out, which the Floors do not allow) and M-1 (the link list). Maintainability: **Fits with changes**. Executability: **Ready with changes**, no blocker.

| ID | Sev | Finding | Answer |
| --- | --- | --- | --- |
| M-10 | blocker | Layout and binding updates still build their changes by hand beside `AuditFields` | **Fixed.** D-11: `rowchange.UpdatedKeeping` *(new)* diffs two `AuditFields` and keeps the owner ids as `{x → x}`; `layoutChange` goes; `bindingOrderChange` keeps its signature (`subjectvocab_test.go:564` compares with it) over the new builder; T-3; the Out row is gone |
| M-11 | blocker | `releaseObservation` is a second by-id release; `observationrow` is the one leaf unlike D-1 | **Fixed.** D-12: `observationrow` gets `EntityID` and `Scan`'s `extra`; `observations` joins `facetRows` (17 entries; its 14 columns match `AuditFields`, checked); `releaseObservation` calls `releaseRow`; a T-1 case. Observation updates' own diff: Out, not planned |
| M-12 | blocker | The graph link list scans the link row inline | **Fixed.** `graphrow.LinkColumns(alias)`; `sqlLinksSelect` and `list` use it (Conversions) |
| — | minor | `metadatarow` rows carry a bare owner column beside table types | **Fixed.** `Value` and `Layout` carry their `Table`, as `noterow.Row` does |
| X-13 | major | T-1 fixtures leave out grades, fields, vocabulary and the write actions | **Fixed.** §8 helper line names them and the actions |
| X-14 | major | How `Graph` and `observationNote` relate to the leaf rows | **Fixed.** Conversions: `Graph.row()`; `listNotesTx` returns `noterow.Row` and `observationNote` is deleted |
| X-15 | minor | Entity literals; partial note reads | **Fixed.** D-13: literals stay, T-1 catches a wrong one; partial reads are an Out row |
| X-16 | minor | `listLayoutByOwners` scans inline | **Fixed.** Named in Conversions |
| X-17 | minor | Steps 1–7 have no test of their own; commit split | **Fixed.** §7 says so: existing suites are their evidence, T-1 holds every row type; one commit per step |
| — | — | Line drift in Current state | **Fixed** |

## Verdict

No blocker open; no item To user. Status **Planned**.

**Cost.** The plan went from 3,755 words at round 1 to 4,430, inside the 4,500 budget. The growth is the scope the three blockers added (update builder, observation release, link reads); trimmed the Objective, US-1, Risks and Manual check.

---

# Re-plan (2026-12-16): one stored-row function

Rounds 1–2 above reviewed the per-table row-map design, which stopped at round 0 on an import cycle (ship log). The user chose one schema-driven function; the plan was rewritten. Rounds 3–4 review the rewrite.

**Verdict (re-plan):** Fits with changes — Ready with changes. Every finding answered; both To user items answered by the user.

## To user
- **M-5.** Should `date_values` and `depiction_values` record through `storedrow`? Writer recommended a later map row. **User (2026-12-16): add to S20-25.** STEP-8, D-8, D-12 and T-1's two value cases carry it.
- **M-11.** Should `optionalPointer` move onto `storedrow`, against the working rule's "they stay"? Writer recommended moving it. **User (2026-12-16): move it.** D-8, STEP-4 and the working rule carry it.

## Writer's own calls
- D-2: an INTEGER column records as Go `int`, not `int64`, so writer tests that compare with untyped constants stay unedited.
- D-1: `storedrow` is its own package rather than part of `core/database`.
- Claims and handles (M-1) join this PR, widening §3 by two tables and adding STEP-8 (10 steps).

## Round 3
Lint: 0 errors, 0 warnings. Maintainability (opus): **Fits with changes**. Executability (sonnet): **Ready with changes**.

| ID | Sev | Finding | Answer |
| --- | --- | --- | --- |
| M-1 | blocker | `releaseClaimRow` and the handle delete in `handle_gone.go` keep hand maps; the handle create omits `preferred_likeness_observation_id` | **Fixed.** §3 lists audited tables from `catalogmodel.FKs` `Audited` plus `observations` and `canonical_entities`; D-8 covers both releases; STEP-8 moves `identityclaims` and `canonicalentities`; T-1 has cases for both; §1 names the handle's new key |
| M-2 | blocker | `effects` `pkOf` would disagree with `IDColumn` | **Fixed.** D-4: `IDColumnOf` resolves `IDColumn`, then `PK`, then `id`; `pkOf` is deleted; T-2 checks it; a stop condition covers a path walk that changes |
| M-3 | major | The table list exists as `catalogmodel.FKs` `Audited` | **Fixed.** T-1 iterates it; `facetRelease.Table` and `FacetRowTables` are dropped |
| M-4 | major | `TableNamed` would be a third by-name loop | **Fixed.** STEP-1 moves `graphcache` `mustTableName`; `pkOf` goes in STEP-2 |
| M-5 | major | Owned value rows keep a second mechanism | **To user** — user: add to S20-25 (above) |
| M-6 | minor | `rowchange.UpdatedKeeping` is not needed | **Fixed.** D-7: `storedrow.Updated` wraps `rowchange.Updated` and adds the keep keys; T-4 is folded into T-2 |
| M-7 | minor | `AuditKey` beside `EntityOf` | **Fixed.** `AuditKey` dropped; `EntityOf` stays, `IDColumnOf` added |
| M-8 | minor | `sources.is_public` records int today | **Fixed.** Edges › Neighbors line |
| M-9 | minor | Put it in `core/database` | **Declined.** D-1's Rejected now gives the reason: `storedrow` holds its own lookups and tests, and every package imports the base |
| X-1 | blocker | T-1 from `4c9a53f04` relies on `facetRows` | **Fixed.** STEP-9 takes only `row_maps_test.go`'s cases and helpers; T-1's list comes from `catalogmodel.FKs` (M-3); unused imports go with the deleted test. The local branch stays until S20-25 lands (ship log) |
| X-2 | should-fix | Added-column subtest recipe | **Fixed.** T-1 names the order: `testCatalog`, `ALTER`, the `source_notes` case |
| X-3 | should-fix | Observation update read points and order | **Fixed.** D-7: read before the `UPDATE` after validation; the change keeps its place |
| X-4 | should-fix | The 14 `Bools` tables are not named | **Fixed.** §4 lists them; T-3's regex takes compound checks |
| X-5 | minor | Version bump and `completed.md` | **Fixed.** STEP-10 names the paths; the bump rides its commit |
| X-6 | minor | Sweep scope | **Fixed.** DoD excludes historical plans, ship logs and `completed.md`; `add-catalog-delete` :35 added. `metadataLevelFacets` stays (only its lists change) |
| X-7 | minor | Edges: short ids, `[]byte` in `Fields` | **Fixed.** D-2 states the invariant; Edges › Untrusted size covers `EntityID` |

Nits (logged): M-10 · the two recording changes appeared in the header and §1 (fixed in passing).

## Round 4
Maintainability (opus): **Fits with changes**; Round 3 answers hold. Executability (sonnet): **Ready with changes**.

| ID | Sev | Finding | Answer |
| --- | --- | --- | --- |
| M-11 | blocker | `optionalPointer` keeps `colJSON` and a hand update builder beside `storedrow` | **To user** — user: move it. D-8 gives its shape; STEP-4's check sweeps `col{`, `colJSON`, `colKind`; a stop condition covers `facet_order_test.go` and `sources`' BLOBs; the map rule reworded |
| X-R1 | blocker | T-1's harness cannot build the claim and handle cases | **Fixed.** T-1 gives each new case's recipe; `removal` gains `created` for the handle's earlier create revision |
| X-R2 | minor | Harness list and the added-column lookup | **Fixed.** T-1: sorted distinct `From`; `cases["source_notes"]` |
| X-R3 | minor | `DismissSuggestion`, `Reorder` lines | **Fixed.** :614, :679 |
| X-R4 | minor | `releaseObservation`'s own select | **Fixed.** D-8 names it as `releaseRow(tx, KindObservation, id)` |

Nits (logged): M-12 · `add-catalog-model` does not teach `Bools` (added to STEP-10) · M-13 · map rule and Ships list name only facet tables (reworded).

## Cost (re-plan)
Plan: 3,733 words at round 3, 4,369 at the verdict (scope widened by the user's two answers).

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 3 | maintainability | opus | 101k |
| 3 | executability | sonnet | 108k |
| 4 | maintainability | opus | 109k |
| 4 | executability | sonnet | 61k |
