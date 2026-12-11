# S20-20 — A new Property and its types are one save

**Status:** Landed in #1265 (2026-12-11)
**Spike / slice:** Spike 20 · Slice 5 — Titles, dates and typed work
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: the create sheet draws the same fields, buttons and error line)
**Board:** —
**Depends on:** S20-10 (landed [#1255](https://github.com/Jake-Robins-Studios/provenencia/pull/1255))
**Blocks:** —
**Landed:** version bumped 0.83.0 to 0.83.1 (main had moved); `TestCreatePropertyWithTypesIsOneWrite` checks the revision count, the audit action and the effect lists as planned.
**Branch:** `s20-20-property-types-one-save`
**Version bump:** patch — a bugfix and an optional request field, no new screen or RPC ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md), [`use-catalog-session`](../../../../.agents/skills/use-catalog-session/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/ffi-handlers.mdc`, `.cursor/rules/go-tests.mdc`, `.cursor/rules/macos-client.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/versioning.mdc`
**Context:** working rule "(Batch 5) A new Property and its types are one write"; the map's [S20-20 scope entry](../deployment-plan.md#s20-20--a-new-property-and-its-types-are-one-save); bar 12's last sentence; S20-10's plan and its **Landed** note ([`S20-10-pages-keep-typed-work.md`](S20-10-pages-keep-typed-work.md)); [unsaved work and row commits](../../../macos-client-patterns.md)
**Planned:** 2026-12-11 against `main` @ `908dcd3`
**Review:** [`S20-20-property-types-one-save.review.md`](S20-20-property-types-one-save.review.md) — Fits / Ready with changes, 2 rounds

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

A new Property and the Subject types ticked for it in the create sheet are saved together. When any part of that save is refused, nothing is created: the sheet stays open with the error, and Save again sends the same save, with no "duplicate" refusal. Today the sheet creates the Property, then adds it to each ticked type one write at a time; a failed add leaves the Property made, and Retry creates it again and fails on the duplicate key.

**Why now.** Pulled in from the ideas folder (2026-12-07) under the Batch 5 working rule; S20-10 has moved the sheet's save onto `pvFormDialog(isPresented:…onSave:)`, so this PR changes only the write inside `PropertiesModel.submitCreate`.

**What stays.** The sheet looks and behaves the same apart from the failure case. Adding or removing a type on an existing Property is still one write per toggle (`toggleBinding(to:)`, `AssignSubjectTypeProperty`, `RemoveSubjectTypeProperty`). `submitCreate`'s return (`CatalogSheetSave<WorkspaceLocation>`), its toast and the place it goes to are unchanged.

## 2. User stories

**US-1.** As a researcher, when I create a Property with types ticked, the Property and its types are one save, so a failure never leaves half of it behind.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | "Burial Ground", text, Person and Place ticked → Create | One write: the Property exists, Person and Place each list it, and History holds one revision for it, action `create_property` |
| AC-1.2 | "Burial Ground" with Person ticked and a second type id that names no Subject type | The call fails with `subjectvocab.invalid`; no Property keyed `burial-ground`, Person lists no new Property, the catalog's revision is unchanged |
| AC-1.3 | The add to Event is refused in the sheet (Person and Event ticked) | The sheet stays open with the error under the form; the Properties list shows no new Property |
| AC-1.4 | After AC-1.3, the refusal is gone and Save is pressed again | The save succeeds: one Property "Burial Ground", on Person and Event, and no duplicate error |
| AC-1.5 | A create with no type ticked | The Property is created as today, on no type |
| AC-1.6 | The same type id sent twice | One binding to that type |

## 3. Scope

| In | Covered by |
| --- | --- |
| `subject_type_ids` on `CreatePropertyRequest` | STEP-1, D-2 |
| `CreateProperty` writes the Property and its bindings in one `writes.Run` | STEP-2, AC-1.1, AC-1.2, AC-1.5, AC-1.6 |
| `GenealogyStore.createProperty` carries the type ids; `GoStore` sends them; `FakeStore` stores the Property and its bindings, and `assignSubjectTypeProperty` moves to `script` | STEP-3, D-5, D-7, D-8 |
| `submitCreate` sends one call and applies one set of effects; its bind loop goes | STEP-4, AC-1.3, AC-1.4 |
| `createAppliesEachWriteAsItLands` is replaced by two tests | STEP-4, T-2, T-3 |

| Out | Home |
| --- | --- |
| Adding or removing a type on an existing Property in one write with others | not planned (one toggle is one write) |
| The order of a type's properties | [`docs/ideas/properties-and-terms.md`](../../../ideas/properties-and-terms.md) |
| Clearer copy for `subjectvocab.invalid` ("Invalid subject vocabulary.") | not planned (no researcher path reaches it from the sheet; see Edges) |
| Removing `AssignSubjectTypeProperty` | not planned (`toggleBinding(to:)` and `addPropertyFromCombo()` call it) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Proto | `api/proto/engine.proto` `CreatePropertyRequest` (fields 1–7) | Carries no types |
| Handler | `api/ffi/handlers/subject_defs.go` `CreateProperty` | One `writes.Run` around `properties.Create` alone, action `"create_property"` |
| Handler | same file, `AssignSubjectTypeProperty` | One `writes.RunChanges` around `subjectvocab.AppendBinding`; stays |
| Domain | `core/database/properties/properties.go` `Create(tx, userID, label, valueType, description, cardinality)` | Takes the transaction; returns `Property` (`ID []byte`) and `[]rowchange.Change` |
| Domain | `core/database/subjectvocab/subjectvocab.go` `AppendBinding(tx, userID, typeID, propertyID)` | Takes the transaction; `ErrInvalid` (`subjectvocab.invalid`) for a type or Property that is not there; `sqlAppendBinding` is `ON CONFLICT DO NOTHING`, so a repeat returns no change |
| Store protocol | `macos/App/Platform/GenealogyStore.swift` `createProperty(projectDir:userID:label:valueType:description:cardinality:)` | No type ids |
| Go store | `macos/App/Platform/GoStore.swift` `createProperty(…)` | Builds `Provenencia_Engine_V1_CreatePropertyRequest` without types |
| Fake store | `macos/App/Platform/FakeStore.swift` `createProperty(…)`, `assignSubjectTypeProperty(…)`, `assignSubjectTypePropertyErrors` | Create stores the Property only and logs `label` to `script`; assign is not on `script` (`CoreMethod.assignSubjectTypeProperty` is not in `wired`), throws from `assignSubjectTypePropertyErrors[typeID]`, then appends the binding inline. The var breaks `.cursor/rules/swift-tests.mdc` (no `…Error` var; a touched method moves to the hook) |
| Model | `macos/App/Features/Properties/PropertiesModel.swift` `submitCreate(_:)` | Creates, applies the create's effects, then loops `draft.bindTypeIDs` calling `store.assignSubjectTypeProperty`; a failed bind falls to the outer `catch` with the Property already made |
| View | `macos/App/Features/Properties/PropertiesView.swift:745` | `model.submitCreate(draft).onSave { goAfter($0) }`; unchanged |
| Tests | `macos/ProvenenciaTests/PropertiesModelTests.swift` `createAppliesEachWriteAsItLands` | Pins the two-write flow (Property left made after a failed bind); replaced |
| Tests | same file, `createPropertyUsesResearcherValueTypesOnly` | Ticks Person and expects the binding in `store.subjectTypePropertiesByType`; stays green through the create |
| Tests | `macos/ProvenenciaTests/EvidenceGraphStoreTests.swift` `createPropertyAndTermKeysUseFieldSlug` | Calls `store.createProperty`; gains the new argument |
| Tests | `api/ffi/handlers/subject_defs_test.go` `TestCreateUpdateDeleteProperty`, `TestAssignRemoveSubjectTypePropertyAreAudited`; `vocabulary_write_effects_test.go` | Send no types; stay green unchanged |

**Precedent.** `CreateCitationWithObservations` in `api/ffi/handlers/citations.go` composes two domain writes in one `writes.Run` closure: `citations.CreateWithObservations`, then `applyDraft`, appending the second's changes to the first's. Do not copy its staged-depiction wrapper.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `CreateProperty`'s closure calls `properties.Create`, then `subjectvocab.AppendBinding` for each type id with the new Property's `ID`, appending the changes; the first error returns and the transaction rolls back | Working rule (Batch 5) one write; the precedent's shape | A `subjectvocab` function for create-and-bind — one caller, six lines |
| D-2 | One field, `repeated string subject_type_ids = 8;`, on `CreatePropertyRequest`; the response is unchanged | The bindings' changes report `property_vocabulary`, the same list the create reports, and the page reloads its workspace from it | A new RPC — two creates for one action |
| D-3 | The ids are parsed with `parseIDs` before `withProjectCatalog`, so a malformed id opens no write (errors: §6 FFI) | As `ReorderSubjectTypeProperties` parses `property_ids` | — |
| D-4 | The audit action stays `"create_property"`: one revision holds the Property and its bindings | One revision has one action; the bindings belong to the create | `assign_subject_type_property` per bind — splits one save into revisions |
| D-5 | `GenealogyStore.createProperty` gains a last parameter `subjectTypeIDs: [String]`, no default; `submitCreate` passes `draft.bindTypeIDs.sorted()` | `bindTypeIDs` is a `Set`, so sorting keeps the request and the tests deterministic | — |
| D-6 | `submitCreate` sends one `session.saving { store.createProperty(…) }` and calls `session.apply` once on success; a throw sets `createError` and returns `.failed`; `CatalogSavedWithoutRow` returns `.savedWithoutRow` as today | Retry is the same save, with nothing to remember between tries | Keeping the made Property and binding only what is missing — refused by the working rule |
| D-7 | `FakeStore.createProperty` keeps `script.enter` first, its payload a `FakeCreatePropertyCall { label, subjectTypeIDs }` as `FakeUpdateObservationCall` is; after storing the Property it appends each binding through a private helper that `assignSubjectTypeProperty` also uses. The helper is `assignSubjectTypeProperty`'s present body less its error-map line and its returns: it runs inside the caller's `withState`, takes no lock, does not call `markCatalogSessionHeld`, neither throws nor returns effects, and keeps the fallback Property and the duplicate no-op. A refused create is scripted with `script.fail(CoreMethod.createProperty, with:)`, which throws before anything is stored | `swift-tests.mdc`: the fake copies no engine refusal; Go's T-1 tests all-or-nothing | A bind-error map checked by create — a second scripting path and a copied engine rule |
| D-8 | `assignSubjectTypeProperty` moves to the hook: it calls `script.enter(CoreMethod.assignSubjectTypeProperty, …)` first, joins `wired`, and `assignSubjectTypePropertyErrors` goes | `swift-tests.mdc`: a method this PR touches moves to the hook; the var's one test user is deleted here | — |
| D-9 | No string is added or changed; a refusal shows `L10n.Errors.message(for:)` as today | No researcher path reaches the refusal from the sheet (Edges) | — |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `CreatePropertyRequest.subject_type_ids` *(new)* | proto field | `ReorderSubjectTypePropertiesRequest.property_ids` | Extends the create's own request, as the rule asks |
| `subjectTypeIDs:` on `createProperty` *(new)* | Swift parameter | `createArtifact(…graphIDs:…)` | Extends the one store method the sheet calls |
| `FakeStore.appendBinding(typeID:propertyID:projectDir:)` *(new, private)* | fake helper | the inline append in `FakeStore.assignSubjectTypeProperty` | Moves that body so create and assign share it |
| `FakeCreatePropertyCall` *(new)* | `script` payload | `FakeUpdateObservationCall` in `FakeStore.swift` | Same shape for another method |
| `TestCreatePropertyWithTypesIsOneWrite` *(new)* | Go test | `TestAssignRemoveSubjectTypePropertyAreAudited` | `runRPC` returns early on `wantErr`, and AC-1.2 checks state after the error, so a table over `rpc` and `mustRPC` (`harness_test.go`), as `artifacts_test.go` checks state after a refused `UpdateArtifact` |
| `createSendsTheTypesWithTheCreate`, `aRefusedCreateLeavesNothingAndRetryIsTheSameSave` *(new)* | Swift tests | `createAppliesEachWriteAsItLands` | Replace it |

Searched: `CreateProperty`, `AssignSubjectTypeProperty`, `AppendBinding`, `createProperty(`, `assignSubjectTypePropertyErrors`, `bindTypeIDs` across `api/`, `core/`, `macos/`, `docs/`, `.agents/`.

**Builds on.** `writes.Run`'s one transaction, audit revision and effects; `add-ffi-handler` (field, regenerate, handler test); the `FakeScript` call log.
**Deletes.** The bind loop and its comment in `submitCreate` (the half-done state); `createAppliesEachWriteAsItLands`; `assignSubjectTypePropertyErrors` and its doc comment; the inline append in `FakeStore.assignSubjectTypeProperty` (moved into the helper).
**Next adds.** None named.

### Reach

None — no new path into existing code. The only new state is "a create refused with nothing written", which the sheet already shows through `createError`.

### Scale

At the map's line "A Property is added to at most one binding for each Subject type": the write adds one Property row and one binding row for each ticked type, a handful, inside one transaction. It reports `property_vocabulary` once, so the page reloads its workspace once where today it reloaded once per write.

### Edges

- **Assumptions.** `AppendBinding` reads the Property with `properties.GetByIDTx` inside the same transaction, so the new row is visible to it; T-1's two-type case holds it. `sqlAppendBinding` reads `MAX(sort_order)` per type, so each type's new binding goes last on that type whatever the order of ids.
- **Neighbors.** No types: create only (AC-1.5, T-1). One type: one binding. A repeated id: one binding, no error (AC-1.6, T-1). A malformed id: refused before the write (T-1).
- **Removed inputs.** A type id that names no type refuses the whole save (AC-1.2, T-1). Subject types have no delete in `core/database/subjecttypes`, and the sheet ticks only listed types, so the sheet reaches this refusal only through a fault; D-9 keeps its copy.
- **Real data.** None — no table-driven rule changes.
- **Untrusted size.** None — the ids come from the app's own sheet, at most one per Subject type.

### Schema

None — no catalog change.

### Go core

None — `properties.Create` and `subjectvocab.AppendBinding` are called as they are.

### FFI

`api/proto/engine.proto`, inside `CreatePropertyRequest` after `cardinality`:

```proto
  // The Subject types the new Property is added to, in the create's write.
  // Empty adds it to none.
  repeated string subject_type_ids = 8;
```

Regenerate with `./scripts/generate-proto.sh` and commit the generated Go and Swift. Handler `CreateProperty` in `api/ffi/handlers/subject_defs.go` per D-1 and D-3. Errors, each leaving nothing written: `subjectvocab.invalid` when an id names no Subject type; `errInvalidID`'s code when an id is malformed; `properties.*` as today.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Store call | `GenealogyStore.createProperty(…, subjectTypeIDs:)` | `macos/App/Platform/GenealogyStore.swift`, `GoStore.swift`, `FakeStore.swift` | `GoStore` sets `req.subjectTypeIds` |
| Save | `PropertiesModel.submitCreate(_:)` | `macos/App/Features/Properties/PropertiesModel.swift` | D-6 |

States: a refused save keeps the sheet open with `createError`, as any refused create does today. No view changes.

### Strings

None — D-9. The action's scope grows to cover the ticked types, and no existing copy names the old two-step flow (`rg -i "bind" macos/App/Platform/L10n.swift` shows only the inspector's and the type strip's binding copy).

## 7. Steps

**STEP-1 — The request carries the types**
Files: `api/proto/engine.proto`, generated `api/proto/engine/engine.pb.go`, `macos/App/Platform/Generated/engine.pb.swift`. Skill: `add-ffi-handler`.
Do: add the field per §6 FFI; run `./scripts/generate-proto.sh`.
Check: `go build ./...` passes; the generated Swift has `subjectTypeIds` on `Provenencia_Engine_V1_CreatePropertyRequest`.

**STEP-2 — The engine writes the Property and its types in one write**
Files: `api/ffi/handlers/subject_defs.go`, `api/ffi/handlers/subject_defs_test.go`. Skill: `add-ffi-handler`, `use-catalog-session`.
Do: D-1, D-3 in `CreateProperty`; add T-1.
Check: `scripts/test.sh go ./api/ffi/handlers` passes.

**STEP-3 — The stores carry the types**
Files: `macos/App/Platform/GenealogyStore.swift`, `GoStore.swift`, `FakeStore.swift`, `macos/ProvenenciaTests/EvidenceGraphStoreTests.swift`. Skill: `add-swift-test`.
Do: D-5's parameter on the protocol and both stores; D-7 and D-8 in `FakeStore`; `createPropertyAndTermKeysUseFieldSlug` passes `subjectTypeIDs: []`; delete `createAppliesEachWriteAsItLands`, the one user of the deleted var. Do not change `submitCreate` yet beyond passing `subjectTypeIDs: []` so the target builds.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/EvidenceGraphStoreTests` passes.

**STEP-4 — The sheet sends one save**
Files: `macos/App/Features/Properties/PropertiesModel.swift`, `macos/ProvenenciaTests/PropertiesModelTests.swift`. Skill: `add-swift-test`.
Do: D-6 in `submitCreate`, passing `draft.bindTypeIDs.sorted()`; delete the loop; add T-2 and T-3.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/PropertiesModelTests` passes; `rg "assignSubjectTypeProperty" macos/App/Features/Properties/PropertiesModel.swift` shows only `toggleBinding(to:)`'s call.

**STEP-5 — Version and gate**
Files: `VERSION`, `core/version.go`, `MARKETING_VERSION` in the Xcode project. Skill: —.
Do: patch bump, 0.82.3 to 0.82.4 (or the next patch if `main` has moved), all three together (`.cursor/rules/versioning.mdc`).
Check: `scripts/lint.sh` prints `lint: PASS`.

**STEP-6 — Docs**
Files: `docs/deployment-plan/spike-20/completed.md`, `deployment-plan.md` (map row), this plan (status, Landed note).
Do: per the Definition of done.
Check: links resolve; `python3 scripts/check-plan-docs.py docs/deployment-plan/spike-20/prs/S20-20-property-types-one-save.md` reports no errors.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `api/ffi/handlers/subject_defs_test.go` `TestCreatePropertyWithTypesIsOneWrite` *(new)*, table-driven over `rpc` / `mustRPC`, a `subjectFixture` per case | "person and place": label "Burial Ground", ids of `person` and `place` (`subjectTypeIDByKey`) → no error; `bindingIDsForType` of each holds the new id; `latestRevision` is the old one + 1; `assertLatestAuditAction` `create_property`; `latestRevisionTypes` (`metadata_test.go`), sorted, equals `[property create, subject_type_property create, subject_type_property create]`; `GetEffects().GetLists()` equals `[property_vocabulary]` (`slices.Equal`, as `vocabulary_write_effects_test.go` checks it) · "unknown type": `person` and `uuid.Must(uuid.NewV7()).String()` → `errors.As(err, &ae)` with `ae.Code() == apperr.CodeSubjectVocabInvalid`, as `subject_defs_test.go` checks a refused reorder; no property keyed `burial-ground` in `GetPropertiesWorkspace`; `person`'s binding ids unchanged; `latestRevision` unchanged · "malformed id": `person` and `"nope"` → `errors.Is(err, errInvalidID)`; `latestRevision` unchanged · "no types" → created, no type lists it · "repeated type": `person` twice → `person` lists it once | AC-1.1, AC-1.2, AC-1.5, AC-1.6, D-1, D-3, D-4 |
| T-2 | Swift | `macos/ProvenenciaTests/PropertiesModelTests.swift` `createSendsTheTypesWithTheCreate` *(new)* | Set up as `createAppliesEachWriteAsItLands` did (`showProperties`, baseline, then `await session.settleWrites()` after the save); Person and Event ticked, `nextWriteEffects` `[.propertyVocabulary]` → `.saved`; `store.script.calls(CoreMethod.createProperty)` has one call whose `arguments(as: FakeCreatePropertyCall.self).subjectTypeIDs` is both ids sorted; `script.calls(CoreMethod.assignSubjectTypeProperty)` is empty; both types list "custom-fact" in `store.subjectTypePropertiesByType`; `getPropertiesWorkspace` calls are baseline + 1 | AC-1.1, D-5, D-6, D-7 |
| T-3 | Swift | same file, `aRefusedCreateLeavesNothingAndRetryIsTheSameSave` *(new)*; the types-and-retry case, beside `aCreateLeavesTheSheetToItsSaveAndKeepsItsError`, which stays as it is | `store.script.fail(CoreMethod.createProperty, with: CoreInvokeError.coded(status: 1, code: "subjectvocab.invalid", kind: .user, params: []))`, Person and Event ticked → `.failed`, `createError != nil`, `formError == nil`, no "custom-fact" in `store.propertiesByProject`, Person lists nothing new; then `script.fail(CoreMethod.createProperty, with: nil)` and `submitCreate()` again → `.saved`, one "custom-fact" Property on Person and Event, `createError == nil`, two `createProperty` calls | AC-1.3, AC-1.4, D-6, D-7 |

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `PropertiesModelTests`, `EvidenceGraphStoreTests`, `vocabulary_write_effects_test.go`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (go-perf runs when the branch changes `api/`, `core/` (`core/version.go` aside), `go.mod`, `go.sum`, or the scripts the perf run goes through (`scripts/perf.sh`, `scripts/perf-report.py`, `scripts/test.sh`, `scripts/lib/checks.sh`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left (`assignSubjectTypePropertyErrors`, `createAppliesEachWriteAsItLands`); `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together) — or none
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to spike-N/design/archive/ and spike-N/design/README.md updated (if gated)
- [ ] Domain doc updated if a rule in docs/*.md changed: none expected
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. Open a project, go to Properties, press New Property. Type "Burial Ground", leave Text, tick Person and Place, press Create. The sheet closes on "Burial Ground"; Person and Place each list it.
2. Create "Parish Of Birth" with no type ticked: it is created, on no type.
3. The single revision (AC-1.1) and the refused case (AC-1.2 to AC-1.4) have no view or path in the app; T-1 and T-3 cover them.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A test elsewhere reads `assignSubjectTypePropertyErrors` | DoD sweep; the compiler finds Swift users |
| Go-verify (`PROVENENCIA_GRAPH_VERIFY=1`) counts the binding rows against the changes | `AppendBinding` already returns a `Created` change per row it adds; T-1 runs under the gate's verify run |

**Stop and report if:**

- `CreateProperty`, `properties.Create` or `subjectvocab.AppendBinding` no longer match §4 (a different signature, or `AppendBinding` no longer takes the transaction).
- `submitCreate` no longer contains the bind loop, or `PropertiesView.swift` no longer calls `submitCreate(draft).onSave`.
- T-1's two-type case fails because `AppendBinding` cannot see the Property created in the same transaction.
- A caller of `GenealogyStore.createProperty` exists outside `PropertiesModel.swift` and `EvidenceGraphStoreTests.swift`.
- The gate's verify run fails with `ErrUnrecordedRow` on the new write.

## 12. Open questions

None.

## 13. PR

**Title:** S20-20 — A new Property and its types are one save
**Body:** objective in one sentence; what shipped against US-1; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-20/prs/S20-20-property-types-one-save.md`.
