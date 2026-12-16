# Spike 16 — Odds and ends

**Done** (closed 2026-11-30). The second odds-and-ends spike: nine batches of audit fixes, cache work, small features and dogfood UX, each landing on its own. Its largest batch made the catalog's caches entities and results per key, updated exactly on commit, so readers compose answers instead of rebuilding them. Live models: [`catalog-caches.md`](../../../catalog-caches.md), [`structured-date-model.md`](../../../structured-date-model.md), [`matching-model.md`](../../../matching-model.md), [`macos-client-patterns.md`](../../../macos-client-patterns.md), [`seeded-vocabulary.md`](../../../seeded-vocabulary.md), [`design-system-layers.md`](../../../design-system-layers.md), the kit's [`README.md`](../../../../macos/App/DesignSystem/README.md).

## Decisions

- **Crafted fan-out is capped, not engineered.** A cost only a crafted project reaches gets a fixed cap checked before the work: an event's places, a life row's owners, kin per role, a couple's marriages, records per Evidence graph. The record links read is bounded and says when it is partial.
- **A refresh failure is read beside its value.** A section that fails to reload keeps its rows and shows Try again above them; every outcome on a page is spoken.
- **A life marker's position is one value.** It sits after or before one row; a placeholder death sits before the person's own first dated burial or funeral.
- **One paged fold.** Show more reveals a page of 50 and moves focus to the first item it reveals; the Timeline builds only what it shows.
- **The point of a cache is simpler code.** The catalog caches entities and results per key in Go memory and composes answers at read time. More code in the cache layer is welcome when it moves construction out of the readers.
- **One cache registry, two ways to fill.** Every Go cache is a keyed or whole entry in `graphcache`; each names the signal that updates it and updates exactly; none empties itself on any write; Verify checks every cache; memory is budgeted and growth is measured.
- **No new persisted projections, and no Go cache for a view that is one query.**
- **Swift caches one value per view, follows the inputs it reports and shows it stale while refreshing.** A derived value is built once per change of its inputs.
- **A link with one record at both ends is crafted data,** refused where links are read.
- **A test run shows no window and touches no install.**
- **As of is a fourth event date Property,** not a new DateValue kind, on every event, any qualifier, new catalogs only. An as-of reads as "under way at x"; a closed as-of counts toward a lifespan, and none dates a birth or a death.
- **One dating per event, derived in Go and sent on the wire.** As-ofs alone make a span open on both sides; the Timeline, lists and order read the same dating.
- **One window, and closing it quits.** Nothing is built for a second window.
- **The kit owns popups and lists.** One popup presenter with shared closing rules; one popup list under the combo box and the omnibar; one toast stack per window; the Conclusion lists are native lists and the Sources list a native table; a repeated letter walks a select's matches; a section count is a localized plural, hidden at zero.
- **History restores a scroll offset, not a row.** Back restores a section's scroll and focus, not its folds.
- **One read querier and one write querier,** in a leaf package; every seed writes through `writes.Run`; one change builder.
- **A Source or Source type delete is learned from the engine only.** The effects memo lives for one change.
- **An event's places reconcile by their records;** a seeded citation format is written to find the record again.
- **Family groups siblings by their parents** and shows a couple's marriage from its events.
- **The Add and Copy sheets share one set of Source fields.** A new Source and its parts are one write; the Copy request carries values, not ticks; a copy's metadata is the original's with the sheet's draft over it; the engine lays out the board; Swift carries the marks it reads.
- **One date form in every host.** No Reads as, the time fields always show, the latest bound is typed and never filled in, and Tab starts at Year.

## Refused

Memoising and re-shaping the Person page for speed before real data shows the cost. Persisted projections (stored summary rows, a canonical links table, stored shortlist keys). A catalog-wide kinship index.

## Leftovers

| Item | Home |
| --- | --- |
| Evidence graph keys that live for the window | `ideas/catalog-query-layer.md` (deleted 2026-12-10, when Spike 20 took what was left) |
| A depiction's Citation locator parsed per Observation | [`performance-possibilities.md`](../../../ideas/performance-possibilities.md) |
| The graph index's read-only rule and progress | Fixed 2026-12-16 (the comment in `evidencegraphs/index.go`); `graph-cache-followups.md` deleted |
| The sheets' unannounced date line; the Copy sheet's board stops | [`source-page-followups.md`](../../../ideas/source-page-followups.md) |
| The Family content's inline sibling groups; a value row's unnamed Show more | [`person-page-followups.md`](../../../ideas/person-page-followups.md) |
| A Platform formatter importing SwiftUI | [`value-formatting.md`](../../../ideas/value-formatting.md) |
| Pressed dim on focus-ring buttons; the context menu's key list | [`kit-layering.md`](../../../ideas/kit-layering.md) |
| Copied test helpers; unchecked bridge toast words; navigation temp folders | [`swift-test-fixtures.md`](../../../ideas/swift-test-fixtures.md) |
| A prefetch of a person's other sections (descoped, not refused) | [`person-page-performance.md`](../../../ideas/person-page-performance.md) |
| Several workspace windows and sync (parked, not refused) | [`multiple-windows-and-sync.md`](../../../ideas/multiple-windows-and-sync.md) |
| The Person page audit's unscheduled items | Already in [`person-page-performance.md`](../../../ideas/person-page-performance.md) and [`person-page-followups.md`](../../../ideas/person-page-followups.md) |
| Dropped by the user: notices failing together, focus after Try again (2026-11-10); a one-shot graph loading a city's links (2026-11-12); a held-error test hook (2026-11-15); a fuzz target for `CitationDisplay` (2026-11-29); `TestLargeSourceBudgets` wall-clock misses (2026-11-27); late rows taking the omnibar caret, a second Home/End handler, scroll to the top (2026-11-23); an AppKit table for exact heights, a height estimate (2026-11-25); focus restore after a failed save, a popup screen clamp, the early unsavable line (2026-11-28); flaky tests deleted | Dropped (user, dates given) |
| Dropped: the scroll memory's accepted simplifications (an AXPress, a remount, a late fit); the header band's notice gap on Event and Place; a visible list copying once on its first remove; two CI flakes on a 2 s `waitUntil`; `TestLifelineOrderLargeBudget` over 2 ms under load; code, comment and test nits | Not worth a PR; no measured cost (2026-11-30) |
