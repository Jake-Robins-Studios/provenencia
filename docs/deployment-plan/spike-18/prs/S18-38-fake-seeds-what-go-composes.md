# S18-38 — The fake seeds what Go composes

**Status:** Landed in #1184 (2026-12-06)
**Landed:** The fake's changes are one commit, since the steps edit the same functions. `conclusionDetailLoadsAPersonsNameValuesAndOutcomes` became `conclusionDetailLoadsWhatTheStoreSeeds` (the reconciliation half went, D-13), and T-1 also asserts `conclusionNotFound`'s message. `multiDateField` and `typeField` take the `counts:` their callers mean, and `dateField` states its own. `releaseDuringALoadNeverLandsOnTheNewHandle` sees the released load answer through `heldCatalogProjectDir` (the call holds the session as it reads), since a held call now records before it waits. `getPropertiesWorkspace` and `moveToSource` lost an unneeded `try`. The two Go tests that pin a testdata file Swift reads (`TestSubjectTypePresentationsFile`, `TestListKeysFile`) share one helper, `core/goldenfile` `JSON`, instead of copying its ending (a same-pass cleanup; the plan's Precedent line said to copy). `goPresentationsLoadEveryRow` reads the path constant `GoFixtures.swift` already holds. T-1 also asserts the person events' `dated` flags. Built on `c80606357`, with the §4 rows still true.
**Spike / slice:** Spike 18 · Batch 11 — Boards and the test fake
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: the PR changes the DEBUG-only test fake, its tests, one Go test and its testdata; no view is touched)
**Board:** —
**Depends on:** S17-02 (landed #1085), S17-16 (landed #1080)
**Blocks:** —
**Branch:** `s18-38-fake-seeds-what-go-composes`
**Version bump:** none — `FakeStore` is compiled only under `#if DEBUG`, and the Go change is a test and its testdata; the shipped app does not change ([`docs/versioning.md`](../../../versioning.md); `add-swift-test` "Do not bump `VERSION` for tests-only")
**Skills to load:** [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/swift-tests.mdc`, `.cursor/rules/go-tests.mdc`
**Context:** [audit M28](../app-audit.md#m28--the-test-fake-re-implements-engine-rules), [audit H13](../app-audit.md#h13--a-move-does-not-report-the-citation-boards-it-changes) (the fake's half); working rule "(Batch 11) The fake holds data, not rules"; the map's scope entry for S18-38; bar 20's first clause; the Out rows S18-11, S17-02 and S17-16 sent here
**Planned:** 2026-12-07 against `main` @ `fbc7f44`
**Review:** [`S18-38-fake-seeds-what-go-composes.review.md`](S18-38-fake-seeds-what-go-composes.review.md) — Fits / Ready with changes, 2 rounds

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

`FakeStore` still holds Swift copies of engine rules: it reconciles Person names, ranks values, counts records, orders the Persons list, chooses a summary's title source, composes a move's effects, refuses a Property delete that Observations or terms hold, and invents each subject type's presentation. Nothing ties those copies to Go, so a test can pass against the copy while the engine does something else. This PR deletes the copies. Tests seed the values Go would send, or read a Go-written fixture where they need Go's data. Along the way the four per-Person reads share one seeded read with a typed not-found error, every fake method this PR touches moves to the `FakeStore.script` hook, and the near-copy per-key tests become one test over (key, value).

**Why now.** Batch 11's rule "The fake holds data, not rules"; S17-02 and S17-16 have landed, so the kind presentation and the title rule are final in Go.

**What stays.** The app's behavior. No Go production code changes. Seeded answers stay seeded properties (`seededConclusionSummaries`, `seededConclusionDetails`, `provenanceRecordsReplies`, `deleteImpactByID`, `subjectTypePresentations`, `moveToSourceEffects`). The fake's other delete-impact composers stay (Out).

## 2. User stories

**US-1.** As a contributor, when I test a view of Persons, I seed the rows Go would send, and the fake returns them as given, so no Swift copy of reconciliation can disagree with Go.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | A promoted Person with name Observations; `seededConclusionSummaries[.person]` unset; list Persons | `[]` |
| AC-1.2 | `seededConclusionSummaries[.person] = [b, a]` | The list is `[b, a]`, rows unchanged |
| AC-1.3 | A promoted Person with no `seededConclusionDetails` entry; `getConclusionDetail` | Throws an error whose `engineCode == .conclusionNotFound` |
| AC-1.4 | `getProvenanceRecords(.fields([pair]))` with no `provenanceRecordsReplies` entry | An empty `CatalogProvenanceSheetRead()` |
| AC-1.5 | A membership with `summary == nil`; `listSubjectMemberships` | The membership with `summary == nil` |

**US-2.** As a contributor, when I test the per-Person reads, one seeded read answers each and an unknown id is the typed not-found error.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | `seededPersonClaims["e1"] = [g]`; query `.personClaims(e1)` | `CatalogPersonClaims(groups: [g])`; the same shape for family, events, record links and the detail |
| AC-2.2 | Any of those five reads for `"e9"`, unseeded | Throws `FakeStore.conclusionNotFound` (`engineCode == .conclusionNotFound`) |
| AC-2.3 | `store.script.fail(CoreMethod.getPersonFamily, with: E)` | `getPersonFamily` throws `E` |

**US-3.** As a contributor, a write in the fake returns the effects the test seeded and refuses only what the test scripted.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | `moveToSource` with `moveToSourceEffects` unset | The result's `effects == .empty` |
| AC-3.2 | A user Property held by two Observations; `deleteImpactByID` unset; `getDeleteImpact(kind: "property")` | `allowed: true`, gate `.ok` (the fixture default) |
| AC-3.3 | The same Property; `deleteProperty` | Deletes it; no `properties.in_use` |
| AC-3.4 | A seeded (`origin: provenencia`) Property; `deleteProperty` | Deletes it; no `properties.origin_locked` |

**US-4.** As a contributor, the subject type presentations a test needs come from Go.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-4.1 | Types person and event; `subjectTypePresentations` unset; `getPropertiesWorkspace` | `presentationsByKey` is empty |
| AC-4.2 | `store.subjectTypePresentations = try goSubjectTypePresentations()` | Person is root, placeable, `paletteSort` 0; participation is bridge, not placeable — the values in `subject_type_presentations.json` |
| AC-4.3 | `subjectvocab` changes a type's palette sort; `go test ./api/ffi/handlers` | `TestSubjectTypePresentationsFile` fails and prints the file's new content |

## 3. Scope

| In | Covered by |
| --- | --- |
| `personSummaries()`, `nameField`, `nameKey`, `recordCounts(of:)`, `titleSource(named:label:)`, `conclusionDetail(projectDir:entityID:)` go; the Persons list, the detail, the provenance read and the memberships return only what is seeded | STEP-4, AC-1.1, AC-1.2, AC-1.3, AC-1.4, AC-1.5 |
| `seededRead(_:entityID:)` and `FakeStore.conclusionNotFound`; the thirteen raw `"conclusiondetails.not_found"` strings in the fake and its tests go | STEP-2, AC-2.1, AC-2.2 |
| The per-key load and revalidate tests in `CatalogQueryRegistryTests` become one test each over (key, value) | STEP-2, T-1, T-2 |
| `ReconciledValueDisplayTests.withEngineCounts` goes; its callers pass the counts they mean | STEP-3 |
| `moveToSource` composes no effects | STEP-5, AC-3.1 |
| The fake's Property delete rules go: `deleteProperty`'s origin and in-use refusals, `propertyDeleteImpact`, `observationsHoldingProperty` (S18-11's Out row; user, 2026-12-07) | STEP-6, AC-3.2, AC-3.3, AC-3.4 |
| `syntheticPresentation` goes; `subject_type_presentations.json` written by Go, read by a Swift fixture helper (S17-02's Out row; user, 2026-12-07) | STEP-1, STEP-7, AC-4.1, AC-4.2, AC-4.3 |
| Every fake method this PR changes moves to `FakeStore.script` (D-7) | STEP-2, STEP-4, STEP-5, STEP-6, STEP-7, AC-2.3 |
| Guidance names the new seeds; the fake's remaining rules get an idea entry | STEP-8 |

| Out | Home |
| --- | --- |
| The fake's other delete-impact composers (source, artifact, subject, citation, observation, source type, metadata field), `unpromoteSubject`'s bridge-end rule, `moveToSource`'s Default-graph creation, `workspaceNavCounts`' handle count; `CatalogConnectRule.productMatrix` | [`docs/ideas/swift-test-fixtures.md`](../../../ideas/swift-test-fixtures.md) (STEP-8 adds the section) |
| Coded not-found errors across the rest of the fake | not planned (dropped in the map) |
| Moving fake methods this PR does not change to the hook | when next touched (`swift-tests.mdc`) |
| "The fake composing a delete's effects" (S18-10's Out row) | none needed: no fake write composes effects once STEP-5 lands (`rg -n "CatalogWriteEffects\(\)" macos/App/Platform/FakeStore.swift` finds none) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Persons list | `macos/App/Platform/FakeStore.swift` `listConclusionSummaries` (~2200) | Falls back to `personSummaries()` for `.person`; per-kind `listConclusionSummariesError`, `listConclusionSummariesCalls` |
| Person composer | same file `personSummaries()` (~2226), `titleSource(named:label:)` (~2252), `conclusionDetail` (~2330), `nameField` (~2342), `recordCounts(of:)` (~2433), `lastIfNone` (~2446), `nameKey` (~2452) | Swift copies of `conclusionsummaries`, `conclusiondetails`, `autoreconcile`, `conclusiontitle` |
| Memberships | same file `listSubjectMemberships` (~2175) | Fills a nil `summary` from `personSummaries()` |
| Per-Person reads | same file `listPersonClaims`, `getPersonFamily`, `getPersonRecordLinks`, `listPersonEvents`, `getConclusionDetail` (~2257–2327) | Four copies of seed-or-throw with a raw code; `…Error` vars, `getConclusionDetailHold`, `personRecordLinksDelayNanoseconds`; the detail falls back to the composer |
| Provenance read | same file `getProvenanceRecords` (~1535) | Composes `.fields` owners from `nameField`; `provenanceRecordsHold` waits before recording; `provenanceRecordsError`, `provenanceRecordsCalls` |
| Move | same file `moveToSource` (~1313), `moveToSourceEffects` (~162) | Composes default effects; `moveToSourceError`, `moveToSourceCalls` |
| Property delete | same file `deleteProperty` (~2623), `getDeleteImpact` (~3237) `kind == "property"`, `observationsHoldingProperty` (~3358), `propertyDeleteImpact` (~3362) | Engine refusals and impact in the fake |
| Presentations | same file `getPropertiesWorkspace` (~3155), `syntheticPresentation` (~2740) | Invents role and palette order per key; `getPropertiesWorkspaceCalls`, `getPropertiesWorkspaceError` |
| Hook | `macos/App/Platform/FakeScript.swift` `FakeScript`; `FakeStore.script` `wired` (~248) | Five methods wired |
| Not-found code | `macos/App/Platform/ConclusionVocabulary.swift` `EngineErrorCode.conclusionNotFound`; `FakeStore.sourceNotFound` (~867) | The typed code exists; the fake has a static error only for Sources |
| Previews | `macos/App/Features/Conclusions/PersonDetailNoticePreviews.swift`, `PersonSourcesPreviewData.swift`, `PersonSourcesSection.swift` (~602) | Set `getConclusionDetailError`, `getPersonFamilyError`, `getPersonRecordLinksError`, `personRecordLinksDelayNanoseconds`, `listPersonClaimsError` |
| Go presentation | `api/ffi/handlers/subject_defs.go` `subjectTypePresentationProto`; `core/database/subjectvocab` `AllTypes()` | No fixture file |
| Tests: composer | `CatalogQueryRegistryTests` `personsListLoadsSummariesOfPromotedPersons`, `personsListKeepsAccentVariantsApart`, `conclusionDetailLoadsAPersonsNameValuesAndOutcomes`; `WorkspaceSessionTests` `applyPromoteMergesThePromotedPerson`, `applyTriggerStalesHiddenDetailPagesAndRevalidatesTheVisibleOne`, `promoteRevalidatesOnlyItsPeople`; `EvidenceGraphModelTests.promotedPersonOpensItsPageAndShowsItsName` | Read composed rows, details, records or summaries |
| Tests: per key | `CatalogQueryRegistryTests` `personClaimsLoadThroughTheStore`, `personFamilyLoadsThroughTheStore`, `personRecordLinksLoadThroughTheStore`, `personEventsLoadThroughTheStore`, `personClaimsRevalidateOnTouchedHandle`, `personFamilyRevalidateOnTouchedHandle`, `personEventsRevalidateOnTouchedHandle`, `conclusionDetailOfAnUnknownHandleIsCodedNotFound` | Near-copies; raw not-found strings |
| Tests: counts | `ReconciledValueDisplayTests.withEngineCounts`; callers in `EventDetailTests` (8) and `OrganizationDetailTests` (1) | Call the fake's copy of Go's rule |
| Tests: move | `SourceMoveModelTests.aMoveReturnsItsTargetAndKeepsVisibleKeys` | `s2Page.isStale` rides the default effects |
| Tests: Property delete | `PropertiesModelTests` `propertyUsedOnTwoObservationsShowsInboundNotice`, `unusedTermsShowInboundNotice`, `seededPropertyOriginLockedTrashStillOffered`, `pluginPropertyOriginLockedTrashStillOffered` | Read the fake's impact |
| Tests: presentations | `CitationComposerModelTests.newSubjectOptionsComeFromPlaceableTypes`, `PropertiesModelTests.typesFollowPaletteOrderNotAlphabetical` | Read the synthetic presentation |
| Not-found strings | `PersonDetailTests` (2), `CatalogQueryRegistryTests` (6), `FakeStore` (5 throws, 3 doc comments) | Raw `"conclusiondetails.not_found"` |

**Precedent.** `FakeStore.sourceNotFound` (S18-08, #1096) for the static coded error. `TestListKeysFile` in `core/database/conclusionsummaries/conclusionsummaries_test.go` with `CatalogListMergeTests.listKeyOrderMatchesGo` (Go-written `testdata` read by Swift) for the presentation file: copy its "fails and prints what the file should be" shape. S18-39 (#1103) for moving a method to the hook (`listMetadataFields`). `WorkspaceSessionTests.anEntityKeyFollowsItsOwnIdAndAnyIdUntilLoaded` for one test over keys with a local generic `check`.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | The Persons list reads `seededConclusionSummaries[.person]`, like every other kind; no `seededPersonSummaries` | The per-kind seed exists and the events/places tests already use it | A new Persons-only seed — a second home |
| D-2 | An unseeded read answers what Go answers for "nothing": lists `[]`, a provenance read `CatalogProvenanceSheetRead()`, a membership's `summary` nil, per-Person reads `FakeStore.conclusionNotFound` | Tests that seed nothing keep passing without composition | A precondition failure on a missing seed — breaks tests that read nothing on purpose |
| D-3 | `FakeStore.conclusionNotFound` is a static `Error`, `CoreInvokeError.coded(status: 1, code: "conclusiondetails.not_found", kind: .user, params: [])`; tests compare `engineCode == .conclusionNotFound` or use the static | As `sourceNotFound`; Go's `ErrNotFound` is `KindUser` | A `wire` on `EngineErrorCode` — the code is only built in the fake |
| D-4 | `seededRead(_:entityID:)` is a private generic on `FakeStore`, called inside `withState`; each of the five reads is `script.enter`, then `markCatalogSessionHeld`, then `seededRead` (claims wrap it in `CatalogPersonClaims(groups:)`) | One seed-or-throw | A protocol over the five seeds — no second user |
| D-5 | `ReconciledValueDisplayTests` keeps no counts rule: each caller passes `counts:` with the numbers it means; Go's `TestRecordCounts` owns the rule | No Swift test needs the rule itself | A Go-written counts fixture — no Swift consumer of the rule |
| D-6 | `moveToSourceEffects` becomes non-optional, default `.empty` | Answers stay seeded properties | Keeping the optional with no default — the `??` was the composition |
| D-7 | These methods move to `FakeStore.script` because this PR changes their bodies: `listConclusionSummaries`, `getConclusionDetail`, `listPersonClaims`, `getPersonFamily`, `getPersonRecordLinks`, `listPersonEvents`, `getProvenanceRecords`, `listSubjectMemberships`, `moveToSource`, `deleteProperty`, `getDeleteImpact`, `getPropertiesWorkspace`. Each joins `wired`; their `…Error` vars, `…Calls`, holds and the delay go | `swift-tests.mdc` "An existing method moves to the hook when a PR next touches it" | Leaving them — the rule binds |
| D-8 | Hook arguments, each passed to `enter` and cast back with the same type: `listConclusionSummaries` `(kind: EvidencePrimaryKind, ids: [String]?)`; `moveToSource` `(seed: CatalogSourceMoveSeed, target: String)`; `getDeleteImpact` `(kind: String, id: String)`; `getProvenanceRecords` `CatalogProvenanceRequest`; `getPropertiesWorkspace` `String` (`projectDir`); `listSubjectMemberships` `String` (`graphID`); `deleteProperty` `String` (`propertyID`); the five per-Person reads `String` (`entityID`). Readers: `store.script.calls(CoreMethod.x).map { $0.arguments(as: T.self) }`; a count is `.count`; `listCalls` filters `(kind:ids:)` by `kind` and maps `ids` | The labels the old `…Calls` arrays used | New argument structs — no second user |
| D-9 | A per-kind failure of `listConclusionSummaries` becomes `script.fail(CoreMethod.listConclusionSummaries, …)`, which fails every kind | Its only setters, in `WorkspaceSessionTests` (~1330–1380), read only the Persons list | A per-argument failure in `FakeScript` — no other user; Stop condition if a test needs one kind to fail beside a loading kind |
| D-10 | `deleteProperty` keeps only the "fake holds no such Property" guard (`properties.invalid`); `getDeleteImpact(kind: "property")` answers `deleteImpactByID[id]`, else the shared default (`fixtureContains`: `.ok`, else `.notFound`). A refusal is `script.fail(CoreMethod.deleteProperty, …)` | Origin and in-use refusals are Go's (`deleteimpact` register); the origin lock goes with the in-use check because both live in the same two fake functions (user, 2026-12-07, folded S18-11's row) | Keeping the origin lock — half a rule left |
| D-11 | `subject_type_presentations.json` lives at `api/ffi/handlers/testdata/` *(new)*, written from `subjectvocab.AllTypes()` through `subjectTypePresentationProto`, sorted by `PaletteSort` then key; `TestSubjectTypePresentationsFile` fails on a mismatch and prints the file's new content | The handler owns the wire mapping the app reads; `TestListKeysFile` precedent | `core/database/subjectvocab/testdata` — would skip the mapping the client sees |
| D-12 | `getPropertiesWorkspace` copies `subjectTypePresentations[type.key]` only; a test that needs a palette, a placeable type or a role seeds `try goSubjectTypePresentations()` | Data, not rules; S17-02 made an absent presentation draw neutral | Loading the Go file inside `FakeStore` — the App target must not read repo paths; previews use none |
| D-13 | The composer-only tests go, not re-seeded: `personsListKeepsAccentVariantsApart` and the reconciliation half of `conclusionDetailLoadsAPersonsNameValuesAndOutcomes` (Go's `names_test.go` "accented and plain spellings", `conclusiondetails` tests own them). The other tests in §4's composer row re-seed what they assert | A seeded copy of the answer tests nothing | Seeding them — tautologies |
| D-14 | The per-key tests in §4 become T-1 and T-2, each a local generic `check<Value: Equatable & Sendable>` per key as the precedent does; `personRecordLinksRevalidate` stays (it checks more than the shared shape) | One test per shape (the map's scope entry) | One test for both shapes — load is async, revalidate is not |
| D-15 | `catalogSubjectTypePresentation(_ key: String, sort: Int)` in `CatalogFixtures.swift` stays non-throwing: it starts from Go's row for `key` (loaded once into a private static that calls `preconditionFailure` naming the path when the file cannot be read) and overrides only `paletteSort`; its `role:` argument goes, since every caller passes Go's role for the key | Swift keeps no role → placeable or citation rule; icons and labels come from Go | Explicit `placeable:`/`requiresCitationAtCreate:` arguments — still hand-kept values |

**Rules this plan bends.** None. D-10 and D-12 follow the user's fold-in answer (2026-12-07); `swift-tests.mdc` already forbids the fake's rules they delete.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `FakeStore.conclusionNotFound` *(new)* | static | `FakeStore.sourceNotFound` | Same shape, other code |
| `FakeStore.seededRead(_:entityID:)` *(new)* | func, private | the five seed-or-throw bodies | Replaces them |
| `api/ffi/handlers/testdata/subject_type_presentations.json` *(new)* | testdata | `conclusionsummaries/testdata/list_keys.json` | Another package's data |
| `TestSubjectTypePresentationsFile` *(new)* and `presentationRow` *(new, a private struct with the JSON tags below)* in `api/ffi/handlers/subject_defs_test.go` | Go test | `TestListKeysFile`, `listKeyRow` | Same shape, this package; the proto's own JSON names differ |
| `macos/ProvenenciaTests/GoFixtures.swift` *(new)*: `repoFileURL(_ path: String) -> URL` (the root is `#filePath` with `deletingLastPathComponent()` three times, as `CatalogListMergeTests` does today) and `goSubjectTypePresentations() throws -> [String: CatalogSubjectTypePresentation]` (rethrows the read or decode error; a private `Decodable` row maps to the struct) | test helpers | the private `load()` in `MetadataDraftHostParityTests` and the root chain in `CatalogListMergeTests.listKeyOrderMatchesGo` | Those two move onto `repoFileURL(_:)` in STEP-1, so one way reaches Go-written `testdata` |
| `personKeysLoadWhatTheStoreSeeds` *(new)*, `personKeysFollowTheirOwnHandle` *(new)* in `CatalogQueryRegistryTests` | tests | `anEntityKeyFollowsItsOwnIdAndAnyIdUntilLoaded` | Its shape, these assertions |

JSON row (D-11), the order Swift's `CatalogSubjectTypePresentation` init takes:

```json
{"typeKey": "person", "l10nKey": "subjectType.person", "iconSymbol": "…", "role": "root",
 "placeable": true, "paletteSort": 0, "requiresCitationAtCreate": false, "label": "Person"}
```

The file is `{"types": [row, …]}`, rows sorted by `paletteSort` then `typeKey`; Go marshals with `json.MarshalIndent(_, "", "  ")` plus a trailing newline, and on a mismatch `t.Fatalf` prints that whole text so it can be pasted as the file. The test adds the imports `encoding/json`, `os` and `core/database/subjectvocab`.

**Builds on.** `FakeScript` (S18-39); the seeded-property pattern; Go-written testdata read by Swift (`list_keys.json`).
**Deletes.** In `FakeStore.swift`: `personSummaries()`, `titleSource(named:label:)`, `conclusionDetail(projectDir:entityID:)`, `nameField(memberIDs:sources:)`, `recordCounts(of:)`, `lastIfNone(_:)`, `nameKey(_:)`, `syntheticPresentation(typeKey:)`, `propertyDeleteImpact(projectDir:id:)`, `observationsHoldingProperty(propertyID:)` (`observationImpactGroup` stays: three other kinds call it); vars `listConclusionSummariesError`, `listConclusionSummariesCalls`, `getConclusionDetailError`, `getConclusionDetailHold`, `listPersonClaimsError`, `getPersonFamilyError`, `getPersonRecordLinksError`, `personRecordLinksDelayNanoseconds`, `provenanceRecordsError`, `provenanceRecordsCalls`, `provenanceRecordsHold`, `moveToSourceError`, `moveToSourceCalls`, `getPropertiesWorkspaceCalls`, `getPropertiesWorkspaceError`; the stale doc comments on `seededConclusionSummaries`, `seededConclusionDetails` and the three per-Person seeds. In tests: `ReconciledValueDisplayTests.withEngineCounts`, `CatalogQueryRegistryTests.nameObservation` and `part` when `rg` finds no caller after STEP-4, the tests D-13 and D-14 replace. Any `TextMatch` import or helper only `nameKey` used (`rg -n "TextMatch" macos/App/Platform/FakeStore.swift` after STEP-4).
**Next adds.** The fake's remaining delete-impact composers follow STEP-6's shape (seed `deleteImpactByID`, drop the branch) from the idea entry STEP-8 adds. A new Go-composed reply a test needs reads a `testdata` file through `repoFileURL(_:)`.

### Reach

None — no new path into app code; only the fake's answers change.

### Scale

None — test fake and one Go test; no write, list or loop in the app changes.

### Edges

- **Assumptions.** `FakeScript.enter` records, holds, then throws, before `markCatalogSessionHeld`: a scripted failure no longer marks the session held, and a hold now records before it waits (`add-swift-test`: "recheck counts read while the call is held"). `WorkspaceSessionTests`' provenance tests (~2940–3046) read calls while held; they read `script.calls(CoreMethod.getProvenanceRecords)`, and a count read while held is adjusted to the record-first order (not a Stop).
- **Neighbors.** A read by `entityIDs` still filters the seeded rows in seeded order (`filtered(_:to:)` stays). `setResearchLabel` still edits `seededConclusionDetails[id]?.entity.label` (a seeded value).
- **Removed inputs.** A test that seeded memberships and Observations and read a name now reads `[]` or not-found: each listed in §4 re-seeds (D-13 lists what goes).
- **Real data.** The JSON is the whole of `subjectvocab.AllTypes()` (11 types at the planning base).
- **Untrusted size.** None — all data is written by tests or Go.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `api/ffi/handlers` | `TestSubjectTypePresentationsFile` *(new)*, table of one: builds the rows (D-11), reads `testdata/subject_type_presentations.json`, `t.Fatalf` with the wanted JSON on a read error or a difference |

### FFI

None — no proto or handler change.

### macOS

None — no view. `FakeStore.swift`, `FakeScript` wiring and the three preview files: previews set `script.fail(CoreMethod.x, with: …)`; the record-links loading preview sets `script.hold(CoreMethod.getPersonRecordLinks).isOn = true` and never releases it.

### Strings

None — no copy changes.

## 7. Steps

**STEP-1 — Go writes the presentation file**
Files: `api/ffi/handlers/subject_defs_test.go`, `api/ffi/handlers/testdata/subject_type_presentations.json` *(new)*, `macos/ProvenenciaTests/GoFixtures.swift` *(new)*, `CatalogFixtures.swift`, `MetadataDraftHostParityTests.swift`, `CatalogListMergeTests.swift`, `EvidenceGraphModelTests.swift`, `PromoteModelTests.swift`, `PropertiesModelTests.swift`. Rules: `go-tests.mdc`.
Do: per D-11 and Go core; write the file from the test's own failure output; add `GoFixtures.swift`; move the two existing repo-root lookups onto `repoFileURL(_:)`; D-15, dropping `role:` at every call; T-6, T-7.
Check: the `-only-testing` line (STEP-2) passes for `PropertiesModelTests`, `PromoteModelTests`, `EvidenceGraphModelTests`, `CatalogListMergeTests` and `MetadataDraftHostParityTests`; a test that asserts an icon or label takes Go's value; `CGO_ENABLED=1 go test -tags fts5 ./api/ffi/handlers -run TestSubjectTypePresentationsFile` passes; with one `paletteSort` edited by hand in the file it fails and prints the right content (revert).

**STEP-2 — One seeded read and the typed not-found**
Files: `FakeStore.swift`, `PersonDetailNoticePreviews.swift`, `PersonSourcesPreviewData.swift`, `PersonSourcesSection.swift`, `CatalogQueryRegistryTests.swift`, `PersonDetailTests.swift`, `WorkspaceSessionTests.swift`. Skill: `add-swift-test`.
Do: D-3, D-4; the five per-Person reads join the hook (D-7, D-8), their vars and the delay go and their readers move; replace the raw strings (§4); T-1, T-2 replace the tests D-14 names.
Check: `rg -n '"conclusiondetails.not_found"' macos/App/Platform/FakeStore.swift macos/ProvenenciaTests` shows only the one line inside `conclusionNotFound`; `xcodebuild test -project macos/Provenencia.xcodeproj -scheme Provenencia -destination 'platform=macOS' -only-testing:ProvenenciaTests/<Suite>` passes for each touched suite (Swift checks need the Mac; every later "suite passes" uses this line).

**STEP-3 — Display tests pass their own counts**
Files: `ReconciledValueDisplayTests.swift`, `EventDetailTests.swift`, `OrganizationDetailTests.swift`.
Do: D-5. Before deleting anything, print the counts `withEngineCounts` gives each of the nine calls today (a temporary `print` in a test run, not committed); each call becomes `D.field(…, counts: .init(records: R, sources: S))` with those numbers. `FakeStore.recordCounts(of:)` stays until STEP-4 deletes it.
Check: `rg -n "withEngineCounts|FakeStore.recordCounts" macos` is empty; the three suites pass unchanged in assertions.

**STEP-4 — The Person composer goes**
Files: `FakeStore.swift`, `CatalogQueryRegistryTests.swift`, `WorkspaceSessionTests.swift`, `EvidenceGraphModelTests.swift`, `CatalogSessionStoreTests.swift`.
Do: delete the composer (Deletes); `listConclusionSummaries`, `getConclusionDetail`'s fallback, `getProvenanceRecords` and `listSubjectMemberships` answer only seeds (D-1, D-2) and join the hook (D-7–D-9); re-seed the §4 composer tests and delete what D-13 names. `applyTriggerStales…` seeds, before the first load, both details with an empty name field and a `[.person]` list of the two unnamed Persons `[first, second]`; after the first load and before `session.apply`, it replaces the second detail with one whose name field is `.single` "Jim Robins" and the list with `[second (named Jim Robins), first]` (the merge keeps Go's order as seeded). `promotedPersonOpensItsPage…` sets `membershipBySubject["s-james"]?.summary` as `openHandleReadsTheEngineLocation` does. `listCalls` reads `script.calls`.
Check: `rg -n "personSummaries|nameField|nameKey|recordCounts\(of|titleSource\(named" macos/App/Platform/FakeStore.swift` is empty; T-3; suites pass.

**STEP-5 — A move returns the seeded effects**
Files: `FakeStore.swift`, `SourceMoveModelTests.swift`.
Do: D-6; `moveToSource` joins the hook; `aMoveReturnsItsTargetAndKeepsVisibleKeys` seeds `moveToSourceEffects` with `sourceScopes: ["s1", "s2"]` and `reads: [.init(read: .sourceHoldings, ids: ["s1", "s2"])]`; `fakeStoreRecordsMoveCalls` and the failure test read the hook; T-4.
Check: `SourceMoveModelTests` passes.

**STEP-6 — The Property delete rules go**
Files: `FakeStore.swift`, `PropertiesModelTests.swift`.
Do: D-10; `deleteProperty` and `getDeleteImpact` join the hook. The four §4 Property-delete tests seed `deleteImpactByID[property.id]` with a literal of the report `propertyDeleteImpact` builds for them today (gate, groups' `via`, `kind`, `total`, `listed`); `unusedTermsShowInboundNotice` loses its location line (Go's `deleteimpact` tests own the projector). T-5.
Check: `PropertiesModelTests` passes; `rg -n "properties.in_use|properties.origin_locked" macos/App/Platform/FakeStore.swift` is empty.

**STEP-7 — Presentations come from Go**
Files: `FakeStore.swift`, `CitationComposerModelTests.swift`, `PropertiesModelTests.swift`, `CatalogQueryRegistryTests.swift`, `WorkspaceSessionTests.swift`, any test the suite run names.
Do: D-12; `syntheticPresentation` goes; `getPropertiesWorkspace` joins the hook and its `Calls`/`Error` readers move. The two §4 presentation tests seed `goSubjectTypePresentations()`. Run the whole Swift suite; each test that now fails for a missing presentation seeds `goSubjectTypePresentations()`.
Check: `scripts/check-pr.sh` Swift tests pass.

**STEP-8 — Guidance and the idea entry**
Files: `.cursor/rules/swift-tests.mdc`, `.agents/skills/add-swift-test/SKILL.md`, `docs/ideas/swift-test-fixtures.md`.
Do: `swift-tests.mdc`'s seed list adds `seededConclusionSummaries[.person]`, `provenanceRecordsReplies`, `deleteImpactByID` for Properties, `subjectTypePresentations` from `goSubjectTypePresentations()`, and "an unknown per-Person id throws `FakeStore.conclusionNotFound`". `add-swift-test`'s FakeStore bullet names `repoFileURL(_:)` for reading Go-written `testdata`. The idea file gains "## The fake's remaining engine rules" with the first Out row's items, and a line that `CatalogConnectRule.productMatrix` (the fake's default `connectRules`) moves to a Go-written `testdata` file read through `repoFileURL(_:)`, retiring its regex parity check in `api/ffi/swift_vocabulary_test.go`.
Check: `python3 scripts/check-guidance-names.py` passes.

**STEP-9 — Docs**
Files: `docs/deployment-plan/spike-18/completed.md`, `deployment-plan.md` (map row), this plan.
Do: per the Definition of done; the audit rows are not edited.
Check: `python3 scripts/check-plan-docs.py` on this plan passes.

Commits: one per behavior. The subject is one full imperative sentence ending in a period ("Seed the fake's Persons instead of reconciling them.").

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Swift | `CatalogQueryRegistryTests` `personKeysLoadWhatTheStoreSeeds` *(new)* | For `.personsList`, `.conclusionDetail`, `.personClaims`, `.personFamily`, `.personEvents`, `.personRecordLinks`: seed a value (the fixtures of the tests D-14 replaces), query → `handle.value ==` seed; for each per-entity key the store's read of `"e9"` throws with `engineCode == .conclusionNotFound`; `heldCatalogProjectDir == projectDir` | AC-1.2, AC-2.1, AC-2.2, D-14 |
| T-2 | Swift | same file `personKeysFollowTheirOwnHandle` *(new)* | For each of the five per-entity keys (all built by `.entityPage`): `setQueryValue(empty)` → `revalidatedKeys(handles: ["e1"]) == [key]`, hidden policy `.markStale`, `refreshes.map(\.follows) == [.touchedHandles, .evidenceGraphs, .reads(.sourceRecords), .touchedHandles, .list(.propertyVocabulary)]` | D-14 |
| T-3 | Swift | same file `personReadsComposeNothing` *(new)* | Promoted Person with name Observations, nothing seeded → Persons list `[]`; detail throws `.conclusionNotFound`; `.fields` provenance read → empty; memberships' `summary == nil`; `getPropertiesWorkspace` with types and nothing seeded → `presentationsByKey.isEmpty`; `script.fail(CoreMethod.getPersonFamily, with: E)` → throws `E` | AC-1.1, AC-1.3, AC-1.4, AC-1.5, AC-2.3, AC-4.1 |
| T-4 | Swift | `SourceMoveModelTests` `aMoveComposesNoEffects` *(new)* | `moveToSource` unseeded → `effects == .empty` | AC-3.1, D-6 |
| T-5 | Swift | `PropertiesModelTests` `theFakeHoldsNoPropertyDeleteRule` *(new)* | User Property on two Observations, unseeded → impact `.ok` and `deleteProperty` deletes it; seeded Property → `deleteProperty` deletes it | AC-3.2, AC-3.3, AC-3.4, D-10 |
| T-6 | Swift | `PropertiesModelTests` `goPresentationsLoadEveryRow` *(new)* | `goSubjectTypePresentations()` → its keys are the file's `typeKey`s, and one row (person) equals the struct built field by field from the file's row; `catalogSubjectTypePresentation("person", sort: 9)` equals that row with `paletteSort` 9 | AC-4.2, D-12, D-15 |
| T-7 | Go | `api/ffi/handlers/subject_defs_test.go` `TestSubjectTypePresentationsFile` *(new)* | File equals the rows from `AllTypes()` → pass; differs → fail with the wanted JSON | AC-4.3, D-11 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `WorkspaceSessionTests` (provenance holds, Persons list), `PersonDetailTests`, `CitationComposerModelTests` and `EvidenceGraphModelTests` (presentations).

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left (none expected)
- [ ] Sweep: each deleted name in Deletes `rg`'d by its old, qualified name (`FakeStore.recordCounts`, `withEngineCounts`, `syntheticPresentation`, `getConclusionDetailHold`, `provenanceRecordsHold`, `moveToSourceCalls`, `getPropertiesWorkspaceCalls`) across `.agents/`, `.cursor/rules/`, `docs/*.md` and `macos/` with no hit left; `scripts/check-guidance-names.py` passes
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated (none)
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New (no UI)
- [ ] Version bump: none
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated — none (not gated)
- [ ] Domain doc: none; swift-tests.mdc, add-swift-test and ideas/swift-test-fixtures.md per STEP-8
- [ ] PR description: what shipped, AC evidence, deviations, the STEP-7 list of tests that gained a presentation seed
```

## 10. Manual check

1. `rg -n "func (personSummaries|nameField|nameKey|recordCounts|syntheticPresentation|propertyDeleteImpact)" macos/App/Platform/FakeStore.swift` → nothing.
2. Open each SwiftUI preview in `PersonDetailNoticePreviews.swift` and `PersonSourcesSection.swift` in Xcode: the failure and loading states draw as before.
3. Bar 20's first clause: `FakeStore` has no name reconciliation, record count or list order of its own.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A test passed only through a composed answer and now reads nothing | STEP-4 and STEP-7 run the suite; each failure re-seeds what it asserts |
| A hold now records before waiting | Edges: recheck call counts read while held |
| A scripted failure no longer marks the session held | A test that asserts `heldCatalogProjectDir` after a scripted failure is a Stop condition |

**Stop and report if:**

- A test needs one `EvidencePrimaryKind` to fail while another kind's list loads (D-9).
- A test asserts `heldCatalogProjectDir` after a scripted failure of a method D-7 moves.
- More than 20 tests fail in STEP-7 for a missing presentation (the default is wrong for the suite; report the list).
- A failing test in STEP-4 asserts something only a reconciliation rule can answer and is not in D-13 (name it; do not seed a computed answer you cannot read off the test).
- A §4 row's symbol is not where the row says.

## 12. Open questions

None.

## 13. PR

**Title:** S18-38 — The fake seeds what Go composes
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; the manual check; `Plan: docs/deployment-plan/spike-18/prs/S18-38-fake-seeds-what-go-composes.md`.
