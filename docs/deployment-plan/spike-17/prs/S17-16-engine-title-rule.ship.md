# Ship log — S17-16 Engine-owned title rule

**Plan:** [`S17-16-engine-title-rule.md`](S17-16-engine-title-rule.md) · **Branch:** `s17-16-engine-title-rule` · **PR:** #1080
**State:** ready

## Round 0 — implement
Local head `db02cd611` (not pushed, no PR). Gate (implementer's run): FAIL `xcode-test`, 2551 tests, 79 issues (1 known); every other check PASS.

**Stopped on:** "`PersonDetailContent` or `PlaceDetailContent` loads with `detail.summary` nil for a person or place in any existing test."
- `PersonDetailTests.swift:451` `headerFallsBackNameLabelRef`: fixture passes `summary: nil`, expects `.name("James Robins")` from the name field; D-8/D-9 now give the ref.
- `PlaceDetailTests.swift:64` `keptNamesAreAllListedAndAWeakSpellingStaysInTheSheet`: no `placeSummary`, expects `.name("Toronto")` from the toponym field.
- Options: give both fixtures a summary carrying the name and `titleSource` (STEP-6 shape, expected text unchanged), or change D-9.

Remaining `xcode-test` failures (~75), reported as STEP-6 fixture work not yet done: `PromoteFlowTests`, `ProvenanceSheetTests`, `PersonTimelineContentTests`, `EventDetailTests` (121, 515), `PersonFamilyContentTests`, `PersonFamilyLayoutTests`, `PVPersonCardTests`, `PersonDetailTests` (495–803); plus 2 issues in the new T-10 `PromoteModelTests.anchorTitlesThroughTheSummary`.

Deviations reported:
1. `PersonTitleDisplayTests.emptyNameFallsBackToLabelThenRef` renamed `labelThenRefWhenTheEngineSendsNoName`; the empty-name case now expects the ref (D-4, D-7). `PlaceTitleDisplayTests` rewritten against `CatalogPlaceSummary` / `CatalogChainedPlace` (`PlaceTitleParts` deleted). Fixture labels `" Unknown father "` → `"Unknown father"` (D-7 draws untrimmed); expected text unchanged. Borderline against the first stop condition.
2. `FakeStore.listSubjectMemberships` keeps a seeded membership summary; composes a person one only when none is seeded (T-10 needs it for places).
3. `EvidenceGraphRows` gets one `.touchedHandles` refresh on the key instead of three `followsInputs` entries.

Not done: remaining fixtures, push, draft PR, the landed docs commit.

**User answer (2026-12-01):** give both fixtures a summary; D-9 stands. The label-trim fixture inputs (deviation 1) are accepted. Finish round 0.

### Fix plan 0 (finish round 0)
**F-1 — Detail fixtures carry a summary** (stop condition)
Files: `macos/ProvenenciaTests/PersonDetailTests.swift`, `macos/ProvenenciaTests/PlaceDetailTests.swift`.
Do: `headerFallsBackNameLabelRef` and `keptNamesAreAllListedAndAWeakSpellingStaysInTheSheet` get a summary carrying the name and `titleSource` as data (STEP-6 shape). Expected text never changes. Any other person/place detail fixture with a nil summary that expects a name gets the same.
Check: both tests pass.

**F-2 — Remaining STEP-6 fixtures**
Files: the test files listed under Round 0 above.
Do: STEP-6 as planned: summary rows get `titleSource` as data; expected text never changes. Any test that cannot pass that way is a stop.
Check: they pass.

**F-3 — T-10 `PromoteModelTests.anchorTitlesThroughTheSummary`**
Do: find why its 2 issues fail; fix the test or the code to match D-* as planned.
Check: it passes.

**F-4 — Finish round 0**
Do: the rest of implement-pr round 0: `scripts/check-pr.sh` PASS, push, draft PR, the landed docs commit, report.

## Round 0 — finish (Fix plan 0)
Head `24ec6d614` (pushed, draft #1080). Gate PASS (orchestrator run against `5a501384a`). F-1–F-4 done. Report deviations: F-3 was a test bug (proposal lacked rows a, p); `CatalogQueryRegistryTests.invalidationsComeFromRegistrySpecs` now expects `[.evidenceGraphs, .touchedHandles]` (D-12); preview data gets `titleSource`; `PromoteFlowTests` label-rule alternative's entity label set to "Working title" to match its `.label` source, expected title unchanged.

## Round 1 — review
Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers, base `5a501384a`, head `24ec6d614`, 86 files). SEC+PRF: no findings.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-1, CON-1 | MNT, CON | major (MNT blocker, CON minor) | Search's missing-summary fallback is `SourceRef`, not D-5's `Choose(false, h.label)`; `matchText`'s default is dead | Fix now → F-1 | verified: `handles.go` matchers set `source = SourceRef` before lookup and always overwrite `matchText`'s default. Unreachable today (merged/gone heads skipped), but code this PR adds misses D-5. Fixed the D-5 way (zero `Source` = no row); MNT's `Summaries.Row` in `matchText` is D-5's rejected alternative, not taken |
| MNT-2 | MNT | major | `firstName` guards a blank toponym the composer never produces; three spellings of a place's first name | Fix now → F-2 | verified: `Names` set only from `toponyms` (`compose.go:1403`, `placevote.go:81,129,143`), which trims and drops blanks. Plan Edges/T-2 assumed a blank entry could exist; it cannot. Small, agreed by correctness, reversible |
| MNT-3 | MNT | minor | Graph key copies `followsInputs`' handles refresh by hand | Fix now → F-3 | verified `CatalogQueryRegistry.swift:274` = `CatalogQueryRefresh.swift:132`. D-12 asks for that one refresh: name it once, `followsInputs` and the key both use it |
| MNT-4 | MNT | minor | Fixtures copy the rule→source mapping in Swift; one drops `.label` | Fix now → F-4 | verified `PersonTimelinePreviewData.swift:144`, `EventDetailTests.swift:108`; outside D-16's one approved copy |
| MNT-6 | MNT | nit | "summary → source, nil when ref" in `PVDeleteImpact` and `EvidenceSubjectCard` | Fix now → F-5 | same-pass cleanup: both copies added by this PR |
| UX-1 | UX | minor | Translator comments on `openHandlePage` / `openHandleAccessibility` describe the old footer | Fix now → F-6 | verified `L10n.swift:1814–1843`; stale comment in a file this PR changes |
| UX-2 | UX | minor | Long event/place titles truncate in the one-line card footer with no hover tooltip | Follow-up | canvas-wide hover-tooltip question; ask the user where it goes |

Nits (logged): `UX-3 · PVDeleteImpact.swift:87 · comma-joined titles read ambiguously when a title holds a comma` · `MNT-5 · EvidenceCardView.swift:559-564 · var italic + switch → one-line if case` · `MNT-7 · deleteimpact/projectors.go:352-355 · comment that it is the handle-only spelling of titleOrRef` · `CON-2 · PVDeleteImpactTests.swift cascadeLinesTitleHandles · expected text is raw English; build it with L10n.DeleteImpact.deletesHandles`

### Fix plan 1
**F-1 — Search keeps D-5's label fallback when a summary is missing** (from MNT-1, CON-1)
Files: `core/database/searchindex/handles.go`, `searchindex_test.go`.
Failing test first: `TestMatchTextLabelTitlesWhenSummaryMissing` — `matchText(handleHead{id:"p", kind: vocabkey.Place, label:"the mill"}, []byte("p"), handleValues{}, conclusionsummaries.NewSummaries(nil,nil,nil))` → title "the mill".
Do: each `matcherByKind` entry returns its row's `TitleSource()` only when the summary is found, else the zero `conclusiontitle.Source` (""); delete the three `source = conclusiontitle.SourceRef` lines. `matchText` keeps `Choose(false, h.label)` when the matcher returns "". Update the `matcherByKind` doc comment to say so. Do not add a second summary lookup in `matchText` (D-5).
Check: the test passes; `grep -n "SourceRef" core/database/searchindex/handles.go` prints nothing.

**F-2 — A place is named when it has a toponym** (from MNT-2)
Files: `core/database/conclusionsummaries/conclusionsummaries.go`, its test, wherever `placeTitle` lives.
Do: `PlaceSummary`/`ChainedPlace.TitleSource` use `len(Names) > 0` through one shared helper; `placeTitle` returns `Names[0]`; delete `firstName`. Replace T-2's `["  ", "Leeds"]` case (and `TestPlaceTitleSkipsBlankNames`) with a test that composing a place whose toponyms include a blank value yields `Names` without it and titles by the first non-blank toponym. Update the plan-side Landed note's deviations line (the plan's Edges assumed a blank entry; the composer drops them).
Check: `grep -rn "firstName" core/database/conclusionsummaries` prints nothing; tests pass.

**F-3 — One handles refresh for page values** (from MNT-3)
Files: `macos/App/Features/Workspace/Session/CatalogQueryRefresh.swift`, `CatalogQueryRegistry.swift`.
Do: add `static func followsInputHandles<Value: CatalogPageValue>(_: Value.Type) -> CatalogQueryRefresh` (the `.touchedHandles` line of `followsInputs`); `followsInputs` calls it for its first entry; the `evidenceGraph` key uses `CatalogQueryRefresh.followsInputHandles(EvidenceGraphRows.self)`.
Check: `CatalogQueryRegistryTests` passes unchanged.

**F-4 — Fixtures pass the title source as a literal** (from MNT-4)
Files: `macos/App/Features/Conclusions/PersonTimelinePreviewData.swift`, `macos/ProvenenciaTests/EventDetailTests.swift`.
Do: the preview uses `.name`. The `EventDetailTests` helper takes `titleSource:` defaulting to `.name`; the ref-rule cases pass `.ref`. No `title.rule ==` mapping left in Swift fixtures.
Check: `grep -rn "rule == .ref ? .ref" macos` prints nothing; tests pass with expected text unchanged.

**F-5 — One stored-title helper** (from MNT-6)
Files: `macos/App/Features/Conclusions/ConclusionSummaryDisplay.swift` (now in `Platform` if moved), `PVDeleteImpact.swift`, `EvidenceSubjectCard.swift`.
Do: one `ConclusionSummaryDisplay` helper returning the drawn title when the source is name or label, nil when ref; both callers use it.
Check: tests pass.

**F-6 — Translator comments match the footer** (from UX-1)
Files: `macos/App/Platform/L10n.swift`, `macos/App/Resources/Localizable.xcstrings`.
Do: comments only, keys and values unchanged. `openHandlePage.*`: "Membership row text beside the handle ref when the handle is titled by its ref". `openHandleAccessibility.*`: "argument is the handle's title and ref (e.g. John Smith, PER-7KD45), or the ref alone".
Check: `scripts/check-pr.sh` PASS (localizable).

## Round 1 — fix
Head `6f94ab605`. Gate PASS (orchestrator run). F-1–F-6 done. F-1 failed first (`title "", want the mill`). F-2: blank toponyms cannot be cited (`observations.invalid`), so `TestPlaceTitleSkipsBlankNames` became `TestPlaceNamesAreTrimmedBeforeTitling` (cites `"  Leeds "` → `Names == ["Leeds"]`, source name); shared `placeTitleSource`; Landed note updated (plan Assumptions line and D-3 wording left as written). F-4: no `EventDetailTests` caller needs `.ref`. F-5: `ConclusionSummaryDisplay.namedTitle(_:orders:)`.
Minors read by the orchestrator: UX-1 Resolved (comments in `6f94ab605`); MNT-3, MNT-4, MNT-6 go with MNT's round 2.

## Round 2 — review
Reviewers: CON, MNT (Fix-now majors MNT-1/CON-1, MNT-2). Scope `24ec6d614...6f94ab605`.
Both reviewers: MNT-1/CON-1 Resolved, MNT-2 Resolved; MNT also confirms MNT-3, MNT-4, MNT-6 Resolved. No new findings.

## Result
`origin/main` merged (`14e8d1d9d`, docs only). Gate PASS · CI see PR · open: none · follow-ups: UX-2 → `docs/ideas/evidence-entry-on-cards.md` §3b Footer (user, 2026-12-01) · to user: —

## Cost
Plan: 5,275 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 368k |
| 0 | implementer (Fix plan 0) | sonnet | 162k |
| 1 | CON | opus | 149k |
| 1 | MNT | opus | 131k |
| 1 | UX | opus | 81k |
| 1 | SEC+PRF | opus | 89k |
| 1 | implementer (Fix plan 1) | sonnet | 104k |
| 2 | CON | opus | 36k |
| 2 | MNT | opus | 47k |
| | **Total** | | **1,467k** |
