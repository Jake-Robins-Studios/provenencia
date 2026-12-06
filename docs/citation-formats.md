# Citation formats

A Source type's citation formats are text in a small syntax of our own. The engine that reads them is `core/citationformat`: pure Go, no database. It parses a format into a tree with positioned diagnostics, renders it through a resolver into italic and plain runs, derives which fields a type's formats need or use, and rewrites a format's field references between keys and ids. Values print exactly as typed; the engine never reorders, inverts or abbreviates metadata.

## Forms

A type has up to three formats, one per form:

| Form | Writes |
| --- | --- |
| `full` | The first note on a source |
| `short` | A later note |
| `list` | The entry in a source list |

The list form describes the Source as a whole, so it reads Source values only: a built-in at any other level is a diagnostic there, and a field is read from the Source alone. A board below the Source flags a value of a field the list form reads when the Source has none (`list_below`).

## Syntax

| Syntax | Meaning |
| --- | --- |
| `{meta.key}` | The metadata value with that key from the nearest level that holds one: the Citation, then the Evidence graph, then the Artifact, then the Source; as typed. In the list form, the Source's alone |
| `{source.title}` and the other built-ins | A value that is not metadata (below) |
| `{a\|b\|c}` | The first option that has a value, like SQL `COALESCE`; a chain falls from one field or built-in to another, never from one level to another (a field already does that). A target repeated in a chain with the same option counts once |
| `[ ... ]` | An optional group: removed with its text and punctuation if any placeholder of its own is empty. Groups nest, and a nested group decides for itself only when its parent prints |
| `*...*` | Italic; closes with the next `*` in the same group |
| `\\` `\{` `\}` `\[` `\]` `\*` | A literal character; no other escape exists |

Everything else is literal text, `|` included. A metadata placeholder names no level: `{artifact.meta.key}` is the diagnostic `meta_at_level`. A field is named by its key (letters, digits, `_` and `-`) as the researcher types it, or by `#` and its canonical lowercase id as a format is stored. A placeholder may end in `:option` (see Dates). A format holds at most 4,000 characters (stored, at most 8,192 bytes) and 8 open groups and italic spans at once, and a rendered citation at most 65,536 bytes: a value that crosses that is cut there and nothing after it prints.

## Built-in placeholders

| Placeholder | Value | Options | Unknown text |
| --- | --- | --- | --- |
| `source.title` | The Source title (always set) | none | none |
| `source.type` | The Source type label (always set) | none | none |
| `source.date` | The Source date, a DateValue | `year`, `full` | `n.d.` |
| `artifact.label` | The Artifact label (always set) | none | none |
| `graph.name` | The Evidence graph name (always set) | none | none |
| `citation.image` | The Citation's page in the file | none | none |
| `citation.label` | The Citation label | none | none |

The Citation level's built-ins are `citation.image` and `citation.label`; it also holds metadata. Metadata sits under `meta.`, so a built-in and a metadata key never collide.

## Needed and used

A placeholder outside every group is needed: empty, it leaves a hole and prints nothing. A placeholder inside a group is used: empty, its group drops out. A chain is one requirement, met when any option has a value; a chain holding an always-set built-in is used, never needed. `Requirements` returns one requirement per distinct sequence of targets, needed if any format needs it. `Missing` returns the needed requirements no target answers, testing each as the full form with no option.

## Unknown and supplied

A value can carry a mark (`core/valuemark`): unknown (the record does not give it; no text) or supplied (not on the record; taken from elsewhere), never both. An unknown value answers its requirement and prints its unknown text: a built-in's from the table above, a metadata field's from its definition, nothing when it has none (its group then drops). A supplied value prints in square brackets. In a chain an unknown answer stops the chain.

## Dates

A DateValue prints in citation terms through `datevalue.CitationDisplay`: day-month-year, `ca.` `bef.` `aft.` for a qualifier, `1878–1882` for a range. `{source.date}` and `{source.date:full}` write the month in full, or abbreviated in the short form; `{source.date:year}` writes the year alone and keeps the qualifier. The words are English citation text and are not localized.

## Storage

A type stores its three formats in `source_types.citation_full`, `citation_short` and `citation_list`. A column is NULL when the form has no format; an empty or all-whitespace text is never stored. A format is stored as sent, byte for byte, except that each field a placeholder names is written by id (`{meta.#<id>}`, the id in canonical lowercase), so a field's key can never mean two fields once saved and a field a format names cannot be deleted. The wire writes fields by key, as the researcher types them.

`GetCitationFormats` carries the three forms by key, and `UpdateSourceType` saves them: its optional `formats` draft is written in the same transaction as the type's label, description and icon, so one Save is one revision and one `source_types` change (`sourcetypes.UpdateWithFormats`; every update of a type's row goes through one step, `applyTx`). A write replaces all three, parses each, resolves each key to a field and refuses the whole write with every diagnostic when any form fails: `Parse`'s, then `unknown_field` and `ambiguous_field` at each occurrence of the key (resolution runs only on forms that parsed). Nothing saves, the label included, and no revision is recorded; the reply carries the diagnostics and the stored formats. A write that stores the texts already stored records nothing. A request with no `formats` saves the details alone and its reply carries none.

A key held by more than one field (a product field and a researcher's field may share a key) is `ambiguous_field` unless the write names the field in `field_choices`, one `{key, field_id}` per key; a choice must name a field whose key is exactly that key, or the write is invalid; a choice whose field no longer exists is ignored, and the key then resolves as with no choice. The read returns a choice for each shown key that more than one field holds, so sending the reply back unchanged stores the same text. A `#<id>` typed in a format resolves to that field, or is `unknown_field`.

The read shows every by-id field by its key, except an id with no field and an id whose key a different id already took in the same type's formats (scanned full, short, list): those stay as their `#<id>` token. A stored text that does not parse comes back as stored with its diagnostics, so a type's page still opens.

Deleting a field is refused while any format names its id; the delete notice lists the types.

## Rendering

`citationrender.RenderAll` (behind `GetProvenanceRecords`), `RenderCitationPreview` and `ListCitationPlaceholders` (package `core/database/citationrender`) turn the formats into text; the last lists what a form can hold, for the editor's completion: every built-in the form may use, level by level, from the one table (`citationformat.BuiltinPlaceholders`), then every field of the project once, in `metadatafields.List` order, as `{meta.key}` with no level (every form lists the same fields); each row carries its whole placeholder text. Nothing they produce is cached: a screen asks when it shows its citations, so a format or field edit needs no refresh signal.

**What each built-in reads.** `source.title` is the Source's title; `source.type` the type's label; `source.date` the Source's date with its mark; `artifact.label` the Citation's Artifact label; `graph.name` its graph's name; `citation.image` the file page when the locator holds one (a Citation with none leaves it unset); `citation.label` the Citation's label. A metadata field named by id reads the stored value with its mark and the field's unknown text, from the nearest level that holds a value: the Citation, then the Evidence graph, then the Artifact, then the Source (`vocabkey.NearestFirst`). The first value found answers, whatever its text, so one marked unknown at a nearer level stops the search; in the list form a field reads the Source alone. A field named by key answers nothing. The boards and the render read owners and built-ins through one path (`sourcemetadata.ReadPathsTx`) and answer through one resolver (`sourcemetadata.ValuesOf` and `CitationValues`), so they cannot disagree about what has a value; a Citation's board counts its label and image as answers as its citation does, and an Artifact's or graph's board, which holds no Citation, does not.

**The Citation's Source is reached through its Artifact.** The type read (`catalogmodel.MetadataTables`) reaches a Citation's Source through its Artifact; linking requires the Artifact and the graph to share one Source, so it is the graph's Source too.

**No full format, no text.** A type with no full (or short) format renders no text for that form; the app draws its own line for the Citation (`CitationLineDisplay`). Go writes no second copy of that line.

**The batch.** `RenderAll` takes any number of Citation ids and returns, for each Citation found, the full and the short citation as styled runs and plain text, in input order, a repeated id once, an id with no Citation left out. It renders 2,000 ids at a time within one 8 MiB budget for the whole call; a batch that would pass the budget is left out, so its records show the app's own line. A Citation whose type has no full (short) format, or whose format does not parse, or whose type row is missing, comes back with an empty full (short). The reply's `inputs` name the Evidence graphs and Sources it read. A call reads a fixed number of queries per 500 ids.

**The preview.** `RenderCitationPreview` renders one form against one target: a Citation (any form; the list form reads only its Source) or a Source (any form: the full and short forms read the Source's first Citation, the oldest by id, or the Source alone when it has none, and the list form reads the Source alone), or, with a `format` and no target, checks an unsaved format alone. With no `format` it renders the target's type's stored format. With one, the text is unsaved and written with field keys, checked the way a save checks it (`field_choices` say which field a shared key means), before any target is loaded: any diagnostic comes back alone, with nothing rendered, even for a Citation that is not in the catalog; with no target that is all there is, an empty render when the format parses. No target and no format is `citations.invalid`. A blank format renders nothing. A Citation or Source that is not in the catalog is `citations.not_found` or `sources.not_found`. The reply lists what a needed chain lacks, as the options of that chain that can be shown, in chain order; a field read nearest-first has no level, and one in the list form is at the Source.

## Diagnostics

`Parse` returns every diagnostic with its byte span, sorted by position, and no template. After `unknown_form`, `too_long` and `too_deep` scanning stops and nothing after is reported. After `unclosed_placeholder` scanning stops when no `{` or `}` follows; before a later `{` it resumes there.

| Code | When | Span |
| --- | --- | --- |
| `unknown_form` | The form is not one of the three | Zero width at 0 |
| `too_long` | More than 4,000 characters, or more than 8,192 bytes once its fields are stored by id | The whole text |
| `too_deep` | More than 8 open groups and italic spans | The opening `[` or `*` |
| `unclosed_placeholder` | A `{` with no `}` before the next `{` or the end | That `{` |
| `stray_close_brace` | A `}` outside a placeholder | That `}` |
| `unclosed_group` | A `[` still open at the end | That `[` |
| `stray_close_bracket` | A `]` with no open group | That `]` |
| `unclosed_italic` | A `*` still open when its group closes or the text ends | That `*` |
| `bad_escape` | A `\` before any other character, or last | The `\` and the character after it, or the `\` alone when last |
| `group_without_placeholder` | A group with no placeholder of its own | `[` through `]` |
| `empty_option` | An empty option, as in `{}` | Zero width at its place |
| `bad_character` | An option holding a space, `\`, `{`, `[`, `]` or `*` | The first space, `\`, `{`, `[`, `]` or `*` in the option |
| `meta_at_level` | A level before `meta`, as in `{artifact.meta.key}` | The option |
| `unknown_level` | A first part that is neither `meta` nor a level | The option |
| `bad_field` | No field after `meta.`, or one that is neither a key nor an id | The field |
| `unknown_builtin` | A name not in the built-in table at that level | The option |
| `unknown_option` | An option on metadata or one the built-in does not take | The text after the first `:` |
| `not_in_list_form` | A built-in at a level other than the Source in the list form | The option |
| `unknown_field` | Reported by a type's format write, not `Parse`: no field has the key, or the id | The field |
| `ambiguous_field` | Reported by a type's format write, not `Parse`: more than one field holds the key and no choice was made | The field |

Each option yields at most one diagnostic, the first that applies in this order from `empty_option` down.

## Following a published style

Seeded formats follow the *Evidence Explained* style. A citation style is a method, and building citations that follow it is fine; the book's text is not ours to reuse (user, 2026-11-08):

- **Formats are our own.** Every format is written from our understanding of the style's rules: element order, punctuation, layers, the three forms. Never transcribe one of the book's models, or its wording for one, into code, tests, docs, help or UI copy.
- **Examples are invented.** Every example citation, in docs, tests, fixtures, previews, onboarding and marketing, uses made-up people, places, records and numbers written for Provenencia. Never use an example from the book, even with names changed.
- **Our own names.** Types, fields and UI labels get Provenencia's names ("Census", "Local record book"), not the book's chapter or model titles copied as a set. Organizing the set the same way the book does is a compilation risk.
- **No endorsement implied.** Refer to the style only factually ("citations in the *Evidence Explained* style") or generically ("standard genealogical citations"). Never put the name or the book's branding in a product or feature name, and never call anything "official" or "certified". The title may be a trademark of its publisher.
- **Check against the book; don't copy from it.** Formats and citation date terms are checked against a purchased copy of the current edition. Notes taken from it are paraphrased into rules, not quoted.
- **Before selling:** an IP lawyer reviews the format set and the marketing wording, and we consider asking the publisher for permission or an endorsement for using the name. The guidance given 2026-11-08 was general, not legal advice.
