# S20-36 — A value's slots are declared once

**Status:** Landed in #1325 (2026-12-17)
**Landed:** 2026-12-17. Differences from the plan:
- D-9's reason was wrong: `conclusionValueProto` tests `Depiction` first. No app-written value reaches it with a `Depiction` on a non-depiction Property (`attachValues` skips depiction Properties), so no page changes; a crafted cache row could show an empty likeness, with no crash.
- A record's full slots, depiction included, decode in one method, `graphcache.EvidenceObservation.Slots`, used by `listedFromStored` and the record reader (`outcome`) in `conclusiondetails`; `valueOf` takes decoded slots.
- `valuecodec.cloneID` was dropped: ids copy with `append([]byte(nil), b...)` and the marshaled date and name bytes are assigned as they are.
- `graphfill.records` heap: 21.97 MB at 4,096 held of 10,000 graphs (`BenchmarkGraphRecords`, 2026-12-17), against 22.0 MB before; under the 24 MB stop. `catalog-caches.md` row updated.
**Spike / slice:** Spike 20 · Slice 16 — A value's slots are declared once
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: engine-only, every page shows the same values)
**Board:** —
**Depends on:** —
**Blocks:** —
**Branch:** `s20-36-value-slots-declared-once`
**Version bump:** patch — a behavior-preserving rework of shipped engine code, as S20-13 took ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-date-value`](../../../../.agents/skills/add-date-value/SKILL.md), [`add-name-value`](../../../../.agents/skills/add-name-value/SKILL.md), [`add-depiction-value`](../../../../.agents/skills/add-depiction-value/SKILL.md) (where a value of each kind is threaded; none lists the readers this PR changes, so none is edited)
**Rules that bind:** `.cursor/rules/go-tests.mdc`
**Context:** working rules "(Batch 16) A value's rich slots are one type in each of their two forms", "(Batch 16) A guard test covers every value type", "(Batch 16) No behaviour changes" ([map](../deployment-plan.md#batch-16--a-values-slots-are-declared-once)); the map's [S20-36 scope entry](../deployment-plan.md#s20-36--a-values-slots-are-declared-once); [`conclusion-layer-data-model.md` §2.7](../../../conclusion-layer-data-model.md#27-the-auto-reconciler-cache); [`catalog-caches.md`](../../../catalog-caches.md) (`graphfill.records` row)
**Planned:** 2026-12-16 against `main` @ `5f5e797`
**Review:** [`S20-36-value-slots-declared-once.review.md`](S20-36-value-slots-declared-once.review.md) — Fits / Ready with changes, 2 rounds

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

A value's term, entity, date, name and image slots are hand-listed in five engine structs and decoded slot by slot in three places. This PR declares them once in each of their two forms, beside `propertymeta.Scalar`: a stored form (ids and encoded bytes, as the graph cache holds them) and a decoded form (`*datevalue.Value`, `*namevalue.Value`, `*depictionvalue.Value`). One encode and one decode in `core/valuecodec` move between them. A guard test walks every value type through every reader.

**Why now.** S14-36 did this for the text, integer and boolean halves (`propertymeta.Scalar`); the rest was left in the graph-cache follow-ups idea, pulled into Batch 16 on 2026-12-16.

**What stays.** What is stored, read, compared and shown. No schema, proto, FFI or Swift change.

## 2. User stories

**US-1.** As a contributor, when I add a slot or a value type, the compiler and one test show me every place that must carry it, so that no reader drops it silently.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | A field is added to `propertymeta.StoredSlots` and `StoredSlots.Equal` does not compare it | T-1 fails naming the field |
| AC-1.2 | A field is added to `StoredSlots` or `Slots` and `valuecodec.EncodeSlots` or `DecodeSlots` does not carry it | T-2 fails naming the field |
| AC-1.3 | A value type is added to `propertymeta.Types` with no case in the guard, or no answer in `propertymeta.Carries` | T-3 fails: `value type "x" has no case`; `TestCarries` fails for it |
| AC-1.4 | `graphcache.StoredValues` stops scanning `value_image_file_id` (a reader drops a slot) | T-3 fails for `depiction` at the node reader |

**US-2.** As a researcher, every page shows the values it showed before.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | The Go suites, verify mode included, run on the branch | They pass; no test's expected value changes except where §8 names it |
| AC-2.2 | A Person with a name, a birth date, a sex, an age and a likeness; an Event; a Place | Each page reads as on `main` (§10) |

## 3. Scope

| In | Covered by |
| --- | --- |
| `propertymeta.StoredSlots` and `propertymeta.Slots` *(new)*, `StoredSlots.Equal` and `propertymeta.Carries` *(new)*; `autoreconcile.Carries` reads it | STEP-1, STEP-3, AC-1.1, AC-1.3 |
| `valuecodec.EncodeSlots` and `valuecodec.DecodeSlots` *(new)* | STEP-2, AC-1.2 |
| `autoreconcile.Value` and `conclusiondetails.Value` embed `Slots` | STEP-3, STEP-5, AC-2.1 |
| `graphcache` `Value`, `TruthRow` and `EvidenceObservation` embed `StoredSlots`; their fillers (`core/database/graphcache/load.go` `StoredValues`, `core/database/graphfill/load.go` `loadGraphObservations`, `core/database/autoreconciler/truth.go` `truthRow`) fill it | STEP-4, AC-2.1 |
| `evidencelayer.Decode` and `conclusiondetails` `valueOf` decode through `DecodeSlots`; `graphfill` `listedFromStored` takes its date and name from it | STEP-4, STEP-5 |
| Guard test over `propertymeta.ValueTypes()` | STEP-6, AC-1.3, AC-1.4 |
| `conclusion-layer-data-model.md` §2.7: where a value's slots are declared | STEP-7 |

| Out | Home |
| --- | --- |
| A new value type | not planned |
| The FFI handlers' and the proto's value messages (`conclusionValueProto`, `engine.ConclusionValue`) | not planned: they map the decoded form and stay as they are |
| `observationrow.Row`, `observations.Input` and `observations.Listed` slot fields (`ValueDateID` and the other row ids, and Listed's `Date`, `Name`, `Depiction`) | not planned: a third form, row ids and joined rows, that the Batch 16 rule does not cover |
| `valuecompare.Value` (`Entity`, `Date`, `Name`, `Depiction`) | not planned: the comparison input, which also carries `Within` and the term key |
| The one-slot decoders in `grapheventtitles`, `conclusionsummaries` (`events.go`, `compose.go`) and `core/database/searchindex/handles.go` | not planned: each decodes the one slot of one Property it reads |
| A scan helper for the value table's slot columns | not planned (D-6) |
| `autoreconciler.load`'s candidate build (`autoreconcile.Value{TermID: …, Depiction: depictionvalues.FromJoin(…)}`, then `Date` and `Name` from the id lookups) | not planned: it builds the decoded form from row ids and joined rows, not from the stored form; its literal keeps compiling through promoted fields and is left as it is |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Scalar precedent | `core/propertymeta/scalar.go` `Scalar`; `core/database/scalarcols` `Columns.Scalar` | The pattern to copy; untouched |
| Node value | `core/database/graphcache/graph.go` `Value` | Hand-lists `TermID`, `EntityID`, `Date`, `Name`, `ImageFileID` beside `TermKey` |
| Truth row | `core/database/graphcache/verify.go` `TruthRow`, `SameDisplay` (five `bytes.Equal`), `rowOf` (copies five fields) | Same hand list |
| Evidence record | `core/database/graphcache/evidence_graph.go` `EvidenceObservation` | Hand-lists `TermID`, `Date`, `Name` and `DepictionImageFileID` among row ids |
| Node filler | `core/database/graphcache/load.go` `StoredValues` | Scans into locals and copies each slot into `Value` |
| Record filler | `core/database/graphfill/load.go` `loadGraphObservations` | Scans `&o.TermID`; sets `o.DepictionImageFileID` from `depictionvalues.FromJoin`; marshals looked-up dates and names into `o.Date`, `o.Name` |
| Record list | `core/database/graphfill/listed.go` `listedFromStored` | Unmarshals `o.Date`, `o.Name` itself; reads `o.DepictionImageFileID` |
| Truth filler | `core/database/autoreconciler/truth.go` `truthRow` | Marshals date and name, copies term, entity and image slot by slot |
| Row writer | `core/database/autoreconciler/autoreconciler.go` `insertRow` | Reads `row.TermID` … `row.ImageFileID`; unchanged by promotion |
| Decoded value | `core/autoreconcile/autoreconcile.go` `Value`, `Carries` | `Value` hand-lists `TermID`, `EntityID`, `Date`, `Name`, `Depiction` beside `TermKey`, `Neutral`, `SubjectID`, `Within`; `Carries` is the one switch saying which field each value type sets (subject: `SubjectID`) |
| Candidate builder | `core/database/autoreconciler/autoreconciler.go` `load` | Builds each candidate's decoded form from row ids and joins, slot by slot; keeps compiling through promoted fields and stays (Out) |
| Shared decode | `core/database/evidencelayer/values.go` `Decode(scalar, termID, date, name, image, terms)` | Per-slot decode; drops the entity slot. Callers: `layerValues` (same file), `core/database/promotealign/profiles.go` `reconciled` |
| Details value | `core/database/conclusiondetails/conclusiondetails.go` `Value`, `valueOf`, `attachValues`, `(*recordReader).outcome` | `Value` hand-lists `TermID`, `Date`, `Name`; `valueOf` is a second per-slot decode that also sets `Date.ID`, `Name.ID` from row ids |
| Wire mapping | `api/ffi/handlers/conclusion_detail.go` `conclusionValueProto` | Switches on `Name`, `Date`, term, integer, boolean, text; reads no entity or depiction. Unchanged |
| Tests | `core/database/autoreconciler/autoreconciler_test.go` (`fixture`, `TestDepictionsReconcileByImage`, `TestReconciledBoolean`, `TestRebuildEqualsUpkeep_*`), `core/database/graphcache` verify tests, `core/database/conclusiondetails/conclusiondetails_test.go`, `api/ffi/handlers/conclusion_detail_test.go`, `core/autoreconcile/*_test.go` | Cover the readers; `TestModuleFor` (`core/autoreconcile/modules_test.go`) is the closest walk over `ValueTypes()` |

**Precedent.** `9a2f45fa9` (S14-36, #733) carried text, integer and boolean as one `propertymeta.Scalar` embedded in every value struct, with `scalarcols` for the scan. Copy its shape: a type in `propertymeta`, embedded by field name, callers reading promoted fields. Go 1.27 (`go.mod`) accepts promoted fields in composite literals, as S20-13's Landed note records, so a literal such as `autoreconcile.Value{Date: &d}` compiles unchanged after the embed: rewrite no literal that still compiles.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | Both types live in `core/propertymeta` (`slots.go` *(new)*), beside `Scalar` and not containing it; each struct embeds `Scalar` and the slot type side by side | Working rule (Batch 16) "beside `propertymeta.Scalar`", kept by the user (2026-12-16); every existing `Scalar:` literal keeps compiling | A new package — five fields do not earn one; `valuecodec` — `autoreconcile` would import the proto package |
| D-2 | The encode and decode are `valuecodec.EncodeSlots` and `valuecodec.DecodeSlots` | `valuecodec` already owns the date and name bytes (`MarshalDate`, `UnmarshalName`) | In `evidencelayer` — `conclusiondetails` would import it for a codec that is not evidence-specific |
| D-3 | Both functions copy each id with `append([]byte(nil), b...)` (empty reads as nil); empty date or name bytes decode to a nil pointer; a depiction decodes to `&depictionvalue.Value{ImageFileID: …}` only, and encodes from `Depiction.ImageFileID` | What `evidencelayer.Decode` and `truthRow` do today; `SameDisplay` already treats nil and empty alike | — |
| D-4 | Fields one reader carries stay on it: `graphcache.Value.TermKey`; `autoreconcile.Value` `TermKey`, `Neutral`, `SubjectID`, `Within`; `conclusiondetails.Value` `TermKey`, `TermLabel`, `TermOrigin`; `EvidenceObservation` `DateID`, `NameID`, `ValueSubjectID`, `DepictionID`, `DepictionRegion`. `valueOf` sets `Date.ID` and `Name.ID` after the decode | Working rule (Batch 16) | — |
| D-5 | `EvidenceObservation` embeds `StoredSlots`: its `DepictionImageFileID` becomes the embedded `ImageFileID`, and its `EntityID` is always nil (an Observation's subject value is `ValueSubjectID`), said in the struct's comment | Working rule (Batch 16) names it; one stored form for every reader | Leaving `EvidenceObservation` out — the record side would keep its own list |
| D-6 | No column helper joins `scalarcols` | The value table's slot columns are read in one place (`StoredValues`) and written in one (`insertRow` and `sqlInsert`), in different shapes (scan targets, NULL-for-empty args); T-3's node step catches either dropping a slot. The Observation side's columns are row ids (`observationrow`) | `slotcols` — a helper whose read and write halves share only the column names |
| D-7 | `loadGraphObservations` keeps `valuecodec.MarshalDate` and `MarshalName` for the dates and names it looks up by id, assigning `out[i].Date` and `out[i].Name` | It builds the stored form from three reads (scan, lookups, `FromJoin`); those two are the codec's own per-slot functions | Building a `Slots` per row to call `EncodeSlots` — an allocation per Observation for the same bytes |
| D-8 | `StoredSlots.Equal` compares every field with `bytes.Equal`; `SameDisplay` uses it in place of its five comparisons | One home for "same stored value" | `reflect.DeepEqual` — distinguishes nil from empty |
| D-9 | Every decoded carrier holds every slot `DecodeSlots` yields: promotealign's canon profiles gain `EntityID` on subject values, `conclusiondetails` values gain `EntityID` and `Depiction` | No reader reads them: `subjectprofile.Value` copies no entity, `conclusionValueProto` checks neither; so no page changes | Clearing them per reader — a per-reader exception the rule exists to end |
| D-10 | `evidencelayer.Decode` becomes `Decode(scalar propertymeta.Scalar, stored propertymeta.StoredSlots, terms map[string]graphcache.VocabTerm) (autoreconcile.Value, error)`: `DecodeSlots`, then the term's key and neutral flag from `terms` | Keeps its two callers and its name | — |
| D-11 | Which slot a value type sets is answered by `propertymeta.Carries(valueType string, s Scalar, slots Slots) bool` *(new)* (subject: `EntityID`; an unknown type: false). `autoreconcile.Carries` keeps its subject case (`SubjectID`, the cited Subject, not a slot) and returns `propertymeta.Carries` for every other type. The guard (T-3) lives in `core/database/autoreconciler` (`value_slots_test.go` *(new)*, package `autoreconciler_test`) on the existing `fixture` and reads a stored value through `DecodeSlots` and `propertymeta.Carries` | One type-to-slot list for the reconciler and the guard; the fixture already records every value type and imports `conclusiondetails` | Test-local switches — a second and third copy of `autoreconcile.Carries` |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `propertymeta.StoredSlots` *(new)* | type | `graphcache.Value`'s hand-listed fields | They are the copies this replaces |
| `propertymeta.Slots` *(new)* | type | `autoreconcile.Value`'s fields | `autoreconcile.Value` carries matching-only fields (`Neutral`, `Within`, `SubjectID`) the details read must not grow |
| `StoredSlots.Equal` *(new)* | method | `graphcache.SameDisplay`'s five `bytes.Equal` | Moves there; `SameDisplay` calls it |
| `propertymeta.Carries` *(new)* | func | `autoreconcile.Carries` | Its slot cases move here; it keeps the subject case, which reads no slot |
| `valuecodec.EncodeSlots` *(new)* | func | `autoreconciler.truthRow` | Its slot code moves here |
| `valuecodec.DecodeSlots` *(new)* | func | `evidencelayer.Decode`, `conclusiondetails.valueOf` | Their slot code moves here |
| `core/database/autoreconciler/value_slots_test.go` *(new)* | test file | `core/autoreconcile/modules_test.go` `TestModuleFor` | That walks types through one module, not through stored rows and readers |

```go
// core/propertymeta/slots.go (new)
// StoredSlots is the term, entity, date, name and image slots of one value as
// the graph cache holds them: ids, and the date and name as valuecodec bytes.
type StoredSlots struct {
	TermID      []byte
	EntityID    []byte
	Date        []byte // valuecodec.MarshalDate
	Name        []byte // valuecodec.MarshalName
	ImageFileID []byte
}
func (s StoredSlots) Equal(o StoredSlots) bool

// Carries reports whether a value of valueType sets the field that type
// needs in the slot forms, where a subject is its resolved handle
// (EntityID); false for an unknown type. A reconciler candidate goes
// through autoreconcile.Carries, which reads the cited Subject.
func Carries(valueType string, s Scalar, slots Slots) bool

// Slots is the same slots decoded (valuecodec.DecodeSlots).
type Slots struct {
	TermID    []byte
	EntityID  []byte
	Date      *datevalue.Value
	Name      *namevalue.Value
	Depiction *depictionvalue.Value
}

// core/valuecodec/valuecodec.go
func EncodeSlots(s propertymeta.Slots) (propertymeta.StoredSlots, error)
func DecodeSlots(s propertymeta.StoredSlots) (propertymeta.Slots, error)
```

The package comment of `propertymeta` says it also holds a value's slots. `propertymeta` gains imports of `core/datevalue`, `core/namevalue` and `core/depictionvalue`, which import only `core/apperr` and `core/locator`: no cycle.

**Builds on.** `propertymeta.Scalar` and S14-36's embed; `valuecodec`'s date and name codec.
**Deletes.** The hand-listed slot fields of `graphcache.Value`, `TruthRow`, `EvidenceObservation` (with `DepictionImageFileID`), `autoreconcile.Value` and `conclusiondetails.Value`; the per-slot decode in `evidencelayer.Decode`, `conclusiondetails.valueOf` and `listedFromStored`; the per-slot marshal in `truthRow`; `SameDisplay`'s five comparisons; `rowOf`'s five field copies. `UnmarshalDate`, `UnmarshalName`, `MarshalDate` and `MarshalName` keep callers and stay.
**Next adds.** A new value type adds its slot to `StoredSlots` and `Slots`, its line to each codec function and to `propertymeta.Carries`, its columns to `StoredValues` and `insertRow`, its fill to `autoreconciler.load`, and a case to T-3; T-1 and T-2 fail until `Equal`, `Carries` and the codec carry it. `add-match-rule` step 3 says so (STEP-7).

### Reach

None — no new path into existing code; the decoded carriers gain slots no reader reads (D-9).

### Scale

At the map's Scale: no new read, query or loop. `graphcache.Value` and `TruthRow` hold the same fields. `EvidenceObservation` gains one nil slice header (24 bytes) per Observation for `EntityID`: about 0.5 MB on `BenchmarkGraphRecords`' 4,096 held graphs (22.0 MB in [`catalog-caches.md`](../../../catalog-caches.md), budget `maxRecordsHeapMB` 35). The full gate's `go-perf` step measures it; the PR body gives the figure and the `graphfill.records` row takes it.

### Edges

- **Assumptions.** `SameDisplay` and `Verify` treat a nil and an empty id as equal; `Equal` keeps `bytes.Equal` and the codec yields nil for empty (D-3). T-1 holds it; `scripts/test.sh go --verify` holds Verify.
- **Neighbors.** A recorded date or name on the details page keeps its row id (`Date.ID`, `Name.ID`, D-4); a node value has none, as today. `conclusiondetails_test.go` holds both.
- **Removed inputs.** None — no input is added or excluded.
- **Real data.** None — no table- or seed-driven rule.
- **Untrusted size.** None — no new list or loop over stored data.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/propertymeta` | `StoredSlots`, `Slots`, `Equal`, `Carries` *(new)*, as sketched |
| `core/valuecodec` | `EncodeSlots`, `DecodeSlots` *(new)*; a malformed date or name returns the `Unmarshal*` error; the package comment says it is also the codec between a value's stored and decoded slots |
| `core/autoreconcile` | `Value` embeds `propertymeta.Slots` in place of its five fields; `Carries` per D-11 |
| `core/database/graphcache` | `Value`, `TruthRow`, `EvidenceObservation` embed `propertymeta.StoredSlots`; `StoredValues` fills `StoredSlots` in one literal (ids through `cloneID`, date and name copied as today, the image through `depictionvalue.ReadableImage` as today); `SameDisplay` uses `Equal`; `rowOf` copies `StoredSlots` |
| `core/database/graphfill` | `loadGraphObservations` sets `o.ImageFileID`; `listedFromStored` takes `Date` and `Name` from `DecodeSlots(o.StoredSlots)` (setting `ValueNameForm` from the name as today) and builds `Depiction` from `o.DepictionID`, `o.DepictionRegion`, `o.ImageFileID` |
| `core/database/autoreconciler` | `truthRow` fills `StoredSlots` from `EncodeSlots(v.Slots)` |
| `core/database/evidencelayer` | `Decode` per D-10; `layerValues` passes `o.Scalar, o.StoredSlots` |
| `core/database/promotealign` | `reconciled` passes `row.Scalar, row.StoredSlots` |
| `core/database/conclusiondetails` | `Value` embeds `propertymeta.Slots` in place of `TermID`, `Date`, `Name`; `valueOf(s propertymeta.Scalar, stored propertymeta.StoredSlots, dateID, nameID []byte, terms …)` calls `DecodeSlots`, then sets the ids and the term fields; `attachValues` passes `rank.StoredSlots, nil, nil`, `outcome` passes `obs.StoredSlots, obs.DateID, obs.NameID` |

### FFI

None — the handlers read promoted fields; `api/ffi/handlers/conclusion_detail_test.go` literals keep compiling.

### macOS

None — no Swift change.

### Strings

None — no copy.

## 7. Steps

**STEP-1 — The two slot types**
Files: `core/propertymeta/slots.go` *(new)*, `core/propertymeta/propertymeta.go` (package comment), `core/propertymeta/propertymeta_test.go`.
Do: add the types, `Equal` and `Carries` as sketched; add T-1.
Check: `scripts/test.sh go ./core/propertymeta` passes.

**STEP-2 — The codec**
Files: `core/valuecodec/valuecodec.go`, `core/valuecodec/valuecodec_test.go`. Skill: `add-date-value`, `add-name-value`, `add-depiction-value`.
Do: add `EncodeSlots` and `DecodeSlots` per D-3; extend the package comment; add T-2.
Check: `scripts/test.sh go ./core/valuecodec` passes.

**STEP-3 — The decoded form embedded in the reconciler's value**
Files: `core/autoreconcile/autoreconcile.go`.
Do: replace `Value`'s `TermID`, `EntityID`, `Date`, `Name`, `Depiction` with an embedded `propertymeta.Slots`; keep each field's comment on the `Slots` field it moved to; `Carries` per D-11.
Check: `go build -tags fts5 ./... && go vet -tags fts5 ./core/... ./api/...` pass (the tag `scripts/lib/checks.sh` `go_tags` sets); `scripts/test.sh go ./core/autoreconcile ./core/subjectprofile ./core/database/conclusionsummaries` pass.

**STEP-4 — The stored form in the graph cache, and one decode for the Evidence side and Promote**
Files: `core/database/graphcache/graph.go`, `verify.go`, `evidence_graph.go`, `load.go`; `core/database/graphfill/load.go`, `listed.go`; `core/database/autoreconciler/truth.go`; `core/database/evidencelayer/values.go`; `core/database/promotealign/profiles.go`. Skill: `add-depiction-value` (the image stays behind `ReadableImage` and `FromJoin`).
Do: per Go core rows for these packages and D-5, D-7, D-8, D-10.
Do it in this order: (a) the three graphcache types, `SameDisplay`, `rowOf` and `StoredValues`; (b) `loadGraphObservations`, `listedFromStored` and `truthRow`; (c) `Decode` and its two callers together. After (a) build `./core/database/graphcache` only; after (b) and (c), the whole module. Keep no compatibility field to get an earlier green build.
Check: `scripts/test.sh go --verify ./core/database/graphcache ./core/database/graphfill ./core/database/autoreconciler ./core/database/evidencelayer ./core/database/promotealign` pass; `rg -n "DepictionImageFileID" core api` prints nothing.

**STEP-5 — The details read decodes through the codec**
Files: `core/database/conclusiondetails/conclusiondetails.go`.
Do: per the `conclusiondetails` Go core row and D-4, D-9.
Check: `scripts/test.sh go ./core/database/conclusiondetails ./api/ffi/handlers` pass.

**STEP-6 — The guard**
Files: `core/database/autoreconciler/value_slots_test.go` *(new)*.
Do: write T-3 per §8 and D-11.
Check: `scripts/test.sh go --verify ./core/database/autoreconciler -run TestEveryValueTypeReachesEveryReader` passes; then, as a throwaway not committed, delete the `value_image_file_id` slot from `StoredValues`' literal and see T-3 fail for `depiction` (AC-1.4), and restore it.

**STEP-7 — Docs**
Files: `docs/conclusion-layer-data-model.md` §2.7, `.agents/skills/add-match-rule/SKILL.md` ("Add a comparer" step 3), `docs/catalog-caches.md` (`graphfill.records` heap figure, after the gate's `go-perf` run), `docs/deployment-plan/spike-20/completed.md`, `docs/deployment-plan/spike-20/deployment-plan.md` (map row), this plan (status, Landed note).
Do: §2.7 gains one sentence after the `value_boolean` sentence: "A value's term, entity, date, name and image slots are declared once in each form, `propertymeta.StoredSlots` as the cache stores them and `propertymeta.Slots` decoded, beside `propertymeta.Scalar`, and `valuecodec.EncodeSlots` and `DecodeSlots` move between them." `add-match-rule` step 3 gains: "A type with a term, entity, date, name or image slot, or a new kind of slot, adds it to `propertymeta.StoredSlots` and `Slots`, to `valuecodec.EncodeSlots` and `DecodeSlots`, to `propertymeta.Carries`, and a case to `TestEveryValueTypeReachesEveryReader`, which fails until it does." The rest per the Definition of done.
Check: `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-20/prs/S20-36-value-slots-declared-once.md` reports no errors (it checks the plan's links); `scripts/lint.sh` passes.

Commits: one per behavior. The subject is one full imperative sentence ending in a period, like "Declare a value's term, entity, date, name and image slots once in each form." No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/propertymeta/propertymeta_test.go` `TestStoredSlotsEqual` *(new)* | For each field of `StoredSlots` (found by `reflect`), a copy of a zero value with only that field set to `{1}` → `Equal` false; zero against zero, and a field nil against `[]byte{}` → true. `TestCarries` *(new)*: for every `ValueTypes()` entry, a zero `Scalar` and `Slots` → false, and a `Scalar` and `Slots` with every field set → true (an unanswered type fails) | AC-1.1, AC-1.3, D-8, D-11 |
| T-2 | Go | `core/valuecodec/valuecodec_test.go` `TestSlotsRoundTrip` *(new)* | Table: each slot alone (term id and entity id 16 bytes each; date `datevalue.Value{Kind: "point", StartYear: 1885, StartMonth: 5}` with the ints as pointers; name `namevalue.Value{Form: "James Robins", Parts: [{Value: "James", Type: "given"}, {Value: "Robins", Type: "surname"}]}`; a depiction with a 16-byte image id) and all five together → `EncodeSlots`, then `DecodeSlots`, then `EncodeSlots` again gives the same `StoredSlots` (`Equal`); the all-five case leaves no `StoredSlots` field empty and no `Slots` field nil (checked by `reflect` over each struct's fields); zero `Slots` → zero `StoredSlots` with every field nil; a `Depiction` with an `ID` and a `RegionJSON` → stored `ImageFileID` only; `Date: []byte{0xff}` → `DecodeSlots` error. A zero `datevalue.Value` encodes to empty bytes and decodes to nil, so no case uses one | AC-1.2, D-3 |
| T-3 | Go | `core/database/autoreconciler/value_slots_test.go` `TestEveryValueTypeReachesEveryReader` *(new)* | Below | AC-1.3, AC-1.4, D-9, D-11 |
| T-4 | Go | the existing suites, `scripts/test.sh go --verify ./` | Unchanged expectations, but for D-9's added slots → pass | AC-2.1 |

**T-3.** A map from value type to a case; first, its sorted keys equal sorted `propertymeta.ValueTypes()`, else `t.Fatalf("value type %q has no case", vt)` for each missing one. Each case runs on its own `newFixture(t)`, records on `f.Source`'s sole graph (`graphID := evidencegraphstest.SoleGraph(t, f.C, f.Source.ID).ID`), and returns the record's Observation id (`f.cite(…)[0].ID` or `f.citeOn(…)[0].ID`; for `subject`, found below), the handle and the Property id (`f.props[key].ID`, or `f.Prop("person").ID`):

| Type | Records | Handle |
| --- | --- | --- |
| `text` | a place, `toponym` "York" (`textIn`) | the promoted place |
| `integer` | a person, `age` 42 (`intIn`) | the promoted person |
| `boolean` | a person, a user boolean Property "literate" bound as `TestReconciledBoolean` does, true (`boolIn`) | the promoted person |
| `date` | an event, `event_type` birth and `date` 1885 (`f.cite(termIn(…), dateIn(e, f.props["date"], 1885, nil, nil))`, as `promotedBirth` does); the record is `f.cite(…)[1].ID`, Property `date` | the promoted event |
| `name` | a person, `name` "given=James\|surname=Robins" (`nameIn`) | the promoted person |
| `term` | a person, `sex_at_birth` female (`termIn`) | the promoted person |
| `subject` | `jamesAndBirth()`; the record is the one Observation in `graphfill.EvidenceGraph(…).Observations` whose `PropertyID` is `f.Prop("person").ID` and whose `ValueSubjectID` is `james.ID` | `associationOf(f, "participation")`, Property `f.Prop("person")` |
| `depiction` | a person, a likeness on `f.photo(f.Source)` (`citeOn`, `likenessIn`) | the promoted person |

"Carries" below is `propertymeta.Carries(vt, scalar, slots)`; a stored value carries when `DecodeSlots` of it does. Each case asserts, naming the type and the reader on failure:

1. Node: `f.C.Graph().Node(handle)`, `Values[property]` has a rank-1 row that carries, read both through `DecodeSlots` and through `evidencelayer.Decode(row.Scalar, row.StoredSlots, terms)` (`terms` from `f.C.Graph().Vocabulary()` then `TermsByID()`) (its `Scalar` and `Slots`).
2. Truth: `f.C.Graph().Verify()` is nil. A slot `truthRow` or `EncodeSlots` drops is also absent from the stored row `insertRow` writes from it, so check 1 fails for it.
3. Record: in `graphfill.EvidenceGraph(f.C.Graph(), graphID)` (`graphID` from `evidencegraphstest.SoleGraph`), the case's Observation: for `subject`, `ValueSubjectID` is set and `EntityID` empty (D-5); otherwise it carries.
4. Details, for every type but `subject` (`loadProperties` gives a page no subject field): `conclusiondetails.ForEntity(f.C, handle, f.C.Graph().NoPageInputs())`; for `depiction`, `Pictures[0].Record.Recorded` carries; otherwise the Field whose `PropertyID` is the case's Property id has `Values[0].Value` and `Outcomes[0].Recorded` that carry.

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `TestRebuildEqualsUpkeep_*` and `TestDepictionsReconcileByImage` (`core/database/autoreconciler`), `core/database/graphcache`'s verify tests, `core/database/conclusiondetails`, `api/ffi/handlers` `conclusion_detail_test.go`. A test whose expected `conclusiondetails.Value` or `autoreconcile.Value` is compared whole and now also holds `EntityID` or `Depiction` (D-9) takes the new expectation; no other expected value changes.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (perf.sh runs `go-perf` and `swift-perf` by what the branch changes (`scripts/perf.sh --help`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left — none in this PR
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left (`DepictionImageFileID`, the old `evidencelayer.Decode` signature); `add-match-rule` step 3 and the `valuecodec` package comment name the slot types; `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated — none
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New — no UI
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together) — patch
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to spike-N/design/archive/ and spike-N/design/README.md updated (if gated) — not gated
- [ ] Domain doc updated if a rule in docs/*.md changed: conclusion-layer-data-model.md §2.7 sentence (STEP-7); catalog-caches.md `graphfill.records` heap figure from the gate's go-perf run
- [ ] PR description: what shipped, AC evidence, deviations, manual check, the BenchmarkGraphRecords heap figure before and after
```

## 10. Manual check

On the Mac, with the dogfood project, compare the branch's build with a `main` build (AC-2.2):

1. Open a Person with a name, a birth date, a sex at birth, and a likeness. The header, the fields, each field's records sheet and the gallery read the same.
2. Open that Person's birth Event and a Place it names. The Date row, the place line and the Place's toponyms read the same.
3. Open an Evidence graph with that Person's records and its Promote page. The cards, the record list and Promote's suggestions and auto-selections are the same.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A test compares a whole `conclusiondetails.Value` or `autoreconcile.Value` and now sees `EntityID` or `Depiction` | D-9 says it takes the new expectation; any other changed expectation is a stop |
| The record cache grows | Scale's figure; the stop below |

**Stop and report if:**

- An existing test's expected value changes for any reason other than D-9's added slots, or a page in §10 reads differently.
- `propertymeta` importing `datevalue`, `namevalue` or `depictionvalue` makes an import cycle (`go build ./...` reports one).
- A composite literal that names a moved field fails to compile (the Go 1.27 promoted-field rule does not hold for it).
- The gate's `BenchmarkGraphRecords` heap is over 24 MB (D-5's cost is larger than planned).
- A reader outside §4 reads `EvidenceObservation`'s `EntityID` or depends on `DepictionImageFileID` in a way the rename does not cover.

## 12. Open questions

None.

## 13. PR

**Title:** S20-36 — A value's slots are declared once
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; the `BenchmarkGraphRecords` heap before and after; `Plan: docs/deployment-plan/spike-20/prs/S20-36-value-slots-declared-once.md`.
