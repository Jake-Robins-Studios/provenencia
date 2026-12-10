# Ideas parking lot

Scratch space for product ideas that are **not** on the current deployment plan and should not be treated as commitments.

Use this folder when something useful pops up mid-work and would otherwise get lost. Capture enough context that a future reader understands the problem and the rough shape of a solution. Do **not** turn entries into spike tasks, schemas, or UI specs until they are deliberately pulled into a roadmap spike.

## Rules of thumb

- **Not authoritative.** Domain and stack decisions stay in the sibling docs under [`docs/`](../). Spikes live under [`deployment-plan/`](../deployment-plan/).
- **Not scheduled.** Adding a file here does not put it on the current spike (or any spike).
- **Prefer one file per domain cluster.** Keep related leftovers in one file with sections; link out to model docs when the idea depends on an existing layer.
- **Rough is fine.** Bullets, open questions, and “maybe later” notes are enough.
- **Promote out.** When an idea is pulled into a deployment-plan spike, move the file into that spike folder (or cut the section that shipped).
- **Delete when done.** A shipped or abandoned idea does not stay here. Git and the spike / PR that shipped it are the record. Open leftovers move into another current idea, a spike note, a domain doc, or a skill — never an `ideas/archive/` folder.
- **Dogfood first.** Fresh UI friction from using the app on real data starts as one file under [`docs/dogfood/ux/`](../dogfood/ux/). Move it here when it is parked longer-term; delete the dogfood file when this (or a spike) is the copy.

## Current ideas

### Evidence graph and canvas

- [`evidence-graph-followups.md`](evidence-graph-followups.md) — card image memory, keyboard multi-select, a loading sign on first open or revisit, primary subject, a stale label after a Property rename, a deleted graph's notice naming it and leaving to its Source
- [`evidence-graph-structure-shortcuts.md`](evidence-graph-structure-shortcuts.md) — place or paste a common cluster (meant for Spike 21); field hints from transcription
- [`graph-canvas-second-host.md`](graph-canvas-second-host.md) — what a family-tree canvas host still needs from GraphCanvas

### Citation composer and media

- [`citation-editor-in-evidence-graph.md`](citation-editor-in-evidence-graph.md) — the Citation editor becomes a section of the Evidence graph's page, out of history (raised in S19-06's review; reshapes S19-07, S19-16, S19-17)
- [`citation-window.md`](citation-window.md) — a read-only window showing a Citation's page and region beside the graph (parked from Spike 19)
- [`citation-composer-followups.md`](citation-composer-followups.md) — a citation preview beside each metadata board (from S15-65)
- [`depictions-and-likenesses.md`](depictions-and-likenesses.md) — Spike 10 / 14 leftovers (page-change confirm, PDF Artifact thumbnails, audit items)
- [`gallery-viewer-whole-image.md`](gallery-viewer-whole-image.md) — the picture viewer shows the whole source image with the likeness outlined on hover; PDF pages through the crop code (user, 2026-12-03)
- [`audio-video-sources.md`](audio-video-sources.md)
- [`text-quote-locators.md`](text-quote-locators.md)

### Promote, matching, names

- [`promote-ranking.md`](promote-ranking.md) — rebuild Promote's ranking on Evidence graph scoring; coverage-aware similarity; alike-pair memo; a person's composed kinship memoised
- [`provisional-identity-claims.md`](provisional-identity-claims.md) — Promote Accepted / Provisional status; possible values from provisional members on conclusion pages
- [`matching-test-suite.md`](matching-test-suite.md) — scenario goldens, invariants, simulated world, scoreboard, labeler; remember researcher decisions
- [`international-names.md`](international-names.md) — other name patterns, transliteration, calendars, impossible dates, Daitch–Mokotoff
- [`kinship-view.md`](kinship-view.md) — family trees reading every kinship shape as one fact, and patterns beyond spouse, parent and grandparent
- [`organizations-later.md`](organizations-later.md) — what Spike 17 left out: organization structure, members on the Organization page, institutions, household entry shortcuts, entering Reconciliation Claims, life bounds, `place_type` and `address`; an inverted membership window, and a name alone auto-selecting an organization (2026-12-07 audit)
- [`one-bridge-cardinality.md`](one-bridge-cardinality.md) — one declaration of "one per bridge" that matching and reconciliation both read, once matching knows place containment (from S16-80)
- [`place-gazetteer-service.md`](place-gazetteer-service.md)

### Conclusion pages and provenance

- [`person-page-performance.md`](person-page-performance.md) — record links memo and a household-sized budget, Timeline participants sent once, lazy Timeline cards, siblings sent once, the Timeline's reads for each organization
- [`person-page-followups.md`](person-page-followups.md) — the Conclusion lists' silent refresh failure, partial record-links lines, a cap on graphs per person, the Family content's inline groups, a value row's unnamed Show more
- [`event-titles-review.md`](event-titles-review.md) — the whole event title rule after S17-12's organizations and labels: a shorter Timeline title than the Event page's and search's, wordy names, roles, people and organizations together, participant order, one builder for graph and summary (scheduled as Spike 20's S20-14); two readers that title an Event outside the rule (user, 2026-12-06)
- [`conclusion-list-name-badge.md`](conclusion-list-name-badge.md) — drop the +N badges from Conclusion list rows (other names on Places and Organizations, competing places on People and Events); a row shows only what the reconciler chose (user, 2026-12-06)
- [`wide-layout.md`](wide-layout.md) — pages still waiting for a Wide frame (Properties, Metadata, the Event, Place and Organization pages) and the Person Sources rows at narrow widths

### Properties, vocabulary, Sources

- [`metadata-board-redesign.md`](metadata-board-redesign.md) — redesigning the board: why it keeps hitting focus, height and keyboard bugs (the saved rows' `List`, four ways to enter a value; from closed S15-51), S15-73's parked field help and Return scope, and typed text discarded when another row opens (2026-12-07 audit, H4); a leave reporting an earlier refusal
- [`download-files.md`](download-files.md) — save all of a Source's files as a zip from the page menu; an ellipsis menu on each Artifact row (Edit, Move, Delete, Download file) (user, 2026-12-03)
- [`source-page-followups.md`](source-page-followups.md) — missing-Source errors outside the page context, delete after a delete elsewhere, the Copy sheet's board stops, a credibility save with no grades that says nothing
- [`source-type-packages.md`](source-type-packages.md) — citation styles as installable packages of types, fields and formats; raised in Spike 15, which seeds the *Evidence Explained*-style set as the product default
- [`citation-formats-apart-from-types.md`](citation-formats-apart-from-types.md) — formats as their own vocabulary: shared formats, a type's default, a Source's own choice (Spike 15 slice 12, descoped 2026-11-26)
- [`event-as-of-followups.md`](event-as-of-followups.md) — Spike 16 Batch 5 leftovers: as-of on a Place, hide as-of on instantaneous event types
- [`properties-and-terms.md`](properties-and-terms.md) — binding order, event-type-scoped properties, term management (direction / inverses), a silent failed "Used on" read
- [`source-to-source-relationships.md`](source-to-source-relationships.md)
- [`registry-source-import.md`](registry-source-import.md) — paste a record URL from Ancestry, FamilySearch and similar; access unproven
- [`source-structure-later.md`](source-structure-later.md) — what Spike 12 parked: nested Sources, derivation links, named templates, per-graph credibility
- [`share-packages.md`](share-packages.md) — also holds the crafted-project hardening parked when Spike 12 closed
- [`file-quarantine.md`](file-quarantine.md) — an ingested file loses its quarantine mark, and so does the copy Open hands to another app (2026-12-07 audit)
- [`text-input-rules.md`](text-input-rules.md) — one rule for line breaks, control characters and direction marks in one-line text; a research label takes them today (2026-12-07 audit)

### Kit, tooling and refactors

- [`performance-possibilities.md`](performance-possibilities.md) — small speed-ups reviews found in untouched code: the formats preview picker's options rebuilt on every redraw; a depiction's locator parsed per Observation; un-promoting a hub, and a new spelling on a busy organization; a cancelled search still running in Go
- [`performance-tests.md`](performance-tests.md) — what S20-23 left out of the timing-test direction (user, 2026-12-07): the Swift timing tests, change-point detection and an A/B run, a self-hosted Mac runner, shared fixtures at the map's Scale; the budgets the organization work has none of
- [`kit-layering.md`](kit-layering.md) — the kit's delete impact taking a Features type, one hand-built hover focus ring, page-column metrics and diagram options with one caller, the focus-ring button's pressed dim, a successful Try again dropping the keyboard
- [`value-formatting.md`](value-formatting.md) — two date formatters, an editor flag in the date draft, integer text, the Timeline reading the Events list's formatting, a Platform formatter importing SwiftUI
- [`catalog-query-layer.md`](catalog-query-layer.md) — Swift mutations still sent beside a write's effects (Source create and retype, field relabel, Artifact delete); the rest went to Spike 16 slice 6g and Spike 18
- [`graph-cache-followups.md`](graph-cache-followups.md) — kinship pivots on `deps`, value columns repeated across readers, two toponym readers, filed-link reads, the graph index's read-only rule
- [`search-index-followups.md`](search-index-followups.md) — search kinds owning their columns
- [`swift-test-fixtures.md`](swift-test-fixtures.md) — the composer tests' Artifact fixture, the fake's saved observations, a copied test helper, unchecked bridge toast words
- [`plan-docs-tooling.md`](plan-docs-tooling.md) — the spike-close link comparison as a script; anchors and a gate over every doc
- [`workflow-token-reduction.md`](workflow-token-reduction.md) — per-lens plan slices, a middle review tier, more of the plan gate and the ship log as scripts
- [`history-menu-labels.md`](history-menu-labels.md) — the Back/Forward history menu's rows: a long name loses its section, and a person's sections share one ref
- [`unknown-wire-values.md`](unknown-wire-values.md) — a delete gate, a section or a hit kind the client does not know reads as a safe default (2026-12-07 audit)
- [`value-row-owner-check.md`](value-row-owner-check.md) — a date or name row shared by two owners in a crafted catalog; `PutTx` edits it in place for both
- [`audit-row-maps.md`](audit-row-maps.md) — a layout create recording both columns whichever writer makes it; facets that copy an owning package's audit fields in `col{}` lists (from S20-04)

### App shell and collaboration

- [`multiple-windows-and-sync.md`](multiple-windows-and-sync.md) — what a return to several workspace windows needs, and what sync between two researchers' copies adds on top
- [`project-open-and-close.md`](project-open-and-close.md) — the thumbnail pass reopening a closed project, an identity file that cannot be read, migrating before the lock, Close project re-warming the catalog (2026-12-07 audit)
- [`unsaved-work-followups.md`](unsaved-work-followups.md) — Sign out and Close project discard drafts before their own question (2026-12-07 audit); Close project's busy state untested
- [`voiceover-followups.md`](voiceover-followups.md) — a research label is read as if it were a name (2026-12-07 audit)

Closed spikes (decisions, not PR order): [`docs/deployment-plan/archive/`](../deployment-plan/archive/).
