# Spike 15 — Sources and citations

**Done** (closed 2026-12-01). A researcher gets an *Evidence Explained*-style citation for any Citation from data entered once, at the Source, the Artifact, the Evidence graph or the Citation, and can re-file Artifacts between Sources. Live models: [`citation-formats.md`](../../../citation-formats.md), [`seeded-vocabulary.md`](../../../seeded-vocabulary.md), [`source-layer-data-model.md`](../../../source-layer-data-model.md), [`structured-date-model.md`](../../../structured-date-model.md), [`catalog-caches.md`](../../../catalog-caches.md), the kit's [`README.md`](../../../../macos/App/DesignSystem/README.md).

## Decisions

- **Follow the *Evidence Explained* style; never copy the book.** Formats, examples and copy are our own; the full rule is in [`citation-formats.md`](../../../citation-formats.md#following-a-published-style).
- **The Source date is one optional DateValue on `sources`:** the original publication, or when the record was made; no backfill. The Sources list sorts by one date order in `core/valuecompare`, undated last. Metadata dates stay text.
- **Not public is a stored switch and nothing else.** No filtering, hiding or cascade yet.
- **Metadata lives at four levels with one vocabulary:** the Source (the record), the Artifact (the copy used), the Evidence graph (the researcher's grouping) and the Citation (the spot cited), with the same fields and layout rules. One `Level` type in `core/vocabkey`, mirrored by one Swift enum.
- **A format reads a field from the nearest level that holds it:** `{meta.key}` resolves at the Citation, then its graph, then its Artifact, then the Source; graph before Artifact is a tie-break. The list form reads the Source alone. Built-ins keep their level.
- **A field means one thing.** Two values one format would read at once are two fields; none is added until a format prints both.
- **A type suggests fields, not levels.** One ordered list per type; every board offers it.
- **One metadata board,** on an owner. Values typed while adding or editing an Artifact, graph or Citation save in that owner's write, through one draft apply. A field is added in an inline row. A board shows the value its owner inherits and where from; typing overrides it, clearing falls back.
- **Boards flag what the citation needs.** The engine marks each entry needed, used or neither, and whether another level meets it; a list field typed below the Source is a hint, never a refusal. Every hover explanation on a board also opens from the keyboard.
- **A value can be marked unknown or supplied.** One type, `core/valuemark`, on every metadata value and the Source date. Unknown meets the need and prints the field's unknown text ("n.p.", "n.d.", "unpaginated"); supplied prints in square brackets.
- **Citation formats are data on the Source type:** full, short and list, in a small syntax of our own; formats name fields by id, so a field in use cannot be deleted.
- **One engine, in Go.** `core/citationformat` parses, renders and derives requirements from one table of built-ins; values go in after parsing; Swift never parses a format. No transforms on values; dates in a citation use citation terms ("ca. 1880").
- **Citations render on demand, from SQL,** and are never cached: a screen asks when it shows them. A type with no full format shows today's line, drawn in Swift.
- **The printed page is a Citation metadata field;** the locator holds only the file page.
- **The seed is the product default,** installed at create only. Existing projects are updated by hand.
- **A move is the whole bundle:** the picked Artifact or graph closed over their links, moved in one transaction that keeps every ref; audit, search and caches follow from the effects registry.
- **A Source type has its own page.** Add type is a dialog; Copy type takes the parts the researcher ticks.
- **Records load when the provenance sheet opens.** The detail read sends counts only; the sheet's table folds 50 records at a time; Event and Place rows open the same sheet. Records are not grouped by citation.

## Refused

A shared Repository record. A fourth citation form. Level-named metadata placeholders. Separate original and copy fields for a URL or an accessed date. A per-Artifact format. Install on open. Undo of a move, Merge Sources, moving to a new Source, moving a Citation to another Artifact. Filling the jurisdiction from the graph. A per-Artifact page map. A citation preview on the Source page. Citations in the Person page's Sources section. Copying several Sources' list entries at once.

## Leftovers

| Item | Home |
| --- | --- |
| Citation formats as their own vocabulary (descoped, not refused) | [`citation-formats-apart-from-types.md`](../../../ideas/citation-formats-apart-from-types.md) |
| Keyboard reorder, field help and Return on the boards (descoped with the board redesign) | [`metadata-board-redesign.md`](../../../ideas/metadata-board-redesign.md) |
| A citation preview beside each metadata board | [`metadata-board-redesign.md`](../../../ideas/metadata-board-redesign.md#a-citation-preview-beside-each-metadata-board) |
| Citation styles as installable packages | [`source-type-packages.md`](../../../ideas/source-type-packages.md) |
| Nested Sources, derivation links, named templates, per-graph credibility | [`source-structure-later.md`](../../../ideas/source-structure-later.md) |
| A graph's principal Subject | [`evidence-graph-followups.md`](../../../ideas/evidence-graph-followups.md) |
| A date row with two owners | [`value-row-owner-check.md`](../../../ideas/value-row-owner-check.md) |
| The fake's blank Source; the sheets' date flag; marked dates on lists | [`source-page-followups.md`](../../../ideas/source-page-followups.md) |
| The format editor's preview picker built in `body` | [`performance-possibilities.md`](../../../ideas/performance-possibilities.md) |
| Dropped by the user: a did-you-mean hint for `{citation.page}`, moving a researcher's own field into a seeded field with the same key (2026-12-01); an unsaved credibility argument lost on leaving (2026-11-09); a moved Citation's old printed page (2026-11-16); two pool keys for a pooled heading (2026-11-28); a narrower read after a Source value save (2026-11-23) | Dropped (user, dates given) |
| Dropped: code, comment and test nits logged in review | Not worth a PR |
