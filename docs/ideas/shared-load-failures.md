# Shared load failures

**Status:** idea only, not on the roadmap. Raised by the user on 2026-12-16, during S19-16's manual check ([#1291](https://github.com/Jake-Robins-Studios/provenencia/pull/1291)): a failed read of a list every page shares is a project-level failure, but each page reports it on its own, if at all.

## What is true today

The workspace session caches one copy per open project of the lists many pages read: the Properties list (`propertiesWorkspace`), the connect rules, the Sources list, the Source types and the metadata fields, among others (`CatalogQueryKey`). Nothing reads them when the project opens. The first page that needs one starts its read (`PlaceRegistry` specs and each model's `prepare()`). When the read fails, the handle holds the failure for every reader until something reads it again.

Each page decides what to do with that failure:

- **Evidence graph.** A failed Properties read shows in the canvas's read-error callout beside the graph rows and the cards' cells, with Read again (S19-16, USR-1). A failed connect-rules read posts a toast once the page has loaded ("Connect is unavailable").
- **Promote.** Reads only the Properties list's value (`PromoteModel.propertiesKey`), so a failed read is silent.
- **Other pages.** Not surveyed. Each reader of a shared list needs checking.

So a single failure can be reported on one page, missed on another, and shown again in a different way on a third.

## The idea

Report a failed read of a shared list once, at the workspace level, with Read again, so no page has to handle it on its own. A page would then handle only the reads it owns (the graph's rows and cells, a Source's own rows).

## Questions

- **Which lists count as shared.** Is it every project-wide `CatalogQueryKey`, or only those that break other pages when missing (Properties, connect rules)?
- **Where it shows.** A workspace banner, the window's notices, or a toast that stays until it is read again?
- **When it shows.** On the first failed read, or only while a page that needs the list is open?
- **What the pages keep.** Does the graph's callout stop naming the Properties list once the workspace reports it? Does a page still disable the actions that need the list (Add row, Connect)?
- **Reading them at open.** Should the project read the shared lists when it opens, so a failure shows before any page needs them?
