---
name: add-audit-scope
description: >-
  Keeps Provenencia audit scopes (audit_transaction_scopes) correct. Use when adding a
  new audited table or EntityType passed to audit.Record, writing a delete change,
  adding an effect entry whose Source path feeds audit scopes, reading "last activity" /
  the Sources list "Updated" sort / updated_revision, or adding a new scope type
  (e.g. canonical entity).
---

# Audit scopes

Every revision is tagged with the aggregates it worked on in `audit_transaction_scopes`
(`scope_type`, `scope_id`, `audit_transaction_id`). "When did anything under X last change"
is then one indexed `MAX(revision)`, which survives deletes. Design:
[`docs/audit-revision-history.md`](../../../docs/audit-revision-history.md) § 4.1.

Scopes are **derived from the effects registry**, never tagged by callers. `writes.Run` calls
`effects.Resolve` once and passes the `Set` to `audit.Record`, which stores one row per id each
entry of `effects.Scopes` (`core/database/effects/scopes.go`) names. `Record` does not resolve,
so a test that calls it resolves first (`effects.Resolve(tx, changes)`). The display cache reads
the same `Scopes` list to keep last activity current. There are two scope types:

- `source`, from `Set.SourceScopes` (the `Effect.SourceScope` path; `Effect.EvidenceGraph` is a different job, the Evidence graphs whose loaded rows a change moves: what graphcache drops; citation counts, citations-by-artifact and graph progress are `Effect.Reads`) ([`effects.Resolve`](../../../core/database/effects/resolve.go)): the Source
  row and everything under it (notes, metadata, layout, credibility, artifacts and their
  files, subjects, citations, observations, their notes and values).
- `canonical_entity`, from `Set.HandleScopes` (the `Effect.HandleScope` path): work on a
  handle (a Person, Event, Place or Organization, or an association): its row, its claims, and evidence on a member
  Subject. It is separate from `Effect.Handles`, which is the recompute set and also fans out
  on vocabulary, credibility, and uncertainty edits that are not work on the handle.

## New audited entity type (the common case)

A new `EntityType` string passed to `audit.Record` (or a new audited table recorded through
`storedrow`) needs an audited effect in
[`core/database/effects`](../../../core/database/effects/registry.go). `Record` rejects an
unknown type and an `Unaudited` row (`ErrInvalid`). `TestResolversCoverEveryEntityType` parses
`core/` so a missing effect fails CI before runtime.

An entity whose effect is `Unaudited` (`subject_position`, `file_derivative`) is not recorded.
An all-`Unaudited` list commits without a revision. In a mixed list, `Run` drops the `Unaudited`
rows before `Record`, so they are stored with the revision and are not recorded.

An owned value row (`date_value`, `name_value`, `depiction_value`) uses `effects.ownedValue`; a value row a second kind of owner holds in its own column (a Source's `sources.date_value_id`) passes that owner's path (ending at `sources`) as a trailing `sourceOwners` argument, so an in-place edit reaches that owner's scope and moves that Source's `source_records` (`"date_values": ownedValue("date_value", "value_date_id", inbound("sources", "date_value_id"))`). A depiction's image `file` row is audited; thumbnails (`file_derivative`) stay `Unaudited`. See `add-depiction-value`.

Source scopes come from the effect's `SourceScope` path, not a hand resolver. The Source records entry (`sources.Records`) and the app's page inputs read the `source_records` read, which `sources`, `artifacts`, `source_credibility_assessments` and `date_values` (through `ownedValue`'s Source owner) set; a table the Source record gains adds its `source_records` path. Those tables keep their `SourceScope` paths for the audit. `source_boards` is the read of the metadata boards a Source's page holds: the Source's `source_metadata` values set it, keyed by `source_id`, and a `source_type_id` update of the Source (the board's suggestions follow the type) sets it too. `field_boards` is keyed by a metadata field: an update of the field sets it, and the app reloads the cached pages and lists whose boards hold the field, as for a deleted field. `source_holdings` is the narrower read of what a Source holds: `artifacts` (a create, a delete, a changed `source_id` or `file_id`) and `evidence_graphs` (a create, a delete, a changed `source_id`) set it with `onField`, so a label or a graph-name edit reports nothing; the Source page's workspace and the Sources list row follow it. Set `EvidenceGraph` too only when the graph cache loads the table's rows (and `GraphRowsInReply` only when every write of the table replies with its rows as the graph read builds them, or names what it deleted, so the app patches its cached graph instead of reloading it; the three owned value tables and `observations` do), and `Reads` only when a keyed read (citations, graph progress, `source_records`) does; name only the graphs the change moves, never every graph of the Source.

| Row shape | Effect |
| --- | --- |
| Carries `source_id` | `SourceScope: field("source_id")` |
| Hangs off an artifact / citation / observation | `SourceScope: up(...)` along that chain (a metadata level's tables: built from `catalogmodel.MetadataTables` by `effects.metadataEffects`; only extras such as `Search` or `EvidenceGraph` are a partial literal) |
| Referenced by another row (values, files) | `SourceScope: chain(inbound(...), ...)` |
| Vocabulary or conclusion layer | no `SourceScope` path — a deliberate decision, not a default |
| Work on a handle (claim, member evidence) | `HandleScope: ...` along the chain to the handle id |

## Verify mode counts rows

In verify mode (`PROVENENCIA_GRAPH_VERIFY=1`, the gate's `go-verify` leg) a write returns a change
for every row it adds or removes in an audited table, or `writes.RunChanges` fails it with
`ErrUnrecordedRow` before COMMIT. A derived row of an audited table (a thumbnail's `files` row) is
returned through `rowchange.Unaudited`: it is counted, and the audit and `effects.Resolve` skip it.
Updates are not compared.

## Write changes so they resolve

- **Create / update** changes may carry only the changed fields. The path falls back to the
  live row by `entity_id`.
- **Delete** changes must carry the parent FK (`source_id`, `artifact_id`, `citation_id`,
  `observation_id`, …) in `rowchange.Deleted(...)`. The row is gone by `Record` time, so the
  fields are the only link. Children released in the same revision (notes before their
  citation; an Artifact's or graph's metadata before the Artifact or graph) reach a deleted
  parent through that parent's delete change (the ghost map). Every hop of a path reads it: the
  second hop of `up("artifact_id", "source_id")` takes `source_id` from the deleted Artifact's
  delete change, so the parent's delete change must carry it.
  Pin a released child table's scope against the real owner delete with `effects.SourceScopeOfChange` in an `effects_test` test (`released_metadata_scope_test.go`).
- A `rowFacet(...)` records every column through `storedrow`, so its FK column is in the delete change for the same reason. A table whose key is composite and has no `id` names the column its change's `EntityID` carries as `Effect.IDColumn` (`effects.IDColumnOf` answers it).
- A row that moves between parents (update with `old` ≠ `new` parent id) scopes to both.

## Read "last activity under X"

```sql
SELECT COALESCE(MAX(t.revision), 0)
FROM audit_transaction_scopes sc
JOIN audit_transactions t ON t.id = sc.audit_transaction_id
WHERE sc.scope_type = 'source' AND sc.scope_id = ?
```

In code, read it from the display cache: `c.Graph().Activity(effects.ScopeSource, id)` (or
`effects.ScopeCanonicalEntity`) returns the revision and its time. The first read of a scope type
loads every id with one grouped query (`graphcache/sql.go`); `OnCommit` then moves the loaded map
forward from the commit's own revision and time, so a list load never scans the history. Fill it
onto returned copies (`sources.List`, `conclusionsummaries.List`), never into the cached
display rows or the throwaway graph search composes during a write. Do **not** join
`audit_changes` on `entity_type = …` for this — it misses children and deletes.

## New scope type

1. Add a const next to `ScopeSource` in `effects/scopes.go`, an `effects.Set` field for its ids,
   and an entry in `effects.Scopes`.
2. Add an `Effect` path field (as `HandleScope` is), listed in `Effect.paths`, and fill the
   `Set` field in `Resolve`. One change may yield several scopes. Revisit each effect that has
   no path on purpose.
3. Read it with `Graph.Activity(scopeType, id)`; the cache and `audit.Record` pick the type up
   from `effects.Scopes`.
4. Backfill existing history with `INSERT OR IGNORE … SELECT` in the next migration
   ([`add-catalog-migration`](../add-catalog-migration/SKILL.md); `000036.sql` is the
   pattern). Per that skill, **no migration test** — test the effect path.

## Tests (table-driven)

- Stored scopes of each type match `effects.Scopes` over `effects.Resolve`:
  `core/database/audit/scopes_effects_test.go`.
- The activity cache: `graphcache` `TestActivity`.
- End to end — real write path, then "only its owner's revision moved":
  `core/database/audit/scopes_test.go`.

## Do not

- Tag scopes by hand at call sites or add an "extra scopes" field to `audit.Revision`
- Give `scope_id` an FK (it is polymorphic, like `audit_changes.entity_id`)
- Scope conclusion-layer work (identity claims, canonical entities, promote) to a
  Source — decided: it does not move a Source's "Updated" revision
- Drop a parent id from a delete change to "keep the diff small"
- Add a hand-written resolver map. A recorded entity is an audited effect
  (`effects.Scopes` lists scope types, one entry each; it is not an entity map).
- Make `audit` resolve scopes, or query the scopes per list load; `Record` takes the `Set`.
