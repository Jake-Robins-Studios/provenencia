# Dates as metadata

**Status:** direction decided (user, 2026-12-18), not scheduled. It's a large feature, and when to do it is still open. **It ships with the [metadata board redesign](metadata-board-redesign.md)** as one project: dates become a kind of value the board enters, and the redesign is rethinking that board, so they are planned and deployed together.

**The path forward:** remove the Source's first-class date. Every date a researcher files (the Source's, an Artifact's, an Evidence graph's or a Citation's) is a value of one reserved, seeded metadata field of a new `date` data type, inherited nearest level first like any other metadata. Every date row stores its own sort key, and the Sources list sorts by joining to it.

## Problem

A Source has one date of its own (`sources.date_value_id`: the original publication, or when the record was made). That works when the Source is one document. It doesn't work when the Source is a container whose parts were made at different times.

The motivating case is a **photo album**. The researcher makes one Source for the album and one Artifact per photo (or one Evidence graph or Citation per photo). Each photo was taken on its own date: 1912, 1918, 1934. The album's date is the album's (when it was assembled, or a span). Today a citation of one photo can only print the album's date (`{source.date}`). The same shape shows up in a scrapbook, family Bible entries written over decades, a bundle of letters filed as one Source, or a clipping file.

## How we got here

1. First shape: an override field below the Source, printed by a `{meta.date|source.date}` fallback chain in each seeded format.
2. Metadata is text, and formats refuse `:year` / `:full` on metadata, so the override couldn't print as the Source date does. Decision: give metadata fields a **`date` data type**.
3. With a date type on metadata, the Source's own date was the same thing in a second place. It was first-class for two reasons. The first was the structured date, which the date type now gives every field. The second was a Sources-list sort across differently named text keys (`publication_date`, `issue_date`, `census_date`); one shared field fixes that. Decision: **drop the first-class Source date** and use the field at every level, the Source included.

## Decisions (user, 2026-12-18)

- **A date is ordinary metadata.** It can be set at any level and is inherited nearest first: Citation, graph, Artifact, Source ([`source-layer-data-model.md`](../source-layer-data-model.md) §5.5). There's no special precedence. It moves with Copy Source and Source move like the rest of the metadata. Search finds it or doesn't, exactly as it does other metadata.
- **The album keeps its own date.** Its value at the Source level stays the container's date. A photo's own date never changes where the album sorts.
- **Metadata fields get a `date` data type**, alongside `text` and `url`. It's general: any field can be a date, and the seeded `accessed_date` is the obvious second user.
- **One reserved seeded date field** is the date: the one the Sources list sorts by and the seeded formats print. It always exists, can never be deleted, and its key never changes. Its label and description stay editable, because code finds it by key and origin, not label. An undated Source simply has no value for it.
- **Every date row carries its own sort key.** It's a column on `date_values`, filled by `datevalues.PutTx` from `valuecompare.DateKeyOf`. The Sources list joins a Source's value for the reserved field to its date and orders by that key, with undated Sources last. The metadata save path has no special case for this field.

## The `date` data type

- **Storage.**
  - Each metadata value table (`source_metadata`, `artifact_metadata`, `evidence_graph_metadata`, `citation_metadata`) gets an optional `date_value_id`. Its unknown/supplied mark stays as it is.
  - The `data_type` check admits `'date'`, and a date field stores no `value_text`.
  - `000028.sql` dropped the old `source_metadata.date_value_id`; this is a new, deliberate column.
- **Ownership.**
  - Each value owns its date row: `datevalues.PutTx` writes it and edits it in place.
  - Clearing the value or deleting its owner releases the row (`deleteimpact.ReleaseReplaced`), and Copy Source gives the copy its own row.
  - Register the new owned foreign keys in `catalogmodel`.
  - [`value-row-owner-check.md`](value-row-owner-check.md) is due with this: its owner check belongs in `PutTx` once metadata values are owners.
- **`data_type` stays immutable** after a field is created. An existing text field isn't converted in the app. Whether the dogfood script converts `accessed_date` is decided in the plan.
- **Citation formats.**
  - `:year` and `:full` become allowed on a metadata placeholder whose field is a date. Today any option on metadata is `unknown_option` at parse time. The check moves to where a key is matched to its field (beside `unknown_field`), so a text field still refuses an option.
  - A date field prints through `datevalue.CitationDisplay`. With no option it prints the full form, abbreviated in the short form.
- **Wire and app.** A metadata value on the wire carries a date as well as text, and the board shows a date editor for a date field.
- **Audit and search.** The metadata change records the date. If search indexes metadata values, it indexes the date's display text.

## The reserved field

- Seeded, with a key and label still to settle (something like `date`, "Date"). It's suggested by every seeded type. Its unknown text is "n.d.", as the Source date's is now.
- The new lock is a "reserved" mark on the field; plugin fields are already locked (`ErrLocked`, `ErrOriginLocked`). A reserved field refuses delete and key change. A field a format names already can't be deleted, which covers it once the seeded formats print it, but the mark is what guarantees it.
- Its description explains it as the date of whatever level holds it: the record's date on the Source, a part's own date below. [`seeded-vocabulary.md`](../seeded-vocabulary.md) says `record_date` and `issue_date` were dropped because the Source had its own date; that note becomes this field.
- Code finds it by key and origin through one lookup, not scattered constants.

## The sort key on `date_values`

- A new column, filled for every date row by `datevalues.PutTx`. It's absent when the date has no year, matching today's `date_sort_key`.
- It replaces `sources.date_sort_key`.
- The auto-reconciler stores its own date `sort_key` on its rows. Check whether it can read the date row's key instead (one date order, `core/valuecompare`).
- Every date (Observation, later Conclusion) becomes sortable in SQL without a copy of its key.

## What changes for the Source date

What it replaces, by area:

- **Engine:**
  - `sources.date_value_id`, `date_unknown`, `date_supplied` and `date_sort_key` are dropped;
  - `sources.SetDate` and `CitationDate` go;
  - the `{source.date}` built-in goes from `core/citationformat`, and with it the special Source-date handling in `sourcemetadata` (`path.go`, `annotation.go`, the draft board's `date`);
  - the Source's `Record.Date` reads the reserved field instead.
- **Seeded formats:** the 33 `{source.date…}` placeholders in `core/database/sourcevocab/registry.go` (19 `:full`, 14 `:year`) become `{meta.<key>:full}` / `{meta.<key>:year}`. Inheritance does the fallback, so no chains are needed. The list (bibliography) form cites the Source as a whole; confirm whether it should read only the Source-level value.
- **Mac app:**
  - the Source date dialog, editor and form model go (`SourceDateDialog`, `SourceDateEditor`, `SourceDateFormModel`, `SourceDateMarks`, `SourceDateText`);
  - Add Source and Copy Source enter the date on their board;
  - the Source page header's `PVPublishedDate`, the Sources list rows and the Person page's Source groups read the field.
- **Existing project:** seed rows don't go in migrations (standing rule). The PR ships a one-off dogfood script that does three things:
  - adds the field;
  - moves each Source's date and mark into a `source_metadata` row of it;
  - rewrites the stored seeded formats (formats the researcher edited get the same placeholder swap, or are listed for the researcher).

  A migration then drops the `sources` columns. Order and the refusal if the script hasn't run are for the plan.

## Open questions

- Does the Source page header still show the date prominently (read from the field), or is it only a row in Metadata?
- Key and label of the reserved field.
- How a citation format the researcher edited, still naming `{source.date}`, is carried over.

## Live docs to update when it ships

- [`source-layer-data-model.md`](../source-layer-data-model.md):
  - §4 (`sources` date columns, Copy Source's date);
  - §5 (`data_type`, "Do not reintroduce `data_type = 'date'`", "There is no `date_value_id` on this table");
  - invariant 4.
- [`structured-date-model.md`](../structured-date-model.md): Source-layer use, the date-row owners, the sort key column.
- [`citation-formats.md`](../citation-formats.md): built-ins table (`source.date` goes), options on date fields, `unknown_option`.
- [`seeded-vocabulary.md`](../seeded-vocabulary.md): the reserved field, the formats.
- Spike 15's decisions ("The Source date is one optional DateValue on `sources`", "Metadata dates stay text") stay as history. Add a line pointing here.

## Related docs

- [`metadata-board-redesign.md`](metadata-board-redesign.md) (same project)
- [`value-row-owner-check.md`](value-row-owner-check.md) (date-row owner check, due with metadata owners)
- [`source-layer-data-model.md`](../source-layer-data-model.md), [`structured-date-model.md`](../structured-date-model.md), [`citation-formats.md`](../citation-formats.md), [`seeded-vocabulary.md`](../seeded-vocabulary.md)
