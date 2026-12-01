# S15-74 — A draft board is annotated against its draft

**Status:** Landed in [#1031](https://github.com/Jake-Robins-Studios/provenencia/pull/1031) (2026-11-28)
**Spike / slice:** Spike 15 · Slice 9 — Needed fields, unknown and supplied values
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: the callers pass no owner and no draft, so every board reads as today; S15-39 draws the marks)
**Board:** —
**Depends on:** S15-38 (landed #910), S15-64 (landed [#959](https://github.com/Jake-Robins-Studios/provenencia/pull/959))
**Blocks:** S15-39; S16-77 reuses its overlay
**Branch:** `s15-74-draft-board-against-its-draft`
**Version bump:** minor, 0.53.1 (today's `VERSION`) → **0.54.0** (or the next minor after `main`'s `VERSION` when you rebase): two wire fields on `GetDraftMetadataBoardRequest` ([`docs/versioning.md`](../../../versioning.md)); `VERSION`, `core/version.go`, and every `MARKETING_VERSION` line in `macos/Provenencia.xcodeproj/project.pbxproj`
**Skills to load:** [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md), [`add-catalog-query`](../../../../.agents/skills/add-catalog-query/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc` (table tests), `.cursor/rules/ffi-handlers.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/versioning.mdc`
**Context:** map scope entry S15-74 ([`../deployment-plan.md`](../deployment-plan.md)); working rule "Boards flag needed fields; the engine decides the rows"; Spike 16 rule "(Batch 8) A copy's metadata is the original's, with the sheet's draft laid over it" and scope entry S16-77 (in git with #1042; [Spike 16's decisions](../../archive/spike-16/README.md#decisions)); S15-39's plan D-10 ([`S15-39-boards-flag-needed-fields.md`](S15-39-boards-flag-needed-fields.md)); [`docs/source-layer-data-model.md`](../../../source-layer-data-model.md) § 5.4
**Planned:** 2026-11-28 against `main` @ `fb859cf`
**Review:** [`S15-74-draft-board-against-its-draft.review.md`](S15-74-draft-board-against-its-draft.review.md) — Fits with changes — Ready with changes, two rounds; every blocker Fixed; nothing open

### Implementer — read this first

1. **This file is the whole task.** Read it top to bottom before you change code. Then read every file under **Current state** and load every skill under **Skills to load**.
2. **Check the base.** Compare `main` with the **Planned** commit. If a file under **Current state** has changed so a row is no longer true, stop and report which rows.
3. **Decisions are made.** Do not reopen a **Decision** or a **Scope** line, and do not swap in a design you like better. If one cannot work, stop: say which ID it is, what you found (path, line, output), and what you would need. Do not improvise around it.
4. **Do only In.** Out stays out, even when it is one line away. Do not refactor, rename, or tidy code the plan does not name.
5. **Work the Steps in order.** Run each step's check before you start the next. A failing check is fixed in that step.
6. **Hit a Stop condition → stop.** Report it. Do not work around it.
7. **Done is the Definition of done.** Report each box with its evidence: the command and its result, the test name, or the manual check you ran.
8. **Docs-only lines in the DoD are part of the PR.** Do not skip them.

---

## Landed

- T-4 has one extra case, "a draft naming no field".
- T-5's extra fields are made with `runFieldCreate`.
- T-6 reads each seeded type at its Artifact, graph and Citation owners, with every board entry's own field and every alternative's field in the draft and one layout row per entry (every other one dismissed), then again on the same owner after the first `Apply`, so edit mode with stored values is covered. The first version used only the alternatives and left 19 of the first 20 types with an empty draft.
- `haveLayout` stays in `apply`: it is needed to compare each draft layout row with the stored one, though the plan said it goes.
- The sourcemetadata tests share one `lookupField(t, c, key, origin)`; `vocabField` and `seededField` call it, and the inline `metadatafields.Lookup` calls and `TestSourceMetadata`'s `mustField` moved onto it.

## 1. Objective

A sheet's board (the Artifact sheet, the graph form, the composer's Citation metadata sheet) holds values no write has saved yet. Whether a needed chain is met depends on those values: a Pages typed into a Court report Citation's sheet meets Page before the sheet's Save, and clearing a stored Pages in the sheet unmeets it. The engine decides that, not Swift (user, 2026-11-28; S15-39's D-10). After this PR, `GetDraftMetadataBoard` takes an optional existing owner (edit mode) and an optional `MetadataDraft`. It lays the draft over the owner's stored metadata through one pure overlay in `sourcemetadata`, the same reading of a draft that `Apply` writes, and annotates every entry against the result.

**Why now.** S15-39 re-reads a sheet's requirements after each row change (its D-10) and is blocked on this read. Spike 16's S16-77 reuses the overlay for the Copy Source sheet.

**What stays.** Every board read and write that exists today returns what it returns today. The two Swift callers pass no owner and no draft. `Apply`'s writes, refusals and change order. The annotation rule (`annotate`), the merge (`buildEntries`), and what a saved board reads.

## 2. User stories

**US-1.** As the engine, when a sheet asks for its board with its draft, I annotate every entry against the values the draft would leave, so the sheet's marks follow what is typed.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | A new Court report Citation (parents: its graph and Artifact); draft holds Pages = "112–118" | Page is needed with `met_elsewhere`; Pages has the value "112–118" |
| AC-1.2 | A Court report Artifact storing Pages = "12–14"; owner = that Artifact, no draft | The board equals its saved board (`ListWorkspace`): Page needed, met elsewhere, Pages valued |
| AC-1.3 | The AC-1.2 Artifact; draft with no values (a present, empty draft) | Page needed, not met elsewhere; Pages present with no value (the type suggests it) |
| AC-1.4 | A new Court report Citation whose draft dismisses Volume (suggested, used, no value) | No entry for Volume |
| AC-1.5 | A new Court report Citation whose draft dismisses Page (needed) | Page is still on the board, needed |
| AC-1.6 | No owner and no draft | Today's board, entry for entry |
| AC-1.7 | Any owner, any draft that `Apply` accepts | The board read with the draft has the same entries, compared by `boardView` (D-9), as the saved board read after `Apply` saves that draft |
| AC-1.8 | A draft naming one field twice, a field that does not exist, or a link value that is not a web address | `sourcemetadata.invalid`, as `Apply` refuses it (a refused value names its field as params[0]) |
| AC-1.9 | An owner and parents together; an owner whose level differs from `level`; an owner at level `source`; an owner that does not exist | `sourcemetadata.invalid` |

**US-2.** As a contributor building S15-39, I can call the store's draft read with an owner and a draft from Swift.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | `GenealogyStore.getDraftMetadataBoard(projectDir:parents:level:owner:metadata:)` | GoStore sends `owner` and `metadata` when given and leaves them absent when nil |
| AC-2.2 | The Add Artifact sheet, the Add graph form and a new Citation's composer read their board | Each call passes `owner: nil, metadata: nil`; the boards are as today |

## 3. Scope

| In | Covered by |
| --- | --- |
| `normalizeDraftTx`: `apply`'s draft check and normalization as one function both the write and the read call | STEP-1, AC-1.8 |
| `Overlay`: one pure function that lays a draft over a stored draft; `apply` writes the difference between what is stored and `Overlay`'s result | STEP-2, AC-1.3, AC-1.7 |
| `ListDraftWorkspace` takes a `DraftBoard`: parents (add) or an owner (edit), and an optional draft | STEP-3, STEP-4, AC-1.1 – AC-1.7, AC-1.9 |
| `GetDraftMetadataBoardRequest.owner` and `.metadata`; the handler | STEP-5, AC-1.1 – AC-1.9 |
| A handler test at the map's Scale, logged | STEP-5 |
| Swift store method takes `owner` and `metadata`; GoStore, FakeStore, the callers, the test stub | STEP-6, AC-2.1, AC-2.2 |
| `docs/source-layer-data-model.md` § 5.4's draft board paragraph | STEP-7 |

| Out | Home |
| --- | --- |
| Calling the read after each row change; drawing the marks | S15-39 |
| Level `source`, a `source_type_id`, a seed Source and the date the requirement reads | S16-77 (extends `DraftBoard` and reuses `Overlay`) |
| `sourcecopy` using `Overlay` for the copy write | S16-77 |
| Marks on the Swift draft (`CatalogMetadataDraft` sends none today) | S16-76 |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Draft read | `core/database/sourcemetadata/sourcemetadata.go` `ListDraftWorkspace(c, level, parents)` | Takes no owner and no draft; the draft owner (`Owner{Level: level}`, no id) holds nothing |
| Board build | `sourcemetadata.go` `buildBoards`, `ownerAbove` (`annotation.go`) | Whether an owner's rows are read and whether it joins the resolver both test `b.owner.ID != nil`; a draft owner (no id) holds nothing and is left out of the resolver. Edit mode makes a draft owner with an id, so that test no longer says "draft" |
| Draft write | `sourcemetadata.go` `apply` | Checks the ids (`checkFieldIDs`), loads the fields (`loadFields`) and normalizes each value (`normalizeFor`) inline, then encodes the draft rule inline in its diff (values become the draft's, listed layout rows are written, unlisted ones stay); nothing else can read a draft the same way |
| Stored as a draft | `sourcemetadata.go` `ReadDraftTx` | Reads an owner's values (marks settled) and layout as a `Draft`; used by copy |
| Annotation | `annotation.go` `annotate`, `needsAt`, `CitationValues.Without` | Unchanged by this PR; reads `r` (owner and above) and `above` (owner's level left out) |
| Wire | `api/proto/engine.proto` `GetDraftMetadataBoardRequest` | Fields 1, 3 (`level`), 4 (`parents`); 2 reserved; no owner, no draft |
| Handler | `api/ffi/handlers/metadata.go` `GetDraftMetadataBoard`, `parseOwner`, `parseDraft` | Parses parents and level only; `parseDraft` already reads a nil draft as nil |
| Swift store | `macos/App/Platform/GenealogyStore.swift` `getDraftMetadataBoard(projectDir:parents:level:)`; `GoStore.swift` same, `mapMetadataDraft`, `wireOwner` | Sends parents and level |
| Fake | `macos/App/Platform/FakeStore.swift` `draftMetadataBoardEntries`, `draftMetadataBoardCalls`, `getDraftMetadataBoard` | Keyed by sorted parent ids and level; records `(parents, level)` |
| Callers | `macos/App/Features/Sources/SourcePageContext.swift` `readDraftBoardForAdd(level:)`; `macos/App/Features/CitationComposer/CitationComposerModel+Metadata.swift` `refreshDraftMetadata()` | Add mode only |
| Stub | `macos/ProvenenciaTests/OnboardingModelTests.swift` (the store that throws `StoreBoom.boom`) | Implements today's signature |
| Tests | `sourcemetadata_test.go` `TestListDraftWorkspaceInherited`, `TestListDraftWorkspaceParents`, `TestApply`, `TestDraftBoardScenarios`; `api/ffi/handlers/metadata_test.go` `TestGetDraftMetadataBoard`, `TestMetadataBoardAncestors`; Swift `SourcePageModelTests.addArtifactStartsFromTheDraftBoard`, `CitationComposerModelTests.newCitationMetadataLine`, `SourceGraphFormModelTests` | Cover add mode |
| Seed | `core/database/sourcevocab/registry.go` `court_report` | Full format `{meta.page|meta.page_range}`: Page heads a needed chain, Pages is its later option |

**Precedent.** S15-55 ([#970](https://github.com/Jake-Robins-Studios/provenencia/pull/970)) changed the same request (`source_id` → `parents`) and threaded it through `ListDraftWorkspace`, the handler, GoStore, FakeStore and the same two callers. Copy its shape for the wire field, the handler parse, the FakeStore key and the caller edits. Do not copy its validation list: this PR's owner rules are D-3.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | **One check and normalization of a draft.** `apply`'s prelude (value ids and layout ids each 16 bytes and listed once, every named field loaded, each value through `normalizeFor`) moves into `normalizeDraftTx`, which returns the draft with each value's text normalized. `apply` calls it and builds its kept-value set from the result; the read calls it on the request's draft. Refusals keep `apply`'s errors and order | The rule says the read is "the same reading of a draft `Apply` writes"; one function makes that true by construction. S16-76 settles each draft mark against its text (`valuemark.Settle`) here, so read and write settle alike | Validating in the read separately (a second copy that drifts); reading the draft raw (a value Save refuses would meet a chain) |
| D-2 | **`Overlay(base Draft, over *Draft) Draft` is the one overlay, exported.** A nil `over` is `base` as is. Otherwise the values are `over.Values` (an empty list clears every value), and the layout is `over.Layout` in `over`'s order, then the `base.Layout` rows `over` does not list, in base order. Pure: no catalog, no normalization. **`apply` writes through it alone:** `target := Overlay(have as a Draft, &normalized)` ("have as a Draft" through the rows → `Input` mapping pulled out of `ReadDraftsTx` into one helper both use); it deletes each stored value whose field `target.Values` lacks (field-id order, as today), puts `target.Values` in order, and writes each `target.Layout` row that differs from the stored row of its field. A base-only row equals what is stored and never writes, so the change rows and their order are today's. The `Apply` doc comment's rule sentence points at `Overlay` | The Spike 16 rule names one pure function in `sourcemetadata` used by the board read and the copy write; with `apply` on it, the rule is written once for every write and read; S16-77 calls it from `sourcecopy`, so it is exported now | Leaving `apply`'s inline rule beside `Overlay` (two copies a test must keep in step); folding it into `ListDraftWorkspace` (S16-77 would extract it again) |
| D-3 | **Add or edit, not both.** `DraftBoard` holds `Level`, `Parents`, `Owner *Owner` and `Draft *Draft`. With `Owner`, `Parents` is empty, `Level` equals `Owner.Level` (the wire `level` stays required, so every request names its board's level, and the Swift `level:` stays non-optional), the level has a level above it, and the owner exists; its type, Source and ancestors come from its row (`readAbove`). Without `Owner`, today's parent rules hold. Anything else is `ErrInvalid` | An Artifact, graph or Citation never changes its parents in its sheet, so the owner's row is the only true answer; one rule per mode | Taking parents with an owner and checking they match (a second source of truth to compare) |
| D-4 | **The board's own values and layout are `Overlay(stored, normalized draft)`.** Edit mode: `stored` is `ReadDraftTx(owner)` in the read's transaction. Add mode: `stored` is the empty `Draft`. The result is set on `ownerAbove.draft` | One path for both modes and for "no draft" (an absent draft overlays to the stored metadata) | Merging the draft into the stored rows inside `buildBoards` |
| D-5 | **`b.draft != nil` is the one test for "this board's own rows are not read from the catalog".** It replaces both `b.owner.ID != nil` tests in `buildBoards` (every draft board sets `draft`, D-4; every saved board has an id): (1) the owner loop adds `b.owner` to `own` and `all` only when `b.draft == nil`; (2) after `readByOwners` and `listLayoutByOwners`, each board with a draft sets `valuesOf[b.owner.key()] = draftRows(b.owner, *b.draft)` and `layoutOf[b.owner.key()] = b.draft.Layout`, before the extras loop, so a draft-valued extra loads its field as a stored one does; (3) the resolver's `in` always starts with `b.owner`. The doc comments of `buildBoards` and `ownerAbove` say so instead of "an owner with no id". `draftRows` gives each row `Owner: b.owner` (in add mode an owner with no id: its key is the level alone, unique in the call) and no row id, and returns the rows in field-id order, the order `readByOwners` gives a stored owner, so an extra with no layout row sorts as it would after `Apply` (`buildEntries` places extras in `in.values` order). `above` (the owner's level left out) is unchanged. `listWorkspaces` never sets `draft`. These are D-5 itself, not the Stop condition's extra branch | A saved board and a draft board stay one builder (rule "Boards flag needed fields; the engine decides the rows") | A second builder for drafts |
| D-6 | **The reply's entries carry the overlaid values.** An entry the draft valued has `has_value`, `value_text`, `mark` and `open_href` from the draft (normalized). `inherited` is from above, as today | The board shows what the requirement was read against; S15-39 takes only `requirement` (its D-10) | Annotation only, no values (a reply whose rows disagree with its marks) |
| D-7 | **Swift:** `getDraftMetadataBoard(projectDir:parents:level:owner:metadata:)` with `owner: MetadataOwner?` and `metadata: CatalogMetadataDraft?` (the name every store write gives a draft), no default arguments; both callers and the stub pass `nil`. FakeStore builds every draft-board key in one `private static func draftBoardKey(parents:owner:level:)`: `"<owner id>/<level rawValue>"` for an owner, today's `"<parent ids, sorted, comma-joined>/<level rawValue>"` otherwise; `getDraftMetadataBoard` and the create-Citation path use it. It records `(parents, level, owner, metadata)` and answers without reading the draft | The protocol cannot carry defaults; explicit `nil` shows each caller is in add mode; one key builder instead of three | A second store method for edit mode (two names for one read) |
| D-8 | **No budget assertion; the Scale test logs its time** | `TestListCitationsByArtifactScale` is the precedent; S15-39 leans on the logged number | A timing assertion (flaky on CI) |
| D-9 | **Boards are compared through `boardView` (test helper).** It maps entries, in order, to: field id, has value, value text, mark, suggested, stays without value, need, met elsewhere, alternatives (each as level plus field id or builtin), inherited text and inherited level. It leaves out row ids and owners, which differ between a stored row and a draft row by design | AC-1.2 and AC-1.7 need one definition of "the same board" | `reflect.DeepEqual` on `WorkspaceEntry` (fails on row ids) |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `sourcemetadata.normalizeDraftTx` *(new)* | func | the prelude of `apply` | It is that prelude, moved so the read calls it |
| `sourcemetadata.Overlay` *(new)* | func | `apply`'s inline draft rule | That rule, pulled out; `apply` now calls it (D-2) |
| `FakeStore.draftBoardKey` *(new)* | helper | the two hand-built keys in `FakeStore` | Replaces both (D-7) |
| `sourcemetadata.DraftBoard` *(new)* | type | `ListDraftWorkspace`'s `(level, parents)` arguments | S16-77 adds its type id, seed and date as fields instead of a fourth signature |
| `ownerAbove.draft` *(new)* | field | `ownerAbove` | The board's own rows when not read from the catalog |
| `draftRows(owner Owner, d Draft) []Row` *(new)* | func | `ReadDraftsTx` (rows → `Input`, the other way) | The inverse mapping, sorted by field id (D-5) |
| `inputsOf(rows []Row) []Input` *(new)* | func | the loop in `ReadDraftsTx` | Pulled out of it; `apply` uses it for "have as a Draft" (D-2) |
| `GetDraftMetadataBoardRequest.owner` = 5, `.metadata` = 6 *(new)* | proto fields | `MetadataOwner`, `MetadataDraft` messages | Reused as is |
| `boardView` *(new, test)* | helper | `entryOf`, `boardOf` (one entry, one board; neither compares) | D-9 |
| `runApplyOwner(c, userID, owner, d)` *(new, test)* | helper | `runApply` (Source owner only) | `runApply` becomes a one-line call of it |
| Reused test helpers | — | `newCitationOwners`, `newLevelOwner`, `seededWorld`, `newSource`, `entryOf`, `runDismissOwner`; handler `newMetadataOwners`, `newUserField`, `researcherSource`, `setFormats`, `metadataByField` | — |

Searched for: another overlay or merge of a `sourcemetadata.Draft` (`rg "Draft\{" core/ api/`: `parseDraft` builds one from the wire, `sourcecopy` reads one with `ReadDraftTx` / `ReadDraftsTx` and copies it verbatim or empties it; none merges two), another caller of `ListDraftWorkspace` (the handler and two tests only).

**Builds on.** `buildBoards` as the one board builder (S15-55); `ReadDraftTx`; `parseDraft` and `parseOwner`; `mapMetadataDraft` and `wireOwner` in GoStore; the S15-55 request shape.
**Deletes.** `apply`'s inline draft rule and its `haveLayout` map (replaced by `Overlay`, D-2); the rows → `Input` loop inside `ReadDraftsTx` (moved to `inputsOf`); both `b.owner.ID != nil` tests in `buildBoards` and the "an owner with no id (a draft's)" sentences in the `buildBoards` and `ownerAbove` doc comments (D-5); FakeStore's two hand-built draft-board keys (D-7). `ListDraftWorkspace`'s old signature is replaced in place.
**Next adds.** S16-77 adds `TypeID`, a seed Source and the date to `DraftBoard` and serves level `source`, calling `Overlay(ReadDraftTx(original), metadata)` for the seed and the request's one `metadata` field (no second draft field); `sourcecopy` calls `Overlay` for the copy write. S15-39 calls the Swift method with its owner in edit mode and its host's `draft`. S16-76 adds marks to `CatalogMetadataDraft`; `mapMetadataDraft` then sends them, and S16-76 settles them in `normalizeDraftTx` (D-1), so the read and the write settle alike.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| A draft board of an existing owner | `ListDraftWorkspace` → `readAbove` | A deleted owner is `ErrInvalid` (`readAbove`); its stored rows are read in the same transaction |
| A draft naming a field deleted since the sheet opened | `normalizeDraftTx` → `loadFields` | `ErrInvalid`, as the sheet's Save would be |
| A draft valuing a field its type neither suggests nor heads | `buildEntries` extras | An extra entry, as on a saved board |

### Scale

At the map's Scale ("a board showing up to 30 suggested fields, each with the value it inherits"): one read per call, no write, no cache key. Edit mode adds three queries to today's draft read: the owner's values and layout (`ReadDraftTx`) and the draft's fields (`normalizeDraftTx`); `buildBoards` skips the owner's own two reads. `TestGetDraftMetadataBoardScale` (T-9) builds a type suggesting 30 fields, each valued on the Source, an Artifact owner storing all 30, and a draft of 30 values and 30 layout rows, and logs the read's time. S15-39 makes one such read per row change.

### Edges

- **Assumptions.** `buildEntries` keys values and layout by field (`rowsByField`, `layoutRows`): one row per field. `normalizeDraftTx` refuses a repeated value id or layout id, and `Overlay` replaces by field, so the overlaid layout stays one row per field (T-2, T-4). `buildBoards` dedupes owners by `Owner.key`: the draft owner is one board per call and its level differs from every ancestor's.
- **Neighbors.** No draft with an owner equals the saved board (AC-1.2, T-5); an empty draft clears every value (AC-1.3); no owner and no draft equals today (AC-1.6, existing tests). A dismissed not-needed suggestion goes, a dismissed needed field stays (AC-1.4, AC-1.5).
- **Removed inputs.** A draft that clears a stored value removes what it contributed to a chain (AC-1.3). The inherited value is from above and is not removed by the draft (T-5's inherited check).
- **Real data.** T-6 runs AC-1.7's parity over every seeded type: per type, a Citation owner and a draft valuing every field its board names as an alternative. Each read with the draft equals the saved board after `Apply`.
- **Untrusted size.** The draft's values and layout come from the wire. Each id is checked once and unique before the one batched field load, and a field must exist, so both lists are bounded by the project's fields (69 seeded plus the researcher's). No other dimension multiplies.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/database/sourcemetadata` | `func normalizeDraftTx(tx *sql.Tx, d Draft) (Draft, error)` *(new)*; `apply` calls it (D-1) |
| `core/database/sourcemetadata` | `func Overlay(base Draft, over *Draft) Draft` *(new)* (D-2) |
| `core/database/sourcemetadata` | `type DraftBoard struct { Level vocabkey.Level; Parents []Owner; Owner *Owner; Draft *Draft }` *(new)*; `func ListDraftWorkspace(c *database.Catalog, b DraftBoard) ([]WorkspaceEntry, error)` (D-3, D-4) |
| `core/database/sourcemetadata` | `ownerAbove.draft *Draft` *(new)*; `buildBoards` (D-5); `draftRows` *(new)* |

Errors: `sourcemetadata.invalid` for AC-1.8 and AC-1.9; `valuemark.invalid` for a bad mark, as `Apply`.

### FFI

`api/proto/engine.proto`:

```proto
message GetDraftMetadataBoardRequest {
  string project_dir = 1;
  reserved 2;
  reserved "source_id";
  string level = 3; // "artifact", "graph" or "citation"
  // Add mode: the owners directly above the new one ... (as today). Empty with owner.
  repeated MetadataOwner parents = 4;
  // Edit mode: the existing owner at level; its row names what is above it.
  MetadataOwner owner = 5;
  // Absent = the stored metadata as is (none in add mode); present = laid
  // over it as Apply would save it (an empty one clears every value).
  MetadataDraft metadata = 6;
}
```

Handler `api/ffi/handlers/metadata.go` `GetDraftMetadataBoard`: parses `owner` with `parseOwner` only when present, `metadata` with `parseDraft`, and calls `ListDraftWorkspace` with a `DraftBoard`. Its doc comment names both modes. Regenerate with `./scripts/generate-proto.sh`.

### macOS

None — no view changes. The store layer only (D-7): `GenealogyStore.swift`, `GoStore.swift` (`req.owner = Self.wireOwner(owner)` and `req.metadata = Self.mapMetadataDraft(metadata)` when non-nil), `FakeStore.swift`, the two callers and the stub.

### Strings

None — no copy.

## 7. Steps

**STEP-1 — One check of a draft**
Files: `core/database/sourcemetadata/sourcemetadata.go`, `sourcemetadata_test.go`. Skill: `add-catalog-query`.
Do: D-1. No behaviour change in `Apply` or `CreateAll`.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/sourcemetadata/` passes, `TestApply` unchanged; T-1 passes.

**STEP-2 — The overlay, and `apply` on it**
Files: `sourcemetadata.go`, `sourcemetadata_test.go`.
Do: D-2, `Overlay` and `apply`'s diff against its result.
Check: T-2 passes; `TestApply` and every `CreateAll` test pass unchanged.

**STEP-3 — The board builder reads a draft owner's rows**
Files: `sourcemetadata.go`, `annotation.go` (`ownerAbove`).
Do: D-5 and `draftRows`. Nothing sets `draft` yet, so `ListDraftWorkspace` sets today's empty draft on its owner in this step (D-4's add mode).
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/sourcemetadata/` passes unchanged.

**STEP-4 — The draft read takes an owner and a draft**
Files: `sourcemetadata.go`, `sourcemetadata_test.go`; `api/ffi/handlers/metadata.go` (its one call becomes `DraftBoard{Level, Parents}`).
Do: D-3, D-4, `boardView`, `runApplyOwner`. Update `TestListDraftWorkspaceInherited` and `TestListDraftWorkspaceParents` to the new signature with no other change.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/... ./api/...` passes; T-3 – T-6 pass.

**STEP-5 — The wire fields and the handler**
Files: `api/proto/engine.proto`, generated `api/proto/engine/engine.pb.go` and `macos/App/Platform/Generated/engine.pb.swift`, `api/ffi/handlers/metadata.go`, `metadata_test.go`. Skill: `add-ffi-handler`.
Do: the FFI section. Bump the version per the header.
Check: `./scripts/generate-proto.sh` leaves no diff after a second run; T-7 – T-9 pass; T-9's log line is in the PR description.

**STEP-6 — Swift store**
Files: `GenealogyStore.swift`, `GoStore.swift`, `FakeStore.swift`, `SourcePageContext.swift`, `CitationComposerModel+Metadata.swift`, `OnboardingModelTests.swift`, `SourcePageModelTests.swift`, `CitationComposerModelTests.swift`. Skill: `add-swift-test`.
Do: D-7. Update the `getDraftMetadataBoard` doc comment to name edit mode and the draft. Extend `draftMetadataBoardEntries`' doc to the owner key.
Check: `scripts/check-pr.sh` xcode-test passes with no Swift warning; T-10, T-11 pass.

**STEP-7 — Docs**
Files: `docs/source-layer-data-model.md` § 5.4 (the `ListDraftWorkspace` paragraph: an existing owner, and a draft laid over its stored metadata by `Overlay`, annotated as its saved board would be after `Apply`), spike-15's `completed.md` and `deployment-plan.md` (map row), this plan (status).
Do: per the Definition of done.
Check: links resolve; `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-15/prs/S15-74-draft-board-against-its-draft.md` reports no errors.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `sourcemetadata_test.go` `TestNormalizeDraftTx` *(new)* | a value with spaces → trimmed; a url value → canonical; a repeated value id, a repeated layout id, a 15-byte id, an unknown field → `ErrInvalid`; a bad url → `ErrInvalid` with the field's id as params[0]; unknown with text → `valuemark.ErrInvalid` | D-1, AC-1.8 |
| T-2 | Go | `sourcemetadata_test.go` `TestOverlay` *(new)* | nil over → base; empty over values → no values, base layout; over layout row for a base field → that field's `SortOrder` and `Dismissed` are over's; for a new field → present with over's; base layout row not listed → kept as is; order: over's rows in over's order, then the base-only rows in base order | D-2 |
| T-3 | Go | `sourcemetadata_test.go` `TestListDraftWorkspaceDraft` *(new)*: `seededWorld`, a Source of `court_report` (`sourcetypes.Lookup`), `newCitationOwners` for its graph and Artifact as parents | draft Pages (`page_range`) "112–118" → Page needed, met elsewhere, Pages valued; draft layout dismissing `volume` → no `volume` entry; draft layout dismissing `page` → Page present, needed | AC-1.1, AC-1.4, AC-1.5 |
| T-4 | Go | same, `t.Run("refusals")` | owner with parents; owner level ≠ `Level`; owner at `source`; missing owner; no owner and no parents with a draft; repeated value id → `ErrInvalid` | AC-1.8, AC-1.9 |
| T-5 | Go | `sourcemetadata_test.go` `TestListDraftWorkspaceOwner` *(new)*, `court_report` Source storing Volume "4", an Artifact (`newLevelOwner`) storing Pages "12–14" | owner, no draft → `boardView` equals `boardView(ListWorkspace(owner))`; owner, empty draft → Page not met, Pages present with no value, Volume inherited "4" from the Source; a draft valuing two fields the type neither suggests nor heads (`newUserField`-style researcher fields), listed in reverse field-id order with no layout rows → `boardView` equals the board after `runApplyOwner` of that draft | AC-1.2, AC-1.3, AC-1.7, D-5, D-9 |
| T-6 | Go | `sourcemetadata_test.go` `TestDraftBoardMatchesApply` *(new)*, `seededWorld` | for each type of `sourcetypes.List` with origin `provenencia`: a Source (`newSource`) and a Citation (`newCitationOwners`); read its board with the Citation as owner and no draft; the draft values every distinct field named in any entry's `Annotation.Alternatives` (a `Field`, not a builtin) with "x", or `https://example.org/x` when its data type is url (the seed has only text and url); read with that draft, then `runApplyOwner` the draft and `ListWorkspace` → equal `boardView`s | AC-1.7, D-9 |
| T-7 | Go | `metadata_test.go` `TestGetDraftMetadataBoard` (extend) | its existing subtests, unchanged, send no owner and no draft → today's boards; `newMetadataOwners`, fields `newUserField` "Leaf" and "Leaves", and `setFormats` on the fixture Source's type (its id from `GetSourceWorkspace` on `m.sourceID`, as `TestMetadataBoardAncestors` reads it) with Full `{meta.leaf|meta.leaves}.` (Short and List empty); new Citation (parents `m.graph`, `m.artifact`) with a draft valuing Leaves → Leaf `met_elsewhere`; `m.citation` as owner with Leaves stored by `SetMetadata` and a present, empty `MetadataDraft{}` → Leaf not met; the Citation as owner with no draft equals `GetMetadataBoard`; refusals: owner with parents and owner level mismatch → `sourcemetadata.invalid`, a malformed owner id → `request.invalid_id` | AC-1.1, AC-1.2, AC-1.3, AC-1.6, AC-1.9 |
| T-8 | Go | same, `t.Run("a draft value Apply refuses")` | a url field from `newField(t, m.dir, m.userID, "Link", "url")`; new Citation (parents `m.graph`, `m.artifact`) with a draft valuing it "not a url" → `sourcemetadata.invalid`, params[0] the field id | AC-1.8 |
| T-9 | Go | `metadata_test.go` `TestGetDraftMetadataBoardScale` *(new)* | 30 `newUserField`s, a `researcherSource` whose type suggests them, each valued on the Source with `SetMetadata`; an Artifact made by `CreateArtifact` with a `MetadataDraft` of the 30; the Artifact as owner with a draft of 30 other values and 30 layout rows → 30 entries, each valued and inherited; logs the time | D-8 |
| T-10 | Swift | `SourcePageModelTests.addArtifactStartsFromTheDraftBoard` (extend) | the call's `owner` and `metadata` are nil | AC-2.2 |
| T-11 | Swift | `CitationComposerModelTests.newCitationMetadataLine` (extend) | the call's `owner` and `metadata` are nil | AC-2.2 |

AC-2.1 (GoStore's wire mapping) has no Swift test: GoStore is not unit tested (as in S15-55); T-7 covers the wire from Go, and STEP-6's build covers the Swift side.

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `TestApply`, `TestDraftBoardScenarios`, `TestListDraftWorkspaceParents`, `TestMetadataBoardAncestors`, `SourceGraphFormModelTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left (none expected)
- [ ] Sweep: `ListDraftWorkspace(c, level, parents)` and `getDraftMetadataBoard(projectDir:parents:level:)` `rg`'d across `.agents/`, `.cursor/rules/`, `docs/*.md` with no stale hit; `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated (none)
- [ ] UI matches the brief inventory (no UI)
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Domain doc updated: docs/source-layer-data-model.md § 5.4 draft board paragraph
- [ ] PR description: what shipped, AC evidence, T-9's logged time, deviations, manual check
```

## 10. Manual check

No view changes. In the app, confirm nothing moved:

1. Open a Source of type Court report. Add an Artifact: the sheet's board shows the same rows as on `main`.
2. Add an Evidence graph: same.
3. In the citation composer on that Source, start a new Citation: the Metadata line counts what it inherits, as on `main`.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| Moving `apply`'s prelude or its rule changes a refusal, a change row or their order | `TestApply` runs unchanged in STEP-1 before anything else changes; STEP-3 changes the builder alone, with every existing test unchanged |
| The draft owner's rows leak into another board of the same call | One board per draft call; T-5 compares against the saved board |

**Stop and report if:**

- `apply`'s prelude cannot move, or `apply` cannot write through `Overlay`, without changing a `TestApply` or `CreateAll` test expectation.
- T-6 finds a seeded type whose draft read and post-`Apply` board differ: that is a second reading of a draft, which D-1 and D-5 rule out.
- `buildBoards` needs a second builder or a branch on mode beyond `ownerAbove.draft` to pass T-3 – T-6.
- S16-77 has landed with its own overlay (then this PR reuses it, and D-2 is refreshed).

## 12. Open questions

None.

## 13. PR

**Title:** S15-74 — A draft board is annotated against its draft
**Body:** objective in one sentence; what shipped against each US; AC evidence; T-9's logged time; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-15/prs/S15-74-draft-board-against-its-draft.md`.
