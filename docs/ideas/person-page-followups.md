# Person page follow-ups

**Status:** idea only — not roadmapped. Low-priority Person page items from the 2026-11-08 audit (at `4f111efd9`; deleted when Spike 16 closed, in git history), parked by the user the same day. P-18 and P-19 went to Spike 16 Batch 6 (S16-47, S16-46; 2026-11-17). Pull one in when the code it names next changes, or as a batch of an odds-and-ends spike.

## The Conclusion lists hide a refresh failure too (map review K-2)

`ConclusionListPresentation` (`ConclusionListPage.swift`), behind the four Conclusion lists, is built from `QueryHandle.read` and `isFetching` like the detail page was, so a failed reload behind a list keeps the old rows and says nothing, and its error `PVCallout` (`PVListPageArea.failureArea` in `PVListPage.swift`) has nothing to press. Spike 16's S16-04 added a `QueryHandle` reading with the refresh failure beside the value and moved the Conclusion detail page onto it (`QueryHandle+RetryCallout.swift`). **Shape:** the lists adopt the same reading and the kit's `PVRetryCallout`. It changes chrome on four list pages, so it needs a brief.

## A record links line over a pair or entity cap is silent (S16-01)

A record links line over `MaxPairWork` or `MaxEntityMembers` keeps 0 facts and nothing says so (S16-01 reports only `MaxReadWork`). **Shape:** if wanted, a flag on the pair beside `not_counted`, drawn as part of the diagram's partial note.

## Nothing caps how many Evidence graphs one person spans (S16-01)

Nothing caps how many Evidence graphs one person spans; the Person page reads are linear in it (S16-01). The real Scale is 50. **Shape:** if a crafted project needs it, one more cap beside the records-per-graph one.

## The record links read repeats the claims read's graph rows

The record links read (`RecordLinksGraph`) repeats the claims read's graph rows, and Swift joins the two reads for the diagram's labels and locations. Make the claims read the one owner of graph labels, so the record links read returns graph ids (in claims order) and pairs. `RecordLinksGraph` still carries `graph_ref`, `graph_name` and `source_title` (`engine.proto`), and Swift still labels the diagram's nodes from them while taking locations from the claims read (`PersonRecordLinksContent.swift`). (P-22, Person page audit)

## The Family content builds sibling groups inline

`PersonFamilyContent.init` is about 230 lines; a sibling-groups builder beside it would leave the init to place the groups.

## A value row's Show more names no row

`ReconciledValueRow` folds with `PVShowMoreRow`, whose label is only the count (`L10n.DesignSystem.showMoreRowLabel`), so VoiceOver hears "Show 20 more" with no field name.
