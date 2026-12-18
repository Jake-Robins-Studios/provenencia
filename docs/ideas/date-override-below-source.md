# Date override below the Source

**Status:** idea, not scheduled. **Ships with the [metadata board redesign](metadata-board-redesign.md)** as one project (user, 2026-12-18): this work adds a new kind of value to the board, and the redesign is rethinking that board, so they are planned and deployed together.

A Source has one date of its own (`sources.date_value_id`: the original publication, or when the record was made). That works when the Source is one document. It does not work when the Source is a container whose parts were made at different times. This note covers two things: a **date data type for metadata fields**, and a seeded **date field** that an Artifact, Evidence graph or Citation can set. The seeded citation formats print that field in place of the Source date.

## Problem

The motivating case is a **photo album**. The researcher makes one Source for the album and one Artifact per photo (or one Evidence graph or Citation per photo). Each photo was taken on its own date: 1912, 1918, 1934. The album's date is the album's (when it was assembled, or a span), and it stays that way.

Today a citation of one photo can only print the album's date (`{source.date}`). The same shape shows up in a scrapbook, family Bible entries written over decades, a bundle of letters filed as one Source, or a clipping file.

## Decisions (user, 2026-12-18)

- **The override is ordinary metadata.** It behaves like every other metadata field:
  - it can be set at any level (Artifact, Evidence graph, Citation);
  - it uses the same inheritance, nearest level wins: Citation, then graph, then Artifact, then Source ([`source-layer-data-model.md`](../source-layer-data-model.md) §5.5), with no special precedence;
  - it moves with Copy Source and Source move like the rest of the metadata;
  - search finds it or doesn't, exactly as it does other metadata.
- **The Source date doesn't change.** It stays the container's date. It still sorts the Sources list and is still what the Person page shows on a Source group.
- **Metadata fields get a `date` data type**, alongside `text` and `url`, storing a structured DateValue the way the Source date does. This reverses "metadata dates stay text" (Spike 15). That rule was about a project-wide sort, which stays on `sources.date_value_id`. Here there's a concrete use case: citation options and citation date wording.
- **The seeded citation formats fall back.** Each seeded `{source.date…}` becomes a chain that tries the metadata date first, then the Source date. That's the only formatting change.

## The date data type

The type is general, not special to this one field: any field can be a date, and the seeded `accessed_date` is the obvious second user.

- **Storage.** Each metadata value table (`source_metadata`, and the Artifact, graph and Citation tables) gets an optional `date_value_id` and the unknown/supplied mark it already uses. The `data_type` check admits `'date'`, and a date field stores no `value_text`. `000028.sql` dropped the old `source_metadata.date_value_id`. This is a new, deliberate column, owned the way `sources.date_value_id` is.
- **Ownership.** Each value owns its date row: `datevalues.PutTx` writes it and edits it in place. Clearing the value or deleting its owner releases it (`deleteimpact.ReleaseReplaced`), and Copy Source mints the copy its own row. Register the new owned foreign keys in `catalogmodel`. This is the "next new kind of owner of a date row" that [`value-row-owner-check.md`](value-row-owner-check.md) says should pick up its `PutTx` owner check.
- **`data_type` stays immutable** after a field is created. An existing text field is not converted. `accessed_date` keeps its text values in a project made before the change, unless the dogfood script converts it (decide in the plan).
- **Citation formats.** `:year` and `:full` become allowed on a metadata placeholder whose field is a date. Today any option on metadata is `unknown_option` at parse time. The check moves to where a key is matched to its field (beside `unknown_field`), so a text field still refuses an option. A date field prints through `datevalue.CitationDisplay`, like `{source.date}`. With no option it prints the full form, abbreviated in the short form.
- **Wire and app.** A metadata value on the wire carries a date as well as text. The board shows the Source date's editor for a date field, inherited and overridden like any value.
- **Audit and search.** The metadata change records the date. If search indexes metadata values, it indexes the date's display text.

## The seeded field and formats

- One seeded field of type `date` for the date of a part. Key and label are still to settle (something like `date`, "Date"). Its description has to say it's for a part whose date differs from the Source's. [`seeded-vocabulary.md`](../seeded-vocabulary.md) explains that `record_date` and `issue_date` were dropped because the Source has its own date, so this field must not read as a second Source date. Its unknown text is "n.d.", matching the Source date.
- The seeded formats in `core/database/sourcevocab/registry.go` hold 33 `{source.date…}` placeholders (19 `:full`, 14 `:year`). Each becomes `{meta.<key>:full|source.date:full}` or `{meta.<key>:year|source.date:year}`. Chains already exist (`{a|b}`, [`citation-formats.md`](../citation-formats.md)), and a chain is one requirement, so the boards' "needed" hints don't change.
- An unknown mark stops a chain. A photo marked "date unknown" prints "n.d." and doesn't fall through to the album's date, which is correct.
- The list (bibliography) form cites the Source as a whole. It probably keeps plain `{source.date…}`; confirm in the plan.
- Seed changes reach new catalogs only. The PR ships a one-off script for the dogfood project: it adds the field and rewrites the stored seeded formats, leaving formats the researcher edited alone.

## Live docs to update when it ships

- [`source-layer-data-model.md`](../source-layer-data-model.md):
  - §5 `data_type` check;
  - the "Do not reintroduce `data_type = 'date'`" paragraph;
  - "There is no `date_value_id` on this table";
  - invariant 4 ("Do not attach DateValue … to `source_metadata`").
- [`structured-date-model.md`](../structured-date-model.md): "not used on Source-layer catalog metadata", and the list of date-row owners.
- [`citation-formats.md`](../citation-formats.md): options on date fields, and `unknown_option`.
- [`seeded-vocabulary.md`](../seeded-vocabulary.md): the new field, and the formats' fallback.

## Related docs

- [`metadata-board-redesign.md`](metadata-board-redesign.md) (the board this lands on; same project)
- [`value-row-owner-check.md`](value-row-owner-check.md) (date-row owner check, due with a new owner)
- [`source-layer-data-model.md`](../source-layer-data-model.md) §4 (`sources.date_value_id`), §5 (fields and `data_type`), §5.5 (metadata at four levels, nearest wins)
- [`citation-formats.md`](../citation-formats.md) (chains, built-ins, options)
- [`structured-date-model.md`](../structured-date-model.md) (DateValues, single owner)
