# Performance possibilities

**Status:** idea only — not roadmapped. Small speed-ups that reviews found in code their PR did not touch. Nothing here is slow enough to notice today, or the slow case is rare; **measure before pulling any of these in.** Person page work has its own file: [`person-page-performance.md`](person-page-performance.md).

## The formats preview picker rebuilds its options on every redraw

The "Preview with" picker in a Source type's formats editor (`SourceTypeFormatsSection.swift`, the `PVComboBox` in the preview field) builds its options inline in `body`: `sources.map { PVComboBoxOption(value: $0.id, label: $0.title, subtext: $0.ref) }`. Every redraw of the section — typing in a format, picking a Source, a preview reply landing — maps every Source of that type again.

The list is only the Sources of one type (`SourceTypeFormatsModel.previewSources`, from the cached `.sourcesOfType` derived value), so it is usually short; the cost shows only when one type holds thousands of Sources.

Fix shape: the one S15-25 used for the Move dialog's target picker (PRF-1). Build the options once per list change through `session.derived`, with `.sourcesOfType` (the type id in `extra`) as its input, and have `body` read the cached array. (S15-25 review PRF-1, 2026-11-22)

## A depiction's Citation locator is parsed per Observation

`depictionvalues.FromJoin` calls `depictionvalue.Readable`, which validates the Citation's locator JSON once for every depiction Observation (locator bytes × depictions), from `graphfill`, `observations` and `autoreconciler`. `graphfill/load.go` already parses each Citation's locator once (`locator.ArtifactPage`, the `citationWords` cache); the depiction read can take its region from there.

## A new name at the top of a place tree re-reads everything below it

At 16,000 persons, where one country holds 78% of the located events (S18-41's timing project, `TestLargeSourcePerf/at 16,000 persons`), a name the country did not have takes about 13–17 s and touches about 40,000 rows. This happens whether the name comes from promoting a card into the country ("Dominion of Canada" into "Canada") or from a toponym observation on a card already promoted into it. Every row whose place text includes the country is re-read, though the shown name may not change. Promoting a card named as the country already is takes 53–66 ms and touches 1 row. The cause is not traced: the place chains and the search input index are the readers to check first.

Not fixed (user, 2026-12-05). Country-level places are rarely recorded under different names. The [place gazetteer service](place-gazetteer-service.md) would also spare researchers from writing evidence for them by hand. Measure again if the gazetteer writes name variants onto large places.

The same cost appears at city size and is accepted (user, 2026-12-05). At a place of 2,000 events, `TestListMergeMatchesReloadPerf` W4 (a place promoted under the city) and W5 (a toponym on the city) read 44–53 ms against the 30 ms target, under their 250 ms ceiling.

## A proposal at a busy place compares every canonical link there

A warm proposal of a Source whose births sit at a place of 2,000 events takes about 270 ms, cold about 340 ms (`TestBusyPlacePerf`, budgets 750 ms and 1 s), against 26 ms on the realistic project. `graphalign` compares each unplaced neighbor against every canonical link at the place (30 × 2,000 through `segmentcompare.CompareNeighbor`; `core/graphalign/align.go` `corresponding`, `segments`, `compareSegments`). Fix shape: narrow the candidates before comparing. The speed is accepted for now (user, 2026-12-05). It was map row S18-42, descoped that day. The comment on `TestBusyPlacePerf`' proposal ceilings in `core/database/promotealign/perf_test.go` still says S18-42 brings it under `budgetWarm`.

## Un-promoting a hub, and a new spelling on a busy organization

From the [2026-12-07 app-wide audit](../deployment-plan/spike-20/app-audit.md) (L4), parked 2026-12-07. Both are rare writes on large records.

- **Un-promoting a person or an organization with hundreds of links takes 0.8 to 1.4 s.** `identityclaims.UnfileBridges` (`core/database/identityclaims/bridgefile.go:159`) and the facet release (`core/database/deleteimpact/facets.go:86` and `:266`) work one bridge at a time, each with its own reads. A batched read of the bridges to unfile would cut it.
- **A new spelling or label on an organization with 300 events re-indexes every event.** Each event's search document holds the organization's name through its title (`core/database/conclusionsummaries/compose.go:1191`, `core/database/searchindex/inputs.go:118`), so every one is written again, as a place's new name does for its events (above). S18-40Q narrowed a lookup of the same kind at a busy place.

## A cancelled omnibar search still runs in Go

A Find query the researcher has typed past is cancelled in Swift, but its `SearchCatalog` call still runs to the end in Go and holds the catalog session meanwhile. The 16-word cap bounds each call; cancelling would also drop the stale ones. (S18-21Q)

## A Source page reads one File row per Artifact

`listArtifactsProto` (`api/ffi/handlers/artifacts.go`) builds each Artifact through `artifactProto`, which reads its File row on its own (`files.LookupWithPath` after S20-03), and `thumbnailPass.need` adds two more reads per Artifact through `derivatives.Plan`. A page of 500 Artifacts makes about 1,500 single-row reads. `files.LookupMany` and `RelPaths` already batch by id, and `sourceCoverThumbnails` (`thumbnails.go`) shows the batched shape: a many-row reader that returns each File with its path would let the page read once, with `RelPaths` as its projection. (S20-03 plan review, 2026-12-07)

## A field write reloads the Source types list

The Source types list follows `source_vocabulary` (`CatalogQueryRegistry.swift`, the `.sourceTypesList` arm), which a metadata field create, relabel or delete also reports, and the list is not marked stale when hidden. So each field write on the Metadata fields page re-reads the whole types list if it was ever opened, though no type row shows a field. A type's own writes already patch its row (`.createdSourceType`, `.updatedSourceType`, `deletedRows`). Fix shape: report a field write and a type write as two lists, or mark the hidden types list stale. Seen while planning S20-26 (2026-12-10), which stopped the Metadata fields list following `source_vocabulary` and left this list as it was.

## The likeness viewer holds three full-size photos

The gallery viewer (`ConclusionPictureViewer.swift`) keeps the decodes of the shown likeness and both neighbours (`heldFiles`), and decodes each whole photo at full size through `BoundedImageDecode.decode` with `ImageDecodeLimits.artifact`, bounded only by the header gate's 256,000,000 declared pixels. S20-31 measured a 24 MP camera photo: 175 ms to decode, about 96 MB held, so about 290 MB for three (by arithmetic, not read from a memory gauge). Archival scans are larger: an 11×17 page at 600 dpi is about 67 MP (about 270 MB decoded) and a 200 MP scan about 800 MB, so three neighbours cut from three large scans could hold 0.8–2.4 GB while the viewer is open. The band shows the photo at most about 950 pt tall. Not measured at that size.

Fix shape: decode the whole photo with ImageIO's thumbnail at a maximum pixel size, sized to the band's longest edge times the backing scale (as `ThumbnailCache` does for its smaller decode), so the outline maps onto the smaller raster unchanged; or hold only the shown likeness's whole decode and prefetch the neighbours' crops. Either replaces S20-31's D-14 (decode at full size). (S20-31 review PRF-1, user, 2026-12-16)
