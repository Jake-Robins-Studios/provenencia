# Spike 18 — Odds and ends

**Done** (closed 2026-12-07). The third odds-and-ends spike: eleven batches taken from the 2026-12-01 app-wide audit, each landing on its own. Unsaved work is asked about however the researcher leaves, a page's own save patches the cache, a project that will not open stays on choose-file, stored originals are read-only, and the cache check is a gate. Live models: [`macos-client-patterns.md`](../../../macos-client-patterns.md), [`catalog-caches.md`](../../../catalog-caches.md), [`source-layer-data-model.md`](../../../source-layer-data-model.md), [`application-stack.md`](../../../application-stack.md), [`user-identity-model.md`](../../../user-identity-model.md), [`promote-graph-alignment.md`](../../../promote-graph-alignment.md), [`citation-formats.md`](../../../citation-formats.md), [`design-system-layers.md`](../../../design-system-layers.md), the kit's [`README.md`](../../../../macos/App/DesignSystem/README.md), [`add-workspace-place`](../../../../.agents/skills/add-workspace-place/SKILL.md), [`add-workspace-location`](../../../../.agents/skills/add-workspace-location/SKILL.md), [`add-catalog-query`](../../../../.agents/skills/add-catalog-query/SKILL.md), [`add-searchable-kind`](../../../../.agents/skills/add-searchable-kind/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md), the [maintainability lens](../../../../.agents/skills/review-pr/lenses/maintainability.md), [`catalog-queries.mdc`](../../../../.cursor/rules/catalog-queries.mdc), [`swift-tests.mdc`](../../../../.cursor/rules/swift-tests.mdc).

## Decisions

- **One list of unsaved work for the window, and one leave check.** Every way of leaving asks it: navigation, Close project, Sign out, the window's close and Quit. An entry is asked by the check or asks itself (a sheet, the composer), innermost first; a save in flight holds the leave until it settles.
- **An inline draft outlives a reload.** It lives in one kit type from Begin to its own Save or Cancel; a saved value that changes underneath leaves the draft.
- **A page's own save patches its rows in the cache and reloads nothing.** The page reads the cached value and keeps no copy; a list's own write uses a declared patch; only a whole reload clears a failure.
- **A page leaves only when its entity is gone.** Any other failed read stays on the page with the error and Try again.
- **A derived value's inputs are the keys whose change it shows.** Card positions are cached apart from a graph's content, and usage counts apart from the vocabulary; a graph's cached values leave with the graph.
- **An unreadable identity file is a missing one.** The workspace mounts only on an opened project; Close project keeps the identity; Sign out asks; a session closes before it is forgotten.
- **Stored originals are read-only, and Open hands the other app a copy.** A commit is on disk when COMMIT returns; after COMMIT nothing fails the call, except a Verify mismatch in verify mode.
- **A crafted cost gets one cap, checked before the work.** The decode budget counts bytes, not pixels; search reads the first 16 words.
- **A Promote ranking is kept with the values it ranked,** and alignment does not depend on the order of its inputs.
- **A read, a search document and a handle path follow every write that changes what they show,** held by a registry test over the search projectors' columns.
- **Verify covers every cache and is a gate,** and a cache read inside a write is an error. Timing tests run on a project in the dogfood project's shape at the Scale.
- **Guidance names only what production calls.** Every cache updates from a signal, every handler write goes through `writes.Run`, and an unrouted folder is a finding against the reviewer routes.
- **The kit speaks; call sites do not opt in.** Error text, danger callouts and the popup list's highlighted row announce themselves.
- **One place fills a citation's built-ins.** The test fake holds data, not rules, and is scripted through one hook keyed by `CoreMethod`.

## Refused

- **A guard per page:** about seven hand-written guards, with sheets and saves in flight still outside.
- **Save on blur:** no Cancel, unfit for multi-line text, and Promote and the Source type page would still need the check.
- **A second confirm over a dirty sheet:** the sheet's own question is the one the researcher already knows.
- **An invalid field's mark that is not colour, and its VoiceOver error:** dropped by the user (2026-12-07); the brief was never written.
- **Narrowing a busy place's proposal comparisons:** fast enough (user, 2026-12-05); in [`performance-possibilities.md`](../../../ideas/performance-possibilities.md).
- **The audit items the user did not keep** (2026-12-01): every Citation composer item, the medium items not picked and the low items no kept PR overlapped. The audit is in git history (2026-12-01, at `973812f`).

## Leftovers

| Item | Home |
| --- | --- |
| A card dropped before the graph's positions load snaps back with no loading sign | [`evidence-graph-followups.md`](../../../ideas/evidence-graph-followups.md) |
| Close project can re-warm the catalog it is closing | [`project-open-and-close.md`](../../../ideas/project-open-and-close.md) |
| Close project's busy state untested | [`unsaved-work-followups.md`](../../../ideas/unsaved-work-followups.md) |
| The composer's saves in flight; the graph rows reading positions | Spike 19 (S19-17, S19-16) |
| A deleted graph's citation lists and camera | Spike 20 (S20-11) |
| A cancelled omnibar search still runs in Go | [`performance-possibilities.md`](../../../ideas/performance-possibilities.md) |
| A timing test in `CatalogListMergeTests` that failed once | [`performance-tests.md`](../../../ideas/performance-tests.md) |
| A leave reporting the metadata board's earlier refusal | [`metadata-board-redesign.md`](../../../ideas/metadata-board-redesign.md) |
| A second form draft on the Source type page; a successful Try again dropping the keyboard | Already in [`kit-layering.md`](../../../ideas/kit-layering.md) |
| The Artifact delete's client mutation; a format write's field usage | Already in Spike 20 Batch 9 ([S20-26, S20-27](../../spike-20/deployment-plan.md#batch-9--writes-say-what-they-changed)) |
| A silent "Used on" failure | Already in [`properties-and-terms.md`](../../../ideas/properties-and-terms.md) |
| The common-surname re-rank | Already in [`promote-ranking.md`](../../../ideas/promote-ranking.md) |
| Search kinds owning their columns | Already in [`search-index-followups.md`](../../../ideas/search-index-followups.md) |
| The fake's remaining engine rules | Already in [`swift-test-fixtures.md`](../../../ideas/swift-test-fixtures.md) |
| The Conclusion lists' refresh failure | Already in [`person-page-followups.md`](../../../ideas/person-page-followups.md) |
| A new name at the top of a place tree | Already in [`performance-possibilities.md`](../../../ideas/performance-possibilities.md) |
| A slow crafted-places test | Already in [`performance-tests.md`](../../../ideas/performance-tests.md) |
| More trap shapes; anchors and a link gate | Already in [`workflow-token-reduction.md`](../../../ideas/workflow-token-reduction.md), [`plan-docs-tooling.md`](../../../ideas/plan-docs-tooling.md) |
| Dropped by the user: focus after Keep editing on the metadata board (2026-12-01); a failed note add scrolled to with no error, Add field replacing an open edit, Source types and fields on the used-by key (2026-12-02); folding the graph's two connections (2026-12-05); Sign out keeping damaged identity copies (2026-12-03); a schema check before migrating; a descriptor walk for object paths | Dropped (user; dated where the log gave a date) |
| Dropped: the metadata board's own announce shape (the board is being redone); code, comment and test nits; manual checks the logs left to the user, whose PRs merged | Not worth a PR; no behavior change (2026-12-07) |
