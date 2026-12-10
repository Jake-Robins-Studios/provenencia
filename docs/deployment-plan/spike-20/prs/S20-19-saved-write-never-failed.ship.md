# Ship log — S20-19 A write that saved is never reported as failed

**Plan:** [`S20-19-saved-write-never-failed.md`](S20-19-saved-write-never-failed.md) · **Branch:** `s20-19-saved-write-never-failed` · **PR:** #1225
**State:** ready

## Round 0 — implement
Head `a362b18e9`. lint PASS. Report deviations:
- AC-2.3 and AC-2.4 not done as written: the plan's pairs (membership between two Persons, participation from a Person) return `connect.invalid`, not `connect.refused`, because those pairs are listed rules. Rows replaced with Organization→Place (`organization_membership`) and Place→Organization (`organization_participation`), which return `connect.ErrRefused`. Map's S20-19 entry still names the old pairs.
- T-3's `SetSourceCover` refusal uses a late-failing JPEG (`ErrCoverNotImage`); the unaudited-commit-then-refusal case is in T-1.
- `FakeStore` wires `createSource` into `FakeScript` for T-8.
- `SourceTypePageModel.submit` on `CatalogSavedWithoutRow`: `saveError = nil; formats.revert()`, no `syncDraft()`.
- `saving` evicts `effects.deleted` and applies the hidden policy once (D-6), not `apply(effects)` first as the §6 sketch.
- Test-only `row` accessor in `macos/ProvenenciaTests/CatalogSheetSaveRow.swift`.

## Round 1 — review
Base `4fd2dc643`, head `a362b18e9`. Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers: all RUN).

Gate (beside review): PASS (no perf) at `a362b18e9`.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-1, CON-1 | MNT, CON | blocker | `saving` copies part of `apply` and skips the nav-count recount, so a counted create (`create_source`, `copy_source`) that loses its reply leaves the sidebar count stale | Fix now → F-1 | verified: `WorkspaceSession.swift:540-559` has no `onNavCountsMoved`; `apply` runs it at `:428` |
| SEC-1 | SEC | major | A panic in the reply read after an audited commit still reaches Swift as `internal.unknown`, so the save fails and the draft stays | Fix now → F-2 | verified: `withProjectCatalog` (`catalog.go:53-66`) has no `recover`; `ffi.recovered` maps a panic to `internal.unknown` |
| CON-2, UX-1 | CON, UX | major | A formats Save without its reply runs `formats.revert()` to the pre-save texts; formats are not a session key, so nothing reloads them | Fix now → F-3 (user, 2026-12-10: re-read formats; supersedes D-6 row `SourceTypePageModel.submit`) | verified: `revert()` copies `saved[form]`, which only `formats.saved(reply)` sets; `load()` returns early when `.ready` |
| MNT-2 | MNT | major | The guides say every write goes through `saving`; the code wraps 26 of ~60 write call sites, chosen by Go handler internals | Fix now → F-4 (user, 2026-12-10: wrap every write; supersedes the Out line "Wrapping store calls whose handlers make no read after their commit") | verified: Out line in plan §3 |
| UX-2 | UX | major | Add artifact with a file closes as saved when the create loses its reply, and the file is silently not attached | Fix now → F-5 (small, agreed: a write's failure must be heard; new copy is a call made in review) | verified: `ArtifactSheetModel.swift:295-297` returns true with no notice; the sibling `FileNotAttached` path shows a callout |
| CON-3 | CON | minor | Failure-path model tests assert `.row == nil`, which `.savedWithoutRow` also passes | Fix now → F-6 | `CatalogSheetSaveRow.swift` maps both to nil |
| MNT-3 | MNT | minor | Same three-case `switch` over `CatalogSheetSave` in three dialogs | Fix now → F-7 (same-pass cleanup) | three hunks this PR adds |
| MNT-4 | MNT | minor | `saved_not_read` copy: two keys with the same sentence, three branches | Fix now → F-8 | `L10n.swift` hits |
| MNT-5, CON-4 | MNT, CON | minor | README sentence inserted before "An `AfterCommit` step that panics is the same" | Fix now → F-9 | `core/writes/README.md:13` |
| CON-5 | CON | minor | Map's S20-19 entry still names the refusals the plan got wrong (AC-2.3/2.4) | Fix now → F-9 | map scope entry |
| UX-3 | UX | minor | A file attached without its reply loses the "thumbnail refused" notice | Rejected | the notice is carried only by the reply, which this path does not have by definition; the reloaded page asks for thumbnails again (plan §6 Reach) |

Nits (logged): `MNT-6 · GoStore.swift:2401 · mapWriteEffects only forwards to CatalogWriteEffects(_:)` · `MNT-7 · core/database/listen.go:29-53 · RecordCommit/TakeCommit belong in catalog.go` · `MNT-8 · SourcesModel.swift:509-512 · .savedWithoutRow repeats the success resets; a closeAdd()` · `UX-4 · L10n.swift:1531 · "Saved" toast is .info where other save toasts are .success; check in the manual check`

### Fix plan 1
**F-1 — `saving` uses `apply`'s evict and recount steps** (from MNT-1, CON-1)
Files: `macos/App/Features/Workspace/Session/WorkspaceSession.swift`, `macos/ProvenenciaTests/…/WorkspaceSessionTests.swift`.
Failing test first: `WorkspaceSessionTests.aSaveWhoseRowWasNotReadRecountsTheSidebar` — `saving` that throws `.savedNotRead(effects: CatalogWriteEffects(lists: [.counts]))` makes `onNavCountsMoved` run once (today 0).
Do: one application of a write. Pull `apply`'s evict loop and its `.counts` recount into private helpers (or an `apply` mode for an unread write) that both `apply` and `saving` call; `saving` keeps only its hidden-policy pass over every warmed key and the toast. No step of `apply` copied by hand.
Check: the test passes; existing `apply` tests pass; scripts/lint.sh PASS.

**F-2 — A panic after an audited commit is a saved write** (from SEC-1)
Files: `api/ffi/handlers/catalog.go`, its test (`catalog_session_test.go` / T-1).
Failing test first: a `TestWithProjectCatalogAfterCommit` row where `afterCommitFault` panics after an audited commit: the call returns `*SavedNotReadError` with the commit's effects, and the next call reopens the session. Make the seam able to panic.
Do: in `withProjectCatalog`, keep the `*database.Catalog` `fn` got in a variable outside `catalogsession.Do`, and a deferred `recover` around `Do`: on a panic, `TakeCommit()`; if an audited commit was recorded, log the panic and stack as `ffi.recovered` does and return `&SavedNotReadError{Effects: writeEffectsProto(commit)}`; otherwise re-panic. Recovering outside `Do` lets `runLocked` close the session as it does today.
Check: the row passes; `go test ./api/ffi/...` through `scripts/test.sh`; scripts/lint.sh PASS.

**F-3 — A formats Save without its reply re-reads the formats** (from CON-2, UX-1; user decision supersedes D-6 row `SourceTypePageModel.submit`)
Files: `macos/App/Features/SourceTypes/SourceTypePageModel.swift`, `SourceTypeFormatsModel.swift`, `macos/ProvenenciaTests/…/SourceTypePageModelTests.swift`, `FakeStore` (wire `CoreMethod.updateSourceType` into `FakeScript` as `createSource` was).
Failing test first: `SourceTypePageModelTests.aFormatsSaveWithoutItsRowShowsTheSavedFormats` — edit `.full`, script `updateSourceType` to fail with `.savedNotRead(effects: .empty)`, `submit()`; the draft and saved baseline show the sent text (the fake stores it), not the pre-save text.
Do: add `reload()` on `SourceTypeFormatsModel` (clear `loadState`, call `load()`). In the `CatalogSavedWithoutRow` catch, call it when the Save sent formats; keep `revert()` only when it did not. Record the superseded D-6 row in the plan's Landed note.
Check: the test passes; scripts/lint.sh PASS.

**F-4 — Every write's store call goes through `saving`** (from MNT-2; user decision supersedes the plan's Out line on unwrapped writes)
Files: every write call site under `macos/App/Features` not yet wrapped (examples: `MetadataModel.swift:293,330`, `SourceTypeAddModel.swift:48`, `PropertiesModel.swift:413,447,539`, `ObservationEntryModel.swift:130,168`, `SourceNotesSection.swift:163`, `CitationComposerModel.swift:845`); `docs/macos-client-patterns.md`, `.agents/skills/add-workspace-place/SKILL.md`, `.agents/skills/add-ffi-handler/SKILL.md` if it names the rule.
Do: wrap each audited write store call in `session.saving { … }` and give its save point a `CatalogSavedWithoutRow` clause that closes as saved (D-6's shape; a create with no row closes with no id). Composer call sites: wrapping only, no new composer behavior (composer freeze; this is support for in-flight work). Guides state the rule as written: every write.
Check: `rg -n 'store\.(create|update|delete|set|add|remove|move|copy|merge|promote|assign|reorder|clear|dismiss|upsert|ingest)[A-Z]\w*\(' macos/App/Features` — each hit sits inside `saving` (or is a read; list any exception with its reason in the report); scripts/lint.sh PASS; the touched models' tests pass.

**F-5 — Add artifact names the file it did not attach** (from UX-2)
Files: `macos/App/Features/Sources/ArtifactSheetModel.swift`, `L10n.swift`, `Localizable.xcstrings`, `ArtifactSheetModelTests`. Skill: `add-localized-string`.
Failing test first: `ArtifactSheetModelTests` — a create with a file whose `createArtifact` fails with `.savedNotRead`: the sheet closes (`save()` true) and a `.warning` toast naming the file is added.
Do: in the `CatalogSavedWithoutRow` clause, when it is a create with a chosen file, still close, and add a warning toast in the `artifactFileNotAttached*` family: "The artifact was added without <file name>. Choose Attach file on it to add the file."
Check: the test passes; scripts/lint.sh PASS.

**F-6 — Failure tests assert `.failed`** (from CON-3)
Files: `macos/ProvenenciaTests/CatalogSheetSaveRow.swift`, `SourceTypeCopyModelTests`, `SourcesModelTests`, `SourceCopyModelTests`.
Do: add `isFailed` beside `row` in the test extension; each refusal/failure row asserts `.failed`, not `.row == nil`.
Check: tests pass.

**F-7 — One `CatalogSheetSave` close helper** (from MNT-3)
Files: `CatalogSheetSave`'s file, `SourcesListView.swift`, `SourceCopyDialog.swift`, `SourceTypeCopyDialog.swift`.
Do: a method on `CatalogSheetSave` (e.g. `onSave(_ then: (Row) -> Void) -> (() -> Void)?`); the three dialogs call it.
Check: `rg -n 'case \.savedWithoutRow' macos/App` prints only the helper (and save points that are not these dialogs); scripts/lint.sh PASS.

**F-8 — One key for the saved-not-read copy** (from MNT-4)
Files: `CoreInvoke.swift`, `L10n.swift`, `Localizable.xcstrings`, `WorkspaceSession.swift`.
Do: the toast body reads `L10n.Errors.writesSavedNotRead`; remove `workspace.savedNotReadBody`; both `message(for:)` cases route through `message(code:params:)`; the wire string appears once.
Check: `rg -n 'saved_not_read' macos/App` prints one code literal plus the catalog key; scripts/lint.sh PASS.

**F-9 — Docs** (from MNT-5, CON-4, CON-5)
Files: `core/writes/README.md`, `docs/deployment-plan/spike-20/deployment-plan.md`, the plan's Landed note.
Do: move the `RecordCommit` sentence after the `AfterCommit` sentence; reword the map's S20-19 entry to the refused pairs `TestCreateCitedBridge` now uses (Organization→Place membership, Place→Organization participation); Landed note records the two superseded lines (D-6 formats row, Out line on unwrapped writes).
Check: scripts/lint.sh PASS.

## Round 1 — fix
Head `a6dd7b4f4`. lint PASS; targeted Go and Swift suites green (F-1, F-3, F-5 red first; F-2's panic row red first). F-1 to F-9 done. Deviations:
- F-4: not wrapped, as unaudited (no `saved_not_read` possible): `setSubjectPosition`, `assignTypeField`, `removeTypeField`; onboarding calls are not catalog-session writes. Also wrapped `unpromoteSubject` and `applyPromoteGraphAlignment`, which the regex missed. `SourceTypeAddModel.create` and `EvidenceGraphModel.confirmCreate` now return `CatalogSheetSave`. A property create without its reply drops requested type bindings (no id). Composer sites are wrapped only, no new clauses (freeze).
- `FakeStore.updateSourceType` enters the script after its write, to model a saved write whose call failed.
- F-5 key `sources.page.artifactSheet.fileNotAttachedSavedBody`, `.warning`, reusing `artifactFileNotAttachedTitle`.
- F-7 helper `CatalogSheetSave.onSave(_:)`; `EvidenceGraphView.saveSheet` keeps a `switch` for its composer-handoff order.
- F-8: `CoreInvokeError.savedNotReadCode`; `workspace.savedNotReadBody` removed. Plan §6 sketch still names it (not edited).
- Commits group items (`3afa7fa7a`, `e487e33d0`, `0e31feeb3`).

## Round 2 — review
Gate: none beside it (step 8 runs the full gate). Reviewers: CON, MNT, UX, SEC+PRF (each had a Fix-now blocker or major). Scope `a362b18e9...a6dd7b4f4`.

Round 1 Fix-now items: MNT-1/CON-1 Resolved (shared `evictDeleted`/`recountIfMoved`; CON, MNT); SEC-1 Resolved (SEC); CON-2/UX-1 Resolved (`formats.reload()`; CON, UX); MNT-2 Resolved except CON-6 below (MNT, CON); UX-2 Resolved (UX); MNT-3, MNT-4 Resolved (MNT read F-7, F-8); CON-3 Resolved (read: `isFailed` in `CatalogSheetSaveRow.swift`); MNT-5/CON-4 Resolved (read: README sentence now follows the `AfterCommit` sentence); CON-5 Resolved (map entry).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-6 | CON | blocker | `ConclusionLeadModel.write` calls the audited `setPreferredLikeness` outside `saving`; a saved lead shows a `.danger` toast | Fix now → F-10 | verified: `ConclusionLeadModel.swift:58` calls `session.store.setPreferredLikeness` directly; handler `conclusion_detail.go:73` is `RunChanges` with `Action: "set_preferred_likeness"` |
| UX-5 | UX | nit→minor | The F-5 toast says "Choose Attach file on it"; the row's control is "Add file" | Fix now → F-11 (small, agreed copy fix) | `L10n.swift:7915`; row tip `artifactAddFileTip` |

Nits (logged): `MNT-9 · plan body still names L10n.Workspace.savedNotReadBody (Landed note records removal)` · `UX (side note) · formats.reload() adopts stored texts without keeping text typed while the Save was in flight; rare path`

### Fix plan 2
**F-10 — The preferred-likeness write goes through `saving`** (from CON-6)
Files: `macos/App/Features/Conclusions/ConclusionLeadModel.swift`, `macos/ProvenenciaTests/PersonDetailTests.swift`, `FakeStore` if it needs the error hook.
Failing test first: `PersonDetailTests.aLeadSavedWithoutItsReplyIsNotAFailure` — `setPreferredLikeness` fails with `.savedNotRead(effects: .empty)`; `choose(…)` returns true and no `.danger` toast is added.
Do: wrap the call in `session.saving { … }`; add `catch is CatalogSavedWithoutRow { return true }` before the generic catch (the `ResearchLabelFormModel.save` shape). Then rerun F-4's sweep and confirm in the report that no other audited write is outside `saving`.
Check: the test passes; scripts/lint.sh PASS.

**F-11 — Name the control the researcher sees** (from UX-5)
Files: `macos/App/Platform/L10n.swift`, `Localizable.xcstrings`.
Do: "The artifact was added without %@. Choose Add file on it to add the file."
Check: scripts/lint.sh PASS.

## Round 2 — fix
Head `07ef48c77`. lint PASS; F-10 red first, then green (`PersonDetailTests`, `SourcePageModelTests`). F-10 and F-11 in one commit. Sweep: no audited write outside `saving` (exceptions unchanged: onboarding `removeActiveProject`; unaudited `assignTypeField`, `removeTypeField`, `setSubjectPosition`). CON-6, UX-5 Resolved (read the commit).

## Finish — full gate 1
Full gate at `07ef48c77` (main unmoved): FAIL swift-warnings → GATE-1. perf PASS, go-test, go-verify, xcode-test PASS.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| GATE-1 | gate | blocker | Swift 6 region-isolation warnings in `CatalogSheetSave.onSave` | Fix now → F-12 | gate output |

### Fix plan 3
**F-12 — `CatalogSheetSave.onSave` builds without warnings** (from GATE-1)
Files: `macos/App/Features/Workspace/Session/CatalogSheetSave.swift` (and its three callers only if the signature must change).
Failing output:
```
macos/App/Features/Workspace/Session/CatalogSheetSave.swift:17:40: warning: sending 'row' risks causing data races; this is an error in the Swift 6 language mode [#RegionIsolation::SendingRisksDataRace]
macos/App/Features/Workspace/Session/CatalogSheetSave.swift:17:40: warning: sending 'then' risks causing data races; this is an error in the Swift 6 language mode [#RegionIsolation::SendingRisksDataRace]
```
Reproduce: `scripts/test.sh swift` and read its swift-warnings check (or build the app target and grep the log for `CatalogSheetSave.swift`).
Do: make the helper's isolation match its callers (e.g. `@MainActor` on the method/closure types, or a `Sendable`/`@MainActor` `then`), without `@unchecked` or `nonisolated(unsafe)`. Behavior unchanged.
Check: no warning for `CatalogSheetSave.swift` in a Swift build; the three dialogs' tests pass; scripts/lint.sh PASS.

## Finish — full gate 2
Head `480f7d32d` (F-12: `onSave` is `@MainActor`). GATE-1 Resolved. Full gate PASS (perf PASS; main unmoved).

## Result
Gate PASS · open: none · follow-ups: none · to user: CON-2/UX-1 (answered: re-read formats), MNT-2 (answered: wrap every write)

## Cost
Plan: 4,977 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 323k |
| 1 | CON | opus | 144k |
| 1 | MNT | opus | 107k |
| 1 | UX | opus | 94k |
| 1 | SEC+PRF | opus | 66k |
| 1 | implementer (fix 1) | sonnet | 226k |
| 2 | CON | opus | 77k |
| 2 | MNT | opus | 62k |
| 2 | UX | opus | 49k |
| 2 | SEC+PRF | opus | 47k |
| 2 | implementer (fix 2) | sonnet | 82k |
| 3 | implementer (gate fix) | sonnet | 72k |
| | **Total** | | **1,349k** |
