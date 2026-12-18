# Date override below the Source

**Status:** idea only — not roadmapped.

A Source has one date of its own (`sources.date_value_id`: the original publication, or when the record was made). That works when the Source is one document. It does not work when the Source is a container whose parts were made at different times. This note is the home for letting an Artifact or an Evidence graph carry its own date that overrides the Source's for everything under it.

## Problem

The motivating case is a **photo album**. The researcher makes one Source for the album and one Artifact per photo (or one Evidence graph per photo or page). Each photo was taken, or published, on its own date: 1912, 1918, 1934. The album itself has, at best, a span or the date it was assembled.

Today the only date the app knows is the album's. So:

- a citation of a single photo prints the album's date (`{source.date}`), not the photo's;
- the Person page groups a person's claims by Source and shows the album's date on each group, not when that photo was made;
- anything that later reasons about "when was this evidence made" (sorting, age or period checks) sees one date for every photo.

The same shape shows up in a scrapbook, a family Bible's entries written over decades, a bundle of letters filed as one Source, a newspaper clipping file, or a microfilm roll holding several registers.

## Proposal

Add an optional **date override** at two levels below the Source:

- **Artifact** — one photo, one scan, one page.
- **Evidence graph** — one reading of part of the Source.

An Observation reaches its date through its Citation, which sits on one Artifact and in one Evidence graph. The date that applies to it is the **nearest one set**, walking up from the Citation: its graph, then its Artifact, then the Source. If none is set below the Source, nothing changes from today.

This is the same "nearest level wins" rule catalog metadata already follows ([`source-layer-data-model.md`](../source-layer-data-model.md) §5.5: a Citation reads its graph's value, else its Artifact's, else the Source's). The override should ride that one rule, not grow a second precedence order beside it.

## Shape to prefer (long-term)

- **Structured, not text.** The override is a DateValue (`date_values`), owned the way the Source owns its date: set and edited in place, released on clear or on delete. It carries the same Unknown / Supplied marks (`core/valuemark`) so a citation can still print "n.d." or square brackets for one photo.
- **Not an EAV metadata key.** `source_metadata`-style text stays text; the Source date became a first-class column for a reason ([Spike 15 decisions](../deployment-plan/archive/spike-15/README.md#decisions)). The override is that same first-class date at another level, e.g. `artifacts.date_value_id` and `evidence_graphs.date_value_id` with the mark columns, or one shared owner table if a third level comes.
- **One resolver.** A single function answers "the effective date for this Citation / Artifact / graph / Source" (date, mark, and which level it came from). Every reader goes through it; none re-implements the walk.
- **The built-in stays `{source.date}`.** Citation formats keep naming `{source.date}`; the resolver fills it from the nearest level, the way `{meta.key}` already reads the nearest level. No new placeholder, no format rewrite. (Open question below on whether a separate `{source.date:own}` is ever needed.)

## Readers to switch to the effective date

Found by a first survey; a plan should re-check.

- **Citation rendering** — `{source.date}` through `sources.CitationDate` / `sourcemetadata` builtins (`core/database/sourcemetadata/path.go`, `annotation.go`).
- **Metadata boards** — an Artifact's sheet and a graph's form show the date they inherit from the Source until the researcher sets their own, like any inherited field.
- **Person page** — claims grouped by Source show `SourceDate` (`api/ffi/handlers/person_detail.go`, `persondetail`); a group may now span several dates, so the grouping or the label needs a decision.
- **`sources.Record`** — the held record index carries one `Date` per Source (`core/database/sources/records.go`); it needs the per-Artifact and per-graph dates too, or a resolver beside it.
- **Sources list sort** — stays on the Source's own date (`date_sort_key`); overrides do not move a Source in the list.
- **Matching and Conclusions** — check whether anything reads the record date when weighing evidence; if so it should read the effective date.

## Open questions

- **Graph or Artifact first?** The metadata rule puts the graph nearer than the Artifact. Is that right for a date? A graph reading one photo agrees; a graph spanning several photos with their own dates would hide them. Maybe a graph override only applies when set, and the researcher sets it on whichever level matches their split.
- **An Artifact in several graphs.** An Artifact can be linked to more than one graph; each Citation still names exactly one graph and one Artifact, so the walk is well defined, but the Artifact's board can't show one inherited graph date. Confirm the board shows only the Source's date as inherited.
- **Citation level too?** Should a single Citation (one clipping on a scanned page of clippings) be able to override as well? Same rule extends one level down if so.
- **What the Source date means once children override it.** Keep it as the container's own date (album assembled c. 1935), or let the researcher leave it empty and show a span derived from the children?
- **Copy Source and Source move.** Do Artifact and graph overrides copy with them? (Likely yes, as their metadata does.)
- **Search.** Does the omnibar match an Artifact or graph by its own date?
- **Where it appears on screen.** The Source page date control has an obvious home; where does the Artifact sheet and the Evidence graph form put theirs, and how does it read "inherits 1935 from the album" vs "1918 (set here)"?

## Related docs

- [`source-layer-data-model.md`](../source-layer-data-model.md) §4 (`sources.date_value_id`, marks), §5.5 (metadata at four levels, nearest wins)
- [`structured-date-model.md`](../structured-date-model.md) (DateValues, single owner)
- [`citation-formats.md`](../citation-formats.md) (`{source.date}` built-in)
- [`source-structure-later.md`](source-structure-later.md) (other "a Source is really several things" ideas)
