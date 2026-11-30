# S16-77 — A draft board for a new Source

**Status:** Landed in [#1042](https://github.com/Jake-Robins-Studios/provenencia/pull/1042) (2026-11-29)
**Landed:** As planned, except: T-5 counts `SELECT COUNT(*) FROM sources WHERE id != ?` (the original) as 0 where the plan says the count is still 1, because `countFor` takes an id; T-6 drops its Artifact-board check (T-8 covers it); the handler's doc comment names the Source-level refusal as "a Source level with neither an owner nor a new Source". `Overlay` is unexported (review MNT-1).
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
**Context:** map scope entry [S16-77](../deployment-plan.md#s16-77--a-draft-board-for-a-new-source); working rules "(Batch 8) A copy's metadata is the original's, with the sheet's draft laid over it", "(Batch 8) The engine lays out the Copy sheet's board", "(Batch 8) Swift carries the marks it reads"; Spike 15 rule "Boards flag needed fields; the engine decides the rows"; the S15-74 plan's D-2 and **Landed** note ([`../../spike-15/prs/S15-74-draft-board-against-its-draft.md`](../../spike-15/prs/S15-74-draft-board-against-its-draft.md)); [`docs/source-layer-data-model.md`](../../../source-layer-data-model.md) § 4.2 and § 5.4
**Runs on:** any machine with Go for STEP-1 to STEP-5; STEP-6 regenerates the protobuf for Go and Swift (`protoc`, `protoc-gen-go`, `protoc-gen-swift`, as `scripts/generate-proto.sh` checks), and the Swift build in `scripts/check-pr.sh` needs macOS with Xcode
**Planned:** 2026-11-29 against `main` @ `4c6f889`
**Review:** [`S16-77-draft-board-new-source.review.md`](S16-77-draft-board-new-source.review.md) — Fits with changes — Ready with changes, two rounds; every blocker Fixed; nothing open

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

The engine can lay out the board of a Source that does not exist yet: a type chosen on the sheet, an original Source whose metadata it starts from, the sheet's draft laid over that metadata, and the date the sheet holds. S16-75's Copy sheet reads it on open and on every type change, so the sheet never merges suggestions itself. The copy write lays the same draft over the same original through the same function, so the board the sheet shows is the board the copy has once made.

**Why now.** Map review K8-3 and K8-4 (2026-11-26): `GetDraftMetadataBoard` refuses level `source`, reads its type from parents a new Source does not have, and reads the Source date by id. S16-75 is blocked on this read.

**What stays.** Every Artifact, graph and Citation board reads as today. Copy Source writes as today: the request has no draft yet (S16-75 adds it). Swift is unchanged apart from the regenerated protobuf file.

## 2. User stories

**US-1.** As the engine, when the Copy sheet asks for a new Source's board, I lay out the chosen type's board over the original's metadata and the sheet's draft, so that the sheet shows every value, the new type's empty suggestions and none of the original's dismissed ones.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | A Newspaper item original with Published in "Medicine Hat News", Page "3", and Publication place dismissed (both types suggest it); read level `source`, type Book, seed = the original, no draft | Page carries its value; Published in carries its value as an unsuggested extra (Book does not suggest it); Author, Publisher and every other Book suggestion are on the board, empty; Publication place is not on the board; the entries with a layout row come in the original's order, the rest after them |
| AC-1.2 | The same original, type Newspaper item (its own type), seed = the original, no draft, no date (the original is undated) | The board equals the original's saved board (`ListWorkspaces` of the original), entry for entry, `Date` annotation included |
| AC-1.3 | The same read with a draft {Published in "Calgary Herald"} | Published in "Calgary Herald"; Page empty (the draft's values replace the original's); Publication place still not on the board (a draft never undoes a dismiss by omission) |
| AC-1.4 | Type Newspaper item (its full format reads `{source.date:full}` outside any group); no date sent | `Board.Date` (and the response's `date_requirement`) is needed |
| AC-1.5 | A type whose full format is `{meta.leaf\|source.date}.`, no seed; date absent → point 1890 → no date, mark Unknown → no date, mark Supplied → point with no year | Leaf: needed, not met → met elsewhere → met elsewhere (an unknown date answers) → not met (Supplied with no date settles to no mark) → not met (a date that prints nothing answers nothing) |
| AC-1.6 | `NewSource` with no type; with a type id that is not 16 bytes; with a type that does not exist; at level `artifact`; with parents; with an owner; a seed that does not exist; an Artifact's id as the seed | Each is `sourcemetadata.invalid` |
| AC-1.7 | A new Artifact's, graph's or Citation's board, with and without a draft, after this PR | The same entries as before it |

**US-2.** As the engine, when a copy is made with a draft, I write the original's metadata with that draft laid over it through the function the board read uses, so that the copy's board is the board the sheet read.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | For every seeded type as the copy's type: a Newspaper item original with three values and one dismissed suggestion and a draft over it; read the seeded board, then write the copy's metadata with the call `sourcecopy.Copy` makes | The saved board of the copy equals the seeded board read before it |
| AC-2.2 | `sourcecopy.Copy` with `Metadata: true` and a `MetadataDraft` {publication "Calgary Herald"; layout: url at 0} | The copy holds publication "Calgary Herald" and no url value; its layout lists url first, then the original's other rows (page still dismissed) |
| AC-2.3 | `Copy` with `Metadata: true` and no `MetadataDraft`; `Metadata: false` and no `MetadataDraft` | As today: the original's values and layout verbatim; no values and no layout |
| AC-2.4 | `Copy` with `Metadata: false` and a `MetadataDraft` | `sources.ErrInvalid`, nothing written |

**US-3.** As a contributor, when the Copy sheet reads a big Source's board, it stays one read.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | An original with 60 suggested fields, each valued, and a draft of 60 other values and 60 layout rows; read level `source` with the seed | 60 entries, each with the draft's value; the read's time is logged |

## 3. Scope

| In | Covered by |
| --- | --- |
| `DraftBoard.NewSource` serves a new Source from a type, a seed Source and a date (D-1, D-2, D-3) | STEP-2, AC-1.1 – AC-1.6 |
| One function lays a draft over a base, for the write, the board read and the copy (D-4) | STEP-1, STEP-4, AC-2.1 |
| `ListDraftWorkspace` returns the `Board`, its `Date` annotation included (D-5) | STEP-1, AC-1.4 |
| An existing Source owner's draft board is served like every other owner (D-6) | STEP-1, T-3 |
| `sourcecopy.CopyInput.MetadataDraft` (D-7) | STEP-4, AC-2.2 – AC-2.4 |
| The seeded board equals the copy's saved board for every seeded type (D-8) | STEP-3, AC-2.1 |
| Wire: four request fields, one response field; the handler maps them (D-9) | STEP-5, STEP-6, AC-1.1 – AC-1.7 |
| A handler test at the map's Scale | STEP-6, AC-3.1 |

| Out | Home |
| --- | --- |
| The Copy sheet hosting the board; `CopySourceRequest` carrying a `MetadataDraft`; `copy_metadata` reserved and `CopyInput.Metadata` deleted | S16-75 |
| Swift reading `date_requirement` (from this read and from `GetSourceWorkspace`, which Swift does not map today) | S15-42 |
| Swift's store method taking the new request fields | S16-75 (its first caller); S15-74 already gave the method its owner and draft |
| Needed-field flags on the Copy board | S15-39 (they reach it through the entries' requirements) |
| A seed for a new Artifact, graph or Citation | not planned: no map row asks for one |
| Validating the sent date on the read (D-3) | not planned: the copy write validates it |
| A `Level == LevelSource` check anywhere (D-1 keys the mode on the level having no level above it) | not planned |
| Rewording earlier plans (S15-74, S15-55) that quote the old proto comment | not planned: plans are history |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Draft board input | `core/database/sourcemetadata/sourcemetadata.go` `DraftBoard` | `Level`, `Parents`, `Owner`, `Draft`; nothing for a type, a seed or a date |
| Draft board read | same file, `ListDraftWorkspace` | Refuses any level with no ups (`!ok \|\| len(st.ups) == 0`), so level `source` is refused in both modes; takes the type and Source from the parents; normalizes `b.Draft` and calls `Overlay` inline; returns `boards[0].Entries`, dropping `Board.Date` |
| Draft write | same file, `apply` | Normalizes the draft (`normalizeDraftTx`), then `Overlay(stored, &normalized)` inline: the same two lines as the read |
| Overlay | same file, `Overlay` | The one pure overlay (S15-74 D-2). Reused as is |
| Board builder | same file, `buildBoards` | Appends every board's `sourceID` to one `sources.GetManyTx` read, then loops `sourceIDs` into `dateOf` keyed by `string(id)`, returning `sources.ErrNotFound` for an id with no Source; a new Source has none |
| Board owner | `core/database/sourcemetadata/annotation.go` `ownerAbove` | `owner`, `typeID`, `sourceID`, `upIDs`, `draft`; no date of its own |
| Owner check | `core/database/sourcemetadata/owner.go` `requireOwner` | `ErrInvalid` for a missing owner row; used by `apply` |
| Source date | `core/database/sources/sources.go` `CitationDate`, `settleDate`, `SetDate` | `CitationDate(s)` wraps an already-settled `s.Date` / `s.DateMark`; its doc says every resolver builds the Source date from it. `settleDate` (reads) and `SetDate` (writes) settle with `valuemark.Settle(mark, date != nil)` |
| Type read | `core/database/sourcetypes/sourcetypes.go` `GetByIDTx` | `sourcetypes.ErrInvalid` for an id that is not 16 bytes, `sql.ErrNoRows` for a type that is not there |
| Copy write | `core/database/sourcecopy/sourcecopy.go` `CopyInput`, `Copy`, `apply` | `Metadata bool` keeps the original's metadata whole or drops it whole; `apply` is pure (no tx) |
| Copy compose | same file, `CreateFromDraft` | `sourcemetadata.CreateAll` writes `d.Metadata` on the new Source, checking and normalizing it |
| Wire | `api/proto/engine.proto` `GetDraftMetadataBoardRequest` (fields 1, 3 – 6; 2 reserved), `GetDraftMetadataBoardResponse` (`entries = 1`) | No type, seed or date; no date requirement |
| Handler | `api/ffi/handlers/metadata.go` `GetDraftMetadataBoard` | Maps parents, owner and draft; returns entries only. Its doc comment ends with the refusal list ("…a level with none above it, or a draft Apply would refuse is sourcemetadata.invalid") |
| Head parsing | `core/valuecodec/valuecodec.go` `OptionalDateFromProto`; `api/ffi/handlers/catalog.go` `optionalID`; `api/ffi/handlers/value_mark.go` `parseValueMark`; `api/ffi/handlers/sources.go` `sourceHeadFromProto` (their use together) | The parsers the handler reuses |
| Swift | `macos/App/Platform/GoStore.swift` `getDraftMetadataBoard` | Sends level, parents, owner, metadata; maps `resp.entries`. Unchanged |
| Tests | `core/database/sourcemetadata/sourcemetadata_test.go` `TestListDraftWorkspaceParents` (rows "AC-3.4 a Source draft with parents" and "…with none"), `TestListDraftWorkspaceDraft` (row "owner at source"), `TestDraftBoardMatchesApply` (its `fullDraft` closure), `TestSourceBoardBuiltins`; helpers `seededWorld`, `newSource`, `testType`, `runFieldCreate`, `runSet`, `runDismissOwner`, `runCreateAll`, `runApplyOwner`, `entryOf`, `boardView`, `seededField`, `sourceOwner` | The two "Source draft" rows stay refusals; "owner at source" becomes served (D-6) |
| Tests | `core/database/sourcecopy/sourcecopy_test.go` `TestCopy`, `seedObituary`, `runCopy`, `workspaceKeys`, `layoutOf` | `seedObituary`'s original holds publication and url, with page dismissed |
| Tests | `api/ffi/handlers/metadata_test.go` `TestGetDraftMetadataBoard` (row "source level"), `TestGetDraftMetadataBoardScale`, `boardEntries`, `metadataByKey`, `metadataByField`; `api/ffi/handlers/harness_test.go` `seededTypeID`, `sourceFixture`; `api/ffi/handlers/sources_test.go` `sourceOwnerProto` | "source level" sends a parent at level `source`, which stays refused |

**Precedent.** S15-74 ([#1031](https://github.com/Jake-Robins-Studios/provenencia/pull/1031)): one new mode in `ListDraftWorkspace`'s validation block, the rest through `buildBoards`, and the every-seeded-type equivalence test (`TestDraftBoardMatchesApply`). The wire pair is `CopySourceRequest`'s `date = 12` / `date_mark = 13`.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | **A new Source is one optional value, `DraftBoard.NewSource`.** It is valid exactly when `Owner` is nil, `Parents` is empty and the level has no level above it (today only `source`); anywhere else it is `ErrInvalid`, and at such a level its absence is `ErrInvalid` too. `SourceTypeID` must be 16 bytes and name a type (`sourcetypes.GetByIDTx`; `sql.ErrNoRows` is `ErrInvalid`). The board has no ancestors and no `sourceID` | One value, so a type without a date or a date without a type cannot be expressed; the level's ups decide the mode | Three loose fields with pairing refusals; a `Level == LevelSource` check |
| D-2 | **The seed is a Source id, `NewSource.SeedSourceID`.** When set, the seed `Owner{Level: b.Level, ID}` must exist (`requireOwner`; an Artifact's id is no Source row, so `ErrInvalid`), and the base the draft lays over is `ReadDraftTx(seed)` in place of nothing | The one caller (S16-75) seeds a Source; no row asks for a seed at another level | A seed at every level — a path with no caller and an untested same-Source edge |
| D-3 | **The date rides `NewSource` as sent and becomes the built-in through `sources.CitationDateOf`.** `NewSource.Date *datevalue.Value` and `DateMark valuemark.Mark`, as `sourcecopy.Draft` holds them. The read does not validate the date: it counts as present when it prints, as a stored date does (AC-1.5) | One function settles and wraps a Source date for every resolver, so the draft board cannot drift from the saved one | `datevalue.Validate` on the read — a half-typed date must not fail the board read; the write refuses it |
| D-4 | **`OverlayTx` is the one "lay a draft over a base".** It is `normalizeDraftTx(over)` then `Overlay(base, &normalized)`; a nil `over` is `base`. `apply`, `ListDraftWorkspace` (every mode) and `sourcecopy.Copy` call it in place of their own two lines | The read, the save and the copy compose alike by construction | Leaving the inline pair in two places and adding a third in `sourcecopy` |
| D-5 | **`ListDraftWorkspace` returns `(Board, error)`.** Its doc says it returns the `Board` because a Source's board carries the date's annotation | `buildBoards` already computes it; the Copy sheet's date field needs it (S15-42) | A second function beside it |
| D-6 | **An existing Source owner is served.** The level-has-no-ups refusal goes; edit mode at level `source` reads the Source's stored type and date, as every other owner does | The generic rule needs no level check | Keeping "owner at source" refused — a branch no rule asks for |
| D-7 | **`sourcecopy.CopyInput` gains `MetadataDraft *sourcemetadata.Draft`.** `apply` refuses a non-nil `MetadataDraft` with `Metadata` false (`sources.ErrInvalid`) and stays pure; then `Copy` sets `d.Metadata, err = sourcemetadata.OverlayTx(tx.Tx, d.Metadata, in.MetadataDraft)` when `Metadata` is true. The handler sends no draft in this PR | The working rule's one overlay, used by the write now so D-8 can pin board = copy; S16-75 deletes the bool with its tick, and keeping it here keeps an unticked copy free of the original's layout rows | Replacing the bool with the pointer now — an unticked copy would carry the original's dismissals, a behaviour change S16-75 owns |
| D-8 | **The seeded board equals the copy's saved board.** Pinned over every seeded type in `sourcemetadata` (it cannot import `sourcecopy`) with the call `Copy` makes, and once in `sourcecopy` through `Copy` itself (T-2, T-5) | The proof S15-74 gave edit mode | — |
| D-9 | **Wire.** `GetDraftMetadataBoardRequest` gains `source_type_id = 7`, `seed_source_id = 8`, `date = 9` (`DateValueInput`), `date_mark = 10` (`ValueMark`); `GetDraftMetadataBoardResponse` gains `date_requirement = 2` (`CitationRequirement`). The handler builds `NewSource` when any of the four is present (`GetSourceTypeId() != "" || GetSeedSourceId() != "" || GetDate() != nil || GetDateMark() != nil`: presence, not content), so the engine refuses a seed or date without a type (D-1). Swift's `GoStore` and `FakeStore` are not changed | The names and types of `CopySourceRequest` and `GetSourceWorkspaceResponse.date_requirement` | Deciding the mode in the handler — domain logic in `api/ffi/handlers` |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `sourcemetadata.NewSource` *(new)*, `DraftBoard.NewSource` *(new)* | type, field | `DraftBoard` (S15-74 named it for this); `sourcecopy.Draft` (`Source.SourceTypeID`, `Date`, `DateMark`) | `sourcemetadata` cannot import `sourcecopy`; the field names follow `sources.CreateInput` |
| `sourcemetadata.OverlayTx` *(new)* | func | the inline normalize-then-`Overlay` pairs in `apply` and `ListDraftWorkspace` | Replaces both |
| `sources.CitationDateOf` *(new)* | func | `sources.CitationDate` | `CitationDate` takes a stored Source; it now calls `CitationDateOf` |
| `ownerAbove.date *citationformat.Value` *(new)* | field | `ownerAbove.draft` (a board's own values held in place of the catalog's) | Extended: the date held in place of the Source row's |
| `sourcecopy.CopyInput.MetadataDraft` *(new)* | field | `sourcecopy.Draft.Metadata` | Extended |
| `GetDraftMetadataBoardRequest` fields 7 – 10, `GetDraftMetadataBoardResponse.date_requirement` *(new)* | proto | `CopySourceRequest.date` / `date_mark`; `GetSourceWorkspaceResponse.date_requirement` | Same types and names |
| `fullDraft` *(moved)* | test helper | the closure in `TestDraftBoardMatchesApply` | Lifted to file level so T-2 shares it |
| `TestListDraftWorkspaceNewSource`, `TestSeededDraftBoardMatchesCreate`, `TestCopyMetadataDraft`, `TestGetDraftMetadataBoardNewSource`, `TestGetDraftMetadataBoardSeedScale` *(new)* | tests | `TestListDraftWorkspaceDraft`, `TestDraftBoardMatchesApply`, `TestCopy`, `TestGetDraftMetadataBoard`, `TestGetDraftMetadataBoardScale` | Their shapes and helpers |

Searched: `rg "Seed|seed" core/database/sourcemetadata core/database/sourcecopy` (no seed concept), `rg "date_requirement|DateRequirement" api` (one, on `GetSourceWorkspaceResponse`), `rg "Overlay\(" core` (`apply` and `ListDraftWorkspace` only), `rg "CitationDate\(" core` (`buildBoards`, `core/database/citationrender/load.go`).

**Builds on.** S15-74's `DraftBoard`, `Overlay` and `TestDraftBoardMatchesApply`; `buildBoards` and `annotate` unchanged in their rules.
**Deletes.** The level-has-no-ups refusal at the top of `ListDraftWorkspace`, and `TestListDraftWorkspaceDraft`'s "owner at source" row (D-6). The inline normalize-then-`Overlay` lines in `apply` and `ListDraftWorkspace` (D-4). The old wording, rewritten to the new: `ListDraftWorkspace`'s refusal paragraph (its opening "A level that has no level above it," becomes "A `NewSource` at a level with a level above it, a missing `NewSource` at one with none, a type or seed that does not exist,"; the rest of the sentence stays); the handler doc's "a level with none above it" in the same way; the proto comment `// "artifact", "graph" or "citation"` on `GetDraftMetadataBoardRequest.level` → `// "source", "artifact", "graph" or "citation"`; § 5.4's ending "for an existing one it reads the owner, whose row names what is above it." and its "by `Overlay` (the one rule `Apply` writes through)" (STEP-8).
**Next adds.** S16-75 sends `source_type_id`, `seed_source_id`, `metadata` and the date on open and on each type change, adds `CopySourceRequest.metadata` mapped to `CopyInput.MetadataDraft`, reserves `copy_metadata`, and deletes `CopyInput.Metadata` with its refusal. S15-42 maps `date_requirement` from this response and from `GetSourceWorkspaceResponse`.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| A draft board at level `source`, new or existing | `ListDraftWorkspace` → `buildBoards` | No session state; a missing type or seed is `ErrInvalid` (AC-1.6); an existing Source's board equals `ListWorkspace` (T-3) |
| `buildBoards` with a board whose `sourceID` is nil | `buildBoards` `sources.GetManyTx`, `dateOf` | A board with `date` set adds no id to the read and takes its own date; `ancestors()` of a Source is none (`OwnersAbove`) |
| `Copy` with a draft | `sourcecopy.Copy` → `OverlayTx` → `CreateFromDraft` → `CreateAll` | A refused draft value is `sourcemetadata.ErrInvalid` naming its field, nothing written (`writes.Run` rolls back) |

### Scale

At the map's Batch 8 Scale (a Source with 60 metadata values and 200 Artifacts): the seeded read is one read transaction, as every draft board is: one type read, one suggestions read, one values read and one layout read of the seed (`ReadDraftTx`), the field rows in one read, and no Source read. The 200 Artifacts are not read. Work is linear in the seed's values plus the draft's. T-7 runs at 60 values and logs the time. The copy write adds no read: `ReadDraft` already reads the original's metadata.

### Edges

- **Assumptions.** `buildBoards` assumes every board has a `sourceID` whose Source exists: a board with `date` set is exempt (T-1 "a blank new Source"). `ancestors()` returns none for level `source`, so `above` is empty and `MetElsewhere` comes only from a chain's later options (AC-1.5). `Overlay` assumes over's layout ids are unique: `OverlayTx` checks `over` first (T-5 "a repeated layout row").
- **Neighbors.** Type = the original's own type → the original's saved board (AC-1.2). No seed and no draft → the type's empty board (T-1 "a blank new Source"). A seed and an empty draft → no values, the seed's layout (T-1 "an empty draft keeps the seed's layout"). A seed value in a field the new type neither suggests nor heads → an extra, valued (T-1 "an extra stays"). A draft layout row dismissing a needed empty field → shown, needed (T-1 "a needed dismissed field shows"). An existing Source owner with a draft → as `Apply` would save it (T-3).
- **Removed inputs.** A seed value the draft leaves out is gone from the board and from the copy: the draft's values are the values (AC-1.3, AC-2.2). A seed layout row the draft leaves out stays, so a dismiss survives (AC-1.3). A seed deleted while the sheet is open makes the next read `ErrInvalid` (AC-1.6) and the copy write `sources.ErrNotFound`, as today. A type deleted meanwhile makes the read `ErrInvalid`.
- **Real data.** T-2 runs every seeded type as the copy's type over one Newspaper item original, both layout flips, as `TestDraftBoardMatchesApply` does.
- **Untrusted size.** The seed is one owner; the draft is bounded by what a sheet sends, as on every draft board today (S15-74). No new dimension.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/database/sources` | `func CitationDateOf(date *datevalue.Value, mark valuemark.Mark) citationformat.Value` *(new)*: `Value{Date: date, Mark: valuemark.Settle(mark, date != nil)}`. `CitationDate(s)` returns `CitationDateOf(s.Date, s.DateMark)`; its doc names both |
| `core/database/sourcemetadata` | `NewSource` and `DraftBoard.NewSource` (sketch below). `func OverlayTx(tx *sql.Tx, base Draft, over *Draft) (Draft, error)` *(new)* (D-4), its doc taking `Overlay`'s "Apply writes through it" sentence. `ListDraftWorkspace(c, b) (Board, error)`: validation per D-1 and D-6 before the transaction; in it, a new Source's board is `ownerAbove{owner: Owner{Level: b.Level}, typeID: SourceTypeID, date: &d}` with `d := sources.CitationDateOf(Date, DateMark)`, its base `ReadDraftTx(seed)` after `requireOwner` when `SeedSourceID` is set, else empty; edit mode's base is `ReadDraftTx(owner)`, add mode's empty; then `laid, err := OverlayTx(tx, base, b.Draft)`. `buildBoards`: append `b.sourceID` to `sourceIDs` only when `b.date == nil`; fill `dateOf` from `srcs` over those ids as today; when building, the built-in is `*b.date` when set, else `dateOf[string(b.sourceID)]` |
| `core/database/sourcemetadata/annotation.go` | `ownerAbove` gains `date *citationformat.Value` ("the Source date when the board's Source has no row yet") |
| `core/database/sourcecopy` | `CopyInput.MetadataDraft` and `Copy` per D-7; the package doc's metadata sentence says the metadata is the original's with the draft laid over it |

```go
// NewSource is a board's Source that has no row yet: Copy Source's sheet.
type NewSource struct {
	SourceTypeID []byte // required; the type must exist
	// SeedSourceID, when set, is the Source whose stored metadata the new one
	// starts from (the original); DraftBoard.Draft is laid over it.
	SeedSourceID []byte
	// Date and DateMark are the date as the sheet holds it (nil: undated),
	// read as sources.CitationDateOf reads them.
	Date     *datevalue.Value
	DateMark valuemark.Mark
}

// DraftBoard (addition)
// NewSource is set exactly when Level has no level above it, with no Parents
// and no Owner.
NewSource *NewSource
```

Errors: `sourcemetadata.invalid` → every D-1 / D-2 refusal; `sources.invalid` → `Copy` with `Metadata` false and a draft.

### FFI

`api/proto/engine.proto`:

```proto
message GetDraftMetadataBoardRequest {
  // fields 1 – 6 as today; level's comment: "source", "artifact", "graph" or "citation"
  // New-Source mode (a level with none above it): the new Source's type, in
  // place of parents. Required there; empty otherwise.
  string source_type_id = 7;
  // New-Source mode: the Source whose metadata the new one starts from (Copy
  // Source's original); metadata is laid over it. Empty: it holds nothing.
  string seed_source_id = 8;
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

Handler `api/ffi/handlers/metadata.go` `GetDraftMetadataBoard`: when any of the four fields is present (D-9), `board.NewSource = &sourcemetadata.NewSource{…}` with the ids from `optionalID` (so an empty type reaches the engine's refusal and a malformed one is `errInvalidID`), the date from `valuecodec.OptionalDateFromProto` and the mark from `parseValueMark`; the reply sets `Entries: metadataEntriesProto(board.Entries), DateRequirement: requirementProto(board.Date)`. Its doc comment gains the new-Source mode. Regenerate with `./scripts/generate-proto.sh`.

### macOS

None — no Swift source changes; `macos/App/Platform/Generated/engine.pb.swift` is regenerated.

### Strings

None — no user-facing copy.

## 7. Steps

**STEP-1 — One overlay function, the Board return, and the Source owner served**
Files: `core/database/sourcemetadata/sourcemetadata.go`, `sourcemetadata_test.go`. Skill: `add-catalog-query`.
Do: D-4, D-5, D-6. Until STEP-2, one refusal stays in the refusal's place: `b.Owner == nil && len(st.ups) == 0` is `ErrInvalid` (STEP-2 replaces it with D-1's `NewSource` rule), so `TestListDraftWorkspaceParents`'s "AC-3.4 a Source draft with none" stays green. Change the ten `ListDraftWorkspace` call sites in `sourcemetadata_test.go` to read `.Entries`. Move "owner at source" out of `TestListDraftWorkspaceDraft`'s refusals. T-3.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/sourcemetadata/` passes; `go build ./...` fails only in `api/ffi/handlers` (fixed in STEP-5).

**STEP-2 — The draft board serves a new Source**
Files: `core/database/sources/sources.go`, `core/database/sourcemetadata/sourcemetadata.go`, `annotation.go`, `sourcemetadata_test.go`. Skill: `add-date-value`.
Do: D-1, D-2, D-3 and §6 Go core for `sources` and `sourcemetadata`. T-1, T-4.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/sources/ ./core/database/sourcemetadata/` passes.

**STEP-3 — The seeded board equals the written one for every seeded type**
Files: `core/database/sourcemetadata/sourcemetadata_test.go`.
Do: lift `fullDraft`; T-2.
Check: `CGO_ENABLED=1 go test -tags fts5 -run 'TestSeededDraftBoardMatchesCreate|TestDraftBoardMatchesApply' ./core/database/sourcemetadata/` passes.

**STEP-4 — Copy lays a draft over the original's metadata**
Files: `core/database/sourcecopy/sourcecopy.go`, `sourcecopy_test.go`.
Do: D-7; T-5.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/database/sourcecopy/` passes.

**STEP-5 — The handler compiles against the new read**
Files: `api/ffi/handlers/metadata.go`.
Do: `GetDraftMetadataBoard` reads `.Entries` from the returned `Board`; nothing else yet.
Check: `CGO_ENABLED=1 go test -tags fts5 -run 'DraftMetadataBoard|MetadataBoard' ./api/ffi/handlers/` passes (T-8).

**STEP-6 — The wire carries the new Source's board**
Files: `api/proto/engine.proto`, `api/proto/engine/engine.pb.go` and `macos/App/Platform/Generated/engine.pb.swift` (via the script), `api/ffi/handlers/metadata.go`, `api/ffi/handlers/metadata_test.go`. Skill: `add-ffi-handler`.
Do: D-9 and §6 FFI; `./scripts/generate-proto.sh`; T-6, T-7.
Check: `CGO_ENABLED=1 go test -tags fts5 ./api/ffi/...` passes; `git diff --stat` lists the two generated files.

**STEP-7 — Version**
Files: `VERSION`, `core/version.go`, `macos/Provenencia.xcodeproj/project.pbxproj` (four `MARKETING_VERSION` lines).
Do: the header's bump.
Check: `rg -n "0\.56\.0" VERSION core/version.go macos/Provenencia.xcodeproj/project.pbxproj` has no hit (or the old version you rebased from).

**STEP-8 — Docs**
Files: `docs/source-layer-data-model.md`; `docs/deployment-plan/spike-16/deployment-plan.md` (map row status); `docs/deployment-plan/spike-16/completed.md` (one paragraph); this plan (Status and a **Landed** note).
Do: § 5.4, the `ListDraftWorkspace` paragraph: "for an existing one it reads the owner, whose row names what is above it." (after the parenthesis on would-be parents, which stays) becomes "for a new Source, against the type the sheet names, starting from the original Source's metadata when one is given, with the date the sheet holds; for an existing owner, Source included, it reads the owner, whose row names what is above it." In the next sentence, "by `Overlay` (the one rule `Apply` writes through)" becomes "by `OverlayTx` (the one rule `Apply`, the draft board and Copy Source lay a draft through)" § 4.2, the bullet "the metadata values and their layout rows, verbatim (order and dismissed suggestions included), whatever type the copy has;" gains ", or, when the copy sends a draft, the original's values and layout with the draft laid over them by `OverlayTx`, the rule the Copy sheet's board reads through". Then the Definition of done.
Check: `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-16/prs/S16-77-draft-board-new-source.md` reports no error; links resolve.

Commits: one per behavior. The subject is one full imperative sentence that says what changed, ending in a period, like the rest of `git log` ("Serve a draft board for a new Source from its type, a seed and a date."). No WIP commits.

## 8. Tests

Dates in Go tests: `y := 1890; &datevalue.Value{Kind: datevalue.KindPoint, StartYear: &y}`; in handler tests `&engine.DateValueInput{Kind: "point", StartYear: proto.Int32(1890)}`.

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/database/sourcemetadata/sourcemetadata_test.go` `TestListDraftWorkspaceNewSource` *(new)* | `seededWorld`; `leaf, err := runFieldCreate(c, "Leaf", metadatafields.DataTypeText, "")` and `parish` the same way ("Parish"); one shared original = `newSource` of seeded `newspaper_item` with `published_in` "Medicine Hat News", `page` "3" and `parish` "St. John" (`runSet`, seeded fields by `seededField`) and `publication_place` dismissed (`runDismissOwner`), set up once before the subtests. Subtests: "a seeded Book" → AC-1.1; "its own type" → `boardView(got.Entries)` and `got.Date` equal `ListWorkspaces` of the original (AC-1.2); "a draft over the seed" → AC-1.3; "a blank new Source" (Book, no seed, no draft) → `boardView` equals that of a new Book Source made with `newSource`; "an empty draft keeps the seed's layout" → no values, `publication_place` absent; "an extra stays" → `parish` is an unsuggested valued entry on the Book board; "a needed dismissed field shows" → Newspaper item, no seed, draft layout {`published_in` dismissed} → `published_in` on the board, needed; "the date" → AC-1.4, and AC-1.5 on `testType(t, c, userID, "Leafed", sourcetypes.Formats{Full: "{meta.leaf|source.date}."})` (no suggested fields; `{meta.leaf}` resolves to `leaf` by key), five rows; "refusals" table → AC-1.6 | AC-1.1 – AC-1.6, D-1 – D-3, D-5 |
| T-2 | Go | same file, `TestSeededDraftBoardMatchesCreate` *(new)* | `seededWorld`; one `newspaper_item` original with `published_in`, `page` and `column` valued and `publication_place` dismissed. For each seeded type, both `fullDraft` flips over that type's no-draft new-Source board: read `ListDraftWorkspace{Level: source, NewSource: {SourceTypeID, SeedSourceID: original, Date: 1890}, Draft: &draft}`; then a `newSource` of that type, its date set to 1890 with `sources.SetDate` inside `writes.RunChanges`, and `runCreateAll(c, userID, newID, laid)` with `laid` from `OverlayTx(tx, ReadDraftTx(tx, original), &draft)` in a read transaction; `boardView(read.Entries)` and `read.Date` equal `ListWorkspaces` of the new Source. A read error and a write error agree | AC-2.1, D-4, D-8 |
| T-3 | Go | same file, `TestDraftBoardMatchesApply` | For every owner, a new assert: `plain` (no draft) equals `ListWorkspace(owner)` by `boardView`. The owner loop gains the Source itself (`sourceOwner(src.ID)`) | D-6, AC-1.7 |
| T-4 | Go | same file, `TestListDraftWorkspaceParents` | Rows "AC-3.4 a Source draft with parents" and "…with none" stay refusals (no `NewSource`) | AC-1.6 |
| T-5 | Go | `core/database/sourcecopy/sourcecopy_test.go` `TestCopyMetadataDraft` *(new)* | `seedObituary`; the copy's type is the original's. Subtests: "a draft over the original" → AC-2.2 (`workspaceKeys`, `layoutOf`); "no draft" and "metadata off" → AC-2.3, as `TestCopy` asserts today; "metadata off with a draft" → `sources.ErrInvalid`, and `SELECT COUNT(*) FROM sources` is still 1 (AC-2.4); "a repeated layout row" → `sourcemetadata.ErrInvalid`, the count still 1; "the board the sheet read" → `ListDraftWorkspace{Level: source, NewSource: {the obituary type, the original, no date}, Draft: {publication "Calgary Herald"}}`, then `runCopy` with a `CopyInput` built in the test (`SourceID` the original, `Source: sources.CreateInput{SourceTypeID: the obituary type, Title: "Copy"}`, `Metadata: true`, the same `MetadataDraft`), then `ListWorkspace` of the copy: the same field ids, values and order | AC-2.2 – AC-2.4, D-7, D-8 |
| T-6 | Go | `api/ffi/handlers/metadata_test.go` `TestGetDraftMetadataBoardNewSource` *(new)* | `sourceFixture`; a `newspaper_item` Source (`seededSourceOfType(t, dir, userID, "newspaper_item")`); field ids from `boardEntries(t, dir, sourceOwnerProto(id))` with `metadataByKey(…, "published_in").GetField().GetId()`; `published_in` set by `SetMetadata`, `publication_place` dismissed by `DismissMetadataSuggestion`. Request `{Level: "source", SourceTypeId: seededTypeID(…, "book"), SeedSourceId: id}` → `published_in` valued, the Book's other suggestions empty, no `publication_place` entry; with the newspaper type → `date_requirement` needed; refusals: no type with a seed (`sourcemetadata.invalid`), a malformed type id (`errInvalidID`), `Level: "artifact"` with a parent and a type (`sourcemetadata.invalid`) | AC-1.1, AC-1.4, AC-1.6, D-9 |
| T-7 | Go | same file, `TestGetDraftMetadataBoardSeedScale` *(new)* | As `TestGetDraftMetadataBoardScale` with `n = 60`: a researcher type suggesting 60 fields (`researcherSource`), the original valued on each; request level `source`, that type (its id from `GetSourceWorkspace(…).GetSource().GetSourceTypeId()`, as `TestMetadataBoardAncestors` reads it), the seed, a draft of 60 "typed" values and 60 layout rows → 60 entries, each "typed"; logs the time | AC-3.1 |
| T-8 | Go | `TestGetDraftMetadataBoard` | Unchanged and green: the Artifact, graph and Citation boards read as before | AC-1.7 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `TestDraftBoardScenarios`, `TestListDraftWorkspaceParents`, `TestListDraftWorkspaceDraft`, `TestApply`, `TestCopy`, `TestGetDraftMetadataBoard`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left — none (no copy)
- [ ] Sweep: rg -n 'level that has no level above it|for an existing one it reads the owner|the one rule `Apply` writes through' core api docs/*.md finds nothing; by name: GetDraftMetadataBoard's doc comment in api/ffi/handlers/metadata.go no longer lists "a level with none above it" as a refusal, and GetDraftMetadataBoardRequest.level's comment in api/proto/engine.proto names "source"; scripts/check-guidance-names.py passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated — none
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New — no UI
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together)
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated (if gated) — not gated
- [ ] Domain doc updated: docs/source-layer-data-model.md § 4.2 and § 5.4 (STEP-8)
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

None in the app: no view reads the new board until S16-75. The reviewer runs `CGO_ENABLED=1 go test -tags fts5 -run 'NewSource|SeededDraftBoard|CopyMetadataDraft|SeedScale' -v ./core/database/sourcemetadata/ ./core/database/sourcecopy/ ./api/ffi/handlers/` and reads T-7's logged time, then opens an existing Source's Artifact sheet in the app and sees its board as before.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| `buildBoards` reads a nil `sourceID` and returns `sources.ErrNotFound` | A board with `date` set adds no id (§6 Go core); T-1 "a blank new Source" |
| T-2 finds a seeded type whose seeded board and written board differ | A real divergence between the read and `CreateAll`: stop and report the type and the first differing entry |
| The `.Entries` change hides a caller outside the test file | `go build ./...` after STEP-1 names every caller |
| A different `protoc` version regenerates more than these messages | Stop condition below |

**Stop and report if:**

- `ListDraftWorkspace`, `apply`, `Overlay`, `buildBoards`, `sources.CitationDate` or `sourcecopy.Copy` no longer has the shape §4 gives.
- T-2 or T-5 "the board the sheet read" fails for a reason other than a bug in this PR's code.
- AC-1.5's last row does not hold (a point with no year answers the chain).
- Serving an existing Source owner (D-6) breaks a test outside `sourcemetadata_test.go`.
- `./scripts/generate-proto.sh` changes more than the `GetDraftMetadataBoard` messages.
- A Swift file other than `engine.pb.swift` needs a change to build.

## 12. Open questions

None.

## 13. PR

**Title:** S16-77 — A draft board for a new Source
**Body:** objective in one sentence; what shipped against US-1 to US-3; AC evidence (test names); deviations from the plan; T-7's logged time; `Plan: docs/deployment-plan/spike-16/prs/S16-77-draft-board-new-source.md`.
