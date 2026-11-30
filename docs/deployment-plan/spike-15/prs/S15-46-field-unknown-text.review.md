# S15-46 — review log

Plan: [`S15-46-field-unknown-text.md`](S15-46-field-unknown-text.md). Brief: [`../design/archive/S15-D25-field-unknown-text.md`](../design/archive/S15-D25-field-unknown-text.md).

## Round 1 (2026-11-30)

Maintainability verdict: **Fits with changes**. Executability verdict: **Not ready**.

### M-1 · blocker · A localized "—" key, and a third copy of the read-only section
**Answer:** Fixed. D-8 now adds `VocabularyLabeledSection.init(label:text:)` (verbatim "—" when empty), which the Metadata Description, the Metadata Unknown text and the Source type Description all use. Both `descriptionEmptyPlaceholder` keys go (§ 6 Deletes, Strings). The Out row is removed. In the brief, § 2.1 no longer lists "—" as copy, and the inventory names the section as shared.

### M-2 · blocker · `sqlPathTo` beside `sqlPath`
**Answer:** Fixed. D-4: `sqlPath(table, query)` names its end. The four `Handles` callers pass `"canonical_entities"` (FK `identity_claims.entity_id`), and `validate`'s `end != ""` escape goes. `sqlPath` is the only step whose check returned "" (`path.go:369`).

### M-3 · major · The SQL repeats `citationObservationGraphs`
**Answer:** Declined on a count at the map's Scale. On a census Source of 600 Citations with about 10 Observations each, all marked Unknown on Page, the typed chain makes one lookup per Citation and one per Observation: about 6,600 `w.lookup` queries inside the write transaction. The SQL is one indexed query (`citation_metadata_field_id_idx`). Precedent: `sqlHandlesForCitation` already joins `observations` → `subjects` in SQL. D-3 has the const's comment name `citationObservationGraphs`, so the next change to that walk finds this copy.

### M-4 · major · `Draft` rebuilt in four places
**Answer:** Fixed. D-6 adds `Draft.init(field:)` and makes `isDirty` compare `draft != Draft(field: field)`.

### M-5 · major · `Create` repeats `UpsertTx`'s insert
**Answer:** Fixed. In D-1, `Create` mints the key, refuses a duplicate, then inserts through `UpsertTx` and reads back with `getByID`.

### M-6 · minor · `docs/source-layer-data-model.md:239` states the old rule
**Answer:** Fixed. STEP-7 gives the file and the replacement sentence.

### M-7 · minor · Two facts written twice
**Answer:** Fixed. The § 4 Caches row now states facts only, and D-6 no longer says "As Description".

### M-8 · nit · Shared vocabulary chrome labelled Snowflake
**Answer:** Fixed. The brief's inventory names it as the shared vocabulary shell.

### X-1 · blocker · No board yet
**Answer:** Declined as a plan defect. The plan's status is `Blocked — on board S15-D25`, which is the gate. It moves to Planned only once the board is agreed (brief § 7).

### X-2 · blocker · Callers row count wrong
**Answer:** Fixed. The row now reads 15 call sites in 13 Go files, plus the `Update` test helper and the `proto.String` request sites.

### X-3 · blocker · T-3 not writable
**Answer:** Fixed. T-3 now names the field, the exact `sourcemetadata.Input` with `valuemark.Mark{Unknown: true}`, and the three `resolve` calls in order, in the test's shared `tx`.

### X-4 · major · AC-1.5 printed text not tested
**Answer:** Fixed. T-2 cites `TestMetadataValueMarks`, which sets a field's unknown text through `UpdateMetadataField` and reads it as a board's `display_text`. Copy citation stays a manual check (step 5). AC-3.1 is manual step 6.

### X-5 · major · Test helper signatures
**Answer:** Fixed. STEP-1 gives `runCreate`, `runCreateUnknown` *(new)*, `runUpdate` and `runUpdateUnknown`. At planning, `runUpdate`'s callers (`metadatafields_test.go:637–695`) edit fields with no unknown text.

### X-6 · major · `metadata_test.go`, proto tools, the dead closure
**Answer:** Fixed. STEP-2 now names `metadata_test.go`, the generated Swift file and the tools `generate-proto.sh` needs. Deletes covers the `update` closure.

### X-7 · major · Swift choices left open
**Answer:** Fixed. D-6 gives the property's place. STEP-4 covers the stub store. Deletes gives the protocol doc's wording. `Draft.init(field:)` (D-6) settles the draft builds.

### X-8 · major · Reads and README
**Answer:** Fixed. D-5 decides no `Reads` entry. STEP-7 gives the README wording.

### X-9 · major · Sweep misses a live doc
**Answer:** Fixed with M-6. `completed.md`'s earlier entries stay as written.

### X-10 · minor · Dead review link, L10n placement, commit grouping
**Answer:** Fixed. This log exists, Strings names the enum, and Commits gives the grouping.

## Round 2 (2026-11-30)

Maintainability verdict: **Fits** (every round-1 answer verified against the code, M-3's decline included; no new finding). Executability verdict: **Ready with changes**.

### X-11 · major · STEP-4's build check fails before STEP-5
**Answer:** Fixed. STEP-4 and STEP-5 merge into one step (stores and page model), which has one check. The steps after it are renumbered.

### X-12 · minor · `openAdd`'s blank draft
**Answer:** Fixed. D-6 now has `openAdd` pass `unknownText: ""`.

### X-13 · minor · Missing proto or Xcode tools
**Answer:** Fixed with a Stop condition: never hand-edit the generated files.

### X-14 · minor · The effects README's "drops no cached Evidence graph" sentence
**Answer:** Fixed. STEP-6 (Docs) gives the new wording.

### X-15 · nit · `resolve` takes a label
**Answer:** Fixed in T-3, which also gives the label-only update's arguments.

Sweep note: the DoD's `rg` excludes review logs and earlier `completed.md` entries as well as landed plans.

## Verdict

Fits — Ready with changes, two rounds; every blocker Fixed, M-3 and X-1 Declined with evidence, nothing To user. The board was agreed on 2026-11-30, so the plan is **Planned**. Cost: 4,268 → about 4,330 words.
