# S16-77 — A draft board for a new Source

**Status:** Draft
**Spike / slice:** Spike 16 · Slice 8a — The Add and Copy Source sheets
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: no caller reads the new board until S16-75, and the Artifact, graph and Citation boards read as today)
**Board:** —
**Depends on:** S16-76 (landed [#1032](https://github.com/Jake-Robins-Studios/provenencia/pull/1032)); S15-74 (landed [#1031](https://github.com/Jake-Robins-Studios/provenencia/pull/1031)), whose `Overlay` this PR reuses
**Blocks:** S16-75
**Branch:** `s16-77-draft-board-new-source`
**Version bump:** minor, 0.56.0 → **0.57.0** (or the next minor after `main`'s `VERSION` when you rebase): four request fields and one response field on `GetDraftMetadataBoard`, which old clients leave out ([`docs/versioning.md`](../../../versioning.md)); `VERSION`, `core/version.go`, and all four `MARKETING_VERSION` lines in `macos/Provenencia.xcodeproj/project.pbxproj`
**Skills to load:** [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md), [`add-catalog-query`](../../../../.agents/skills/add-catalog-query/SKILL.md), [`add-date-value`](../../../../.agents/skills/add-date-value/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc` (table tests), `.cursor/rules/ffi-handlers.mdc`, `.cursor/rules/versioning.mdc`
**Context:** map scope entry [S16-77](../deployment-plan.md#s16-77--a-draft-board-for-a-new-source); working rules "(Batch 8) A copy's metadata is the original's, with the sheet's draft laid over it", "(Batch 8) The engine lays out the Copy sheet's board", "(Batch 8) Swift carries the marks it reads"; Spike 15 rule "Boards flag needed fields; the engine decides the rows"; the S15-74 plan's D-2 and **Landed** note ([`../../spike-15/prs/S15-74-draft-board-against-its-draft.md`](../../spike-15/prs/S15-74-draft-board-against-its-draft.md)); [`docs/source-layer-data-model.md`](../../../source-layer-data-model.md) § 4.2 and the `ListDraftWorkspace` paragraph of the layout section
**Runs on:** any machine with Go for STEP-1 to STEP-4; STEP-5 regenerates the protobuf for Go and Swift (`protoc`, `protoc-gen-go`, `protoc-gen-swift`), and the Swift build in `scripts/check-pr.sh` needs macOS with Xcode
**Planned:** 2026-11-29 against `main` @ `4c6f889`
**Review:** — (not reviewed yet)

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

## 1. Objective

The engine can lay out the board of a Source that does not exist yet: a type chosen on the sheet, an original Source whose metadata it starts from, the sheet's draft laid over that metadata, and the date the sheet holds. S16-75's Copy sheet reads it on open and on every type change, so the sheet never merges suggestions itself. The copy write lays the same draft over the same original with the same `Overlay`, so the board the sheet shows is the board the copy has once made.

**Why now.** Map review K8-3 and K8-4 (2026-11-26): `GetDraftMetadataBoard` refuses level `source`, reads its type from parents a new Source does not have, and reads the Source date by id. S16-75 is blocked on this read.

**What stays.** Every Artifact, graph and Citation board reads as today. Copy Source writes as today: the request has no draft yet (S16-75 adds it). Swift is unchanged apart from the regenerated protobuf file.

## 2. User stories

**US-1.** As the engine, when the Copy sheet asks for a new Source's board, I lay out the chosen type's board over the original's metadata and the sheet's draft, so that the sheet shows every value, the new type's empty suggestions and none of the original's dismissed ones.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | A Newspaper item original with Published in "Medicine Hat News", Page "3", and Publication place dismissed (both types suggest it); read level `source`, type Book, seed = the original, no draft | Page carries its value; Published in carries its value as an unsuggested extra (Book does not suggest it); Author, Publisher and every other Book suggestion are on the board, empty; Publication place is not on the board; the entries with a layout row come in the original's order, the rest after them |
| AC-1.2 | The same original, type Newspaper item (its own type), seed = the original, no draft | The board equals the original's saved board (`ListWorkspaces` of the original), entry for entry, `Date` annotation included |
| AC-1.3 | The same read with a draft {Published in "Calgary Herald"} | Published in "Calgary Herald"; Page empty (the draft's values replace the original's); Publication place still not on the board (a draft never undoes a dismiss by omission) |
| AC-1.4 | Type Newspaper item (its full format reads `{source.date:full}` outside any group); no date sent | The response's `date_requirement` is needed |
| AC-1.5 | A type whose full format is `{meta.leaf|source.date}.`, no seed; date absent → date 1890 → no date, mark Unknown → no date, mark Supplied | Leaf: needed, not met → met elsewhere → met elsewhere (an unknown date answers) → not met (Supplied with no date settles to no mark) |
| AC-1.6 | Level `source` with no `source_type_id`; with a type that does not exist; with parents; with a `source_type_id` at level `artifact`; with a date at level `artifact`; a seed that does not exist; a seed at another level; a seed with an owner | Each is `sourcemetadata.invalid` |
| AC-1.7 | A new Artifact's, graph's or Citation's board, with and without a draft, after this PR | The same entries as before it |

**US-2.** As the engine, when a copy is made with a draft, I write the original's metadata with that draft laid over it through the same `Overlay`, so that the copy's board is the board the sheet read.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | For every seeded type as the copy's type: an original of type Newspaper item with three values and one dismissed suggestion, a draft that changes one value, clears one and moves one layout row; read the seeded board, then write the copy's metadata the way `sourcecopy.Copy` does | The saved board of the copy equals the seeded board read before it |
| AC-2.2 | `sourcecopy.Copy` with `Metadata: true` and a `MetadataDraft` {publication "Calgary Herald", layout: url first} | The copy holds publication "Calgary Herald" and no url value; its layout lists url first, then the original's other rows (page still dismissed) |
| AC-2.3 | `Copy` with `Metadata: true` and no `MetadataDraft`; `Metadata: false` and no `MetadataDraft` | As today: the original's values and layout verbatim; no values and no layout |
| AC-2.4 | `Copy` with `Metadata: false` and a `MetadataDraft` | `sources.ErrInvalid`, nothing written |

**US-3.** As a contributor, when the Copy sheet reads a big Source's board, it stays one read.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | An original with 60 suggested fields, each valued, and a draft of 60 other values and 60 layout rows; read level `source` with the seed | 60 entries, each with the draft's value; the read's time is logged |

## 3. Scope

| In | Covered by |
| --- | --- |
| `DraftBoard` serves a new Source: `TypeID`, `Seed`, `Date`, `DateMark` (D-1, D-2, D-3) | STEP-1, AC-1.1 – AC-1.7 |
| `ListDraftWorkspace` returns the `Board`, its `Date` annotation included (D-4) | STEP-1, AC-1.4 |
| An existing Source owner's draft board is served like every other owner (D-5) | STEP-1, T-3 |
| `sourcecopy.CopyInput.MetadataDraft`, written through `Overlay` (D-6) | STEP-3, AC-2.2 – AC-2.4 |
| The seeded board equals the copy's saved board for every seeded type (D-7) | STEP-2, AC-2.1 |
| Wire: four request fields, one response field; the handler maps them (D-8) | STEP-4, STEP-5, AC-1.1 – AC-1.6 |
| A handler test at the map's Scale | STEP-5, AC-3.1 |

| Out | Home |
| --- | --- |
| The Copy sheet hosting the board; `CopySourceRequest` carrying a `MetadataDraft`; `copy_metadata` reserved and `CopyInput.Metadata` deleted | S16-75 |
| Swift reading `date_requirement` (from this read and from `GetSourceWorkspace`, which Swift does not map today) | S15-42 |
| Swift's store method taking the new request fields | S16-75 (its first caller); S15-74 already gave the method its owner and draft |
| Needed-field flags on the Copy board | S15-39 (they reach it through the entries' requirements) |
| A seed for a new Artifact, graph or Citation from a Swift sheet (the engine serves it, D-2) | not planned |
| Validating the sent date on the read (D-3) | not planned: the copy write validates it |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Draft board input | `core/database/sourcemetadata/sourcemetadata.go` `DraftBoard` | `Level`, `Parents`, `Owner`, `Draft`; nothing for a type, a seed or a date |
| Draft board read | same file, `ListDraftWorkspace` | Refuses any level with no ups (`!ok \|\| len(st.ups) == 0`), so level `source` is refused in both modes; takes the type and Source from the parents; returns `boards[0].Entries`, dropping `Board.Date` |
| Overlay | same file, `Overlay` | The one pure overlay (S15-74 D-2); `apply` and `ListDraftWorkspace` call it. Reused as is |
| Board builder | same file, `buildBoards` | Reads every board's date through `sources.GetManyTx(sourceIDs)` and returns `sources.ErrNotFound` when a board's `sourceID` has no Source; a new Source has none |
| Board owner | `core/database/sourcemetadata/annotation.go` `ownerAbove` | `owner`, `typeID`, `sourceID`, `upIDs`, `draft`; no date of its own |
| Owner check | `core/database/sourcemetadata/owner.go` `requireOwner` | `ErrInvalid` for a missing owner row; used by `apply` |
| Type read | `core/database/sourcetypes/sourcetypes.go` `GetByIDTx` | `sql.ErrNoRows` for a type that is not there |
| Copy write | `core/database/sourcecopy/sourcecopy.go` `CopyInput`, `apply` | `Metadata bool` keeps the original's metadata whole or drops it whole; no draft |
| Copy compose | same file, `CreateFromDraft` | `sourcemetadata.CreateAll` writes `d.Metadata` on the new Source; `CreateAll` checks and normalizes it (`normalizeDraftTx`) |
| Wire | `api/proto/engine.proto` `GetDraftMetadataBoardRequest` (fields 1, 3 – 6; 2 reserved), `GetDraftMetadataBoardResponse` (`entries = 1`) | No type, seed or date; no date requirement |
| Handler | `api/ffi/handlers/metadata.go` `GetDraftMetadataBoard` | Maps parents, owner and draft; returns entries only |
| Head parsing | `api/ffi/handlers/sources.go` `sourceHeadFromProto`; `core/valuecodec/valuecodec.go` `OptionalDateFromProto`; `api/ffi/handlers/catalog.go` `optionalID`; `api/ffi/handlers/value_mark.go` `parseValueMark` | The date, mark and optional id parsers the handler reuses |
| Date settle | `core/database/sources/sources.go` `SetDate` | Settles the mark with `valuemark.Settle(mark, date != nil)` before it writes |
| Swift | `macos/App/Platform/GoStore.swift` `getDraftMetadataBoard` | Sends level, parents, owner, metadata; maps `resp.entries`. Unchanged |
| Tests | `core/database/sourcemetadata/sourcemetadata_test.go` `TestListDraftWorkspaceParents` (rows "AC-3.4 a Source draft with parents" and "…with none"), `TestListDraftWorkspaceDraft` (row "owner at source"), `TestDraftBoardMatchesApply`, `TestSourceBoardBuiltins`; helpers `seededWorld`, `newSource`, `testType`, `vocabWorld`, `runApplyOwner`, `runCreateAll`, `entryOf`, `boardView`, `seededField` | The two "Source draft" rows stay refusals; "owner at source" becomes served (D-5) |
| Tests | `core/database/sourcecopy/sourcecopy_test.go` `TestCopy`, `seedObituary`, `runCopy`, `workspaceKeys`, `layoutOf` | `seedObituary`'s original holds publication and url, with page dismissed |
| Tests | `api/ffi/handlers/metadata_test.go` `TestGetDraftMetadataBoard` (row "source level"), `TestGetDraftMetadataBoardScale`; `api/ffi/handlers/harness_test.go` `seededTypeID`, `sourceFixture` | "source level" sends a parent at level `source`, which stays refused |

**Precedent.** S15-74 ([#1031](https://github.com/Jake-Robins-Studios/provenencia/pull/1031)) gave `DraftBoard` its `Owner` and `Draft`, exported `Overlay`, and pinned "draft board = saved board after the write" with `TestDraftBoardMatchesApply` over every seeded type. Copy its shape: one new mode in `ListDraftWorkspace`'s validation block, the rest through `buildBoards` unchanged, and the every-seeded-type equivalence test. The wire precedent is `CopySourceRequest`'s `date = 12` / `date_mark = 13` pair, parsed as `sourceHeadFromProto` parses it.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | **A new owner at a level with no level above it names its type.** `DraftBoard.TypeID` is set exactly when `Owner` is nil and the level has no ups (today only `source`); it is `ErrInvalid` anywhere else. The type must exist (`sourcetypes.GetByIDTx`; `sql.ErrNoRows` → `ErrInvalid`). The new Source's board has no ancestors and no `sourceID` | The level's ups decide the mode, so a later top level needs no new branch; the Source page's type comes from its row, a new Source's from the sheet | A `Level == LevelSource` check — a one-off branch on a level name |
| D-2 | **`Seed` is an existing owner at `Level` whose stored metadata a new owner starts from.** Valid only with no `Owner` (`ErrInvalid` with one), at any level; `Seed.Level != Level` or a missing seed row (`requireOwner`) is `ErrInvalid`. The held draft is `ReadDraftTx(seed)` in place of nothing, and `Draft` is laid over it by `Overlay` as for an existing owner | One rule for every level: the seed swaps the base `Overlay` reads from, nothing else | A `seed_source_id` string — a Source-only field the next copy (an Artifact) would repeat |
| D-3 | **The date the requirement reads rides the board as sent.** `DraftBoard.Date *datevalue.Value` and `DateMark valuemark.Mark`, valid only with `TypeID` (a non-nil `Date` or a non-zero `DateMark` without it is `ErrInvalid`). The board's Source-date built-in is `citationformat.Value{Date: Date, Mark: valuemark.Settle(DateMark, Date != nil)}`, the settle `sources.SetDate` writes. The read does not validate the date: a date the copy write would refuse still counts as present | Mirrors `sourcecopy.Draft`'s `Date` / `DateMark`, so the read and the write hold the same pair; a half-typed date must not fail the board read | `datevalue.Validate` on the read — the sheet's own check and the write already refuse it |
| D-4 | **`ListDraftWorkspace` returns `(Board, error)`.** The `Date` annotation is set at level `source` by `buildBoards` as today; every caller that wanted entries reads `.Entries` | `buildBoards` already computes it; the Copy sheet's date field needs it (S15-42) | A second function beside it — two names for one read |
| D-5 | **An existing Source owner is served.** The level-has-no-ups refusal goes; edit mode at level `source` reads the Source's stored type and date, as every other owner does. `TestDraftBoardMatchesApply` covers it | Removing the refusal is the generic rule; keeping it would need a level-specific check | Keeping "owner at source" refused — a branch no rule asks for |
| D-6 | **`sourcecopy.CopyInput` gains `MetadataDraft *sourcemetadata.Draft`.** With `Metadata` true, `apply` sets `d.Metadata = sourcemetadata.Overlay(d.Metadata, in.MetadataDraft)` (nil: as stored, today's behaviour). With `Metadata` false: no metadata, as today, and a non-nil `MetadataDraft` is `sources.ErrInvalid` before any write. `CreateAll` checks and normalizes the laid draft, as it does today. The handler sends no draft in this PR | The working rule's one overlay, used by the write now so D-7 can pin board = copy; S16-75 deletes the bool with its tick, and keeping it here keeps an unticked copy free of the original's layout rows | Replacing the bool with the pointer now — an unticked copy would then carry the original's dismissals, a behaviour change S16-75 owns |
| D-7 | **The seeded board equals the copy's saved board.** Pinned in `sourcemetadata` over every seeded type (no import of `sourcecopy`: it imports `sourcemetadata`), with `CreateAll(Overlay(ReadDraftTx(original), &draft))` as the write, and once in `sourcecopy` through `Copy` itself | The same proof S15-74 gave edit mode; the `sourcecopy` case pins that `Copy` writes through `Overlay` | — |
| D-8 | **Wire.** `GetDraftMetadataBoardRequest` gains `source_type_id = 7` (string), `seed = 8` (`MetadataOwner`), `date = 9` (`DateValueInput`), `date_mark = 10` (`ValueMark`); `GetDraftMetadataBoardResponse` gains `date_requirement = 2` (`CitationRequirement`), absent off level `source` or when the formats do not read the date. The handler parses with `optionalID`, `parseOwner`, `valuecodec.OptionalDateFromProto` and `parseValueMark`, and maps the response with `requirementProto`. Swift's `GoStore` and `FakeStore` are not changed | Same names and parsers as `CopySourceRequest` and `GetSourceWorkspaceResponse.date_requirement` | — |
| D-9 | **Errors.** Every refusal of D-1 – D-3 is `sourcemetadata.ErrInvalid`, as a missing parent or owner is today | One code for a board request the engine cannot serve | `sources.ErrNotFound` for a missing seed — the read's other missing referents are `ErrInvalid` |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `DraftBoard.TypeID`, `.Seed`, `.Date`, `.DateMark` *(new)* | fields | `DraftBoard` (S15-74 named it for this) | Extended |
| `ownerAbove.date *citationformat.Value` *(new)* | field | `ownerAbove.draft` (a board's own values held in place of the catalog's) | Extended: the date held in place of the Source row's |
| `sourcecopy.CopyInput.MetadataDraft` *(new)* | field | `sourcecopy.Draft.Metadata` | Extended; the overlay is `sourcemetadata.Overlay` |
| `GetDraftMetadataBoardRequest` fields 7 – 10, `GetDraftMetadataBoardResponse.date_requirement` *(new)* | proto | `CopySourceRequest.date` / `date_mark`; `GetSourceWorkspaceResponse.date_requirement` | Same types and names |
| `TestSeededDraftBoardMatchesCreate` *(new)* | test | `TestDraftBoardMatchesApply` | Same loop, new mode |
| `TestListDraftWorkspaceNewSource` *(new)* | test | `TestListDraftWorkspaceDraft` | Its table shape |
| `TestCopyMetadataDraft` *(new)* | test | `TestCopy` | Its world (`seedObituary`) |
| `TestGetDraftMetadataBoardNewSource`, `TestGetDraftMetadataBoardSeedScale` *(new)* | tests | `TestGetDraftMetadataBoard`, `TestGetDraftMetadataBoardScale` | Their helpers |

Searched: `rg "Seed|seed" core/database/sourcemetadata core/database/sourcecopy` (no seed concept), `rg "date_requirement|DateRequirement" api` (one, on `GetSourceWorkspaceResponse`), `rg "func Overlay|Overlay\(" core` (one overlay).

**Builds on.** S15-74's `DraftBoard`, `Overlay` and `TestDraftBoardMatchesApply`; `buildBoards` and `annotate` unchanged in their rules; `sourceHeadFromProto`'s parsers.
**Deletes.** The level-has-no-ups refusal at the top of `ListDraftWorkspace`, and the test rows that pin it: `TestListDraftWorkspaceDraft` "owner at source" (now served, D-5). The doc sentences that say a draft board serves Artifacts, graphs and Citations only: the `ListDraftWorkspace` and `GetDraftMetadataBoard` doc comments, the proto comment `// "artifact", "graph" or "citation"`, and the § 5 paragraph of `docs/source-layer-data-model.md`.
**Next adds.** S16-75 sends `source_type_id`, `seed` (the original), `metadata` and the date on open and on each type change, adds `CopySourceRequest.metadata` mapped to `CopyInput.MetadataDraft`, reserves `copy_metadata`, and deletes `CopyInput.Metadata` with its branch in `apply`. S15-42 maps `date_requirement` from this response and from `GetSourceWorkspaceResponse`.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| A draft board at level `source`, new or existing | `ListDraftWorkspace` → `buildBoards` | No session state; a missing type or seed is `ErrInvalid` (AC-1.6); an existing Source's board equals `ListWorkspaces` (T-3) |
| `buildBoards` with a board whose `sourceID` is nil | `buildBoards` `sources.GetManyTx`, `dateOf` | A board with `date` set adds no id to the read and takes its own date; `ancestors()` of a Source is none (`OwnersAbove`) |
| `Copy` with a draft | `sourcecopy.apply` → `CreateFromDraft` → `CreateAll` | A refused draft value is `sourcemetadata.ErrInvalid` naming its field, nothing written (`writes.Run` rolls back) |

### Scale

At the map's Batch 8 Scale (a Source with 60 metadata values and 200 Artifacts): the seeded read is one read transaction, as every draft board is: one type read, one suggestions read, one values read and one layout read of the seed (`ReadDraftTx`), the field rows in one read, and no Source read. The 200 Artifacts are not read. Work is linear in the seed's values plus the draft's. T-7 runs at 60 values and logs the time. The copy write adds no read: `ReadDraft` already reads the original's metadata.

### Edges

- **Assumptions.** `buildBoards` assumes every board has a `sourceID` whose Source exists: a new Source's board has none, so a board with `date` set is read from it and adds no id (T-1, AC-1.1). `ancestors()` returns none for level `source`, so `above` is empty and `MetElsewhere` comes only from a chain's later options (AC-1.5). `Overlay` assumes over's layout ids are unique: `normalizeDraftTx` checks the draft first on the read, and `CreateAll` checks the laid result on the write (T-5 "a repeated layout row").
- **Neighbors.** Type = the original's own type → the original's saved board (AC-1.2). No seed and no draft → the type's empty board (T-1 "a blank new Source"). Seed and an empty draft → no values, the seed's layout (T-1 "an empty draft keeps the seed's layout"). A seed value in a field the new type neither suggests nor heads → an extra, valued (T-1 "an extra stays"). A dismissed seed row the new type's formats need → shown (T-1 "a needed dismissed field shows"). An existing Source owner with a draft → as `Apply` would save it (T-3).
- **Removed inputs.** A seed value the draft leaves out is gone from the board and from the copy: the draft's values are the values (AC-1.3, AC-2.2). A seed layout row the draft leaves out stays, so a dismiss survives (AC-1.3). A seed deleted while the sheet is open makes the next read `ErrInvalid` (AC-1.6) and the copy write `sources.ErrNotFound`, as today. A type deleted meanwhile makes the read `ErrInvalid`.
- **Real data.** T-2 runs every seeded type as the copy's type over one Newspaper item original, both layout flips, as `TestDraftBoardMatchesApply` does.
- **Untrusted size.** The seed is one owner; the draft is bounded by what a sheet sends, as on every draft board today (S15-74). No new dimension.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/database/sourcemetadata` | `DraftBoard` gains `TypeID []byte`, `Seed *Owner`, `Date *datevalue.Value`, `DateMark valuemark.Mark` (doc comments per D-1 – D-3). `ListDraftWorkspace(c, b) (Board, error)`: validation per D-1 – D-3 and D-5 before the transaction; in it, a new Source's board is `ownerAbove{owner: Owner{Level: b.Level}, typeID: b.TypeID, date: &settled}`, the type checked with `sourcetypes.GetByIDTx`; the held draft is `ReadDraftTx(*b.Seed)` when a seed is set (after `requireOwner`), else `ReadDraftTx(owner)` in edit mode, else empty. `buildBoards`: a board with `date` set adds no `sourceID` to the read and its built-in is `*date` |
| `core/database/sourcemetadata/annotation.go` | `ownerAbove` gains `date *citationformat.Value` ("the Source date when the board's Source has no row yet") |
| `core/database/sourcecopy` | `CopyInput.MetadataDraft *sourcemetadata.Draft`; `apply` per D-6; the package doc's metadata sentence says the metadata is the original's with the draft laid over it |

```go
// DraftBoard (additions)
// TypeID is a new owner's Source type at a level with no level above it (a new
// Source): set exactly then. The type must exist.
TypeID []byte
// Seed is an existing owner at Level whose stored metadata a new owner starts
// from in place of nothing; Draft is laid over it. Only with no Owner.
Seed *Owner
// Date and DateMark are a new Source's date as the sheet holds it (nil:
// undated); the mark is settled against it as sources.SetDate settles it. Only
// with TypeID.
Date     *datevalue.Value
DateMark valuemark.Mark
```

Errors: `sourcemetadata.invalid` → every D-1 – D-3 refusal (D-9); `sources.invalid` → `Copy` with `Metadata` false and a draft.

### FFI

`api/proto/engine.proto`:

```proto
message GetDraftMetadataBoardRequest {
  // fields 1 – 6 as today; level's comment: "source", "artifact", "graph" or "citation"
  // New-Source mode (a level with none above it): the new Source's type, in
  // place of parents. Empty otherwise.
  string source_type_id = 7;
  // A new owner's starting metadata: an existing owner at level (Copy Source's
  // original). metadata is laid over it. Absent: the new owner holds nothing.
  MetadataOwner seed = 8;
  // New-Source mode: the date the sheet holds, which the type's citation
  // formats read. Absent or blank kind: undated.
  DateValueInput date = 9;
  ValueMark date_mark = 10; // absent: no mark; settled against date (valuemark.Settle)
}

message GetDraftMetadataBoardResponse {
  repeated MetadataWorkspaceEntry entries = 1;
  // What the type asks of the Source date at level source; absent at every
  // other level, or when its citation formats do not read it.
  CitationRequirement date_requirement = 2;
}
```

Handler `api/ffi/handlers/metadata.go` `GetDraftMetadataBoard` maps the fields (D-8) and sets `DateRequirement: requirementProto(board.Date)`; its doc comment adds the new-Source mode and the seed. Regenerate with `./scripts/generate-proto.sh`.

### macOS

None — no Swift source changes; `macos/App/Platform/Generated/engine.pb.swift` is regenerated.

### Strings

None — no user-facing copy.

## 7. Steps

**STEP-1 — The draft board serves a new Source**
Files: `core/database/sourcemetadata/sourcemetadata.go`, `annotation.go`, `sourcemetadata_test.go`. Skill: `add-catalog-query`, `add-date-value`.
Do: D-1 – D-5 and §6 Go core for `sourcemetadata`. Change the ten `ListDraftWorkspace` call sites in `sourcemetadata_test.go` to read `.Entries`. Move "owner at source" out of `TestListDraftWorkspaceDraft`'s refusals (T-3 covers it). Add T-1 and T-3.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/sourcemetadata/` passes; `go build ./...` fails only in `api/ffi/handlers` (the caller fixed in STEP-4).

**STEP-2 — The seeded board equals the written one for every seeded type**
Files: `core/database/sourcemetadata/sourcemetadata_test.go`.
Do: T-2.
Check: `CGO_ENABLED=1 go test -tags fts5 -run 'TestSeededDraftBoardMatchesCreate|TestDraftBoardMatchesApply' ./core/database/sourcemetadata/` passes.

**STEP-3 — Copy lays a draft over the original's metadata**
Files: `core/database/sourcecopy/sourcecopy.go`, `sourcecopy_test.go`.
Do: D-6; T-5.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/sourcecopy/` passes.

**STEP-4 — The handler compiles against the new read**
Files: `api/ffi/handlers/metadata.go`.
Do: `GetDraftMetadataBoard` reads `board.Entries` from the new return value; nothing else yet.
Check: `CGO_ENABLED=1 go test -tags fts5 ./api/ffi/handlers/ -run 'DraftMetadataBoard|MetadataBoard'` passes.

**STEP-5 — The wire carries the new Source's board**
Files: `api/proto/engine.proto`, `api/proto/engine/engine.pb.go` and `macos/App/Platform/Generated/engine.pb.swift` (via the script), `api/ffi/handlers/metadata.go`, `api/ffi/handlers/metadata_test.go`. Skill: `add-ffi-handler`.
Do: D-8 and §6 FFI; `./scripts/generate-proto.sh`; T-6, T-7.
Check: `CGO_ENABLED=1 go test -tags fts5 ./api/ffi/...` passes; `git diff --stat` shows the regenerated Go and Swift files.

**STEP-6 — Version**
Files: `VERSION`, `core/version.go`, `macos/Provenencia.xcodeproj/project.pbxproj` (four `MARKETING_VERSION` lines).
Do: the header's bump.
Check: `rg -n "0\.56\.0" VERSION core/version.go macos/Provenencia.xcodeproj/project.pbxproj` has no hit (or the old version you rebased from).

**STEP-7 — Docs**
Files: `docs/source-layer-data-model.md` (the `ListDraftWorkspace` paragraph: "For a new Source it reads against the type the sheet names, starting from a seed Source's metadata when one is given, with the date the sheet holds"; § 4.2: one sentence that a copy's metadata is the original's with the sheet's draft laid over it by `Overlay`, which the Copy sheet's board reads too); `docs/deployment-plan/spike-16/deployment-plan.md` (map row status); `docs/deployment-plan/spike-16/completed.md` (one paragraph); this plan (Status and a **Landed** note).
Do: per the Definition of done.
Check: `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-16/prs/S16-77-draft-board-new-source.md` reports no error; links resolve.

Commits: one per behavior. The subject is one full imperative sentence that says what changed, ending in a period, like the rest of `git log` ("Serve a draft board for a new Source from its type, a seed and a date."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/database/sourcemetadata/sourcemetadata_test.go` `TestListDraftWorkspaceNewSource` *(new)* | `seededWorld`; original = `newSource` of seeded `newspaper_item` with `published_in` "Medicine Hat News", `page` "3", `publication_place` dismissed (`runDismissOwner`). Subtests: "a seeded Book" → AC-1.1 (`entryOf` per key; `publication_place` absent; order); "its own type" → `boardView(got.Entries)` and `got.Date` equal `ListWorkspaces` of the original (AC-1.2); "a draft over the seed" → AC-1.3; "a blank new Source" (Book, no seed, no draft) → every entry empty, `boardView` equals the entries of a new Book Source made with `newSource`; "an empty draft keeps the seed's layout" → no values, `publication_place` still absent; "an extra stays" → a user field valued on the original is an unsuggested valued entry on the Book board; "a needed dismissed field shows" → a `testType` whose full format reads `{meta.page}` outside a group, seed with `page` dismissed and empty → `page` on the board, needed; "the date" → AC-1.4 (`newspaper_item`, `got.Date.Need` needed) and AC-1.5 (a `testType` with full `{meta.leaf|source.date}.`, four rows); "refusals" table → AC-1.6 plus "a mark without a type" (artifact level, `DateMark` Unknown) | AC-1.1 – AC-1.6, D-1 – D-4 |
| T-2 | Go | same file, `TestSeededDraftBoardMatchesCreate` *(new)* | `seededWorld`; one `newspaper_item` original with three values and one dismissed suggestion. For each seeded type, both `flip` passes of the `fullDraft` closure in `TestDraftBoardMatchesApply` (lift it to a file-level helper `fullDraft` so both tests call it): read `ListDraftWorkspace{Level: source, TypeID, Seed: &original, Draft: &draft, Date: 1890}`; then a `newSource` of that type, its date set to 1890 through `sources.SetDate` in a write, and `runCreateAll(Overlay(ReadDraftTx(original), &draft))` on it; `boardView(read.Entries)` and `read.Date` equal `ListWorkspaces` of the new Source. A read error and a write error agree | AC-2.1, D-7 |
| T-3 | Go | same file, `TestDraftBoardMatchesApply` | The owner loop gains the Source itself (`sourceOwner(src.ID)`), so its no-draft board equals `ListWorkspace` and its draft board equals the board after `runApplyOwner` | D-5 |
| T-4 | Go | same file, `TestListDraftWorkspaceParents` | Rows "AC-3.4 a Source draft with parents" and "…with none" stay refusals (no `TypeID`) | AC-1.6 |
| T-5 | Go | `core/database/sourcecopy/sourcecopy_test.go` `TestCopyMetadataDraft` *(new)* | `seedObituary`; subtests: "a draft over the original" → AC-2.2 (`workspaceKeys`, `layoutOf`); "no draft" and "metadata off" → AC-2.3, equal to what `TestCopy` asserts today; "metadata off with a draft" → `sources.ErrInvalid`, `countFor` shows no new Source (AC-2.4); "a repeated layout row" → `sourcemetadata.ErrInvalid`, nothing written; "the board the sheet read" → `ListDraftWorkspace` with the same type, seed, draft and date, then `Copy`, then `ListWorkspace` of the copy: the same field ids, values and order (D-7) | AC-2.2 – AC-2.4, D-6, D-7 |
| T-6 | Go | `api/ffi/handlers/metadata_test.go` `TestGetDraftMetadataBoardNewSource` *(new)* | `sourceFixture`; a `newspaper_item` Source (`seededTypeID`) with `published_in` set by `SetMetadata` and `publication_place` dismissed by `DismissMetadataSuggestion`; request `{Level: "source", SourceTypeId: seededTypeID(…, "book"), Seed: sourceOwnerProto(original)}` → `published_in` valued, the book's other suggestions empty, no `publication_place` entry; the same with `SourceTypeId` the newspaper type and no date → `date_requirement` needed; `Date: {Kind: "point", StartYear: 1890}` with the newspaper type → `date_requirement` needed (the date is what it reads; `MetElsewhere` stays false for a head); refusals: no type, a malformed type id (`errInvalidID`), a seed of another level, a type with `Level: "artifact"` and a parent | AC-1.1, AC-1.4, AC-1.6, D-8 |
| T-7 | Go | same file, `TestGetDraftMetadataBoardSeedScale` *(new)* | As `TestGetDraftMetadataBoardScale` with `n = 60`: a researcher type suggesting 60 fields, the original valued on each; request level `source`, that type, the seed, a draft of 60 "typed" values and 60 layout rows → 60 entries, each "typed"; logs the time | AC-3.1 |
| T-8 | Go | `TestGetDraftMetadataBoard` | Unchanged and green: the Artifact, graph and Citation boards read as before | AC-1.7 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `TestDraftBoardScenarios`, `TestListDraftWorkspaceParents`, `TestListDraftWorkspaceDraft`, `TestCopy`, `TestGetDraftMetadataBoard`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left — none (no copy)
- [ ] Sweep: rg -n '"artifact", "graph" or "citation"|a level with none above it|level with no level above it' api core docs .agents finds only the new wording; scripts/check-guidance-names.py passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated — none
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New — no UI
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated (if gated) — not gated
- [ ] Domain doc updated: docs/source-layer-data-model.md (STEP-7)
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

None in the app: no view reads the new board until S16-75. The reviewer runs `CGO_ENABLED=1 go test -tags fts5 -run 'NewSource|SeededDraftBoard|CopyMetadataDraft|SeedScale' -v ./core/database/sourcemetadata/ ./core/database/sourcecopy/ ./api/ffi/handlers/` and reads T-7's logged time, then opens an existing Source's Artifact sheet in the app and sees its board as before.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| `buildBoards` reads a nil `sourceID` and returns `sources.ErrNotFound` | A board with `date` set adds no id (§6 Go core); T-1 "a blank new Source" |
| T-2 finds a seeded type whose seeded board and written board differ | That is a real divergence between the read and `CreateAll`: stop and report the type and the first differing entry |
| The `.Entries` change hides a caller outside the test file | `go build ./...` after STEP-1 names every caller |

**Stop and report if:**

- `ListDraftWorkspace`, `Overlay`, `buildBoards` or `sourcecopy.apply` no longer has the shape §4 gives.
- T-2 or T-5 "the board the sheet read" fails for a reason other than a bug in this PR's code (a difference in what `CreateAll` and the board read treat as a value).
- Serving an existing Source owner (D-5) breaks a test outside `sourcemetadata_test.go`.
- `./scripts/generate-proto.sh` changes more than the `GetDraftMetadataBoard` messages.
- A Swift file other than `engine.pb.swift` needs a change to build.

## 12. Open questions

None.

## 13. PR

**Title:** S16-77 — A draft board for a new Source
**Body:** objective in one sentence; what shipped against US-1 to US-3; AC evidence (test names); deviations from the plan; T-7's logged time; `Plan: docs/deployment-plan/spike-16/prs/S16-77-draft-board-new-source.md`.
