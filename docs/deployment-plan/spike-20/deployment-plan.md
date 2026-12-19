# Deployment plan — Spike 20

Spike 20 is an odds-and-ends spike ([odd and even spikes](../README.md#odd-and-even-spikes)): fixes and refactors in batches, each a slice with its own Check. Batches 1 to 7 (2026-12-07) take the [app-wide audit](app-audit.md) of the same day: an area audit of the whole app through the five [`review-pr`](../../../.agents/skills/review-pr/SKILL.md) lenses, weighted toward Spike 17's organizations. The user's triage (2026-12-07): every high and medium item gets a PR except H4, which waits for the metadata board's redesign, and M1, which the user left as it is after the map review; items that share files or one concern are one PR; a low item ships only inside a PR it overlaps; every other low item is parked in an idea file of its own theme. Batch 9 (2026-12-10) takes [`ideas/catalog-query-layer.md`](#where-the-notes-went): the client mutations still sent beside a write's effects. Batch 10 (2026-12-11) gives the Artifact sheet's edit mode the file field its add mode has, from the user's report that a file cannot be added to an Artifact after it is made. Batch 11 (2026-12-11) takes `ideas/conclusion-list-name-badge.md`: the Conclusion lists drop their +N badges. Batch 12 (2026-12-11) takes [the gallery viewer's whole picture](gallery-viewer-whole-image.md) from the ideas folder. Batch 13 (2026-12-16) takes the as-of on a Place from `ideas/event-as-of-followups.md`; the file's other idea, hiding the as-of on instantaneous event types, is descoped. Batch 14 (2026-12-16) takes the audit's L10 back from `ideas/file-quarantine.md`, without the record the idea proposed: every copy that leaves the store carries the quarantine mark. Batch 15 (2026-12-16) takes the first section of `ideas/graph-cache-followups.md`: the kinship cache drops its results through declared inputs, as the other keyed entries do. Batch 16 (2026-12-16) takes the same file's second section: a value's rich slots are declared once, as S14-36 did for its text, integer and boolean. Batch 17 (2026-12-16) takes its third: only Provenencia's own title Properties name a record on the Evidence graph, as on the Conclusion pages. Batch 18 (2026-12-16) takes its fifth: the loop check's read of filed links counts a link under the one term it was filed with. The file's fourth section, a `part_of` connect reading every filed link, was descoped the same day (about 2.5 µs a link, once per Promote save of a place link: no risk at this spike's scale), and its last, the graph index's read-only comment, was fixed on this map's branch; the file is deleted. The map review's findings and answers are in [the review](deployment-plan.review.md). Batch 19 (2026-12-16) takes the user's note from S19-16's manual check ([#1291](https://github.com/Jake-Robins-Studios/provenencia/pull/1291), USR-1): a failed read of a list every page shares is one failure of the project, so the workspace reads those lists as the project opens and reports a failure once. Batch 20 (2026-12-17) takes the user's note from S19-31Q's manual check ([#1305](https://github.com/Jake-Robins-Studios/provenencia/pull/1305)): a dialog's checklist stops at a fixed height and scrolls inside a body that has room to spare. Batch 21 (2026-12-17) takes the user's report that a Person's reconciled name keeps as a given name a word another record gives as a nickname. Batch 22 (2026-12-17) takes `ideas/history-menu-labels.md`: the Back / Forward menu is wider, and its rows and the toolbar's breadcrumb read as one layered crumb list, each crumb cut on its own; the file's leaf-first and two-line directions are dropped (user) and the file is deleted. Batch 23 (2026-12-17) takes the user's call that an Evidence graph reads Promoted on the Sources list only once every card Promote can file is promoted. Batch 24 (2026-12-17) takes `ideas/retirement-and-career-events.md`: retirement is a seeded event type, apart from a membership's end; the file is deleted. Batch 25 (2026-12-18) takes the user's report that a marriage with no date and no place reads a bare "m." on the Family section. Batch 26 (2026-12-18) takes the user's report that Promote auto-selects a census's nameless people, and their births and residences, onto people of the same generation elsewhere in the tree. Batch 27 (2026-12-18) takes the user's report that a Timeline row reached through the Air Force lists other Air Force members who were not alive at the time: only a household lists its other members on such a row. Batch 28 (2026-12-19) takes the user's report that picking a target low on a long Promote page jumps the page to its first row: the dropdown `PVSelect` writes the keyboard focus when its menu opens on a click, the write misses on a window with nothing focused yet, and SwiftUI puts the focus on the page's first stop instead; the dropdown keeps the kit's menu (user, 2026-12-19) and handles focus and keys the way a macOS popup does.

**A brief covers one view.** A PR that adds, changes or removes chrome waits on a brief for each view it touches; a removal is gated too. Briefs and PR plans are written just before the PR ([`add-design-brief`](../../../.agents/skills/add-design-brief/SKILL.md), [`plan-pr`](../../../.agents/skills/plan-pr/SKILL.md)). A bugfix or a behavior change with no new chrome is not gated. Only S20-29 to S20-33, S20-42 and S20-43 are gated, on S20-D1 to S20-D6, S20-D8 and S20-D9 ([Design track](#design-track)); S20-30 waits on two, one per view. S20-D7 was waived (user, 2026-12-18): S20-39 draws only a toast and Empty states the kit already has.

## Status

**Open.** Per-PR status is the [PR map](#pr-map).

> **Goal of this spike:** what the 2026-12-07 audit found is put right, each batch landing on its own.

## Goal (dogfood bar)

**By spike close**, each of these is true on a real project. A batch adds its outcomes here when it is cut.

**Batch 1 — Search and web addresses** (user, 2026-12-07):

1. **Search finds a note with accents.** A Source whose note reads "sépulture d'Hélène Côté, née à Québec en 1802" is found by `quebec` and by `Québec`, with a snippet that reads as text. No query returns an error because of what a note, a title or the query itself holds. "Soby-Kirke" finds a Source titled "Søby Kirke register".
2. **A name that looks like a kind word is searched.** "Even Hansen" lists Even Hansen above Ada Hansen, and "Mary Place" lists Mary Place above Mary Smith.
3. **A web address keeps its case.** `https://drive.google.com/file/d/1AbCdEfGhIjK/view` typed into a URL field is stored and opened exactly so; `HTTPS://Example.COM/Record` is stored as `https://example.com/Record`.

**Batch 2 — File rows and the audit trail** (user, 2026-12-07):

4. **A damaged File row costs one tile.** With one File row whose checksum is not a checksum, or an Artifact whose File row is gone, the Source page opens with a plain tile for that Artifact, and renaming it saves with no error. An attach that is stopped halfway leaves the Artifact with its file, or neither.
5. **History records what a delete removed.** After deleting an Observation that has a date, a Source that has Artifacts, or an Artifact, the audit log holds a delete for each date, name, depiction and File row that went. The first metadata value on a Source records its layout row. The suite's verify run fails when a write adds or removes an audited row with no change recorded.

**Batch 2, added from the map review** (user, 2026-12-07):

16. **A save that landed is never shown as failed.** When a write's commit lands and the read for its reply then fails, the app treats the save as done: the page reloads what it shows, and no error asks the researcher to save again.

**Batch 2, added from the ideas folder** (user, 2026-12-10: [`audit-row-maps.md`](#where-the-notes-went)):

18. **A layout row reads the same in history whichever action made it.** On a board with no layout row for a field, dismissing that suggested field, or dragging it into an order, records the row's place and whether it is dismissed, as saving the field's first value already does.
19. **A delete and its create record the same columns, from one function.** Deleting a note, a metadata value or layout row, a Citation, an Evidence graph or its Artifact link, a credibility assessment or a type's property records the row through the function its create records it with. A column added to one of those tables is one edit, and a test fails when a delete and its create record different columns. History reads as it does today.

**Batch 3 — Organizations in Promote** (user, 2026-12-07):

6. **Promote auto-selects a household on two shared people, not on one.** On the Promote page, a 1911 household that shares one person with a household already in the project, each recording that person as both member and head, lists that household among the row's choices and leaves the row on "Select where this promotes".

**Batch 4 — PDF viewer** (user, 2026-12-07):

7. **A PDF's link opens only a web address.** In a PDF Artifact, a click on an `https:` link opens that address in the browser as written; a click on a `file:` link, or any other scheme, does nothing.
8. **A scanned book opens without a stall.** A 2,000-page PDF with no text layer shows its first page with no page text read on the main thread.

**Batch 5 — Titles, dates and typed work** (user, 2026-12-07):

9. **A new title shows in the crumbs and in history.** Open an organization that reads `ORG-…`, give it a research label: the breadcrumb and the Back menu read the label. The same for a person, an event and a place. Two Sources whose graphs are both named "Default" read apart in the Back menu: each graph's row names its Source.
10. **A membership says which side it bounds.** A membership known from 1985 reads "from 1985", and one known to end in 2015 reads "until 2015"; an Event or a Place period with one known end reads the same way. The Timeline's "via" line, Promote's unnamed organization and the Promote hints read as whole sentences a translator can reorder.
11. **A deleted graph says so.** Delete an Evidence graph, then go Back to it or to its Promote page: the app shows the Sources list with a notice that says the graph was deleted.
12. **The Properties and Metadata fields pages keep typed work.** With a field's name being edited on the Metadata fields page, Add field leaves the edit open and says so, and a click on another field asks Discard changes?, as every move does. With a leave held behind the Property create sheet, finishing the sheet goes where the leave asked. Keep editing leaves the omnibar's query as it was typed. A new Property and the types ticked for it are saved together: when that save fails nothing is created, and Retry reports no duplicate.
13. **Source pages count toward the cache cap.** After visiting 60 Sources in one session, at most 50 hidden Source pages are cached. A deleted Evidence graph's cached citation lists and its pan and zoom go with it.

**Batch 6 — Kinds are data** (user, 2026-12-07):

14. **A kind is one entry, and an event's title is built once.** The app behaves as before. The record places in Swift, the list summaries in Go and the event title rule each read the kind list instead of naming each kind. A kind left out of a per-kind table (the shortlist's keys, the connect rules) fails a test.

**Batch 7 — Guidance and gates** (user, 2026-12-07):

15. **The documents, guides and gates know organizations.** The interpretation layer document and the caches document name organizations, as the conclusion layer document does since Spike 17 closed; `add-seeded-vocabulary` lists every registry a kind joins; `route-reviewers.py` sends `core/writes`, `core/connectrules`, `core/eventtitle`, `core/onboarding` and `api/libprovenencia` to a security or performance reviewer; a new folder under `core/` or `api/` that no reviewer route names fails the gate.

**Batch 8 — Timing tests** (user, 2026-12-07):

17. **CI never fails on time, and the Mac times every budget alone.** CI's two `go test` steps and the Xcode step run every timing test on a small fixture and check no time. `scripts/perf.sh` (run by `scripts/gate.sh`) on the Mac runs a `go-perf` step and a `swift-perf` step that time every budget at full size, one package or one test at a time, and prints each figure beside its last figure on `main`. A guard on an algorithm, such as locating an event at a busy place, fails on a count of rows reprojected on any machine.

**Batch 9 — Writes say what they changed** (user, 2026-12-10: [`catalog-query-layer.md`](#where-the-notes-went)):

20. **A delete or a create reaches every cached list through its effects.** Deleting an Artifact drops its row from its Source page, adding or copying a Source adds its row to the Sources list once, and deleting a Person drops the row from the Persons list with no list read. The app looks as it did.
21. **A relabel or a type change reloads only the Source pages it changed.** Relabelling a metadata field reloads the visited Source pages that show the field, and no other page; moving a Source to another type reloads that Source's page and its type counts. Saving a Source type's citation formats leaves the Metadata fields list unread.

**Batch 10 — A file for an Artifact made without one** (user, 2026-12-11):

22. **The Artifact sheet adds a file to an Artifact that has none.** Open an Artifact that was added with no file, from its row's Edit or its placeholder preview: the sheet shows the same file field the add sheet shows. Drop a scan on it and Save: the row shows the scan's thumbnail and the label typed in the same sheet. A refused file leaves the label saved and says which file was refused. An Artifact that has a file cannot be given another from the sheet.

**Batch 11 — Conclusion lists show what was chosen** (user, 2026-12-11: [`conclusion-list-name-badge.md`](#where-the-notes-went)):

23. **A list row shows only what the reconciler chose.** A Place or an Organization with two kept names shows one title and no +1; a Person whose birth places compete ("York" against "Leeds") and an Event with competing places show one place and no +1, and so does that Event's row on the Person page's Timeline. VoiceOver reads no "more names" or "more places". The Person and Event pages still mark a competing place as mixed, and still list a record's other names.

**Batch 12 — The whole picture in the gallery viewer** (user, 2026-12-11: [design](gallery-viewer-whole-image.md)):

24. **The viewer shows the photo a likeness was cut from.** Open a Person's gallery picture cut from a group photo: the viewer shows the whole photo, fitted, and an outline around the person appears while the pointer is over it; with the keyboard or VoiceOver the same region is shown or spoken. The gallery's tiles still show the crop. A likeness cut from a PDF page shows that one page with the outline. A likeness whose region can no longer be read shows the crop, as today.

**Batch 13 — A Place known to exist at a date** (user, 2026-12-16: [`event-as-of-followups.md`](#where-the-notes-went)):

25. **An as-of dates a Place as it dates an Event.** On an Evidence graph, a Place records "as of 1850" from a gazetteer that lists the town in 1850; promoted, the Place page's Period row reads "as of 1850", and a Place with a start of 1860 and an as-of of 1850 reads from the as-of on that side, as an Event's Date row would. A person born there in 1855 shows the chain the Place belonged to in 1855.

**Batch 14 — A copy that leaves the store is marked** (user, 2026-12-16: [`file-quarantine.md`](#where-the-notes-went)):

26. **Word opens an Artifact's file in Protected View.** Open a `.docx` Artifact: Word shows its Protected View bar, as it would for the same file downloaded in a browser, on every Open. A picture, a PDF or an audio file opens as it does today, with no prompt.

**Batch 15 — Kinship results follow what they were built from** (user, 2026-12-16: [`graph-cache-followups.md`](#where-the-notes-went)):

27. **An implied relationship goes when the link behind it goes, whatever the engine holds in memory.** Remove a person from a birth event: the siblings and grandparents that birth implied leave the Person page's Family section, as today. A test removes such a link while the event and the person are not in the engine's memory and the implied links still go; an edit to a person's name no longer drops the kinship results of every event they stand in.

**Batch 16 — A value's slots are declared once** (user, 2026-12-16: [`graph-cache-followups.md`](#where-the-notes-went)):

28. **A new kind of value is added in one place.** The term, entity, date, name and depiction slots of a value are one shared type, used by every engine reader that carries a value; a test lists every value type the catalog allows and fails when a reader drops one. Every page shows the same values as before.

**Batch 17 — Only the built-in title fields name a record** (user, 2026-12-16: [`graph-cache-followups.md`](#where-the-notes-went)):

29. **A researcher's own "Toponym" field does not name a Place.** Make a Property labelled "Toponym" and record it on a Place on an Evidence graph: the Place's Event cards are not titled from it, and Promote asks for the Place's research label, as the Conclusion page's record list already treats it. The same holds for a researcher's own "Name" or "Event name" on a Person or an Event. A Place named by the built-in Toponym reads as today on both.

**Batch 18 — A filed link has one type in the loop check** (user, 2026-12-16: [`graph-cache-followups.md`](#where-the-notes-went)):

30. **A place link recorded with two types is checked under the one it was filed as.** A place link whose records say both "part of" and "succeeded by" is filed as "part of", and every loop check, the first in a Promote save or a later one, counts it there and only there. A test files such a link and then a succession that would loop through it in the same save, and the check gives the same answer it gives in a fresh save.

**Batch 19 — A shared list's failed read is reported once** (user, 2026-12-16: S19-16's manual check, USR-1):

31. **A vocabulary list that will not load is said once, for the whole project.** Make the Properties list fail to load (a test store, or a damaged catalog): as the project opens, the workspace says so once, in a toast, whatever page is open. The Evidence graph, Promote and the Properties page show their Empty state saying the list has not loaded, and say nothing more about it; the graph's tools that need the list are unavailable. With the store mended, leaving a page and opening it again loads the list, and the page works.

**Batch 20 — A checklist is as tall as its rows** (user, 2026-12-17: S19-31Q's manual check):

32. **A checklist in a dialog shows every row the dialog has room for.** Edit an Evidence graph on a census Source with eight Artifacts: the Artifacts list shows all eight, with no scrollbar of its own, beside the long metadata board. A Source with more Artifacts than the window can hold scrolls the dialog's body, as the board already does. The Copy source dialog's Artifacts and the Artifact sheet's Evidence graphs read the same way.

**Batch 21 — A nickname from one record wins over the same word as a given name** (user, 2026-12-17):

33. **A word one record calls a nickname reads as a nickname.** A Person has two cited names: one record gives "Bud Robins" (Bud as a given name), another "Harold Robins" with the nickname "Bud". The Person page's reconciled name reads given Harold, nickname Bud, not given Bud and Harold.

**Batch 22 — History rows read as layered crumbs** (user, 2026-12-17: [`history-menu-labels.md`](#where-the-notes-went)):

34. **A Back menu row reads its place as crumbs, each cut on its own.** On a wide window the Back / Forward menu is up to 800pt wide. Open the Citations page of an Evidence graph whose Source title and graph name are both long: its row reads Sources › the Source › the graph, with the graph's icon › Citations. Only Citations is in bold white; Sources, the Source and the graph read muted. A long Source title and a long graph name are each cut at about 45 characters, so neither hides the other and Citations is never cut. A person's rows read People › Ada Robins › Timeline and People › Ada Robins › Family, so a long name never makes them read alike.
35. **The toolbar's breadcrumb cuts each crumb the same way.** On the same page, the breadcrumb beside Back and Forward shows the graph's icon on the graph's crumb and cuts the long Source title and graph name at the same width the menu does, so the last crumb stays whole.

**Batch 23 — Promoted means every card is promoted** (user, 2026-12-17):

36. **A graph with a skipped card stays In progress.** An Evidence graph has ten person, event, place and organization cards; on the Promote page nine rows are promoted and the tenth is left on Skip. The Sources list's Status column, its status filter, the Source's badge and the Source page's graph card read In progress, not Promoted. Promote the tenth card and they read Promoted. Relationship and other connection cards, which Promote does not file, do not hold a graph back.

**Batch 24 — Retirement is an event** (user, 2026-12-17: [`ideas/retirement-and-career-events.md`](#where-the-notes-went)):

37. **A new project offers Retirement as an event type.** Make a project, add an Event on an Evidence graph and pick its type: Retirement is in the list beside Birth and Death. Link a person to it as its subject: the connection reads "John Smith retired", and the Event is titled "Retirement of John Smith" on the graph, the Timeline and in search. The dogfood project gains the type through the PR's script.

**Batch 25 — A marriage line says what is unknown** (user, 2026-12-18):

38. **A marriage with no date or place says so on the Family section.** A Person has a partner and a marriage Event with no date and no place: the line under the couple reads "m. date unknown · place unknown", not a bare "m.", and VoiceOver reads the marriage as unknown in date and place, as the header's b. and d. lines are. A marriage with only a date reads "m. 1812 · place unknown". The line stays one line, its place cut at the tail, and a line that names the other spouse keeps ", with Heinrich Weber" whole after it.

**Batch 26 — Promote auto-selects only on what identifies a record** (user, 2026-12-18):

39. **A census's nameless people are suggestions, not auto-selections.** A census Evidence graph records a head's father as a male with no name and a birth in England about 1840; the tree holds John Jones, male, born in England in 1840, with a residence in York in 1881. On the Promote page the father's row and his birth's row read "Select where this promotes", with John Jones and his birth among their choices. The census's own 1881 residence in Leeds, whose people are all new, is not auto-selected onto John Jones's 1881 residence. A row for a person whose name matches one in the tree is still auto-selected, and their events with them. Two rows set to New are never warned that they "look the same".

**Batch 27 — Only a household lists its members on a Timeline row** (user, 2026-12-18):

40. **An organization's event lists only the people who took part.** A Person who belonged to the Royal Canadian Air Force (type Military) has World War II on their Timeline through it, as before. The row names "via Royal Canadian Air Force" and lists only the people recorded as taking part in the war, not every other Air Force member. A household's residence row still lists the household's other members at the time.

**Batch 28 — A dropdown's click does not move the focus** (user, 2026-12-19):

41. **Picking a target keeps the page and the keyboard where they were.** Right after the app opens, open Promote on a graph with more rows than fit, scroll to a row near the end and click its target menu: the menu opens and stays open, the page does not scroll, and no focus ring appears anywhere. Press ↓ and Return: the row takes the target. Tab to a row's target menu instead, press Space, ↓, Return: the ring stays on that menu, and Space opens it again; Escape closes it and the ring stays.

**Scale.** 16,000 persons; 3,000 Sources; a census Source with 60 household graphs of about 6 members each; an organization with 500 members and 300 events; a person in 20 organizations; a Source page with 500 Artifacts and 300 Citations; a PDF of 2,000 pages; a note of 10,000 characters. Plans write their fan-out against it.

## Where the notes went

Labels are the audit's ([`app-audit.md`](app-audit.md)).

| Audit item | PR | Brief |
| --- | --- | --- |
| H1 Search fails on a note with accented letters | S20-01 | — |
| H2 A web address is stored in lower case | S20-02Q | — |
| H3 One shared person with two roles counts as two members | S20-05 | — |
| H5 A link inside a PDF opens with no check | S20-06 | — |
| H6 The domain documents do not know organizations | Landed with Spike 17's close (the conclusion layer document's section, [#1186](https://github.com/Jake-Robins-Studios/provenencia/pull/1186)); S20-15Q (the interpretation layer document and the caches document) | — |
| M1 Two organizations with the same name merge at the strong band | Left as it is (user, 2026-12-07); parked in [`ideas/organizations-later.md`](../../ideas/organizations-later.md#a-name-alone-auto-selects-an-organization-audit-m1) | — |
| M2 A typed name that starts like a kind word is not searched | S20-01 | — |
| M3 The breadcrumb and the history menu keep an old title | S20-07Q | — |
| M4 A membership with one known end shows a bare year | S20-08 | — |
| M5 Back to a deleted Evidence graph | S20-09Q | — |
| M6 Creating a Property cancels a held leave | S20-10 | — |
| M7 "Add field" discards a field being edited | S20-10 | — |
| M8 A delete does not record the child rows it removes | S20-04 (the changes), S20-18 (the verify check) | — |
| M9 One damaged File row hides its Source page | S20-03 | — |
| M10 Opening a PDF reads every page's text on the main thread | S20-06 | — |
| M11 Visited Source pages are never dropped from the cache | S20-11 | — |
| M12 A kind is still a hand-kept entry: (a) Swift record places, (b) the list summaries, (c) event title rules | S20-12, S20-13, S20-14 | — |
| M13 The guides for adding a kind are out of date | S20-15Q (the skill and the rule file), S20-17Q (the guard tests, in place of the audit's `check-patterns` trap) | — |
| M14 Reviewer routing misses engine folders | S20-16Q | — |
| L1 An event's organizations are ordered two ways | S20-14 | — |
| L5 The member rule ignores an organization's size, undocumented | S20-05 | — |
| L6 A NUL in a query returns a raw SQLite error | S20-01 | — |
| L9 (a) The first metadata value's layout row is not audited | S20-04 | — |
| L9 (b) Attaching a file is two commits | S20-03 | — |
| L13 Organization copy that cannot be translated | S20-08 | — |
| L14 One-off kind checks | S20-12, S20-13, S20-14 | — |
| L15 Dead code and stale comments | S20-04, S20-11, S20-13, S20-15Q | — |
| L17 The omnibar's query after Keep editing; a Property create failure spoken twice; a note delete that does nothing during an add (it cannot happen: the delete confirm waits for the save; found when S20-10 was planned) | S20-10 | — |
| L17 The Move dialog's memo for each origin | S20-11 | — |
| L19 A tracked `.pyc` | None: `c13f37d` (S18-33) had already removed it on `main` | — |
| A write handler returns the error of a read made after its commit (map review K-11; user, 2026-12-07) | S20-19 | — |
| Two builders of an event's title (from [`ideas/event-titles-review.md`](../../ideas/event-titles-review.md), 2026-12-07) | S20-14 | — |
| L16 No Go test drives a cited bridge through a membership (parked until S20-19 was cut; pulled in 2026-12-07) | S20-19 | — |
| A hyphenated spelling typed without its accent finds nothing (from [`ideas/international-names.md`](../../ideas/international-names.md), 2026-12-07) | S20-01 | — |
| The viewer tests' private PDF and PNG writers (from [`ideas/swift-test-fixtures.md`](../../ideas/swift-test-fixtures.md), 2026-12-07) | S20-06 | — |
| A deleted graph's citation lists and camera stay cached (from [`ideas/evidence-graph-followups.md`](../../ideas/evidence-graph-followups.md), 2026-12-07) | S20-11 | — |
| Retry after a failed bind creates the Property again (from [`ideas/properties-and-terms.md`](../../ideas/properties-and-terms.md), 2026-12-07) | S20-20 | — |
| Graph rows in the Back menu do not name their Source (from `ideas/history-menu-labels.md`, 2026-12-07; the file deleted with Batch 22) | S20-21Q | — |
| A layout create records only the column its writer set (`DismissSuggestion`, `Reorder`) (from `ideas/audit-row-maps.md`, S20-04's Out line; pulled in 2026-12-10, file deleted) | S20-24Q | — |
| Facets copy the owning writer's audit fields in `col{}` lists (from `ideas/audit-row-maps.md`, S20-04's Out line; pulled in 2026-12-10, file deleted) | S20-25 | — |
| An Artifact delete reaches the Source page through the client's `.deletedArtifact` (from `ideas/catalog-query-layer.md`; pulled in 2026-12-10, file deleted) | S20-26 | — |
| A Source create reaches the Sources list twice, through `sourceRow()` and the `source_holdings` re-read (same) | S20-26 | — |
| The Conclusion lists drop a deleted handle's row through an empty re-read (same) | S20-26 | — |
| A Source type's format write reports `source_vocabulary`, so the Metadata fields list re-reads on every field write (same) | S20-26 | — |
| `.changedSourceType` and `.updatedMetadataField` mark Source pages stale because the engine does not report the pages they restate (same) | S20-27 | — |
| The Swift timing tests still check time in the ordinary run (from [`ideas/performance-tests.md`](../../ideas/performance-tests.md); S20-06 ship log GATE-1; pulled in 2026-12-10) | S20-28 | — |
| The Artifact sheet's edit mode has no file field; a file is added only by clicking a fileless row's placeholder preview (user, 2026-12-11) | S20-29 | S20-D1 |
| The gallery viewer shows the crop, not the photo it was cut from (`ideas/gallery-viewer-whole-image.md`, user, 2026-12-03; pulled in 2026-12-11 as [the design](gallery-viewer-whole-image.md)) | S20-31, S20-32 | S20-D3, S20-D4 |
| The +N badges on Conclusion list rows say nothing a researcher acts on (`ideas/conclusion-list-name-badge.md`, user, 2026-12-06; pulled in and the file deleted 2026-12-11) | S20-30 | S20-D2 |

| A Place cannot record that it existed at a date, the way an Event's as-of does (`ideas/event-as-of-followups.md`, Spike 16 Batch 5 leftover; pulled in and the file deleted 2026-12-16) | S20-33 | S20-D6 |
| L10 A file's quarantine mark is dropped on ingest and on Open (parked in `ideas/file-quarantine.md` 2026-12-07; pulled in and the file deleted 2026-12-16, without its ingest record) | S20-34Q | — |
| The kinship pivots walk cached neighbours, so a removed link whose ends are not loaded leaves its implied links behind (`ideas/graph-cache-followups.md`, S16-18 plan; pulled in 2026-12-16, the section removed, the file's other five sections stay) | S20-35 | — |
| The term, entity, date, name and image value columns are repeated across `graphcache` `Value`, `TruthRow` and `EvidenceObservation`, `evidencelayer.Decode` and `conclusiondetails.Value` (`ideas/graph-cache-followups.md`, S14-36 ship log; pulled in 2026-12-16, the section removed) | S20-36 | — |
| Two readers pick a Place's first toponym, `conclusiondetails` by the Provenencia `toponym` Property's id and `grapheventtitles` by key across origins (`ideas/graph-cache-followups.md`, P-28, S16-30 review M-9; pulled in 2026-12-16, the section removed) | S20-37Q | — |
| A two-term bridge filed mid-Done can be missing from an already-loaded filed-link set for its other term (`ideas/graph-cache-followups.md`, S14-22 ship log; pulled in 2026-12-16, the section removed) | S20-38Q | — |
| A failed read of a list every page shares is reported by each page, if at all: the Evidence graph names a failed Properties read in its callout (S19-16, USR-1), Promote says nothing (S19-16 manual check, user, 2026-12-16; briefly parked in `ideas/shared-load-failures.md`, deleted on #1291's branch) | S20-39 | — (waived, user, 2026-12-18) |
| A `part_of` connect reads every filed link of the term (`ideas/graph-cache-followups.md`, S14-33 ship log PRF-4) | Descoped (user, 2026-12-16): about 2.5 µs a link, paid once per Promote save of a place link; the section removed | — |
| `evidencegraphs.GraphIndex`'s read-only comment does not name the `GraphID` of the `Progress` values it hands out (`ideas/graph-cache-followups.md`; 2026-12-16) | None: the comment fixed on this map's branch (user); the idea file deleted | — |
| The Evidence graph dialog's Artifacts list stops at a fixed height and scrolls, with empty space below it, while the metadata board makes the dialog tall (S19-31Q manual check, user, 2026-12-17) | S20-40Q | — (waived, user, 2026-12-17) |
| A Person's reconciled name keeps as a given name a word another record gives as a nickname (user, 2026-12-17) | S20-41Q | — |
| A history row cuts the end of its label, so a long name loses its section and a person's sections read alike (`ideas/history-menu-labels.md`, dogfood 2026-10-29; pulled in and the file deleted 2026-12-17) | S20-42 (the menu: wider, layered crumbs, each cut on its own), S20-43 (the toolbar's breadcrumb) | S20-D8, S20-D9 |
| The menu's ref is no tie-breaker between a person's sections (same file) | None needed: the section is its own crumb and is never cut (S20-42) | — |
| Leaf first in a history row, and two-line rows (same file) | Descoped (user, 2026-12-17): the crumbs keep their order, one line | — |
| An Evidence graph reads Promoted on the Sources list once any one card is promoted (user, 2026-12-17) | S20-44 | — |
| No idiomatic way to record a retirement: no seeded event type, and no convention apart from a membership's `end_date` (`ideas/retirement-and-career-events.md`, user, 2026-12-17; the file deleted) | S20-45Q | — |
| The other GEDCOM individual events §3.4 does not seed: graduation, naturalization, ordination, probate and will, emigration and immigration (same file) | Not pulled in: §3.4's TBD line keeps them, each weighed on its own when a record needs it | — |
| A marriage with no date and no place reads a bare "m." under the partner on the Family section (user, 2026-12-18) | S20-46Q | — |
| Promote auto-selects a person with no name onto a person of the same generation through their birth's year and place, and an event onto another family's event of the same type and year (user, 2026-12-18) | S20-47 | — |
| Two rows set to New warned that they look the same (user, 2026-12-18: "kind of confusing") | S20-47 removes the warning | — |
| A given name alone ("Mary") counts as half a match against a full name ("Mary Jones"), so it can still auto-select with a birth that lines up (found while planning S20-47) | Parked in [`ideas/promote-ranking.md`](../../ideas/promote-ranking.md#a-missing-name-part-counts-as-half-a-match) | — |
| Why a membership ended (resigned, dismissed, discharged, retired) (same file) | Not modelled (user, 2026-12-17): a Narrative layer concern ([`narrative-layer-data-model.md`](../../narrative-layer-data-model.md)); Batch 24's second rule | — |
| An as-of on a birth or a burial is odd, so hide it on instantaneous event types (same file) | Descoped (user, 2026-12-16): the as-of stays on every event type; Batch 13's last rule | — |

**Deferred** (user, 2026-12-07) — H4, the metadata board discarding typed text, waits for the board's redesign: [`ideas/metadata-board-redesign.md`](../../ideas/metadata-board-redesign.md).

**Parked in the ideas folder** (user, 2026-12-07: a low item no PR here overlaps goes to an idea file of its theme, an existing one or a new one, never a general file) — L2 an inverted membership window ([`organizations-later.md`](../../ideas/organizations-later.md)); L3 the Timeline's queries for each organization ([`person-page-performance.md`](../../ideas/person-page-performance.md)); L4 a hub's un-promote and a busy organization's new spelling ([`performance-possibilities.md`](../../ideas/performance-possibilities.md)); L16's missing budgets ([`performance-tests.md`](../../ideas/performance-tests.md)); L17's empty credibility save ([`source-page-followups.md`](../../ideas/source-page-followups.md)); L6 control characters in labels ([`text-input-rules.md`](../../ideas/text-input-rules.md)); L7 a research label read as a name ([`voiceover-followups.md`](../../ideas/voiceover-followups.md)); L8 Sign out and Close project discarding drafts first ([`unsaved-work-followups.md`](../../ideas/unsaved-work-followups.md)); L9 (c), L11 and L18 ([`project-open-and-close.md`](../../ideas/project-open-and-close.md)); L10 the quarantine mark (pulled back in as S20-34Q, 2026-12-16); L12 unknown wire values ([`unknown-wire-values.md`](../../ideas/unknown-wire-values.md)).

## Working rules

These are the calls for this spike. PR plans treat them as binding.

### Spike-wide

- **Every high and medium item ships, less H4 and M1; a low item rides or is parked** (user, 2026-12-07). M1 left the spike after the map review (Batch 3's rule). Items that share files or one concern are one PR. A PR that finds a parked item in its way says so in its ship log and leaves it.
- **The Citation composer gets no new work** (user, 2026-12-01, Spike 18's rule, in force until the composer's redesign, which is Spike 19). No PR here changes a file under `Features/CitationComposer` except where its own work needs it.
- **The metadata board's UI is not changed** (user, 2026-12-07: H4 waits for the redesign). S20-10's rule about open drafts binds the Metadata fields page, the Properties page and the omnibar, not `Features/MetadataBoard`.
- **No migration carries stored data** (user, 2026-11-22). S20-02Q changes what is stored from now on: an address already stored in lower case stays as it is, since its typed case is gone. S20-04 writes no audit rows for deletes made before it. S20-24Q leaves a layout create recorded before it as it was recorded.

### Batch 1 — Search and web addresses

- **(Batch 1) A snippet is cut from the original text, between letters.** The word is found by walking the original text with the fold the match itself uses (`valuecompare`), so no offset from a transformed copy is used on the original and no cut falls inside a letter. Validity belongs to the cut, in `core/search`; no handler repairs a string after the fact. Binds S20-01.
- **(Batch 1) A kind word is a hint, and it is still searched as text** (user, 2026-12-07). A word that is a kind word, or the start of one, still puts that kind first, and a record whose own text holds the word is found and ranks above records that match only the other words. Reading only whole kind words as hints was refused: it drops the prefixes S17-10 added. Binds S20-01.
- **(Batch 1) A hyphenated query word also matches as its parts** (user, 2026-12-07: pulled in from the ideas folder). The index splits a word at a dash or a slash (`valuecompare.RawTokens`). The query offers the parts beside the whole word only when one of them has a folded spelling, so "Søby-Kirke" finds what "Soby-Kirke" does not; it now offers them every time. A ref typed with its dash still lists its record first. Binds S20-01.
- **(Batch 1) Only the scheme and the host of an address are folded.** `urlshape.Canonical` lower-cases those two and keeps the path, query and fragment as typed; `openHref` builds on it. Binds S20-02Q, S20-06.

### Batch 2 — File rows and the audit trail

- **(Batch 2) A File row that cannot be read is a file the app will not show, and `core/database/files` says so once.** A missing row, or one whose checksum or path does not parse, reads like a stored type off the allowlist: no path and no error, so the Artifact stays with a plain tile (S18-18's rule for an original that cannot be read, widened to the row). The rule is one tolerant parse in `files`, the one `RelPaths` already makes for each row, and every reader of a File's path goes through it, whether it holds a File's id or columns read by a join. Binds S20-03.
- **(Batch 2) A write that saved is never reported as failed** (user, 2026-12-07; map review K-11). `core/writes` holds this after COMMIT: nothing there fails the call. The handlers do not: about 24 of them read the catalog after their write to build the reply and return that read's error, and the client then shows a failed save beside a draft the researcher saves again. `withProjectCatalog` in `api/ffi/handlers` turns an error after a commit into `writes.saved_not_read` with the write's effects, and one place on the client (`WorkspaceSession.saving`) handles a save whose row could not be read. No handler and no call site handles it alone. Binds S20-19.
- **(Batch 2) An owned child's release returns its change, from one declaration.** Each owned table is declared once beside `ownedPlan` in `deleteimpact`: its entity, read from `effects`, and its row map. `releaseSnapItem` (under `releaseOwner`) and `ReleaseReplaced` both read it and return a change for every row and File they remove, less a derived File (next rule), so `ReleaseReplaced` stops taking an entity and a row map from each caller, and a replaced File is audited by the same code as a deleted one. Binds S20-04.
- **(Batch 2) The audit gate is verify mode, and it counts rows.** With `PROVENENCIA_GRAPH_VERIFY=1`, `setUpConn` registers SQLite's update hook, which reports a table and a rowid, never a row's id. So `writes.RunChanges` compares counts: for each audited table, the rows a write added and the rows it removed (a row added and removed in one write counts for neither) against the created and deleted changes recorded for that table's entity, read from `effects`. Updates are not compared: the hook fires for an UPDATE that changes no value, and `rowchange.Updated` records none. The pre-update hook would match each row by its id, but it needs the `sqlite_preupdate_hook` build tag, a second build of SQLite for one test leg; it is refused. A derived File stays unaudited on create and on delete, and the code that writes one says so: it returns the File's change marked unaudited (`derivatives.Commit` on create, `releaseFile` in `released` on delete), which the check counts and the audit and `effects.Resolve` skip. The exemptions are `effects`' `Unaudited` tables and those marked changes, with no list kept beside them. The check runs in the `go-verify` leg the gate and CI already have, over every suite. Binds S20-18.
- **(Batch 2) A layout create is recorded from the stored row.** Every writer that creates a layout row (`appendLayoutTx`, `insertLayoutTx`, `DismissSuggestion`, `Reorder`) records the row as it reads back after the write (S20-25 moves this read to `storedrow`), so the create records `sort_order` and `dismissed` whatever its SQL set. An update still records only the columns that changed. Binds S20-24Q.
- **(Batch 2) A delete's change and its create's change come from one function** (user, 2026-12-16). Every create, update and delete of a table `deleteimpact` removes or updates (facets, `releaseRow`, claims and handles, `optionalPointer`, the owned `date_values` and `depiction_values`), in its writer and in `deleteimpact`, records the row as SQLite stores it, read through `core/database/storedrow`: the columns come from the stored row, each value is encoded by its stored type (an id as a UUID string, a column `catalogmodel` declares 0/1 as a bool), and the entity and its id column come from `effects`. No per-table row map, `col{}` list or leaf row package exists for those tables, and `deleteimpact` imports no writer. A per-table row map in leaf packages was tried first and stopped on an import cycle (S20-25 ship log). `optionalPointer` records its update through the same reads, keeping the columns a trigger changes (user, 2026-12-16). `name_values` and `files.RowMap` keep their maps: a name records its parts, a File leaves out empty fields. Binds S20-25.

### Batch 3 — Organizations in Promote

- **(Batch 3) Evidence is counted once for each neighbour.** However many links join a Subject to one neighbour, that neighbour adds its best result once. It holds for every kind and every bridge, not only memberships: it is what S17-07's D-5 says ("each shared member earns 1.375, so two place it and one only offers it"), written as a rule of `graphalign` instead of a case for roles. `segments` reads the groups `groupLinks` already builds in `layerAdj`; no second grouping is added. The look-alike check between two rows set to New kept the rule too (user, 2026-12-10), until S20-47 removed the check (Batch 26). [`matching-model.md`](../../matching-model.md) states it. Binds S20-05.
- **(Batch 3) "Places" and "offers" are what the Promote page shows.** Promote places a row when it fills in the row's target with a record already in the project. It offers a record when it lists it among the row's choices and leaves the row on "Select where this promotes". The user's words for the two are an auto-selection and a suggestion (2026-12-07). "Places" and "offers" are the words of [`promote-graph-alignment.md`](../../promote-graph-alignment.md); a question to the user uses the user's words and says what the page shows.
- **(Batch 3) A matching name alone still auto-selects an organization** (user, 2026-12-07: "leave it for now"). S17-07's AC-1.5 stands: an organization card whose cited name matches one in the project gets it as its target with no member in common. Two changes were weighed and not taken: a name that is only a suggestion until something else agrees, and members that can veto the name. The case and both changes are parked in [`ideas/organizations-later.md`](../../ideas/organizations-later.md#a-name-alone-auto-selects-an-organization-audit-m1). S20-05 changes no name weight, and every AC-1 row keeps its score.

### Batch 4 — PDF viewer

- **(Batch 4) A PDF link opens only as a web address the engine built.** The viewer takes every link click. A web address goes through the engine's `urlshape.Href`, the same path a metadata value's link takes; a link with any other scheme, or one that does not parse, is dropped without a prompt. A link inside the document (a page jump) still works. Binds S20-06.
- **(Batch 4) The viewer reads page text off the main actor.** Whether a PDF has a text layer is asked off the main actor, and stops at the first page with text. Binds S20-06.

### Batch 5 — Titles, dates and typed work

- **(Batch 5) A record's name in the chrome is the live one, else the carried one.** `WorkspaceLocationLabels.liveLabel(live:carried:)` is the one rule, and `LocationNames` has a slot for every kind of record a location can name. Binds S20-07Q.
- **(Batch 5) A date range with one known end says which end, on every row** (user, 2026-12-07). A membership's row, an Event's rows and a Place's period rows (user, 2026-12-10) read "from 1985" or "until 2015", from one rule (`DateRowDisplay.period`) and the two role strings. A life span ("1790 –") is a birth and a death, not a period, and keeps its dash. Binds S20-08.
- **(Batch 5) A gone record leaves with a notice, on every page that can show it.** The page reads the session's presence for its record and leaves through `leavesForSectionRoot(when:notice:)`. The notice names the record when the page can still know its name and says what was deleted when it cannot: a page reached by Back is built new and a deleted graph's name is gone, so its notice names no graph. Binds S20-09Q.
- **(Batch 5) An action inside a page never replaces an open draft, and `PVInlineDraft` holds the refusal.** When a draft is dirty or saving, an action that would open another editor is refused: the open editor is shown and the refusal is announced. That is one method on `PVInlineDraft`, taken from `SourceNotesSection.beginEdit`, which moves onto it; no page copies it by hand, and the metadata board's redesign gets it for nothing. A navigation after a save goes through `goAfterSaveFromHere()`, so a held leave wins. A move to another place (a list row, Back) is not such an action: the leave check asks (user, 2026-12-11). Binds S20-10.
- **(Batch 5) Every key that is deleted with an entity counts toward the hidden cap.** `countsTowardHiddenCap` becomes `deletedWith != nil`, read from the registry, and the hand list `isHiddenCapped` goes, so a Source page and a Source type page count and the next page kind cannot be left out. A key with two ids declares in the registry which one is the entity's, so a graph's citation lists are evicted and counted with the graph, and no caller picks the id by hand. Binds S20-11.
- **(Batch 5) A new Property and its types are one write** (pulled in from the ideas folder, 2026-12-07). The create sheet sends the types ticked for the Property with the create, and the engine writes them in the create's transaction (`properties.Create`, then `subjectvocab.AppendBinding`, in one `writes.Run`). A bind that fails leaves no Property behind, so Retry is the same save. Keeping the made Property in the sheet and sending only the missing binds on Retry was refused: it leaves a save of several writes in the client, with a rule for the half-done state that only the client knows. Binds S20-20.
- **(Batch 5) A graph's row in the Back menu names its Source, as the crumbs do** (user, 2026-12-07: pulled in from the ideas folder). The row reads the Source's title, then the graph's name and the surface, from the label the breadcrumb reads, so the crumbs and the menu keep one rule. How a long row is cut was left to the idea file, which Batch 22 took. Binds S20-21Q.

### Batch 6 — Kinds are data

- **(Batch 6) These PRs change how kinds are listed, not what the app does.** Spike 17's rule is "Organization is a fourth primary kind, and kinds are data" ([decisions](../archive/spike-17/README.md#decisions)). Each PR here removes a per-kind list and leaves every page, title and list as it reads today. None adds a per-kind type: a kind's place facts go on `PrimaryKindDescriptor`, and its summary facts on `conclusionsummaries`' `kindReader`. Binds S20-12, S20-13, S20-14.
- **(Batch 6) A per-kind table has a `vocabkeytest` layer and a guard test.** That is the one mechanism for "a kind joins every registry" (`core/vocabkey/vocabkeytest`, five layers today); no regex stands in for it. Binds S20-17Q.
- **(Batch 6) The event title rule's product questions stay in the review.** A shorter Timeline title, roles, italic labels and place depth are in [`ideas/event-titles-review.md`](../../ideas/event-titles-review.md) (user, 2026-12-06). S20-14 takes only its last question, one builder for the graph and the summary, and changes no title's words. Binds S20-14.
- **(Batch 6) An event's organizations read in name order** (user, 2026-12-11, S20-14 planning). Two or more organizations in a title are sorted by the title collation the Organizations list uses (case and accents ignored), ties by ref, on the graph card and the record alike: a card's graph ref and its record's ref are unrelated, so no ref order makes them agree. People keep today's order; that question stays in the review. Binds S20-14.

### Batch 7 — Guidance and gates

- **(Batch 7) A domain rule lives in the domain document, written once.** Spike 17's close moved the organization model into the conclusion layer document ([§9](../../conclusion-layer-data-model.md#9-organizations-and-households): the shape, the membership window, households and the type registry). S20-15Q does not write it again. It corrects the two documents the close left, the interpretation layer document and the caches document, and links them to that section. Binds S20-15Q.
- **(Batch 7) An unrouted folder is a finding against the table** (S18-32). S20-16Q routes the folders the audit found, makes the script hold the rule (every folder with Go code under `core/` and `api/` is routed or on an exempt list, checked by the gate), and writes each of the audit's [review classes](app-audit.md#review-classes) into its lens's Known traps.

### Batch 8 — Timing tests

- **(Batch 8) Time is checked on the Mac, once, alone** (user, 2026-12-07). A time budget is checked only in `scripts/perf.sh`'s `go-perf` step (Go, with `-p 1`) and `swift-perf` step (Swift, one test at a time), on the user's Mac; CI and the ordinary steps run the same tests on a small fixture and check no time. This holds while every PR passes `scripts/gate.sh` on the Mac before merge, as the Xcode tests already require ([idea file](../../ideas/performance-tests.md#direction-user-2026-12-07)). Binds S20-23 and S20-28.
- **(Batch 8) A guard on an algorithm counts, it does not time.** A budget whose comment says what work it rules out ("does not reproject the city's 2,000 events") asserts a count of that work in every run: what the write reports (its touched rows, which the client reloads) where the report holds it, else a `workcount` counter in the package that does the work; in Swift, the path the code took (user, 2026-12-07, 2026-12-11). Binds S20-23 and S20-28.
- **(Batch 8) One decision rule for every budget, in one helper.** `core/perftest` (Go) and `PerfTest` in `Timing.swift` (Swift) own the statistic (the median of 7, then of 21 when over), the small fixture size and the record; no test picks its own. Budgets are re-set from Mac figures (user, 2026-12-07). Binds S20-23 and S20-28.

### Batch 9 — Writes say what they changed

- **(Batch 9) A client mutation carries the rows a write returned, and nothing more.** What else a write made stale reaches the cache through its `WriteEffects`: a deleted id, a list, or a keyed read. A mutation that marks pages stale, or patches a row the effects already re-read, goes once the engine reports what it names. Patch-only mutations that write a returned row into a cached list (`.createdSourceType`, `.updatedSourceType`, `.createdMetadataField`) stay, and so do the two the engine cannot report because their writes are unaudited or carry no row (`.wroteTypeSuggestions`, `.changedCitationFormats`). Binds S20-26 and S20-27. `catalog-caches.md` and `add-workspace-place` say so.
- **(Batch 9) Where a mutation and a re-read both reach a row, the re-read stays.** A Source create's Default graph reports `source_holdings` for the new Source, and the Sources list's merged re-read reads that one row; `.createdSource` goes, and the row appears after one read of one row. `.sourceRow()` stays for `.updatedSource` and `.changedSourceType`, which no read the list follows reports (S20-26 planning, 2026-12-10). Binds S20-26.
- **(Batch 9) A Source page's derived rows follow what the engine reports.** A field rewrite reports the field's id (`field_boards`), and every cached Source page and Citation list whose boards hold the field follows it, as it follows a field delete. A type change reports the Source's page (`source_boards`) and its graphs' Citation boards (`citation_boards`). A hidden page goes stale and the one on screen reloads. The user chose this over the engine naming each Source (2026-12-11, S20-27 planning). Binds S20-27.

### Batch 10 — A file for an Artifact made without one

- **(Batch 10) An Artifact's file is attached once.** The engine refuses a second file (`ErrFileAlreadyAttached`, `core/database/artifacts/artifacts.go:28`: a better scan is a new Artifact). The sheet offers a file only to an Artifact that has none; replacing or removing a file is not in this batch. Binds S20-29.

### Batch 11 — Conclusion lists show what was chosen

- **(Batch 11) A Conclusion list row shows what the reconciler chose, and nothing about the rest.** No count of other kept names on a Places or Organizations row, and no count of competing places on a People or Events row or on a Person page's Timeline event row, which shares the Events row's line (user, 2026-12-11, S20-30 planning), in the row or in its VoiceOver label. Working through other names and competing places is the detail page's job: it already lists other names and marks a competing place as mixed, so `DerivedPlace.extra` stays. `PVBadge.moreCount` stays for `SourcePageArtifactRow`. Binds S20-30.

### Batch 12 — The whole picture in the gallery viewer

- **(Batch 12) Go decides whether a picture has a whole view.** `PictureDetail` gains the Artifact File (`whole_file`), and its record carries the readable region as its recorded depiction; for a paged File (a PDF) `whole_page` names the page to draw (user, 2026-12-17); the file is absent when there is none; the viewer has no media-type branch of its own and falls back to the crop when the source is empty or the decode is refused. The region is the one `depictionvalue.Readable` passes. Binds S20-31 and S20-32.
- **(Batch 12) The outline is the user's 2026-12-03 call.** Outline only, no dimmed surround; shown on hover, and on keyboard focus while macOS Keyboard navigation is on, spoken as "Whole photo the likeness was cut from" with no position (user, 2026-12-16); no toggle between crop and whole; opens fitted, no zoom to the region; tiles keep the crop ([decided](gallery-viewer-whole-image.md#decided-user-2026-12-03)). Binds S20-31.
- **(Batch 12) The viewer loads a source as the composer does.** `BoundedImageDecode.decode` with the composer's limits for the Artifact's type, so EXIF orientation is handled as the composer handles it and the box sits where it was drawn. Decode at full size under the viewer's policy and measure; a downsampled decode or a larger budget only if it measures badly. Binds S20-31.
- **(Batch 12) A PDF shows one page, never a PDF viewer.** The page is drawn to an image through `ArtifactRegionCrop`'s PDFKit path with the page's full rect, off the main actor. If the plan finds that is not that simple, PDFs keep the crop and S20-32 is descoped back to an idea. Binds S20-32.

### Batch 13 — A Place known to exist at a date

- **(Batch 13) A Place's period is read by the event dating rule, with no occurrence.** A Place's kept `start_date`, `end_date` and `as_of` values give its period through `valuecompare.DatingOf` (no `date` for a Place), so an as-of bounds a side the start or end does not close, and a start or end an as-of falls outside gives way to it, as for an Event ([the dating rule](../../structured-date-model.md)). Which Properties date a kind is one table in `vocabkey`, one row each for an Event, a membership and a Place; every dating reader reads it, and the match registry's Event period is built from its Event row, so the match registry gains no Place entry (user, 2026-12-16, planning S20-33: dating is vocabulary, not matching). `periodWindow` and its callers (`placeentries.go`, `linkMembership`, `chainQueryDate`) read the Place's dating, and the summary composer names its Properties from that row. Binds S20-33.
- **(Batch 13) A period leaves an unreadable side open** (user, 2026-12-16, planning S20-33). A Place's, a place link's and a membership's period read a closed side by its date's days when the date has a place, and leave it open when it does not; a membership with a start of "in the spring" and an end of 1870 reaches from the person's birth, not only through 1870. `DatingWindow` keeps borrowing the other side for order and the Timeline. Binds S20-33.
- **(Batch 13) `as_of` is bound to `place` by the seed.** `subjectvocab`'s registry gains `place as_of` (date, multiple, locked), beside the Place's `start_date` and `end_date`; the seeded-vocabulary document's §3.3 and its locked-Properties line say so. New catalogs get it at create; the PR ships a one-off script the user runs on the dogfood project (the standing seed rule), with no migration. Binds S20-33.
- **(Batch 13) The Place page shows a period as the Event page shows a dating.** The Period row and a related place's period line read the Place's dating the way the Event page's Date row and `DateRowDisplay` read an Event's: a start–end span, or for an as-of dating the start, each kept as-of and the end as lines. The wire carries the dating message the Event uses, not a parallel Place one. Binds S20-33.
- **(Batch 13) The as-of stays on every event type** (user, 2026-12-16). Hiding it on a birth, a burial or another instantaneous type is descoped, not deferred: a researcher may record one, and the dating rule already never dates a birth or a death by an as-of. It is not reopened by [locking event Properties to event types](../../ideas/properties-and-terms.md#lock-event-properties-to-specific-event-types).

### Batch 14 — A copy that leaves the store is marked

- **(Batch 14) Every copy that leaves the store carries the quarantine mark; nothing records where a file came from** (user, 2026-12-16). Open's copy (and, later, a saved or exported file) gets `com.apple.quarantine` whatever the original had, so the app that opens it applies the checks it gives a downloaded file. No File row column, no ingest record, no attribute on the object in `objects/`: the catalog holds no state specific to macOS. A project received from someone else is covered with no extra step. Each Open makes a new copy, so Office's Protected View bar shows on every Open; the copy is read-only, so little is lost. Binds S20-34Q.
- **(Batch 14) Ingest stays the gate for what can run.** The engine's media allowlist (`core/ingest/mediatypes`) and Open's refusal of program and stored-link types (`ProjectFiles.openableObjectURL`) stay as they are; the mark covers what they admit that an app still treats as risky (Word, CSV in Excel). Refusing `.doc` and `.docx` at ingest is not this batch.

### Batch 15 — Kinship results follow what they were built from

- **(Batch 15) `canonlinks.kinship` declares `Inputs`, and its `Apply` and `deps` go.** Each result's inputs are its own node and link lists, worked out from its id and kind (`pivotInputs`), never stored; `graphcache` matches a value's own keys without its input index. A commit moves the old and new ends of every link it changes (`Set.LinkEnds`), so a link list's key stands for its links, and every reader that follows links records the list key only (`BridgeKey`), not each association (user, 2026-12-17: a result's dependency record is the size of its outline, not its contents). A commit then drops a result whatever nodes are in memory. Binds S20-35.
- **(Batch 15) A chain result names the event results it reads** (user, 2026-12-16). It does not copy their keys: `graphcache` gains one rule for any keyed entry, `BuiltFrom`, so a value leaves the entry when a key it was built from leaves (a moved input, a drop, an eviction). Each result stays a small piece naming what it was composed from, and its cost grows with the pieces it names, not with the size of an event. Binds S20-35.
- **(Batch 15) What the reader returns does not change.** `For`, `Links` and `Relationships` return the same links for the same catalog; only when a result is dropped changes. `check` and `Verify` keep comparing a stored result with a fresh derivation, the events a chain names included. Binds S20-35.
- **(Batch 15) The docs say how kinship is dropped.** The caches document's `canonlinks.kinship` row, `add-match-rule`'s step 5 (which says how far the pivot entry's Apply drops) and the matching model's pivot entry, if it names the drop, describe the inputs and the cascade. Binds S20-35.

### Batch 16 — A value's slots are declared once

- **(Batch 16) A value's rich slots are one type in each of their two forms, beside `propertymeta.Scalar`.** The stored form (the term id, the entity id, the date and name bytes, the depiction's image file, as the graph cache holds them) is one type that `graphcache` `Value`, `TruthRow` and `EvidenceObservation` embed, as they embed `Scalar` today. The decoded form is `autoreconcile.Value`'s slots (`*datevalue.Value`, `*namevalue.Value`, `*depictionvalue.Value`), and one decode turns the stored form into it, so `evidencelayer.Decode` and `conclusiondetails`' read share it. Fields that only one reader carries (`TermLabel`, `Within`, `Support`, the depiction's region) stay on that reader. Where the types live, and whether a scan helper joins `scalarcols` for the shared columns, is the plan's call, read from the code. Binds S20-36.
- **(Batch 16) A guard test covers every value type.** One table test walks the `propertymeta` `ValueType*` list and, for each type, carries a value through the stored form, the decode and each reader; a type a reader drops fails it, as S20-17Q's guards do for kinds. Binds S20-36.
- **(Batch 16) No behaviour changes.** The same values are stored, read, compared and shown; no schema, proto or Swift change. Binds S20-36.

### Batch 17 — Only the built-in title fields name a record

- **(Batch 17) A record is named only by Provenencia's own title Property for its kind** (user, 2026-12-16). A kind's title Property (`vocabkey.TitleProperty`: a Place's `toponym`, a Person's `name`, an Event's `event_name`, an Organization's) and the `event_type` an Event card reads count only when the Property's origin is `provenencia`. A researcher's own Property with the same key (a "Toponym" field the researcher made, keyed `toponym`, origin `user`) is an ordinary field: it titles no card and names no record. This is the rule the rest of the engine keeps (a key is the product's only with the product's origin) and the one `conclusiondetails` already applies through the Property's id. Binds S20-37Q.
- **(Batch 17) The pick itself is already shared.** Both readers take the first positive record with text by `observations.RefBefore` and `conclusiontitle`; what differed is which Property counts. `grapheventtitles` keeps its own loop, which also reads names and terms; it does not move onto `FirstTextOf`. Binds S20-37Q.

### Batch 18 — A filed link has one type in the loop check

- **(Batch 18) A filed link counts only under the term it was filed with.** A bridge whose records name two terms is filed under `connectrules.Term(keys)` (the lowest key), and the association, Promote's matching and the filing pass's in-memory set already read it that way. The database read that fills the set (`identityclaims.filedLinks`) is the one that counts it under every term it records; it follows the rest. The larger tidy-up the S14-22 notes name (one keyed link set in `connectrules` for `bridgefile.go` and `graphalign`) is not this batch. Binds S20-38Q.

### Batch 19 — A shared list's failed read is reported once

- **(Batch 19) The shared lists are the vocabulary lists** (user, 2026-12-16): the lists other pages read to work, not to show. Today: the Properties list (`propertiesWorkspace`), the connect rules, the Source types, the metadata fields and the credibility grades. A list a page shows as its content (the Sources list, the Evidence graphs list, a Conclusion list) is that page's own read, and the page reports its failure where it shows it; so is a list read per record, a Source type's suggested fields or a Property's terms (user, 2026-12-18, which took the type suggestions out of the set). A new project-wide vocabulary list joins the shared set in the same place, not page by page. Binds S20-39.
- **(Batch 19) The workspace reads the shared lists as the project opens** (user, 2026-12-16), beside its other opening reads (`WorkspaceSession.loadOpeningReads`), so a failure shows before any page needs the list and a page can count on each having been read. A page still waits for a list that is loading. Binds S20-39.
- **(Batch 19) A failed shared read is reported once, for the workspace, in a toast** (user, 2026-12-16; the toast and no Read again, user, 2026-12-18). The workspace's toast names the lists that have not loaded; it leaves on its own timer, as every toast does. There is no Read again: a page that needs a list reads it again when the page is opened again, and a list that loads clears the failure. S20-D7 is waived: the toast and the Empty states are kit pieces that exist. Binds S20-39.
- **(Batch 19) A page reports only its own reads** (user, 2026-12-16). The Evidence graph's read-error callout names its rows and its cards' cells, not the Properties list (S19-16 added it there), and its "Connect is unavailable" toast goes. An action that needs a shared list that has not loaded is unavailable, not silent: Add row and a card row's Edit on the graph, Connect, Promote's picks. A page whose content a list builds shows its Empty state, saying the list has not loaded, in place of that content, with no button: the Evidence graph's cards, Promote's rows, and the Properties, Source types and Metadata fields lists and a Source type's page (user, 2026-12-18). The silent pickers on other pages (the Source page, the Sources list's Add Source, the composer) are not in Batch 19. Binds S20-39.

### Batch 20 — A checklist is as tall as its rows

- **(Batch 20) A checklist has no height of its own; its dialog's body scroll caps it** (user, 2026-12-17). `PVChecklistFrame` draws every row, and the dialog that holds it, which already scrolls its body under a cap from the window (`scrollsBody`), decides when there is a scrollbar. Every user of the frame follows: the Evidence graph dialog's and the Copy source dialog's Artifacts, and the Artifact sheet's Evidence graphs. Binds S20-40Q.

### Batch 21 — A nickname from one record wins over the same word as a given name

- **(Batch 21) A word one record calls a nickname is not a given name in the reconciled name** (user, 2026-12-17). A man called Jack whose name is John appears in most records as plain "Jack": a record gives the name it was told and never says it is a nickname, so it is no evidence that Jack is his given name. A record that does mark a word as a nickname is a clue. So when any candidate gives a word under a nickname-role part type, a given-role part of exactly the same words, in any candidate, is read as that nickname: the assembled name keeps it as a nickname only. Exactly means the same words as value compare reads them (case, punctuation and spacing ignored); an initial, a spelling variant or an alias pair is not a match. One nickname record is enough, however many records give the word as a given name; it is not voted. A record that gives the word as both its given name and its nickname is no exception: the word is the nickname (user, 2026-12-17). The rule keys on the name format's roles (`Western.Role`), as the alias tables do, not on the type names, and it applies in `nameModule.assemble`, after voting and folding: the per-type voting is unchanged. It is the first exception to [`conclusion-reconciliation.md`](../../conclusion-reconciliation.md#72-names) §7.2's "no type behaves differently from another", which states it. Matching already reads nickname and given words across roles (`valuecompare` `NickAffinity`); this rule touches only reconciliation. Binds S20-41Q.

### Batch 22 — History rows read as layered crumbs

- **(Batch 22) A history row and the toolbar's breadcrumb read one crumb list** (user, 2026-12-17). `WorkspaceToolbar.breadcrumbItems(for:names:goTo:)` already layers a place (Sources › Source › graph › Citations or Promote; People › record › section); the menu row draws those crumbs instead of the one joined string `WorkspaceLocationLabels.historyRowLabel(for:names:)` builds, and that string goes. A crumb carries its glyph where it has one. Where the two views differ today (the toolbar names a Source page by its ref, the menu by its title with the ref at the right), the crumb carries both and each view keeps what it shows now; the plan picks the seam. Binds S20-42, and S20-43 for the toolbar.
- **(Batch 22) Only the last crumb is the leaf** (user, 2026-12-17). In a menu row the section crumb keeps its glyph and muted text, the crumbs between read as it does, and only the last crumb is in the row's primary bold text. Leaf first and two-line rows are refused (user, 2026-12-17): the crumbs keep the place's order, on one line. Binds S20-42.
- **(Batch 22) An Evidence graph's crumb shows the graph icon** (user, 2026-12-17): `PVIcon` `.network`, the icon the Sources list and Promote's "Map the rest" already use for a graph, wherever its crumb is drawn. Binds S20-42 and S20-43.
- **(Batch 22) Each crumb is cut on its own, with a fair share and a cap** (user, 2026-12-17). A crumb is at most a width of about 45 characters of its text (a width in points, which the brief sets: SwiftUI cuts by width, not by characters). When the crumbs still do not fit, a crumb narrower than an even share keeps its width, and the rest split what is left evenly, each cut at its tail with its full text in the tooltip. The last crumb shrinks last. The rule is one layout in the design system beside `PVBreadcrumbs`, with its width arithmetic a pure function a unit test reaches, used by both views ([`add-ui-component`](../../../.agents/skills/add-ui-component/SKILL.md)). One exception (user, 2026-12-19): on a Wide pane the toolbar's breadcrumb lets a crumb grow to 640pt (S20-D9's board); the Back menu keeps its cap at both widths. Binds S20-42; S20-43 adopts it.
- **(Batch 22) The menu is up to 800pt wide** (user, 2026-12-17): `HistoryJumpMenuHost.panelWidth` goes from 600 to 800, still fitted to the content column by `PVPopupListPlacement.fittedWidth`. Binds S20-42.

### Batch 23 — Promoted means every card is promoted

- **(Batch 23) A graph is Promoted when every card Promote can file is filed** (user, 2026-12-17: "every subject card on the evidence graph must be promoted"). The cards Promote files are those of a primary kind (`vocabkey.IsPrimaryType`: person, event, place, organization). A graph with at least one such card, every one of them with an accepted Identity Claim, is Promoted; a graph with one or more left unpromoted (skipped on the Promote page, or never reached) is In progress, however many others are promoted; a graph with no Subjects is Not started, as today. Bridge cards (relationships, participations, memberships, place links) have no Identity Claim of their own and are not counted either way; a graph whose only cards are bridges is In progress. The engine sends the count beside `FiledCount` so the app compares the two; the "N subjects" count the list shows is unchanged. A Source's status still aggregates its graphs as it does (`EvidenceStatus.aggregate`). Binds S20-44.

### Batch 24 — Retirement is an event

- **(Batch 24) Retirement is a seeded event type, a fact about the person** (user, 2026-12-17). Retiring is a decision to stop working: one job ends and no other starts. It is an Event with the person in the `subject` role, its own date, place and sources; the employer takes part through `organization_participation` when a record names one. It matches GEDCOM's `RETI`, and is common enough to be a product term rather than each catalog's `origin=user` one. Binds S20-45Q.
- **(Batch 24) A membership's `end_date` assumes nothing, and nothing links it to a retirement** (user, 2026-12-17). The two often fall on one date but are separate decisions: the app never fills in, suggests or checks one from the other. Why a membership ended is not recorded in the Interpretation or Conclusion layers; it is the Narrative layer's to tell.
- **(Batch 24) "Retired" in an occupation stays text** (user, 2026-12-17). "Retired farmer" is the recorded `occupation`; the app reads no status out of it and offers no event from it.
- **(Batch 24) The event title rule is unchanged** (2026-12-17, read from `core/eventtitle`, which reads no type key): the existing rule gives "Retirement of John Smith", "Retirement at Hamilton" and "Unspecified retirement". Only the Evidence graph's connection sentence gets wording of its own, as birth, death, baptism and burial have.

### Batch 25 — A marriage line says what is unknown

- **(Batch 25) The Family section's marriage line states both halves** (user, 2026-12-18: "fill that in with unknown date and place, like we do for birth and death"). Read from the code: `PersonLifeDisplay.eventLine` builds every marriage line `.omitted`, and `L10n.LifeLine.marriage` has no `stated` copy, so a marriage with neither half draws only its abbreviation. The Family section's line is built `.stated`, as the Person header's b. and d. lines are: a missing half reads "date unknown" or "place unknown" through `PVDatePlaceLine`'s existing stated form, and is spoken so. A person card's tile lines stay `.omitted`.
- **(Batch 25) A stated line that names the other spouse keeps its trailing part.** Today `lifeLine`'s `.stated` branch drops `partner`; a stated marriage line still draws ", with Heinrich Weber" and speaks the spouse, so `L10n.LifeLine.SpouseCopy` gains a stated phrase beside `marriage.stated`.

### Batch 26 — Promote auto-selects only on what identifies a record

- **(Batch 26) A person is auto-selected only when their name lines up** (user, 2026-12-18: a person with no name "is just not enough information to match a person"). Sex, a lifespan and the links to their events and family add to a person's score but cannot stand in for a name. A person whose name agrees or partly agrees, and whose score clears the accept bar, is auto-selected as today. A person with no name, or whose name does not line up, is offered as a suggestion and never auto-selected. The rule is a registry entry per kind in graph alignment's section, not a branch for persons. Binds S20-47.
- **(Batch 26) An event is auto-selected only when one of its participants lines up** (user, 2026-12-18). Its type, date and place add to its score but cannot stand in for a participant: a person or an organization taking part (user, 2026-12-18: "people or organizations") that is placed on a participant of the other event, or that compares alike on its own properties and meets its own kind's rule. An event whose people are all new is a suggestion. Places and organizations keep today's rule. Binds S20-47.
- **(Batch 26) A row Promote does not auto-select starts on nothing.** A row whose best record falls short of these rules starts unset, whatever its band, so Done waits for the researcher's choice; the record is still its first choice. Such a row still suggests records to its neighbors, so a nameless person, which has no name to look up, keeps its suggestions (user, 2026-12-18: "the suggestion list should still have some matches in it"). A decided row is warned of a stronger match only when that match could be auto-selected (writer's call while planning S20-47, 2026-12-18, open to the user's veto). Binds S20-47.
- **(Batch 26) Two rows set to New are not warned that they look the same** (user, 2026-12-18: "I've already seen it lots and it's kind of confusing. Accidentally creating two new people when it should have been one is not really a dangerous thing because we can always merge stuff later"). The check and its warning go. The warning for two rows on one record, and for a row whose record another row took, stays. Binds S20-47.

### Batch 27 — Only a household lists its members on a Timeline row

- **(Batch 27) Belonging to an organization does not make a person a participant in its events** (user, 2026-12-18). A Timeline row an organization reaches lists the event's own participants. Only a household's row also lists its other members whose membership windows overlap the event: people under one roof at the time were there. It is a field on the household's entry in `persondetail`'s `orgTypes`, not a check in the read, so another type can opt in by its entry. The event itself still reaches the person's Timeline through their own membership window. A person who took part is recorded as taking part in the event directly. This narrows Spike 17's "the same for every organization type" ([`conclusion-layer-data-model.md`](../../conclusion-layer-data-model.md) §9.2). Binds S20-48Q.
- **(Batch 27) No count of the members left out** (user, 2026-12-18). The row shows no "and N other members"; a members list belongs on the Organization page ([`ideas/organizations-later.md`](../../ideas/organizations-later.md)).

### Batch 28 — A dropdown's click does not move the focus

- **(Batch 28) The dropdown keeps the kit's menu** (user, 2026-12-19: the menus show rich rows a native menu cannot). `PVSelect` is not rebuilt on `NSPopUpButton` or `NSMenu`; its focus and keys follow a macOS popup button's. Binds S20-49.
- **(Batch 28) A click opens a dropdown without moving the focus, and an open menu takes the keys** (user, 2026-12-19). As on a Mac popup button: the keyboard reaches a dropdown only by Tab, Next Region or a page's own focus handle; while its menu is open, ↑/↓, Home/End, letters, Space, Return and Escape go to the menu whatever holds the focus; closing it leaves the focus where it was. Binds S20-49.

## PR map

| PR | Title | Slice | Scope | Brief | Depends on | Plan | Status |
| --- | --- | --- | --- | --- | --- | --- | --- |
| S20-01 | Search survives accents and keeps name words | 1 | Go: a snippet is cut from the original text between letters, found with the match's own fold; a word that looks like a kind word is still searched as text; a hyphenated word also matches as its parts; a NUL in a query is dropped | — | — | [Plan](prs/S20-01-search-accents-name-words.md) | Landed #1195 |
| S20-22 | Search reads stored keys, not every candidate's text | 1 | Go: the search index stores each document field's `valuecompare.TextKey` when it writes the document, and ranking reads those keys, so a keystroke no longer re-folds every candidate's full text; the snippet still folds only the page's hits | — | S20-23 | [Plan](prs/S20-22-search-stored-keys.md) | Landed #1208 |
| S20-02Q | A web address keeps the case it was typed in | 1 | `https://…/1AbCdEf/view` is stored and opened as `…/1abcdef/view`, because `urlshape.Canonical` lower-cases the whole address; lower-case the scheme and host only | — | — | `quick-pr` | Landed #1197 |
| S20-03 | A damaged File row never hides a page | 2 | Go: one read in `files` gives a missing or unparsable File row no path and no error, and every reader of a File's path uses it; an attach is one commit | — | — | [Plan](prs/S20-03-damaged-file-row.md) | Landed #1212 |
| S20-04 | A delete records every row it removes | 2 | Go: `releaseOwner` and `ReleaseReplaced` return a change for each child row and File, from one declaration of the owned tables; the first metadata value's layout row is audited; `ReleaseOwned` goes; the delete and value guides are corrected | — | — | [Plan](prs/S20-04-delete-records-every-row.md) | Landed #1217 |
| S20-05 | A shared member counts once, whatever their roles | 3 | Go: a neighbour adds its best result once, so one person in two roles is one member, in the score and in the look-alike check between New rows; the matching document states the rule and that it does not weigh an organization's size | — | — | [Plan](prs/S20-05-shared-member-counts-once.md) | Landed #1231 |
| S20-06 | A PDF's links are checked and its text is read off the main thread | 4 | Swift: a `PDFViewDelegate` takes link clicks, opens a web address through the engine's href and drops the rest; the text-layer question leaves the main actor | — | S20-02Q | [Plan](prs/S20-06-pdf-links-text-layer.md) | Landed #1235 |
| S20-07Q | The crumbs and history read a record's live title | 5 | After a research label is saved, the breadcrumb and the Back menu still read the old title, because `LocationNames` has no slot for a person, event, place or organization; add one that reads the cached page summary | — | — | `quick-pr` | Landed #1233 |
| S20-08 | Organization lines say what they mean | 5 | Swift: a membership, an Event or a Place period with one known end reads "from 1985" or "until 2015"; the Timeline's via line, Promote's unnamed organization and hints become whole strings | — | — | [Plan](prs/S20-08-organization-lines.md) | Landed #1240 |
| S20-09Q | Back to a deleted Evidence graph says so | 5 | Back to a deleted graph leaves with no word, and Back to its Promote page stays on an error that cannot be retried, because neither page gives a notice or reads the graph's presence; both leave with a notice that says the graph was deleted | — | — | `quick-pr` | Landed #1247 |
| S20-10 | The Properties and Metadata fields pages keep typed work | 5 | Swift: `PVInlineDraft` holds the refusal of an action over an open draft; Add field and a note's Edit use it; a click while adding opens the field; the Property create sheet and combo add go through `goAfterSaveFromHere()`; the omnibar keeps its query after Keep editing; a failed create is spoken once | — | — | [Plan](prs/S20-10-pages-keep-typed-work.md) | Landed #1255 |
| S20-11 | Hidden Source pages count toward the cache cap | 5 | Swift: every key deleted with an entity counts toward the 50 hidden entities, read from the registry; a deleted graph's citation lists and camera go with it; the Move dialog keeps one memo; `invalidateAll(matching:)` goes; the caches document, the patterns document and `add-workspace-place` say so | — | — | [Plan](prs/S20-11-source-pages-cache-cap.md) | Landed #1259 |
| S20-12 | Record places come from the kind list | 6 | Preparatory, Swift: one `.conclusionList(kind)` and `.conclusionDetail(kind)` place, key and location built from `EvidencePrimaryKind.allCases` and `PrimaryKindDescriptor`, with no new per-kind type; the page section and the gone notice read the descriptor. The app behaves as today | — | — | [Plan](prs/S20-12-record-places-kind-list.md) | Landed #1244 |
| S20-13 | A kind's list summary is one entry | 6 | Preparatory, Go: `conclusionsummaries`' `kindReader` takes a kind's compose, list key and check, and one shared read and a shared row head replace the four kind reads, the four sort functions and the four row methods repeated in four files; `PlacesByIDs`, which only tests call, moves to test support. Lists read as today | — | — | [Plan](prs/S20-13-list-summary-one-entry.md) | Landed #1261 |
| S20-14 | An event's title has one builder and one count rule | 6 | Go, proto and Swift: the graph and the summary fill `eventtitle.Facts` through one builder; one, a couple and et al. are one rule over one subjects list, each subject carrying its kind (a name or a text); `core/eventtitle` renders the match text search indexes; an event's organizations read in name order everywhere | — | — | [Plan](prs/S20-14-event-title-one-builder.md) | Landed #1272 |
| S20-15Q | The domain documents and the kind guides cover organizations | 7 | Docs and skills: the interpretation layer document's association passage and the caches document's rows name organizations (the conclusion layer document's section landed with Spike 17's close); `add-seeded-vocabulary`'s table and the seeded-vocabulary rule file; stale comments | — | — | `quick-pr` | Landed #1306 |
| S20-16Q | Reviewer routing and the lenses learn from the audit | 7 | Scripts and skills: routes for eleven engine folders and security for `core/search`; a gate check that every Go folder under `core/` and `api/` is routed or exempt; the audit's review classes in the lenses' Known traps | — | — | `quick-pr` | Landed #1309 |
| S20-17Q | A kind missing from a registry fails a test | 6 | Go tests: a `vocabkeytest` layer and a guard test for each per-kind table that has none (the shortlist's keys, the connect rules). The app is as it was | — | — | `quick-pr` | Landed #1274 |
| S20-18 | Verify mode fails on an unrecorded row | 2 | Go: in verify mode an update hook counts the rows each write adds and removes, and the write fails when an audited table's counts differ from its recorded changes; a derived File's change is marked unaudited by the code that writes it; what the check finds in other suites is fixed | — | S20-04 | [Plan](prs/S20-18-verify-unrecorded-rows.md) | Landed [#1221](https://github.com/Jake-Robins-Studios/provenencia/pull/1221) |
| S20-19 | A write that saved is never reported as failed | 2 | Go, proto and Swift: `withProjectCatalog` turns an error after a write's commit into `writes.saved_not_read` with the write's effects, and the client handles it in one place (`WorkspaceSession.saving`): it reloads and toasts instead of showing a failed save | — | S20-03 | [Plan](prs/S20-19-saved-write-never-failed.md) | Landed [#1225](https://github.com/Jake-Robins-Studios/provenencia/pull/1225) |
| S20-20 | A new Property and its types are one save | 5 | Go, proto and Swift: `CreateProperty` takes the types to add the Property to and writes them in the create's transaction, so a failed bind leaves no Property behind and Retry is the same save; the sheet's loop of writes goes | — | S20-10 | [Plan](prs/S20-20-property-types-one-save.md) | Landed #1265 |
| S20-21Q | A graph's row in the Back menu names its Source | 5 | Two Sources whose graphs are both "Default" give Back menu rows that read the same, because a graph's row is built from the graph's name and the surface alone; put the Source's title first, from the label the breadcrumb reads | — | S20-07Q | `quick-pr` | Landed #1270 |
| S20-23 | Timing tests run on the Mac, and CI checks no time | 8 | Go and scripts: `core/perftest` (median of 7, retry with 21, a `Perf` name, a small fixture outside `go-perf`, a history file) and `core/workcount`; every Go timing check moves onto them; the algorithm guards become counts (`promotealign`'s, kinship's and recordlinks'); `check-pr` gains a Mac-only `go-perf` step with a load check and a figure report; budgets re-set from Mac medians | — | — | [Plan](prs/S20-23-timing-tests-on-the-mac.md) | Landed #1202 |
| S20-24Q | A layout create records the whole row | 2 | Dismissing a suggestion or reordering creates a layout row whose create records only `dismissed` or only `sort_order`, because `DismissSuggestion` and `Reorder` build the change from the column they set; read the row back and record it through `layoutCreated` | — | — | `quick-pr` | Landed #1283 |
| S20-25 | An audited row is recorded from the stored row | 2 | Preparatory, Go: `storedrow` reads a row as stored and records it; every create, update and delete of the facet-released tables, in writers and in `deleteimpact`, goes through it; 0/1 columns declared in `catalogmodel`, the entity id column in `effects`; the `col{}` lists for whole rows go; a test holds each table's delete to its create; the delete guides say so. History reads as today | — | S20-24Q | [plan](prs/S20-25-facet-delete-row-map.md) | Landed #1294 |
| S20-26 | Deletes and creates reach the cache through their effects | 9 | Go and Swift: the engine reports `deleted` for `artifacts`, `source_notes` and `observations`, and the Source page and the Evidence graph drop the rows, so `.deletedArtifact`, `.deletedNote` and `.deletedObservation` go; the Sources list drops a deleted Source with no read; the Sources list keeps its `source_holdings` re-read and `.createdSource` goes (`.sourceRow()` keeps patching updates); the Conclusion lists drop a deleted handle with `deletedRows(_:of: .handle)`; a Source type's format write reports `metadata_field_usage`, not `source_vocabulary`, with lists declared as column paths | — | — | [Plan](prs/S20-26-deletes-creates-through-effects.md) | Landed #1250 |
| S20-27 | A relabel or a type change reports the Source pages it restates | 9 | Go and Swift: a field rewrite reports the field's id (`field_boards`) and the cached Source pages and Citation lists whose boards hold it follow it, as for a delete; a type change reports its Source's page (`source_boards`, the renamed `inherited_values`) and graphs; `.changedSourceType` becomes `.updatedSource`, `.updatedMetadataField` patches the fields list's row only, and a mutation invalidates whole kinds | — | S20-26 | [Plan](prs/S20-27-relabel-retype-reports-source-pages.md) | Landed #1279 |
| S20-28 | The Swift timing tests check time only in the perf step | 8 | Swift and scripts: `CatalogListRows.merge` returns the path it took, and its two guards assert it in every run; `Timing.swift` gains the Go helper's decision rule (the median of 7, then of 21 when over) and a small fixture; the other timings in `CatalogListMergeTests`, `PVProvenanceSheetLayoutTests` and `L10nResolutionTests` move onto it; the ordinary `xcode-test` step checks no time, and `scripts/perf.sh` runs the timed Swift tests alone, after its load check, deciding which timing step a branch needs | — | — | [Plan](prs/S20-28-swift-timing-tests-perf-step.md) | Landed #1276 |
| S20-29 | The Artifact sheet adds a file to an Artifact that has none | 10 | Swift: in edit mode, an Artifact with no file shows the add mode's file field (`IngestFileDropRow`); Save updates the Artifact, then ingests the file as its own write, through the add mode's refused-file and file-not-attached paths. No engine change: `IngestArtifactFile` already attaches a first file | S20-D1 | — | [Plan](prs/S20-29-artifact-sheet-adds-file.md) | Landed #1285 |
| S20-30 | Conclusion list rows drop their +N badges | 11 | Swift: Places and Organizations rows lose the other-names count, People and Events rows and the Person page's Timeline event rows the competing-places count, in the row and in its VoiceOver label; the counts, parameters and strings only they used go | S20-D2, S20-D5 | — | [Plan](prs/S20-30-list-rows-drop-badges.md) | Landed #1296 |
| S20-31 | The gallery viewer shows the whole photo with the likeness outlined | 12 | Go, proto and Swift: `PictureDetail` gains the photo's `whole_file` and the region rides on the depiction; the viewer decodes the Artifact's file as the composer does and outlines the region on hover, with a keyboard and VoiceOver equivalent; the crop when there is no source | [S20-D3](design/archive/S20-D3-likeness-viewer-whole-photo.md) | — | [Plan](prs/S20-31-gallery-viewer-whole-photo.md) | Landed #1299 |
| S20-32 | A likeness from a PDF shows its page | 12 | Go and Swift: Go's `depictionvalue.WholeView` admits a cited PDF page and sends it as `PictureDetail.whole_page`; the viewer draws that page as an image through `ArtifactRegionCrop`'s PDFKit path and outlines the region the same way | [S20-D4](design/archive/S20-D4-likeness-viewer-pdf-page.md) | S20-31 | [plan](prs/S20-32-gallery-viewer-pdf-page.md) | Landed #1303 |
| S20-33 | A Place's period reads its as-ofs | 13 | Go, proto and Swift: the Properties that date a kind become one `vocabkey` table every dating reader reads, and the wire and Swift dating types drop "Event" from their names; one period window leaves an unreadable side open, for a Place and a membership; `place` gains `as_of` in the seed, with a dogfood script; a Place's period is its dating through the event rule, so chains at a date read it; the Place page's Period row and related places' period lines show as-ofs as the Event page's Date row does | [S20-D6](design/archive/S20-D6-place-period-as-ofs.md) | — | [Plan](prs/S20-33-place-period-as-ofs.md) | Landed #1312 |
| S20-34Q | Open's copy carries the quarantine mark | 14 | A `.docx` opened from an Artifact opens in Word with no Protected View, because `copyForOpening` copies data only and sets no mark; set `com.apple.quarantine` on every copy | — | — | `quick-pr` | Landed #1317 |
| S20-35 | Kinship results drop through their inputs | 15 | Go: each `canonlinks.kinship` pivot result records what it read, and a chain result names the event results it read; `graphcache` drops a value with a key it was built from (`BuiltFrom`); a commit moves the ends of every link it changes, removed ones included, and a result's inputs come from its id and kind; the entry declares `Inputs`, and its `Apply` and `deps` go, so a commit drops exactly the results built from what it moved, loaded or not; the caches document and `add-match-rule` say so | — | — | [Plan](prs/S20-35-kinship-inputs.md) | Landed #1323 |
| S20-36 | A value's slots are declared once | 16 | Preparatory, Go: the term, entity, date, name and depiction slots become one stored-form type that `graphcache`'s `Value`, `TruthRow` and `EvidenceObservation` embed, and one decode into `autoreconcile.Value`'s slots that `evidencelayer.Decode` and `conclusiondetails` share; a guard test fails when a reader drops a value type. Every page reads as today | — | — | [Plan](prs/S20-36-value-slots-declared-once.md) | Landed #1325 |
| S20-37Q | Only the built-in title fields name a record on the Evidence graph | 17 | A researcher's own "Toponym" Property titles a Place's Event cards and stops Promote asking for the Place's label, because `grapheventtitles.readNaming` matches title Properties by key across origins; match only `provenencia`-origin Properties | — | — | `quick-pr` | Landed #1330 |
| S20-38Q | A filed link has one type in the loop check | 18 | A place link whose records say "part of" and "succeeded by" is filed as "part of", but `identityclaims.filedLinks` reads it under both terms, so a loop check's set differs by whether it was read before or after the link was filed in the same save; count a link only under its filed term | — | — | `quick-pr` | Landed #1336 |
| S20-39 | A shared list's failed read is reported once | 19 | Swift: the workspace reads the five vocabulary lists as the project opens and reports a failed one once in a toast; the Evidence graph's callout and its connect-rules toast stop naming them; a page whose content a list builds shows its Empty state; the graph's tools that need a list that has not loaded are unavailable | — (waived) | — | [Plan](prs/S20-39-shared-lists-read-once.md) | Planned |
| S20-40Q | A checklist is as tall as its rows | 20 | The Evidence graph dialog's Artifacts list stops at 352pt and scrolls while the dialog's body has room below it; `PVChecklistFrame` drops its cap and the dialog's body scroll caps it, for all three checklists | — (waived) | — | `quick-pr` | Scoped |
| S20-41Q | A nickname from one record wins over the same word as a given name | 21 | A Person whose records give Bud as a given name in one and as a nickname beside Harold in another reconciles to given Bud and Harold, because `autoreconcile`'s name module compares part types only with themselves; `nameModule.assemble` drops a given-role part that exactly matches a part any record gives as a nickname | — | — | `quick-pr` | Scoped |
| S20-42 | A history row reads as layered crumbs | 22 | Swift: the Back / Forward menu is up to 800pt wide; a row draws the crumbs the toolbar's breadcrumb builds (section with its glyph, the crumbs between muted, the graph with its icon, the last crumb primary) instead of one joined string cut at its tail; each crumb is cut on its own by a fair-share layout in the design system | S20-D8 | — | [Plan](prs/S20-42-history-rows-layered-crumbs.md) | Landed in #1332 |
| S20-43 | The toolbar's breadcrumb cuts each crumb on its own | 22 | Swift: the toolbar's breadcrumb draws the graph's icon and uses S20-42's fair-share layout, so a long Source title or graph name no longer crowds out the last crumb | S20-D9 | S20-42 | [Plan](prs/S20-43-toolbar-breadcrumb-cut.md) | Planned |
| S20-44 | Promoted means every card is promoted | 23 | A graph reads Promoted on the Sources list once any one card is filed (`SourcesGraphCounts.status`: `filed > 0`); `evidencegraphs.Progress` counts the primary-kind Subjects beside `FiledCount`, `EvidenceGraphProgress` carries it, and the status is Promoted only when every one is filed | — | — | [plan](prs/S20-44-promoted-every-card.md) | Planned |
| S20-45Q | Retirement is an event | 24 | A researcher can record a retirement only as their own event type, because §3.4's seed has none; seed `retirement`, with its label, its Evidence graph sentence ("John Smith retired") and the convention in §3.4, plus a dogfood script | — | — | `quick-pr` | Scoped |
| S20-46Q | A marriage line says what is unknown | 25 | A marriage with no date and no place reads a bare "m." on the Family section, because `PersonLifeDisplay.eventLine` builds the line `.omitted` and marriage has no stated copy; build it `.stated`, with stated copy for marriage and for a line that names the spouse | — | — | `quick-pr` | Scoped |
| S20-47 | Promote auto-selects only on what identifies a record | 26 | Go and Swift: graph alignment's section gains a per-kind requirement (a person's name; an event's participant) that a pair meets before the walk places it or the row starts on it; the look-alike check between rows that would be New, and the app's "looks the same" warning, go | — | — | [Plan](prs/S20-47-auto-select-on-identity.md) | Planned |
| S20-48Q | Only a household lists its members on a Timeline row | 27 | A Timeline row reached through the Air Force lists every other Air Force member whose membership window overlaps the war, a member with no life dates included, because `orgEvents` lists members for every organization type; `orgTypes` gains a lists-members field, on for household only, and `orgEvents` reads members only where it is on | — | — | `quick-pr` | Landed #1341 |
| S20-49 | A dropdown's click does not move the focus | 28 | A click on a `PVSelect` writes the focus to its trigger as the menu opens; on a window with nothing focused the write misses and SwiftUI puts the focus on the page's first stop (Promote's row 1, which scrolls), and closing the menu drops the focus; stop writing focus on open, and route the open menu's keys through `.pvPopup`'s watcher into `PVSelectSession` | — | — | [plan](prs/S20-49-select-focus.md) | Landed #1347 |
| S20-99 | Spike close / docs | — | The ship logs' follow-ups triaged, [`archive-docs`](../../../.agents/skills/archive-docs/SKILL.md) | — | all | — | Scoped |

## Design track

Briefs are written one at a time, just before their plan. **[S20-D1](design/archive/S20-D1-artifact-sheet-file.md)** (board agreed 2026-12-12), the Artifact sheet's edit mode for an Artifact with no file, its read-only file name for one that has a file, and the Add file dialog's removal, gates S20-29. **[S20-D2](design/archive/S20-D2-list-rows-no-badges.md)** (boards agreed 2026-12-12), the Conclusion list rows (People, Events, Places, Organizations) without their +N badges, gates S20-30: a removal, drawn so the four rows' title and date-and-place lines are seen to hold their places with the badge gone. **[S20-D5](design/archive/S20-D5-timeline-row-no-badge.md)** (board agreed 2026-12-12), the Person page's Timeline event row without its +N, also gates S20-30 (added while planning it, 2026-12-11: the row shares the Events row's line). **[S20-D3](design/archive/S20-D3-likeness-viewer-whole-photo.md)** (board agreed 2026-12-16), the likeness viewer with the whole photo and the outline (hover, keyboard focus, the fallback crop), gates S20-31. **[S20-D4](design/archive/S20-D4-likeness-viewer-pdf-page.md)** (board agreed 2026-12-17), the likeness viewer on a PDF page, outlined, iterates on S20-D3's board and gates S20-32. **[S20-D6](design/archive/S20-D6-place-period-as-ofs.md)** (board agreed 2026-12-16), the Place page's Period row and its related places' period lines with as-ofs, gates S20-33. **S20-D7**, where the workspace reports a shared list that failed to load, was waived while S20-39 was planned (user, 2026-12-18): the report is a toast and each page shows the Empty state it already has. **[S20-D8](design/archive/S20-D8-history-rows-layered-crumbs.md)** (board agreed 2026-12-17), the Back / Forward menu's row as layered crumbs (the glyphs, the muted crumbs and the primary last crumb, the cap and the cut, the 800pt menu), gates S20-42. **[S20-D9](design/S20-D9-toolbar-breadcrumb-cut.md)** (board agreed 2026-12-19), the toolbar's breadcrumb with the graph icon, the same cut, the `›` separator and a monospaced last crumb only for a ref, iterates on S20-D8's board and gates S20-43. Every other PR here either leaves its views as they look today or changes only words:

- S20-08 changes copy (a corrected string through [`add-localized-string`](../../../.agents/skills/add-localized-string/SKILL.md)).
- S20-09Q shows the notice a deleted Source type's page already shows, with new words.
- S20-10 refuses an action and shows the editor that is already open; it draws nothing new.
- S20-06 adds no prompt: a link opens or does nothing.
- S20-19 treats a save as saved; if it says anything, it is a notice the app already shows, with new words.
- S20-20 sends one write from a sheet that looks the same.
- S20-21Q adds the Source's title to the words of a Back menu row; the row's layout is as it was.
- S20-34Q changes the file another app receives, not a view of Provenencia's.
- S20-35 changes when the engine forgets a kinship result; the Family section reads as it does.
- S20-36 moves value fields into shared types; every page reads as it does.
- S20-37Q changes which records an Evidence graph card's existing title reads from; the card looks as it does.
- S20-38Q changes which links a save's loop check reads; Promote looks as it does.
- S20-39 raises a toast through the workspace's toast list and shows each page's existing Empty state with new words; the graph's palette tools it disables already have a disabled look. Its brief, S20-D7, is waived (user, 2026-12-18).
- S20-40Q makes three checklists taller: a removal of a height cap, with nothing new drawn. Its brief is waived (user, 2026-12-17).
- S20-41Q changes which parts a reconciled name holds; the Person page draws them as it does.
- S20-44 changes when an existing status reads Promoted; the badge, the filter and the card look as they do.
- S20-45Q adds a row to the event type picker and new words to a connection line; nothing new is drawn.
- S20-46Q draws a missing half of a marriage line in `PVDatePlaceLine`'s existing stated form, the header's "date unknown" and "place unknown"; nothing new is drawn.
- S20-47 changes which record a Promote row starts on, and shows one warning in fewer cases; nothing new is drawn.

A plan that finds it needs a view to look different stops and asks for a brief ([`plan-pr`](../../../.agents/skills/plan-pr/SKILL.md)).

## Slices

**Check** = what you can verify in the app when the slice lands.

```text
BATCH 1 — Search and web addresses
  S20-01  Search survives accents and keeps name words
  S20-02Q A web address keeps the case it was typed in      (quick-pr)
  S20-22  Search reads stored keys, not every candidate's text
  Check: bar 1, 2 and 3.

BATCH 2 — File rows and the audit trail
  S20-03  A damaged File row never hides a page
  S20-04  A delete records every row it removes
  S20-18  Verify mode fails on an unrecorded row
  S20-19  A write that saved is never reported as failed
  S20-24Q A layout create records the whole row            (quick-pr)
  S20-25  An audited row is recorded from the stored row (preparatory)
  Check: bar 4, 5, 16, 18 and 19.

BATCH 3 — Organizations in Promote
  S20-05  A shared member counts once, whatever their roles
  Check: bar 6.

BATCH 4 — PDF viewer
  S20-06  A PDF's links are checked and its text is read off the main thread
  Check: bar 7 and 8.

BATCH 5 — Titles, dates and typed work
  S20-07Q The crumbs and history read a record's live title (quick-pr)
  S20-08  Organization lines say what they mean
  S20-09Q Back to a deleted Evidence graph says so          (quick-pr)
  S20-10  The Properties and Metadata fields pages keep typed work
  S20-11  Hidden Source pages count toward the cache cap
  S20-20  A new Property and its types are one save
  S20-21Q A graph's row in the Back menu names its Source   (quick-pr)
  Check: bar 9 to 13.

BATCH 6 — Kinds are data
  S20-12  Record places come from the kind list             (preparatory)
  S20-13  A kind's list summary is one entry                (preparatory)
  S20-14  An event's title has one builder and one count rule
  S20-17Q A kind missing from a registry fails a test       (quick-pr)
  Check: bar 14.

BATCH 7 — Guidance and gates
  S20-15Q The domain documents and the kind guides cover organizations (quick-pr)
  S20-16Q Reviewer routing and the lenses learn from the audit         (quick-pr)
  Check: bar 15.

BATCH 8 — Timing tests
  S20-23  Timing tests run on the Mac, and CI checks no time
  S20-28  The Swift timing tests check time only in the perf step
  Check: bar 17.

BATCH 9 — Writes say what they changed
  S20-26  Deletes and creates reach the cache through their effects
  S20-27  A relabel or a type change reports the Source pages it restates
  Check: bar 20 and 21.

BATCH 10 — A file for an Artifact made without one
  S20-29  The Artifact sheet adds a file to an Artifact that has none   (brief S20-D1)
  Check: bar 22.

BATCH 11 — Conclusion lists show what was chosen
  S20-30  Conclusion list rows drop their +N badges   (briefs S20-D2, S20-D5)
  Check: bar 23.

BATCH 12 — The whole picture in the gallery viewer
  S20-31  The gallery viewer shows the whole photo with the likeness outlined   (brief S20-D3)
  S20-32  A likeness from a PDF shows its page   (brief S20-D4)
  Check: bar 24.

BATCH 13 — A Place known to exist at a date
  S20-33  A Place's period reads its as-ofs   (brief S20-D6)
  Check: bar 25.

BATCH 14 — A copy that leaves the store is marked
  S20-34Q Open's copy carries the quarantine mark   (quick-pr)
  Check: bar 26.

BATCH 15 — Kinship results follow what they were built from
  S20-35  Kinship results drop through their inputs
  Check: bar 27.

BATCH 16 — A value's slots are declared once
  S20-36  A value's slots are declared once   (preparatory)
  Check: bar 28.

BATCH 17 — Only the built-in title fields name a record
  S20-37Q Only the built-in title fields name a record on the Evidence graph   (quick-pr)
  Check: bar 29.

BATCH 18 — A filed link has one type in the loop check
  S20-38Q A filed link has one type in the loop check   (quick-pr)
  Check: bar 30.

BATCH 19 — A shared list's failed read is reported once
  S20-39  A shared list's failed read is reported once
  Check: bar 31.

BATCH 20 — A checklist is as tall as its rows
  S20-40Q A checklist is as tall as its rows   (quick-pr, brief waived)
  Check: bar 32.

BATCH 21 — A nickname from one record wins over the same word as a given name
  S20-41Q A nickname from one record wins over the same word as a given name   (quick-pr)
  Check: bar 33.

BATCH 22 — History rows read as layered crumbs
  S20-42  A history row reads as layered crumbs   (brief S20-D8)
  S20-43  The toolbar's breadcrumb cuts each crumb on its own   (brief S20-D9)
  Check: bar 34 and 35.

BATCH 23 — Promoted means every card is promoted
  S20-44  Promoted means every card is promoted
  Check: bar 36.

BATCH 24 — Retirement is an event
  S20-45Q Retirement is an event   (quick-pr)
  Check: bar 37.

BATCH 25 — A marriage line says what is unknown
  S20-46Q A marriage line says what is unknown   (quick-pr)
  Check: bar 38.

BATCH 26 — Promote auto-selects only on what identifies a record
  S20-47  Promote auto-selects only on what identifies a record
  Check: bar 39.

BATCH 27 — Only a household lists its members on a Timeline row
  S20-48Q Only a household lists its members on a Timeline row   (quick-pr)
  Check: bar 40.

BATCH 28 — A dropdown's click does not move the focus
  S20-49  A dropdown's click does not move the focus
  Check: bar 41.

S20-99 — Spike close / docs
```

Which PRs can run in parallel: the batches are independent of each other, and so are the PRs inside one, except for five links. S20-23 renames timing tests and moves their helpers: a PR that adds or edits a timing test and lands after it uses `core/perftest`. S20-06 waits on S20-02Q, because a PDF's link opens through `OpenHref` and must keep its case; S20-18 waits on S20-04, whose changes its check counts; S20-19 waits on S20-03, which changes `UpdateArtifact`'s read first; S20-20 waits on S20-10, which changes how the Property create sheet saves; S20-21Q waits on S20-07Q, which changes the same label rule; S20-25 waits on S20-24Q, which makes `layoutCreated` the one layout create that S20-25 then shares with the layout facet; S20-27 waits on S20-26, which changes what the Metadata fields list follows and the Source shell's patch that S20-27 reuses; S20-32 waits on S20-31, which adds the source and the outline it extends; S20-43 waits on S20-42, which adds the layout and the crumb glyphs it uses. Seven of the eight quick PRs (S20-02Q, S20-07Q, S20-09Q, S20-15Q, S20-16Q, S20-17Q, S20-24Q) can ship at once. No PR waits on an answer from the user. Files two PRs edit, where whichever lands second rebases: `macos/App/Platform/L10n.swift` and the string catalog (S20-08, S20-09Q, S20-12); `docs/catalog-caches.md` (S20-11, S20-15Q); `add-workspace-place` (S20-11, S20-12, S20-13); `add-seeded-vocabulary`'s kind table (S20-12, S20-13, S20-14, S20-15Q, S20-17Q); `WorkspaceLocationLabels.swift` (S20-07Q, S20-21Q); `WorkspaceToolbar.swift` (S20-07Q, S20-21Q); `PropertiesModel.swift` and `PropertiesModelTests` (S20-10, S20-20); `conclusionsummaries`' `compose.go` and `events.go` (S20-13, S20-14); `core/database/searchindex` (S20-14, S20-22); `core/database/sourcemetadata/sourcemetadata.go` (S20-24Q, S20-25); `CatalogQueryRegistry.swift` and `catalog-caches.md` (S20-11, S20-26, S20-27; S20-12 for `CatalogQueryDescriptor.conclusionList`, which S20-26 extends); `core/database/effects/registry.go` (S20-26, S20-27, and S19-23 in Spike 19).

**Spikes 18 and 17 closed on 2026-12-07** ([Spike 18's decisions](../archive/spike-18/README.md#decisions), [Spike 17's decisions](../archive/spike-17/README.md#decisions)).

- Spike 17's close wrote "Organizations and households" in the conclusion layer document, corrected its kinds list and deleted the spike's folder. S20-15Q links to that section and adds only what the other two documents lack.
- The close also added, to the builder question in [`ideas/event-titles-review.md`](../../ideas/event-titles-review.md), two readers that title an Event outside the rule. S20-14 takes the builder and leaves the two readers there.
- A Context line that names a Spike 17 plan or decision (S17-07's D-5, S17-08's D-12) means that plan in git history before `973812f`, or the decision as Spike 17's decisions note records it.
- Spike 18 closed with every row landed or descoped, so no Spike 18 PR shares a file with a PR here.

**Spike 19 opened on 2026-12-07, after this map was reviewed** ([Spike 19's map](../spike-19/deployment-plan.md)). It puts Observation entry on the Evidence graph's cards and makes the Citation composer a Citation editor, so it is the composer redesign the spike-wide rule waits for. No PR here waits on one of its PRs. These rows share a file with one, and whichever lands second rebases:

- **S20-11 and S19-23** both edit `CatalogQueryRegistry.swift`, `catalog-caches.md` and `add-workspace-place`: S19-23 declares a patch on `.evidenceGraph`, and S20-11 changes what `deletedWith` declares, on the `.citationsByArtifact` entry among others. S20-11 also moves two tests in `CitationComposerModelTests`, a file S19-16 cuts down; S20-11's plan reads that file as it stands then.
- **S20-04 and S19-23** both read or edit `core/database/effects/registry.go`: S20-04 reads its declaration of the owned tables, and S19-23 changes the Observation effect. S20-04 also renames `deleteimpact.eraseObservation` to `releaseObservation`, which S19-23's plan names as a writer of `observations`.
- **S20-09Q and S19-01** both edit `EvidenceGraphView.swift`, which S19-01 splits by job. S20-09Q is quick and can land first; after S19-01 its one line is in whichever file reads the graph's presence.
- **S20-10 and S19-08** both use `PVInlineDraft`: S20-10 adds the refusal, and S19-08's card row holds a draft of that type. Spike 19 decided that a click off a card closes an open row and discards what was typed, with no question, so a card does not call the refusal. This spike's rule, "An action inside a page never replaces an open draft", binds the pages S20-10 names; the card row is Spike 19's exception.
- **S20-07Q, S20-21Q, S20-42, S20-43 and S19-25** all edit `WorkspaceToolbar.swift`; S19-25 adds a focus section to it.
- **S20-21Q, S20-11, S20-09Q and S19-28.** S19-28 makes the Citation composer a page of the Evidence graph's place: its Back menu row reads "Citations" (`WorkspaceLocationLabels.swift`, which S20-21Q edits), and its `PlaceRegistry` place and keys fold into the graph's (S20-11 edits the registry's `deletedWith` and `graphViews`). S20-09Q's gone notice on `EvidenceGraphView` moves to the place root that holds both pages. Whichever lands second rebases; S20-21Q's check for a composer row then reads "Citations".
- **S20-31 and S19-35** both edit `ConclusionDetailGallery.swift`: S19-35 sends a gallery picture's Observation link to the graph, and S20-31 changes what the viewer it opens shows.
- **S20-19 and S19-14.** S19-14 adds a write handler (Move to Citation). If S20-19 has landed, that handler needs no engine change: `withProjectCatalog` turns an error after its commit into `writes.saved_not_read`, as `add-ffi-handler` says.
- **S20-39, S19-16 and S19-28.** S19-16 put a failed Properties read in the Evidence graph's read-error callout (`EvidenceGraphModel.graphReadError`, `readGraphAgain`); S20-39 takes it out again, into the workspace's report. S19-28 folds the composer into the graph's place; S20-39's opening reads leave the place's keys as they are.

### Dependencies at a glance

```text
S20-02Q ──▶ S20-06
S20-04  ──▶ S20-18
S20-03  ──▶ S20-19
S20-10  ──▶ S20-20
S20-23  ──▶ S20-22
S20-07Q ──▶ S20-21Q
S20-24Q ──▶ S20-25
S20-26  ──▶ S20-27
S20-31  ──▶ S20-32
S20-42  ──▶ S20-43
```

---

## PR scopes

Input to [`plan-pr`](../../../.agents/skills/plan-pr/SKILL.md). Each names its audit items; the evidence, the failing tests and the line numbers are in [the audit](app-audit.md).

### Batch 1 — Search and web addresses

#### S20-01 — Search survives accents and keeps name words

**Ships.** A body snippet is cut from the original text between letters: `snippetAround` finds the word by walking the original with the fold the match uses, so a note with accents is found, its snippet is valid text, and `quebec` centres the snippet on "Québec". A word that is a kind word, or starts like one, is still searched as text: "Even Hansen" and "Mary Place" rank the person of that name first. `tokenize` drops NUL and other control characters, so a pasted NUL no longer returns SQLite's error. A query word with a dash or a slash is matched as its parts as well as whole, whether or not a part has a folded spelling: `matchTerm` adds the parts every time, as it does today only when one folds, so "Soby-Kirke" finds "Søby Kirke register".
**Not this PR.** Control characters in stored labels ([idea](../../ideas/text-input-rules.md)); search kinds owning their columns ([idea](../../ideas/search-index-followups.md)).
**Check.** Bar 1 and 2; the audit's `TestNoteSnippetIsValidUTF8` passes with its three notes, and a fuzz over `snippetAround` holds `utf8.ValidString`; "org smith" still lists organizations first; "Soby-Kirke" finds the Source that "Søby-Kirke" finds today, and a ref typed with its dash still lists its record first.
**Context.** Audit H1, M2, L6, and the hyphen item pulled in from [`ideas/international-names.md`](../../ideas/international-names.md) (2026-12-07); rules "A snippet is cut from the original text, between letters" and "A hyphenated query word also matches as its parts"; `matchTerm` (`core/search/fts.go:573`) and `searchindex.QueryPart`, which spell a query word as the index does; `valuecompare.TextKey` (`core/valuecompare/text.go`), the fold `matchFields` uses at `registry.go:270`; `firstChars` (`core/search/fts.go`), which moves onto `valuecompare.FirstLetters` with the snippet's cut; [`add-searchable-kind`](../../../.agents/skills/add-searchable-kind/SKILL.md) line 53, updated here for the kind-word rule; rule "A kind word is a hint, and it is still searched as text". A snippet is at most 48 characters whatever the note's length, so a 10,000-character note costs one pass.
**Changes.** `snippetAround`, `readKindWords` and `tokenize` in `core/search/registry.go`; `matchTerm` in `core/search/fts.go`; `TestNoteSnippetIsValidUTF8`, the fuzz and kind-word rows in the registry tests, and a "Soby-Kirke" row in `TestBuildMatchQueryAddsFoldedSpelling`. Left planned: it fails "one behavior" (a failing search and a ranking rule).

#### S20-02Q — A web address keeps the case it was typed in

**Ships.** The wrong result: `https://drive.google.com/file/d/1AbCdEfGhIjK/view` is stored and opened as `…/1abcdefghijk/view`, because `urlshape.Canonical` lower-cases the whole string and `sourcemetadata.normalizeValue` stores what it returns. The fix lower-cases the scheme and the host and keeps the rest; `openHref` builds on it.
**Check.** Bar 3.
**Context.** Audit H2; rule "Only the scheme and the host of an address are folded"; `core/database/sourcemetadata/sourcemetadata.go` `normalizeValue` (read only).
**Changes.** `Canonical` in `core/urlshape/urlshape.go`; `TestCanonicalLowercases` and the mixed-case row of `TestOpenHref` rewritten to hold the new rule, with a path, a query and a scheme-less host.

#### S20-22 — Search reads stored keys, not every candidate's text

**Ships.** A search no longer folds every candidate's full text on each keystroke. Today `mergeFTS` returns every matching document with its whole note, and `matchFields` builds each field's `valuecompare.TextKey` per candidate per query: a word common to 3,000 Sources with 10,000-character notes costs about 468 ms (`BenchmarkSearchCommonWordInNotes/3000` at S20-01's head). The index writer stores each field's key beside its text, ranking reads the stored keys, and the snippet (built only for the page's hits since S20-01's D-11) still folds the original. Results and their order do not change.
**Not this PR.** Search kinds owning their columns ([idea](../../ideas/search-index-followups.md)); word starts for kind keys stay computed per field that holds a kind key (S20-01 D-7).
**Check.** The search ranking tests (`TestDogfoodQueriesRank`, `TestHandleSearch*`) pass unchanged; `BenchmarkSearchCommonWordInNotes/3000` well under its S20-01 figure; a rebuilt index after the projection version bump gives the same hits.
**Context.** Follow-up of S20-01 ([ship log](prs/S20-01-search-accents-name-words.ship.md), user 2026-12-07). `catalog_search_docs` and its `folded` column (`core/database/migrations/000060.sql`), written by `searchindex.Upsert`; `ProjectionVersion` and `RebuildAll` refill a changed projection, so no stored user data moves (rule "No migration carries stored data"); `fieldValuesForKind` and `matchFields` in `core/search`; the key is the fold `valuecompare.TextKey` at `Equivalent` with `valueWords`, the one rescoring uses. Scale: the stored keys add about the text's size to the index.
**Changes.** A catalog format step adding the key columns ([`add-catalog-migration`](../../../.agents/skills/add-catalog-migration/SKILL.md)); `searchindex` writes them; `core/search` scans and ranks from them. Left planned: schema and a ranking path.

### Batch 2 — File rows and the audit trail

#### S20-03 — A damaged File row never hides a page

**Ships.** `core/database/files` gains one tolerant parse, the one `RelPaths` makes for each row: a File whose checksum or path does not parse reads as no path and no error, and so does a row that is missing. The four callers of `files.ReadRelPath` use it, or the plan says why one keeps its error: `artifactProto` (`api/ffi/handlers/artifacts.go:303`), `derivedRelPath` (`thumbnails.go:29`, through which `existingThumbnailRelPath` and the thumbnail pass read), `existingSourceCoverThumb` (`core/database/searchindex/searchindex.go:656`, which holds columns from a join and no File id) and `core/derivatives/ensure.go:173`. With it the Source page opens, and the read `UpdateArtifact` makes after its commit succeeds. The attach becomes one transaction through `Staged.InsertTx`, which already finds a File stored under the same checksum; it gains the two things only `CommitFile` does, the reuse's `ingested_as` change and `Reused`. A new or reused File is then a change in the attach's revision. `CommitFile` goes, and with it the separate `reuse_file` revision; `ingest.File`, the tests' and fixtures' helper, calls the same path. `add-ffi-handler` line 69 teaches it.
**Not this PR.** One helper for every handler that reads after its commit (to the user, in [the review](deployment-plan.review.md#to-user)); a refused image's glyph ([idea](../../ideas/depictions-and-likenesses.md)); the thumbnail pass reopening a closed project ([idea](../../ideas/project-open-and-close.md)).
**Check.** Bar 4, with the audit's two damaged catalogs: `GetSourceWorkspace` answers, `UpdateArtifact` returns the renamed Artifact, and the Source's cover thumbnail and the thumbnail pass do not fail on the same row.
**Context.** Audit M9, L9 (b); rule "A File row that cannot be read is a file the app will not show, and `core/database/files` says so once"; S18-18's plan and ship log for the first half of this fix; `core/database/files/files.go` `ReadRelPath` (`:58`) and `RelPaths` (`:104`); `core/ingest/file.go` `CommitFile` (`:173`), `recordReuse` (`:284`) and `File` (`:151`); `core/ingest/stage.go:186` `InsertTx`. Both commit paths install the object through `s.install()`, so nothing about the stored bytes changes. A Source page of 500 Artifacts still reads each File row once.
**Changes.** The parse in `core/database/files`; `artifactProto` and `IngestArtifactFile` in `api/ffi/handlers/artifacts.go`; the three other callers named above; `InsertTx`, `CommitFile` and `File` in `core/ingest`; `artifacts.AttachFile`, which holds the attach rule inside the write, and `artifacts.Update`, which stops attaching; `derivatives.Plan`, which returns a stored thumbnail first, so the tile agrees with the cover; a handler test for each damaged row and one for a stopped attach. Re-planned (2026-12-07): the plan review moved the attach rule and the thumbnail order into core. Left planned: it fails "one behavior" (a read that tolerates damage and an attach in one commit), and the attach changes a transaction's shape.

#### S20-04 — A delete records every row it removes

**Ships.** Each owned table is declared once beside `ownedPlan` (`core/database/deleteimpact/register.go:31`): its entity, read from `effects` (`registry.go:512`), and its row map (`datevalues.RowMapTx`, `namevalues.RowMapTx`, `depictionvalues.RowMapTx`, and a File's field map, which moves from `core/ingest/file.go` `insertFile` to `core/database/files` so create and delete share it). `releaseSnapItem` and `releaseFile` return `released`, the type `facets.go` already uses for what a release removed. `releaseOwner` (exported as `ReleaseOwner`) and `ReleaseReplaced` read the declaration and return a change for each row and File; `ReleaseReplaced` drops its `entity` and `rowMap` parameters. The Observation, Source, Artifact and facet deletes pass the changes to the write, and `sourcemetadata.Set` returns the layout row it creates. A derived File removed with its source records nothing, as its create records nothing. `ReleaseOwned`, which nothing calls, has gone; `eraseObservation` is now `releaseObservation` (exported as `ReleaseObservation`).
**Not this PR.** Audit rows for deletes made before it (rule "No migration carries stored data"); the check that keeps it fixed (S20-18); a derived File's change, which stays unrecorded until S20-18 marks it.
**Check.** Bar 5's first two sentences; the audit's `TestValueRowDeleteIsAudited` passes; a metadata value saved on a Source with none records the layout row.
**Context.** Audit M8, L9 (a), L15; rule "An owned child's release returns its change, from one declaration"; [`audit-revision-history.md`](../../audit-revision-history.md) §10; [`catalog-deletes.md`](../../catalog-deletes.md). Fan-out: a delete adds at most four changes for each owner it removes (date, name, depiction and its image File); a Source that holds an Artifact is refused, so no delete releases a page of Artifacts, and no timing test is needed (re-scoped while planning, 2026-12-08). Updated here, because the signatures they teach change: `add-catalog-delete` lines 53, 84, 90 and 106, `docs/catalog-deletes.md` lines 10 and 100, `.cursor/rules/catalog-deletes.mdc:11`; `add-depiction-value:39`, `add-date-value:66`, `add-name-value:65`, `.cursor/rules/date-values.mdc:11` and `name-values.mdc:11`.
**Changes.** `releaseOwner`, `ReleaseReplaced`, `releaseSnapItem` and `releaseFile` in `core/database/deleteimpact/release.go`, and the declaration in `register.go`; their callers at `observations/write.go:108`, `observations/update.go:99`, `sources/sources.go:330` and `:457`, `deleteimpact/facets.go:441` (`releaseObservation`) and `artifacts/artifacts.go:281`; `Set` and `layoutAppend` in `sourcemetadata.go`. Left planned: a signature change across five packages is more than "a few functions".

#### S20-18 — Verify mode fails on an unrecorded row

**Ships.** In verify mode, `setUpConn` registers SQLite's update hook on each connection, and `writes.RunChanges` fails a write whose added or removed rows in an audited table differ in number from the created and deleted changes it recorded for that table. The code that writes a derived File returns its change marked unaudited (`derivatives.Commit`, `releaseFile`), which the check counts and the audit and `effects.Resolve` skip, so the app records what it records today. Whatever the check finds in other suites is fixed here; if that is more than a missing return in a helper, the plan stops and asks for a row.
**Not this PR.** Updates, and matching a row by its id (rule "The audit gate is verify mode, and it counts rows"); auditing a derived File.
**Check.** Bar 5's last sentence: with S20-04's change to `releaseSnapItem` and `releaseOwner` taken out, `go-verify` fails on the Observation delete. `go-verify` passes over `./api/...` and `./core/...` with the hook on, and its run time is reported against today's.
**Context.** Audit M8's gate; rule "The audit gate is verify mode, and it counts rows"; `core/database/graphcache/verify.go` `VerifyMode`; `core/database/driver.go` `setUpConn`, which already registers `uuid7` on each connection: a second function over the same per-connection counts lets a write read them through its own transaction; `core/writes/run.go:97`; `core/database/effects/resolve.go:30` `WithoutUnaudited`; `core/derivatives/ensure.go:246`; `scripts/test.sh` (its `go-verify` run); [`add-audit-scope`](../../../.agents/skills/add-audit-scope/SKILL.md), which gains the check. The hook is not called for a table without a rowid; `catalog_search_inputs` is the only one, and it is a derived index.
**Changes.** The hook and the counts in `core/database/driver.go`; the comparison in `core/writes/run.go`; the mark on `rowchange.Change`, read through one `effects.Recorded` rule by `WithoutUnaudited` and `audit.validateChange` (`effects.Unaudited` goes) and skipped by `Resolve`; `core/derivatives/ensure.go` and `releaseFile`; `docs/audit-revision-history.md`, `add-audit-scope` and `add-catalog-delete`. Planned (2026-12-08): the prototype found only the derived File and test closures. Left planned: a new check on every write is a mechanism, not a fix.

#### S20-19 — A write that saved is never reported as failed

**Ships.** When a write handler's call fails after its commit (most often the read that builds its reply), `withProjectCatalog` in `api/ffi/handlers` does not return that error: it logs it and answers `writes.saved_not_read` with the write's effects. The client handles that in one place: it applies the effects, treats the save as done and reloads what it shows, instead of showing a failed save beside a draft the researcher then saves a second time. `add-ffi-handler` teaches the rule. The cited-bridge handler is one of those it changes, so its tests gain the rows Spike 17 did not write: `CreateCitedBridge` through a Membership and through an Organization participation, and the refusals those bridges have (an Organization to a Place through `organization_membership`, a Place to an Organization through `organization_participation`; a membership between two persons and a participation from a person are listed rules and return `connect.invalid`).
**Not this PR.** A read that fails before the commit, which still fails the call and rolls the write back.
**Check.** Bar 16: a handler test fails the read after the commit for each write method the helper serves, and each reply carries the effects and is not the read's error; one Swift test shows the client applying the effects and showing no error.
**Context.** Map review K-11 (user, 2026-12-07); audit L16's bridge tests, which waited for this handler's next change (pulled in 2026-12-07); rule "A write that saved is never reported as failed"; `core/writes/run.go:97` and `core/writes/README.md`, which hold the rule one layer down; `UpdateSource` in `api/ffi/handlers/sources.go` as the shape today (`writes.RunChanges`, then `sources.Get` and `enrichSourceProto`, each returning its error); `writeEffectsProto` in `api/ffi/handlers/write_effects.go`; `provenenciaCall` in `macos/App/Platform/CoreInvoke.swift` and `GoStore.swift`, where a reply or an error reaches the client; `SourceIdentitySection.swift:193` as a call site, whose `catch` keeps the draft. Fan-out: about 24 of the 56 write handlers read after their write, by a regex count; the plan lists them from the code. The plan chooses how the reply says "saved, not read" (a field on `WriteEffects`, or an error code of its own that carries the effects) from how the client's call sites use the row, and stops for the user if neither can be handled in one place on the client. [`add-ffi-handler`](../../../.agents/skills/add-ffi-handler/SKILL.md).
**Changes.** `withProjectCatalog` in `api/ffi/handlers`; the error's effects in `api/proto/engine.proto`; its one reader on the client; the two tests; rows in `TestCreateCitedBridge` (`api/ffi/handlers/connect_test.go`); `add-ffi-handler`. Left planned: Go, proto and Swift, and more handlers than "a few functions".

#### S20-24Q — A layout create records the whole row

**Ships.** The wrong result: on a board with no layout row for a field, dismissing the suggested field records a create with `dismissed` alone, and a reorder records one with `sort_order` alone, while the stored row holds both (`layoutDismiss` computes the next place; `layoutOrder` leaves `dismissed` at its default). The cause is that `DismissSuggestion` and `Reorder` build the create change from the one column each writes, while `appendLayoutTx` and `insertLayoutTx` go through `layoutCreated`. The fix: on a create, both read the row back with `getLayoutTx`, as `appendLayoutTx` does, and return `layoutCreated`. An update keeps its one-column diff.
**Not this PR.** The metadata board's UI (spike-wide rule); the layout facet's delete change, which S20-25 moves onto the same function.
**Check.** Bar 18: a test makes a layout row through each of the four writers and finds the same keys in each create change.
**Context.** Rule "A layout create is recorded from the stored row"; S20-04, which made `Set` record its layout row through `appendLayoutTx`; `TestSetRecordsLayoutRow` (`sourcemetadata_test.go:4913`) as the test's shape; `layoutDismiss` and `layoutOrder` in `core/database/sourcemetadata/owner.go:140` (read only). A reorder of a board's fields reads back at most one row for each field it creates, a handful.
**Changes.** `DismissSuggestion` (`sourcemetadata.go:609`) and `Reorder` (`:673`) in `core/database/sourcemetadata/sourcemetadata.go`; one test in `sourcemetadata_test.go`. The test passing is the look.

#### S20-25 — An audited row is recorded from the stored row

**Ships.** `core/database/storedrow` reads rows as SQLite stores them and builds create, update and delete changes from them, encoding each column by its stored type; 0/1 columns are declared in `catalogmodel.Table.Bools` (held to the schema's checks) and a composite-key table's entity id column in `effects`. Every create, update and in-package delete of the tables `rowFacet` and `releaseRow` remove (the metadata values and layouts of every level, `citations`, `citation_notes`, `evidence_graphs`, `evidence_graph_artifacts`, `source_notes`, `observations`, `observation_notes`, `source_credibility_assessments`, `subject_type_properties`, plus `identity_claims` and `canonical_entities`, and the owned `date_values` and `depiction_values`) records through it, and so does `deleteimpact`: `rowFacet` and `releaseRow` drop their `col{}` lists, the claim and handle deletes their hand maps, and `ownedRowMaps` reads the two value tables through it. `effects` gets one id-column resolver (`IDColumnOf`, replacing `pkOf`). A test holds each table's delete change to its create change and to the table's columns. `add-catalog-delete`, `add-audit-scope`, `catalog-audit.mdc` and `docs/catalog-deletes.md` teach it.
**Re-planned (2026-12-16):** the per-table row maps in leaf packages stopped at round 0 on an import cycle; the user chose one schema-driven function ([ship log](prs/S20-25-facet-delete-row-map.ship.md)).
**Not this PR.** Audit rows for writes made before it; `name_values` and `files.RowMap` (a name records its parts; a File leaves out empty fields), and audited tables outside the list (`sources`, `artifacts`, vocab tables).
**Check.** Bar 19: every delete and facet test passes with the change rows it expects today, in verify mode too; the new test shows a column added to a table recorded by both its create and its delete.
**Context.** Rule "A delete's change and its create's change come from one function"; `catalogmodel` and `TestPragmaHonesty` as the declaration pattern; `ownedRowMaps` (`deleteimpact/register.go`) for the entity from `effects`; [`catalog-deletes.md`](../../catalog-deletes.md); [`add-catalog-delete`](../../../.agents/skills/add-catalog-delete/SKILL.md). Fan-out: a facet still reads its rows in one query; a create adds one read by key, an update two.

### Batch 3 — Organizations in Promote

#### S20-05 — A shared member counts once, whatever their roles

**Ships.** `graphalign` `segments` adds one result for each neighbour, the best of its links, reading the groups `groupLinks` already builds in `layerAdj`, so a person recorded in a household under two roles counts as one shared member: the household is offered at 1.875 and not placed. `matching-model.md` states the per-neighbour rule, and that the member rule does not weigh an organization's size.
**Not this PR.** A name alone auto-selecting an organization, which stays as it is (audit M1; [idea](../../ideas/organizations-later.md#a-name-alone-auto-selects-an-organization-audit-m1)); a bar for each kind, and label matching (refused in S17-07 D-5); ranking quality ([idea](../../ideas/promote-ranking.md)).
**Check.** Bar 6; the audit's row "one shared member in two roles offers it" passes in `TestOrganizationsPromote`; S17-07's AC-1 rows keep their scores; `TestAlignInvariants` passes.
**Context.** Audit H3, L5; rules "Evidence is counted once for each neighbour" and "A matching name alone still auto-selects an organization"; S17-07's plan, D-4 and D-5; [`matching-model.md`](../../matching-model.md); [`promote-graph-alignment.md`](../../promote-graph-alignment.md) §5; [`add-match-rule`](../../../.agents/skills/add-match-rule/SKILL.md); `evidencelayertest` `Membership(src, art, person, org, role)`, which already takes a role. The grouping adds no comparison: at 60 household graphs of 6 members it compares the same links and keeps fewer results.
**Changes.** `segments` in `core/graphalign/align.go` (`:639`), over `layerAdj` (`:157`); `newPairSegments` in `rows.go` (user, 2026-12-10); `evidencelayertest` `Records.Term` falls back to a researcher's term, so the test cites "Head" on both sides (the double count needs both records to hold both roles: the role is part of the link key); rows in `TestOrganizationsPromote` and two `graphalign` tests. Left planned: the per-neighbour rule is read by every kind, so the ranking tables of `promotealign` and `graphalign` are re-run (more than "two or three tests").

### Batch 4 — PDF viewer

#### S20-06 — A PDF's links are checked and its text is read off the main thread

**Ships.** The PDF viewport sets a `PDFViewDelegate` that takes every link click. A web address is opened through the href the engine builds; any other scheme is dropped; a jump inside the document still works. `documentHasTextLayer` runs off the main actor and stops at the first page with text, and the viewer shows the first page without waiting for it; Find reads the answer when it has arrived.
**Not this PR.** Find's own search on the main actor (the composer's item, dropped in Spike 18); PDF Artifact thumbnails ([idea](../../ideas/depictions-and-likenesses.md)); the composer tests' `seedArtifact` ([idea](../../ideas/swift-test-fixtures.md)).
**Check.** Bar 7 and 8, on a Mac, with a PDF holding one `https:` link, one `file:` link and one page jump, and a 2,000-page scan with no text.
**Context.** Audit H5, M10; rules "A PDF link opens only as a web address the engine built" and "The viewer reads page text off the main actor"; the security lens's line on the sink (`lenses/security.md:129`); how a metadata value's link reaches `OpenHref` (`sourcemetadata.go:92`), which the plan reuses or exposes without a Swift copy of the rule. The traced finding is confirmed in the app before the fix is written.
**Changes.** `ArtifactPDFViewport.swift` (the delegate); `documentHasTextLayer`, `applyLoaded` and the second caller in `ArtifactViewerModel.swift`; a test that a non-web link is refused and that the text-layer answer arrives off the main actor. Those tests need a PDF with links, so the viewer tests' private writers (`minimalPNGData`, `minimalPDFData`, `textPDFData` in `ArtifactViewerModelTests`) move to `ArtifactFileFixtures` with it (pulled in from [`ideas/swift-test-fixtures.md`](../../ideas/swift-test-fixtures.md), 2026-12-07). Left planned: it fails "no new or changed FFI method" if the href needs a call of its own, and "timing or concurrency" for the move off the main actor.

### Batch 5 — Titles, dates and typed work

#### S20-07Q — The crumbs and history read a record's live title

**Ships.** The wrong result: after a research label is saved, or a title changes while its page is in history, the breadcrumb and the Back menu read the old title or the ref, because `LocationNames` has live names for a Source, a graph and a Source type only, and `WorkspaceToolbar` builds one of its labels without `names`. The fix adds a `conclusionTitle` slot that reads the cached page summary through `ConclusionSummaryDisplay.titleSource`, joined by `liveLabel(live:carried:)`.
**Check.** Bar 9.
**Context.** Audit M3; rule "A record's name in the chrome is the live one, else the carried one"; [`add-workspace-location`](../../../.agents/skills/add-workspace-location/SKILL.md). It reads a cached value and loads none: a record with no cached summary keeps its carried title.
**Changes.** `LocationNames` and `labels(for:names:)` in `WorkspaceLocationLabels.swift`; the call at `WorkspaceToolbar.swift:232`; `organizationCrumbReadsTheLiveTitle` in `WorkspaceToolbarBreadcrumbTests`.

#### S20-08 — Organization lines say what they mean

**Ships.** A membership or an Event with one known end reads "from 1985" or "until 2015", through the two strings a dated event's row already uses (`L10n.Dates.rowFromFormat`, `rowUntilFormat`, by `DateRowDisplay.line(date:role:)`); no new date strings. The Timeline's "via" line is one string with its members as arguments; Promote's "· no organization name" and "This organization has no organization name" read "no name" once; `promote.page.mapRestHint` says "every other subject" and names no kind (user, 2026-12-10); the discard confirm names Promote decisions and research labels apart ("2 Promote decisions and 1 research label", user, 2026-12-10); a Place's period rows read "from" and "until" too (user, 2026-12-10); the stale translator comments are corrected.
**Not this PR.** The whole event title rule ([idea](../../ideas/event-titles-review.md)); a research label read as a name by VoiceOver ([idea](../../ideas/voiceover-followups.md)).
**Check.** Bar 10; `aOneSidedMembershipSaysWhichSideItBounds` passes, with a row for an Event; the strings lint passes.
**Context.** Audit M4, L13; [`add-localized-string`](../../../.agents/skills/add-localized-string/SKILL.md); `core/valuecompare/dating.go` `DatingSpan` (read only); rule "A date range with one known end says which end, on every row"; `DateValueDisplay`, the app's other date formatter ([idea](../../ideas/value-formatting.md)): the plan checks that a range with one known end reads the same wherever that one draws it.
**Changes.** The one-sided arms of `span` and the `.span` case in `macos/App/Platform/DateRowDisplay.swift`; `PlacePeriodDisplay`; the Event page's Date row; `PromoteFlow`'s unsaved counts; `PersonAffiliationsSection.swift`; the via line in `PersonTimelineSection.swift`; `PromoteView.swift:289`; the named keys in `L10n.swift` and the catalog; `DateRowDisplayTests`. Left planned: it fails "one behavior" (a date rule and six strings).

#### S20-09Q — Back to a deleted Evidence graph says so

**Ships.** The wrong result: Back to a deleted graph jumps to the Sources list with no word, and Back to its Promote page stays on "This subject can't be promoted." with a Try again that cannot work, because the graph page leaves without a notice and the Promote page never reads the graph's presence. Both pages now leave through `leavesForSectionRoot(when:notice:)` with one notice that says the Evidence graph was deleted. It names no graph: a page reached by Back is built new, the graph's name is read from the session and is gone with the graph, and the location carries the Source's label, not the graph's.
**Not this PR.** A notice that names the graph, which needs the name on the stored location, and leaving to the graph's Source page instead of the Sources list ([idea](../../ideas/evidence-graph-followups.md)).
**Check.** Bar 11.
**Context.** Audit M5; rule "A gone record leaves with a notice, on every page that can show it"; `SourceTypePageView.swift:46` and `SourceTypePageModel.swift:110` as the pattern, whose `goneNoticeUnnamed` is this case; `WorkspaceSession+EvidenceGraphs.swift` `evidenceGraphPresence(id:)`.
**Changes.** `EvidenceGraphView.swift:77`; a gone check on `PromoteModel` and the modifier on `PromoteView`; one string; one test for each page.

#### S20-10 — The Properties and Metadata fields pages keep typed work

**Ships.** `PVInlineDraft` gains the refusal as one method: when the draft is dirty or saving it shows the open editor, counts the refusal and reports it. `SourceNotesSection.beginEdit` moves onto it and drops its own counter; a note delete during a save cannot happen, since the delete confirm waits for the save. On the Metadata fields page, Add field calls it, so a dirty edit stays open, and a click on a field while adding opens that field. The Property create sheet saves through `pvFormDialog(isPresented:…onSave:)` and navigates through `goAfterSaveFromHere()`, and the combo box's add captures it before its task, so a leave held behind either wins. Keep editing leaves the omnibar's query as typed. A failed Property create is announced once. The kit README states the method.
**Not this PR.** The metadata board's own rows (H4, [idea](../../ideas/metadata-board-redesign.md)), which take the method when the board is redesigned; Sign out and Close project discarding drafts before their question ([idea](../../ideas/unsaved-work-followups.md)); a credibility save with no grades ([idea](../../ideas/source-page-followups.md)).
**Check.** Bar 12; `addFieldKeepsAnEditsTypedChanges` passes; editing a note while another is dirty still refuses as it does today.
**Context.** Audit M6, M7, L17; rule "An action inside a page never replaces an open draft, and `PVInlineDraft` holds the refusal"; [the unsaved-work rules](../../macos-client-patterns.md#workspace-session--place-registry-spike-4) and S18-05's plan (in git with #1101), whose Out line said Properties had no such caller; the kit README on `goAfterSaveFromHere()`; [`add-ui-component`](../../../.agents/skills/add-ui-component/SKILL.md).
**Changes.** `macos/App/DesignSystem/Components/InlineEdit/PVInlineDraft.swift` and a kit test; `SourceNotesSection.swift` (`beginEdit` at `:98`, `refusedEditCount` at `:28`) and the counter's two readers, `SourcePageNotesView.swift:41` and `SourcePageModelTests.swift:3853`; `openAdd` (`:238`), `syncSelection` (`:204`) and `clearHistorySelection` (`:232`) in `MetadataModel.swift`; `PropertiesView.swift:742` and `:101`, and the create error moved to the sheet alone (`:486`, `:831`); `OmnibarResultsModel.swift:79` and `go(to:onKeepEditing:)`, which returns whether it went; tests in `MetadataModelTests`, `PropertiesModelTests` and `OmnibarResultsModelTests`. Left planned: it fails "one behavior" (a kit method and four pages), and a held leave is timing the quick loop does not cover.

#### S20-11 — Hidden Source pages count toward the cache cap

**Ships.** `countsTowardHiddenCap` (`CatalogQueryRegistry.swift:34`) becomes `deletedWith != nil`, and `CatalogDeletedEntity.isHiddenCapped` goes with its two readers in `WorkspaceSession.swift` (`:339`, `:622`), so a hidden Source page's and Source type page's keys are evicted past 50 hidden entities with the rest. A `.citationsByArtifact` key holds a graph id and an Artifact id, so it has no `ownId` and declares no `deletedWith` today: it now declares `.evidenceGraph` and which of its ids is the graph's, `warmedKeys(deletedWith:)` reads that id, and a deleted graph's citation lists go with its other keys and count with it toward the cap. A deleted graph's entry in `graphViews` (its camera and its Citations control's memory) is dropped with them. The Move dialog's target list is one memo, not one for each origin Source. `invalidateAll(matching:)`, which nothing calls, goes; `resetForInvalidation()`, which only three tests call, goes with those tests moved onto a path the app uses, or stays if the plan finds none. `catalog-caches.md`'s Cap column, `macos-client-patterns.md` and `add-workspace-place` say that a key deleted with an entity counts, and how a key with two ids names the one that is its entity's.
**Not this PR.** A cap by memory size; the client mutations sent beside a write's effects (S20-26, S20-27).
**Check.** Bar 13; `hiddenSourcePagesCountTowardTheCap` passes; a Source page on screen is never evicted; after a graph is deleted the session holds none of its citation lists and no camera for it.
**Context.** Audit M11, L17, L15; rule "Every key that is deleted with an entity counts toward the hidden cap"; S18-10's plan, which added graphs and left the two-id key and the camera to [`ideas/evidence-graph-followups.md`](../../ideas/evidence-graph-followups.md) (pulled in 2026-12-07); [`catalog-caches.md`](../../catalog-caches.md); [`macos-client-patterns.md`](../../macos-client-patterns.md). At 3,000 Sources visited, 50 pages of up to 500 Artifacts stay; the plan says what a return to an evicted page costs. A graph's citation lists are one key for each Artifact opened in its composer, at most the Source's 500.
**Changes.** `countsTowardHiddenCap` and `isHiddenCapped` (`CatalogMutation.swift:143`); the `.citationsByArtifact` entry and what `deletedWith` declares in `CatalogQueryRegistry.swift`, `warmedKeys(deletedWith:)` and `evict(_:ids:)` in `WorkspaceSession.swift`, and `graphViews`; `SourceMoveModel.swift:71` and the derived key in `WorkspaceSession+Derived.swift`; `invalidateAll(matching:)` in `WorkspaceSession.swift:667` and `resetForInvalidation()` in `QueryHandle.swift:205`, with its callers at `WorkspaceSessionTests.swift:499` and `CitationComposerModelTests.swift:1036` and `:2510`; `CatalogQueryRegistryTests.swift:558` and `:559`, whose two expectations flip; two new tests in `WorkspaceSessionTests` (the cap, and a deleted graph's lists and view memory). Left planned: a cap is a cache shape the plan decides, which the quick loop does not cover.

#### S20-20 — A new Property and its types are one save

**Ships.** `CreatePropertyRequest` carries the Subject types the new Property is added to, and `CreateProperty` writes the Property and each binding in one `writes.Run`, so the reply's effects cover both. The create sheet sends one call; `PropertiesModel.submitCreate` loses its loop of `assignSubjectTypeProperty` calls and the half-done state after it. When a bind is refused nothing is created, the sheet stays open with the error, and Retry is the same save. Today the create and each bind are separate writes from Swift: a failed bind leaves the Property made, and Retry sends the create again, which fails on the duplicate key.
**Not this PR.** Adding or removing a type on an existing Property, which stays one write for each toggle; the order of a type's properties ([idea](../../ideas/properties-and-terms.md)).
**Check.** Bar 12's last sentence: a handler test in which one bind is refused finds no Property and no binding; a Swift test finds one call for a create with two types ticked.
**Context.** Pulled in from [`ideas/properties-and-terms.md`](../../ideas/properties-and-terms.md) (2026-12-07); rule "A new Property and its types are one write"; `CreateProperty` and `AssignSubjectTypeProperty` in `api/ffi/handlers/subject_defs.go`; `properties.Create` and `subjectvocab.AppendBinding`, which both take the transaction; `createAppliesEachWriteAsItLands` in `PropertiesModelTests`, which pins the two-write flow and is replaced; S20-10 lands first, because it moves this sheet's save onto `pvFormDialog(isPresented:…onSave:)` and `goAfterSaveFromHere()`; [`add-ffi-handler`](../../../.agents/skills/add-ffi-handler/SKILL.md). The sheet has one caller of `createProperty`. A Property is added to at most one binding for each Subject type, so the write is a handful of rows.
**Changes.** A repeated type id field on `CreatePropertyRequest` in `api/proto/engine.proto`; `CreateProperty` in `subject_defs.go` and its handler test; `createProperty` on `GenealogyStore`, `GoStore` and `FakeStore`; `submitCreate` in `macos/App/Features/Properties/PropertiesModel.swift`; the replaced test. Left planned: it fails "no new or changed FFI method".

#### S20-21Q — A graph's row in the Back menu names its Source

**Ships.** The wrong result: two Sources whose Evidence graphs are both named "Default" give two Back menu rows that read "Sources" and "Default", and their composer and Promote rows read alike too. The menu's `rows(_:names:)` builds a graph's row from `labels(for:names:)`, whose leaf for a graph is the graph's name alone; the breadcrumb names the Source and the menu does not. The fix puts the Source's title first in the row's label, read through `WorkspaceLocationLabels.sourceTitle(sourceID:carried:names:)` as the breadcrumb's Source crumb is, and joined as a record's section is (`conclusions.section.leaf`).
**Not this PR.** How a long row is cut, a section that never truncates, and two-line rows: they change how the row looks and need a brief (Batch 22 took the first two; two-line rows were refused).
**Check.** Bar 9's last sentence, for a graph, its composer and its Promote page.
**Context.** Pulled in from `ideas/history-menu-labels.md` (2026-12-07; the file deleted with Batch 22); rule "A graph's row in the Back menu names its Source, as the crumbs do"; `WorkspaceToolbar.breadcrumbItems`, which already reads the Source's title for a graph (`evidenceGraphCrumbsNameSourceAndGraph` in `WorkspaceToolbarBreadcrumbTests`); S20-07Q lands first, because it changes `LocationNames` and `labels(for:names:)`.
**Changes.** The row's label, as one function in `WorkspaceLocationLabels.swift` that `rows(_:names:)` (`WorkspaceToolbar.swift:327`) calls, since `rows` is private to the menu and a test cannot reach it; one test of a graph row's label there. The canvas's VoiceOver label is left as it reads.

### Batch 6 — Kinds are data

#### S20-12 — Record places come from the kind list

**Ships.** The four list places and four detail places become `.conclusionList(EvidencePrimaryKind)` and `.conclusionDetail(EvidencePrimaryKind)`: the place ids, presentation ids, registry specs, destination host, query keys and `WorkspaceLocation` cases are built from `EvidencePrimaryKind.allCases`. A kind's place facts go on `PrimaryKindDescriptor`, and its page parts stay on `ConclusionListKind` and `ConclusionDetailBody`; no fourth per-kind type is added. `ConclusionPageSection` and `goneNotice(section:)` read the descriptor instead of comparing to `.person` or switching on the section. The checklist for a kind stays in `add-seeded-vocabulary`'s "Adding a primary kind", whose Swift row is rewritten for the one place; `add-workspace-place` (line 183) links to it. `PrimaryKindDescriptor`'s comment is corrected. Saved history still restores: a stored location decodes to the same place.
**Not this PR.** Pages waiting for a Wide frame ([idea](../../ideas/wide-layout.md)).
**Check.** Bar 14: every list, page, breadcrumb and restored history entry for the four kinds behaves as before; `rg "personDetail|eventDetail|placeDetail|organizationDetail" macos/App` finds only the kind list and the location's coding.
**Context.** Audit M12 (a), L14; rule "These PRs change how kinds are listed, not what the app does"; S17-08 D-12 and S17-09 D-4, which chose the per-kind shape; S17-17's descriptors (`Session/PrimaryKindDescriptor.swift`); `ConclusionListPage.swift:41` `ConclusionListKind`; `ConclusionDetailPage.swift:48` `ConclusionDetailBody`; [`add-workspace-place`](../../../.agents/skills/add-workspace-place/SKILL.md), [`add-seeded-vocabulary`](../../../.agents/skills/add-seeded-vocabulary/SKILL.md), and [`add-workspace-location`](../../../.agents/skills/add-workspace-location/SKILL.md) for the stored form of a location.

#### S20-13 — A kind's list summary is one entry

**Ships.** `conclusionsummaries` already composes the four kinds through `kindReader`, `readerOf` and `readerByKind` (`compose.go:303`). This PR moves the rest of a kind onto that entry: one shared read in place of the four kind reads; its list key, in place of the four `sortX` functions (`order.go:207`); and a shared row head (`RowHead`), in place of the four row methods whose body is the same in four files (`EntityID`, `RowListKey`, `withList`, `isRow`). `PrimaryKind`, `LeadPicture` and `TitleSource` stay on each kind: their bodies differ. No second spec type is added. `promotealign`'s titled-by-ref read no longer asserts an event's row type: each kind answers `OwnTitleSource`, the Event's from `eventtitle`. `add-seeded-vocabulary`'s `LayerSummaries` row and `add-workspace-place` teach the new entry. `PlacesByIDs`, which only tests call (fifteen sites, `TestPlacesByIDs` among them), moves to the package's test support. Every list and summary reads as today.
**Not this PR.** Search kinds owning their columns ([idea](../../ideas/search-index-followups.md)); value columns repeated across readers (S20-36).
**Check.** Bar 14: the list budgets and every test pass, in verify mode too, with no edit but the summary literals that name a head field; `TestReaderByKindIsBuilt` still guards the table.
**Context.** Audit M12 (b), L14, L15; rule "These PRs change how kinds are listed, not what the app does"; `core/database/conclusionsummaries/compose.go`, `organizations.go`, `order.go`; `core/database/promotealign/titledbyref.go`; S17-01's engine kind registry; [`catalog-caches.md`](../../catalog-caches.md) for the entries the readers fill. The plan times the Persons list at 16,000 before and after.

#### S20-14 — An event's title has one builder and one count rule

**Ships.** One builder fills `eventtitle.Parts` for the graph card and the summary, so the two no longer special-case a place apart, and an event's organizations read in one order, by name, as the Organizations list sorts them (user, 2026-12-11). One, a couple and et al. are one count rule over one subjects list, each subject carrying its kind itself (a name or a text), in `eventtitle.Choose`, the handler, the proto's `EventTitleRule` and `EventTitleDisplay`. `core/eventtitle` owns the one Go rendering of a plan's English match text, beside `Choose`, and `searchindex`'s `eventMatchTitle` calls it instead of switching on the rules again. No title's words change.
**Not this PR.** A shorter Timeline title, roles, italic labels inside a title, place depth and the order of people ([idea](../../ideas/event-titles-review.md)).
**Check.** Bar 14: every title in the title tests and every event's search text reads as before, except that two or more organizations read in name order on the card and the record alike.
**Context.** Audit M12 (c), L1, L14; rule "The event title rule's product questions stay in the review"; `core/eventtitle/eventtitle.go`; `core/database/grapheventtitles/grapheventtitles.go`; `core/database/conclusionsummaries/events.go:166` `eventTitle`; `core/database/searchindex/handles.go:412` `eventMatchTitle`; `api/ffi/handlers/event_titles.go`; `macos/App/Platform/EventTitleDisplay.swift`; [`add-ffi-handler`](../../../.agents/skills/add-ffi-handler/SKILL.md). The proto's rule values change, so Go and Swift land together. Updated here: the event title row of `add-seeded-vocabulary`'s kind table.

#### S20-17Q — A kind missing from a registry fails a test

**Ships.** `vocabkeytest` gains a layer and a guard test for each per-kind table that has none. There are two: the shortlist's `Words` and `Dated` maps in `matchregistry`'s alignment section (`alignment.go:13`; a kind in neither is never keyed), whose tests walk the map's own keys, and the endpoints of `productBridges` (`core/connectrules/connectrules.go:65`), where `TestOrganizationBridges` pins one kind. Each guard copies `TestReaderByKindIsBuilt`. `add-seeded-vocabulary`'s kind table names the new layers. The app is as it was.
**Check.** Bar 14's last clause: removing the organization entry from one of the tables fails its guard.
**Context.** Audit M13; rule "A per-kind table has a `vocabkeytest` layer and a guard test"; `core/vocabkey/vocabkeytest/vocabkeytest.go` (`LayerLocation` to `LayerMatch`, `Built`, `Unbuilt`); `TestWeightsAreBuilt` (`core/matchregistry/subject_test.go:14`) as the guard's shape beside the alignment section. Three lists need none: `kindFacts` (`core/vocabkey/vocabkey.go:228`) is the declared list the layers are checked against; `vocabkey.GalleryKeys` is a list of Property keys, and an organization has no picture Property by decision (S17-08 D-6); the event title rule keeps no per-kind list after S20-14.
**Changes.** Layer names in `vocabkeytest.go`; one guard test in `core/matchregistry` and one in `core/connectrules`. The tests passing is the look.

### Batch 7 — Guidance and gates

#### S20-15Q — The domain documents and the kind guides cover organizations

**Ships.** Spike 17's close gave `conclusion-layer-data-model.md` its "Organizations and households" section and corrected its kinds list. This PR corrects what that left: the passage at `interpretation-layer-data-model.md:778`, which lists what an association can model and never says organization, and `catalog-caches.md`, which gains what an organization's and a membership's writes move. Both link to the section and do not restate it. `add-seeded-vocabulary`'s table lists every registry a kind joins (`LayerMatch`, the shortlist, event titles, `GalleryKeys`, `kindFacts`, `connectrules`); `.cursor/rules/seeded-vocabulary.mdc` names `core/database/subjectvocab/registry.go` and globs `subjectvocab`, `vocabkey` and `connectrules`. The comments that say three kinds or leave out `membership_role`, and `use-catalog-session` line 62, are corrected. The app is as it was.
**Check.** Bar 15's first two clauses; `check-guidance-names.py` passes; a reader of the caches document can say what a new membership moves.
**Context.** Audit H6, M13, L15; rule "A domain rule lives in the domain document, written once"; the conclusion layer document's [§9](../../conclusion-layer-data-model.md#9-organizations-and-households); `core/database/effects/registry.go` for what an organization's writes move; `core/database/persondetail/organizationtypes.go`.
**Changes.** The two documents, one skill table, one rule file, and comments in `core/connectrules`, `core/workspacelocation`, `add-audit-scope`, `ConclusionDetailPage.swift`, `CatalogQueryFollows.swift`, `GenealogyStore.swift`; no test changes, since nothing the app runs does.

#### S20-16Q — Reviewer routing and the lenses learn from the audit

**Ships.** `route-reviewers.py` routes `api/libprovenencia`, `core/onboarding`, `core/writes`, `core/eventtitle`, `core/connectrules`, `core/hops`, `core/vocabkey`, `core/workspacelocation`, `core/datevalue`, `core/namevalue` and `core/ref` to the lens each needs, and `core/search` to security as well as performance. The script gains an exempt list and a check that every folder with Go code under `core/` and `api/` is routed or exempt (`core/conclusiontitle`, `core/depictionvalue`, `core/propertymeta`, `core/slug` and `core/valuemark` are the ones still unrouted after the eleven); `scripts/lint.sh` runs it. Each [review class](app-audit.md#review-classes) is one line in its lens's Known traps, or in `review-plan` for the classes that name it.
**Check.** Bar 15's last two clauses, by running the script's `path_hits` over the named folders and its new check with a folder added under `core/`.
**Context.** Audit M14 and the review classes; rule "An unrouted folder is a finding against the table"; S18-32's PR as the pattern (`eca6793`, which touched `review-plan/SKILL.md` and four lenses); [`review-pr`](../../../.agents/skills/review-pr/SKILL.md) lenses; [`workflow-token-reduction.md`](../../ideas/workflow-token-reduction.md) for more trap shapes, which stay there.
**Changes.** `SECURITY_PATHS`, `PERFORMANCE_PATHS`, the exempt list and the check in `scripts/route-reviewers.py`; one line in `scripts/lint.sh`; the lens files and `.agents/skills/review-plan/SKILL.md`. Running the script is the look.

### Batch 8 — Timing tests

#### S20-23 — Timing tests run on the Mac, and CI checks no time

**Ships.** The four parts of the [idea file's direction](../../ideas/performance-tests.md#direction-user-2026-12-07) in one PR (user, 2026-12-07). `core/perftest` holds the one decision rule, the `Perf` name check, `Size` for the small fixture and the history record; `core/workcount` holds counters the engine keeps where it does the work. Every Go timing check moves onto them (the Swift ones stay, user 2026-12-07). The algorithm guards in `promotealign`, kinship and recordlinks become counts. `check-pr.sh` gains `go-perf` and `perf-report.py`. Budgets are re-set from Mac medians.
**Check.** Bar 17: CI passes with no time checked; `check-pr` on the Mac prints `go-perf` and its report; a throwaway change that reprojects every event at a busy place fails a test in the ordinary run.
**Context.** [`ideas/performance-tests.md`](../../ideas/performance-tests.md); Batch 8's working rules; `core/database/databasetest/budget.go`; `promotealign/perf_test.go`.
**Changes.** Two new packages, counters in five engine packages and `identityclaims`, about 25 test files, `check-pr.sh`, one new script, `check-patterns.py`, the go-tests rule, the performance lens and the idea file.

#### S20-28 — The Swift timing tests check time only in the perf step

**Ships.** The Swift half of Batch 8's first rule (user, 2026-12-10, after S20-06's round-1 gate failed on `CatalogListMergeTests.listRowsLargeWriteTakesTheOnePass` while reviewers ran tests, and passed alone at 36 ms against 55 ms). `Timing.swift` takes the decision rule `core/perftest` uses (the median of 7, then of 21 when over) and a small fixture; the timed Swift tests (`CatalogListMergeTests`, `PVProvenanceSheetLayoutTests`, `L10nResolutionTests`) move onto it. The ordinary `xcode-test` step runs them small and checks no time; `scripts/perf.sh` runs them at full size, alone, after its load check, beside `go-perf`.
**Not this PR.** The self-hosted Mac runner and change-point detection ([idea file](../../ideas/performance-tests.md)); a figure history for the Swift tests unless the plan finds `perf-report.py` takes it as is.
**Check.** Bar 17 for the Swift side: `xcode-test` passes with no time checked while the Mac is loaded; `scripts/gate.sh` on an idle Mac times every Swift budget and prints its figure.
**Context.** [`ideas/performance-tests.md`](../../ideas/performance-tests.md) ("The Swift timing tests"); Batch 8's working rules; S20-23's `core/perftest` and `scripts/perf.sh`; `macos/ProvenenciaTests/Timing.swift`; the swift-tests rule.
**Changes.** `Timing.swift` and the three test files; `scripts/perf.sh` and `scripts/test.sh` (a Swift perf run); the swift-tests rule and the performance lens; the idea file's bullet goes.
Re-scoped in planning (2026-12-11): the two merge guards (`listRowsLargeWriteTakesTheOnePass`, `listRowsAtScaleStaysUnderCeiling`) count instead of timing, through the path `merge` returns (user), a patch bump; `perf.sh` decides which timing step a branch needs and `gate.sh` always calls it; `check-patterns.py`'s `test-clock` covers the Swift tests.

### Batch 9 — Writes say what they changed

#### S20-26 — Deletes and creates reach the cache through their effects

**Ships.** Four places where a write's client mutation or an empty re-read does what the effects can. (1) The `artifacts` entry in `core/database/effects/registry.go` gains `Deleted: onDelete(self())`; the Swift deleted-entity enum gains `artifact`, the Source page drops the row from its effects, and `CatalogSourcePageWrite.deletedArtifact` goes with its call in `SourcePageModel.swift:346` and its case in `GenealogyStore.swift:1926`. (2) The Sources list keeps its `source_holdings` re-read; `.createdSource` goes from `SourcesModel.swift:500` and `SourceCopyModel.swift:267` (rule above), and `.sourceRow()` patches only the updates. (3) `conclusionList` gains `.deletedRows(_:of: .handle)` beside its merged re-read, so a deleted Person, Event, Place or Organization leaves the list with no read. (4) A Source type write that changes only `citation_*` columns reports `metadata_field_usage` and not `source_vocabulary`, so the Metadata fields list stops following `source_vocabulary` and a field write reads it zero times: its own row arrives through `.metadataFieldRow()`. Re-scoped in planning (2026-12-10): note and Observation deletes go through effects too (`source_notes` and `observations` report `Deleted`; `.deletedNote` and `.deletedObservation` go, so S19-13's delete applies its effects); the Sources list drops a deleted Source with `deletedRows` and no read; and the registry declares lists as column paths (`ListPath`), replacing the `ListsOnField`, `ListsOnCreateDelete` and `ListsOnDelete` knobs.
**Not this PR.** A relabel's or a type change's Source pages (S20-27); the two mutations the rule keeps.
**Check.** Bar 20, and bar 21's last sentence: the app looks as it did. `CatalogQueryRegistryTests` covers each item with the mutation removed; a Go test holds an Artifact delete's `deleted` ids and a format write's lists.
**Context.** Batch 9's rules; S16-70 (the Source delete that moved to `deleted`, [Spike 16's decisions](../archive/spike-16/README.md#decisions)) as the pattern; [`catalog-caches.md`](../../catalog-caches.md); `CatalogQueryRegistry.swift:180-255` and `:111`; `deletedRows` in `CatalogQueryPatch.swift:31`. Fan-out: an Artifact delete names one id; a Source delete releasing 500 Artifacts names 500, which the page it leaves no longer holds; a Source create reads one row.
**Changes.** The `artifacts` and `source_types` entries in `registry.go`, with a test each; the Swift deleted-entity enum and the Source page's patches; `CatalogSourcePageWrite`, `CatalogMutation` (`createdSource`, `patchedSource`); the `sourcesList`, `metadataFieldsList` and `conclusionList` descriptors; `SourcePageModel`, `SourcesModel`, `SourceCopyModel`, `GenealogyStore`; their tests; `catalog-caches.md` and `add-workspace-place`. Left planned: a new wire value in `WriteEffects.deleted`, and four items across Go and Swift.

#### S20-27 — A relabel or a type change reports the Source pages it restates

**Ships.** The engine reports a keyed read for each Source whose derived metadata rows (suggestions with values, each row embedding its field) a write moves: on `source_metadata_fields`, a `label` change names the Sources that hold a value for the field and those whose type suggests it (`source_type_metadata_fields`); on `sources`, a `source_type_id` change names the Source. The `.sourceWorkspace` descriptor follows that read and drops `boardVocabulary`'s two cases and the `.changedSourceType` invalidation. `.changedSourceType` goes: `SourcePageContext.swift:203` sends `.updatedSource`, and the type's `usedBy` already follows `source_type_usage`. `.updatedMetadataField` stays as a patch-only mutation of the fields list's row, like `.updatedSourceType`.
**Not this PR.** `.wroteTypeSuggestions` and `.changedCitationFormats`, which the rule keeps; the Artifact and graph boards below a Source, unless the plan finds that they embed the field's label too, in which case the same read path names their graphs through `citation_boards`.
**Check.** Bar 21: relabel a field shown on one visited Source page and not on another; only the first reloads. Retype a Source; its page shows the new type's suggested rows.
**Context.** Batch 9's rules; the `.sourceWorkspace` comment in `CatalogQueryRegistry.swift:267`; `ReadSourceRecords` and `ReadSourceHoldings` in `registry.go:56`; `sqlPath` as the shape for the type-suggestion join. Fan-out: a field suggested by a type that 3,000 Sources use names 3,000 ids in one relabel; the client touches only the cached pages (at most 50 hidden and the one on screen). The plan measures the effects' size at that count and caps it, or reports a list, if it is large.
**Changes.** The `source_metadata_fields` and `sources` entries in `registry.go` (and a new `Read` if the plan needs one, with its Swift key); the `.sourceWorkspace` descriptor; `CatalogMutation` (`changedSourceType`, `boardVocabulary`); `SourcePageContext.swift`, `MetadataModel.swift:360`; their tests; `catalog-caches.md`. Left planned: a new read path across Go and Swift, and a fan-out to size.

Re-scoped in planning (2026-12-11, user): a field rewrite reports the field's id and the cached boards match it, as a delete does, so the engine names no Sources and no fan-out needs a cap; `inherited_values` becomes `source_boards`; `CatalogQueryInvalidation` and the descriptor's `invalidation` closure go, since every remaining invalidation is a whole kind.

### Batch 10 — A file for an Artifact made without one

#### S20-29 — The Artifact sheet adds a file to an Artifact that has none

**Ships.** In edit mode, the Artifact sheet shows the **File (optional)** field the add mode shows when the Artifact has no file, built from the same `IngestFileDropRow` and `IngestFileChoice`. Save writes the label, description, metadata and graph links through `UpdateArtifact`, then ingests the file through `ingestArtifactFile` as its own write, as the add Save does; a refused file and a file that did not attach use the add mode's paths (`file.refuse`, `FileNotAttached`), so the Artifact's edits stay saved and the sheet says which file is missing. The file counts toward the sheet's dirty and Save state as it does in add mode.
**Decided in planning** (user, 2026-12-11): the **Add file** dialog goes, and a fileless row's placeholder preview opens the sheet at its File field; an Artifact that has a file shows its name, read-only.
**Not this PR.** Replacing or removing an Artifact's file (Batch 10's rule); any engine, proto or FFI change.
**Check.** Bar 22: add an Artifact with no file, open it from its row's Edit, drop a scan and rename it in one Save; the row shows the scan and the new label. Repeat with a refused file: the label is saved and the sheet names the file.
**Context.** Batch 10's rule; `ArtifactSheet.swift:75` (the file field shown only when `isCreate`); `ArtifactSheetModel.swift` (the add Save's two writes and their failure paths); `SourceArtifactsSection.openAttach` and `confirmAttach` (the Add file dialog); `SourcePageArtifactRow.swift:44-48` (the placeholder's click); S20-03 and S20-19 (an attach stopped halfway; a write that saved is never reported as failed), both landed.
**Changes.** `ArtifactSheet.swift`, `ArtifactSheetModel.swift`; `SourceArtifactsSection.swift`, `SourcePageView.swift`, `SourcePageArtifactsView.swift` and `SourcePageModel.swift` for the dialog's removal; `L10n.swift` and its catalog for any new copy; `SourcePageModelTests` (where the sheet model's tests live). Left planned: a chrome change.

### Batch 11 — Conclusion lists show what was chosen

#### S20-30 — Conclusion list rows drop their +N badges

**Ships.** Batch 11's rule on the four Conclusion lists and the Person page's Timeline event rows. Title +N: `ConclusionListPage` stops passing `extraCount:` to `PVTitleText`, and `extraCount` leaves `ConclusionListKind`, `PlacesListView` and `OrganizationsListView`; the "N more names" part of `L10n.Workspace.placeRowAccessibility` and `organizationRowAccessibility` goes. Place +N: `PersonsListView` draws `PVDatePlaceLine` without `showsExtraPlaces`, and `EventsListView`'s `EventSecondaryLine` stops passing `extraCount:`; the "N more places" part of both rows' labels goes (`PersonsListView.accessibilityLabel`, `EventsListView.placeTail`), and with them the Timeline event row's badge and spoken count, which reuse `EventSecondaryLine` and `EventsList.spokenLine`. What that leaves dead goes: `KeptNames.extraCount` (`PlaceChainDisplay.placeLine` then calls `KeptNames.first`), `CatalogPlaceSummary.extraNameCount` (`PlaceTitleDisplay.swift`), `PVTitleText`'s and `PVDatePlaceLine`'s `extraCount` parameters, `showsExtraPlaces`, `PersonLifeDisplay.LifeLine.extraPlaces`, `EventSecondaryDisplay.Content.extraPlaces`, `L10n.Conclusions.morePlaces` if nothing else reads it, the `PVList` preview's `extraCount:` uses, and the strings that go from `Localizable.xcstrings`.
**Not this PR.** `DerivedPlace.extra` and the detail pages' mixed mark; `PVBadge.moreCount`; any Go or proto change (the counts are computed in Swift).
**Check.** Bar 23: a Place with two kept names, an Organization with two names, a Person with competing birth places and an Event with competing places each show one title or place and no badge; VoiceOver reads each row with no count; the Person page still marks the place mixed, and its Timeline row for that Event shows no badge.
**Context.** Batch 11's rule; [`add-ui-component`](../../../.agents/skills/add-ui-component/SKILL.md) (`PVTitleText` and `PVDatePlaceLine` are kit components), [`add-localized-string`](../../../.agents/skills/add-localized-string/SKILL.md). Shares `L10n.swift` and the string catalog with S20-08, S20-09Q and S20-12: whichever lands second rebases.
**Changes.** The files above; tests that check the counts or the labels follow (`PersonsListTests`, `OrganizationsListTests`, `PersonDetailTests`, `PersonLifeDisplayTests`, `PersonTimelineContentTests`, `PlaceTitleDisplayTests`); `DerivedPlaceTests` stays. Left planned: a chrome change gated by S20-D2 and S20-D5, across four list views, the Timeline row and two kit components.
**Re-scoped (2026-12-11):** the Timeline event row joins (user), with brief S20-D5; the map had missed that it shares the Events row's line. The look tests on `PVTitleText` and `PVDatePlaceLine` go too (plan-pr rule).

### Batch 12 — The whole picture in the gallery viewer

#### S20-31 — The gallery viewer shows the whole photo with the likeness outlined

**Ships.** [Shape](gallery-viewer-whole-image.md#shape) 1 and 2 for photos: `PictureDetail` gains `whole_file` (the File's `objects/…` path and media type), filled by `conclusion_detail.go` for a raster Artifact and empty otherwise; the region rides on `record.recorded`'s depiction (Batch 12's first rule). `ConclusionPictureViewer` decodes the source through `BoundedImageDecode.decode` with the composer's limits, draws it fitted, and outlines the region with `ArtifactRegionGeometry` while the pointer is over it; the keyboard and VoiceOver equivalent is the plan's call within the rule. The viewer's held neighbours (`heldFiles`) hold the decoded photo in place of the crop. The crop shows when `whole_file` is empty or refused.
**Not this PR.** PDF pages (S20-32); a zoom to the region; tiles.
**Check.** Bar 24's photo half: a likeness cut from a group photo opens whole, with the outline on hover and, with Keyboard navigation on, on keyboard focus; VoiceOver says the photo is whole and the likeness outlined; a likeness whose Citation's page changed so its region is no longer readable shows the crop.
**Decided in planning** (user, 2026-12-16): the outline follows the focus ring (it shows on keyboard focus only while macOS Keyboard navigation is on, since the viewer focuses the photo on every open); VoiceOver adds "Whole photo the likeness was cut from", with no position.
**Context.** Batch 12's rules; [design](gallery-viewer-whole-image.md); `api/proto` `PictureDetail`, `api/ffi/handlers/conclusion_detail.go`, `core/depictionvalue` (`Readable`); `ConclusionPictureViewer.swift`, `ConclusionDetailGallery.swift`, `ArtifactViewerModel.load`, `ArtifactRegionGeometry.swift`, `BoundedImageDecode`, `ThumbnailDecodePolicy`; [`add-ffi-handler`](../../../.agents/skills/add-ffi-handler/SKILL.md), [`add-depiction-value`](../../../.agents/skills/add-depiction-value/SKILL.md). Scale: one full decode for the picture shown and one for each of its two held neighbours; a 6,000 × 4,000 scan is the size to measure. Shares `ConclusionDetailGallery.swift` with S19-16 (Spike 19): whichever lands second rebases.

#### S20-32 — A likeness from a PDF shows its page

**Ships.** Go's `depictionvalue.WholeView` admits a PDF with a cited page, and `PictureDetail.whole_page` *(new)* carries that page beside `whole_file`, so the app reads no media type. The viewer draws that one page to an image through `ArtifactRegionCrop`'s PDFKit path with the page's full rect, off the main actor, and shows it as it shows a photo, with the same outline (Batch 12's PDF rule).
**Not this PR.** A PDF viewer or paging in the gallery viewer; PDF thumbnails ([`depictions-and-likenesses.md`](../../ideas/depictions-and-likenesses.md)).
**Check.** Bar 24's PDF half: a likeness cut from page 12 of a PDF opens on page 12 alone, fitted, with the outline on hover.
**Decided in planning** (user, 2026-12-17): the engine sends the page to draw (`whole_page`); the app's own checks are do-no-harm only (a file it cannot read shows the crop, never a crash); VoiceOver says "Whole page the likeness was cut from" on a page; the board reaches the implementer as S20-D3's did, described in words in the plan.
**Context.** Batch 12's rules; S20-31's source and outline; `ArtifactRegionCrop.swift`, `ArtifactPDFViewport` (display only, for reference); `conclusion_detail.go`. Scale: one page rendered per picture shown and per held neighbour, never the document.

### Batch 13 — A Place known to exist at a date

#### S20-33 — A Place's period reads its as-ofs

**Ships.** Batch 13's rules. The seed binds `as_of` to `place`, and a one-off script adds the binding to the dogfood project. Which Properties date a kind becomes one `vocabkey` table (Event, membership, Place, place relationship) that every dating reader reads, the match registry's Event period included; the wire and Swift dating types are renamed without "Event"; one period window, beside `DatingWindow`, leaves an unreadable side open for a Place and a membership (re-scoped 2026-12-16 while planning, user: the match registry gains no Place entry, the rename and the membership window ride here). A Place's period becomes its dating, and `conclusionsummaries` reads it where `periodWindow(shell.StartDate, shell.EndDate)` is read today, so a chain at a date, a link's membership and the chain date of a Place whose period has ended follow the as-ofs. The Place summary sends the dating and the Properties behind it, as an Event summary does, and the Place page's Period row and `PlaceRelationshipRow`'s period line show it through the Event page's dating display. `FakeStore` and `GoStore` carry the change.
**Not this PR.** Hiding the as-of on instantaneous event types (descoped, Batch 13's last rule); Promote comparing two Places by period (`matchregistry` compares no Place period, and this PR adds no Place entry to it); the Places list (it shows no period).
**Check.** Bar 25: on a Place with only an as-of of 1850, the Period row reads "as of 1850"; add a start of 1860 and it still opens on the as-of's side; a person born there in 1855 shows the chain that held in 1855. A Place with a start and an end reads as today.
**Context.** Batch 13's rules; the dating rule in [`structured-date-model.md`](../../structured-date-model.md) and "Periods live on Places" in [`conclusion-reconciliation.md`](../../conclusion-reconciliation.md); `core/valuecompare/dating.go` (`DatingOf`, `SampleExtremes`); `core/matchregistry/subject.go` (`Periods`, `EventPeriod`); `core/vocabkey` (`kindFacts`, the precedent for the dating table); `core/database/conclusionsummaries` (`placeentries.go`, `placechains.go` `periodWindow`, `linkMembership`, `chainQueryDate`, `places.go` `PlaceSummary`, `compose.go` `datingPropertiesByKind`); `core/database/subjectvocab/registry.go`; `api/proto` `EventDating`; `PlaceDetailContent.periodRow`, `PlaceRelationshipRow.swift`, `PlacePeriodDisplay`, `DateRowDisplay.swift`; [`add-seeded-vocabulary`](../../../.agents/skills/add-seeded-vocabulary/SKILL.md), [`add-date-value`](../../../.agents/skills/add-date-value/SKILL.md), [`add-match-rule`](../../../.agents/skills/add-match-rule/SKILL.md), [`add-ffi-handler`](../../../.agents/skills/add-ffi-handler/SKILL.md). Scale: a chain read takes each Place's period once per compose, as-ofs read once each up to the sample cap; a 16,000-person catalog's places are read no more often than today. Domain docs it updates: the seeded-vocabulary document's §3.3, the conclusion reconciliation document's period passage, and the structured date document's dating section (a Place is dated by it too).

### Batch 14 — A copy that leaves the store is marked

#### S20-34Q — Open's copy carries the quarantine mark

**Ships.** Batch 14's first rule for Open. The wrong result: a `.docx` downloaded in a browser and added as an Artifact opens from Provenencia with no Protected View, because `ProjectFiles.copyForOpening` clones or copies the data only (`fclonefileat`, else `copyDescriptor`'s `COPYFILE_DATA`) and sets no `com.apple.quarantine`, and the stored object has none. Set the mark on the copy, from Provenencia, before the copy is locked `0400` (macOS refuses to set an attribute on a file its owner cannot write, as the Finder info removal beside it notes).
**Not this PR.** A record of the mark at ingest, or the attribute on the object in `objects/` (Batch 14's rule: none); refusing `.doc` or `.docx` at ingest; saved and exported files ([`download-files.md`](../../ideas/download-files.md) carries the rule for when they exist).
**Check.** Bar 26: open a `.docx` Artifact twice; Word shows Protected View both times. `xattr -p com.apple.quarantine` on the copy prints a value. A picture and a PDF open as before.
**Context.** Batch 14's rules; `ProjectFiles.swift` (`copyForOpening`, `copyDescriptor`); `IngestMediaPolicy.swift`; S18-16 (the read-only copy).
**Changes.** `ProjectFiles.copyForOpening` (one `setxattr` on the copy, beside the Finder info removal); `ProjectFilesTests` (the copy carries the mark, by the clone path and by the copy path).

### Batch 15 — Kinship results follow what they were built from

#### S20-35 — Kinship results drop through their inputs

**Ships.** Batch 15's rules. The wrong shape: `canonlinks.kinship`'s `Apply` drops the commit's roots and the neighbours `deps` reads off their cached nodes, so a result is dropped only if the nodes linking it to the change are in memory. That holds today only because the graph never drops one node alone (a whole `Drop` also empties the entry), and nothing states it. `pivotResult` gains the keys its derivation read; the deriver reads nodes and links through an `InputScope` for the pivot (the read path that is not stored, for a handle held under the other kind, records into a scope it throws away); a chain result names each event result it reads, and `graphcache`'s `BuiltFrom` drops it with any of them; the entry declares `Inputs` and `BuiltFrom` and drops `Apply`, `deps` and the `NoPageInputs` neighbour walk.
**Not this PR.** The idea file's other five sections; any change to what the patterns imply (`core/kinship`); the page inputs `Relationships` records for the Person page (`PageInputs`, a separate record).
**Check.** Bar 27. No view changes. A test in `canonlinks` removes a birth link with the event and the person out of memory (the test's own way to empty the node cache and keep the entry) and the implied parent and grandparent links go; a test edits a person's name and the results of their events stay held; the existing `TestFor`, `TestForMatchesDerive` and verify-mode suites pass unchanged.
**Context.** Batch 15's rules; [`catalog-caches.md`](../../catalog-caches.md) (the rule that every cache updates exactly, the `canonlinks.kinship` and `conclusionsummaries.places` rows); `core/database/canonlinks/reader.go` (`pivots`, `deps`, `neighborsOf`, `deriver`, `Reader.pivot`, `check`); `core/database/graphcache` `inputs.go` (`InputScope`, `FollowKeys`, `NodeKey`), `cache.go` (`KeyedEntry.Inputs`), `commit.go` (what a commit moves, a removed association's `{assoc}` key included); `core/database/conclusionsummaries/placeentries.go` (the entry to copy); [`add-match-rule`](../../../.agents/skills/add-match-rule/SKILL.md) step 5. Scale: the entry holds up to 65,536 results, 39,506 in `BenchmarkCacheSizes`' `kinship` fill; each now carries its keys in the input index, a person in 20 organizations or an event with 60 household members reading tens of keys. The plan measures the index's heap with that benchmark and states it in the caches document's row.
Left planned: it changes what every kinship read records and how the entry is dropped, more than a minimal change, though no scope line (schema, FFI, package, chrome) is crossed.

### Batch 16 — A value's slots are declared once

#### S20-36 — A value's slots are declared once

**Ships.** Batch 16's rules: S14-36's sharing (`propertymeta.Scalar`, `scalarcols`, `observationrow`) carried to the term, entity, date, name and depiction slots. The stored-form type replaces the hand-listed fields in `graphcache` `Value` (`graph.go`), `TruthRow` (`verify.go`) and `EvidenceObservation` (`evidence_graph.go`); their fillers (`graphcache/load.go`, `graphfill`, `autoreconciler/truth.go`) fill it once. One decode from that form replaces the per-slot decoding in `evidencelayer.Decode` (`values.go`) and in `conclusiondetails`' value read. The guard test lands with them.
**Not this PR.** Adding a new value type; the FFI handlers' and the proto's value messages (`api/ffi/handlers`, `ValueRow`-style wire types), which map the decoded form and stay as they are; the idea file's other sections.
**Check.** Bar 28. No view changes: the existing Go suites, verify mode included, pass unchanged, and the new guard test passes. A reviewer counts the slot lists: `TermID`, `EntityID`, `Date`, `Name` and `ImageFileID` are declared together once for the stored form and once for the decoded form.
**Context.** Batch 16's rules; S14-36 (in git history: the sharing of the scalar columns and the Observation row); `core/propertymeta` (`Scalar`, the `ValueType*` list); `core/database/scalarcols`, `observationrow`; `core/database/graphcache` (`graph.go` `Value`, `verify.go` `TruthRow`, `evidence_graph.go` `EvidenceObservation`, `load.go`); `core/database/evidencelayer/values.go` (`Decode`); `core/database/conclusiondetails/conclusiondetails.go` (`Value`); `core/autoreconcile` (`Value`); [`add-date-value`](../../../.agents/skills/add-date-value/SKILL.md), [`add-name-value`](../../../.agents/skills/add-name-value/SKILL.md), [`add-depiction-value`](../../../.agents/skills/add-depiction-value/SKILL.md) (each says where a value of its kind is threaded; the PR updates any step that lists these readers). Scale: no new read and no extra copy per value; the graph cache holds the same bytes per value, so its heap figures in the caches document stay. Shares `graphcache` with S20-35 and `conclusiondetails` with S20-33: whichever lands second rebases.
Left planned: a refactor across five readers and their fillers, more than a minimal change, though no scope line (schema, FFI, package, chrome) is crossed unless the plan puts the stored form in a new package.

### Batch 17 — Only the built-in title fields name a record

#### S20-37Q — Only the built-in title fields name a record on the Evidence graph

**Ships.** Batch 17's rule in `grapheventtitles`. The wrong result: a Property a researcher made with the label "Toponym" (key `toponym`, origin `user`), recorded on a Place, titles that Place's Event cards ("Birth in Springfield") and makes `NamedSubjects` report the Place named, so Promote does not ask for its research label; the Conclusion page's record list reads only the Provenencia `toponym` (`conclusiondetails`, by Property id) and shows the Place unnamed. It comes from `readNaming`, which looks each Observation's Property up in `propertyKeys` (every Property's key, any origin) and keeps it when the key is `event_type` or a title Property. Match the naming Properties by origin too, so only `provenencia`-origin ones count.
**Not this PR.** The event dates `fromStored` reads by key across origins (`date`, `start_date`, `end_date`, `as_of`): the same reader, but the user ruled on titles only; the question waits in [`event-titles-review.md`](../../ideas/event-titles-review.md#questions-for-the-review). Moving `readNaming` onto `observations.FirstTextOf` (Batch 17's second rule).
**Check.** Bar 29: on an Evidence graph, a Place with only a researcher's "Toponym" record titles no Event card and Promote asks for its label; a Place with the built-in Toponym titles its cards as before. A test in `grapheventtitles` for each: a `user`-origin `toponym` and a `user`-origin `name` name nothing, and the `provenencia` ones still do.
**Context.** Batch 17's rules; `core/database/grapheventtitles/grapheventtitles.go` (`readNaming`, `propertyKeys`, `NamedSubjects`, `fromStored`); `core/database/promotealign/titledbyref.go` (Promote's reader of `NamedSubjects`); `core/database/conclusiondetails/conclusiondetails.go` (the `toponym` Property id, `FirstTextOf`); `core/vocabkey` (`TitleProperty`, `IsTitleProperty`, `OriginProvenencia`); `core/database/properties` (a researcher's Property key is `slug.Kebab` of its label).
**Changes.** `grapheventtitles.readNaming` and the key map it reads (a naming map of `provenencia`-origin Properties beside `propertyKeys`, which the date read keeps); `grapheventtitles` tests for the two cases.

### Batch 18 — A filed link has one type in the loop check

#### S20-38Q — A filed link has one type in the loop check

**Ships.** Batch 18's rule. The wrong result: in one Promote save (`filePass`), a "succeeded by" loop check whose set was read before a two-term link was filed does not see that link, while a check in a later save, which reads the set fresh, does; so the same succession can be saved or refused depending on when the set was read. It comes from `filedLinks` (`core/database/identityclaims/bridgefile.go`), which joins any type Observation of the term (`pt.key = ?`), while `fileBridge` adds the link to the set of `connectrules.Term(keys)` only. Make `filedLinks` count a link under its filed term alone: the term the association was filed with where the bridge keys on its type, else the lowest key of its type Observations, as `Term` picks it.
**Not this PR.** One keyed link set shared by `bridgefile.go` and `graphalign` (the S14-22 notes); the cost of reading every filed link (descoped); what a two-term link shows on any page.
**Check.** Bar 30. No view changes. A test in `identityclaims` files a place link with "part of" and "succeeded by" records, then a succession that would loop through it read as "succeeded by", once in the same pass and once in a fresh one: both give the same decision, and `filedLinks` for `succeeded_by` does not return the link.
**Context.** Batch 18's rule; `core/connectrules/filing.go` (`Term`, `Filed`, `Links.ClosesCycle`), `connectrules.go` (`AcyclicTerms`); `core/database/identityclaims/bridgefile.go` (`filePass`, `fileBridge`, `bridgeTerms`, `findAssociation`, `filedLinks`); [`conclusion-reconciliation.md`](../../conclusion-reconciliation.md) ("No loops").
**Changes.** `identityclaims.filedLinks`' query; `identityclaims_test.go` (the two-term case in one pass and in two).

### Batch 19 — A shared list's failed read is reported once

#### S20-39 — A shared list's failed read is reported once

**Ships.** Batch 19's rules. The wrong result today: when the Properties list fails to load, the Evidence graph names it in its read-error callout (S19-16) while Promote, which reads the same list (`PromoteModel.propertiesKey`), shows nothing, and a page that needs a list reads it only when it opens, so the same failure is reported on one page, missed on the next and worded differently on a third. The workspace reads the five vocabulary lists in `loadOpeningReads` and raises one toast naming a list that failed; the graph's callout goes back to its rows and cells, its connect-rules toast goes, the graph, Promote and the three vocabulary pages show their Empty state while a list they are built from has not loaded, and the graph's tools that need such a list are unavailable.
**Not this PR.** A page's own list (the Sources list, the Evidence graphs list, a Conclusion list), which its page reports; a list read per record (`propertyTerms`, `typeSuggestions`); a Read again button (refused, user, 2026-12-18); the silent pickers on the Source page, the Sources list's Add Source and the composer; reading anything else at open; a change to what any list holds.
**Check.** Bar 31. A `WorkspaceSessionTests` case fails the Properties read at open: one toast names it, a second failed read adds none, a read that succeeds clears it. `EvidenceGraphModelTests`: a failed Properties read leaves `graphReadError` nil and Place and Connect unavailable; a failed connect-rules read posts no toast of the graph's own and Connect is unavailable. A Promote test: a failed Properties read sets no `loadError` and Done is unavailable. Opening a project starts the five reads beside the name-format read and waits for none of them.
**Context.** Batch 19's rules; `WorkspaceSession.loadOpeningReads`, `ensureQuery`, `CatalogQueryKey.Fixed`, `PVToastList`; `EvidenceGraphModel` (`graphReadError`, `readGraphAgain`, `connectRulesError`, `prepare()`), `EvidenceGraphPalette`, `PromoteModel.load`; `PropertiesView`, `SourceTypesView`, `MetadataView`, `SourceTypePageView`; S19-16's ship log (USR-1).
**Changes.** `WorkspaceSession` (the opening reads and the shared-failure state), `EvidenceGraphModel`, `EvidenceGraphView`, `PromoteModel` and `PromoteView`, the four vocabulary pages' failure branch, the strings (`add-localized-string`), `catalog-caches.md`'s note on opening reads.

### Batch 20 — A checklist is as tall as its rows

#### S20-40Q — A checklist is as tall as its rows

**Ships.** Batch 20's rule. The wrong result: on a census Source, the Edit evidence graph dialog's Artifacts list stops at 352pt and shows its own scrollbar over eight Artifacts, while the metadata board beside it makes the dialog tall and leaves empty space under the list. `PVChecklistFrame` (`PVChecklistRows.swift`) wraps its rows in `PVFittedScrollView(maxHeight: 352)`; the rows go in a plain stack, and the dialog's body scroll (`pvFormDialog(scrollsBody: true)`) caps the height.
**Not this PR.** The metadata board's height or layout; the dialog's own cap from the window; a lazy list for a Source of 500 Artifacts (the rows are an eager stack today as well).
**Check.** Bar 32. No code test: how tall a view draws is a manual check (no look tests). Manual: the Edit evidence graph dialog on a census Source shows every Artifact with no inner scrollbar; a Source with more Artifacts than the window holds scrolls the dialog's body; the Copy source dialog and the Artifact sheet's Evidence graphs list read the same way. The PR body says the brief is waived (user, 2026-12-17).
**Context.** Batch 20's rule; `PVChecklistFrame` (`macos/App/DesignSystem/Recipes/ArtifactChecklist/PVChecklistRows.swift`, `maxRowsHeight`), its users `PVArtifactChecklist` (`SourceGraphFormDialog`, `SourceCopyDialog`) and `SourceArtifactGraphLinks` (`ArtifactSheet`); `PVFittedScrollView`; [`add-ui-component`](../../../.agents/skills/add-ui-component/SKILL.md) (a recipe's change reaches every user).
**Changes.** `PVChecklistFrame`'s body and doc comment (the cap goes); its callers' doc comments that name the scrolling list, if any.

### Batch 21 — A nickname from one record wins over the same word as a given name

#### S20-41Q — A nickname from one record wins over the same word as a given name

**Ships.** Batch 21's rule. The wrong result (user, 2026-12-17): a Person's records give the same word as a given name in one and as a nickname in another, and the reconciled name keeps it as a given name. Cause, read from the code: the name module splits each name into one unit per part type and compares a unit only with units of the same type (`nameModule.split`, `conclusion-reconciliation.md` §7.2), so given [Bud] and nick [Bud] never meet; `assemble` then lists every surviving given value, so the result is given [Harold, Bud] (or [Bud, Harold]), nick [Bud]. Where the nickname is an alias of the given name (Jack beside John), the alias fold already gives nick [Jack]; the bug shows where the alias table has no pair. The fix, in `assemble`: a part of a given-role type whose words exactly match a part some member gives under a nickname-role type is skipped, whichever member gives it, the nickname's own record included.
**Changes.** `nameModule.assemble` in `core/autoreconcile/names.go` (and its header comment's "Format-agnostic" and "Assemble" bullets); `conclusion-reconciliation.md` §7.2 (the exception, and the example *given Bud* + *given Harold, nick Bud* → `given: [Harold], nick: [Bud]`). Tests in `names_test.go`: the wrong result above; a nickname from a minority record still wins over a given name from two records; one record's *given William, nick William* reads nick William only, so `TestAssembleFoldedNickOrderStable`'s expected name changes (the PR body says so); given Jim beside a nickname Jimmy, or given J beside nickname Jack, is kept (not an exact match); *given Jake* + *given James* with no nickname record keeps both (unchanged).
**Not this PR.** Matching and Promote (they already pair nickname and given words); a nickname in a cited name's own parts the researcher entered by hand; a weight or vote for nickname records.
**Check.** Bar 33. On a Person with the two cited names above, the Person page reads given Harold, nickname Bud; a Person whose records only ever give Jake and James as given names reads as before.
**Context.** Batch 21's rule; [`conclusion-reconciliation.md`](../../conclusion-reconciliation.md#72-names) §7.2; [`add-name-value`](../../../.agents/skills/add-name-value/SKILL.md); `core/autoreconcile/names.go` (`readName`, `split`, `fold`, `nicknameParts`, `assemble`), `modules.go` (the module interface, unchanged); `valuecompare.NameRole` and `Western.Role`; `names_test.go` ("a nickname recorded as a given name combines with the given name", `TestAssembleFoldedNickOrderStable`).

### Batch 22 — History rows read as layered crumbs

#### S20-42 — A history row reads as layered crumbs

**Ships.** Batch 22's rules for the menu. The wrong result (dogfood 2026-10-29, still true): `HistoryJumpRowLabel` draws the section's glyph and name, then one primary `Text` of the joined label ("1881 Census · Default · Citations", "Ada Robins · Timeline") cut at its tail, so a long Source title or name cuts the graph and the section first, and a person's sections read alike. The fix: the menu is up to 800pt wide; a row draws the crumbs `breadcrumbItems(for:names:goTo:)` builds, with the section's glyph, the graph's `.network` icon, the crumbs between in the section's muted style and the last crumb primary; a fair-share layout in the design system cuts each crumb on its own; the ref stays at the right. `historyRowLabel` goes, and the row's VoiceOver label reads the crumbs in order.
**Not this PR.** The toolbar's breadcrumb, and a glyph on `PVBreadcrumbItem` (S20-43); the canvas's VoiceOver label (it reads as it does); leaf-first and two-line rows (refused).
**Check.** Bar 34. A section root ("Sources" alone) and a short row read as today, one line; the menu on a narrow window still fits the column.
**Context.** Batch 22's rules; `WorkspaceToolbar.swift` (`breadcrumbItems`, `HistoryJumpMenuHost.panelWidth` and `rows`, `HistoryJumpRow`, `HistoryJumpRowLabel`); `WorkspaceLocationLabels.swift` (`historyRowLabel`, `graphSourceLabel`); `PVPopupListPlacement.fittedWidth`; `WorkspaceToolbarBreadcrumbTests` (`graphHistoryRowsNameTheirSource` and the `locationLabels…` tests move to crumbs); [`add-ui-component`](../../../.agents/skills/add-ui-component/SKILL.md) for the layout's layer, [`add-swift-test`](../../../.agents/skills/add-swift-test/SKILL.md), [`add-localized-string`](../../../.agents/skills/add-localized-string/SKILL.md) if the row's VoiceOver label gets a string. Scale: a menu lists at most the history's depth of rows, each a handful of crumbs; the layout measures each crumb once.

#### S20-43 — The toolbar's breadcrumb cuts each crumb on its own

**Ships.** Batch 22's rules for the toolbar. Today `PVBreadcrumbs` lays its crumbs out in one `HStack` under `.lineLimit(1)`, so a long Source title squeezes the graph and the last crumb. The breadcrumb draws the graph crumb's `.network` icon and draws each crumb with S20-42's `PVBreadcrumbLabel` (adding a link style) and lays the crumbs after its root out with S20-42's `PVBreadcrumbsLayout`, the root kept outside the trail as the menu does; its separator becomes `›`, only a ref is monospaced, the names are 14pt, and at Wide a crumb may grow to 640pt (user, 2026-12-19).
**Not this PR.** The menu (S20-42); the omnibar's width rule.
**Check.** Bar 35. A short trail ("Sources / SRC-0412") reads as today.
**Context.** Batch 22's rules; `PVBreadcrumbs.swift` (`PVBreadcrumbItem` gains a glyph from S20-42's `LocationCrumb`), `WorkspaceToolbar.breadcrumbs`; S20-42's layout; `WorkspaceToolbarBreadcrumbTests`.

### Batch 23 — Promoted means every card is promoted

#### S20-44 — Promoted means every card is promoted

**Ships.** Batch 23's rule. The wrong result (user, 2026-12-17): an Evidence graph with ten cards, nine promoted and one skipped on the Promote page, reads Promoted on the Sources list. Cause, read from the code: `SourcesGraphCounts.status` returns `.promoted` when `filed > 0`, and the app has no count of the cards that could be filed: `Progress.SubjectCount` also counts bridge cards, which are never filed, so `filed == subjects` would leave a graph with any relationship card In progress for good. The fix: `evidencegraphs.Progress` gains the count of primary-kind Subjects (the denominator `FiledCount` already uses, from the same grouped read), `EvidenceGraphProgress` carries it in a new field (field 5 and the name `primary_count` are reserved from an earlier removal: a new number and name), and `status` reads Promoted only when that count is above zero and equals the filed count.
**Not this PR.** The "N subjects" count line, the status names or their badge, a Source's aggregate over its graphs, what Skip writes on the Promote page.
**Check.** Bar 36. Go: a `progress_test.go` case with a graph of two persons and a relationship, one person filed, reports a primary count of 2 and a filed count of 1. Swift: `SourcesGraphCounts` cases: nine of ten filed is In progress, ten of ten is Promoted, bridges only (primary 0) is In progress; the Sources list's status filter puts the nine-of-ten graph's Source under In progress.
**Context.** Batch 23's rule; `core/database/evidencegraphs/progress.go` (`Progress.add`, `vocabkey.IsPrimaryType`), `api/ffi/handlers/evidence_graph_progress.go` (`protoProgress`), `api/proto/engine.proto` (`EvidenceGraphProgress`), `GoStore`, `GenealogyStore`'s progress type and `FakeStore`, `macos/App/Features/Sources/SourcesGraphCounts.swift`, `SourcesModel.EvidenceStatus` (its doc comment says "at least one Subject filed"), the Promoted string's translator comment in `L10n.swift`; [`add-ffi-handler`](../../../.agents/skills/add-ffi-handler/SKILL.md).
**Changes.** `Progress` and its tests; the proto field and generated code; the handler; the Swift progress type, `GoStore`, `SourcesGraphCounts`, `EvidenceStatus`'s doc comment, the `statusInProgress` and `statusPromoted` translator comments (S20-44's plan gives the words), `SourcesListPreviews` where it builds progress.

### Batch 24 — Retirement is an event

#### S20-45Q — Retirement is an event

**Ships.** Batch 24's rules. The wrong result (user, 2026-12-17): there is no retirement event type, so a researcher adds an `origin=user` "Retirement" in each catalog, no catalog shares its key, and on the Evidence graph a subject reads "John Smith participated as subject at Retirement of John Smith". Seed `retirement` (label "Retirement") for new catalogs, give a subject participation in it its own connection sentence, and write the convention into §3.4.
**Changes.** `seedTerms` in `core/database/subjectvocab/registry.go` (one row after `travel`); `SeededEventTypeTerm` in `macos/App/Platform/ConclusionVocabulary.swift`; `L10n.PropertyTerm` (`resource` case and `eventTypeRetirement`) and a `bridgeSentenceRetirementSubject` in `L10n.swift`, with both keys in `Localizable.xcstrings` ([`add-localized-string`](../../../.agents/skills/add-localized-string/SKILL.md)); one `subjectSentence` row in `ConnectionSentenceRegistry.swift`; [`seeded-vocabulary.md`](../../seeded-vocabulary.md) §3.4 (the term and the convention in Batch 24's rules). Tests: `TestSwiftVocabularyMatchesGo` holds the Swift constant and label; a seed test that a new catalog has the term; a row in `ConnectionSentenceRegistryTests` beside birth's.
**Not this PR.** A seeded term for the other GEDCOM individual events (§3.4's TBD line); why a membership ended (Narrative layer); reading "retired" out of an occupation; folding a catalog's own "Retirement" term into the product one (it stays beside it). The dogfood script, uncommitted under `/bin/` as S20-33's D-12 was, runs `subjectvocab.Install`; if the dogfood project already has a user "Retirement" term, it lists it and asks the user before re-pointing anything.
**Check.** Bar 37.
**Context.** Batch 24's rules; [`seeded-vocabulary.md`](../../seeded-vocabulary.md) §3.4; [`add-seeded-vocabulary`](../../../.agents/skills/add-seeded-vocabulary/SKILL.md) (the dogfood script); [`conclusion-layer-data-model.md`](../../conclusion-layer-data-model.md) §9 (memberships); `core/eventtitle` (unchanged); S20-33's dogfood script (D-12, STEP-7).

### Batch 25 — A marriage line says what is unknown

#### S20-46Q — A marriage line says what is unknown

**Ships.** Batch 25's rules. The wrong result (user, 2026-12-18): a Person with a partner and a marriage Event that has no date and no place shows a bare "m." under the partner on the Family section. Cause, read from the code: `PersonFamilyContent`'s `marriageLines` calls `PersonLifeDisplay.eventLine`, which builds the line with `missing: .omitted`, and `L10n.LifeLine.marriage.stated` is nil. Build the Family section's marriage line `.stated`; give marriage a stated phrase ("married %1$@, %2$@" read with "date unknown" and "place unknown") and `SpouseCopy` a stated phrase that names the spouse; make `lifeLine`'s `.stated` branch keep `partner` as the trailing part and in the label.
**Changes.** `PersonLifeDisplay.eventLine` (a `missing` parameter, or `.stated` for its one caller) and `lifeLine`'s `.stated` branch; `L10n.LifeLine.marriage` and `SpouseCopy` in `L10n.swift`, with the new keys in `Localizable.xcstrings` ([`add-localized-string`](../../../.agents/skills/add-localized-string/SKILL.md)); `PersonFamilyContent.marriageLines`'s doc comment. Tests: a `PersonFamilyContent` (or `PersonLifeDisplay`) test that a marriage with neither half, with a date only and with a place only, each with and without a named spouse, gives both halves and the spoken label with "unknown"; the existing tile tests still read `.omitted`.
**Not this PR.** A person card's tile lines (they stay `.omitted`); other event types on a life line; the Family layout's line height or inset. If the stated line with a spouse no longer fits one line at `PersonFamilyLayout.marriageLineHeight`, the plan stops and asks rather than changing the layout.
**Check.** Bar 38.
**Context.** Batch 25's rules; `macos/App/Platform/PersonLifeDisplay.swift`, `macos/App/Features/Conclusions/PersonFamilyContent.swift`, `PersonFamilyLayout.swift`, `macos/App/DesignSystem/Components/DatePlaceLine/PVDatePlaceLine.swift` (`Missing.stated`), `L10n.LifeLine.birth` (the stated copy it follows).

### Batch 26 — Promote auto-selects only on what identifies a record

#### S20-47 — Promote auto-selects only on what identifies a record

**Ships.** Batch 26's rules. The wrong result (user, 2026-12-18): on a census, the head's parents are recorded with a sex and a birth place but no name, and Promote auto-selects them, their births and the census residence onto people of the same generation elsewhere in the tree. Cause, read from the code and measured on a prototype: the birth event clears the accept bar (2) on its type, year and place (4.3 to 5.8), placing it nominates the person on it, and the nameless person clears the bar on sex, lifespan and the birth link (2.35 to 3.35), with nothing to disagree. A residence clears it on type and year alone (2.5). `graphalign.Rules` gains `Requires`, two per-kind maps every primary kind is keyed in: a person needs `name` to agree or partly agree, an event needs a `participation` or `organization_participation` link that lines up. The walk places, keeps on settling, starts a row and warns a decided row of a stronger match only on a pair that meets it; a pair that does not still suggests its neighbors' records once. The look-alike check between rows that would be New (`flagAlikeNewRows`) and the app's `.alsoNew` warning go.
**Not this PR.** A given name alone counting as half a match ([`ideas/promote-ranking.md`](../../ideas/promote-ranking.md#a-missing-name-part-counts-as-half-a-match)); the accept bar, bands and weights; requirements for places and organizations (an organization's name alone still auto-selects it, Batch 3's rule); the warning for two rows on one record, or a row whose record another row took.
**Check.** Bar 39.
**Context.** Batch 26's rules; `core/graphalign` (`align.go` `score`, `walk`, `settle`, `segments`; `rows.go` `proposal`, `flagAlikeNewRows`; `rules.go`; `types.go` `Row.Start`), `core/matchregistry/alignment.go`, [`matching-model.md`](../../matching-model.md) (the stack, the knob inventory), [`promote-graph-alignment.md`](../../promote-graph-alignment.md) §2 and §4; `macos/App/Features/Promote/PromoteFlow.swift` (`DuplicateNote`, `noteDuplicates`), `PromoteView.duplicateTitle`, `L10n.Promote.duplicateNewTitle`; [`add-match-rule`](../../../.agents/skills/add-match-rule/SKILL.md).

### Batch 27 — Only a household lists its members on a Timeline row

#### S20-48Q — Only a household lists its members on a Timeline row

**Ships.** Batch 27's rules. The wrong result (user, 2026-12-18): in the dogfood project a Person who served in World War II is a member of the Royal Canadian Air Force, which took part in the war; the war's row on their Timeline lists two other Air Force members who were not alive during it. Cause, read from the code: `orgEvents` in `core/database/persondetail/timeline.go` lists every other member whose membership window overlaps the event, for every organization type, and a member with no birth or death date has a window open on that side.
**Changes.** `organizationRule` in `core/database/persondetail/organizationtypes.go` (a `listsMembers` field, on for `household`); `orgEvents` skips `orgMembers` and `addMember` for an organization whose rule leaves it off; the via-member tests in `timeline_test.go` use household organizations, and a new subtest covers a military, an untyped and a household organization; [`conclusion-layer-data-model.md`](../../conclusion-layer-data-model.md) §9.2 – §9.3 and [`catalog-caches.md`](../../catalog-caches.md).
**Not this PR.** A count of the members left out (Batch 27's second rule); the membership window itself, and a missing birth or death leaving it open (households keep it as is); the window that starts after its end ([`ideas/organizations-later.md`](../../ideas/organizations-later.md)).
**Check.** Bar 40.
**Context.** Batch 27's rules; [`conclusion-layer-data-model.md`](../../conclusion-layer-data-model.md) §9.2 – §9.3; `core/database/persondetail/members.go` (`orgMembers`, `addMember`).

### Batch 28 — A dropdown's click does not move the focus

#### S20-49 — A dropdown's click does not move the focus

**Ships.** Batch 28's rules. The wrong result (user, 2026-12-19, traced with a focus log): after a launch, a click on Brother 2's target menu made the window's root view the first responder but focused nothing; the next click, on Sister 1's menu, ended with SwiftUI focusing row 1's target menu, the page's first stop, which scrolled the page to the top and closed Sister 1's menu. In another run focus left a menu about 60 ms after it closed. Cause, read from the code: `PVSelect` writes its focus handle when the menu opens (`focusTrigger()` in `toggleMenu` and on `session.isOpen`), and its keys reach `PVSelectSession` only through a focused trigger (`PVPopupOptions(keysStayInField: true)`).
**Changes.** `PVSelect` stops writing focus on open; `.pvContextMenu` takes a key handler that replaces its own keyboard, and `PVSelect` passes one that feeds `PVSelectSession`; `.pvPopup`'s watcher maps Space; Promote's record-search hand-back claims the focus through `FocusClaim`; the kit README's Select contract.
**Not this PR.** A native menu (Batch 28's first rule); Tab while a menu is open; `PVComboBox` and `PVPopupList`, whose text field keeps the focus and the keys; the scroll a focus fallback causes on a marked stop ([#1340](https://github.com/Jake-Robins-Studios/provenencia/pull/1340)).
**Check.** Bar 41.
**Context.** Batch 28's rules; `macos/App/DesignSystem/README.md` "The Select contract"; [`spike-19/keyboard-regions.md`](../spike-19/keyboard-regions.md).
