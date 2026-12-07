# Review — Spike 20 PR map

**Verdict:** Fits with changes. No blocker is open, and no question is with the user.
**Rounds:** 2. **Reviewers:** maintainability, a fresh one each round

## To user

No question is open. The review left four with the user, and all were answered on 2026-12-07.

- **S20-01: how is a kind word in a search read?** **Answered:** the word stays text as well as a hint, and the start of a kind word keeps working. It is the Batch 1 rule "A kind word is a hint, and it is still searched as text".
- **S20-05: when an organization card matches one in the project by its name alone, is that an auto-selection or only a suggestion?** **Answered:** "leave it for now". A name alone stays auto-selected, as S17-07's AC-1.5 chose. It is the Batch 3 rule "A matching name alone still auto-selects an organization"; the case and the two changes weighed are in [`ideas/organizations-later.md`](../../ideas/organizations-later.md#a-name-alone-auto-selects-an-organization-audit-m1). The question was asked three times: its first wording used the matching documents' "placed", which the user could not read, and its second used two households as its example, which a household's label does not produce.
- **S20-08: does an Event's row with one known end change too?** **Answered:** yes. It is the Batch 5 rule "A date range with one known end says which end, on every row".
- **K-11: should a planned row give every write handler that reads after its commit one helper?** **Answered:** yes. It is S20-19, with the Batch 2 rule "A write that saved is never reported as failed" and bar 16.

## Writer's own calls

Decisions the writer made that no source dictated, so the user can veto them.

- **What was combined.** H1 with M2 and L6's NUL in S20-01 (all three edit `core/search/registry.go`); H3 with L5 in S20-05 (one comparer; M1 was with them until the user left it as it is); H5 with M10 in S20-06 (one viewer); M6 with M7 and three L17 parts in S20-10 (one rule about typed work); M8 with L9 (a) and L15's `ReleaseOwned` in S20-04; M9 with L9 (b) in S20-03.
- **Where a quick fix rides a planned PR.** H1 alone would pass the quick fit list. It rides S20-01 because the user asked for items that share files to be one PR; `quick-pr` says not to merge a quick fix into a planned PR, and the user's instruction wins. The same for M9 with L9 (b).
- **What was not combined.** M12 is three rows (S20-12, S20-13, S20-14): its parts share no file. M3 and M5 are separate quick rows in Batch 5: they share no file, and merged they would need a plan.
- **M13 is in two rows.** The guides are in S20-15Q with H6; the guard tests are S20-17Q, a row the review added (K-7).
- **M8 is in two rows.** S20-04 records the changes; S20-18 adds the verify check (K-17). The check was split off because what it finds in other suites is not known until it runs, and S20-04 was already the largest row.
- **The verify check counts rows** instead of matching each by its id (K-17). Matching needs SQLite's pre-update hook, which is compiled only under a build tag, so the verify leg would build SQLite a second way. The count misses one case: a write that leaves one row unrecorded and records another it did not touch.
- **S20-15Q is quick:** it changes no code, and its rules were decided in Spike 17.
- **The per-neighbour rule binds every kind,** not only organizations (S20-05).
- **A PDF's link.** A link that is not a web address is dropped with no prompt, and a web address opens with no confirm (S20-06).
- **A deleted graph** leaves to the Sources list, with a notice that names no graph (S20-09Q, K-5).
- **A derived File stays unaudited,** on create and on delete; the code that writes one marks its change, and the verify check counts the mark (S20-18, K-2, K-17).
- **Stored addresses are not repaired.** An address already stored in lower case stays so (S20-02Q).
- **S20-14 takes one question** from the user's event title review, the two builders, and leaves the rest there.
- **Six new idea files,** one for each theme with no existing file: `text-input-rules.md`, `voiceover-followups.md`, `unsaved-work-followups.md`, `project-open-and-close.md`, `file-quarantine.md`, `unknown-wire-values.md`.
- **Other spikes.** Spike 17's close wrote the conclusion layer document's organization section; S20-15Q links to it and waits on nothing ([After the verdict](#after-the-verdict-2026-12-07)).
- **S20-19 waits on S20-03,** which changes the read `UpdateArtifact` makes after its commit; the helper then adopts that handler with the rest.
- **Bar 16 has its own short list** after Batch 2's outcomes, so outcomes 6 to 15 keep their numbers.
- **How a reply says "saved, not read"** (a field on `WriteEffects`, or an error code that carries the effects) is left to S20-19's plan, which stops for the user if the client cannot handle it in one place.
- **"Places" and "offers" are defined once,** in a Batch 3 rule, by what the Promote page shows and by the user's words for them (auto-selection and suggestion), after the user could not read the question about S20-05.
- **No brief.** Every PR leaves its views as they look or changes only words.

## Round 1

Verdict: Fits with changes; four blockers (K-1 to K-4). Each finding is as the reviewer returned it, less its "Why it ages better" and "Cost" lines.

### K-1 · blocker · S20-04 leaves two release helpers that name a child's audit row two ways, and its rule misdescribes `ReleaseReplaced`

**Plan:** Batch 2 rule and S20-04 Ships: "`ReleaseSnapshot` returns a deleted change for each child row and File it removes, as `ReleaseReplaced` does". Changes name `ReleaseSnapshot`, `releaseFile` and the delete callers only.
**Codebase:** `core/database/deleteimpact/release.go:114` `ReleaseReplaced(tx, column, entity, prevID, newID, rowMap)` takes the entity word and the row map from each caller (`core/database/observations/update.go:93-99`, `core/database/sources/sources.go:330`), and its comment says "a nil rowMap (a File child) returns no change". The entity of each owned table is already declared in `core/database/effects/registry.go:512-518`. A File's audit fields are built inline in `core/ingest/file.go:119-141` `insertFile`. `core/database/deleteimpact/facets.go:30-45` `released{Changes, Objects}` is already "what a release removed".
**Better shape:** One declaration per owned table (entity read from `effects`, plus its row map) beside `ownedPlan` in `core/database/deleteimpact/register.go:31-56`. `releaseSnapItem` and `releaseFile` return `released`. `ReleaseSnapshot` and `ReleaseReplaced` both read the declaration, and `ReleaseReplaced` drops its `entity` and `rowMap` parameters. A File's field map moves to `core/database/files` so create and delete share it.
**Answer:** Fixed — rule "An owned child's release returns its change, from one declaration"; S20-04's Ships and Changes name the declaration, `ReleaseReplaced`, `releaseSnapItem`, `releaseFile`, their callers and the File map's move; the audit's M8 Where and Fix lines are corrected.

### K-2 · blocker · S20-04's gate is a second "every suite under an invariant" mechanism, and it cannot be one test in `core/writes`

**Plan:** "One test in `core/writes` holds this for every write path: it runs the write suites under SQLite's update hook."
**Codebase:** A Go test cannot run other packages' suites. The existing mechanism is verify mode: `core/database/graphcache/verify.go:18` `VerifyMode` (`PROVENENCIA_GRAPH_VERIFY=1`), checked after commit in `core/writes/run.go:97-110`, run as the `go-verify` leg in `scripts/check-pr.sh:129` and `.github/workflows/go-test.yml:42`. The one place to install a hook is `setUpConn` in `core/database/driver.go:21-31`. Unaudited tables are listed once (`Unaudited: true`, `core/database/effects/registry.go:595-607`). A derived File is unaudited on purpose (`core/derivatives/ensure.go:246-247`), yet `releaseFile` deletes derived Files (`release.go:311-317`).
**Better shape:** The check joins verify mode: the hook is installed in `setUpConn` when `VerifyMode()` is on, and `writes.RunChanges` compares the changed rows with the recorded changes. Exemptions read `effects`' `Unaudited`. The map decides the derived-File case once.
**Answer:** Fixed — rule "The audit gate is verify mode"; bar 5's last sentence; S20-04's Ships, Check (the `go-verify` leg with the hook on, its run time reported) and Changes (`driver.go`, `core/writes/run.go`). A derived File is unaudited both ways, declared where the check reads its exemptions (a writer's call, above).

### K-3 · blocker · S20-03 puts the damaged-File-row rule in a handler's proto builder; it belongs to `core/database/files`

**Plan:** Ships: "`artifactProto` treats a File row that is missing, or whose checksum or path does not parse, as a file the app will not show". Changes: "`files.ReadRelPath` or its caller".
**Codebase:** `core/database/files/files.go:58` `ReadRelPath` tolerates only `objectpath.ErrDisallowedType`, while `RelPaths` (`files.go:104-119`) already omits a bad row. Other readers each treat damage their own way: `api/ffi/handlers/thumbnails.go:18-41`, `api/ffi/handlers/thumbnail_pass.go:91`, `core/database/searchindex/searchindex.go:656` `existingSourceCoverThumb`, `core/derivatives/ensure.go:173`, and `api/ffi/handlers/artifacts.go:298-303`.
**Better shape:** The rule is one tolerant read in `files`, the single-row twin of `RelPaths`. `artifactProto` and the other four callers use it. Drop "or its caller" from Changes.
**Answer:** Fixed — rule "A File row that cannot be read is a file the app will not show, and `core/database/files` says so once"; S20-03's Ships and Changes name the read and its five callers; its Check adds the cover thumbnail and the thumbnail pass; the audit's M9 Fix line is corrected.

### K-4 · blocker · S20-10 hand-copies the draft-refusal rule twice more; it belongs on `PVInlineDraft`

**Plan:** Batch 5 rule: "the open editor is shown and the refusal is announced, as `SourceNotesSection.beginEdit` does", applied to Add field and to row selection.
**Codebase:** The one copy today is `macos/App/Features/Sources/SourceNotesSection.swift:98-108`, with the counter at `:28`. `macos/App/Features/Metadata/MetadataModel.swift:52` already holds `draft: PVInlineDraft<Draft>`; `applySelection` (`:225-229`) and `openAdd` (`:238-245`) call `draft.close()`. `macos/App/DesignSystem/Components/InlineEdit/PVInlineDraft.swift` owns `isDirty` (`:56`), `isSaving` (`:25`) and `show()` (`:107`). `docs/ideas/metadata-board-redesign.md:135-141` names the board's rows as the next adopter.
**Better shape:** `PVInlineDraft` gets the rule as one method that shows the editor, counts the refusal and reports it. `SourceNotesSection` adopts it and drops `refusedEditCount`; `MetadataModel` calls it twice. The kit README states it.
**Answer:** Fixed — rule "An action inside a page never replaces an open draft, and `PVInlineDraft` holds the refusal"; S20-10's Ships, Check and Changes (the kit type, a kit test, the kit README, `SourceNotesSection` moving onto it). With the method in the kit, the audit's silent note delete (L17) is refused by the same call, so it moved from `ideas/source-page-followups.md` into S20-10.

### K-5 · major · S20-09Q cannot name the graph in the flow bar 11 describes

**Plan:** Bar 11 and Ships: after Back to a deleted graph or its Promote page, "a notice that names the graph, as a deleted Source type's page does".
**Codebase:** One destination is mounted at a time (`WorkspaceDestinationHost.swift:12-17`) and the model is built in the view's init (`EvidenceGraphView.swift:41`), so Back builds a fresh model. The graph's name is read live (`WorkspaceLocationLabels.swift:28`), which is nil once it is deleted. The location carries the Source's label, not the graph's name (`WorkspaceToolbar.swift:210`, `PromoteModel.swift:41`). The cited pattern falls back to an unnamed notice in this very case (`SourceTypePageModel.swift:110-129`, `goneNoticeUnnamed`).
**Better shape:** Bar 11 and Ships say "a notice that says the graph was deleted", one string for both pages. If the name is wanted, the location must carry it, and the row loses its Q.
**Answer:** Fixed — bar 11, the rule "A gone record leaves with a notice, on every page that can show it" and S20-09Q say the notice names no graph; a notice that names it is parked in `ideas/evidence-graph-followups.md` with leaving to the Source page. The row stays quick.

### K-6 · major · S20-08 adds two strings the app already has

**Plan:** "reads 'from 1985' or 'until 2015', from two strings beside `rowFromAsOf` and `rowAsOfUntil` in `L10n.Dates`".
**Codebase:** `macos/App/Platform/L10n.swift:3115` `rowFromFormat` ("from %@") and `:3121` `rowUntilFormat` ("until %@") are used by `macos/App/Platform/DateRowDisplay.swift:38-56` `line(date:role:)`.
**Better shape:** The one-sided branch of `span` formats through those two strings, with no new keys. S17-13 then reuses the same call.
**Answer:** Fixed — S20-08's Ships and Changes; the audit's M4 Fix line.

### K-7 · major · S20-16Q's `check-patterns` rule misses the debt's shape and fails the script's own admission test

**Plan:** "a rule for an added `case` or comparison on `vocabkey.Person`, `Event`, `Place` or `Organization` outside the kind registries".
**Codebase:** `scripts/check-patterns.py:16-19` admits a rule only for "a shape a regex can see without false positives on `main`". Ten non-test lines on main match, all correct "is an Event" or "is a Person" checks. The hand-kept per-kind lists are map literals and Swift cases, which the regex does not see. The existing guard is `core/vocabkey/vocabkeytest/vocabkeytest.go` (five layers, `Built`, `Unbuilt`) with ten guard tests.
**Better shape:** Drop the regex. For each registry S20-15Q adds to the skill table that has no layer, add a `vocabkeytest` layer and a guard test, in S20-13 and S20-14 where they touch the table or as one small engine-test row.
**Answer:** Fixed — the regex is gone from S20-16Q, bar 15 and the audit. New quick row S20-17Q adds the layers and guard tests; rule "A per-kind table has a `vocabkeytest` layer and a guard test"; bar 14 gains the clause. One row was chosen over spreading the guards, since S20-13 and S20-14 edit none of those tables. Read from the code: the tables without a guard are the shortlist's `Words` and `Dated` maps (`core/matchregistry/alignment.go:12`), `vocabkey.GalleryKeys` and the connect rules' endpoints; `kindFacts` is the declared list itself, and event titles keep no per-kind list after S20-14.

### K-8 · major · S20-16Q routes folders by hand a third time and leaves five unrouted; its Changes omit files it must edit

**Plan:** Routes eleven named folders; rule "An unrouted folder is a finding against the table".
**Codebase:** `scripts/route-reviewers.py:43-79`. After the eleven, `core/conclusiontitle`, `core/depictionvalue`, `core/propertymeta`, `core/slug` and `core/valuemark` still match no security or performance prefix. The audit's review classes include `review-plan` classes, but Changes list only "the lens files", not `.agents/skills/review-plan/SKILL.md`, which S18-32's commit `eca6793` did touch.
**Better shape:** The script gains an exempt list and a check that every `core/*` and `api/*` folder with Go code is routed or exempt, run by `check-pr.sh`. Add `review-plan/SKILL.md` to Changes.
**Answer:** Fixed — S20-16Q's Ships, Check and Changes; bar 15's last clause; the Batch 7 rule.

### K-9 · major · S20-11 extends a hand list that the registry already states, and one "unused" function has callers

**Plan:** "`isHiddenCapped` is true for `.source` and `.sourceType` as well"; "`invalidateAll(matching:)` and `resetForInvalidation()`, which nothing calls, go".
**Codebase:** `CatalogMutation.swift:143`; `CatalogQueryRegistry.swift:34` `countsTowardHiddenCap { deletedWith?.isHiddenCapped == true }`. Every descriptor's `deletedWith` is `.handle`, `.source`, `.evidenceGraph` or `.sourceType`. After the change the hand list equals `deletedWith != nil`. `resetForInvalidation()` is called at `CitationComposerModelTests.swift:1036`, `:2509` and `WorkspaceSessionTests.swift:499`.
**Better shape:** `countsTowardHiddenCap` is `deletedWith != nil` and `isHiddenCapped` goes (two readers in `WorkspaceSession.swift:339, :622`). Changes name the three test call sites.
**Answer:** Fixed — rule "Every key that is deleted with an entity counts toward the hidden cap"; S20-11's Ships and Changes. `resetForInvalidation()` goes only if its three tests can move onto a path the app uses; the audit's M11 Fix and L15 lines are corrected.

### K-10 · major · S20-12 names a new `ConclusionPageKind` protocol without saying which existing per-kind type grows, and opens a second kind checklist

**Plan:** "built from `EvidencePrimaryKind.allCases` and one `ConclusionPageKind` protocol"; "`add-workspace-place` gains the checklist for a kind's places".
**Codebase:** Per-kind facts already have three homes: `PrimaryKindDescriptor.swift`, `ConclusionListPage.swift:41` `ConclusionListKind`, and `ConclusionDetailPage.swift:48` `ConclusionDetailBody`. The kind checklist lives in `.agents/skills/add-seeded-vocabulary/SKILL.md` "Adding a primary kind"; `.agents/skills/add-workspace-place/SKILL.md:183` repeats it.
**Better shape:** The place facts go on `PrimaryKindDescriptor` or `ConclusionListKind`, with no fourth per-kind type. The checklist stays in `add-seeded-vocabulary`; `add-workspace-place` links to it.
**Answer:** Fixed — the Batch 6 rule says no PR there adds a per-kind type; S20-12's Ships and Context; the audit's M12 (a) line.

### K-11 · major · S20-03's post-commit rule binds about two dozen handlers with no mechanism, and the one-commit attach leaves `CommitFile` behind

**Plan:** "`UpdateArtifact` and the other write handlers no longer return the error of a read made after their commit"; "`IngestArtifactFile` writes … in one transaction (`staged.InsertTx`)".
**Codebase:** The engine already holds the rule one layer down (`core/writes/run.go:97-99`, `core/writes/README.md:13`). A regex count finds 24 of 56 write handlers reading the catalog after their write (approximate). `CommitFile` (`core/ingest/file.go:173`) has one production caller, `api/ffi/handlers/artifacts.go:221`; it records `reuse_file` and verifies or repairs the object, which `InsertTx` (`core/ingest/stage.go:186`) does not. `.agents/skills/add-ffi-handler/SKILL.md:69` teaches both.
**Better shape:** Either narrow the sentence to `UpdateArtifact`, or make it one helper the handlers call, taught in `add-ffi-handler`, as its own planned row. Say what becomes of `CommitFile`, `ingest.File`, `reuse_file` and the reply's `Reused`, and name line 69.
**Answer:** Fixed for the narrowing — S20-03 says only that `UpdateArtifact`'s read then succeeds, and that the one-commit attach keeps the `reuse_file` record, the object's verify or repair and `Reused`, leaves one commit path and updates `add-ffi-handler` line 69. To user for the helper: a preparatory PR is the user's call (above).

### K-12 · major · S20-13 describes a spec the package already has, an order switch it does not have, and an unused function with fifteen callers

**Plan:** "one `kindSpec[H]{kind, compose, key}`"; "`readerByKind` and the order switch read the spec"; "`PlacesByIDs`, which nothing calls, goes"; Check "tests … pass unchanged".
**Codebase:** `core/database/conclusionsummaries/compose.go:303-390`: `kindReader`, `kindRead[H]`, `readerOf[H]` and `readerByKind` already compose the four kinds, guarded by `TestReaderByKindIsBuilt`. No switch on kind exists in the package; the order is four `sortX` functions (`order.go:207-220`). `PlacesByIDs` has 15 call sites in four test files.
**Better shape:** The scope says `kindReader`/`readerOf` grows (sort and the row head join it); no second spec type. Drop "order switch". The Check says which tests change.
**Answer:** Fixed — S20-13 is retitled "A kind's list summary is one entry"; its Ships, Check and the map row; the audit's M12 (b) and L15 lines.

### K-13 · major · S20-14 cites a template set and a path that do not exist, and its dependency is a file overlap

**Plan:** "the search index reads the rule's words from the same template set"; Context "`compose.go` `eventTitle`"; "S20-14 waits on S20-13".
**Codebase:** `eventTitle` is at `core/database/conclusionsummaries/events.go:166`. Go has no title templates: the words are Swift strings (`EventTitleDisplay.swift:43-76`) and a hand switch in `core/database/searchindex/handles.go:412-460` `eventMatchTitle`. The builder reads `EventSummary` fields, not `readerByKind`.
**Better shape:** `core/eventtitle` owns the one Go rendering of a `Plan`'s English match text, beside `Choose`; `eventMatchTitle` calls it. Fix the path. State the S20-13 link as a rebase, or drop it. Name the organizations' order key.
**Answer:** Fixed — S20-14's Ships and Context; the dependency is gone from the map row and the graph, and the two shared files are in the rebase list; the organizations' one order is the organization's ref.

### K-14 · minor · S20-01 names one handler for reply validity and no fold for the snippet locator

**Plan:** "`hitToProto` makes every string valid UTF-8 before it is sent"; "No offset found in a lower-cased or folded copy is used on the original".
**Codebase:** The bad bytes come from byte cuts in `core/search/registry.go:355` `snippetAround` and `core/search/fts.go:74` `firstChars`. `hitToProto` is one of 111 `proto.Marshal(` sites in `api/ffi`. Matching folds through `valuecompare.TextKey` (`registry.go:270`), while the locator uses `strings.ToLower`.
**Better shape:** Validity is a property of the cut in `core/search`. The locator walks the original with `valuecompare`'s fold, with no second fold.
**Answer:** Fixed — rule "A snippet is cut from the original text, between letters" names the fold and drops the handler's repair; S20-01 and the audit's H1 Fix line match. One claim Declined: `firstChars` does not cut bytes. `core/search/fts.go:74` ranges over the string, which steps a character at a time, and slices at such a step, so only `snippetAround` cuts inside a letter.

### K-15 · minor · Guides and overlaps the map does not name

**Plan:** S20-04 removes `ReleaseOwned`'s lines in three guides. The parallel-files list and the Spike 17/18 list.
**Codebase:** `ReleaseSnapshot`'s signature is taught at `.agents/skills/add-catalog-delete/SKILL.md:53, :84`, `docs/catalog-deletes.md:100` and `.cursor/rules/catalog-deletes.mdc:11`. `ReleaseReplaced` is taught at `add-depiction-value/SKILL.md:39`, `add-date-value/SKILL.md:66`, `add-name-value/SKILL.md:65`, `.cursor/rules/date-values.mdc:11` and `name-values.mdc:11`. `add-seeded-vocabulary`'s kind table is edited by S20-15Q and made stale by S20-12 and S20-14. S18-38's plan changes seven test files that S20-09Q, S20-10, S20-11 and S20-12 also edit.
**Better shape:** S20-04 names those guide lines. `add-seeded-vocabulary` joins the "files two PRs edit" list. The S18-38 line names the rows in both maps.
**Answer:** Fixed — S20-04's Context; the rebase list in the parallel paragraph. The S18-38 line was written in both maps, then removed when S18-38 landed ([After round 1](#after-round-1-2026-12-07)).

### K-16 · minor · Changes lines that do not match the code

**Plan:** S20-02Q Changes: "`TestCanonicalLowercases` rewritten". S20-05 Changes: "a membership helper that takes a role in `evidencelayertest`"; Ships: "`segments` keeps one result for each neighbour".
**Codebase:** `core/urlshape/urlshape_test.go:77-83` (`TestOpenHref`) expects a lower-cased address and must change too. `evidencelayertest.go:276` `Membership(src, art, person, org, role)` already takes a role. `core/graphalign/align.go:154-190` `groupLinks` already groups links by neighbour in `st.layerAdj`, while `segments` (`:640`) walks single links.
**Better shape:** Add `TestOpenHref` to S20-02Q. Drop the helper from S20-05. Say `segments` reads `layerAdj`'s groups.
**Answer:** Fixed — S20-02Q's and S20-05's Changes; the Batch 3 rule says no second grouping is added.

The reviewer's notes with no finding: the Scale line is present and the rows that add a write or a list state their fan-out; every batch has a Check and no row leaves an engine rule in the client; no brief gates two PRs; S20-02Q, S20-07Q and S20-15Q pass the quick fit list, S20-09Q passes once K-5 is fixed and S20-16Q once K-7 is.

## Round 2

A fresh reviewer checked each round-1 answer against the map and the code, before `main` was merged in. K-1, K-5, K-6, K-8, K-10, K-12, K-13 and K-16 are resolved as written, and the decline in K-14 holds: `firstChars` slices only where a character starts. None of the four questions for the user is misdescribed. Six answers came back with a note, each fixed in place:

- **K-3:** the readers are the four callers of `files.ReadRelPath`, not five: the thumbnail pass and `existingThumbnailRelPath` read through `derivedRelPath`. `existingSourceCoverThumb` holds columns from a join and no File id, so the rule is a tolerant parse, not a read by id. The Batch 2 rule and S20-03 say so.
- **K-4:** S20-10's Changes now name the dropped counter's two readers, `SourcePageNotesView.swift:41` and `SourcePageModelTests.swift:3853`.
- **K-7:** `vocabkey.GalleryKeys` is a list of Property keys, and an organization has no picture Property by decision (S17-08 D-6), so it is no per-kind table. It is gone from bar 14 and S20-17Q, which now names two tables, with their line numbers corrected (`alignment.go:13`, `productBridges` at `connectrules.go:65`).
- **K-9:** S20-11's Changes now name the two expectations that flip, in `CatalogQueryRegistryTests.swift`.
- **K-11:** both commit paths install the object the same way, so `InsertTx` lacks only the reuse's change and `Reused`. S20-03 now says a new or reused File is a change in the attach's revision, `CommitFile` and the separate `reuse_file` revision go, and `ingest.File`, which tests and fixtures call, uses the same path.
- **K-15:** `add-catalog-delete` line 106 also teaches `ReleaseReplaced`'s signature; S20-04 names it.

### K-17 · blocker · S20-04's verify check cannot match a deleted row to its change, and its derived-File exemption has nothing to read

**Plan:** Rule "The audit gate is verify mode" and S20-04: "An update hook set in `setUpConn` notes the rows a write changes, and `writes.RunChanges` fails when an audited table changed with no change recorded for that row". The derived File is an exemption "declared in the one place the check reads".
**Codebase:** The repo uses `github.com/mattn/go-sqlite3` v1.14.50, whose `RegisterUpdateHook` reports the rowid only (`sqlite3.go:686`). Catalog rows are keyed `id BLOB PRIMARY KEY`, and `rowchange.Change.EntityID` is that id, so a deleted row's rowid cannot be mapped to the id a change names. Old values need `RegisterPreUpdateHook`, compiled only under the build tag `sqlite_preupdate_hook`; no build line sets it. The derived File is a row in `files`, an audited table, and `effects`' `Unaudited` is per table. `releaseFile` deletes the `file_derivatives` link before the derived `files` row, so nothing in the catalog says the deleted row was derived.
**Better shape:** The map makes two calls: (a) how the check identifies a row, either the pre-update hook with its build tag on the `go-verify` leg, or a count for each table and action compared with the change list; (b) where a derived File's exemption comes from: `releaseFile` and `derivatives.Commit` report the derived Files they write as rows written unaudited, and the check reads that beside `effects.Unaudited`.
**Answer:** Fixed — (a) counts, with the plain update hook: for each audited table, the rows a write added and removed against its created and deleted changes. Updates are left out, because the hook fires for an UPDATE that changes no value and `rowchange.Updated` records none (`core/database/rowchange/change.go:73`). (b) The code that writes a derived File returns its change marked unaudited; the check counts it, and the audit and `effects.Resolve` skip it. The rule is rewritten as "The audit gate is verify mode, and it counts rows". The check is now its own row, S20-18, after S20-04; its scope names how a write reads its connection's counts (a function registered beside `uuid7` in `setUpConn`). Both are writer's calls, listed above. The split and this answer were not sent through a third round.

## After round 1 (2026-12-07)

`main` moved while the review ran: S18-33 and S18-38 landed, S17-13 was descoped, and S17-99 was planned with its PR open. S17-99 moves the organization model into the conclusion layer document as "Organizations and households", corrects that document's kinds list, and deletes Spike 17's folder. The map follows, and these changes were not sent through a review round:

- **H6 is shared.** S17-99 writes the conclusion layer document's section. S20-15Q keeps what S17-99 leaves, the interpretation layer document's passage and the caches document's rows, and now depends on S17-99 instead of the other way round. Bar 15, the Batch 7 rule, the map row, the scope entry and the audit's H6 Fix line say so.
- **S17-13 is gone from the map.** S20-08 no longer orders it.
- **No edit to Spike 17's or Spike 18's map.** The first is deleted by S17-99; the second had only the S18-33 and S18-38 lines, and both PRs landed. Links into Spike 17's folder became plain text.
- **The event title idea file keeps its builder question as `main` has it,** since S17-99 rewrites that bullet; the pointer to S20-14 is under the file's Status line.
- **One line number** moved with S18-38: `CitationComposerModelTests.swift:2510` in S20-11.

## After the verdict (2026-12-07)

The user answered three of the four questions, and Spike 17 closed ([#1186](https://github.com/Jake-Robins-Studios/provenencia/pull/1186)); `main` was merged into the branch. These changes were not sent through a review round:

- **S20-01 and S20-08 carry their answers as rules,** and their scope entries no longer hold a question. S20-08's row, Ships and Check include an Event's row.
- **S20-19 is a new planned row** in Batch 2 with its rule, bar 16, a scope entry and a line in "Where the notes went". It is K-11's proposal as the reviewer wrote it; its Context names the code read for it.
- **S20-15Q waits on nothing.** The conclusion layer document's section is on `main`, and the row, bar 15, the Batch 7 rule and the audit's H6 Fix line say so. Its scope did not grow or shrink: the interpretation layer document's passage and the caches document's rows were already all it kept.
- **M1 left the spike.** The user's answer to S20-05's question was to leave a name alone auto-selecting an organization. S20-05 keeps H3 and L5 and is retitled "A shared member counts once, whatever their roles"; bar 6 lost its sentence about names; a Batch 3 rule records the answer; the audit's Parked table and the organizations idea file hold the case. Every high and medium item now has a PR except H4 and M1.
- **The paragraph on other spikes** points at Spike 17's decisions note instead of its deleted folder.
- **Six idea items were pulled in** (user, 2026-12-07: "Let's go for it"), after the ideas folder was read against this map. Four ride a row whose function they share: a hyphenated word typed without its accent (S20-01, `matchTerm`), a deleted graph's citation lists and camera (S20-11, what `deletedWith` declares), the viewer tests' PDF writers (S20-06) and audit L16's bridge tests (S20-19, which was cut after L16 was parked). Two are new rows in Batch 5: S20-21Q, a graph's row in the Back menu names its Source, and S20-20, a new Property and its types are one save. Each has a rule, a bar sentence, a scope entry and a line in "Where the notes went"; the idea sections are deleted.
- **S20-20 is planned, not quick.** It was proposed to the user as a quick row that kept the made Property in the sheet and sent only the missing binds on Retry. Read from the code, that leaves a save of several writes in the client, which the map's gate refuses ("No PR leaves a multi-write action or a rule the other layer owns in the client"). `properties.Create` and `subjectvocab.AppendBinding` both take the transaction, so the engine can write both in one; the row adds a field to `CreatePropertyRequest`, which fails the quick fit list.
- **S20-21Q settles one wording call:** the row reads the Source's title, then the graph's name and the surface, joined as a record's section is. The user asked for the Source to be named; the order and the join are the writer's, taken from the breadcrumb.
- **Spike 19 opened on `main` the same day** ([#1189](https://github.com/Jake-Robins-Studios/provenencia/pull/1189)) and was merged into the branch. The map names the files the two spikes share and which row rebases; Spike 19's map points there. No PR waits on the other spike. A card's row in Spike 19 discards typed text on a click off the card, by that spike's own rule, so this map's open-draft rule is said to bind the pages S20-10 names.
- **Two audit items were already true on `main`,** found when the ideas folder was checked against the code (2026-12-07). L19: `c13f37d` (S18-33) had removed the tracked `.pyc` and ignores `__pycache__/`, so S20-16Q lost that clause and its `.gitignore` change. L14's composer part: `CitationComposerAuthoring.typeRank` already reads `EvidencePrimaryKind.allCases`, so the parked idea section was deleted and S20-12's Not-this-PR line no longer names it.

## Cost

Map: 7,179 words at round 1, 9,229 at the verdict, 10,096 after the user's answers (S20-19 with its scope entry, and five rules), 10,072 after the two audit items that were already true came out, 11,683 after the six idea items came in, 11,974 with the paragraph on Spike 19. The growth is two new rows with their scope entries (S20-17Q, S20-18), the caller and guide lines the reviewers asked the Changes and Context lines to name, and the verify rule. It was not trimmed.

| Round | Reviewer | Model | Tokens |
| --- | --- | --- | --- |
| 1 | maintainability | as the `pr-reviewer` agent defines | 131k |
| 2 | maintainability | as the `pr-reviewer` agent defines | 156k |
