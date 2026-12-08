# S19-05 — One Observation entry model

**Status:** Landed in #1210 (2026-12-08)
**Spike / slice:** Spike 19 · Slice 1 — Foundations
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: a refactor; the composer's dialogs draw what they draw today)
**Board:** —
**Depends on:** —
**Blocks:** S19-08 (and through it S19-10, S19-13, S19-15)
**Branch:** `s19-05-observation-entry-model`
**Version bump:** patch — a behavior-preserving rework of a shipped feature, as S19-01 ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/macos-client.mdc`, `.cursor/rules/swift-tests.mdc`
**Context:** [feature "One Observation entry model"](../evidence-entry-on-cards.md#one-observation-entry-model), [feature §3 "The row's key flow"](../evidence-entry-on-cards.md#the-rows-key-flow) (step 1, unused first); working rules: "One Observation entry model, not a copy", "Refactor before building", "The open row's draft is a `PVInlineDraft`", "An Observation write patches its graph"
**Planned:** 2026-12-08 against `main` @ `7c87c08`
**Landed:** differences from the plan. The version is 0.76.1, the next patch over `main` (0.76.0). `ObservationEntryRefusal` has its own file. `ObservationEntryModel.warmTerms()` also queries and waits for the Properties read it derives the term-valued Properties from, so a host needs no separate warm of it. `CitationBridgeDraft.values` and `ObservationBridgePair.canSave(termID:)` replace `bridgeReady` in `authoringCanConfirm` and `editCanConfirm`. The test vocabulary holds Age (integer) but binds it to no type, so the Person's lists are the three-Property lists AC-1.1 gives; T-2 is `propertyAndSubjectChangesKeepWhatStillFits`. The step-2 and step-3 commits do not build alone: `ObservationEntryRefusal: Error` lands in the step-4 commit.
**Review:** [`S19-05-observation-entry-model.review.md`](S19-05-observation-entry-model.review.md) — Fits with changes / Ready with changes, 2 rounds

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

The rules for entering an Observation (which Properties a Subject offers, whether a value is complete, what a row saves or updates to, whether two Subjects can be connected and with which edge Observations) and the Observation and term writes leave the Citation composer for one Observation entry home with no view in it. The composer's New observation dialog, edit sheet, role edit and custom-term dialog use it and behave as before. The card (S19-08) and the Connect sheet (S19-15) use the same home.

**Why now.** S19-08 puts entry on the card. Without this PR the card copies the composer's rules, or hosts a `CitationComposerModel`, which the working rule forbids.

**What stays.** Every dialog, its presentation (`ComposerPresented`), its drafts (`CitationPropertyDraft`, `CitationBridgeDraft`), field order, copy, bridge sentence and end titles. The depiction draft (S19-12). The saved-lines column and its Duplicate, Delete and New subject actions (S19-16).

## 2. User stories

**US-1.** As the card (S19-08), the inline row edit (S19-10) or the Connect sheet (S19-15), I use `ObservationEntryModel` and the entry value types, so that I offer, check and save an Observation by the composer's own rules with no copy of them.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | A Person whose type binds Name, Occupation and Can read; `propertyOptions(forSubjectID:capabilities:used:)` with `used` = {Name} | Can read, Occupation, Name. With `used` empty: Can read, Name, Occupation (today's order) |
| AC-1.2 | `ObservationRowValues` with the Person, Occupation and text "Farmer" → `observation(property:vocabulary:)` | `.success`: a positive draft of that Subject, Property and text |
| AC-1.3 | The same with an empty Subject; with integer text "abc" on an integer Property; a Property id the vocabulary lacks → `observation(vocabulary:)` | `.failure(.subjectRequired)`; `.failure(.value(.invalidInteger))`; `.failure(.missingProperty)` |
| AC-1.4 | `ObservationRowValues(saved:)` of a saved Occupation "Farmer", text changed to "Miller" → `updated(id:ref:property:vocabulary:)` | A `CatalogObservation` with the saved id and ref, text "Miller", the Property's key, label and value type |
| AC-1.5 | `ObservationBridgeValues` Person → Event, `termID` empty → `write(vocabulary:)` | `.failure(.termNotChosen)`. With `term-witness`: `.success` with `bridgeTypeKey` "participation" and three Observations (person edge, event edge, role) |
| AC-1.6 | Ends Person and the same Person; ends of a refused type pair; an end not on the graph | `ObservationBridgePair.resolve` → `.refused(.sameSubject)`, `.refused(.typePair(from:to:))`, `.incomplete`; `write` → `.failure(.refusedPair)` each time |
| AC-1.7 | `ObservationEntryModel.addObservations`, `updateObservation`, `deleteObservation`, `addBridge`, `addTerm` | Each calls its one store method with the project dir and user id and applies the write's effects; `addTerm`'s term is in `vocabulary.termsByPropertyID` when it returns |

**US-2.** As a researcher, when I use the composer's New observation dialog, its edit sheet, Connect, a saved bridge's role or Add term, they behave as before.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | The composer suites (STEP intro) | Pass with only the renames of Codebase fit and STEP-2's one call change |
| AC-2.2 | The manual check (§10) | Each step reads as it does on `main` |

## 3. Scope

| In | Covered by |
| --- | --- |
| Vocabulary moves and is renamed; the unused-first order; the New subject menu rows move to the composer | STEP-1, AC-1.1 |
| Row values: the property, completeness, save-draft, load and update rules; the typed refusal | STEP-2, AC-1.2 to AC-1.4 |
| Bridge pair and bridge write rules; the dead pending-connection save | STEP-3, AC-1.5, AC-1.6 |
| `ObservationEntryModel`: the vocabulary read, term warming, five Observation and term writes; the composer writes Observations and terms only through it | STEP-4, AC-1.7 |
| The composer behaves as before | every step, AC-2.1, AC-2.2 |

| Out | Home |
| --- | --- |
| Any card UI or the card making the model | S19-08 |
| The depiction draft (`depictionPageCheck`, `withDepictionInput`, drawing) | S19-12 |
| New subject from the dialog, Duplicate, the saved-lines column, `CitationAuthoringNavigation`, `CitationPropertyDraft`, `CitationBridgeDraft` and swap, `CitationPair` / `CitationReadyBridge` presentation, `CitationComposerAuthoring.groups` | S19-16 (removed with the dialog and the column) |
| `ConnectionRow`'s pending state (`isPending`, `canSave`, `termTouched`, `clearSavedKeepingPending`'s filter, `hasTouchedWork`), which no code sets once STEP-3 lands | S19-16 (removes `CitationConnections`) |
| `EvidenceGraphModel+Tools.completeConnectPair`'s own pair check moving onto `ObservationBridgePair.resolve` | S19-15 (the graph has no vocabulary until S19-08) |
| A Property created from the card | Not planned: Properties are made on the Properties page only (user, 2026-12-08) |
| Moving the `L10n.CitationComposer` keys the entry types read | S19-16, when the composer's keys are cut |
| The patch that replaces the graph reload after a write | S19-23 (edits the model's writes if this lands first) |
| `CitationComposerModelTests.termVocabulary` and `makeStore` moving onto the new fixtures | S19-16 (cuts that suite) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Vocabulary | `macos/App/Features/CitationComposer/CitationComposerVocabulary.swift` `CitationComposerVocabulary` | The pure snapshot the card needs, named for the composer; `propertyOptions` sorts by label only; `make` builds the composer's New subject rows from `CitationComposerModel.newSubjectPrefix` |
| Subject option | `CitationComposerModel.swift` `CitationComposerModel.GraphSubjectOption` | A vocabulary type nested in the composer model |
| Derived read | `CitationComposerContext.swift` `vocabulary`, `termPropertyIDs(in:)`, `termKeys(in:)`, `termsKey(propertyID:)`; `WorkspaceSession+Derived.swift` `DerivedValueID.citationComposerVocabulary` | On the composer's context |
| Term warming | `CitationComposerModel.swift` `warmTermHandles` (called in `prepare`, line 487), `warmTerms(for:)`, `termsKey(propertyID:)` | A second derivation of the term-valued Properties, from `vocabulary.propertiesByID` |
| Custom term | `CitationComposerModel.swift` `confirmCustomTerm` | Calls `store.createPropertyTerm`, `session.apply`, `warmTerms(for:)` |
| Property rules | `CitationComposerModel+Authoring.swift` `propertyValuesComplete`, `applyObservationSubject`, `applyObservationProperty` | Rules on `ObservationRowValues` written as composer methods |
| Row values | `CitationObservationRows.swift` `ObservationRowValues`, `ObservationRow.loaded(from:)`, `asDraft`, `asCatalogObservation` | Load, save-draft and update conversions on the column's row type; value failures flattened to `String` |
| Value input | `CitationObservationValue.swift` `CitationObservationValue` (`isDialogValid`, `apply`, `message`, `Failure`) | Pure value checks, named for the dialog |
| Writes | `+Authoring.swift` `addObservation`, `saveBridgeDraft`; `CitationObservationRows.swift` `performCommit`, `performDelete`; `CitationConnections.swift` `performCommitRole` | Call `addObservationsToCitation`, `createCitedBridge`, `updateObservation`, `deleteObservation` and `context.applyWrite`; `performCommitRole` hand-builds a second update literal |
| Bridge rules | `CitationComposerAuthoring.swift` `resolvePair`, `readyBridge`, `termProperty`, `storedTerm`; `CitationPair`, `CitationReadyBridge`; `+Authoring.swift` `bridgeReady` | The rule (match, refuse, term Property) and the dialog's wording built in one function |
| Edge Observations | `CitationConnections.swift` `edgeDrafts(for:vocabulary:)` | Takes a `ConnectionRow`; `saveBridgeDraft` builds a throwaway pending row to call it |
| Dead path | `CitationConnections.swift` `saveConnection`, `performSave`, `markPendingSaved`, `discard` | No caller |
| Funnel comment | `CitationComposerContext.swift` `applyWrite` | "The one funnel for composer writes" |
| Tests | `macos/ProvenenciaTests/CitationComposerModelTests.swift`, `CitationComposerDepictionTests.swift` (`asCatalogObservation(property:vocabulary: .empty)` at :266), `BridgeKindDescriptorTests.swift` (private `subject`, `vocabulary` builders) | Cover the dialogs end to end; no test calls the rules without a composer |

**Precedent.** S19-01 ([#1193](https://github.com/Jake-Robins-Studios/provenencia/pull/1193)) split `EvidenceGraphModel` by concern with no behavior change: copy its `git mv`-then-edit order. `UnpromoteFlow` in `Features/Catalog/Unpromote/` is a model two features host: copy its home under `Features/Catalog/`. `CitationPropertyDraft` wrapping `ObservationRowValues` is the shape for the bridge side: shared values, host-owned draft.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | Home: `macos/App/Features/Catalog/ObservationEntry/` *(new)*. Nothing in it names a `CitationComposer…` type, `BridgeComposerWording` or a SwiftUI view | Two features host it; S19-16 then deletes composer files without editing shared ones | `Features/CitationComposer/` — the card would depend on the feature S19-16 strips |
| D-2 | Rules are methods on value types that take the vocabulary; `ObservationEntryModel` holds only the vocabulary read, term warming and the writes | Pure rules test without a session; each host keeps its own draft (`PVInlineDraft` on the card, the dialog drafts in the composer) | Rules on the model — every rule test needs a `WorkspaceSession` |
| D-3 | `ObservationEntryModel` is a `@MainActor final class`, not `@Observable`; it stores only `store`, `session`, `userID`, `graphID` | Its reads are the session's observed handles, so a view reading `vocabulary` still updates | A struct — the context and later the card controller share one |
| D-4 | A save is two calls: a pure rule returning `Result<…, ObservationEntryRefusal>`, then the model's write with a resolved `citationID` | The composer creates its Citation (`ensuredCitationID`) only after the draft passes, as today | One `save` taking a Citation provider closure |
| D-5 | `ObservationEntryRefusal.message` returns today's strings (`L10n.CitationComposer` keys and `ObservationValueInput.message(for:)`; `refusedPair` is `refusedPairBody`, as `saveBridgeDraft` shows for every refusal today); no key moves | The dialogs read as before | Moving keys now — churns `Localizable.xcstrings` twice |
| D-6 | The shared pair result is facts only: `.incomplete`, `.refused(ObservationBridgeRefusal)` (`.sameSubject`, `.typePair(from:to:)`), `.ready(rule:termProperty:)`. `CitationComposerAuthoring.resolvePair` stays and words it (`ConnectRefusalCopy` with its own fallback, the titles, sentence and hint) as today | Each host words a refusal; S19-15 passes the graph's fallback and needs no titles or sentence | Moving `CitationReadyBridge` — the shared folder would import `BridgeComposerWording` |
| D-7 | The bridge's shared type is `ObservationBridgeValues { endA, endB, termID }`; `CitationBridgeDraft` keeps its fields, `swapBridgeEnds` and `beginBridgeDraft`, and gains a computed `var values: ObservationBridgeValues` built from `endA`, `endB`, `termID` | Mirrors `CitationPropertyDraft` / `ObservationRowValues`; S19-15 has fixed ends, no swap, no origin | Moving the dialog draft — a second `isSaving` / `error` / baseline beside `PVInlineDraft` |
| D-8 | `used:` defaults to `[]`; the composer passes nothing | The composer's order stays; the card passes its rows' Property ids | Ordering in the card — a second `propertyOptions` |
| D-9 | `updateObservation(_:depictionInput:)`'s `depictionInput` defaults to `nil`. Each model write applies its own effects; its callers drop their `context.applyWrite` for it. `applyWrite` stays for Citation writes | One place for S19-23's patch | Callers applying effects — twice, or forgotten |
| D-10 | The dead pending-connection save is deleted, not routed through the model | It has no caller | — |
| D-11 | `ObservationEntryFixtures.swift` holds a pure vocabulary builder for rule tests and `observationEntryStore()` for model tests; model tests build `WorkspaceSession(projectKey:store:)` as `CitationComposerModelTests.makeModel` does | `BridgeKindDescriptorTests` and the new suite share one builder; S19-08's tests reuse both | Copying the composer suite's private `makeStore` |

**Rules this plan bends.** Working rule "One Observation entry model, not a copy" listed `beginBridgeDraft` and `swapBridgeEnds` among what leaves; D-7 keeps them with the composer's dialog draft. The user agreed (2026-12-08), and the rule was reworded in the planning PR: the bridge rules and writes leave, the composer's dialog drafts stay until S19-16.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `Features/Catalog/ObservationEntry/` *(new)* | folder | `Features/Catalog/Unpromote/` | Same shape; a new concept |
| `ObservationVocabulary` (`git mv` of `CitationComposerVocabulary.swift`) | type | `CitationComposerVocabulary` | Renamed: the card hosts it |
| `ObservationVocabulary.Subject` | type | `CitationComposerModel.GraphSubjectOption` | Moved out of the composer model, fields unchanged |
| `ObservationVocabulary.subjectComboOptions` | property | the same | Keeps only the graph's Subjects (still `PVComboBoxOption` values, as the term options are); `CitationComposerModel.subjectOptions` appends the New subject rows from `fields.placeableTypesInPaletteOrder` |
| `propertyOptions(forSubjectID:capabilities:used:)`, `propertyOptions(forSubjectID:keeping:capabilities:used:)` | func | the same without `used` | Extended (D-8): unused first, each group by today's label sort; `keeping` still appends the held Property last |
| `ObservationVocabulary.term(id:property:)` | func | `CitationComposerAuthoring.storedTerm` | Moved; `groups` and `resolvePair` call it |
| `DerivedValueID.observationVocabulary(graphID:)` | case | `.citationComposerVocabulary(graphID:)` | Renamed |
| `ObservationValueInput` (`git mv` of `CitationObservationValue.swift`) | type | `CitationObservationValue` | Renamed; `isDialogValid` → `isComplete(valueType:fields:)` |
| `ObservationRowValues.swift` *(new file)* | file | `ObservationRowValues` in `CitationObservationRows.swift` | The struct moves |
| `ObservationRowValues.init(saved:)`, `setProperty(_:)`, `setSubject(_:vocabulary:capabilities:)`, `isComplete(vocabulary:)`, `observation(property:vocabulary:)`, `observation(vocabulary:)`, `updated(id:ref:property:vocabulary:)` | func | `ObservationRow.loaded`'s values, `applyObservationProperty`, `applyObservationSubject`'s keep rule, `propertyValuesComplete`, `asDraft`, `asCatalogObservation` | Moved onto the values. `observation(vocabulary:)` looks the Property up (`.missingProperty`) and calls `observation(property:vocabulary:)`; `updated` returns `Result<CatalogObservation, ObservationEntryRefusal>` with `citationID` "" |
| `ObservationEntryRefusal` *(new)* | enum | the `String?` errors of `asDraft` and `saveBridgeDraft` | Cases `missingProperty`, `subjectRequired`, `value(ObservationValueInput.Failure)`, `refusedPair`, `termNotChosen`; `message: String` (D-5) |
| `ObservationBridge.swift` *(new file)*: `ObservationBridgePair` (`static func resolve(endA:endB:vocabulary:)`, `canSave(termID:)`), `ObservationBridgeValues` (`write(vocabulary:)`), `ObservationBridgeWrite { fromSubjectID, toSubjectID, bridgeTypeKey, observations }` | types | `resolvePair`'s rule half, `termProperty`, `bridgeReady`, `saveBridgeDraft`'s checks, `edgeDrafts` | D-6, D-7; also `ObservationBridgeRefusal`. `resolve` checks in today's order: an end empty → `.incomplete`; same id → `.refused(.sameSubject)`; an end not in `subjectsByID` → `.incomplete`; `CatalogConnectRule.match` refuses → `.refused(.typePair(from:to:))` with the two `Subject`s |
| `ObservationEntryModel.swift` *(new)*: `init(store:session:userID:graphID:)`, `vocabulary`, `warmTerms()`, `warmTerms(for:)`, `addObservations(_:citationID:) -> [CatalogObservation]`, `updateObservation(_:depictionInput:) -> CatalogObservation`, `deleteObservation(id:)`, `addBridge(_:citationID:) -> (bridge: CatalogSubject, observations: [CatalogObservation])`, `addTerm(propertyID:label:) -> CatalogPropertyTerm` | class | `CitationComposerContext.vocabulary`, `warmTermHandles`, the store calls in §4 Writes and Custom term | Their one home. `warmTerms` is `async`; writes are `async throws`. One private `termPropertyIDs(in:)` feeds both the derived inputs and `warmTerms()`; the model builds its keys with `CatalogQueryKey.propertiesWorkspace(project:)`, `.connectRules(project:)` and `.propertyTerms(project:propertyId:)` |
| `CitationComposerContext.observationEntry` | property | `vocabulary` on the context | The context makes one model in `init`; children reach writes through it |
| `macos/ProvenenciaTests/ObservationEntryFixtures.swift` *(new)*: `vocabularySubject(_:_:_:)`, `observationVocabulary(subjects:properties:propertiesByTypeID:terms:valueTypeRules:connectRules: = .productMatrix)` (fills `graphSubjects`, `subjectsByID`, `propertiesByID`, `fields.valueTypeRules`), `observationEntryStore(projectDir:graphID:) -> FakeStore` | helper | `BridgeKindDescriptorTests` `subject`, `vocabulary`; `CitationComposerModelTests.makeStore` | The builders move and widen; the store seeds §8's vocabulary and one graph holding the Person and the Event |
| `macos/ProvenenciaTests/ObservationEntryModelTests.swift` *(new)* | tests | — | §8 |

**Builds on.** `session.derived` for the per-graph vocabulary (inputs unchanged); `CatalogConnectRule.match`, `CatalogConnectRule.bridge`, `ConnectEndpointBinding.bind`, `ConnectRefusalCopy`; the S19-01 split.
**Deletes.** `CitationComposerContext.vocabulary`, `termPropertyIDs`, `termKeys`, `termsKey`; `CitationComposerModel.warmTermHandles`, `warmTerms(for:)`, `termsKey(propertyID:)`; `propertyValuesComplete`, `bridgeReady`, `addObservation` in `+Authoring`; `ObservationRow.asDraft`; `CitationComposerAuthoring.termProperty`, `storedTerm`; `CitationConnections.edgeDrafts`, `saveConnection`, `performSave`, `markPendingSaved`, `discard`; both role literals in `performCommitRole`; `BridgeKindDescriptorTests`' private `subject` and `vocabulary`.
**Next adds.** S19-08: the card controller makes an `ObservationEntryModel`, calls `warmTerms()`, reads `propertyOptions(…used:)`, saves `PVInlineDraft<ObservationRowValues>` through `observation(property:vocabulary:)` and `addObservations`, and branches on `ObservationEntryRefusal` for its error mark. S19-10: `init(saved:)`, `updated` and `updateObservation`. S19-13: `deleteObservation`. S19-15: `ObservationBridgePair.resolve` (also under `completeConnectPair`), `ObservationBridgeValues` and `addBridge`. S19-23: the model's writes pass their rows to `session.apply`, which feeds S19-23's declared `.evidenceGraph` patch.

### Reach

None — no new path into existing code; the composer reaches the same store calls through the model.

### Scale

At the map's Scale (110 Subjects, about 30 Properties per type): the vocabulary is built once per change of its inputs, shared by key with any later host of the same graph. `propertyOptions` adds one set lookup per Property. `subjectOptions` appends the placeable types (under 10) to 110 rows per read. Writes, effects and reloads are unchanged.

### Edges

- **Assumptions.** `resolve` and `write` read only the vocabulary and the ends (T-5 to T-7). `write`'s Observations equal `edgeDrafts`' for the same ends (T-7; the composer test `pendingConnectionOnNewAndExisting` counts 3). The composer's `.incomplete` hint keeps today's rule: both ends empty or an unknown end → `pairPickBoth`, one end empty → `pairPickSecond`.
- **Neighbors.** `used` holding every offered Property gives today's order; holding a Property the type does not offer changes nothing; the held Property of `keeping:` stays last whether used or not (T-1).
- **Removed inputs.** A Property id missing from the vocabulary → `.missingProperty` (T-3); a Subject missing from it → `.incomplete`, and `write` → `.refusedPair`, as today (T-5).
- **Real data.** None — no seeded table drives a new rule.
- **Untrusted size.** None — no new list from data the app did not write.

### Schema

None — no catalog change.

### Go core

None — Swift only.

### FFI

None —

### macOS

None — no view changes.

### Strings

None — no key is added, removed or moved (D-5).

## 7. Steps

Check command for Swift: `xcodebuild test -project macos/Provenencia.xcodeproj -scheme Provenencia -destination 'platform=macOS'` with `-only-testing:ProvenenciaTests/<Suite>`. "The composer suites" are `CitationComposerModelTests`, `CitationAuthoringNavigationTests`, `CitationComposerDepictionTests`, `BridgeKindDescriptorTests`.

**STEP-1 — The vocabulary moves**
Files: `CitationComposerVocabulary.swift` → `Features/Catalog/ObservationEntry/ObservationVocabulary.swift` *(new)*, `CitationComposerModel.swift`, `WorkspaceSession+Derived.swift`, `CitationComposerContext.swift`, `BridgeKindDescriptorTests.swift`, every file `rg -w 'CitationComposerVocabulary|GraphSubjectOption|citationComposerVocabulary'` lists. Skill: `add-swift-test`.
Do: `git mv`, then rename per Codebase fit; move `storedTerm` in as `term(id:property:)`; move the New subject rows to `subjectOptions`; add `used:`. Create both test files with T-1, and move `BridgeKindDescriptorTests`' builders into the fixtures.
Check: T-1 and the composer suites pass; `rg -w 'CitationComposerVocabulary|GraphSubjectOption|citationComposerVocabulary' macos` and `rg 'CitationComposer' macos/App/Features/Catalog/ObservationEntry` find nothing but `L10n.CitationComposer`.

**STEP-2 — Row values and the property rules**
Files: `CitationObservationRows.swift`, `ObservationEntry/ObservationRowValues.swift` *(new)*, `CitationObservationValue.swift` → `ObservationEntry/ObservationValueInput.swift` *(new)*, `CitationComposerModel+Authoring.swift`, `CitationComposerModelTests.swift` (`negativeIsOfferedByGoRule`).
Do: move `ObservationRowValues`; add Codebase fit's methods and `ObservationEntryRefusal`. `ObservationRow.loaded` uses `init(saved:)`; `asCatalogObservation(property:vocabulary:)` keeps its signature and calls `updated`, so the depiction test at :266 is unchanged. `applyObservationSubject` keeps its New subject prefix check and calls `setSubject`; `applyObservationProperty` calls `setProperty`; `authoringCanConfirm` and `editCanConfirm` call `isComplete`; `savePropertyDraft` and `performCommit` call `observation(…)` and show `refusal.message`. Delete `asDraft` and `propertyValuesComplete`. `negativeIsOfferedByGoRule` calls `row.values.observation(property:vocabulary:)`. Add T-2 to T-4.
Check: T-2 to T-4 and the composer suites pass.

**STEP-3 — The bridge rules**
Files: `CitationComposerAuthoring.swift`, `ObservationEntry/ObservationBridge.swift` *(new)*, `CitationComposerModel+Authoring.swift`, `CitationConnections.swift`.
Do: add the types of Codebase fit. `resolvePair` calls `ObservationBridgePair.resolve` and builds `CitationReadyBridge` from `.ready` as today; `termProperty` goes. `CitationBridgeDraft` gains `values`. `saveBridgeDraft` calls `draft.values.write(vocabulary:)`, shows `refusal.message`, and reads the toast's sentence from its own `resolvePair`. Delete `edgeDrafts`, `bridgeReady` and the dead path (D-10). Add T-5 to T-7.
Check: T-5 to T-7 and the composer suites pass; `rg -w 'edgeDrafts|saveConnection|bridgeReady' macos` finds nothing.

**STEP-4 — The model and its writes**
Files: `ObservationEntry/ObservationEntryModel.swift` *(new)*, `CitationComposerContext.swift`, `CitationComposerModel.swift`, `CitationComposerModel+Authoring.swift`, `CitationObservationRows.swift`, `CitationConnections.swift`.
Do: move the derived read and the term helpers into the model (one `termPropertyIDs`). The context makes `observationEntry` in `init`; `CitationComposerModel.vocabulary` reads it; `prepare` calls `context.observationEntry.warmTerms()`. Route `savePropertyDraft`, `performCommit`, `performDelete`, `performCommitRole` (both branches build role `ObservationRowValues` with `subjectID` the bridge, `propertyID` the role Property, `valueFields.valueTermID` the term: the update calls `updated` and sets `citationID`, as `performCommit` does; the add calls `observation(property:vocabulary:)` then `addObservations`; effects apply in the model, on the `rowStateError` path too, as today), `saveBridgeDraft` and `confirmCustomTerm` through the model, and delete the `applyWrite` or `session.apply` each made for that write (D-9). Rewrite the `applyWrite` comment to "Citation writes; Observation and term writes apply through `observationEntry`". Add T-8 to T-10.
Check: T-8 to T-10 and the composer suites pass; `rg 'store\.(addObservationsToCitation|updateObservation|deleteObservation|createCitedBridge|createPropertyTerm)' macos/App/Features` lists only `ObservationEntryModel.swift`.

**STEP-5 — Docs and version**
Files: `docs/macos-client-patterns.md` (the `Features/Catalog/` row: "Product concepts several features share, not a screen", with `ObservationEntryModel` and `UnpromoteFlow` among its examples), `docs/ideas/properties-and-terms.md:26` (`ObservationVocabulary.propertyOptions`), `docs/deployment-plan/spike-19/completed.md`, `deployment-plan.md` (map row), this plan (status); `VERSION`, `core/version.go`, `MARKETING_VERSION` → 0.75.8, or the next patch over `main` when the PR opens.
Do: per the Definition of done.
Check: links resolve; `python3 scripts/check-guidance-names.py` passes.

Commits: one per step. Subjects say what changed in one sentence ending in a period, like "Move the Observation vocabulary out of the composer so the card can host it."

## 8. Tests

T-1 to T-7 run on `observationVocabulary(…)`: a Person and an Event type; Name, Occupation (text), Can read (boolean), an integer Property, the person and event edge Properties and Role (term) as the composer suite's `makeStore` defines them, plus Age (`prop-age`, key `age`, integer) bound to Person; `valueTypeRules` with boolean `negatable: false`; `CatalogConnectRule.productMatrix`; Role's term `term-witness`. T-8 to T-10 use `observationEntryStore()`. All are in `ObservationEntryModelTests.swift` *(new)*.

| ID | Layer | Test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `unusedPropertiesComeFirst` | AC-1.1's two calls; `keeping:` Can read with `used` {Can read} → Can read last | AC-1.1, D-8 |
| T-2 | Swift | `propertyAndSubjectChangesKeepWhatStillFits` | `setProperty` to the same id keeps the value, to another clears it; `setSubject` Person → Event drops Occupation and its value, Person → Person keeps both | D-2 |
| T-3 | Swift | `aRowBecomesAnObservationOrSaysWhyNot` | AC-1.2, AC-1.3; a negative Can read → positive | AC-1.2, AC-1.3 |
| T-4 | Swift | `aSavedRowLoadsAndUpdates` | AC-1.4; `isComplete`: Can read nil → false, true → true; Occupation "" → false | AC-1.4, D-2 |
| T-5 | Swift | `aPairResolvesOrIsRefused` | AC-1.6; Person + Event → `.ready` with Role as `termProperty`; a same id not on the graph → `.refused(.sameSubject)` | AC-1.6, D-6 |
| T-6 | Swift | `aBridgeWriteNeedsItsTerm` | AC-1.5's two cases | AC-1.5 |
| T-7 | Swift | `aBridgeWriteCarriesItsEdges` | Person → Event with `term-witness`: the three Observations' Property ids, `valueSubjectID`s and `valueTermID`, `subjectID` "" | AC-1.5 |
| T-8 | Swift | `observationWritesGoThroughTheStore` | `addObservations`, `updateObservation`, `deleteObservation` → `recordedCalls` hold `addObservationsToCitation citationID=cit-1 observations=1`, `updateObservation id=…`, `deleteObservation id=…` | AC-1.7 |
| T-9 | Swift | `aBridgeWriteCarriesItsCitation` | `addBridge` with T-7's write → `createCitedBridge citationID=cit-1 observations=3` | AC-1.7 |
| T-10 | Swift | `aNewTermIsInTheVocabularyWhenAddTermReturns` | `addTerm(propertyID: Role, label: "Godparent")` → `vocabulary.termsByPropertyID[Role]` contains it | AC-1.7 |
| T-11 | Swift | the composer suites, existing | Every test passes, with only the changes AC-2.1 allows | AC-2.1 |

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `CitationComposerModelTests` (custom term, bridge save, role edit, edit save).

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/gate.sh --no-perf prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (go-perf runs when the branch changes `api/`, `core/` (`core/version.go` aside), `go.mod`, `go.sum`, or the perf scripts (`scripts/perf.sh`, `scripts/perf-report.py`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name (`CitationComposerVocabulary`, `GraphSubjectOption`, `CitationObservationValue`, `isDialogValid`, `asDraft`, `edgeDrafts`) across `.agents/`, `.cursor/rules/`, `docs/**/*.md` outside `docs/deployment-plan/` (whose map and feature doc name them as the move's source) and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New — no UI change
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together)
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
3. Pick the Event as Subject with Occupation chosen: the Property clears. The Subject menu still ends with the New subject rows (AC-2.2).
4. Switch to a bridge, Person and Event; Add is disabled with no role. Add term "Godparent" in the role combo: it is selected. Swap the ends, swap back, Add: the toast names the bridge and the line is under both ends (AC-2.2).
5. Edit that bridge's role to Witness and save; edit the Occupation line to "Miller" and save; delete it after its confirm (AC-2.2).

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| S19-23 lands first and has changed the composer's write sites | Its patch goes into the model's writes; redo §4's Writes row |
| Effects now apply inside the model, before `performCommitRole`'s `updateRole` | The role edit in §10 step 5 and the composer suites |

**Stop and report if:**

- A composer test fails for a reason other than AC-2.1's allowed changes, and the fix would change what a dialog does.
- `write(vocabulary:)` gives different Observations from `edgeDrafts` for a pair the composer tests save.
- A composer call site writes an Observation or a term that §4 does not list.
- A type in `Features/Catalog/ObservationEntry/` *(new)* needs a `CitationComposer…` type to compile (`DepictionValueDraft` and `CitationLocatorDraft`, reached through `ObservationValueInput.Fields`, are the known exceptions until S19-12).

## 12. Open questions

None.

## 13. PR

**Title:** S19-05 — One Observation entry model
**Body:** objective in one sentence; what shipped against US-1 and US-2; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-19/prs/S19-05-observation-entry-model.md`.
