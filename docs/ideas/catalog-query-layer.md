# Catalog query layer

**Status:** idea only — not roadmapped. What is left after Spike 16's slice 6g ([decisions](../deployment-plan/archive/spike-16/README.md#decisions)) took the Source delete, the `CatalogLastUpdated.swift` split and the effects memo (2026-11-24). No user-visible change; pull it in when a feature next changes that code.

## Swift mutations beside a write's effects

After S16-70 a Source or Source type delete reaches the Swift query cache only through the engine's `WriteEffects.deleted`. Other writes still send a client mutation beside their effects: `.createdSource` and `.changedSourceType` (the Sources list's new row and page shell, a Source page's suggested rows), and a field relabel or delete (`.updatedMetadataField`, `.deletedMetadataField`, S14-17), which marks every visited Source page stale. Each could become a registry line, as the delete did, once the engine reports what the mutation names. (S13-37 plan.)

A Source create reaches the Sources list twice: through `sourceRow()` and through the `source_holdings` re-read.

The Persons, Events and Places lists could drop a deleted handle's row through `deletedRows(_:of: .handle)` instead of an empty re-read.

## Evidence graph keys live for the window

`.evidenceGraph` keys (`CatalogQueryRegistry.swift`) declare no `deletedWith` and are not counted by the hidden-entity cap (`isEntityPage` reads `deletedWith == .handle`), so a visited graph's rows, snapshot, card text and composer vocabulary stay until the window closes, even after the graph or its Source is deleted. The slot is S16-70's: `evidence_graphs` declares `Deleted: onDelete(self())` in `effects/registry.go`, `CatalogDeletedEntity` gains `evidenceGraph`, the key declares `deletedWith: .evidenceGraph`, and the hidden cap counts graph keys. (S16-27 review)
