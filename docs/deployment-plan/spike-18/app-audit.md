# App-wide audit (2026-12-01)

The findings behind Spike 18's first eleven batches. An area audit of the whole app through the five [`review-pr`](../../../.agents/skills/review-pr/SKILL.md) lenses, with most weight on the Source page features of Spike 15 and the cache layer of Spike 16. Nineteen fresh reviewers each took one slice. A finding marked **proved** was shown with a throwaway test or command kept outside the repo; **reasoned** means a trace through the code. Line numbers are as of `8be67c928`.

Items keep the audit's labels: `H` high, `M` medium, `L` low. The user triaged them the same day ([Dropped](#dropped)). The PR for each kept item is in the map's [Where the notes went](deployment-plan.md#where-the-notes-went).

**What held.** No stale cache read a researcher can reach was found. The cache registry (LRU, input index, derived entries, apply order, error handling) passed a random-operation probe against a reference model and the race detector. The whole Go suite passes with `PROVENENCIA_GRAPH_VERIFY=1` except one test with a raw-SQL fixture (M3). The move's closure, atomicity, audit scopes and search documents, shared Files on a copied Source, the citation format parser (2.1M fuzz runs, 200,000 generated formats) and the FFI handlers (400 random requests against each of 109 handlers, no panic) all checked out.

## Kept items

### H3 — Stored originals can be edited in place

- **Where.** `core/objectstore/objectstore.go:201` (the temp is created `0o600` and renamed into place unchanged); `macos/App/Platform/ProjectFiles.swift:129` (`launch` opens the object itself); callers in `SourceArtifactsSection.swift` and `EvidenceGraphModel.swift`.
- **Wrong result.** An Artifact's Open hands the content-addressed file in `objects/` to Preview or Word. Preview saves a rotation or markup back to it. The bytes no longer match the checksum in the name and the `files` row, for every Artifact that shares the File; the thumbnail read then refuses it as corrupt on every load (L18).
- **Proof.** Proved for the mode (`object objects/24/a9/….png mode -rw-------`). Preview's in-place save is reasoned; the user checks it by hand (rotate in Preview, close, compare `shasum -a 256` with the file name).
- **Fix.** Install objects read-only; hand the other app a copy. The owner can unlock a read-only file in Preview, so read-only alone is not enough.
- **Origin.** `eae44b5c1` (2026-09-10), kept by `1c1fbd88f`.

### H4 — A file purge can run ahead of a commit that is not on disk

- **Where.** `core/database/catalog.go:43` (`dsn` sets WAL and no `synchronous`); `core/database/files/purge.go:19`.
- **Wrong result.** The driver compiles with `SQLITE_DEFAULT_WAL_SYNCHRONOUS=1`, so a commit reaches disk only at the next checkpoint. A delete unlinks the original right after commit. A power cut then brings back the Artifact's rows with its file gone.
- **Proof.** Proved: a fresh `Create` reads `journal_mode=wal synchronous=1 fullfsync=0`.
- **Fix.** `_sync=FULL` in `dsn`, full fsync on macOS, asserted in `TestDSN`:

```go
func TestCommitIsDurable(t *testing.T) {
	c, _ := Create(t.TempDir(), "x.provenencia"); defer c.Close()
	var s int; c.db.QueryRow(`PRAGMA synchronous`).Scan(&s)
	if s < 2 { t.Fatalf("synchronous=%d", s) }
}
```

- **Origin.** Older than Spike 15.

### H5 — Saving one field on the Source page closes other open edits

- **Where.** `macos/App/Features/Sources/SourcePageModel.swift:156` (`apply`); `SourceIdentitySection.swift:58` (`resetIfChanged` resets title, type and description together); `SourceNotesSection.swift:33`.
- **Wrong result.** A title save patches the cached page, the handle's value changes, `apply` sees the title differ and `reset()` closes the description editor; its text lived in view `@State` and is gone. A note add or delete closes a note being edited the same way. Reproduced by the user in the app.
- **Proof.** Reasoned; failing test for `SourcePageModelTests`:

```swift
@Test func titleSaveKeepsAnOpenDescriptionEdit() async throws {
    let store = makeStore()
    let session = WorkspaceSession(projectKey: ProjectKey(projectDir: projectDir), store: store)
    let model = makeModel(store: store, session: session)
    await model.warmFromSession()
    model.identity.beginEditDescription()
    model.identity.beginEditTitle()
    model.identity.titleDraft = "Renamed"
    await model.identity.saveTitle()
    await followWorkspace(model, session)
    #expect(model.identity.editingDescription)   // false today
}
```

- **Fix.** The design in [`unsaved-work.md`](unsaved-work.md): an inline draft outlives a reload.
- **Origin.** Notes: #221. Identity: narrowed but kept by S15-03 (#766).

### H6 — Quit, close-window and Sign out never ask about unsaved work

- **Where.** `macos/App/App/ProvenenciaApp.swift:5` (the delegate has no `applicationShouldTerminate`); `WorkspaceNavigation.swift:255` (`hold` is the only caller of the guard).
- **Wrong result.** ⌘Q, ⌘W or Sign out with a dirty composer, Promote or Source type page drops the draft silently. A write already sent to Go is killed and rolled back.
- **Proof.** Reasoned: `rg "windowShouldClose|applicationShouldTerminate\b|terminateLater" macos/App` finds nothing.
- **Fix.** One leave check every exit asks ([`unsaved-work.md`](unsaved-work.md)).
- **Origin.** Older than Spike 15.

### H7 — Leaving Promote while Done is saving

- **Where.** `macos/App/Features/Promote/PromoteFlow.swift:435` (`guard manual, !saving else { return false }`); `PromoteModel.swift:366`.
- **Wrong result.** The guard lets navigation through during a save. The save's `Task` holds the model; on success it runs `navigation?.go(to: entry.graphLocation)` from wherever the researcher went; on failure the error is written to a model no view shows.
- **Proof.** Reasoned. `PromoteModelTests.leaveGuardAsksOnlyAfterAManualChange` covers only the not-saving case.
- **Fix.** A save in flight holds a leave, as app infrastructure.
- **Origin.** S9-44 (`10e8be94d`).

### H8 — A damaged `identity.json` locks the researcher out

- **Where.** `core/identity/jsonfile.go:24` (`os.WriteFile` truncates, then writes); `core/identity/identity.go:67` (`Load` also rewrites the file during a read when `ref` is empty); `OnboardingModel.swift:100`.
- **Wrong result.** A crash or a full disk during a write leaves half a file. `load`, create, open and adopt then all fail with `internal.unknown`, and Sign Out is hidden.
- **Proof.** Proved with a truncated file: load, create, open and adopt each return `identity: unexpected end of JSON input code=internal.unknown`.
- **Fix.** An unreadable file reads as a missing one (user, 2026-12-01); both identity files are written through a temp file and a rename.
- **Origin.** `668b9de25`, `199e436aa`.

### H9 — Relaunch enters the workspace on a project that failed to open

- **Where.** `macos/App/Features/Onboarding/OnboardingModel.swift:105` and `:314` (`loadProjectInfo` catches, makes a placeholder, and `enterHome` runs anyway); `api/ffi/handlers/session.go:45` (`SignOut` removes the identity with no confirm).
- **Wrong result.** With `catalog.unsupported_version`, `catalog.schema_mismatch`, `catalog.already_open` or a damaged catalog, the workspace mounts and every page fails. History is never attached. The only exit is Sign out, which deletes the identity. The failure itself is a five-second toast that says "catalog" where onboarding says "project".
- **Proof.** Reasoned. `FakeStore.projectInfo` cannot throw, so no test reaches it. Failing test:

```swift
@Test func loadWhenActiveProjectFailsToOpenStaysOnChooseFile() async throws {
    let folders = OnboardingFolders.previewWithProject()
    let dir = folders.documentsDirectory.appendingPathComponent("Smith Family.provenencia").path
    let store = FakeStore(identity: PreviewFixture.identity, activeProjectDir: dir)
    store.projectInfoError = CoreInvokeError.coded(status: 1, code: "catalog.unsupported_version", kind: .user, params: ["99"])
    let model = OnboardingModel(store: store, folders: folders)
    await model.load()
    #expect(model.phase == .chooseFile)
    #expect(model.error != nil)
}
```

- **Fix.** Enter the workspace only on an opened project; a Close project command; Sign out confirms.
- **Origin.** `7dc78dcdf`.

### H10 — A long omnibar query freezes the catalog

- **Where.** `core/search/fts.go:73` (AND pass, OR pass, one trigram query per token); `core/search/registry.go:366` (`tokenize`, no cap); `api/ffi/handlers/search_catalog.go:20`; `CatalogSearchModel.swift:76`.
- **Wrong result.** Every word adds queries and a scoring pass, under the catalog session. Cancelling in Swift does not stop the Go call, so each keystroke after a paste queues another search.
- **Proof.** Proved at 3,000 Sources: 20 words 60 ms, 200 words about 0.5 s, 2,000 common words 42 s, 2,000 unmatched words 2 min 5 s. A 10,000-character single word took 3 ms.
- **Fix.** Cap the words and the length at the start of `FTSSearcher.Search`. Swift keeps no copy of the tokenizer (map review K-6).
- **Origin.** `d239ba3af`, `9f84e019e` (2026-09-14).

### H11 — One unreadable original fails its Source page, and saved edits report as failed

- **Where.** `api/ffi/handlers/thumbnail_pass.go:113` (`run` returns any `Stage` error that is not a refusal); `core/derivatives/ensure.go:280`.
- **Wrong result.** With a missing thumbnail and an original that cannot be read, `GetSourceWorkspace` fails whole. `UpdateArtifact` and the other write handlers have already committed, then return the error with no `WriteEffects`.
- **Proof.** Proved: `GetSourceWorkspace err=openat …: permission denied`, `UpdateArtifact err=…`, then `stored label after failed UpdateArtifact = "Renamed"`.
- **Fix.** A per-job `Stage` failure is that thumbnail skipped and logged.
- **Origin.** S14-12 (#664).

### H12 — Any save to an Evidence graph discards every Subject's Promote ranking

- **Where.** `core/database/promotealign/index.go:56` (`candidates`: `Apply: graphcache.DropNamedGraphs`); `canon.go:148` (`loadCandidatesMemo` ranks only the Subjects it lacks).
- **Wrong result.** The memo is stored per Subject and dropped per graph. An Observation edit, a new Subject and every Promote save name the graph, so the next `Propose` re-ranks every Subject, inside `catalogsession.Do`.
- **Proof.** Proved on `newLargeFixture`, 100 Subjects, Apple M1. After promoting one Subject of the same graph: 19 ms to 359 ms at 4,000 persons, 19 ms to 669 ms at 16,000. After adding one Subject: 22.8 ms to 575 ms, and 26.1 ms to 1,619 ms. Dropping only the candidates memo accounts for the whole cost. `TestLargeSourceBudgets` "after a handle commit" commits on another Source, so no budget covers it.
- **Fix.** Keep each ranking with the layer values it ranked; re-rank only a Subject that is new or whose values differ; stop dropping on `Set.EvidenceGraphs`; add a same-graph budget.
- **Origin.** S16-20 (#827).

### H13 — A move does not report the Citation boards it changes

- **Where.** `core/database/effects/registry.go:477` (`evidence_graphs`) and `:432` (`artifacts`); the cached view is `CatalogQueryRegistry.swift:374` (`.citationsByArtifact`).
- **Wrong result.** A move changes the Source above every Citation in the bundle. Its effects name no `citation_boards` read, so a composer opened before the move keeps the old Source's inherited values, suggested rows and requirement flags.
- **Proof.** Proved by two reviewers: `board inherited Archive: before="Old archive" after="New archive"` with `citation_boards=[]`. Failing test for `sourcemove_test.go`:

```go
func TestMoveReportsCitationBoards(t *testing.T) {
	w := newWorld(t)
	b := w.cited()
	_, wrote, err := w.move(evidencegraphs.Seed{ArtifactID: b.a1.ID}, w.s2.ID)
	if err != nil { t.Fatal(err) }
	if !sameIDs(wrote.Effects.IDsOf(effects.ReadCitationBoards), [][]byte{b.g1.ID}) {
		t.Fatalf("citation_boards %x, want the moved graph", wrote.Effects.IDsOf(effects.ReadCitationBoards))
	}
}
```

- **Fix.** `{ReadCitationBoards, onField("source_id", self())}` on `evidence_graphs`, and the same read on `artifacts`. `FakeStore.moveToSource` composes default effects that omit most of what Go reports; the fake composes none (`.cursor/rules/swift-tests.mdc`), so the default goes (map review K-5).
- **Origin.** S15-56 (#982) landed after the move (S15-24, #935).

### H14 — Skills teach the wrong write and cache patterns

- **Where.** `.agents/skills/add-date-value/SKILL.md:30`, `add-name-value/SKILL.md:30` and `:65`, `.cursor/rules/name-values.mdc:11` ("Call sites for storage: `datevalues.Insert(c, v)`"); `use-catalog-session/SKILL.md:62` ("a writer calls the owning package's `Invalidate`"); `docs/catalog-caches.md:21`, `:22`, `:61`.
- **Wrong result.** `datevalues.Insert` and `namevalues.Insert` commit on their own transaction with no audit and no effects; nothing in production calls them or `UpdateTx`. `namealiases.Invalidate` and `nameformats.Invalidate` have no production caller, the name tables are `None` in the effects registry, and the caches doc lists the two entries yet says "Known exceptions: None". `AddProductNicknames` has no caller and commits through `db.Begin()`. `TestBeginOnlyInDatabaseAndWrites` exempts all of `core/database/`.
- **Also stale.** `add-ffi-handler/SKILL.md:57` (a layout row "takes no `user_id`"; metadata layout rows do); `add-searchable-kind/SKILL.md:30` (contradicts its own step 3.2); `core/database/effects/README.md` (its read list omits `citation_boards` and `evidence_graphs`); `core/database/effects/registry.go:10` (a comment); `add-workspace-location/SKILL.md:92` (cites `SourcesListView` for an `onAppear` it does not have).
- **Proof.** Proved by search.
- **Fix.** Correct the lines; delete or move the unused functions; give the name tables a signal.
- **Origin.** `3e4ed9fd0`, `814b422eb`; S16-10 (#789) kept `Invalidate`.

### H15 — `add-workspace-place` teaches the Source page's second copy of cached data

- **Where.** `macos/App/Features/Sources/SourcePageContext.swift:7` (`workspace`, "the single source of truth"), `:201` (`applyWrite` posts `.mutatedSourceWorkspace`), `:215` (`setWorkspace`); `CatalogQueryRegistry.swift:238`; `.agents/skills/add-workspace-place/SKILL.md:40`, `:167`, `:177`.
- **Wrong result.** Sections patch the page's copy by hand, then invalidate the whole page key, so a note or credibility save reloads `GetSourceWorkspace`. Artifacts are patched in the feature through `setQueryValue`. The skill writes this down as the pattern, with a "fingerprint" no code has.
- **Proof.** Reasoned; `rg fingerprint macos/App` finds nothing.
- **Fix.** Declared patches for notes, credibility and Artifacts; the page reads the handle; the skill lines rewritten.
- **Origin.** `eae44b5c1`; the Artifact write-through is `3fb270e25` (Spike 15).

### H16 — Reviewer routing misses the Swift cache and the image decoders

- **Where.** `scripts/route-reviewers.py:38`.
- **Wrong result.** `PERFORMANCE_PATHS` matches cache code by name and misses `macos/App/Features/Workspace/Session/` (all but three files) and `Platform/Memo.swift`. `SECURITY_PATHS` misses `BoundedImageDecode.swift`, `ImageHeaderDecode.swift` and `core/citationformat/`.
- **Proof.** Proved by importing the script's `path_hits` with the live tables.
- **Fix.** Add the paths; an unrouted folder is a finding against the table.
- **Origin.** `13989cd2e` (2026-11-24).

### M1 — A panic after commit reports a saved write as failed

- **Where.** `core/writes/run.go:95`; `core/database/listen.go:26`; `core/catalogsession/session.go:209`.
- **Wrong result.** `RunChanges` turns an `OnCommit` error into success. A panic in an entry's `Apply`, or in `RunAfterCommit`, escapes after `tx.Commit`: the session closes, Swift is told `internal.unknown`, and the next call pays a reopen (about 2 s measured).
- **Proof.** Proved: `panic escaped RunChanges: apply panicked; listener dropped 0 times; audit revisions now 1`. No value that makes an `Apply` panic today was found.
- **Fix.** Recover in `Catalog.Notify` and around `tx.RunAfterCommit()`; treat it as the error path does.
- **Origin.** The error half was fixed in #351.

### M2 — Closing a project while a call runs makes the next open fail

- **Where.** `core/catalogsession/session.go:226` (`Close`, `CloseAll` delete from the registry, then wait on `s.mu`).
- **Wrong result.** A `Do` on the same folder in that window opens a second catalog and fails with `catalog.already_open` after the 100 ms busy timeout. `runLocked` gets the order right.
- **Proof.** Proved:

```go
func TestCloseDuringDoThenDoWaits(t *testing.T) {
	dir := catalogsessiontest.Project(t)
	release := catalogsessiontest.Hold(t, dir)
	closed := make(chan error, 1)
	go func() { closed <- catalogsession.Close(dir) }()
	time.Sleep(50 * time.Millisecond)
	got := make(chan error, 1)
	go func() { got <- catalogsession.Do(dir, func(c *database.Catalog) error { _, err := c.DB(); return err }) }()
	var err error
	select { case err = <-got: case <-time.After(3 * time.Second): }
	release(); <-closed
	if err != nil { t.Fatal(err) }
}
```

- **Fix.** `closeSession(s)` while it is still registered, then `forget(dir, s)`.
- **Origin.** `6c090c0765` (2026-09-12).

### M3 — The cache verify run is not a gate

- **Where.** `core/database/promotealign/listmerge_test.go:184`; `bench_test.go:240` (`bulkCanon`); `core/database/graphcache/verify.go:47`.
- **Wrong result.** `TestListMergeMatchesReload` compares the merged list with a cached reload that is stale in the same way, so it passes even if chain dependents were missing from `SummaryDeps`; it is the one test that fails in verify mode, because the fixture's rows are raw SQL. `Verify` never compares `vocab`, `labels` or `activity`. Nothing in `scripts/check-pr.sh` runs verify mode.
- **Proof.** Proved: only `TestListMergeMatchesReload` fails under `PROVENENCIA_GRAPH_VERIFY=1`; a corrupt vocabulary, label map and activity map pass `Verify`.
- **Fix.** Make the fixture valid under Verify; compare after `Graph().Drop()`; extend Verify; gate on the verify run.
- **Origin.** S16-26 (#851), S16-10 (#789).

### M4 — A cache read inside a write hangs

- **Where.** `core/database/graphcache/graph.go:386` (`query` uses `g.db`); `core/database/catalog.go:69` (`SetMaxOpenConns(1)`).
- **Wrong result.** Inside a `writes.Run` closure a read of `c.Graph()` that misses, or any read on `Catalog.DB()`, waits forever for the connection the transaction holds. No production path does it today; two reviewers hit it writing probes.
- **Proof.** Proved: `the write is still waiting after 3 s`.
- **Fix.** Return an error while a write is open.
- **Origin.** `32f6cf733`; widened by S16-10.

### M5 — Composer saves reload the Properties workspace

- **Where.** `CatalogQueryRegistry.swift:335` (`.propertiesWorkspace` follows `.list(.propertyUsage)`); `PlaceRegistry.swift:37`, `:59`, `:87`; `core/database/effects/registry.go:450`.
- **Wrong result.** The key carries the Properties page's "used by" counts, and the composer, the canvas and Promote list it as a visible key. Each Observation create or delete reloads it (a count over every Observation) and bumps its revision, which rebuilds `evidenceGraphSnapshot` a second time for the same save. `EvidenceGraphSnapshot.swift:129` says the types stay on this key "so a citation save does not reload vocabulary".
- **Proof.** Proved for the read: 0.41 ms at 1 Observation, 1.45 ms at 25,000, 5.56 ms at 100,000.
- **Fix.** The counts get their own key.
- **Origin.** S10-22 (#402), widened by S12-03.

### M6 — A patch on a list whose reload failed hides the failure

- **Where.** `macos/App/Features/Workspace/Session/QueryHandle.swift:171` (`modifyValue` calls `markReplaced`, which sets `status = .ready` and `error = nil`).
- **Wrong result.** A reload that fails behind a value leaves `.error` with the rows kept. The next partial patch (a last-updated move, a row patch, a merged re-read) flips it to `.ready`; the owed reload never runs.
- **Proof.** Reasoned. Failing test for `WorkspaceSessionTests`:

```swift
@Test func aPatchKeepsAFailedReloadOwed() async throws {
    struct Boom: Error {}
    let store = FakeStore(); seedStore(store)
    store.seededPersonSummaries = [keyedPerson("p1", 1), keyedPerson("p2", 2)]
    let session = makeSession(store: store)
    let people = CatalogQueryKey.personsList(project: session.projectKey)
    session.apply(location: .sectionRoot(.persons))
    let handle: QueryHandle<CatalogListRows<CatalogPersonSummary>> = try #require(session.queryHandle(people))
    await waitForQuery(handle)
    store.listPersonSummariesError = Boom()
    session.apply(CatalogWriteEffects(lists: [.propertyVocabulary]))
    await session.settleWrites()
    #expect(handle.status == .error)
    session.apply(CatalogWriteEffects(handleScopes: ["p1"], activity: CatalogActivity(revision: 99, at: "2026-12-01T00:00:00Z")))
    await session.settleWrites()
    #expect(handle.failure != nil || handle.isStale)   // today: .ready, nil, not stale
}
```

- **Fix.** Only a whole value clears the error; a failed reload behind a value marks the key stale.
- **Origin.** S16-04 met the older patch primitive.

### M7 — A Citation's board and its rendered citation disagree

- **Where.** `core/database/sourcemetadata/sourcemetadata.go:1285` (`buildBoards` sets only `Builtins[SourceDate]`); `core/database/citationrender/load.go:155` (the renderer also sets title, type, Artifact label, graph name, image and label).
- **Wrong result.** With a chain such as `{meta.leaf|citation.label}` outside a group, the citation prints the label while the Citation's board marks Leaf needed and not met elsewhere. The seed never uses `citation.*` in a needed chain, which is why the tests pass.
- **Proof.** Proved: `render full = "Parish register, entry 12."` and `leaf on Citation board: need="needed" metElsewhere=false`.
- **Fix.** One `sourcemetadata` helper fills the built-ins for both resolvers; `DraftBoard` carries the sheet's label and locator for a Citation.
- **Origin.** S15-38 (#910), deepened by S15-55 (#970).

### M9 — Any failed Source page load bounces to the Sources list

- **Where.** `macos/App/Features/Sources/SourcePageView.swift:212` (`leavesForSectionRoot(when: workspaceHandle.read.isFailed || …)`); the unreachable callout is at `:96`.
- **Wrong result.** For any error but `sources.not_found`, `goneNotice` is nil, so the page leaves with no toast and no retry.
- **Proof.** Reasoned; `goneNoticeReadsTheFailedRead` asserts the nil.
- **Fix.** Leave only when `goneNotice(read:) != nil || model.gone != nil`; otherwise the error with Try again.
- **Origin.** S13-17 (#729).

### M10 — Renaming a metadata field or an event type leaves search stale

- **Where.** `core/database/effects/registry.go:519` (`source_metadata_fields`: `Search` is `self()` only) and `:532` (`property_terms`); `core/database/searchindex/searchindex.go:373` and `handles.go:359` copy the labels; `NeedsRebuild` compares only counts.
- **Proof.** Proved against `RebuildAll`: after a field rename the live body reads `metadata:\tParish: Kilmore`, the rebuild `Township: Kilmore`; after a term rename the live title reads "Unspecified wedding", the rebuild "Unspecified handfasting".
- **Fix.** A `DocSource` path on the field's label and a label path to the handles that read the term; a registry test that every column a projector copies from a vocabulary table has a path.
- **Origin.** #349, #90, S9-34.

### M14 — Moving one card rebuilds the graph's snapshot and text, twice

- **Where.** `macos/App/Features/EvidenceGraph/EvidenceGraphModel.swift:1410` and `:1428`; `Workspace/Session/EvidenceGraphSnapshot.swift:157`.
- **Wrong result.** A position lives inside `EvidenceGraphRows`. Each move sets the whole value and bumps the key, which invalidates `evidenceGraphSnapshot`, `evidenceGraphText`, the composer vocabulary and the canvas's cards; `persistPositionOrRevert` patches the same cell again when the write lands. A group drop of k cards on N cards costs 2k rebuilds of all N.
- **Proof.** Reasoned. Test: read `displayText`, `commitDrag`, read, await the write, read; `derivedBuildCount(.evidenceGraphText(graphID:))` is 3 today and should be 1.
- **Fix.** Positions are a separate cached value the snapshot reads as its own input; the confirming patch is skipped when the cell already matches.
- **Origin.** `c0a576dbf`.

### M16 — Promote leaves a strong match blank depending on bridge order

- **Where.** `core/graphalign/align.go:333` (`place`: the `done[nk]` check at `:365`) and `:203` (`seed` skips a candidate already in `cands`).
- **Wrong result.** When two bridges join the same pair (spouse and a second relationship, one person in two roles at an event), the first link marks the neighbour done; the second link's nominations are scored and never queued.
- **Proof.** Proved: 21 of 3,000 random inputs change with the order of `Layer.Bridges` alone. Failing test (package `graphalign_test`):

```go
func TestSecondBridgeNominationIsQueued(t *testing.T) {
	cfg := matchregistry.Default().AlignConfig()
	a, b, h, g := id("s-a"), id("s-b"), id("h-a"), id("h-b")
	spouse, parent := bridge(a, b, relLink("spouse")), bridge(a, b, relLink("parent"))
	layer := graphalign.Layer{Subjects: []graphalign.Subject{
		{ID: a, Ref: "PER-A", Kind: "person", Values: vals(nameProp("Ann Ames"))},
		{ID: b, Ref: "PER-B", Kind: "person", Values: vals(nameProp("Ann Ames"))}},
		Bridges: []kinship.Link{parent, spouse}, Metas: subjectcomparetest.Metas()}
	canon := graphalign.Canon{Handles: []graphalign.Handle{
		{ID: h, Ref: "PER-H", Kind: "person", Values: vals(nameProp("Ann Ames"))},
		{ID: g, Ref: "PER-G", Kind: "person", Values: vals(nameProp("Ann Ames"))}},
		Edges: []kinship.Link{edge(h, g, relLink("spouse"))}}
	fixed := []graphalign.Fixed{{SubjectID: a, HandleID: h, Target: graphalign.TargetHandle}}
	if got := rowBySubject(alignWith(layer, canon, fixed, cfg), b); got.Target != graphalign.TargetHandle {
		t.Fatalf("B unplaced at %.2f", got.Score) // fails today: B unplaced at 3.88
	}
}
```

- **Fix.** Gather every link's nominations, then rescore and push each unplaced neighbour once; `seed` pushes a listed candidate already in `cands`; `TestAlignInvariants` (a) shuffles each list on its own.
- **Origin.** S11-16 (#501).

### M20 — 16-bit images use eight times the planned memory

- **Where.** `core/raster/raster.go:42` and `:203` (the cap is `width*height` against 64 MP, assuming 4 bytes a pixel); Swift scales the same budget by depth (`ImageHeaderDecode.depthFactor`).
- **Proof.** Proved: an 8000×8000 `RGBA64` PNG is a 2.3 MiB file; one `EncodeJPEG(src, Options{MaxEdge: 256})` logged `allocated during one thumbnail: 490 MiB`. Four decode slots run at once.
- **Fix.** Scale the budget by bytes per component from `cfg.ColorModel`, the factor Swift uses.
- **Origin.** Swift gained depth scaling in S13-15; Go did not.

### M24 — Errors are silent to VoiceOver unless each site opts in

- **Where.** `macos/App/DesignSystem/Components/Callout/PVCallout.swift:65` (`announces: Bool = false`); `ErrorText/PVErrorText.swift:23`; `Field/PVField.swift:39` (`announcesError`); silent sites in `Features/Properties/PropertiesView.swift` (`:450`, `:482`, `:485`, `:830`, `:834`), `Features/Metadata/MetadataDetailPane.swift:39`, `Features/Workspace/OmnibarResultsHost.swift:115`.
- **Fix.** Danger callouts, error text and a field's error announce by default when the text appears or changes after the first render; `announces: false` stays for a static explanation.
- **Origin.** S14-14 made announcing opt-in.

### M25 — VoiceOver never hears the highlighted option in Find or a combo box

- **Where.** `DesignSystem/Components/ComboBox/PVComboBox.swift:541`; `PopupList/PVPopupList.swift:279`; `Features/Workspace/OmnibarResultsModel.swift:62`.
- **Wrong result.** Focus stays in the text field and ↑/↓ move a drawn highlight in a popup that never becomes key. Nothing speaks the highlighted row, the result count or "No matches". `PVSelect` does it right.
- **Proof.** Reasoned; `rg "pvAnnounce|accessibilityValue" DesignSystem/Components/{ComboBox,PopupList}` finds nothing. Confirm with VoiceOver on: ⌘K, type, ↓ twice.
- **Fix.** Once, in the shared popup list: speak the highlighted row with its position (`designSystem.select.optionPosition` exists) and the count when results land.

### M26 — An invalid field is only a red border

- **Where.** `DesignSystem/Components/Input/PVInput.swift:62` (`isInvalid` feeds only the border colour); `Field/PVField.swift:69`.
- **Fix.** `PVField` passes its error to the control as it passes `pvFieldLabel`; kit text controls expose it; the invalid chrome gains a mark that is not colour.

### M28 — The test fake re-implements engine rules

- **Where.** `macos/App/Platform/FakeStore.swift:2185` (`personSummaries`), `:2283` (`nameField`, `recordCounts(of:)`), `:2401` (`nameKey`); `macos/ProvenenciaTests/ReconciledValueDisplayTests.swift:73`.
- **Wrong result.** Name reconciliation, vote ranking, record counts and the Persons list order are Swift copies of Go rules; a display test calls `FakeStore.recordCounts(of:)` as "the counts the engine would send". Nothing ties the copies to Go.
- **Fix.** Delete the copies; tests seed what Go composes, or read a Go-written fixture as `MetadataDraftHostParityTests` does.
- **Origin.** S11-08 (#466), deepened by S15-29 (#1024).

### M31 — The Metadata page hand-patches its list after the reload has started

- **Where.** `macos/App/Features/Metadata/MetadataModel.swift:262`, `:297`, `:317`, `:340` (`patchFieldsList`); `CatalogQueryRegistry.swift:195` (no `patches`) beside `:173` (`.sourceTypeRow()`).
- **Wrong result.** `session.apply` already revalidates `.metadataFieldsList`; `patchFieldsList` then `setQueryValue`s, which cancels and restarts that load. One write, two loads.
- **Fix.** The same declared slots as `.sourceTypesList`.

### M32 — Each new RPC adds hand-kept scripting to the fake in one of three conventions

- **Where.** `macos/App/Platform/FakeStore.swift` (3,934 lines): 51 per-method `xError` vars, 17 typed `xCalls` arrays beside 16 uses of `recordedCalls`, 17 named holds.
- **Fix.** One hook keyed by `CoreMethod` (`CoreInvoke.swift:73`), written into `add-swift-test`; existing callers move when next touched.

### Low items that ride a kept PR

- **L1.** A credibility grade change does not reload handles whose Subject has no Observations: the signal follows `observations → citations → artifacts.source_id` (`effects/registry.go:250`, `sqlHandlesForSource`) while the stored value follows `subjects.source_id` (`graphcache/load.go:262`). Proved under Verify; nothing on screen reads it today. Origin S16-80 (#1007).
- **L2.** `TestCacheDocListsEveryEntry` (`core/catalogsession/cache_doc_test.go:31`) holds only the entry names; Lifetime and Cap can drift.
- **L5.** `WorkspaceSession` has no close: its refresh tasks keep calling the store after `closeCatalogSession`, and `Do` reopens a closed session.
- **L7.** `core/derivatives/ensure.go:45` (`refusals`) is a Go cache `docs/catalog-caches.md` does not list.
- **L13.** `core/database/citationrender/load.go:46` rebuilds a Citation's owners as a literal copy of `catalogmodel.MetadataTables[3].Ups`; a fifth level would drop from renders with no test failing.
- **L18.** `ErrCorruptObject` is not held in `refusals`, so a corrupt object is read and hashed (up to 128 MiB) on every Source page load, holding a decode slot.
- **L22.** `reprojectSourcesForNewThumbnail` (`core/derivatives/ensure.go:357`) writes the search index after commit, statement by statement on `c.DB()`, and its error fails a `Commit` that landed.
- **L23.** `sourcevocab.AppendSuggestion` and `RemoveSuggestion` (`sourcevocab.go:76`, `:156`) write with `db.Exec`, outside `writes.Run`; called from `api/ffi/handlers/source_defs.go:275` and `:306`.
- **L29.** Promote's `canFinish` holds before the first load (`PromoteModel.swift:95`), so a quick Done sends an empty batch and gets a false "the catalog changed".
- **L32.** `MetadataModel` has a dirty `draft` and no leave guard; selecting another field replaces it (`MetadataListPane.swift:65`).
- **L36, L38 (onboarding parts).** Onboarding failures are five-second toasts; their copy says "catalog" and names no next step.
- **L39 (part).** The unused functions H14 names.
- **L40.** `scripts/check-guidance-names.py:271` skips every backticked path, and `guide_files()` never reads `docs/macos-client-patterns.md`, `docs/design-system-layers.md` or the kit README.

## Dropped

Dropped by the user, 2026-12-01. They are not parked in idea files.

- **The Citation composer**, which a later spike redesigns: H1 (text typed during a save is marked saved), H2 (the metadata sheet writes back an old transcription), M11 (a failed Observation delete is silent), M12 (Back reopens the wrong Citation), M13 (PDF Find on the main actor), M27 (name-part ⌥↑/⌥↓ fire window-wide), L35.
- **Medium, not picked:** M8 (stored formats read unbounded), M15 (the canvas cannot be used from the keyboard), M17 (editing a filed bridge's type stores a place loop; the Go path is proved, the composer's edit path unchecked), M18 (an event whose start is after its end shows "age 29–20"), M19 (a birth dated only by an as-of), M21 (uncoded errors, never logged), M22 (engine calls block Swift's pool), M23 (a failed bind after a Property create), M29 (two builders of Observation rows), M30 (hand-built change literals).
- **Low, with no kept PR to ride:** L3, L4, L6, L8–L12, L14–L17, L19–L21, L24–L28, L30, L31, L33, L34, L37, the rest of L36, L38 and L39.

## Review classes

Each kept item that a plan or PR review should have caught, as the class its lens did not ask about. S18-32 writes one line per class into the lens's Known traps.

| Class | Item | Lens |
| --- | --- | --- |
| A read signal added after the write that changes what it shows: ask which other writes change it | H13 | conformance; `review-plan` |
| A keyed entry dropped at a coarser key than it stores: measure the next read after a write to the same key, not a neighbour's | H12 | performance |
| An error path fixed for a committed write but not its panic path | M1 | security |
| A write that outlives its page: its success navigation and its failure after the page unmounts | H7 | user experience |
| A Swift doc comment that says it mirrors a Go rule: re-check it when the Go rule changes | M20 | conformance |
| Two resolvers said to agree, tested only with the seed: test with a format that uses each built-in | M7 | conformance |
| A skill naming a function nothing in production calls | H14 | maintainability Q10 |
| A budget that measures a write on a neighbour, not on the key it guards | H12, M3 | performance |
