# Ship log — S19-05 One Observation entry model

**Plan:** [`S19-05-observation-entry-model.md`](S19-05-observation-entry-model.md) · **Branch:** `s19-05-observation-entry-model` · **PR:** #1210
**State:** ready

## Round 0 — implement
Head `6741dff16`. Lint PASS. Report deviations: version 0.76.1 (next patch over main's 0.76.0; plan said 0.75.8 or next patch); `ObservationEntryRefusal` in its own file, conforms to `Error`; `warmTerms()` also queries and waits on the Properties read; confirm checks use `ObservationBridgePair.resolve(...).canSave(termID:)` in place of `bridgeReady`; test vocabulary holds Age unbound to any type; T-10 sets `nextWriteEffects` to name the `propertyTerms` read; step-2 and step-3 commits don't compile alone (`ObservationEntryRefusal: Error` lands in step 4); `docs/ideas/properties-and-terms.md:26` rename rides in the step-1 commit; pre-existing async-await macro warning at `SourcesPointerTests.swift:89` (untouched file).

## Round 1 — review
Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers: UX on `macos/App/Features/Catalog/ObservationEntry/**`; PRF on `ObservationEntryModel.swift`, `CitationComposerModel.swift`, `WorkspaceSession+Derived.swift`).
Gate (beside review): PASS (no perf) at `6741dff16`.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-1, CON-2 | MNT, CON | major | `CitationComposerContext.connectRulesKey` has no caller after the vocabulary read moved | Fix now → F-1 | verified: `rg connectRulesKey macos/App` shows the context's copy at `CitationComposerContext.swift:48` with no reader |
| PRF-1 | PRF | minor | Composer's `subjectOptions` rebuilt and re-localized on every body pass; was cached in `session.derived` at base | Fix now → F-2 | verified: `CitationComposerModel.swift:421-428` is a computed property; base built it inside `CitationComposerVocabulary.make`. A regression this PR adds, so the composer freeze does not cover it |
| MNT-2 | MNT | minor | `performCommit` checks the row twice and keeps unreachable failure branches | Fix now → F-3 | verified: `CitationObservationRows.swift:160-172` |
| MNT-3 | MNT | minor | §8 test Properties and the Person/Event vocabulary are declared twice; S19-08 needs them shared (D-11) | Fix now → F-4 | same-pass cleanup: this PR adds both copies |
| CON-1 | CON | minor | AC-1.7 "applies the write's effects" tested only for `addTerm` | Fix now → F-5 | verified: T-8/T-9 assert only `recordedCalls` |
| CON-3 | CON | minor | Step-2 and step-3 commits do not compile (`ObservationEntryRefusal: Error` arrives in step 4) | Fix now → F-6 (note only) | Rewriting pushed history needs a rebase across later commits that touch the same line; record it in the plan's Landed note instead |

Nits (logged): `MNT-4 · ObservationEntryModel.swift:11-12 · make store and session private unless a host needs them` · `MNT-5 · CitationComposerModel+Authoring.swift:455-475 · comment that the second resolvePair is wording-only`

### Fix plan 1

**F-1 — Delete the dead context key** (from MNT-1, CON-2)
Files: `macos/App/Features/CitationComposer/CitationComposerContext.swift`.
Do: delete `var connectRulesKey` (line 48). Leave `fieldsKey`/`fieldsSnapshot`, which the composer still reads.
Check: `rg -n 'connectRulesKey' macos/App/Features/CitationComposer/CitationComposerContext.swift` prints nothing; scripts/lint.sh PASS.

**F-2 — Cache the composer's subject menu again** (from PRF-1)
Files: `macos/App/Features/Workspace/Session/WorkspaceSession+Derived.swift`, `macos/App/Features/CitationComposer/CitationComposerModel.swift`.
Do: add a composer-owned `DerivedValueID` case, `.citationSubjectOptions(graphID:)`, and build `subjectOptions` through `session.derived` with inputs `.derived(.observationVocabulary(graphID:))` and `.key(fieldsKey)`, the same shape as `ObservationEntryModel.vocabulary` (`ObservationEntryModel.swift:38-58`). Read `context.observationEntry.vocabulary` first so its derived value exists before the menu depends on it. `ObservationVocabulary` stays free of composer rows. The menu's contents and order do not change.
Check: the composer suites (`CitationComposerModelTests`, `CitationAuthoringNavigationTests`) pass through `scripts/test.sh`; scripts/lint.sh PASS.

**F-3 — One row check in `performCommit`** (from MNT-2)
Files: `macos/App/Features/CitationComposer/CitationObservationRows.swift`.
Do: guard `persistedID`/`persistedRef`, then call `row.values.updated(id:ref:property:vocabulary:)` once before `ensureCitationID` (D-4 order kept) and show `refusal.message` on failure; set `citationID` on the result and write. Drop the discarded `observation(...)` call and the unreachable `updateError`/`observationSaveFailed` branches. Use `ObservationEntryRefusal.missingProperty.message` for the missing-Property case if it gives the same string as `missingPropertyError`; otherwise keep the existing string. `asCatalogObservation` stays only for the depiction test (STEP-2).
Check: `CitationComposerModelTests` row-edit tests pass; scripts/lint.sh PASS.

**F-4 — One §8 test vocabulary** (from MNT-3)
Files: `macos/ProvenenciaTests/ObservationEntryFixtures.swift`, `macos/ProvenenciaTests/ObservationEntryModelTests.swift`.
Do: move the §8 Properties (Name, Occupation, Can read, person and event edges, Role), the `term-witness` term, the `property(...)` builder and a Person/Event `observationVocabulary(personProperties:connectRules:)` preset into `ObservationEntryFixtures.swift`, internal (not private). Have `observationEntryStore` and the suite read them. Leave `CitationComposerModelTests.swift`'s own builder alone (S19-16 Out line).
Check: `rg -n '"prop-name"' macos/ProvenenciaTests/ObservationEntry*.swift` prints only lines in `ObservationEntryFixtures.swift`; `ObservationEntryModelTests` pass.

**F-5 — Test each write applies its effects** (from CON-1)
Files: `macos/ProvenenciaTests/ObservationEntryModelTests.swift`.
Failing test first: delete `session.apply(...)` from one write locally, see the new assertion fail, restore.
Do: in T-8 and T-9 reuse T-10's mechanism: warm the terms, add a term straight to `store.propertyTermsByProperty["prop-role"]`, set `store.nextWriteEffects` to name the `.propertyTerms` read for `prop-role`, call the write, and `#expect` the term shows in `model.vocabulary.termsByPropertyID["prop-role"]`. Once each for `addObservations`, `updateObservation`, `deleteObservation` and `addBridge`.
Check: `ObservationEntryModelTests` pass; scripts/lint.sh PASS.

**F-6 — Note the unbuildable commits** (from CON-3)
Files: `docs/deployment-plan/spike-19/prs/S19-05-observation-entry-model.md` (Landed note).
Do: add one line: the step-2 and step-3 commits do not build alone; `ObservationEntryRefusal: Error` lands in the step-4 commit. Do not rewrite history.
Check: scripts/lint.sh PASS (plan-docs).

## Round 1 — fix
Head `5fe69c9b5`. Lint PASS. F-1 to F-6 done; F-4 and F-5 share one commit (same test file). F-5 red check run by removing `session.apply` from `addBridge` only. F-3 used `ObservationEntryRefusal.missingProperty.message` for the missing-persisted-id case, leaving `L10n.CitationComposer.observationSaveFailed` with no reader.

## Round 2 — review
Gate (beside review): PASS (no perf) at `5fe69c9b5`. Reviewers: MNT (MNT-1 was the only Fix-now major).
Resolved by orchestrator read: PRF-1 (F-2: `subjectOptions` through `session.derived(.citationSubjectOptions(graphID:))`), MNT-2 (F-3, but see MNT-7), MNT-3 (F-4), CON-1 (F-5), CON-3 (F-6, Landed note).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-1 | MNT | major | Dead context key | Resolved | `5fab8622b`; reviewer confirmed |
| MNT-6, MNT-7 | MNT | nit → minor | F-3 shows the missing-Property message for a missing persisted id, which on base showed `observationSaveFailed`; that string is now dead | Fix now → F-7 | small, agreed (plan: dialogs read as on `main`), reversible; restoring the base wording also gives the string its reader back |

Nits (logged): `MNT-8 · ObservationEntryModelTests.swift:13-25 · pass-through aliases over the shared fixtures` · `MNT-9 · ObservationEntryFixtures.swift:36 · rename the free function property(...) to something specific`

### Fix plan 2

**F-7 — The missing-id case keeps its base wording** (from MNT-6, MNT-7)
Files: `macos/App/Features/CitationComposer/CitationObservationRows.swift`.
Do: in `performCommit`, the `persistedID`/`persistedRef` guard shows `L10n.string(L10n.CitationComposer.observationSaveFailed)`, as base did when `asCatalogObservation` returned nil. Leave the missing-Property line at :157 as it is.
Check: `rg -n observationSaveFailed macos/App/Features` prints the line in `CitationObservationRows.swift`; scripts/lint.sh PASS.

## Round 2 — fix
Head `ba78dba01`. Lint PASS. F-7 done; resolved by orchestrator read (`CitationObservationRows.swift:161`).

## Result
Full gate PASS at `ba78dba01` (perf SKIP: only `core/version.go` under `core/`); `origin/main` had not moved. Open: none · follow-ups: none · to user: —

## Cost
Plan: 4,366 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 248k |
| 1 | CON | opus | 123k |
| 1 | MNT | opus | 110k |
| 1 | UX | opus | 89k |
| 1 | SEC+PRF | opus | 74k |
| 1 fix | implementer | sonnet | 99k |
| 2 | MNT | opus | 49k |
| 2 fix | implementer | sonnet | 67k |
| | **Total** | | **859k** |
