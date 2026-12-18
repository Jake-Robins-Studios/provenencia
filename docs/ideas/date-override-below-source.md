# Date override below the Source

**Status:** idea only — not roadmapped.

A Source has one date of its own (`sources.date_value_id`: the original publication, or when the record was made). That works when the Source is one document. It does not work when the Source is a container whose parts were made at different times. This note parks a seeded **date metadata field** that an Artifact, Evidence graph or Citation can set, and that the seeded citation formats print in place of the Source date.

## Problem

The motivating case is a **photo album**. The researcher makes one Source for the album and one Artifact per photo (or one Evidence graph or Citation per photo). Each photo was taken on its own date: 1912, 1918, 1934. The album's date is the album's (when it was assembled, or a span), and it stays that way.

Today a citation of one photo can only print the album's date (`{source.date}`). The same shape shows up in a scrapbook, family Bible entries written over decades, a bundle of letters filed as one Source, or a clipping file.

## Proposal: it is just metadata

Add one seeded metadata field, a date override (key and label to settle; something like `date`, "Date", described as "The date of this part, when it differs from the Source's"). It behaves exactly like every other metadata field:

- **Text**, like every catalog date (`source_metadata`-style `value_text`; [`source-layer-data-model.md`](../source-layer-data-model.md) §5). No DateValue, no new column, no schema change.
- **Any level**: Artifact, Evidence graph, Citation (and Source, though there it would just shadow the Source date for the formats).
- **Same inheritance**: nearest level wins, Citation → graph → Artifact → Source, as §5.5 already defines. Nothing new or special.
- **Same everything else**: unknown/supplied marks, copy with Copy Source and Source move, search finds it or not exactly as it finds other metadata.

The Source date itself does not change: it stays the container's date, sorts the Sources list, and stays what the Person page shows on a Source group.

## The one real change: seeded citation formats

Citation formats already have fallback chains: `{a|b}` prints the first option that has a value ([`citation-formats.md`](../citation-formats.md)). So the change is in the seeded formats in `core/database/sourcevocab/registry.go`: every `{source.date…}` (33 today: 19 `:full`, 14 `:year`) becomes a chain that tries the metadata date first, then the Source date:

```
{source.date:full}  →  {meta.date|source.date:full}
{source.date:year}  →  {meta.date|source.date:year}
```

Things to check while doing it:

- **Options don't apply to a metadata field.** `:year` / `:full` are not allowed on metadata (`unknown_option`), so the metadata value always prints as the researcher typed it. In a `:year` slot, "14 June 1918" prints in full. Probably fine, since the researcher picks the wording. Alternatively, leave the `:year` slots alone (mostly book and list forms, where a per-part date is rare) and chain only the `:full` ones. Decide when doing it.
- **Unknown stops a chain.** A field marked unknown on the photo prints its unknown text and doesn't fall through to the album's date. That's the right behaviour, so give the field "n.d." as its unknown text to match the Source date.
- **Needed vs used.** A chain holding `source.date` is one requirement, met by either, so the "needed" hints on the boards don't change.
- **List form.** The list (bibliography) form cites the Source as a whole. It should probably keep plain `{source.date…}`, not the chain.
- **`record_date` / `issue_date` were dropped on purpose** ([`seeded-vocabulary.md`](../seeded-vocabulary.md): "the Source has its own date"). The new field's description has to say it's for a part that differs from the Source's date, so researchers don't use it as a second Source date.
- **Existing catalog.** Seed changes reach new catalogs only. The PR ships a one-off script that adds the field and rewrites the stored seeded formats in the dogfood project (formats the researcher has edited are left alone).

## Related docs

- [`source-layer-data-model.md`](../source-layer-data-model.md) §4 (`sources.date_value_id`), §5.5 (metadata at four levels, nearest wins)
- [`citation-formats.md`](../citation-formats.md) (chains, built-ins, options)
- [`seeded-vocabulary.md`](../seeded-vocabulary.md) (seeded fields; why `record_date` / `issue_date` were dropped)
