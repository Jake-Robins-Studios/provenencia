# App-wide audit (2026-12-07)

The findings behind Spike 20. An area audit of the whole app through the five [`review-pr`](../../../.agents/skills/review-pr/SKILL.md) lenses, with most weight on Spike 17's organizations: the organization kind, memberships, Promote, the Organization page and list, search, working labels, and the Person page's Affiliations and Timeline rows. Twelve fresh read-only reviewers each took one slice; the session that ran the audit then checked every high and medium item again, by reading the code or re-running the proof. A finding marked **proved** was shown with a throwaway test or command kept outside the repo; **traced** means a path read through the code; **verified** means the named lines were read and say what the item says. Line numbers are as of `97fae4f`.

Items keep the audit's labels: `H` high, `M` medium, `L` low. The user triaged them the same day: every high and medium item gets a PR except H4, and M1, which the user left as it is after the map review; a low item ships only inside a PR it shares files or a concern with; the rest are [parked](#parked) in idea files. The PR for each kept item is in the map's [Where the notes went](deployment-plan.md#where-the-notes-went).

**What held.** The mechanical checks pass on `97fae4f`: the strings lint (2,129 keys), the guidance-names check, `go vet -tags fts5` and `gofmt`. Two membership links of the same role between one person and one organization count once (1.875), as S17-07's D-5 says.

## Kept items

### H1 — Search fails on a note with accented letters

- **Where.** `core/search/registry.go:355` (`snippetAround`, reached from `matchFields` at `:328`); `api/ffi/handlers/search_catalog.go:41`.
- **Wrong result.** `snippetAround` finds the query word in `strings.ToLower(value)` and cuts the original text at those byte offsets, and it cuts a long value at `value[:maxLen]`. Lower-casing changes the byte length of some letters, and a byte cut can fall inside a letter, so the snippet is not valid UTF-8. `proto.Marshal` then refuses the whole reply: every search whose results include that note fails with an error, for any query that reaches it.
- **Proof.** Proved. A Source note "Registres paroissial: sépulture d'Hélène Côté, née à Québec en 1802" and the query `quebec`: `err=string field contains invalid UTF-8 code=internal.unknown`. A note of `"İ"×12 + " zemblanity"` gives an invalid snippet; `"Ⱥ"×30 + " zemblanity"` panics with `slice bounds out of range [83:71]`.
- **Fix.** Find the word by walking the original text with the fold the field match already uses (`valuecompare.TextKey`), and cut between letters, as `firstChars` does in `core/search/fts.go:74`. The cut itself is valid text, so no handler repairs a string afterwards. Failing test: `TestNoteSnippetIsValidUTF8`, the three notes above, expecting a reply and `utf8.ValidString(snippet)`.
- **Origin.** Older than Spike 17.

### H2 — A web address is stored in lower case, path and all

- **Where.** `core/urlshape/urlshape.go:30` (`Canonical` returns `strings.ToLower(typed)`); `OpenHref` at `:38`; `core/database/sourcemetadata/sourcemetadata.go:1472` (`normalizeValue` stores it); `core/urlshape/urlshape_test.go:83` (`TestCanonicalLowercases` holds it).
- **Wrong result.** `https://drive.google.com/file/d/1AbCdEfGhIjK/view` is stored and opened as `…/1abcdefghijk/view`. Paths and query strings are case-sensitive on most servers, so the link opens the wrong page or none, and the typed address is gone.
- **Proof.** Proved by the test that holds the behaviour.
- **Fix.** Lower-case the scheme and the host only; keep the path, query and fragment as typed. Values already stored stay as they are: no migration carries stored data.
- **Origin.** Older than Spike 17.

### H3 — One shared person with two roles counts as two members

- **Where.** `core/graphalign/align.go:639` (`segments` adds one `segmentcompare.Result` for each layer link); `core/connectrules/connectrules.go:109` (`membership_role` is part of the association key, so two roles are two links).
- **Wrong result.** S17-07's rule (D-5) is that one shared member only offers a household and two place it. A person recorded in a household as both "member" and "head" reaches the bar alone: the 1911 household is placed on the 1901 one at 3.250 on one shared person. A stranger's household that shares that one person merges without the researcher choosing it.
- **Proof.** Proved: score 3.250, placed; with the role recorded once, 1.875, offered.
- **Fix.** Keep the best result for each neighbour: `segments` reads the groups `groupLinks` already builds in `layerAdj` and adds one result for each neighbour. Re-run the `promotealign` and `graphalign` ranking tests. Failing test: a row in `TestOrganizationsPromote`, "one shared member in two roles offers it", which uses `evidencelayertest`'s `Membership(src, art, person, org, role)` with a second role created with `propertyterms.Create`; it expects the household not placed and offered at 1.875.
- **Origin.** S17-07 ([#1127](https://github.com/Jake-Robins-Studios/provenencia/pull/1127)); S18-23 ([#1147](https://github.com/Jake-Robins-Studios/provenencia/pull/1147)) grouped nominations by neighbour and left the scoring per link.

### H5 — A link inside a PDF opens with no check

- **Where.** `macos/App/Features/ArtifactViewer/ArtifactPDFViewport.swift:116` (`PDFView()` with no delegate; no `pdfViewWillClick(onLink:with:)` anywhere); `ArtifactRegionOverlay.swift:126` (`hitTest` returns nil when no tool is armed, so clicks reach the PDF); `macos/App/Resources/Provenencia.entitlements` (the app is not sandboxed).
- **Wrong result.** A PDF is a file from outside: a downloaded record, a scan someone sent. PDFKit opens whatever a clicked link names through the system, so a link with a `file:` or an app-specific scheme runs with the researcher's full rights. Nothing in the app sees or limits it. The security lens (`lenses/security.md:129`) already names the sink; no guard was written.
- **Proof.** Traced. To be confirmed on a Mac with a PDF holding one `https:` and one `file:` link.
- **Fix.** A `PDFViewDelegate` that takes every link click: a web address goes through the engine's `urlshape.OpenHref`, as a metadata value's link does; anything else is dropped.
- **Origin.** Older than Spike 17.

### H6 — The domain documents do not know organizations

- **Where.** `docs/interpretation-layer-data-model.md:778` (lists what an association can model "without adding bridge tables", and never says "organization"); `docs/conclusion-layer-data-model.md:312` ("Primary kinds (`person`, `event`, `place`)… Association kinds (`location`, `participation`, `relationship`)"); `docs/catalog-caches.md` (no mention of an organization).
- **Wrong result.** The rules Spike 17 decided live only in its plan folder: the membership window and its one owner (`persondetail` `membershipWindow`), and the organization type registry (`core/database/persondetail/organizationtypes.go`, "nothing outside the registry compares a type to `household`"). When S17-99 archives the folder, the next planner reads domain documents that describe three kinds and no memberships.
- **Proof.** Verified.
- **Fix.** Spike 17's close, the same day, moved the organization model into the conclusion layer document as ["Organizations and households"](../../conclusion-layer-data-model.md#9-organizations-and-households) and corrected its kinds list. What it left is S20-15Q's: the passage in the interpretation layer document, and the caches document's rows for what an organization's writes move.
- **Origin.** Spike 17.

### M1 — Two organizations with the same name merge at the strong band

- **Where.** `core/matchregistry/subject.go:26` (an organization's name agrees at 3, its type at 0.5); `core/graphalign/align.go:670` (a membership whose person is placed elsewhere adds no conflict).
- **Wrong result.** Two unrelated graphs that each record a "Royal Air Force", or a "Smith household", are proposed as one at 4.875, strong, with no member in common, and a membership whose person is known to be someone else does not count against it. S17-07's AC-1.5 chose "one name places it" before households had names.
- **Proof.** Proved: 4.875 with no shared member.
- **Fix.** None in this spike. Left as it is (user, 2026-12-07): a matching name alone still auto-selects an organization, as S17-07's AC-1.5 chose. The two changes weighed, a name that is only a suggestion and members that can veto it, are [parked](#parked) with the case. A household meets this only when its name is cited as an organization name; typed as a research label, as the conclusion layer document says, it is not compared.
- **Origin.** S17-07 (AC-1.5, D-4).

### M2 — A typed name that starts like a kind word is not searched

- **Where.** `core/search/registry.go:140` (`readKindWords`; `kindWordMinPrefix = 4`); `.agents/skills/add-searchable-kind/SKILL.md:53`.
- **Wrong result.** A word that is a kind word, or the first four letters of one, is taken as a hint and matched against no text. "Even Hansen" returns Ada Hansen beside Even Hansen as equal matches ("even" starts "event"); "Mary Place" treats Mary Smith as a full match. Names such as Even, Place, Peop… and Orga… cannot be searched for.
- **Proof.** Proved with four promoted persons.
- **Fix.** Decided (user, 2026-12-07): the word stays text as well as a hint, and the start of a kind word keeps working. A record whose own text holds the word ranks above one that matches only the other words. Reading only a whole kind word as a hint was refused.
- **Origin.** S17-10 ([#1141](https://github.com/Jake-Robins-Studios/provenencia/pull/1141), USR-4 and USR-5).

### M3 — The breadcrumb and the history menu keep a record's old title

- **Where.** `macos/App/Features/Workspace/WorkspaceLocationLabels.swift:41` (a record's leaf is `location.title ?? location.ref`); `WorkspaceToolbar.swift:232` (calls `labels(for:)` without `names`); `LocationNames` (`:5`) has live names only for a Source, a graph and a Source type.
- **Wrong result.** Open an organization from a list while it shows its ref, give it a working label, and the breadcrumb and the Back menu still read `ORG-1`. The same holds for a person, an event or a place whose title changes while its page is open or in history. Reachable for every kind since S17-14's label editor.
- **Proof.** Traced. Failing test for `WorkspaceToolbarBreadcrumbTests`: `organizationCrumbReadsTheLiveTitle` seeds `store.seededConclusionDetails["org-1"]` with the label "Smith household", opens `.organizationDetail(entityId: "org-1", ref: "ORG-1", title: "ORG-1")`, and expects the last crumb and `labels(…).leaf` to read "Smith household".
- **Fix.** A `conclusionTitle` slot in `LocationNames` that reads the cached page summary through `ConclusionSummaryDisplay.titleSource`, joined with `liveLabel(live:carried:)` like the other three.
- **Origin.** Older; reachable since S17-14 ([#1122](https://github.com/Jake-Robins-Studios/provenencia/pull/1122)).

### M4 — A membership with one known end shows a bare year

- **Where.** `macos/App/Platform/DateRowDisplay.swift:71` (`span`'s one-sided arms) and `:103` (`.span` ignores `openLow` and `openHigh`); `macos/App/Features/Conclusions/PersonAffiliationsSection.swift:121`; Go sends `DatingSpan{Low, OpenHigh: true}` (`core/valuecompare/dating.go:59`); `DateRowDisplayTests.swift:42` holds "1985" and "2015".
- **Wrong result.** A membership known only to have begun in 1985 reads "1985", the same as one dated to that year. A researcher cannot tell "joined in 1985 and still a member" from "a member in 1985".
- **Proof.** Traced. Failing test: `aOneSidedMembershipSaysWhichSideItBounds`.
- **Fix.** "from 1985" and "until 2015" through the two strings a dated event's row already uses (`L10n.Dates.rowFromFormat`, `rowUntilFormat`); no new date strings. An Event's row with one known end reads the same way (user, 2026-12-07).
- **Origin.** S17-11, S17-21.

### M5 — Back to a deleted Evidence graph shows nothing, or the wrong error

- **Where.** `macos/App/Features/EvidenceGraph/EvidenceGraphView.swift:77` (`.leavesForSectionRoot(when: model.graphIsGone)` with no notice); `Promote/PromoteModel.swift:155` and `PromoteView.swift:67` (no gone check); `core/database/promotealign/promotealign.go:125` (a missing graph is `promote.ErrInvalid`, shown as "This subject can't be promoted.").
- **Wrong result.** Delete a graph from its Source page, then go Back to it: the page jumps to the Sources list without a word. Back to its Promote page stays there with an error about a subject and a Try again that can never work.
- **Proof.** Traced.
- **Fix.** Both pages read `session.evidenceGraphPresence(id:).isGone` and leave through `leavesForSectionRoot(when:notice:)` with a notice that says the Evidence graph was deleted, as a deleted Source type's page does when it cannot name its type (`goneNoticeUnnamed`). The notice cannot name the graph: a page reached by Back is built new, and the name is gone with the graph.
- **Origin.** Older than Spike 17.

### M6 — Creating a Property cancels a held leave

- **Where.** `macos/App/Features/Properties/PropertiesView.swift:742` (`onConfirm` runs `submitCreate` in a `Task` and then `navigation.go(to:)`) and `:101` (the combo box's add); `WorkspaceNavigation.swift:178`; `WorkspaceLeaveCheck.swift:126`; the kit README at `:248`; S18-05's plan, Out line 93.
- **Wrong result.** With a leave held behind the create sheet (press Back, then finish the sheet), the create's own navigation replaces the held one, so the researcher lands on the new Property and the leave they asked for is dropped. Every other create sheet uses `goAfterSaveFromHere()`; S18-05's plan said Properties had no such caller.
- **Proof.** Traced.
- **Fix.** The sheet saves through `pvFormDialog(isPresented:…onSave:)` with `let goAfter = navigation.goAfterSaveFromHere()` and returns `{ goAfter(location) }`; the combo box's add captures `goAfterSaveFromHere()` before its `Task`.
- **Origin.** Older; exposed by S18-05.

### M7 — "Add field" discards a field being edited

- **Where.** `macos/App/Features/Metadata/MetadataModel.swift:238` (`openAdd` calls `draft.close()`); `MetadataView.swift:117` (the button is disabled only while adding); the same for a row click, `MetadataListPane.swift:68` and `MetadataModel.swift:204`.
- **Wrong result.** On the Metadata fields page, edit a field's name, then press Add field (or click another row): the typed text is gone with no question.
- **Proof.** Traced. Failing test for `MetadataModelTests`: `addFieldKeepsAnEditsTypedChanges`.
- **Fix.** When `draft.isDirty || draft.isSaving`, show the open editor and do not switch, as `SourceNotesSection.beginEdit` does (`:98`): refuse, show the editor, announce. The refusal becomes one method on `PVInlineDraft`, which `SourceNotesSection` moves onto, so no page copies it by hand.
- **Origin.** Older; S18-05 moved the draft and left the two ways in.

### M8 — A delete does not record the child rows it removes

- **Where.** `core/database/deleteimpact/release.go:60` (`ReleaseSnapshot` returns no changes) and `:288` (`releaseFile`); callers `core/database/observations/write.go:101`, `core/database/sources/sources.go:450`, `core/database/deleteimpact/facets.go:425` (`eraseObservation`) and the Artifact delete. `ReleaseReplaced` (`release.go:114`) returns a change for a value row, from an entity and a row map each caller passes, and none for a File.
- **Wrong result.** Deleting an Observation, a Source or an Artifact removes its date, name and depiction rows and its File row, and the audit log holds their creation with no deletion. `docs/audit-revision-history.md` §10 (rules 5 and 7) and `docs/catalog-deletes.md:30` say every removed row is recorded. History reads as if the values still exist.
- **Proof.** Proved: `date value row after delete: rows=0 audit creates=1 deletes=0`. Failing test: `TestValueRowDeleteIsAudited` deletes an Observation that owns a date value and expects an `audit_changes` delete row for the value's id.
- **Fix.** Each owned table is declared once beside `ownedPlan`: its entity, from `effects`, and its row map (`datevalues.RowMapTx`, `namevalues.RowMapTx`, `depictionvalues.RowMapTx`, and a File's field map). `ReleaseSnapshot` and `ReleaseReplaced` read the declaration and return a `rowchange.Deleted` for each child row and File they remove, and their callers pass them on. A gate so it stays fixed (S20-18): in verify mode, SQLite's update hook counts the rows a write adds and removes, and the write fails when an audited table's counts differ from its recorded changes, in the `go-verify` leg the gate already runs over every suite.
- **Origin.** Older than Spike 17.

### M9 — One damaged File row hides its Source page

- **Where.** `api/ffi/handlers/artifacts.go:288` (`artifactProto` returns the error of `files.Lookup` and `files.ReadRelPath`); `core/database/files/files.go:58`; `UpdateArtifact` calls it after its commit.
- **Wrong result.** With one File row whose checksum is not a checksum, or an Artifact pointing at a File row that is gone, the Source page does not open, and renaming that Artifact saves and then reports failure. S18-18 fixed this for an original that cannot be read; a damaged row takes the same path and was missed.
- **Proof.** Proved: `bad checksum: UpdateArtifact err=files.invalid ; stored label="Renamed" ; GetSourceWorkspace err=files.invalid`; a dangling file id gives `sql: no rows in result set` on both.
- **Fix.** A bad or missing File reads like a stored type off the allowlist: one tolerant parse in `core/database/files`, the one `RelPaths` already makes for each row, gives no path and no error, and every reader of a File's path uses it. The Artifact row then shows with a plain tile, and the read `UpdateArtifact` makes after its commit succeeds. Every other write handler that reads after its commit gets one helper in S20-19 (user, 2026-12-07).
- **Origin.** Older; S18-18 ([#1133](https://github.com/Jake-Robins-Studios/provenencia/pull/1133)) covered one of the ways.

### M10 — Opening a PDF reads every page's text on the main thread

- **Where.** `macos/App/Features/ArtifactViewer/ArtifactViewerModel.swift:305` (`documentHasTextLayer` reads `page.string` for each page until one has text), called from `applyLoaded` (`:215`) and `:369`; the class is `@MainActor`.
- **Wrong result.** A scanned book with no text layer has every page's text extracted before the viewer shows, on the thread that draws the window. The size of the stall grows with the page count.
- **Proof.** Traced; not measured.
- **Fix.** Ask off the main actor, stop at a page cap, or ask only when Find opens.
- **Origin.** Older than Spike 17.

### M11 — Visited Source pages are never dropped from the session cache

- **Where.** `macos/App/Features/Workspace/Session/CatalogMutation.swift:143` (`isHiddenCapped` is true for a handle and an Evidence graph only); `CatalogQueryRegistry.swift:287` (`.sourceWorkspace`, deleted with `.source`) and `:396` (`.typeSuggestions`); `WorkspaceSession.swift:338` (`trimHiddenEntities`).
- **Wrong result.** The cap of 50 hidden entities counts persons, events, places, organizations and graphs. A Source page's cached value, which can hold 500 Artifacts, stays for the life of the window: a session that walks 3,000 Sources keeps them all, and every write is applied to each.
- **Proof.** Traced. Failing test for `WorkspaceSessionTests`: `hiddenSourcePagesCountTowardTheCap`.
- **Fix.** Every key that is deleted with an entity counts toward the cap (`deletedWith != nil`, read from the registry), so `.source` and `.sourceType` count and the hand list `isHiddenCapped` goes. `docs/catalog-caches.md`'s Cap column, `docs/macos-client-patterns.md:103` and `add-workspace-place` say so.
- **Origin.** Spike 16's cap (D-5); S18-10 ([#1106](https://github.com/Jake-Robins-Studios/provenencia/pull/1106)) added graphs and left Sources out.

### M12 — A kind is still a hand-kept entry in three places

Spike 17's rule is that kinds are data. Three parts of the code still list them by hand, and share no files:

- **(a) Swift record places.** About fifteen entries for each kind: `Session/PlaceID.swift:20`, `WorkspacePresentationID.swift:20`, `PlaceRegistry.swift:182`, `WorkspaceDestinationHost.swift:116`, `:163` and `:184`, `CatalogQueryKey.swift:67` and `:155`, `CatalogQueryRegistry.swift:545`, `WorkspaceLocation.swift:207`. `PrimaryKindDescriptor.swift:4` still says there are four. S17-08 (D-12) and S17-09 (D-4) chose the per-kind shape. Fix: `.conclusionList(EvidencePrimaryKind)` and `.conclusionDetail(…)`, specs and locations built from `allCases`, a kind's place facts on `PrimaryKindDescriptor` with no new per-kind type, and the checklist kept in `add-seeded-vocabulary`'s "Adding a primary kind".
- **(b) The list summaries.** `core/database/conclusionsummaries`: `compose.go:547` (persons), `:598` (events), `:625` (places), `organizations.go:58`; `compose.go:385` (`readerByKind`); `order.go:207`; seven row methods repeated in four files. `kindReader` and `readerOf` (`compose.go:303`) already compose the four kinds. Fix: a kind's sort and a shared row head move onto that entry, with no second spec type.
- **(c) Event title rules, once for each kind of participant.** `core/eventtitle/eventtitle.go:28` and `:146`, `api/ffi/handlers/event_titles.go:16`, `core/database/searchindex/handles.go:439`, `macos/App/Platform/EventTitleDisplay.swift:47`, and `EventTitleRule` values 9 to 11 in `api/proto/engine.proto`. Fix: one count rule (one, a couple, et al.) with the participants' kind as a part of the title.

- **Wrong result.** None a researcher sees. The next kind costs the same forty hand edits the fourth did, and a missed one is a page that does not open or a title that reads differently in search.
- **Proof.** Verified.
- **Origin.** Spike 17.

### M13 — The guides for adding a kind are out of date

- **Where.** `.agents/skills/add-seeded-vocabulary/SKILL.md:145` (its table leaves out `LayerMatch` (`core/vocabkey/vocabkeytest/vocabkeytest.go:12`), the shortlist, event titles, `GalleryKeys`, `kindFacts` and `connectrules`); `.cursor/rules/seeded-vocabulary.mdc:3` and `:11` (names a `subjecttypes/` registry file that does not exist; the seed is `core/database/subjectvocab/registry.go`; the globs miss `core/database/subjectvocab/**`, `core/vocabkey/**` and `core/connectrules/**`); `scripts/check-patterns.py` (no trap for `case vocabkey.Person` and its siblings).
- **Wrong result.** An agent adding a fifth kind follows the skill, misses six registries, and the rule file that should load for those folders does not.
- **Proof.** Verified.
- **Fix.** The table lists every registry a kind joins; the rule names the real file and globs; a `vocabkeytest` layer and a guard test for each per-kind table that has none (S20-17Q). The map review dropped a `check-patterns` trap for a `case` on a kind key: ten correct comparisons would match it, and it would not see a table with a missing entry.
- **Origin.** Spike 17.

### M14 — Reviewer routing misses engine folders

- **Where.** `scripts/route-reviewers.py:43`.
- **Wrong result.** A PR that changes only `api/libprovenencia`, `core/onboarding`, `core/writes`, `core/eventtitle`, `core/connectrules`, `core/hops`, `core/vocabkey`, `core/workspacelocation`, `core/datevalue`, `core/namevalue` or `core/ref` gets no security or performance reviewer, and `core/search` gets performance only though it parses typed text. S18-32 made an unrouted folder a finding; these were not in its list.
- **Proof.** Verified against the tables.
- **Fix.** Route them, and have the script check that every folder with Go code under `core/` and `api/` is routed or on an exempt list; add this audit's [review classes](#review-classes) to the lenses.
- **Origin.** Older than Spike 17.

### Low items that ride a kept PR

| Item | What | Rides |
| --- | --- | --- |
| L1 | An event's organizations are ordered by the organization's ref on a graph card (`core/database/grapheventtitles/grapheventtitles.go:253`) and by the association's ref in the summaries (`conclusionsummaries/compose.go:1191`, `graphcache/follow.go:11`), so "A and B" can read "B and A" between a card and a list (S17-12) | S20-14 |
| L5 | The member rule takes no account of an organization's size, and `docs/matching-model.md` does not say so | S20-05 |
| L6, in part | A NUL in a query returns SQLite's raw error (`core/search/fts.go:90`; `tokenize`) | S20-01 |
| L9, in part | (a) The first metadata value on a Source creates its layout row with no audit change (`core/database/sourcemetadata/sourcemetadata.go:169`, `Set` and `layoutAppend`). (b) Attaching a file is two commits (`api/ffi/handlers/artifacts.go:221`, `IngestArtifactFile`): a stop between them leaves a File row no Artifact points at | (a) S20-04, (b) S20-03 |
| L13 | Copy that cannot be translated or reads wrong: the Timeline's "via" line is built from two views (`PersonTimelineSection.swift:393`); Promote's "· no organization name" (`PromoteView.swift:289`); "This organization has no organization name" (`L10n.swift:226`); `promote.page.mapRestHint` lists the kinds by hand (`:1838`); "1 Promote decision" for a typed label (`:1824`); stale translator comments (`:11838`, `:130`, `:158`, `:186`, `:214`) | S20-08 |
| L14, in part | One-off kind checks: `grapheventtitles.go:96` and `:136` special-case a place; `promotealign/titledbyref.go:76` asserts an event's row type; `ConclusionPageSection.swift:48` compares to `.person`; `L10n.swift:10735` `goneNotice(section:)` switches on the section | S20-14, S20-13, S20-12, S20-12 |
| L15 | Dead code and stale comments: `deleteimpact.ReleaseOwned` (`release.go:84`), taught by `add-catalog-delete/SKILL.md:90`, `.cursor/rules/catalog-deletes.mdc:11` and `docs/catalog-deletes.md:10`; `conclusionsummaries.PlacesByIDs` (`compose.go:622`), which only tests call; `invalidateAll(matching:)`, which nothing calls, and `resetForInvalidation()`, which only three tests call (`WorkspaceSession.swift:667`, `QueryHandle.swift:205`); comments that leave out `membership_role` (`connectrules/filing.go:56`, `connectrules.go:333` and `:366`); comments that say three kinds (`workspacelocation.go:45`, `add-audit-scope/SKILL.md:28`, `ConclusionDetailPage.swift:84`, `CatalogQueryFollows.swift:7`, `GenealogyStore.swift:1128`); `use-catalog-session/SKILL.md:62` | S20-04, S20-13, S20-11, S20-15Q |
| L17, in part | The omnibar clears its query after Keep editing (`OmnibarResultsModel.swift:79`); a failed Property create is announced twice (`PropertiesView.swift:486` and `:831`); deleting a note while another is being added does nothing and says nothing (`SourceNotesSection.swift:151`); the Move dialog's target memo is kept for each origin Source (`SourceMoveModel.swift:71`, `WorkspaceSession+Derived.swift:21` and `:149`) | S20-10, S20-10, S20-10, S20-11 |
| L16, in part | No Go test drives `CreateCitedBridge` through a Membership or an Organization participation, or through their refusals. Parked at first; pulled in on 2026-12-07, after S20-19 was cut and changed that handler | S20-19 |
| L19 | `scripts/__pycache__/route-reviewers.cpython-39.pyc` is tracked, and nothing ignores `__pycache__/` | None. `c13f37d` (S18-33, 2026-12-06) removed the file and ignores the folder; it reached this branch when `main` was merged |

## Parked

Parked by the user's rule, 2026-12-07: an item no Spike 20 PR overlaps goes to an idea file of its theme.

| Item | What | Idea file |
| --- | --- | --- |
| M1 | A matching name alone auto-selects an organization, and nothing can count against the name (user, 2026-12-07: left as it is for now) | [`organizations-later.md`](../../ideas/organizations-later.md#a-name-alone-auto-selects-an-organization-audit-m1) |
| H4 | The metadata board discards typed text when another row is opened (user: deferred to the board's redesign) | [`metadata-board-redesign.md`](../../ideas/metadata-board-redesign.md) |
| L2 | A membership window whose start is after its end still overlaps an event that spans it | [`organizations-later.md`](../../ideas/organizations-later.md) |
| L3 | The Timeline reads about twelve queries for each organization, and a via row repeats every member | [`person-page-performance.md`](../../ideas/person-page-performance.md) |
| L4 | Un-promoting a hub takes 0.8 to 1.4 s; a new spelling on a 300-event organization re-indexes every event | [`performance-possibilities.md`](../../ideas/performance-possibilities.md) |
| L6, the rest | A research label accepts line breaks and control characters; no write path has a rule for them | [`text-input-rules.md`](../../ideas/text-input-rules.md) |
| L7 | A research label is read by VoiceOver as if it were a name | [`voiceover-followups.md`](../../ideas/voiceover-followups.md) |
| L8 | Sign out and Close project discard drafts before their own question | [`unsaved-work-followups.md`](../../ideas/unsaved-work-followups.md) |
| L9 (c), L11, L18 | The thumbnail pass reopens a closed project; an identity file that cannot be read still locks the researcher out; `database.Open` migrates before it locks and verifies | [`project-open-and-close.md`](../../ideas/project-open-and-close.md) |
| L10 | A file's quarantine mark is dropped on ingest and on Open | `file-quarantine.md`; pulled back in as S20-34Q (2026-12-16), the file deleted |
| L12 | A value the client does not know reads as a safe default: an unknown delete gate as "ok", an unknown section as Sources, an unknown hit kind as "Source" | [`unknown-wire-values.md`](../../ideas/unknown-wire-values.md) |
| L14, the composer's part | Withdrawn 2026-12-07: not a finding. `CitationComposerAuthoring.typeRank` reads its order from `EvidencePrimaryKind.allCases`, so no rank is kept by hand | None |
| L16, the rest | No budget for the Organizations list, a 60-graph Done or a hub un-promote | [`performance-tests.md`](../../ideas/performance-tests.md) |
| L17, the rest | Saving a credibility assessment with no grades says nothing | [`source-page-followups.md`](../../ideas/source-page-followups.md) |

## Review classes

Each kept item that a plan or PR review should have caught, as the class its lens did not ask about. S20-16Q writes one line for each class into the lens's Known traps.

| Class | Item | Lens |
| --- | --- | --- |
| A rule stated for each neighbour, tested with one link a neighbour: test a neighbour joined twice with different keys | H3 | conformance |
| Offsets found in a transformed copy of a string and used on the original | H1 | security |
| A trap added to a lens without a grep for the guard it asks for | H5 | security |
| A normalizer that changes what a value means, not only how it is written | H2 | conformance |
| A write that changes a record's title: list every place the title is drawn, a `WorkspaceLocation`'s carried title included | M3 | conformance |
| An Out line that rests on a claim about callers nobody checked | M6 | `review-plan` |
| An action inside a page that replaces an open draft | H4, M7 | user experience; `review-plan` |
| A domain rule decided in a spike plan and never moved to the domain document | H6 | maintainability |
| A read that survives one way a row can be damaged: list the other ways | M9 | security |
| A cap that names some of the per-entity kinds: ask which kinds it leaves uncounted | M11 | performance |
| A write helper that writes an audited table and returns no change | M8 | conformance |
| A budget fixture whose rows skip the costly branch | L3 | performance |
| A deleted record handled on one of the pages that can show it | M5 | user experience |
| A plan that adds an entry to a per-kind list in a spike whose rule is that kinds are data | M12 | `review-plan` |
| A word of the query the engine reads as a command: list real names it collides with | M2 | `review-plan` |
