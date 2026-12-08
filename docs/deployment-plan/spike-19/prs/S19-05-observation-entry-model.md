# S19-05 — One Observation entry model

**Status:** Draft
**Spike / slice:** Spike 19 · Slice 1 — Foundations
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: a refactor; the composer's dialogs draw what they draw today)
**Board:** —
**Depends on:** —
**Blocks:** S19-08 (and through it S19-10, S19-15)
**Branch:** `s19-05-observation-entry-model`
**Version bump:** patch — a behavior-preserving rework of a shipped feature, as S19-01 ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/swift-tests.mdc`
**Context:** [feature "One Observation entry model"](../evidence-entry-on-cards.md#one-observation-entry-model), [feature §3 "The row's key flow"](../evidence-entry-on-cards.md#the-rows-key-flow) (step 1, unused first); working rules: "One Observation entry model, not a copy", "Refactor before building", "The open row's draft is a `PVInlineDraft`", "An Observation write patches its graph"
**Planned:** 2026-12-08 against `main` @ `7c87c08`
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

The rules for entering an Observation (which Properties a Subject offers, whether a value is complete, what draft a row saves, whether two Subjects can be connected and with which edge Observations) and the five Observation writes leave the Citation composer for one Observation entry model with no view in it. The composer's New observation dialog, edit sheet and custom-term dialog use it and behave as before. The card (S19-08) and the Connect sheet (S19-15) host the same model.

**Why now.** S19-08 puts entry on the card. Without this PR the card copies the composer's rules, or hosts a `CitationComposerModel`, which the working rule forbids.

**What stays.** Every dialog, its presentation (`ComposerPresented`), its field order, its copy and its drafts' notes. The depiction draft (S19-12). The composer's saved-lines column and its Duplicate, Delete and New subject actions (S19-16).

## 2. User stories

**US-1.** As the card (S19-08) or the Connect sheet (S19-15), I host one `ObservationEntryModel` and the entry value types, so that I offer, check and save an Observation by the composer's own rules with no copy of them.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | A Person whose type binds Name, Occupation and Can read; `propertyOptions(forSubjectID:capabilities:used:)` with `used` = {Name} | Can read, Occupation, Name. With `used` empty: Can read, Name, Occupation (today's order) |
| AC-1.2 | `ObservationRowValues` with a Person and Occupation, value text "Farmer" → `observation(vocabulary:)` | `.success` with a positive draft of that Subject, Property and text |
| AC-1.3 | The same values with an empty Subject; a Property id the vocabulary lacks | `.failure(.value(subjectRequired copy))`; `.failure(.missingProperty)` |
| AC-1.4 | A Person and an Event, `termID` empty → `ObservationBridgeDraft.write(vocabulary:)` | `.failure(.termNotChosen)`. With `term-witness`: `.success` with `bridgeTypeKey` participation and three Observations (person edge, event edge, role) |
| AC-1.5 | A Person and itself; a refused type pair | `ObservationBridgePair.resolve` → `.refused` for both; `write` → `.failure(.refusedPair)` |
| AC-1.6 | `ObservationEntryModel.addObservations`, `updateObservation`, `deleteObservation`, `addBridge`, `addTerm` | Each calls its one store method with the project dir and user id and applies the write's effects to the session; `addTerm`'s term is in `vocabulary.termsByPropertyID` when it returns |

**US-2.** As a researcher, when I use the composer's New observation dialog, its edit sheet, Connect or Add term, they behave as before.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | `CitationComposerModelTests` and `CitationComposerDepictionTests` | Pass with only the renames of Codebase fit and the one test in STEP-2 changed |
| AC-2.2 | The manual check (§10) | Each step reads as it does on `main` |

## 3. Scope

| In | Covered by |
| --- | --- |
| Vocabulary moves and is renamed; the unused-first order | STEP-1, AC-1.1 |
| Row values, value input and the property rules | STEP-2, AC-1.2, AC-1.3 |
| Bridge pair, bridge draft and the bridge write rules; the dead pending-connection save | STEP-3, AC-1.4, AC-1.5 |
| `ObservationEntryModel`: the vocabulary read, term warming, five writes; the composer writes only through it | STEP-4, AC-1.6 |
| The composer behaves as before | every step, AC-2.1, AC-2.2 |

| Out | Home |
| --- | --- |
| Any card UI or the card hosting the model | S19-08 |
| The depiction draft (`depictionPageCheck`, `withDepictionInput`, drawing) | S19-12 |
| New subject from the dialog, Duplicate, the saved-lines column, `CitationAuthoringNavigation`, `CitationPropertyDraft`, `CitationComposerAuthoring.groups` | S19-16 (removed with the dialog and the column) |
| A Property created from the card's picker | S19-08's plan asks the user; no composer code creates a Property today |
| Moving the `L10n.CitationComposer` keys the entry types read | S19-16, when the composer's keys are cut |
| The patch that replaces the graph reload after a write | S19-23 (edits the model's writes if this lands first) |
| Folding `CitationComposerModelTests.makeStore` into the new fixture | S19-16 (cuts that suite) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Vocabulary | `macos/App/Features/CitationComposer/CitationComposerVocabulary.swift` `CitationComposerVocabulary` | The pure snapshot the card needs, named for the composer; `propertyOptions` sorts by label only |
| Subject option | `CitationComposerModel.swift` `CitationComposerModel.GraphSubjectOption` | A vocabulary type nested in the composer model |
| Derived read | `CitationComposerContext.swift` `vocabulary`, `termPropertyIDs`, `termKeys`, `termsKey`; `WorkspaceSession+Derived.swift` `DerivedValueID.citationComposerVocabulary` | The per-graph vocabulary lives on the composer's context |
| Term warming | `CitationComposerModel.swift` `warmTermHandles`, `warmTerms(for:)` | Private to the composer |
| Custom term write | `CitationComposerModel.swift` `confirmCustomTerm` | Calls `store.createPropertyTerm` and warms terms inline |
| Property rules | `CitationComposerModel+Authoring.swift` `propertyValuesComplete`, `applyObservationSubject`, `applyObservationProperty` | Rules on `ObservationRowValues` written as composer methods |
| Row values | `CitationObservationRows.swift` `ObservationRowValues`, `ObservationRow.asDraft` | The save draft is a method of the column's row type |
| Value input | `CitationObservationValue.swift` `CitationObservationValue` | Pure value checks, named for the composer |
| Property save | `CitationComposerModel+Authoring.swift` `savePropertyDraft`, `addObservation` | Calls `store.addObservationsToCitation` |
| Row update, delete | `CitationObservationRows.swift` `performCommit`, `performDelete` | Call `store.updateObservation`, `store.deleteObservation` |
| Bridge rules | `CitationComposerAuthoring.swift` `resolvePair`, `readyBridge`, `termProperty`, `storedTerm`; `CitationPair`, `CitationReadyBridge` | Pure, inside the composer's helper enum |
| Bridge draft | `CitationComposerAuthoring.swift` `CitationBridgeDraft`, `CitationBridgeOrigin`; `CitationComposerModel+Authoring.swift` `beginBridgeDraft`, `swapBridgeEnds`, `bridgeReady`, `saveBridgeDraft` | Draft checks and the `createCitedBridge` call inside the composer |
| Edge Observations | `CitationConnections.swift` `edgeDrafts(for:vocabulary:)` | Takes a `ConnectionRow`; `saveBridgeDraft` builds a throwaway pending row to call it |
| Dead path | `CitationConnections.swift` `saveConnection`, `performSave`, `markPendingSaved`, `discard` | No caller since the authoring box replaced the pending row |
| Role write | `CitationConnections.swift` `performCommitRole` | Calls `store.updateObservation` / `store.addObservationsToCitation` |
| Tests | `macos/ProvenenciaTests/CitationComposerModelTests.swift`, `CitationComposerDepictionTests.swift`, `BridgeKindDescriptorTests.swift` | Cover the dialogs end to end; no test calls the rules without a composer |

**Precedent.** S19-01 ([#1193](https://github.com/Jake-Robins-Studios/provenencia/pull/1193)) split `EvidenceGraphModel` by concern with no behavior change and its tests reading the new paths: copy its `git mv`-then-edit order and its one commit per move. `UnpromoteFlow` in `Features/Catalog/Unpromote/` is a model two features host (the graph and the Person page): copy its home under `Features/Catalog/`.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | Home: `macos/App/Features/Catalog/ObservationEntry/` *(new)*, a product concept beside `Unpromote/` and `Connect/` | Two features host it; `macos-client-patterns.md` puts cross-feature product concepts in `Features/Catalog/` | `Features/CitationComposer/` — the card would depend on the feature S19-16 strips |
| D-2 | Rules are methods on value types that take the vocabulary (`ObservationRowValues`, `ObservationBridgeDraft`, `ObservationBridgePair`, `ObservationVocabulary`); `ObservationEntryModel` holds only the vocabulary read, term warming and the writes | Pure rules test without a session; each host keeps its own draft state | Rules on the model — every rule test would need a `WorkspaceSession` |
| D-3 | `ObservationEntryModel` is a `@MainActor final class`, not `@Observable`: it stores nothing but `store`, `session`, `userID`, `graphID` | Its reads are the session's observed handles, so a view reading `vocabulary` still updates | A struct — the context and later the card controller share one instance |
| D-4 | A save is two calls: a pure `observation(vocabulary:)` / `write(vocabulary:)` that returns `Result<…, ObservationEntryRefusal>`, then the model's write with a resolved `citationID` | The composer creates its Citation (`ensuredCitationID`) only after the draft passes, as today; the card always has one | One `save` taking a Citation provider closure — hides the order the composer relies on |
| D-5 | `ObservationEntryRefusal.message` returns today's `L10n.CitationComposer` strings; no key moves | Same words, so the dialogs read as before | Moving keys now — churns `Localizable.xcstrings` twice (S19-16 cuts the rest) |
| D-6 | The bridge draft moves (`ObservationBridgeDraft`, fields unchanged, `note` and `origin` kept); `CitationPropertyDraft` stays in the composer | S19-15's sheet holds a bridge draft; the card's property row holds a `PVInlineDraft` (working rule) | Moving `CitationPropertyDraft` — no second host |
| D-7 | The composer keeps thin presenters: `beginBridgeDraft` sets the draft, the origin note and shows the dialog; `swapBridgeEnds` calls `swapEnds()`; `saveBridgeDraft` calls `write` then `addBridge` and keeps the toast and line refresh | Presentation is the composer's until S19-16; no rule stays behind | Moving the presenters — they show composer dialogs |
| D-8 | `used:` defaults to `[]`; the composer passes nothing | The composer's order stays; the card passes its rows' Property ids | Ordering in the card — a second copy of `propertyOptions` |
| D-9 | Every Observation write the composer makes (property add, row update, row delete, role update or add, bridge) and the term write go through the model; `context.applyWrite` stays for Citation writes only | One place for S19-23's patch to land | Leaving `performCommitRole` on the store — a second write path |
| D-10 | The dead pending-connection save in `CitationConnections` is deleted, not routed through the model | It has no caller; routing it keeps dead code alive | — |
| D-11 | The new suite uses a small fixture file of its own (two Subject types, three Properties, the product connect matrix, one role term) | The composer suite's `makeStore` is private and seeds Sources and Artifacts this suite does not need | Sharing it now — edits a suite S19-16 cuts (Out) |

**Rules this plan bends.** None. The working rule "One Observation entry model, not a copy" names `beginBridgeDraft`, `saveBridgeDraft` and `swapBridgeEnds`; their logic leaves and the composer keeps only presentation (D-7), which S19-16 deletes.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `Features/Catalog/ObservationEntry/` *(new)* | folder | `Features/Catalog/Unpromote/` | Same shape; a new concept |
| `ObservationVocabulary` (`git mv` of `CitationComposerVocabulary.swift`) | type | `CitationComposerVocabulary` | Renamed: the card hosts it |
| `ObservationVocabulary.Subject` | type | `CitationComposerModel.GraphSubjectOption` | Moved out of the composer model, fields unchanged |
| `ObservationVocabulary.propertyOptions(forSubjectID:capabilities:used:)` and `(forSubjectID:keeping:capabilities:used:)` | func | the same two without `used` | Extended (D-8); `keeping` still appends the held Property last |
| `ObservationVocabulary.term(id:property:)` | func | `CitationComposerAuthoring.storedTerm` (private) | Moved; `groups` and `resolve` both call it |
| `DerivedValueID.observationVocabulary(graphID:)` | case | `.citationComposerVocabulary(graphID:)` | Renamed |
| `ObservationRowValues.swift` *(new file)* | file | `ObservationRowValues` in `CitationObservationRows.swift` | The struct moves; its name already fits |
| `ObservationRowValues.setProperty(_:)`, `setSubject(_:vocabulary:capabilities:)`, `isComplete(vocabulary:)`, `observation(vocabulary:)` | func | `applyObservationProperty`, the keep rule in `applyObservationSubject`, `propertyValuesComplete`, `ObservationRow.asDraft` | Moved onto the values they read |
| `ObservationValueInput` (`git mv` of `CitationObservationValue.swift`) | type | `CitationObservationValue` | Renamed |
| `ObservationEntryRefusal` *(new)* | enum | the `String?` errors of `asDraft` and `saveBridgeDraft` | A typed result the card can test against; cases `missingProperty`, `value(String)`, `refusedPair`, `termNotChosen`; `message: String` |
| `ObservationBridgePair.swift` *(new file)*: `ObservationBridgePair` with `static func resolve(endA:endB:termID:vocabulary:)` and `canSave(termID:)`; `ObservationReadyBridge` | types | `CitationPair`, `CitationReadyBridge`, `resolvePair`, `bridgeReady` | Moved and renamed; `readyBridge` and `termProperty` move as private helpers |
| `ObservationBridgeDraft.swift` *(new file)*: `ObservationBridgeDraft` with `init(endA:endB:termID:origin:)` (baselines set), `swapEnds()`, `write(vocabulary:) -> Result<ObservationBridgeWrite, ObservationEntryRefusal>`; `ObservationBridgeOrigin`; `ObservationBridgeWrite { fromSubjectID, toSubjectID, bridgeTypeKey, observations, ready }` | types | `CitationBridgeDraft`, `CitationBridgeOrigin`, the checks in `saveBridgeDraft`, `edgeDrafts` | Moved; `write` takes the ends directly, not a `ConnectionRow` |
| `ObservationEntryModel.swift` *(new)*: `init(store:session:userID:graphID:)`, `vocabulary`, `warmTerms()`, `warmTerms(for:)`, `addObservations(_:citationID:) -> [CatalogObservation]`, `updateObservation(_:depictionInput:) -> CatalogObservation`, `deleteObservation(id:)`, `addBridge(_:citationID:) -> (bridge: CatalogSubject, observations: [CatalogObservation])`, `addTerm(propertyID:label:) -> CatalogPropertyTerm` | class | `CitationComposerContext.vocabulary`, `warmTermHandles`, the five store calls | Their one home; each write is `async throws` and calls `session.apply(effects)` |
| `CitationComposerContext.observationEntry` | property | `vocabulary` on the context | The context makes one model in `init`; children reach writes through it |
| `macos/ProvenenciaTests/ObservationEntryFixtures.swift` *(new)*, `ObservationEntryModelTests.swift` *(new)* | test helper, tests | `CitationComposerModelTests.makeStore` | D-11 |

**Builds on.** `session.derived` for the per-graph vocabulary (unchanged inputs); `CatalogConnectRule.match` and `ConnectEndpointBinding.bind`; `BridgeKindDescriptor` wording; the S19-01 split pattern.
**Deletes.** `CitationComposerVocabulary.swift`, `CitationObservationValue.swift` (moved); `CitationComposerContext.vocabulary`, `termPropertyIDs`, `termKeys`, `termsKey`; `CitationComposerModel.warmTermHandles`, `warmTerms(for:)`, `GraphSubjectOption`; `propertyValuesComplete`, `bridgeReady`, `addObservation` in `+Authoring`; `ObservationRow.asDraft`; `CitationComposerAuthoring.resolvePair`, `readyBridge`, `termProperty`, `storedTerm`; `CitationConnections.edgeDrafts`, `saveConnection`, `performSave`, `markPendingSaved`, `discard`; `CitationPair`, `CitationReadyBridge`, `CitationBridgeDraft`, `CitationBridgeOrigin` (renamed).
**Next adds.** S19-08: the card controller makes an `ObservationEntryModel`, calls `warmTerms()`, reads `propertyOptions(…used:)` and saves `PVInlineDraft<ObservationRowValues>` through `observation(vocabulary:)` and `addObservations`. S19-10: `updateObservation`. S19-13: `deleteObservation`. S19-15: `ObservationBridgeDraft` and `addBridge`. S19-16: deletes the presenters, `CitationPropertyDraft`, `subjectComboOptions` and the "new subject" prefix the vocabulary still reads. S19-23: patches the graph inside the model's writes.

### Reach

None — no new path into existing code; the composer reaches the same store calls through the model.

### Scale

At the map's Scale (110 Subjects, about 30 Properties per type): the vocabulary is still built once per change of its inputs and now shared by key with any later host of the same graph. `propertyOptions` adds one set lookup per Property. Writes, effects and reloads are unchanged.

### Edges

- **Assumptions.** `resolve` and `write` read only the vocabulary and the ends; T-6 and T-7 run them with no composer. `write`'s Observations equal `edgeDrafts`' for the same ends (T-7 checks the participation case the composer test `pendingConnectionOnNewAndExisting` counts as 3).
- **Neighbors.** `used` holding every offered Property gives today's order; holding a Property the type does not offer changes nothing; the held Property of `keeping:` stays last whether used or not (T-1).
- **Removed inputs.** A Property id missing from the vocabulary → `.missingProperty` (T-4); a Subject missing from it → `resolve` gives `.incomplete`, `write` gives `.refusedPair`, as today (T-6).
- **Real data.** None — no seeded table drives a new rule.
- **Untrusted size.** None — no new list from data the app did not write.

### Schema

None — no catalog change.

### Go core

None — Swift only.

### FFI

None —

### macOS

None — no view changes. Every call site that changes is in the composer's model, context and children (Steps).

### Strings

None — no key is added, removed or moved (D-5).

## 7. Steps

Check command for Swift: `xcodebuild test -project macos/Provenencia.xcodeproj -scheme Provenencia -destination 'platform=macOS'` with `-only-testing:ProvenenciaTests/<Suite>`. "The composer suites" are `CitationComposerModelTests`, `CitationAuthoringNavigationTests`, `CitationComposerDepictionTests`, `BridgeKindDescriptorTests`.

**STEP-1 — The vocabulary moves**
Files: `CitationComposerVocabulary.swift` → `Features/Catalog/ObservationEntry/ObservationVocabulary.swift` *(new)*, `CitationComposerModel.swift`, `WorkspaceSession+Derived.swift`, `CitationComposerContext.swift`, every file `rg -w 'CitationComposerVocabulary|GraphSubjectOption|citationComposerVocabulary'` lists. Skill: `add-swift-test`.
Do: `git mv`, then rename per Codebase fit and move `storedTerm` in as `term(id:property:)`. Add `used:` (D-8): unused Properties first, each group by today's label sort. Create `ObservationEntryFixtures.swift` and `ObservationEntryModelTests.swift` with T-1.
Check: T-1 and the composer suites pass; `rg -w 'CitationComposerVocabulary|GraphSubjectOption|citationComposerVocabulary' macos` finds nothing.

**STEP-2 — Row values and the property rules**
Files: `CitationObservationRows.swift`, `ObservationEntry/ObservationRowValues.swift` *(new)*, `CitationObservationValue.swift` → `ObservationEntry/ObservationValueInput.swift` *(new)*, `CitationComposerModel+Authoring.swift`, `CitationComposerModelTests.swift` (`negativeIsOfferedByGoRule`).
Do: move `ObservationRowValues`; add the four methods of Codebase fit and `ObservationEntryRefusal`. `applyObservationSubject` keeps its new-subject prefix check and calls `setSubject`; `applyObservationProperty` calls `setProperty`; `authoringCanConfirm` and `editCanConfirm` call `isComplete`; `savePropertyDraft`, `asCatalogObservation` and `performCommit` call `observation(vocabulary:)` and set `refusal.message`. Delete `asDraft` and `propertyValuesComplete`; `negativeIsOfferedByGoRule` calls `row.values.observation(vocabulary:)`. Add T-2 to T-4.
Check: T-2 to T-4 and the composer suites pass.

**STEP-3 — The bridge rules**
Files: `CitationComposerAuthoring.swift`, `ObservationEntry/ObservationBridgePair.swift` *(new)*, `ObservationEntry/ObservationBridgeDraft.swift` *(new)*, `CitationComposerModel+Authoring.swift`, `CitationComposerModel.swift` (`leaveDraftDetail`), `CitationComposerAuthoringBox.swift`, `CitationConnections.swift`, `BridgeComposerWording.swift`, the tests that name the old types.
Do: move and rename per Codebase fit. `write(vocabulary:)` does `saveBridgeDraft`'s checks in their order (resolve → `.refusedPair`; term needed and empty → `.termNotChosen`; bindings or a Property key missing → `.refusedPair`) and builds the Observations as `edgeDrafts` did. `beginBridgeDraft` and `swapBridgeEnds` become D-7's presenters. Delete `edgeDrafts` and the dead path (D-10). Add T-5 to T-7.
Check: T-5 to T-7 and the composer suites pass; `rg -w 'resolvePair|CitationPair|CitationReadyBridge|CitationBridgeDraft|CitationBridgeOrigin|edgeDrafts|saveConnection' macos` finds nothing.

**STEP-4 — The model and its writes**
Files: `ObservationEntry/ObservationEntryModel.swift` *(new)*, `CitationComposerContext.swift`, `CitationComposerModel.swift`, `CitationComposerModel+Authoring.swift`, `CitationObservationRows.swift`, `CitationConnections.swift`.
Do: move the derived read and its key helpers from the context, and `warmTermHandles` / `warmTerms(for:)` from the composer, into the model. The context makes `observationEntry` in `init`; `CitationComposerModel.vocabulary` reads `context.observationEntry.vocabulary`. Route the five store calls (D-9): `addObservation`, `performCommit`, `performDelete`, `performCommitRole`, `saveBridgeDraft` and `confirmCustomTerm` call the model and keep their own error handling and follow-up. Add T-8 to T-10.
Check: T-8 to T-10 and the composer suites pass; `rg 'store\.(addObservationsToCitation|updateObservation|deleteObservation|createCitedBridge|createPropertyTerm)' macos/App/Features` lists only `ObservationEntryModel.swift`.

**STEP-5 — Docs**
Files: `docs/macos-client-patterns.md` (the `Features/Catalog/` row's examples gain `ObservationEntryModel`), `completed.md`, `deployment-plan.md` (map row), this plan (status).
Do: per the Definition of done.
Check: links resolve; `python3 scripts/check-guidance-names.py` passes.

Commits: one per step. Subjects say what changed in one sentence ending in a period, like "Move the Observation vocabulary out of the composer so the card can host it."

## 8. Tests

T-1 to T-10 are in `macos/ProvenenciaTests/ObservationEntryModelTests.swift` *(new)*, on the fixture of D-11.

| ID | Layer | Test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `unusedPropertiesComeFirst` | AC-1.1's two calls; `keeping:` Can read with `used` {Can read} → Can read last | AC-1.1, D-8 |
| T-2 | Swift | `propertyAndSubjectChangesKeepWhatStillFits` | `setProperty` to the same id keeps the value, to another clears it; `setSubject` Person → Event drops Occupation and its value, Person → Person keeps both | D-2 |
| T-3 | Swift | `aRowBecomesAnObservationOrSaysWhyNot` | AC-1.2; AC-1.3's two cases; a negative boolean on a non-negatable Property → positive | AC-1.2, AC-1.3 |
| T-4 | Swift | `aRowIsCompleteOnlyWithItsValue` | Can read with `valueBoolean` nil → false, true → true; Occupation "" → false, "Farmer" → true | D-2 |
| T-5 | Swift | `swappingEndsKeepsTheBaseline` | ends A, B → `swapEnds()` → B, A; `holdsLeave` true; swap again → false | D-7 |
| T-6 | Swift | `aPairResolvesOrIsRefused` | AC-1.5; Person + Event → `.ready` with role `termProperty`; an unknown end → `.incomplete` | AC-1.5 |
| T-7 | Swift | `aBridgeDraftWritesItsEdges` | AC-1.4's two cases; the three Observations' Property ids and `valueSubjectID`s | AC-1.4 |
| T-8 | Swift | `observationWritesGoThroughTheStore` | `addObservations`, `updateObservation`, `deleteObservation` → `recordedCalls` hold `addObservationsToCitation citationID=cit-1 observations=1`, `updateObservation id=…`, `deleteObservation id=…` | AC-1.6 |
| T-9 | Swift | `aBridgeWriteCarriesItsCitation` | `addBridge` with T-7's write → `createCitedBridge citationID=cit-1 observations=3` | AC-1.6 |
| T-10 | Swift | `aNewTermIsInTheVocabularyWhenAddTermReturns` | `addTerm(propertyID: role, label: "Godparent")` → `vocabulary.termsByPropertyID[role]` contains it | AC-1.6 |
| T-11 | Swift | the composer suites (STEP intro), existing | Every test, with only the renames of Codebase fit and STEP-2's one call → pass | AC-2.1 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `CitationComposerModelTests` (custom term, bridge save, edit save).

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh --quick prints check-pr: PASS (quick) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints check-pr: PASS (go-perf runs when the branch changes `api/`, `core/` (`core/version.go` aside), `go.mod`, `go.sum`, or the go-perf scripts (`scripts/check-pr.sh`, `scripts/perf-report.py`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together): the next patch over main
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to spike-N/design/archive/ and spike-N/design/README.md updated (if gated) — not gated
- [ ] Domain doc updated if a rule in docs/*.md changed: docs/macos-client-patterns.md folder table (STEP-5)
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

On a project with a Source whose graph has a Person and an Event and one Artifact:

1. Open the composer from the Person's Add property. Pick Occupation, type "Farmer", Add. The line is listed under the Person and the dialog reopens on the Person (AC-2.2).
2. Pick Can read; Add stays disabled until Yes or No is chosen (AC-2.2).
3. Pick the Event as Subject with Occupation chosen: the Property clears (AC-2.2).
4. Switch to a bridge, Person and Event; Add is disabled with no role. Add term "Godparent" in the role combo: it is selected. Swap the ends, swap back, Add: the toast names the bridge and the line is under both ends (AC-2.2).
5. Edit the Occupation line to "Miller" and save; delete it after its confirm (AC-2.2).

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| S19-23 lands first and has changed the composer's write sites | Its patch goes into the model's writes; redo §4's rows for those sites |
| A rename misses a call site that compiles through a type alias | The STEP checks' `rg` lines |
| The composer suites depend on a private helper that moved | Tests read the new public names; no test is deleted |

**Stop and report if:**

- A composer test fails for a reason other than a renamed name, and the fix would change what the dialog does.
- `write(vocabulary:)` gives different Observations from `edgeDrafts` for any pair the composer tests save.
- A sixth composer call site writes an Observation or a term that §4 does not list.
- S19-23 has landed and its patch lives outside the five write sites §4 names.

## 12. Open questions

None.

## 13. PR

**Title:** S19-05 — One Observation entry model
**Body:** objective in one sentence; what shipped against US-1 and US-2; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-19/prs/S19-05-observation-entry-model.md`.
