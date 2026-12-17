---
name: add-seeded-vocabulary
description: >-
  Extends Provenencia product-seeded catalog vocabulary (origin=provenencia)
  via declarative registries and create-time Install. Use when adding or changing
  source types, source metadata fields, type→field suggestions, sourcevocab
  registry/Install, subject types, source credibility grades, seeding later
  Interpretation domains, or when the user mentions seeded vocabulary, dogfood
  seeds, or create-time seed.
---

# Add seeded vocabulary

Shipped taxonomy is **data** installed once at catalog create, not SQL enums
and not migration `INSERT`s. Authoritative key catalog (horizon intent):
[`docs/seeded-vocabulary.md`](../../../docs/seeded-vocabulary.md) §1.1.
Source schema: [`docs/source-layer-data-model.md`](../../../docs/source-layer-data-model.md).

## Create-time seed domains (today)

Each domain owns a declarative `registry.go` + an `Install`: `Install(tx) ([]rowchange.Change, error)` with an `ActionInstall`, run through `installSeed` in `createCatalog` (atomic; audited unless every table is `Unaudited`, as the grades are). `nameformats` and `namealiases` still use `Install(c) error` by choice (S16-62, kept 2026-12-06), though their parent tables are audited; new domains do not follow them. Wire every
new Install into **`onboarding.createCatalog` only**.

| Package | Registry | What it seeds |
| --- | --- | --- |
| `core/database/sourcevocab/` | `registry.go` (`seedTypes` / `seedFields`; suggestions derived from the formats) | Source types, metadata fields, type→field suggestions (uses `sourcetypes` / `metadatafields`). Also holds `CopyType` (`copy.go`): a copy of a type with its suggested fields, run inside the caller's `writes.Run`, never calling it |
| `core/database/sourcecredibilitygrades/` | `registry.go` (`seedGrades`) | Credibility grades (`low_trust` / `standard` / `high_trust`) |
| `core/connectrules/` | `productBridges` / `productRefusals` (`Bridge.Endpoints` + `Disambiguation` + `Pairs` + `AcyclicTerms`); `All()` / `Register` | Product connect matrix: which Properties on which bridge types are endpoints or disambiguation. Impact, edge-lock, Connect, and Install bridge bindings loop `All()` / `BridgeBindings()`. Future plugins append via `Register`. |
| `core/database/subjectvocab/` | `registry.go` (`seedTypes` / `seedProperties` / `seedBindings` / `seedTerms`) | Interpretation Subject types, Properties, non-bridge `subject_type_properties`, **`property_terms`** (S7-01b), plus compiled presentation. Bridge bindings are derived from `connectrules.BridgeBindings()` (product origin only at create). |
| `core/database/nameformats/` | `registry.go` (`seedProfiles`) | Name format profiles: part order, roles, weights, and which profile is the project default. Install writes the list. Load and Format do not branch on the profile key. |
| `core/database/namealiases/` | `registry.go` (`productAliasTables`, with `nicknames_seed.go` and `third_party/nicknames/`); `Register` appends | Abbreviation and nickname tables. Install writes the registered list. Matching reads the catalog rows; the reconciler cache reads the product seed, so a seed edit bumps `CacheVersion`. Each product set is a head and the names that stand for it (`FormalFirst`); `nicknameDirections` says which name a fold keeps where the list pairs two names both ways (S11-28). An empty catalog makes no alias hits. Opening a project stores that read on the catalog graph until close. A `name_rules` write drops it. Origin does not filter scoring. |

### Source vocabulary (`sourcevocab`)

1. Edit the registry in **`core/database/sourcevocab/`** — declarative lists:
   - `registry.go` `seedTypes` — `key`, `label`, `description`, `IconKey`, `Formats` (the three citation formats, fields written by key; `Install` stores them by id through `sourcetypes.ToStored` with `preferOrigin` `provenencia`, so a researcher's field with the same key never captures one). The three certificates share `certificateFormats`, the journal article and the broadcast `journalArticleFormats`. A new or rewritten record type's full format reads general to specific: every locator from the jurisdiction down to the entry, then the archive that holds the original, then the copy the researcher viewed, through the shared `copyLayer`. Where a level's word differs by country (district, ward, precinct), the value carries the record's word and the format adds none. Formats written before this rule may still print the copy before the archive; `registry.go` is their record. Rule: Spike 16 "(Batch 6) A seeded citation format is written to find the record again". Formats, examples and fixtures follow [the published-style rule](../../../docs/citation-formats.md#following-a-published-style).
   - `registry_fields.go` `seedFields` — `key`, `label`, `data_type` (`text`|`url`), `Description`, `UnknownText` (what a value marked unknown prints, "" for none; no date key is seeded)
   - `registry_suggestions.go` `suggestedKeys` — derives each type's suggested fields from its formats (§ 2.3); a type needs no list of its own
2. The Source seed began as the citation vocabulary Spike 15 planned and
   `registry.go` is now its record. It is the one exception to a small starter:
   the Spike 15 rule "The seed is the product default" decided it. New projects
   get whatever is in the registry at create time; existing catalogs are not
   backfilled on open.
3. All registry rows are **`origin = provenencia`**. Researcher rows use `Create` (`user`);
   plugin rows use `UpsertTx` (`plugin:<id>`) — never put those in the registry.
   Origins, primary kinds and the Property keys code reads by name come from
   `core/vocabkey`. A vocabulary package does not declare its own
   `OriginProvenencia` or origin check; it calls `vocabkey.ValidOrigin`.
4. **No seed `INSERT`s** in `migrations/*.sql`. DDL-only migrations for new tables.
5. Adding rows to the registry is enough for normal growth of the create-time
   starter. Do not reintroduce open-time heal.
6. Tests: the seed is data, so no test validates registry entries (user, 2026-11-26), in this package or any other: no test checks that a seeded row is there ("is `author` seeded?"), counts seed rows, restates a seeded row's values, or renders a seeded type's format to check its output, so a seed edit changes no test. Logic that depends on a seeded value (a locked Property, a term the app names or displays) is tested where that logic lives, as that logic's test. Install already refuses a format with a diagnostic, so a broken seed fails every test that creates a project. A test of an engine behavior (rendering, placeholders, previews) builds its own type, fields and formats, as `api/ffi/handlers/citation_render_test.go` does. `TestInstall` in `sourcevocab_test.go` checks that Install writes the registry row for row with the stored formats, a second install changes nothing, a user field with a seeded key does not capture a format, a user twin is left alone, deleted rows stay deleted without re-Install, and a bad entry rolls back. `TestSuggestedKeys` in `registry_test.go` tests the suggestion rule on synthetic formats. Onboarding: open does not heal.
7. Run `scripts/test.sh go ./core/database/sourcevocab/... ./core/onboarding/...`.

### Subject vocabulary / credibility grades

Same pattern as Source: edit that package’s `registry.go`, keep
`origin = provenencia`, no SQL seeds, tests that create installs and open does
not heal. For `subjectvocab`, `TestInstallMatchesRegistry` already checks every seeded Property, term and binding against the registry, so a new row needs no test of its own. Tests in other packages read the registry (`BindingsForType`, `len(seedProperties)`) instead of restating seed lists or counts. Subject type keys/prefixes: `docs/seeded-vocabulary.md` §3.1.
Property value types: `text` \| `integer` \| `date` \| `name` \| `subject` \| **`term`** \| **`depiction`** \| `boolean`; `core/propertymeta` `Types` is the list.
Kind/edge Properties (`event_type`, `role`, `relationship_type`) use `term` + `property_terms` (S7-01b) — not free-text Observation strings.
**`value_type = term` and `depiction` Properties are Install/registry only** (`origin=provenencia` or `plugin:<id>`). Researcher Create Property accepts only the types `propertymeta.Types` marks creatable (text, integer, date, name, subject, boolean).
Researchers may still add `origin=user` **term rows** under those Properties via the card's New term sheet or the Connect sheet's New term field.
Capabilities and presentation (icon, palette order) stay in the compiled `subjectvocab`
registry (not SQL columns). Colors are Swift's: a new primary kind in Swift is the row of "Adding a primary kind" below; a new bridge, an `EvidenceBridgeKind` case (the "bridge kinds" parity row) and a `BridgeKindDescriptor`; a refused pair with its own copy, a `ConnectRefusalCopy` row. Non-bridge locked bindings stay in `seedBindings`.
The connect matrix is **`core/connectrules` only** — author a `Bridge`
(Endpoints, Disambiguation property key, Pairs) and Impact / edge-lock /
Connect / Install bridge bindings pick it up. Add new property rows in
`seedProperties` / `seedTerms` when the property is new. Do not hand-list
bridge rows in `seedBindings`. `Register` is the extension seam for future
`plugin:<id>` modules (no policy `case` changes). The `connectrules` leaf
also lets `deleteimpact` classify connection facets without importing
`subjectvocab`. `CatalogConnectRule.productMatrix` in
`macos/App/Platform/GenealogyStore.swift` is the FakeStore / unit-test double —
update it in the same change as product bridges. Live Mac connect reads
`listConnectRules` and does not fall back to that table. Term capabilities
(birthday facets, tree-edge roles, …) are deferred until a later PR.

A new subject type also adds a `subject_<key>` case to `PVMarkKey`, its `provenencia_subject_<key>` asset, and its `accessibilityName` with an `L10n.DesignSystem` string. `TestSwiftVocabularyMatchesGo` fails until the case exists.

**A seeded term the Mac app names has a Swift step too.** For a term of `gender`, `sex_at_birth`, `role`, `event_type`, `relationship_type` or `place_relationship_type`, add its `Seeded…Term` constant in `macos/App/Platform/ConclusionVocabulary.swift` and its label constant and its case in `L10n.PropertyTerm.resource` (`macos/App/Platform/L10n.swift`), with the catalog key (`add-localized-string`). `TestSwiftVocabularyMatchesGo` fails, naming the term, when the seed has a term with no constant or a constant has no wording. A new term-bearing Property whose terms the app names needs the same two steps and an entry in that test's list. A term of a property listed in `namedTermSentenceEnums` (`TestSwiftVocabularyMatchesGo`, today `place_relationship_type`) also needs a `ConnectionSentenceRegistry.sentences` row made by `namedTermSentence` (a plain `Sentence(` row does not count), and that test fails, naming the term, until it exists; a new property whose terms a connection sentence names adds a row to that list. One the app only shows by catalog label (`religion`, `languages_spoken`) needs neither.

**Retiring a seeded term, or rewording a seeded row.** To retire a term, remove its registry row; remove its `Seeded…Term` constant, its `L10n.PropertyTerm.resource` case, its label constant and its catalog key (`TestSwiftVocabularyMatchesGo` fails until they go). `Install` never deletes, so an existing catalog keeps the row and shows its stored label through `PropertyTermDisplay.name`. Rewording a registry `Description` or label likewise reaches new catalogs only. The dogfood project gets the change from the one-off script, the exception under "Install semantics (pinned)".

Uniqueness is **`UNIQUE (key, origin)`**. Lookup is always `(key, origin)`, never bare key. Domain FKs store vocabulary **`id`**, not key.

### Install semantics (pinned)

- Each domain’s `Install` upserts its registry into a new catalog (the Source, grade and Subject ones on the caller's transaction, as below).
- Call **only** from `onboarding.createCatalog` (after `database.Create`). Today that is:
  `sourcevocab.Install` → `sourcecredibilitygrades.Install` → `subjectvocab.Install` (each through `installSeed`, one `writes.RunChanges`) → `nameformats.Install` → `namealiases.Install`
  (then `catalogsession.ReconcileOnOpen`).
  The one exception: the uncommitted one-off script under `/bin/` a seed-changing PR hands the user for the dogfood project, which lists expected findings and stops on any other without `-force` (#1110, S17-06; standing rule, user, 2026-12-01).
- **Do not** call `Install` from `OpenCatalog`, `catalogsession.Do`, or on every open.
- **Do not** heal deleted `provenencia` rows or restored suggestion joins on open.
- `sourcevocab.Install(tx)`, `sourcecredibilitygrades.Install(tx)` and
  `subjectvocab.Install(tx)` compose on the caller's transaction and never call
  `writes.Run`; `createCatalog` runs each in one `writes.RunChanges` through
  `installSeed` (actions `install_source_vocabulary`, `install_source_credibility_grades`,
  `install_subject_vocabulary`; no user), so each is atomic: a failed install
  leaves nothing. The grades' table is `Unaudited` in the effects registry, so its
  install commits with no revision. A second run over unchanged rows records nothing (no revision), and
  one over a renamed product row, or changed formats or unknown text, records an update. Tests make types and fields
  through `sourcetypestest.Upsert` / `metadatafieldstest.Upsert`; they install
  through `sourcevocabtest.Install`, `sourcecredibilitygradestest.Install` and
  `subjectvocabtest.Install`, and make rows through `propertiestest.Upsert`,
  `subjecttypestest.Upsert` and `subjectvocabtest.EnsureBinding`.
- Unused-vocab delete goes through `deleteimpact` after that page’s PR (**S8-15** types, **S8-16** fields, **S8-17** properties) — not a private `sqlInUse`. **Origin:** plugin never; seeded types/fields may erase when unused; seeded properties/terms stay locked. See [`add-catalog-delete`](../add-catalog-delete/SKILL.md).

## Where create vs open run

`database.Create` / `database.Open` stay **migrate-only** (tests, low-level).
Researcher-facing paths:

```
core/onboarding/ready.go
  createCatalog → database.Create + sourcevocab.Install
                  + sourcecredibilitygrades.Install
                  + subjectvocab.Install + nameformats.Install
                  + namealiases.Install
                  + catalogsession.ReconcileOnOpen
  OpenCatalog   → database.Open + catalogsession.ReconcileOnOpen   # one-shot / tests

core/catalogsession
  ReconcileOnOpen(c) → users.EnsureRefs, evidencegraphs.EnsureRefs,
                       project.EnsureUUID, autoreconciler.EnsureCatalog,
                       searchindex.EnsureCatalog
  Do(projectDir, fn) → open once like OpenCatalog (ReconcileOnOpen), hold + serialize
```

Complete uses **`createCatalog`** (create-then-close). Open / ProjectInfo /
ListContributors and catalog FFI handlers use **`catalogsession.Do`** (or
`withProjectCatalog` in handlers), not raw `database.Create`/`Open` and not
open-per-call `OpenCatalog`. See `.agents/skills/use-catalog-session/SKILL.md`.

Do **not** scatter `*.Install` at each use-case.

When adding another seed domain’s create-time install, call it from
**`createCatalog` only** (not open / not `Do`), unless that domain explicitly needs
open-time policy of its own. Mirror an existing domain (`subjectvocab` or
`sourcecredibilitygrades`) rather than inventing a generic multi-domain framework.

## Adding a primary kind

A primary kind is a row of `vocabkey.kindFacts`, its key and the Property that titles its handle; `PrimaryKinds`, `IsPrimaryKind` and `TitleProperty` read that list, so adding the row is the one change that makes a kind primary, and it is the list every layer below is checked against. Each layer that varies by kind reads one table keyed by kind, never a `switch` on kind:

| Layer (`vocabkeytest` name) | Table |
| --- | --- |
| `LayerLocation` | `workspacelocation.sectionByKind` (nav counts read it too) |
| `LayerSummaries` | `conclusionsummaries.readerByKind`: one `readerOf` entry with the kind's compose, list key and check; the row type embeds `RowHead` and answers `PrimaryKind`, `LeadPicture`, `TitleSource` and `OwnTitleSource` |
| `LayerSearch` | `searchindex.matcherByKind`, and the `handle(…)` entry in `core/search` |
| `LayerWire` | `handlers.summaryByKind`, with the `ConclusionSummary` `oneof` case |
| `LayerMatch` | `matchregistry.Subject.Weights` |
| `LayerShortlist` | the shortlist's `Words` or `Dated` map in `matchregistry`'s alignment section (`alignment.go`): a kind in neither is never keyed |
| `LayerConnect` | an endpoint of a bridge in `connectrules.productBridges`: a kind no endpoint names can never be connected |
| Gallery (no layer) | `vocabkey.GalleryKeys`: a kind whose handles hold a picture adds its depiction Property key; a kind with no picture Property (Organization) adds none |
| Event titles (no layer) | `eventtitle.Facts`: a kind that takes part in events is one list there, picked in `Choose`; the count rule, the wire, search and Swift need nothing |
| A primary kind in Swift | an `EvidencePrimaryKind` case; a `L10n.PrimaryKindCopy` static; a `PrimaryKindDescriptor` arm (copy, `section`, `pageSections`); a `PVKindColorSet` case; a `WorkspaceSection` case; a `CatalogConclusionRow` conformance naming its kind; a `ConclusionListKind`; a detail view; its two arms in `ConclusionKindPages.swift`. Places, presentations, list keys and locations follow from `allCases`. Go's summaries layer is the `LayerSummaries` row |

A kind may be primary before every layer is built for it: list the layers it lacks in `vocabkeytest.Unbuilt[kind]`. A layer with no entry for a kind leaves that kind out (no count, location, summary, search document or wire summary). The PR that builds a layer adds its table entry and removes the layer from `Unbuilt`. Each table has a guard test that compares its keys to `vocabkeytest.Built(layer)`, so a missing or extra entry fails and names the table.

## Future vocabulary domains

Mirror Source / Subject types — do **not** build a generic multi-domain seed framework:

1. Migration for definition tables (`origin`, `UNIQUE (key, origin)`). Follow `.agents/skills/add-catalog-migration/SKILL.md`.
2. Nested query package(s) under `core/database/<domain>/`. Follow `.agents/skills/add-catalog-query/SKILL.md`.
3. Package owning the seed: `registry` lists + `Install(tx) ([]rowchange.Change, error)` and `ActionInstall`, run through `installSeed` in `createCatalog` (atomic; audited unless every table is `Unaudited`). Do not copy `nameformats` / `namealiases`, which keep `Install(c) error` by choice (S16-62, kept 2026-12-06), though their parent tables are audited.
4. Wire install into `createCatalog` in `ready.go` (through `installSeed` for a tx Install) when create-time-only is correct for that domain.
5. Document intended keys in `docs/seeded-vocabulary.md`; implement only the dogfood slice needed now.
   Prefer mirroring `subjectvocab` (or `sourcevocab`) rather than inventing a generic multi-domain framework.

Join/suggestion tables have **no `origin`** column.

## Do not

- Seed via SQL migrations (unless a later explicit backfill policy says otherwise)
- Call domain `Install` from FFI handlers, Swift, `OpenCatalog`, or `catalogsession.Do`
- Put seed install inside `database.Open`/`Create` (import cycle; couples migrate to product policy)
- Treat `provenencia` as a `builtin` boolean — use `origin`
- Expand the full horizon catalog in one PR “just because” it is listed in the docs (the Source seed is the exception the Spike 15 rule "The seed is the product default" decided)
- Reintroduce open-time Ensure/heal for seeded vocabulary
- Write `"provenencia"`, `"plugin:"`, a primary kind or a `vocabkey` Property key as a Go string literal outside the seed (SQL text keeps its literals)
