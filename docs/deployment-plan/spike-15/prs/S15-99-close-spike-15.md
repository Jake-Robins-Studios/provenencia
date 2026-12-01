# S15-99 — Close Spike 15 as a decisions note

**Status:** Planned
**Spike / slice:** Spike 15 · Spike close
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: docs, two code comments, no view changes)
**Board:** —
**Depends on:** every other Spike 15 row, all Landed or Descoped at the planning base (last: S15-66, landed [#1062](https://github.com/Jake-Robins-Studios/provenencia/pull/1062); S15-51 and S15-73 descoped 2026-12-01)
**Blocks:** —
**Branch:** `s15-99-close-spike-15`
**Version bump:** none — docs, two code comments and one lint script; no product change ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`archive-docs`](../../../../.agents/skills/archive-docs/SKILL.md)
**Rules that bind:** —
**Context:** [`archive-docs`](../../../../.agents/skills/archive-docs/SKILL.md) "Spike close — checklist" and "Retarget"; [`ship-pr`](../../../../.agents/skills/ship-pr/SKILL.md) § 8 "Finish" step 2 (the close's last commit); precedent: Spike 16's close ([#1063](https://github.com/Jake-Robins-Studios/provenencia/pull/1063)) and its note [`archive/spike-16/README.md`](../../archive/spike-16/README.md) (shape to match); [`docs/citation-formats.md`](../../../citation-formats.md)
**Planned:** 2026-12-01 against `main` @ `a0dd9d715`
**Review:** [`S15-99-close-spike-15.review.md`](S15-99-close-spike-15.review.md) — Fits with changes / Ready with changes, one round, no blocker open

### Implementer — read this first

1. **This file is the whole task.** Read it top to bottom before you change code. Then read every file under **Current state** and load every skill under **Skills to load**.
2. **Check the base.** Compare `main` with the **Planned** commit. If a file under **Current state** has changed so a row is no longer true, stop and report which rows.
3. **Decisions are made.** Do not reopen a **Decision** or a **Scope** line, and do not swap in a design you like better. If one cannot work, stop: say which ID it is, what you found (path, line, output), and what you would need. Do not improvise around it.
4. **Do only In.** Out stays out, even when it is one line away. Do not refactor, rename, or tidy code the plan does not name.
5. **Work the Steps in order.** Run each step's check before you start the next. A failing check is fixed in that step.
6. **Hit a Stop condition → stop.** Report it. Do not work around it.
7. **Done is the Definition of done.** Report each box with its evidence: the command and its result, the test name, or the manual check you ran.
8. **Docs-only lines in the DoD are part of the PR.** Do not skip them.

---

## 1. Objective

Spike 15 is finished: every row of its map has landed or been descoped. This PR closes it as Spike 16 was closed. `docs/deployment-plan/spike-15/` becomes `docs/deployment-plan/archive/spike-15/README.md` *(new)*, a short decisions note and nothing beside it. The *Evidence Explained* rule, which today lives only in the spike's README, moves to `docs/citation-formats.md`. `source-structure-later.md` moves to `docs/ideas/`, as the map says. Every link into the deleted folder is retargeted.

**Why now.** S15-66 (#1062) was the last open row; S15-51 and S15-73 moved to an idea (2026-12-01). Spike 18 is next.

**What stays.** No product code, test, string or schema changes. Code comments, skills and docs that name a Spike 15 PR, brief or rule in plain text stay (`add-seeded-vocabulary` "the Spike 15 rule …", the kit README's `S15-…` notes): they link nothing, and each rule they name is a Decision in the note. The comments and skill lines that name a file or a section of the folder are retargeted (§6 Retarget).

## 2. User stories

**US-1.** As a contributor, I find Spike 15 among the completed spikes as one decisions note.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | `ls docs/deployment-plan/archive/spike-15/` | Exactly `README.md` |
| AC-1.2 | `find docs/deployment-plan/spike-15 -type f` after STEP-6 | Only `prs/S15-99-close-spike-15.md` and `prs/S15-99-close-spike-15.review.md`; `ship-pr` step 2 removes them |
| AC-1.3 | `docs/deployment-plan/README.md` § Current and § Completed | Current holds only the Spike 18 paragraph and the Ideas line, no "Spike 15"; the first Completed row is Spike 15, above Spike 16 |
| AC-1.4 | The note | 30 – 80 lines; headings Decisions, Refused, Leftovers |

**US-2.** As a contributor, when I follow any link in the repo, it does not land on a deleted Spike 15 file.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | T-1 at STEP-7 | No broken link the base did not already have, outside `docs/deployment-plan/spike-15/` |
| AC-2.2 | T-2 at STEP-7 | No Markdown link or path outside `docs/deployment-plan/spike-15/` names `spike-15/` without `archive/spike-15`, except `docs/ideas/metadata-board-redesign.md:61`'s plain-text history |

**US-3.** As anyone writing a seeded format, an example or copy, I find the *Evidence Explained* rule in a live domain doc.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | `docs/citation-formats.md` | Has `## Following a published style` and the Rendering paragraph "No full format, no text", as §6 Style rule |
| AC-3.2 | `docs/seeded-vocabulary.md`, `docs/ideas/source-type-packages.md`, `.agents/skills/add-seeded-vocabulary/SKILL.md` | Each links `citation-formats.md#following-a-published-style` |

**US-4.** As a contributor, no follow-up or parked design Spike 15 left disappears with its folder.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-4.1 | `docs/ideas/source-structure-later.md` *(new)* | Exists, with §6 Moved file's three edits; `docs/ideas/README.md` lists it |
| AC-4.2 | Each phrase of §6 Drop phrases | Found in the note's Leftovers table |

## 3. Scope

| In | Covered by |
| --- | --- |
| Decisions note `archive/spike-15/README.md` *(new)* | STEP-1, AC-1.1, AC-1.4 |
| The style rule and the rendering fallback in `docs/citation-formats.md`; the skill links the rule | STEP-2, AC-3.1, AC-3.2 |
| `source-structure-later.md` moved to `docs/ideas/`; `docs/ideas/README.md` | STEP-3, AC-4.1 |
| Inbound links, and the map's § 6.8 in a skill, a doc and a Go comment, retargeted | STEP-4, AC-2.1, AC-2.2, AC-3.2 |
| `docs/deployment-plan/README.md` Current and Completed | STEP-5, AC-1.3 |
| Delete the rest of `spike-15/`: map, map review log, `README.md`, `completed.md`, the six design docs and three dogfood notes, `design/`, the other plans with their review and ship logs; the lint's exemption for two of its briefs | STEP-6, AC-1.2 |

| Out | Home |
| --- | --- |
| A dogfood bar pass | Not planned (`plan-spike` "`S{N}-99`": a merged PR is checked; user, 2026-11-30) |
| Keeping the citation map or any other design doc in the archive | Not planned (user, 2026-12-01); its reasoning is Decisions in the note, its seed is `sourcevocab/registry.go` and `seeded-vocabulary.md` |
| Rewording plain-text "Spike 15 rule" mentions in skills and the kit README | Not planned: they link nothing and the note holds each rule |
| Opening Spike 18's folder or map | Spike 18's `plan-spike` |
| Fixing any parked or dropped item | The ideas file that holds it / not planned |
| Links broken before this PR outside `spike-15/` | Not planned: T-1 compares against the base |
| Removing `docs/deployment-plan/spike-15/` with this plan and its log | `ship-pr` § 8 "Finish" step 2 (D-7), not the implementer |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Map | `docs/deployment-plan/spike-15/deployment-plan.md` | Every PR row Landed or Descoped except S15-99 (`Planned`). Its Working rules are the source of the note's Decisions; its "Refused in this spike" rule of the Refused paragraph |
| Spike folder | `docs/deployment-plan/spike-15/` | `README.md`, `deployment-plan.md`, `deployment-plan.review.md`, `completed.md`; design docs `citation-formats.md`, `evidence-explained-citation-map.md`, `move-artifact-between-sources.md`, `provenance-loading.md`, `source-provenance-date.md`, `source-structure-later.md`; dogfood notes `2026-10-18-…`, `2026-10-25-…`, `2026-10-27-…`; `design/` (`README.md`, `archive/` with 27 briefs and 3 review logs); `prs/` (60 plans besides this one, with their review and ship logs) |
| Style rule | `docs/deployment-plan/spike-15/README.md` § Working rules | The only copy of "Evidence Explained: follow the style, never copy the book (user, 2026-11-08)"; `rg -i "copy the book"` outside the folder finds nothing |
| Graduated designs | the six design docs | Their rules live in `docs/citation-formats.md`, `docs/seeded-vocabulary.md`, `docs/source-layer-data-model.md`, `docs/structured-date-model.md`, `sourcevocab/registry.go` and the code |
| Parked design | `spike-15/source-structure-later.md` | The map's "Back in the ideas folder" says it moves to `ideas/` at close. Line 3 links `../archive/spike-12/source-structure.md`; line 19 lists "Artifact-level access metadata", which Spike 15 built |
| Inbound links | `rg -n 'spike-15/' --glob '!docs/deployment-plan/spike-15/**' .` | 18 hits in 16 files: 17 have a §6 Retarget row; `docs/ideas/metadata-board-redesign.md:61` is plain-text history and stays. The map's § 6.8 is also named in `.agents/skills/add-seeded-vocabulary/SKILL.md:39`, `core/database/sourcevocab/registry.go:8` and twice more on `docs/seeded-vocabulary.md:83` ("the map") |
| Rendering fallback | `spike-15/deployment-plan.md` rule "Today's line stays the fallback, in Swift" | Only there; `docs/citation-formats.md` § Rendering names the app's own line in passing, not the rule. `CitationLineDisplay.swift:24` cites it |
| Lint | `scripts/check-plan-docs.py` `check_brief` | `multi_pr_ok` exempts `S15-D1-source-page.md` and `S15-D14-source-page-artifacts.md`, both deleted here |
| Index | `docs/deployment-plan/README.md:53` | § Current: the Spike 15 paragraph, then the Spike 18 line. § Completed starts at Spike 16 |
| Ideas index | `docs/ideas/README.md:82` | "Pulled into Spike 15: …" with two links into the folder |

**Precedent.** Spike 16's close, #1063, plan in git with it. Copy its shape: one `archive/spike-N/README.md` with Decisions, Refused, Leftovers; retargets; one Completed row; the folder emptied but for this plan and its review log; `ship-pr` step 2 removing the rest. Do not copy its Known traps or skill changes: Spike 15 has no audit, and the skills already say a close runs no bar pass.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | The archive holds `README.md` only; every design doc and dogfood note is deleted. | User, 2026-12-01; their rules have graduated (§4). | Keeping the citation map |
| D-2 | The note is §6 Decisions note, copied as written; `YYYY-MM-DD` is the date the file is written. | Distilled from the map at the planning base; the implementer transcribes. | Distilling during the PR |
| D-3 | The style rule moves to `docs/citation-formats.md` as §6 Style rule, word for word. | User, 2026-12-01; the formats doc is where seeded formats are written. | `seeded-vocabulary.md` |
| D-4 | `source-structure-later.md` moves with `git mv` to `docs/ideas/`, with only §6 Moved file's three edits. | The map's "Back in the ideas folder" line. | Folding it into `source-to-source-relationships.md` |
| D-5 | Retargets follow §6 Retarget, in `archive-docs` "Retarget"'s forms. A miss T-1 or T-2 finds is fixed the same way: a link to the map or a design doc goes to the note's `#decisions` or the live domain doc; a plan, brief or ship log becomes plain text naming it and its PR. | Plans and briefs have no archive copy. | Linking git commits |
| D-6 | No new ideas section: follow-ups go as §6 Leftovers says. | Two drops are the user's (2026-12-01). | Re-triaging during the PR |
| D-7 | Commits: STEP-1 to STEP-6 "Close Spike 15 as a decisions note."; a STEP-7 fix is its own commit. The last commit is `ship-pr` § 8 step 2's, which records the ship log and removes `docs/deployment-plan/spike-15/` with this plan. The implementer does not delete this plan. | `ship-pr` owns that commit. | A separate delete commit |
| D-8 | This plan reaches `main` before the branch is cut, and the implementer does not edit it, so `check-pr.sh`'s plan-docs step never lints its links into the deleted map. Gate: `scripts/check-pr.sh` PASS on macOS; elsewhere every step but xcode-test and swift-warnings, plus CI's macOS job green. | Two comments; xcode-test needs macOS. | Requiring a Mac for a docs PR |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `docs/deployment-plan/archive/spike-15/README.md` *(new)* | file | `docs/deployment-plan/archive/spike-16/README.md` | Same shape, another spike |
| `docs/citation-formats.md` § Following a published style *(new)*, and a Rendering paragraph *(new)* | section | the spike README's Working rules | That file is deleted; the domain doc for formats is its home (D-3) |
| `docs/ideas/source-structure-later.md` *(new)*, moved | file | `docs/ideas/source-to-source-relationships.md` | A different question (links between Sources, not their structure) |

**Builds on.** `archive-docs` close checklist and its link comparison; `ship-pr` step 2; #1063.
**Deletes.** Everything in `docs/deployment-plan/spike-15/` but this plan and its review log; the Spike 15 paragraph of `docs/deployment-plan/README.md`; the "Pulled into Spike 15" line of `docs/ideas/README.md`; `multi_pr_ok` in `scripts/check-plan-docs.py` `check_brief` (its set, its comment and `and path.name not in multi_pr_ok`).
**Next adds.** Spike 18's close follows the same shape.

### Reach

None — docs and one comment; no new path into product code.

### Scale

None — no write, list or loop changes.

### Edges

None — no rule, comparison or algorithm changes.

### Schema

None — no catalog change.

### Go core

`core/database/sourcevocab/registry.go:8`, a comment only (§6 Retarget).

### FFI

None — no wire change.

### macOS

`macos/App/Platform/CitationLineDisplay.swift:24`, a doc comment only (§6 Retarget).

### Strings

None — no copy changes.

### Decisions note

Write `docs/deployment-plan/archive/spike-15/README.md` *(new)* with this text, the Leftovers table below in place of `LEFTOVERS TABLE`.

```markdown
# Spike 15 — Sources and citations

**Done** (closed YYYY-MM-DD). A researcher gets an *Evidence Explained*-style citation for any Citation from data entered once, at the Source, the Artifact, the Evidence graph or the Citation, and can re-file Artifacts between Sources. Live models: [`citation-formats.md`](../../../citation-formats.md), [`seeded-vocabulary.md`](../../../seeded-vocabulary.md), [`source-layer-data-model.md`](../../../source-layer-data-model.md), [`structured-date-model.md`](../../../structured-date-model.md), [`catalog-caches.md`](../../../catalog-caches.md), the kit's [`README.md`](../../../../macos/App/DesignSystem/README.md).

## Decisions

- **Follow the *Evidence Explained* style; never copy the book.** Formats, examples and copy are our own; the full rule is in [`citation-formats.md`](../../../citation-formats.md#following-a-published-style).
- **The Source date is one optional DateValue on `sources`:** the original publication, or when the record was made; no backfill. The Sources list sorts by one date order in `core/valuecompare`, undated last. Metadata dates stay text.
- **Not public is a stored switch and nothing else.** No filtering, hiding or cascade yet.
- **Metadata lives at four levels with one vocabulary:** the Source (the record), the Artifact (the copy used), the Evidence graph (the researcher's grouping) and the Citation (the spot cited), with the same fields and layout rules. One `Level` type in `core/vocabkey`, mirrored by one Swift enum.
- **A format reads a field from the nearest level that holds it:** `{meta.key}` resolves at the Citation, then its graph, then its Artifact, then the Source; graph before Artifact is a tie-break. The list form reads the Source alone. Built-ins keep their level.
- **A field means one thing.** Two values one format would read at once are two fields; none is added until a format prints both.
- **A type suggests fields, not levels.** One ordered list per type; every board offers it.
- **One metadata board,** on an owner. Values typed while adding or editing an Artifact, graph or Citation save in that owner's write, through one draft apply. A field is added in an inline row. A board shows the value its owner inherits and where from; typing overrides it, clearing falls back.
- **Boards flag what the citation needs.** The engine marks each entry needed, used or neither, and whether another level meets it; a list field typed below the Source is a hint, never a refusal. Every hover explanation on a board also opens from the keyboard.
- **A value can be marked unknown or supplied.** One type, `core/valuemark`, on every metadata value and the Source date. Unknown meets the need and prints the field's unknown text ("n.p.", "n.d.", "unpaginated"); supplied prints in square brackets.
- **Citation formats are data on the Source type:** full, short and list, in a small syntax of our own; formats name fields by id, so a field in use cannot be deleted.
- **One engine, in Go.** `core/citationformat` parses, renders and derives requirements from one table of built-ins; values go in after parsing; Swift never parses a format. No transforms on values; dates in a citation use citation terms ("ca. 1880").
- **Citations render on demand, from SQL,** and are never cached: a screen asks when it shows them. A type with no full format shows today's line, drawn in Swift.
- **The printed page is a Citation metadata field;** the locator holds only the file page.
- **The seed is the product default,** installed at create only. Existing projects are updated by hand.
- **A move is the whole bundle:** the picked Artifact or graph closed over their links, moved in one transaction that keeps every ref; audit, search and caches follow from the effects registry.
- **A Source type has its own page.** Add type is a dialog; Copy type takes the parts the researcher ticks.
- **Records load when the provenance sheet opens.** The detail read sends counts only; the sheet's table folds 50 records at a time; Event and Place rows open the same sheet. Records are not grouped by citation.

## Refused

A shared Repository record. A fourth citation form. Level-named metadata placeholders. Separate original and copy fields for a URL or an accessed date. A per-Artifact format. Install on open. Undo of a move, Merge Sources, moving to a new Source, moving a Citation to another Artifact. Filling the jurisdiction from the graph. A per-Artifact page map. A citation preview on the Source page. Citations in the Person page's Sources section. Copying several Sources' list entries at once.

## Leftovers

LEFTOVERS TABLE
```

The Leftovers table, columns `| Item | Home |`, these rows in this order (links are relative to the note):

```markdown
| Item | Home |
| --- | --- |
| Citation formats as their own vocabulary (descoped, not refused) | [`citation-formats-apart-from-types.md`](../../../ideas/citation-formats-apart-from-types.md) |
| Keyboard reorder, field help and Return on the boards (descoped with the board redesign) | [`metadata-board-redesign.md`](../../../ideas/metadata-board-redesign.md) |
| A citation preview beside each metadata board | [`citation-composer-followups.md`](../../../ideas/citation-composer-followups.md) |
| Citation styles as installable packages | [`source-type-packages.md`](../../../ideas/source-type-packages.md) |
| Nested Sources, derivation links, named templates, per-graph credibility | [`source-structure-later.md`](../../../ideas/source-structure-later.md) |
| A graph's principal Subject | [`evidence-graph-followups.md`](../../../ideas/evidence-graph-followups.md) |
| A date row with two owners | [`value-row-owner-check.md`](../../../ideas/value-row-owner-check.md) |
| The fake's blank Source; the sheets' date flag; marked dates on lists | [`source-page-followups.md`](../../../ideas/source-page-followups.md) |
| The format editor's preview picker built in `body` | [`performance-possibilities.md`](../../../ideas/performance-possibilities.md) |
| Dropped by the user: a did-you-mean hint for `{citation.page}`, moving a researcher's own field into a seeded field with the same key (2026-12-01); an unsaved credibility argument lost on leaving (2026-11-09); a moved Citation's old printed page (2026-11-16); two pool keys for a pooled heading (2026-11-28); a narrower read after a Source value save (2026-11-23) | Dropped (user, dates given) |
| Dropped: code, comment and test nits logged in review | Not worth a PR |
```

**Drop phrases** (T-6 greps each in the note with `rg -F`): `did-you-mean`, `same key`, `unsaved credibility argument`, `old printed page`, `two pool keys`, `narrower read`, `test nits`.

### Leftovers

Triage of every ship log's Result line at the planning base. No action beyond the note's table:

- **Already homed:** S15-02 SEC-2 (`value-row-owner-check.md`), S15-03 MNT-6 (`source-page-followups.md`), S15-09 UX-4 (`metadata-board-redesign.md`), S15-25 PRF-1's neighbour (`performance-possibilities.md`).
- **Already fixed:** S15-04's window-hosted layout tests (fixed in S15-04), S15-05 PRF-1 (the effects memo, Spike 16 slice 6g), S15-08 CON-2 (S15-09), S15-12 CON-1/UX-2 (Spike 16 Batch 6), S15-27's citation-link Return (S15-27 round 2, `pvSheetTakesReturn`), S15-32 SEC-1 (`datevalue.MaxPhraseBytes`), S15-48 UX-8 (F-11), S15-49's `compactBelow` (gone with the native table, S16-66).
- **Dropped:** as the note's two Dropped rows. S15-05 SEC-1 was rejected, not deferred.

### Style rule

Append to `docs/citation-formats.md`, after the Diagnostics section's last paragraph:

```markdown
## Following a published style

Seeded formats follow the *Evidence Explained* style. A citation style is a method, and building citations that follow it is fine; the book's text is not ours to reuse (user, 2026-11-08):

- **Formats are our own.** Every format is written from our understanding of the style's rules: element order, punctuation, layers, the three forms. Never transcribe one of the book's models, or its wording for one, into code, tests, docs, help or UI copy.
- **Examples are invented.** Every example citation, in docs, tests, fixtures, previews, onboarding and marketing, uses made-up people, places, records and numbers written for Provenencia. Never use an example from the book, even with names changed.
- **Our own names.** Types, fields and UI labels get Provenencia's names ("Census", "Local record book"), not the book's chapter or model titles copied as a set. Organizing the set the same way the book does is a compilation risk.
- **No endorsement implied.** Refer to the style only factually ("citations in the *Evidence Explained* style") or generically ("standard genealogical citations"). Never put the name or the book's branding in a product or feature name, and never call anything "official" or "certified". The title may be a trademark of its publisher.
- **Check against the book; don't copy from it.** Formats and citation date terms are checked against a purchased copy of the current edition. Notes taken from it are paraphrased into rules, not quoted.
- **Before selling:** an IP lawyer reviews the format set and the marketing wording, and we consider asking the publisher for permission or an endorsement for using the name. The guidance given 2026-11-08 was general, not legal advice.
```

Also in `docs/citation-formats.md` § Rendering, after the paragraph that starts `**The Citation's Source is its graph's.**`, add:

```markdown
**No full format, no text.** A type with no full (or short) format renders no text for that form; the app draws its own line for the Citation (`CitationLineDisplay`), which also serves the Gallery captions, the likeness viewer and a denier's Source name. Go writes no second copy of that line.
```

And in `.agents/skills/add-seeded-vocabulary/SKILL.md`, at the end of the `registry.go` `seedTypes` bullet (line 36), after `"(Batch 6) A seeded citation format is written to find the record again".`, add, after one space:

```markdown
Formats, examples and fixtures follow [the published-style rule](../../../docs/citation-formats.md#following-a-published-style).
```

### Moved file

`git mv docs/deployment-plan/spike-15/source-structure-later.md docs/ideas/source-structure-later.md`, then:

1. Line 3: the link `../archive/spike-12/source-structure.md` becomes `../deployment-plan/archive/spike-12/source-structure.md`.
2. Line 18: the link `../../ideas/source-to-source-relationships.md` becomes `source-to-source-relationships.md`.
3. Line 19: delete `, and Artifact-level access metadata (provider, film or item number, URL, accessed date)` (Spike 15 built it), leaving the bullet ending `as a first-class Source attribute.`

`docs/ideas/README.md`: under `### Properties, vocabulary, Sources`, after the `registry-source-import.md` line, add:

```markdown
- [`source-structure-later.md`](source-structure-later.md) — what Spike 12 parked: nested Sources, derivation links, named templates, per-graph credibility
```

and delete line 82, `Pulled into [Spike 15](…): …`, with the blank line before it.

### Retarget

"The note" is `docs/deployment-plan/archive/spike-15/README.md` *(new)*. "Link L → X" is the Markdown link with label L and target X. Each row changes only what it names.

| File:line | Today | Becomes |
| --- | --- | --- |
| `docs/deployment-plan/archive/spike-8/README.md:31` | Link "`source-provenance-date.md`" → `../../spike-15/source-provenance-date.md` | Link "Spike 15's decisions" → `../spike-15/README.md#decisions` |
| `docs/deployment-plan/archive/spike-12/README.md:33` | Link "`source-structure-later.md`" → `../../spike-15/source-structure-later.md` | Same label → `../../../ideas/source-structure-later.md` |
| `docs/deployment-plan/archive/spike-12/source-structure.md:90` | same link | Same label → `../../../ideas/source-structure-later.md` |
| `docs/deployment-plan/archive/spike-13/README.md:27` | "Spike 15: " + links to `../../spike-15/source-provenance-date.md` and `../../spike-15/citation-formats.md` | "Spike 15: " + link "decisions" → `../spike-15/README.md#decisions` + ", " + link "`citation-formats.md`" → `../../../citation-formats.md` |
| `docs/structured-date-model.md:184` | Link "`spike-15/source-provenance-date.md`" → `deployment-plan/spike-15/source-provenance-date.md` | Link "Spike 15's decisions" → `deployment-plan/archive/spike-15/README.md#decisions` |
| `docs/source-layer-data-model.md:44` | "Designed, planned for Spike 15 with the citation fields: " + link to `deployment-plan/spike-15/source-provenance-date.md` + "." | "Spike 15 built it: `sources.date_value_id` (" + link "`structured-date-model.md`" → `structured-date-model.md` + ")." |
| `docs/source-layer-data-model.md:243` | "(" + link to `deployment-plan/spike-15/source-provenance-date.md` + ", planned for Spike 15)" | "(`sources.date_value_id`, " + link "`structured-date-model.md`" → `structured-date-model.md` + ")" |
| `docs/seeded-vocabulary.md:83` | "the citation vocabulary of " + link "`evidence-explained-citation-map.md`" → `deployment-plan/spike-15/…` + " § 6.8"; later "The 72 are the map's 64" and "where the map used `jurisdiction`" | "the citation vocabulary Spike 15 planned (" + link "decisions" → `deployment-plan/archive/spike-15/README.md#decisions` + ")"; "The 72 are Spike 15's 64"; "where Spike 15 used `jurisdiction`" |
| `.agents/skills/add-seeded-vocabulary/SKILL.md:39` | "the citation vocabulary of the Spike 15 map § 6.8 and" | "the citation vocabulary Spike 15 planned and" |
| `core/database/sourcevocab/registry.go:8` | `// It began as the citation vocabulary of the Spike 15 map, section 6.8. The` | `// It began as the citation vocabulary Spike 15 planned. The` (rewrap the comment to the file's width with `gofmt`-clean lines) |
| `docs/seeded-vocabulary.md:91` | "; the map's § 6.8 is Spike 15's record of what it planned." | ". Seeded formats and examples follow " + link "the published-style rule" → `citation-formats.md#following-a-published-style` + "." |
| `docs/ideas/source-type-packages.md:3` | "(" + link to `../deployment-plan/spike-15/evidence-explained-citation-map.md` + " § 6.8)" | "(" + link "Spike 15's decisions" → `../deployment-plan/archive/spike-15/README.md#decisions` + ")" |
| `docs/ideas/source-type-packages.md:14` | "the same operation Spike 15 descoped (§ 6.4 of the map)." | "what Spike 15 left out: its seed installs at create only." |
| `docs/ideas/source-type-packages.md:15` | "(Spike 15 working rule, " + link to `../deployment-plan/spike-15/README.md#working-rules` + ")" | "(" + link "the published-style rule" → `../citation-formats.md#following-a-published-style` + ")" |
| `docs/ideas/evidence-graph-followups.md:50` | "(" + link to `../deployment-plan/spike-15/evidence-explained-citation-map.md` + " § 6.5)" | "(" + link "Spike 15's decisions" → `../deployment-plan/archive/spike-15/README.md#decisions` + ")" |
| `docs/ideas/registry-source-import.md:39` | Link → `../deployment-plan/spike-15/source-structure-later.md`, "(parked by Spike 12; now with Spike 15)" | Same label → `source-structure-later.md`, "(parked by Spike 12)" |
| `docs/ideas/person-page-performance.md:5` | The whole "Related: …" line | "Related: the provenance sheet loads a value's records when it opens and folds them 50 at a time (" + link "Spike 15's decisions" → `../deployment-plan/archive/spike-15/README.md#decisions` + ")." |
| `docs/ideas/value-row-owner-check.md:3` | "ship log `docs/deployment-plan/spike-15/prs/S15-02-source-date-and-public-flag.ship.md`" | "the S15-02 ship log, in git with #762" |
| `docs/ideas/README.md:82` | "Pulled into Spike 15" line | Deleted (§6 Moved file) |
| `macos/App/Platform/CitationLineDisplay.swift:24` | `` (rule "Today's line stays the fallback, in Swift", `docs/deployment-plan/spike-15/citation-formats.md`). `` | `` (`docs/citation-formats.md` § Rendering, "No full format, no text"). `` |
| `docs/deployment-plan/README.md:53` | Spike 15 paragraph | Removed; STEP-5 |

### Index text

`docs/deployment-plan/README.md` § Current: delete the Spike 15 paragraph (line 53) and the blank line after it, keeping the Spike 18 paragraph and the Ideas line. § Completed gets, as its first row, above Spike 16:

```markdown
| [Spike 15](archive/spike-15/) | Sources carry a date and metadata at four levels; citation formats are data on Source types, read nearest-first and seeded in the *Evidence Explained* style; unknown and supplied values; Artifacts move between Sources; provenance records load when the sheet opens. |
```

## 7. Steps

**STEP-1 — Write the decisions note**
Files: `docs/deployment-plan/archive/spike-15/README.md` *(new)*. Skill: `archive-docs`.
Do: §6 Decisions note with the Leftovers table.
Check: T-4's note lines and T-6; `python3 scripts/check-plan-docs.py --links docs/deployment-plan/archive/spike-15/README.md` exits 0 (its `source-structure-later.md` link resolves after STEP-3; run again then).

**STEP-2 — The style rule and the rendering fallback**
Files: `docs/citation-formats.md`, `.agents/skills/add-seeded-vocabulary/SKILL.md`.
Do: §6 Style rule, its Rendering paragraph and its skill line (D-3).
Check: T-5.

**STEP-3 — Move the parked design**
Files: `docs/ideas/source-structure-later.md` *(new)*, moved; `docs/ideas/README.md`.
Do: §6 Moved file (D-4).
Check: T-7.

**STEP-4 — Retarget inbound links**
Files: every file in §6 Retarget but the two READMEs STEP-3 and STEP-5 own.
Do: each row, exactly (D-5).
Check: T-2.

**STEP-5 — The deployment-plan index**
Files: `docs/deployment-plan/README.md`.
Do: §6 Index text.
Check: T-3.

**STEP-6 — Delete the spike folder's contents**
Files: `docs/deployment-plan/spike-15/`, `scripts/check-plan-docs.py`.
Do: `git ls-files -z docs/deployment-plan/spike-15 | grep -zv -e 'prs/S15-99-close-spike-15\(\.review\)\?\.md$' | xargs -0 git rm -q` (`source-structure-later.md` is already moved). In `check_brief`, remove `multi_pr_ok`, its comment and `and path.name not in multi_pr_ok`. Commit STEP-1 to STEP-6 (D-7) with a body in the shape of #1063's close commit: the archive keeps only the note; what is deleted; where the style rule and the parked design went; that no follow-up needed a new home.
Check: T-4's `find` line (it also proves nothing untracked is left); `python3 scripts/check-plan-docs.py docs/deployment-plan/archive/spike-16/README.md` runs.

**STEP-7 — Sweep**
Files: none, unless the sweep finds a miss.
Do: run T-1 and T-2, which leave out `docs/deployment-plan/spike-15/` (this plan and its log still link the deleted map; `ship-pr` step 2 removes them and reruns T-1). Run T-8.
Check: all pass. A miss D-5 decides is fixed in its own commit; otherwise stop (§11). `ship-pr` step 2 makes the last commit (D-7).

Commits: one per behavior. The subject is one full imperative sentence ending in a period. No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Script | The comparison block of `archive-docs` "Retarget", then `grep -v '^docs/deployment-plan/spike-15/'` on its output | Prints nothing | AC-2.1, D-5 |
| T-2 | Script | `rg --hidden -n 'spike-15/' --glob '!.git/**' --glob '!docs/deployment-plan/spike-15/**' --glob '!docs/deployment-plan/archive/spike-15/**' .` | Every hit contains `archive/spike-15`, except `docs/ideas/metadata-board-redesign.md`'s plain-text history (`spike-15/keyboard-reorder.md`, no link) | AC-2.2 |
| T-3 | Script | `sed -n '/^## Current/,/^## Completed/p' docs/deployment-plan/README.md`, and the first two rows under `## Completed` | No "Spike 15" in Current; "Spike 18 — Odds and ends is being planned" found; first Completed row Spike 15, second Spike 16 | AC-1.3 |
| T-4 | Script | `ls docs/deployment-plan/archive/spike-15/`; `wc -l` and `grep '^## '` on the note; after STEP-6, `find docs/deployment-plan/spike-15 -type f` | `README.md` only; 30 – 80 lines; Decisions, Refused, Leftovers; only this plan and its review log | AC-1.1, AC-1.2, AC-1.4, D-1, D-2 |
| T-5 | Script | `rg -F -c` `## Following a published style` and `No full format, no text` on `docs/citation-formats.md`; `rg -F -c 'citation-formats.md#following-a-published-style'` on `docs/seeded-vocabulary.md`, `docs/ideas/source-type-packages.md` and `.agents/skills/add-seeded-vocabulary/SKILL.md`; `rg -n '6\.8\|the map' docs/seeded-vocabulary.md .agents/skills/add-seeded-vocabulary/SKILL.md core/database/sourcevocab/registry.go` | 1 each; the last prints nothing | AC-3.1, AC-3.2, D-3 |
| T-6 | Script | `rg -F` each §6 Drop phrase in the note | Each found | AC-4.2, D-6 |
| T-7 | Script | `test -f docs/ideas/source-structure-later.md` *(new)*; `rg -F -c 'deployment-plan/archive/spike-12/source-structure.md'` and `rg -F -c '(source-to-source-relationships.md)'` and `rg -F -c 'Artifact-level access metadata'` on it; `rg -F -c '(source-structure-later.md)' docs/ideas/README.md`; `rg -c 'Pulled into \[Spike 15' docs/ideas/README.md` | Exists; 1; 1; no output (exit 1); 1; no output (exit 1) | AC-4.1, D-4 |
| T-8 | Script | `scripts/check-pr.sh` | D-8 | D-8 |

Must stay green: everything `scripts/check-pr.sh` runs (D-8). Most likely to break: the plan-docs link check on a retargeted anchor.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or check line for each
- [ ] Every T-# in §8 passes
- [ ] Gate per D-8: check-pr.sh PASS on macOS, or every step but xcode-test and swift-warnings elsewhere plus CI's macOS job green
- [ ] No Out line was implemented; no file outside §6 was changed
- [ ] Sweep: T-1 and T-2 at STEP-7; scripts/check-guidance-names.py passes (check-pr runs it)
- [ ] Version bump: none
- [ ] Note, style rule, Rendering paragraph, skill line, moved file, ideas README, lint edit and every Retarget row match §6
- [ ] This plan and its review log left in place for ship-pr step 2; no Landed note, no completed.md paragraph, no map status change (archive-docs)
- [ ] PR description: what shipped, AC evidence, deviations, the drop list, and that no bar pass ran
```

## 10. Manual check

1. Open `docs/deployment-plan/README.md` on the branch in GitHub's file view. Spike 15 is the first Completed row and its link opens the decisions note.
2. In the note, open each Live models link and each Leftovers link. Each opens.
3. Open `docs/seeded-vocabulary.md` and follow "the published-style rule". It opens `citation-formats.md` at Following a published style.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A link into `spike-15/` added on `main` after the planning base | T-1 and T-2 run on the branch, not on this plan's list |
| A Spike 18 plan links the Spike 15 map before this lands | T-2 finds it; D-5 retargets it |

**Stop and report if:**

- Any PR-map row other than S15-99 is not `Landed …` or `Descoped …` on the branch's base.
- A "Today" cell of §6 Retarget, or a line §6 Moved file names, does not match its file at the base.
- T-1 shows a broken link §6 Retarget does not cover and D-5 does not decide.
- `docs/citation-formats.md` already has a `## Following a published style` heading, or `docs/ideas/source-structure-later.md` *(new)* already exists.

## 12. Open questions

None.

## 13. PR

**Title:** S15-99 — Close Spike 15 as a decisions note
**Body:** objective in one sentence; what shipped against each US; AC evidence (T-1 – T-8 output); deviations; the drop list; "No bar pass"; `Plan: docs/deployment-plan/spike-15/prs/S15-99-close-spike-15.md (deleted in this PR)`.
