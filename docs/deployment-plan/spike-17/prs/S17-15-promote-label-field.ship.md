# Ship log — S17-15 Working label on Promote

**Plan:** [`S17-15-promote-label-field.md`](S17-15-promote-label-field.md) · **Branch:** `s17-15-promote-label-field` · **PR:** #1158
**State:** ready

## Round 0 — implement
Head `d312bcaa8`. Gate PASS (orchestrator run). Report deviations: `PVInlineDraft.textDiffers` made `nonisolated` (flow struct is off the main actor; only edit outside the plan's file list, in the Landed note); `titlesFromStored` test helper calls `FromVocabulary`; two test-only fix commits after first Xcode runs; `promotealign` budget tests not timed against a baseline (the >10% slowdown stop condition is unchecked — handed to SEC+PRF).

## Round 1 — review
Reviewers: CON, MNT, UX, SEC+PRF. Skipped: none.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-1 | MNT | major | `readNaming` hand-keeps the title-Property list beside `vocabkey.kindFacts` | Fix now → F-1 | verified: `grapheventtitles.go:143` switch lists the four title Properties plus `event_type`; this PR added `organization_name` to it (same-pass cleanup: entry added to a hand-rolled list); `"event_name"` literal also at `:265` |
| MNT-2 | MNT | minor | Handler `Want`, `refTitledHandles` and the test each build "handles a row can end on" | Fix now → F-2 | verified: `promote_align.go:72-77` and `titledbyref.go:61-64` repeat the loop; same-pass cleanup (this PR added the copy) |
| CON-1 | CON | minor | AC-2.1 "a ref-titled alternative is flagged" has no test | Fix now → F-3 | verified: `TestTitledByRefRows` only checks fixed rows |
| MNT-3 | MNT | minor | `readNaming` trims with `strings.TrimSpace` beside `conclusiontitle.Label` | Fix now → F-4 | verified `grapheventtitles.go:151`; file changed by this PR |
| MNT-5 | MNT | minor | `FromStored` exported with no production caller outside `FromVocabulary` | Fix now → F-4 | verified by grep: only `FromVocabulary` and two tests |
| MNT-4 | MNT | minor | `bareOnNewSource` copies `namedPersonOnNewSource`'s setup | Fix now → F-5 | test helper this PR adds; second copy |
| UX-1 | UX | minor | "· no …" note after the ref can truncate at Regular width with no tooltip | Fix now → F-6 | small, agreed (precedent `SourcePageArtifactRow.swift` `.help`), reversible |

SEC+PRF: no findings. Budget stop condition (plan §11, ">10% slower"): cleared structurally — this PR adds only `titledbyref.go` to `promotealign` and is called from the handler, not from `Propose`, which the budget tests time. Both reviewers' full-package timeouts ran under contention with other test jobs; the gate's go-test passed (208s).

Nits (logged): `CON-2 · PromoteModelTests.swift:998 · use L10n.Promote.unsavedDecisions(count: 1), not the raw string` · `CON-3 · promote.go:920 · entity.Label == "" vs conclusiontitle.Label(...) == ""` · `MNT-6 · PromoteFlow.swift:257 · hasUnsavedDecisions vs Row.hasUnsavedWork naming` · `MNT-7 · compose.go:153 · comment why Names(len>0, "")` · `MNT-8 · promote.go:140 · repeat normalization after SetLabel` · `UX-2 · PromoteView.swift:301-310 · field appearing is not announced (matches board, AC-1.5)`

### Fix plan 1

**F-1 — Build the admitted naming keys from the kind registry** (from MNT-1)
Files: `core/vocabkey/vocabkey.go`, `core/database/grapheventtitles/grapheventtitles.go`, their tests.
Failing test first: a `vocabkey` test that `IsTitleProperty(TitleProperty(k))` is true for every `PrimaryKinds()` kind and false for `event_type` and an unknown key.
Do: add `vocabkey.IsTitleProperty(key string) bool` that walks `kindFacts`. In `readNaming`, admit a key when it is `vocabkey.PropertyEventType` or `IsTitleProperty(key)`; drop the hand list. Replace the `"event_name"` literal with `vocabkey.PropertyEventName` in `readNaming` and in `assemble` (`:265`). Correct the plan's "Next adds" line in its Landed note (a later kind needs its `kindFacts` row; nothing in `grapheventtitles`).
Check: `git grep -n '"event_name"' core/database/grapheventtitles` prints nothing; `TestNamedSubjects` and the new test pass; scripts/check-pr.sh PASS.

**F-2 — One `graphalign.Row.HandleIDs()`** (from MNT-2)
Files: `core/graphalign/types.go`, `api/ffi/handlers/promote_align.go`, `core/database/promotealign/titledbyref.go`, `core/database/promotealign/titledbyref_test.go`.
Failing test first: `TestRowHandleIDs` in `core/graphalign` — placed handle, start handle and each alternative, in that order.
Do: add `func (r Row) HandleIDs() [][]byte` (HandleID, Start().HandleID, each alternative's HandleID; no dedupe — callers already dedupe). Handler `Want`, `refTitledHandles` and the test's `Want` loop iterate it.
Check: `grep -rn "range r.Alternatives" api/ffi/handlers/promote_align.go core/database/promotealign/titledbyref*.go` prints nothing; scripts/check-pr.sh PASS.

**F-3 — Test a ref-titled alternative** (from CON-1)
Files: `core/database/promotealign/titledbyref_test.go`.
Failing test first: none (coverage of working code). Write the case, confirm it fails if `HandleIDs()` drops alternatives (temporarily), then restore.
Do: add a `TestTitledByRefRows` case with an unfixed nameless row whose proposal holds a ref-titled handle as its start or an alternative; assert the handle is in `Handles`.
Check: test passes; scripts/check-pr.sh PASS.

**F-4 — `readNaming` trims through `conclusiontitle.Label`; unexport `FromStored`** (from MNT-3, MNT-5)
Files: `core/database/grapheventtitles/grapheventtitles.go`, `grapheventtitles_test.go`.
Do: `text: conclusiontitle.Label(o.Text)`. Rename `FromStored` → `fromStored`; the two tests at `:204` and `:234` call `FromVocabulary(eg, graphcache.Vocabulary{})` (check a zero `Vocabulary` gives empty maps; if it panics, keep the export and report it).
Check: `git grep -n "FromStored(" core api` prints only `grapheventtitles.go`; scripts/check-pr.sh PASS.

**F-5 — One Source-and-Subject test helper** (from MNT-4)
Files: `api/ffi/handlers/promote_align_test.go`.
Do: `namedPersonOnNewSource` calls `bareOnNewSource`, then cites the name and sex.
Check: `TestProposeSendsTitledByRef` and `TestApplyPromoteGraphAlignment` pass; scripts/check-pr.sh PASS.

**F-6 — Tooltip on the ref line when the field is offered** (from UX-1)
Files: `macos/App/Features/Promote/PromoteView.swift`.
Do: in `refLine`, when `row.offersLabel`, add `.help(L10n.string(row.kind.descriptor.copy.promoteLabelPrompt))`, following `SourcePageArtifactRow.swift`'s `.help`.
Check: scripts/check-pr.sh PASS.

## Round 1 — fix
Head `65e9f02ad`. Gate PASS (orchestrator run). F-1 to F-6 done. Deviations: F-3 is its own test (`TestTitledByRefRowsAlternative`, a sex-only child offered as an alternative); `HandleIDs()` order is placed, start, alternatives (a set, so no behavior change); F-5 retitles the test Source "Register bare"; first fix commit `af2b61976` lacks the Co-Authored-By trailer (pushed, not amended).

## Round 2 — review
Reviewers: MNT (only lens with a Fix-now major). MNT-1 **Resolved**: `readNaming` admits `PropertyEventType` or `vocabkey.IsTitleProperty`, which walks `kindFacts`; admitted set unchanged. No new findings.
Minors read by the orchestrator: MNT-2 **Resolved** (`Row.HandleIDs()` used by handler `Want`, `refTitledHandles`, tests; the remaining `range r.Alternatives` at `promote_align.go:113` builds the proto, not a copy) · MNT-3 **Resolved** · MNT-4 **Resolved** · MNT-5 **Resolved** (`fromStored`) · CON-1 **Resolved** (`TestTitledByRefRowsAlternative`, shown to fail with alternatives dropped) · UX-1 **Resolved** (`.help` on `refLine` when `offersLabel`).

## Result
Gate PASS at `65e9f02ad` · `origin/main` unchanged since the branch was cut · open: none · follow-ups: none · to user: —

## User round 1 — quick fix
Batch: USR-1 (user, 2026-12-05). Path chosen by the user: quick fix.

| ID | Note | Decision |
| --- | --- | --- |
| USR-1 | Events always get a generated title, so the field almost never showed on an event row. Offer it unless the event has a researched name (`event_name`) or a research label, like the other three kinds | Fixed in `c4b1369ea` (code, tests first: `TestNamedSubjects` typed-event case, `TestTitledByRefRowsEvent`; event copy now "no name") and `f8596dd75` (working rule renamed "Promote's label prompt reads the title Property"; plan D-2, D-3, AC-1.8, AC-2.2, copy row; `working-labels.md`; `promote-graph-alignment.md`). Proto fields keep their `titled_by_ref` names |

Gate PASS at `f8596dd75`.

## User round 2 — quick fix
Batch: USR-2 (user, 2026-12-05). Path chosen by the user: quick fix, no review.

| ID | Note | Decision |
| --- | --- | --- |
| USR-2 | Column header reads "Research label (optional)" | Fixed in `a2e4a9354`: new key `promote.column.researchLabelOptional` for the header; the help icon keeps "Research label" as its spoken name |

Gate PASS at `a2e4a9354`.

## User round 3 — quick fix
Batch: USR-3 (user, 2026-12-05). Path chosen by the user: quick fix.

| ID | Note | Decision |
| --- | --- | --- |
| USR-3 | New research label tooltip copy, given verbatim | Fixed in `480e3fcd3` (`promote.researchLabel.help`) |

Gate PASS at `480e3fcd3`.

## Cost
Plan: 5,058 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 304k |
| 1 | CON | opus | 131k |
| 1 | MNT | opus | 96k |
| 1 | UX | opus | 72k |
| 1 | SEC+PRF | opus | 78k |
| 1 | implementer (fix) | sonnet | 104k |
| 2 | MNT | opus | 39k |
| | **Total** | | **824k** |
| U1 | orchestrator (quick fix) | — | — |
| U2 | orchestrator (quick fix) | — | — |
| U3 | orchestrator (quick fix) | — | — |
