# Ship log — S18-38 The fake seeds what Go composes

**Plan:** [`S18-38-fake-seeds-what-go-composes.md`](S18-38-fake-seeds-what-go-composes.md) · **Branch:** `s18-38-fake-seeds-what-go-composes` · **PR:** #1184
**State:** ready

Base: `main` @ `c80606357` (the plan was written against `fbc7f44`; 23 commits since, of the plan's files only `macos/ProvenenciaTests/PersonDetailTests.swift` changed).

## Round 0 — implement
Head `dff4b84dd`. Gate PASS (orchestrator's run, against `c80606357`). No stop condition. Report, deviations:

- One commit (`2ecf552c7`) holds STEPs 2, 4, 5, 6 and 7: they edit the same `FakeStore` functions. STEP-1, STEP-3, STEP-8, a `try` fix and the docs line are their own commits.
- `conclusionDetailLoadsAPersonsNameValuesAndOutcomes` became `conclusionDetailLoadsWhatTheStoreSeeds` (the reconciliation half went, D-13).
- T-1 also asserts `FakeStore.conclusionNotFound`'s localized message; T-3 also covers AC-4.1.
- STEP-3: `multiDateField` and `typeField` take a `counts:` argument; `dateField` states its own `(1, 1)`.
- `releaseDuringALoadNeverLandsOnTheNewHandle` clears `heldCatalogProjectDir`, releases, and polls until it is set again (a held call now records before it waits; the plan's Edges allow it).
- `getPropertiesWorkspace` and `moveToSource` lost an unneeded `try` (the first gate failed swift-warnings on it).
- STEP-7: two tests gained a presentation seed, `PropertiesModelTests.typesFollowPaletteOrderNotAlphabetical` and `CitationComposerModelTests.newSubjectOptionsComeFromPlaceableTypes`.

## Round 1 — review
Reviewers: CON, MNT, UX, SEC+PRF. Head `dff4b84dd`. Verdicts: CON clean, MNT clean, UX clean, SEC+PRF clean. No blocker, no major.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| MNT-1 | MNT | minor | The Go "pin a testdata file Swift reads" ending has two copies, and the idea entry names a third | Fix now → F-1 | Same-pass cleanup: this PR adds the second copy. Verified: `subject_defs_test.go:322-331` and `conclusionsummaries_test.go:1803-1811` differ only in path and noun. The reviewer's Fit was follow-up; the same-pass rule overrides it. `TestDraftBoardScenarios` is not a copy (it runs the file as input, it does not pin it) |
| CON-1 (+ MNT outside-lens note) | CON | nit → minor | T-1 dropped `events.map(\.dated) == [true, false]` | Fix now → F-2 | Re-rated: `CatalogPersonEvent.dated` (`GenealogyStore.swift:972`) is app code and the old `personEventsLoadThroughTheStore` held its only direct test; `rg "\.dated\b" macos/ProvenenciaTests` finds only the fold case `.dated`. One line, in a file this PR changes |
| MNT-2 | MNT | nit | T-6 types the presentations path a second time | Fix now → F-3 | Small, agreed, reversible; both files are this PR's. T-6's own `Row`/`File` decoder stays: the plan's T-6 compares the helper with the file read on its own |

Nits (logged): `CON-2 · CatalogQueryRegistryTests.swift:487 · conclusionDetailLoadsWhatTheStoreSeeds repeats T-1's .conclusionDetail check (kept: D-13 says the composer row's other tests re-seed what they assert)` · `MNT-3 · WorkspaceSessionTests.swift:1041 · local person(_:position:named:) shares one listKey line with keyedPerson; it takes a seeded entity and sets last and titleSource by name, so it is not the same fixture` · `MNT-4 · three suites build a "James/Jim Robins" CatalogNameValue by hand (a memberwise init with different values; 55 such literals in 10 suites before this PR, this PR adds 2)`

UX note, checked: no App-target preview seeds or reads `subjectTypePresentations` (`grep -rn subjectTypePresentations macos/App` finds only `FakeStore.swift`), so dropping `syntheticPresentation` changes no preview. The Person previews are the plan's Manual check 2 for the user.

### Fix plan 1

**F-1 — One Go helper pins a Go-written testdata file** (from MNT-1; same-pass cleanup, supersedes the plan's Precedent line "copy its … shape")
Files: `core/goldenfile/goldenfile.go` *(new)*, `api/ffi/handlers/subject_defs_test.go`, `core/database/conclusionsummaries/conclusionsummaries_test.go`, `.cursor/rules/go-tests.mdc`, `docs/ideas/swift-test-fixtures.md`, the plan's Landed note. Rules: `go-tests.mdc`.
Failing test first: none (a refactor of two passing tests; no behavior changes).
Do: add package `goldenfile` with one exported func and a package comment saying it pins a `testdata` file that Go writes and another test (Swift's, through `repoFileURL(_:)`) reads:

```go
// JSON fails t unless the JSON file at path decodes to want. The failure prints the text the
// file should hold, so it can be pasted as the file.
func JSON[T any](t testing.TB, path string, want T) {
	t.Helper()
	raw, err := os.ReadFile(path)
	var got T
	if err == nil {
		err = json.Unmarshal(raw, &got)
	}
	if err != nil || !reflect.DeepEqual(got, want) {
		wantJSON, _ := json.MarshalIndent(want, "", "  ")
		t.Fatalf("%s (%v) is not what Go writes; it should be:\n%s\n", path, err, wantJSON)
	}
}
```

`TestSubjectTypePresentationsFile` and `TestListKeysFile` each replace their read / unmarshal / compare / `MarshalIndent` / `Fatalf` ending with one `goldenfile.JSON(t, "testdata/<file>.json", want)` call; drop the imports that leaves unused. Neither JSON file changes. `go-tests.mdc` gains one line: a `testdata` file Go writes for a Swift test is pinned with `goldenfile.JSON(t, path, want)` (name `TestListKeysFile` as the example). In `docs/ideas/swift-test-fixtures.md`, the `productMatrix` sentence this PR added says its file is pinned with `goldenfile.JSON`. Add the cleanup to the plan's Landed note.
Check: `CGO_ENABLED=1 go test -tags fts5 ./api/ffi/handlers ./core/database/conclusionsummaries -run 'TestSubjectTypePresentationsFile|TestListKeysFile'` passes; with one value edited by hand in each JSON file its test fails and prints the whole wanted text (revert both); `rg -n "it should be:" core api` prints only the `goldenfile.go` line; `rg -n "MarshalIndent" core api --glob '*_test.go'` prints nothing; `python3 scripts/check-guidance-names.py` passes.

**F-2 — T-1 keeps the `dated` assertion** (from CON-1 and MNT's outside-lens note)
Files: `macos/ProvenenciaTests/CatalogQueryRegistryTests.swift`.
Failing test first: none (restores an assertion the merge dropped).
Do: in `personKeysLoadWhatTheStoreSeeds`, right after `await check(.personEvents(project: project, entityId: "e1"), timeline)`, add `#expect(timeline.events.map(\.dated) == [true, false])`.
Check: `-only-testing:ProvenenciaTests/CatalogQueryRegistryTests` passes.

**F-3 — The presentations path is written once** (from MNT-2)
Files: `macos/ProvenenciaTests/GoFixtures.swift`, `macos/ProvenenciaTests/PropertiesModelTests.swift`.
Failing test first: none.
Do: `subjectTypePresentationsPath` in `GoFixtures.swift` loses `private`; `goPresentationsLoadEveryRow` reads `repoFileURL(subjectTypePresentationsPath)` instead of the path literal. Its local `Row`/`File` decoder stays.
Check: `rg -n '"api/ffi/handlers/testdata/subject_type_presentations.json"' macos/ProvenenciaTests` prints only the constant's line in `GoFixtures.swift`; `-only-testing:ProvenenciaTests/PropertiesModelTests` passes; `scripts/check-pr.sh` PASS.

## Round 1 — fix
Head `e35ac4f41`. Gate PASS (orchestrator's run, against `c80606357`). F-1 done (`f3d77742e`), F-2 done (`6a96d6d1a`), F-3 done (`e35ac4f41`). No deviation. The plan's Landed note names the helper cleanup, the `dated` assertion and the path reuse.

## Round 2 — review
No reviewer sent: round 1 had no Fix-now blocker or major. The orchestrator read the fix commits (`dff4b84dd...e35ac4f41`, 9 files, +35 −26):

- MNT-1 **Resolved.** `core/goldenfile` `JSON` is the fix plan's code as written; `TestSubjectTypePresentationsFile` and `TestListKeysFile` each end in one `goldenfile.JSON(t, "testdata/….json", want)` call and neither JSON file changed; `go-tests.mdc` and the idea entry name the helper.
- CON-1 **Resolved.** `personKeysLoadWhatTheStoreSeeds` asserts `timeline.events.map(\.dated) == [true, false]` after the events check.
- MNT-2 **Resolved.** `subjectTypePresentationsPath` is internal and `goPresentationsLoadEveryRow` reads it.

## Result
Gate PASS at `e35ac4f41` and at `a66d3dc42`, which adds this file. `origin/main` then moved to `c40657edb` (#1185, the S17-99 plan: four files under `docs/deployment-plan/spike-17/`, none this branch changes). Merged it as `21db0e8a5`; gate PASS there, against `c40657edb`. The commit after the merge changes this file only.
Open: none · follow-ups: none · to user: none.
Calls made in review: the shared Go helper is a new package `core/goldenfile` with `JSON(t, path, want)`, comparing with `reflect.DeepEqual` (MNT-1). `conclusionDetailLoadsWhatTheStoreSeeds` stays beside T-1 (CON-2, logged).

## Cost
Plan: 4,743 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer | sonnet | 275k |
| 1 | CON | opus | 128k |
| 1 | MNT | opus | 123k |
| 1 | UX | opus | 51k |
| 1 | SEC+PRF | opus | 51k |
| 1 fix | implementer | sonnet | 80k |
| | **Total** | | **708k** |
