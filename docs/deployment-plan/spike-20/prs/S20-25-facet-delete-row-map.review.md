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
