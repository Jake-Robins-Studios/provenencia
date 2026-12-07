# Deployment plan — Spike 20

Spike 20 is an odds-and-ends spike ([odd and even spikes](../README.md#odd-and-even-spikes)): fixes and refactors in batches, each a slice with its own Check. Batches 1 to 7 (2026-12-07) take the [app-wide audit](app-audit.md) of the same day: an area audit of the whole app through the five [`review-pr`](../../../.agents/skills/review-pr/SKILL.md) lenses, weighted toward Spike 17's organizations. The user's triage (2026-12-07): every high and medium item gets a PR except H4, which waits for the metadata board's redesign; items that share files or one concern are one PR; a low item ships only inside a PR it overlaps; every other low item is parked in an idea file of its own theme. The map review's findings and answers are in [the review](deployment-plan.review.md).

**A brief covers one view.** A PR that adds, changes or removes chrome waits on a brief for each view it touches; a removal is gated too. Briefs and PR plans are written just before the PR ([`add-design-brief`](../../../.agents/skills/add-design-brief/SKILL.md), [`plan-pr`](../../../.agents/skills/plan-pr/SKILL.md)). A bugfix or a behavior change with no new chrome is not gated. No PR in this map is gated ([Design track](#design-track)).

## Status

**Open.** Per-PR status is the [PR map](#pr-map).

> **Goal of this spike:** what the 2026-12-07 audit found is put right, each batch landing on its own.

## Goal (dogfood bar)

**By spike close**, each of these is true on a real project. A batch adds its outcomes here when it is cut.

**Batch 1 — Search and web addresses** (user, 2026-12-07):

1. **Search finds a note with accents.** A Source whose note reads "sépulture d'Hélène Côté, née à Québec en 1802" is found by `quebec` and by `Québec`, with a snippet that reads as text. No query returns an error because of what a note, a title or the query itself holds.
2. **A name that looks like a kind word is searched.** "Even Hansen" lists Even Hansen above Ada Hansen, and "Mary Place" lists Mary Place above Mary Smith.
3. **A web address keeps its case.** `https://drive.google.com/file/d/1AbCdEfGhIjK/view` typed into a URL field is stored and opened exactly so; `HTTPS://Example.COM/Record` is stored as `https://example.com/Record`.

**Batch 2 — File rows and the audit trail** (user, 2026-12-07):

4. **A damaged File row costs one tile.** With one File row whose checksum is not a checksum, or an Artifact whose File row is gone, the Source page opens with a plain tile for that Artifact, and renaming it saves with no error. An attach that is stopped halfway leaves the Artifact with its file, or neither.
5. **History records what a delete removed.** After deleting an Observation that has a date, a Source that has Artifacts, or an Artifact, the audit log holds a delete for each date, name, depiction and File row that went. The first metadata value on a Source records its layout row.

**Batch 3 — Organizations in Promote** (user, 2026-12-07):

6. **A household merges on two shared people.** A 1911 household that shares one person with a 1901 household, recorded there as both member and head, is offered and not placed. Two households with the same name whose members are placed on different people are not placed on each other; the researcher can still choose it.

**Batch 4 — PDF viewer** (user, 2026-12-07):

7. **A PDF's link opens only a web address.** In a PDF Artifact, a click on an `https:` link opens that address in the browser as written; a click on a `file:` link, or any other scheme, does nothing.
8. **A scanned book opens without a stall.** A 2,000-page PDF with no text layer shows its first page with no page text read on the main thread.

**Batch 5 — Titles, dates and typed work** (user, 2026-12-07):

9. **A new title shows in the crumbs and in history.** Open an organization that reads `ORG-…`, give it a research label: the breadcrumb and the Back menu read the label. The same for a person, an event and a place.
10. **A membership says which side it bounds.** A membership known from 1985 reads "from 1985", and one known to end in 2015 reads "until 2015". The Timeline's "via" line, Promote's unnamed organization and the Promote hints read as whole sentences a translator can reorder.
11. **A deleted graph says so.** Delete an Evidence graph, then go Back to it or to its Promote page: the app shows the Sources list with a notice that names the graph.
12. **The Properties and Metadata fields pages keep typed work.** With a field's name being edited on the Metadata fields page, Add field and a click on another row leave the edit open and say so. With a leave held behind the Property create sheet, finishing the sheet goes where the leave asked. Keep editing leaves the omnibar's query as it was typed.
13. **Source pages count toward the cache cap.** After visiting 60 Sources in one session, at most 50 hidden Source pages are cached.

**Batch 6 — Kinds are data** (user, 2026-12-07):

14. **A kind is one entry, and an event's title is built once.** The app behaves as before. The record places in Swift, the list summaries in Go and the event title rule each read the kind list instead of naming each kind. An event with two organizations reads them in the same order on its graph card, its list row and in search.

**Batch 7 — Guidance and gates** (user, 2026-12-07):

15. **The documents, guides and gates know organizations.** The conclusion layer document describes organizations and memberships; `add-seeded-vocabulary` lists every registry a kind joins; `route-reviewers.py` sends `core/writes`, `core/connectrules`, `core/eventtitle`, `core/onboarding` and `api/libprovenencia` to a security or performance reviewer; an added `case` on a kind key outside a registry fails `check-patterns.py`.

**Scale.** 16,000 persons; 3,000 Sources; a census Source with 60 household graphs of about 6 members each; an organization with 500 members and 300 events; a person in 20 organizations; a Source page with 500 Artifacts and 300 Citations; a PDF of 2,000 pages; a note of 10,000 characters. Plans write their fan-out against it.

## Where the notes went

Labels are the audit's ([`app-audit.md`](app-audit.md)).

| Audit item | PR | Brief |
| --- | --- | --- |
| H1 Search fails on a note with accented letters | S20-01 | — |
| H2 A web address is stored in lower case | S20-02Q | — |
| H3 One shared person with two roles counts as two members | S20-05 | — |
| H5 A link inside a PDF opens with no check | S20-06 | — |
| H6 The domain documents do not know organizations | S20-15Q | — |
| M1 Two organizations with the same name merge at the strong band | S20-05 | — |
| M2 A typed name that starts like a kind word is not searched | S20-01 | — |
| M3 The breadcrumb and the history menu keep an old title | S20-07Q | — |
| M4 A membership with one known end shows a bare year | S20-08 | — |
| M5 Back to a deleted Evidence graph | S20-09Q | — |
| M6 Creating a Property cancels a held leave | S20-10 | — |
| M7 "Add field" discards a field being edited | S20-10 | — |
| M8 A delete does not record the child rows it removes | S20-04 | — |
| M9 One damaged File row hides its Source page | S20-03 | — |
| M10 Opening a PDF reads every page's text on the main thread | S20-06 | — |
| M11 Visited Source pages are never dropped from the cache | S20-11 | — |
| M12 A kind is still a hand-kept entry: (a) Swift record places, (b) the list summaries, (c) event title rules | S20-12, S20-13, S20-14 | — |
| M13 The guides for adding a kind are out of date | S20-15Q (the skill and the rule file), S20-16Q (the `check-patterns` trap) | — |
| M14 Reviewer routing misses engine folders | S20-16Q | — |
| L1 An event's organizations are ordered two ways | S20-14 | — |
| L5 The member rule ignores an organization's size, undocumented | S20-05 | — |
| L6 A NUL in a query returns a raw SQLite error | S20-01 | — |
| L9 (a) The first metadata value's layout row is not audited | S20-04 | — |
| L9 (b) Attaching a file is two commits | S20-03 | — |
| L13 Organization copy that cannot be translated | S20-08 | — |
| L14 One-off kind checks, outside the composer | S20-12, S20-13, S20-14 | — |
| L15 Dead code and stale comments | S20-04, S20-11, S20-13, S20-15Q | — |
| L17 The omnibar's query after Keep editing; a Property create failure spoken twice | S20-10 | — |
| L17 The Move dialog's memo for each origin | S20-11 | — |
| L19 A tracked `.pyc` | S20-16Q | — |
| Two builders of an event's title (from [`ideas/event-titles-review.md`](../../ideas/event-titles-review.md), 2026-12-07) | S20-14 | — |

**Deferred** (user, 2026-12-07) — H4, the metadata board discarding typed text, waits for the board's redesign: [`ideas/metadata-board-redesign.md`](../../ideas/metadata-board-redesign.md).

**Parked in the ideas folder** (user, 2026-12-07: a low item no PR here overlaps goes to an idea file of its theme, an existing one or a new one, never a general file) — L2 an inverted membership window, and L16's missing bridge tests ([`organizations-later.md`](../../ideas/organizations-later.md)); L3 the Timeline's queries for each organization ([`person-page-performance.md`](../../ideas/person-page-performance.md)); L4 a hub's un-promote and a busy organization's new spelling ([`performance-possibilities.md`](../../ideas/performance-possibilities.md)); L16's missing budgets ([`performance-tests.md`](../../ideas/performance-tests.md)); L17's silent note delete and empty credibility save ([`source-page-followups.md`](../../ideas/source-page-followups.md)); L14's composer rank ([`citation-composer-followups.md`](../../ideas/citation-composer-followups.md)); L6 control characters in labels ([`text-input-rules.md`](../../ideas/text-input-rules.md)); L7 a research label read as a name ([`voiceover-followups.md`](../../ideas/voiceover-followups.md)); L8 Sign out and Close project discarding drafts first ([`unsaved-work-followups.md`](../../ideas/unsaved-work-followups.md)); L9 (c), L11 and L18 ([`project-open-and-close.md`](../../ideas/project-open-and-close.md)); L10 the quarantine mark ([`file-quarantine.md`](../../ideas/file-quarantine.md)); L12 unknown wire values ([`unknown-wire-values.md`](../../ideas/unknown-wire-values.md)).

## Working rules

These are the calls for this spike. PR plans treat them as binding.

### Spike-wide

- **Every high and medium item ships, less H4; a low item rides or is parked** (user, 2026-12-07). Items that share files or one concern are one PR. A PR that finds a parked item in its way says so in its ship log and leaves it.
- **The Citation composer gets no new work** (user, 2026-12-01, Spike 18's rule, in force until the composer's redesign). L14's composer part is parked, and no PR here changes a file under `Features/CitationComposer` except where its own work needs it.
- **The metadata board's UI is not changed** (user, 2026-12-07: H4 waits for the redesign). S20-10's rule about open drafts binds the Metadata fields page, the Properties page and the omnibar, not `Features/MetadataBoard`.
- **No migration carries stored data** (user, 2026-11-22). S20-02Q changes what is stored from now on: an address already stored in lower case stays as it is, since its typed case is gone. S20-04 writes no audit rows for deletes made before it.

### Batch 1 — Search and web addresses

- **(Batch 1) A snippet is cut from the original text, between letters.** No offset found in a lower-cased or folded copy is used on the original, and no cut falls inside a letter. `hitToProto` makes every string valid UTF-8 before it is sent, so one bad value cannot fail a whole reply. Binds S20-01.
- **(Batch 1) Only the scheme and the host of an address are folded.** `urlshape.Canonical` lower-cases those two and keeps the path, query and fragment as typed; `OpenHref` builds on it. Binds S20-02Q, S20-06.

### Batch 2 — File rows and the audit trail

- **(Batch 2) A File row that cannot be read is a file the app will not show.** A missing row, or one whose checksum or path does not parse, reads like a stored type off the allowlist: the Artifact stays, with no path and a plain tile (S18-18's rule for an original that cannot be read, widened to the row). A handler never returns the error of a read it makes after its commit. Binds S20-03.
- **(Batch 2) A helper that removes an audited row returns its change.** `deleteimpact.ReleaseSnapshot` returns a deleted change for each child row and File it removes, as `ReleaseReplaced` does, and its callers pass them on. One test in `core/writes` holds this for every write path: it runs the write suites under SQLite's update hook and fails when an audited table changes with no change recorded for that row. Binds S20-04.

### Batch 3 — Organizations in Promote

- **(Batch 3) Evidence is counted once for each neighbour.** However many links join a Subject to one neighbour, that neighbour adds its best result once. It holds for every kind and every bridge, not only memberships: it is what S17-07's D-5 says ("each shared member earns 1.375, so two place it and one only offers it"), written as a rule of `graphalign` instead of a case for roles. [`matching-model.md`](../../matching-model.md) states it. Binds S20-05.

### Batch 4 — PDF viewer

- **(Batch 4) A PDF link opens only as a web address the engine built.** The viewer takes every link click. A web address goes through the engine's `urlshape.OpenHref`, the same path a metadata value's link takes; a link with any other scheme, or one that does not parse, is dropped without a prompt. A link inside the document (a page jump) still works. Binds S20-06.
- **(Batch 4) The viewer reads page text off the main actor.** Whether a PDF has a text layer is asked off the main actor, and stops at the first page with text. Binds S20-06.

### Batch 5 — Titles, dates and typed work

- **(Batch 5) A record's name in the chrome is the live one, else the carried one.** `WorkspaceLocationLabels.liveLabel(live:carried:)` is the one rule, and `LocationNames` has a slot for every kind of record a location can name. Binds S20-07Q.
- **(Batch 5) A gone record leaves with a notice, on every page that can show it.** The page reads the session's presence for its record and leaves through `leavesForSectionRoot(when:notice:)`. Binds S20-09Q.
- **(Batch 5) An action inside a page never replaces an open draft.** When a draft is dirty or saving, an action that would open another editor is refused: the open editor is shown and the refusal is announced, as `SourceNotesSection.beginEdit` does. A navigation after a save goes through `goAfterSaveFromHere()`, so a held leave wins. Binds S20-10.
- **(Batch 5) Every per-entity kind that has a page counts toward the hidden cap.** `.source` and `.sourceType` join `.handle` and `.evidenceGraph`. Binds S20-11.

### Batch 6 — Kinds are data

- **(Batch 6) These PRs change how kinds are listed, not what the app does.** Spike 17's rule is "Organization is a fourth primary kind, and kinds are data" ([map](../spike-17/deployment-plan.md#working-rules)). Each PR here removes a per-kind list and leaves every page, title and list as it reads today; the one visible change is L1's order of an event's organizations, which becomes the same everywhere. Binds S20-12, S20-13, S20-14.
- **(Batch 6) The event title rule's product questions stay in the review.** A shorter Timeline title, roles, italic labels and place depth are in [`ideas/event-titles-review.md`](../../ideas/event-titles-review.md) (user, 2026-12-06). S20-14 takes only its last question, one builder for the graph and the summary, and changes no title's words. Binds S20-14.

### Batch 7 — Guidance and gates

- **(Batch 7) A domain rule lives in the domain document.** The membership window, its one owner and the organization type registry move from Spike 17's plan folder into the conclusion layer document before S17-99 archives the folder. Binds S20-15Q.
- **(Batch 7) An unrouted folder is a finding against the table** (S18-32). S20-16Q routes the folders the audit found, and writes each of the audit's [review classes](app-audit.md#review-classes) into its lens's Known traps.

## PR map

| PR | Title | Slice | Scope | Brief | Depends on | Plan | Status |
| --- | --- | --- | --- | --- | --- | --- | --- |
| S20-01 | Search survives accents and keeps name words | 1 | Go: a snippet is cut from the original text between letters, and a reply is always valid UTF-8; a word that looks like a kind word is still searched as text; a NUL in a query is dropped | — | — | — | Scoped |
| S20-02Q | A web address keeps the case it was typed in | 1 | `https://…/1AbCdEf/view` is stored and opened as `…/1abcdef/view`, because `urlshape.Canonical` lower-cases the whole address; lower-case the scheme and host only | — | — | `quick-pr` | Scoped |
| S20-03 | A damaged File row never hides a page | 2 | Go: a missing or unparsable File row reads as a file the app will not show; no handler fails on a read after its commit; an attach is one commit | — | — | — | Scoped |
| S20-04 | A delete records every row it removes | 2 | Go: `ReleaseSnapshot` returns a deleted change for each child row and File; the first metadata value's layout row is audited; a `core/writes` gate under the update hook; `ReleaseOwned` and its three guides go | — | — | — | Scoped |
| S20-05 | An organization merges on its members | 3 | Go: a neighbour adds its best result once, so one person in two roles is one member; two organizations that share only a name are not placed; the matching document states both | — | — | — | Scoped |
| S20-06 | A PDF's links are checked and its text is read off the main thread | 4 | Swift: a `PDFViewDelegate` takes link clicks, opens a web address through the engine's href and drops the rest; the text-layer question leaves the main actor | — | S20-02Q | — | Scoped |
| S20-07Q | The crumbs and history read a record's live title | 5 | After a research label is saved, the breadcrumb and the Back menu still read the old title, because `LocationNames` has no slot for a person, event, place or organization; add one that reads the cached page summary | — | — | `quick-pr` | Scoped |
| S20-08 | Organization lines say what they mean | 5 | Swift: a one-sided membership reads "from 1985" or "until 2015"; the Timeline's via line, Promote's unnamed organization and hints become whole strings | — | — | — | Scoped |
| S20-09Q | Back to a deleted Evidence graph says so | 5 | Back to a deleted graph leaves with no word, and Back to its Promote page stays on an error that cannot be retried, because neither page gives a notice or reads the graph's presence; both leave with a notice that names the graph | — | — | `quick-pr` | Scoped |
| S20-10 | The Properties and Metadata fields pages keep typed work | 5 | Swift: Add field and a row click keep a dirty edit; the Property create sheet and combo add go through `goAfterSaveFromHere()`; the omnibar keeps its query after Keep editing; a failed create is spoken once | — | — | — | Scoped |
| S20-11 | Hidden Source pages count toward the cache cap | 5 | Swift: `.source` and `.sourceType` count toward the 50 hidden entities; the Move dialog keeps one memo; `invalidateAll(matching:)` goes; the caches document, the patterns document and `add-workspace-place` say so | — | — | — | Scoped |
| S20-12 | Record places come from the kind list | 6 | Preparatory, Swift: one `.conclusionList(kind)` and `.conclusionDetail(kind)` place, key and location built from `EvidencePrimaryKind.allCases`; the page section and the gone notice read the descriptor. The app behaves as today | — | — | — | Scoped |
| S20-13 | One kind spec for the list summaries | 6 | Preparatory, Go: `conclusionsummaries` composes persons, events, places and organizations from one `kindSpec` with a shared row head; `PlacesByIDs` goes. Lists read as today | — | — | — | Scoped |
| S20-14 | An event's title has one builder and one count rule | 6 | Go, proto and Swift: the graph and the summary fill `eventtitle.Parts` through one builder; one, a couple and et al. are one rule with the participants' kind as a part; search spells no rule again; an event's organizations have one order | — | S20-13 | — | Scoped |
| S20-15Q | The domain documents and the kind guides cover organizations | 7 | Docs and skills: an Organizations and memberships section in the conclusion layer document; the two stale passages and the caches rows; `add-seeded-vocabulary`'s table and the seeded-vocabulary rule file; stale comments | — | — | `quick-pr` | Scoped |
| S20-16Q | Reviewer routing and the lenses learn from the audit | 7 | Scripts and skills: routes for eleven engine folders and security for `core/search`; the audit's review classes in the lenses' Known traps; a `check-patterns` trap for a `case` on a kind key; `__pycache__/` ignored | — | — | `quick-pr` | Scoped |
| S20-99 | Spike close / docs | — | The ship logs' follow-ups triaged, [`archive-docs`](../../../.agents/skills/archive-docs/SKILL.md) | — | all | — | Scoped |

## Design track

No brief is scheduled. Every PR here either leaves its views as they look today or changes only words:

- S20-08 changes copy (a corrected string through [`add-localized-string`](../../../.agents/skills/add-localized-string/SKILL.md)).
- S20-09Q shows the notice a deleted Source type's page already shows, with new words.
- S20-10 refuses an action and shows the editor that is already open; it draws nothing new.
- S20-06 adds no prompt: a link opens or does nothing.

A plan that finds it needs a view to look different stops and asks for a brief ([`plan-pr`](../../../.agents/skills/plan-pr/SKILL.md)).

## Slices

**Check** = what you can verify in the app when the slice lands.

```text
BATCH 1 — Search and web addresses
  S20-01  Search survives accents and keeps name words
  S20-02Q A web address keeps the case it was typed in      (quick-pr)
  Check: bar 1, 2 and 3.

BATCH 2 — File rows and the audit trail
  S20-03  A damaged File row never hides a page
  S20-04  A delete records every row it removes
  Check: bar 4 and 5.

BATCH 3 — Organizations in Promote
  S20-05  An organization merges on its members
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
  Check: bar 9 to 13.

BATCH 6 — Kinds are data
  S20-12  Record places come from the kind list             (preparatory)
  S20-13  One kind spec for the list summaries              (preparatory)
  S20-14  An event's title has one builder and one count rule
  Check: bar 14.

BATCH 7 — Guidance and gates
  S20-15Q The domain documents and the kind guides cover organizations (quick-pr)
  S20-16Q Reviewer routing and the lenses learn from the audit         (quick-pr)
  Check: bar 15.

S20-99 — Spike close / docs
```

Which PRs can run in parallel: the batches are independent of each other, and so are the PRs inside one, except for two links. S20-06 waits on S20-02Q, because a PDF's link opens through `OpenHref` and must keep its case. S20-14 waits on S20-13, because the one title builder reads the summaries' rows through the kind spec. The five quick PRs (S20-02Q, S20-07Q, S20-09Q, S20-15Q, S20-16Q) can ship at once. Three PRs wait on an answer from the user before they are planned: S20-01 (how a kind word is read), S20-05 (how a shared name stops placing) and S20-08 (whether an Event's row changes too). Files two PRs edit, where whichever lands second rebases: `macos/App/Platform/L10n.swift` and the string catalog (S20-08, S20-09Q, S20-12); `docs/catalog-caches.md` (S20-11, S20-15Q); `add-workspace-place` (S20-11, S20-12); `WorkspaceLocationLabels.swift` (S20-07Q, S20-12).

**Spikes 17 and 18 are open beside this one** ([Spike 17's map](../spike-17/deployment-plan.md), [Spike 18's map](../spike-18/deployment-plan.md)). Overlapping PRs, ordered in both maps:

- S17-13 after S20-08: its co-member line shows each member's dating in the Households block of `PersonAffiliationsSection.swift`, and uses the one-sided wording S20-08 adds.
- S17-99 after S20-15Q: the domain rules leave Spike 17's plan folder before it is archived.
- S18-33 and S20-15Q both touch what `check-guidance-names.py` reads; neither needs the other. If S18-33 lands first, its path check fails on the stale file name in `.cursor/rules/seeded-vocabulary.mdc` until S20-15Q corrects it, so S18-33's plan allows that line or S20-15Q goes first.
- S18-38 and S20-07Q: S20-07Q's test seeds a page summary in `FakeStore`; it adds no rule to the fake.

### Dependencies at a glance

```text
S20-02Q ──▶ S20-06
S20-13  ──▶ S20-14
S20-08  ──▶ S17-13
S20-15Q ──▶ S17-99
```

---

## PR scopes

Input to [`plan-pr`](../../../.agents/skills/plan-pr/SKILL.md). Each names its audit items; the evidence, the failing tests and the line numbers are in [the audit](app-audit.md).

### Batch 1 — Search and web addresses

#### S20-01 — Search survives accents and keeps name words

**Ships.** A body snippet is cut from the original text between letters, so a note with accents is found and shown, and `hitToProto` passes each string through `strings.ToValidUTF8` so no value can fail a reply. A word that is a kind word, or starts like one, is still searched as text: "Even Hansen" and "Mary Place" rank the person of that name first. `tokenize` drops NUL and other control characters, so a pasted NUL no longer returns SQLite's error.
**Not this PR.** Control characters in stored labels ([idea](../../ideas/text-input-rules.md)); search kinds owning their columns ([idea](../../ideas/search-index-followups.md)).
**Check.** Bar 1 and 2; the audit's `TestNoteSnippetIsValidUTF8` passes with its three notes; "org smith" still lists organizations first.
**Context.** Audit H1, M2, L6; rule "A snippet is cut from the original text, between letters"; [`add-searchable-kind`](../../../.agents/skills/add-searchable-kind/SKILL.md) line 53, updated here when the kind-word rule changes. Open question for the user: how a kind word is read (the report lists the choices). A snippet is at most 48 characters whatever the note's length, so a 10,000-character note costs one pass.
**Changes.** `snippetAround`, `readKindWords` and `tokenize` in `core/search/registry.go`; `hitToProto` in `api/ffi/handlers/search_catalog.go`; `TestNoteSnippetIsValidUTF8` and kind-word rows in the registry tests. Left planned: it fails "one behavior" (a failing search and a ranking rule), and the kind-word rule is an open product call.

#### S20-02Q — A web address keeps the case it was typed in

**Ships.** The wrong result: `https://drive.google.com/file/d/1AbCdEfGhIjK/view` is stored and opened as `…/1abcdefghijk/view`, because `urlshape.Canonical` lower-cases the whole string and `sourcemetadata.normalizeValue` stores what it returns. The fix lower-cases the scheme and the host and keeps the rest; `OpenHref` builds on it.
**Check.** Bar 3.
**Context.** Audit H2; rule "Only the scheme and the host of an address are folded"; `core/database/sourcemetadata/sourcemetadata.go` `normalizeValue` (read only).
**Changes.** `Canonical` in `core/urlshape/urlshape.go`; `TestCanonicalLowercases` rewritten to hold the new rule, with a path, a query and a scheme-less host.

### Batch 2 — File rows and the audit trail

#### S20-03 — A damaged File row never hides a page

**Ships.** `artifactProto` treats a File row that is missing, or whose checksum or path does not parse, as a file the app will not show: the Artifact is returned with its file ref where there is one and no path. `UpdateArtifact` and the other write handlers no longer return the error of a read made after their commit. `IngestArtifactFile` writes the File row and the Artifact's link in one transaction (`staged.InsertTx`), so a stop between them leaves nothing behind.
**Not this PR.** A refused image's glyph ([idea](../../ideas/depictions-and-likenesses.md)); the thumbnail pass reopening a closed project ([idea](../../ideas/project-open-and-close.md)).
**Check.** Bar 4, with the audit's two damaged catalogs: `GetSourceWorkspace` answers, and `UpdateArtifact` returns the renamed Artifact.
**Context.** Audit M9, L9 (b); rule "A File row that cannot be read is a file the app will not show"; S18-18's plan and ship log for the first half of this fix; `core/database/files/files.go`; `core/ingest`. A Source page of 500 Artifacts still reads each File row once.
**Changes.** `artifactProto` and `IngestArtifactFile` in `api/ffi/handlers/artifacts.go`; `files.ReadRelPath` or its caller; the staged ingest's commit; a handler test for each damaged row and one for a failed attach. Left planned: it fails "one behavior" (a read that tolerates damage and an attach in one commit), and the attach changes a transaction's shape.

#### S20-04 — A delete records every row it removes

**Ships.** `deleteimpact.ReleaseSnapshot` returns a `rowchange.Deleted` for each date, name and depiction row and each File it removes, built from the rows' maps before the release, and the Observation, Source, Artifact and facet deletes pass them to the write. `sourcemetadata.Set` returns the layout row it creates. A `core/writes` test runs the write-path suites under SQLite's update hook and fails when an audited table changes with no change recorded for that row. `ReleaseOwned`, which nothing calls, goes, with its lines in `add-catalog-delete`, `.cursor/rules/catalog-deletes.mdc` and `docs/catalog-deletes.md`.
**Not this PR.** Audit rows for deletes made before it (rule "No migration carries stored data").
**Check.** Bar 5; the audit's `TestValueRowDeleteIsAudited` passes; the gate test passes over the suites it wraps.
**Context.** Audit M8, L9 (a), L15; rule "A helper that removes an audited row returns its change"; [`audit-revision-history.md`](../../audit-revision-history.md) §10; [`catalog-deletes.md`](../../catalog-deletes.md); [`add-audit-scope`](../../../.agents/skills/add-audit-scope/SKILL.md), [`add-catalog-delete`](../../../.agents/skills/add-catalog-delete/SKILL.md). Fan-out: deleting a Source with 500 Artifacts and 300 Citations records one change for each removed row, a few thousand; the plan times that delete before and after.
**Changes.** `ReleaseSnapshot` and `releaseFile` in `core/database/deleteimpact/release.go`; their callers in `observations/write.go`, `sources/sources.go`, `deleteimpact/facets.go` and the Artifact delete; `Set` and `layoutAppend` in `sourcemetadata.go`; the new gate test. Left planned: a signature change across four packages and a new gate are more than "a few functions".

### Batch 3 — Organizations in Promote

#### S20-05 — An organization merges on its members

**Ships.** `graphalign` `segments` keeps one result for each neighbour, the best of its links, so a person recorded in a household under two roles counts as one shared member: the household is offered at 1.875 and not placed. Two organizations that share only a name stop being placed on each other; how is the user's choice between a conflict for a membership whose person is placed apart and a name that only offers. `matching-model.md` states the per-neighbour rule, the choice, and that the member rule does not weigh an organization's size.
**Not this PR.** A bar for each kind, and label matching (refused in S17-07 D-5); ranking quality ([idea](../../ideas/promote-ranking.md)).
**Check.** Bar 6; the audit's row "one shared member in two roles offers it" passes in `TestOrganizationsPromote`; S17-07's AC-1 rows keep their scores except where the user's choice moves AC-1.5; `TestAlignInvariants` passes.
**Context.** Audit H3, M1, L5; rule "Evidence is counted once for each neighbour"; S17-07's plan, D-4 and D-5; [`matching-model.md`](../../matching-model.md); [`promote-graph-alignment.md`](../../promote-graph-alignment.md) §5; [`add-match-rule`](../../../.agents/skills/add-match-rule/SKILL.md). Open question for the user: the choice above. The grouping adds no comparison: at 60 household graphs of 6 members it compares the same links and keeps fewer results.
**Changes.** `segments` in `core/graphalign/align.go`; for the name, either the segment section of `core/matchregistry` and `core/segmentcompare`, or the organization entry in `core/matchregistry/subject.go`; a membership helper that takes a role in `evidencelayertest`; rows in `TestOrganizationsPromote`. Left planned: the per-neighbour rule is read by every kind, so the ranking tables of `promotealign` and `graphalign` are re-run (more than "two or three tests"), and the name rule is an open product call.

### Batch 4 — PDF viewer

#### S20-06 — A PDF's links are checked and its text is read off the main thread

**Ships.** The PDF viewport sets a `PDFViewDelegate` that takes every link click. A web address is opened through the href the engine builds; any other scheme is dropped; a jump inside the document still works. `documentHasTextLayer` runs off the main actor and stops at the first page with text, and the viewer shows the first page without waiting for it; Find reads the answer when it has arrived.
**Not this PR.** Find's own search on the main actor (the composer's item, dropped in Spike 18); PDF Artifact thumbnails ([idea](../../ideas/depictions-and-likenesses.md)).
**Check.** Bar 7 and 8, on a Mac, with a PDF holding one `https:` link, one `file:` link and one page jump, and a 2,000-page scan with no text.
**Context.** Audit H5, M10; rules "A PDF link opens only as a web address the engine built" and "The viewer reads page text off the main actor"; the security lens's line on the sink (`lenses/security.md:129`); how a metadata value's link reaches `OpenHref` (`sourcemetadata.go:92`), which the plan reuses or exposes without a Swift copy of the rule. The traced finding is confirmed in the app before the fix is written.
**Changes.** `ArtifactPDFViewport.swift` (the delegate); `documentHasTextLayer`, `applyLoaded` and the second caller in `ArtifactViewerModel.swift`; a test that a non-web link is refused and that the text-layer answer arrives off the main actor. Left planned: it fails "no new or changed FFI method" if the href needs a call of its own, and "timing or concurrency" for the move off the main actor.

### Batch 5 — Titles, dates and typed work

#### S20-07Q — The crumbs and history read a record's live title

**Ships.** The wrong result: after a research label is saved, or a title changes while its page is in history, the breadcrumb and the Back menu read the old title or the ref, because `LocationNames` has live names for a Source, a graph and a Source type only, and `WorkspaceToolbar` builds one of its labels without `names`. The fix adds a `conclusionTitle` slot that reads the cached page summary through `ConclusionSummaryDisplay.titleSource`, joined by `liveLabel(live:carried:)`.
**Check.** Bar 9.
**Context.** Audit M3; rule "A record's name in the chrome is the live one, else the carried one"; [`add-workspace-location`](../../../.agents/skills/add-workspace-location/SKILL.md). It reads a cached value and loads none: a record with no cached summary keeps its carried title.
**Changes.** `LocationNames` and `labels(for:names:)` in `WorkspaceLocationLabels.swift`; the call at `WorkspaceToolbar.swift:232`; `organizationCrumbReadsTheLiveTitle` in `WorkspaceToolbarBreadcrumbTests`.

#### S20-08 — Organization lines say what they mean

**Ships.** A membership with one known end reads "from 1985" or "until 2015", from two strings beside `rowFromAsOf` and `rowAsOfUntil` in `L10n.Dates`. The Timeline's "via" line is one string with its members as arguments; Promote's "· no organization name" and "This organization has no organization name" read "no name" once; `promote.page.mapRestHint` builds its list of kinds from the kind list; "1 Promote decision" no longer counts a typed label as a decision; the stale translator comments are corrected.
**Not this PR.** The whole event title rule ([idea](../../ideas/event-titles-review.md)); a research label read as a name by VoiceOver ([idea](../../ideas/voiceover-followups.md)).
**Check.** Bar 10; `aOneSidedMembershipSaysWhichSideItBounds` passes; the strings lint passes.
**Context.** Audit M4, L13; [`add-localized-string`](../../../.agents/skills/add-localized-string/SKILL.md); `core/valuecompare/dating.go` `DatingSpan` (read only). Open question for the user: whether an Event's row with one known end changes the same way. S17-13 draws its co-member line with this wording and lands after.
**Changes.** `span` and the `.span` case in `macos/App/Platform/DateRowDisplay.swift`; `PersonAffiliationsSection.swift`; the via line in `PersonTimelineSection.swift`; `PromoteView.swift:289`; the named keys in `L10n.swift` and the catalog; `DateRowDisplayTests`. Left planned: it fails "one behavior" (a date rule and six strings), and the Event row is an open product call.

#### S20-09Q — Back to a deleted Evidence graph says so

**Ships.** The wrong result: Back to a deleted graph jumps to the Sources list with no word, and Back to its Promote page stays on "This subject can't be promoted." with a Try again that cannot work, because the graph page leaves without a notice and the Promote page never reads the graph's presence. Both pages now leave through `leavesForSectionRoot(when:notice:)` with a notice that names the graph, as a deleted Source type's page does.
**Not this PR.** Leaving to the graph's Source page instead of the Sources list ([idea](../../ideas/evidence-graph-followups.md)).
**Check.** Bar 11.
**Context.** Audit M5; rule "A gone record leaves with a notice, on every page that can show it"; `SourceTypePageView.swift:46` as the pattern; `WorkspaceSession+EvidenceGraphs.swift` `evidenceGraphPresence(id:)`.
**Changes.** `EvidenceGraphView.swift:77` and a notice on `EvidenceGraphModel`; a gone check on `PromoteModel` and the modifier on `PromoteView`; two strings; one test for each page.

#### S20-10 — The Properties and Metadata fields pages keep typed work

**Ships.** On the Metadata fields page, Add field and a click on another row do nothing to a dirty or saving edit: the open editor is shown and the refusal is announced. The Property create sheet saves through `pvFormDialog(isPresented:…onSave:)` and navigates through `goAfterSaveFromHere()`, and the combo box's add captures it before its task, so a leave held behind either wins. Keep editing leaves the omnibar's query as typed. A failed Property create is announced once.
**Not this PR.** The metadata board's own rows (H4, [idea](../../ideas/metadata-board-redesign.md)); Sign out and Close project discarding drafts before their question ([idea](../../ideas/unsaved-work-followups.md)); the Source page's silent note delete ([idea](../../ideas/source-page-followups.md)).
**Check.** Bar 12; `addFieldKeepsAnEditsTypedChanges` passes.
**Context.** Audit M6, M7, L17; rule "An action inside a page never replaces an open draft"; [Spike 18's unsaved-work design](../spike-18/unsaved-work.md) and S18-05's plan, whose Out line said Properties had no such caller; the kit README on `goAfterSaveFromHere()`; `SourceNotesSection.swift:98` as the pattern.
**Changes.** `openAdd` and the row selection in `MetadataModel.swift`; `PropertiesView.swift:742` and `:101`, and one of its two announcements (`:486`, `:831`); `OmnibarResultsModel.swift:79`; tests in `MetadataModelTests`, the Properties model tests and the omnibar tests. Left planned: it fails "one behavior" (three pages), and a held leave is timing the quick loop does not cover.

#### S20-11 — Hidden Source pages count toward the cache cap

**Ships.** `CatalogDeletedEntity.isHiddenCapped` is true for `.source` and `.sourceType` as well, so a hidden Source page's keys are evicted past 50 hidden entities with the rest. The Move dialog's target list is one memo, not one for each origin Source. `invalidateAll(matching:)` and `resetForInvalidation()`, which nothing calls, go. `catalog-caches.md`'s Cap column, `macos-client-patterns.md` and `add-workspace-place` name the kinds that count.
**Not this PR.** A cap by memory size; the client mutations sent beside a write's effects ([idea](../../ideas/catalog-query-layer.md)).
**Check.** Bar 13; `hiddenSourcePagesCountTowardTheCap` passes; a Source page on screen is never evicted.
**Context.** Audit M11, L17, L15; rule "Every per-entity kind that has a page counts toward the hidden cap"; S18-10's plan, which added graphs; [`catalog-caches.md`](../../catalog-caches.md); [`macos-client-patterns.md`](../../macos-client-patterns.md). At 3,000 Sources visited, 50 pages of up to 500 Artifacts stay; the plan says what a return to an evicted page costs.
**Changes.** `isHiddenCapped` in `CatalogMutation.swift`; `SourceMoveModel.swift:71` and the derived key in `WorkspaceSession+Derived.swift`; the two unused functions in `WorkspaceSession.swift` and `QueryHandle.swift`; one test in `WorkspaceSessionTests`. Left planned: a cap is a cache shape the plan decides, which the quick loop does not cover.

### Batch 6 — Kinds are data

#### S20-12 — Record places come from the kind list

**Ships.** The four list places and four detail places become `.conclusionList(EvidencePrimaryKind)` and `.conclusionDetail(EvidencePrimaryKind)`: the place ids, presentation ids, registry specs, destination host, query keys and `WorkspaceLocation` cases are built from `EvidencePrimaryKind.allCases` and one `ConclusionPageKind` protocol. `ConclusionPageSection` and `goneNotice(section:)` read the kind's descriptor instead of comparing to `.person` or switching on the section. `add-workspace-place` gains the checklist for a kind's places, and `PrimaryKindDescriptor`'s comment is corrected. Saved history still restores: a stored location decodes to the same place.
**Not this PR.** The composer's Subject type order ([idea](../../ideas/citation-composer-followups.md)); pages waiting for a Wide frame ([idea](../../ideas/wide-layout.md)).
**Check.** Bar 14: every list, page, breadcrumb and restored history entry for the four kinds behaves as before; `rg "personDetail|eventDetail|placeDetail|organizationDetail" macos/App` finds only the kind list and the location's coding.
**Context.** Audit M12 (a), L14; rule "These PRs change how kinds are listed, not what the app does"; S17-08 D-12 and S17-09 D-4, which chose the per-kind shape; S17-17's descriptors; [`add-workspace-place`](../../../.agents/skills/add-workspace-place/SKILL.md), and [`add-workspace-location`](../../../.agents/skills/add-workspace-location/SKILL.md) for the stored form of a location.

#### S20-13 — One kind spec for the list summaries

**Ships.** `conclusionsummaries` composes the four kinds from one `kindSpec[H]{kind, compose, key}`; the seven row methods each kind repeats come from an embedded row head; `readerByKind` and the order switch read the spec. `promotealign`'s titled-by-ref read no longer asserts an event's row type. `PlacesByIDs`, which nothing calls, goes. Every list and summary reads as today.
**Not this PR.** Search kinds owning their columns ([idea](../../ideas/search-index-followups.md)); value columns repeated across readers ([idea](../../ideas/graph-cache-followups.md)).
**Check.** Bar 14: the package's tests and the list budgets pass unchanged, in verify mode too.
**Context.** Audit M12 (b), L14, L15; rule "These PRs change how kinds are listed, not what the app does"; `core/database/conclusionsummaries/compose.go`, `organizations.go`, `order.go`; `core/database/promotealign/titledbyref.go`; S17-01's engine kind registry; [`catalog-caches.md`](../../catalog-caches.md) for the entries the readers fill. The plan times the Persons list at 16,000 before and after.

#### S20-14 — An event's title has one builder and one count rule

**Ships.** One builder fills `eventtitle.Parts` for the graph card and the summary, so the two no longer order an event's organizations differently or special-case a place apart. One, a couple and et al. are one count rule that takes the participants' kind as a part, in `eventtitle.Choose`, the handler, the proto's `EventTitleRule` and `EventTitleDisplay`; the search index reads the rule's words from the same template set instead of spelling them again. No title's words change.
**Not this PR.** A shorter Timeline title, roles, italic labels inside a title and place depth ([idea](../../ideas/event-titles-review.md)).
**Check.** Bar 14: an event with two organizations reads them in one order on its card, its list row and in search; every title in the title tests reads as before.
**Context.** Audit M12 (c), L1, L14; rule "The event title rule's product questions stay in the review"; `core/eventtitle/eventtitle.go`; `core/database/grapheventtitles/grapheventtitles.go`; `core/database/conclusionsummaries/compose.go` `eventTitle`; `core/database/searchindex/handles.go`; `api/ffi/handlers/event_titles.go`; `macos/App/Platform/EventTitleDisplay.swift`; [`add-ffi-handler`](../../../.agents/skills/add-ffi-handler/SKILL.md). The proto's rule values change, so Go and Swift land together.

### Batch 7 — Guidance and gates

#### S20-15Q — The domain documents and the kind guides cover organizations

**Ships.** `conclusion-layer-data-model.md` gains "Organizations and memberships": the fourth primary kind, the two association kinds, the membership window and its one owner, and the organization type registry with its household entry. The passage at `interpretation-layer-data-model.md:778` and the kinds list at `conclusion-layer-data-model.md:312` are corrected, and `catalog-caches.md` names what an organization's writes move. `add-seeded-vocabulary`'s table lists every registry a kind joins (`LayerMatch`, the shortlist, event titles, `GalleryKeys`, `kindFacts`, `connectrules`); `.cursor/rules/seeded-vocabulary.mdc` names `core/database/subjectvocab/registry.go` and globs `subjectvocab`, `vocabkey` and `connectrules`. The comments that say three kinds or leave out `membership_role`, and `use-catalog-session` line 62, are corrected. The app is as it was.
**Check.** Bar 15's first two clauses; `check-guidance-names.py` passes; a reader of the conclusion layer document can say when a member's window reaches an event without opening Spike 17's folder.
**Context.** Audit H6, M13, L15; rule "A domain rule lives in the domain document"; [Spike 17's organizations design](../spike-17/organizations.md) and its working rules, which are the source; `core/database/persondetail/organizationtypes.go`. Lands before S17-99.
**Changes.** The three documents, one skill table, one rule file, and comments in `core/connectrules`, `core/workspacelocation`, `add-audit-scope`, `ConclusionDetailPage.swift`, `CatalogQueryFollows.swift`, `GenealogyStore.swift`; no test changes, since nothing the app runs does.

#### S20-16Q — Reviewer routing and the lenses learn from the audit

**Ships.** `route-reviewers.py` routes `api/libprovenencia`, `core/onboarding`, `core/writes`, `core/eventtitle`, `core/connectrules`, `core/hops`, `core/vocabkey`, `core/workspacelocation`, `core/datevalue`, `core/namevalue` and `core/ref` to the lens each needs, and `core/search` to security as well as performance. Each [review class](app-audit.md#review-classes) is one line in its lens's Known traps. `check-patterns.py` gains a rule for an added `case` or comparison on `vocabkey.Person`, `Event`, `Place` or `Organization` outside the kind registries. The tracked `scripts/__pycache__/route-reviewers.cpython-39.pyc` is removed and `__pycache__/` is ignored.
**Check.** Bar 15's last two clauses, by running the script's `path_hits` over the named folders and `check-patterns.py` over a branch that adds one such `case`.
**Context.** Audit M14, M13, L19 and the review classes; rule "An unrouted folder is a finding against the table"; S18-32's PR as the pattern; [`review-pr`](../../../.agents/skills/review-pr/SKILL.md) lenses; [`workflow-token-reduction.md`](../../ideas/workflow-token-reduction.md) for more trap shapes, which stay there.
**Changes.** `SECURITY_PATHS` and `PERFORMANCE_PATHS` in `scripts/route-reviewers.py`; one `Rule` in `scripts/check-patterns.py`; the lens files; `.gitignore`. Running the two scripts is the look.
