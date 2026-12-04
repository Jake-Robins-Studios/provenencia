---
name: plan-spike
description: >-
  Scopes a Provenencia spike or slice with the user and writes its PR map
  (docs/deployment-plan/spike-N/deployment-plan.md): goal and dogfood bar,
  feature context docs, spike-wide working rules, a table of PRs with one-line
  scopes, briefs, dependencies and status, slices with a Check each, and a
  short scope entry per PR. Does not write per-PR plans — those come later from
  plan-pr. Use when opening a spike, adding or re-cutting a slice, pulling
  ideas or dogfood notes into a spike, splitting a feature into PRs, re-planning
  after a PR lands or is descoped, or when the user asks for a roadmap,
  deployment plan, PR list, or PR map.
---

# Plan a spike or slice

This is the **design and scoping** half of the workflow. It starts wide (what
are we building, how does it fit the app, what is the architecture) and ends
with a **PR map**: every PR named, scoped in a line or two, ordered, and gated
by its briefs. The detailed plan for each PR is written later, one at a time,
just before that PR, with [`plan-pr`](../plan-pr/SKILL.md).

Why not plan every PR now: the first PRs change the code and the decisions
under the later ones. A map stays cheap to change; ten detailed plans go stale.

Layout and status words: [`docs/deployment-plan/README.md`](../../../docs/deployment-plan/README.md).
Map template: [`map-template.md`](map-template.md).

**Docs-only: no `VERSION` bump.**

## When this applies

| Change | This skill |
| --- | --- |
| Open a new spike | **Yes** |
| Add a batch to an odds-and-ends (even-numbered) spike | **Yes** — as a slice |
| Add a slice to the open spike, or re-cut one | **Yes** |
| Pull an idea from `docs/ideas/` or notes from `docs/dogfood/ux/` into a spike | **Yes** |
| Descope, merge, or split PRs in the map | **Yes** |
| Write the detailed plan for one PR | No — [`plan-pr`](../plan-pr/SKILL.md) |
| Write a Claude Design brief | No — [`add-design-brief`](../add-design-brief/SKILL.md), usually from `plan-pr` |
| Close a spike | No — [`archive-docs`](../archive-docs/SKILL.md) |
| Park an idea that is not scheduled | No — a file in `docs/ideas/` |

## Odd and even spikes

Odd-numbered spikes (from 13) are large new features; even-numbered spikes are
odds and ends ([odd and even spikes](../../../docs/deployment-plan/README.md#odd-and-even-spikes)).
For an even spike, run the same phases per **batch**: the batch is a slice with
its own goal, bar outcomes (added under the spike's bar with the batch's name),
working rules prefixed with the batch (`(Batch 2) …`), and a feature doc when it
needs one. The spike's goal and its close (S#-99) stay as the template has them.

## How the session runs

This skill is a conversation, not a form. Expect several turns with the user.
Ask product questions; answer architecture questions from the code and the
domain docs, and say what you found. Write to files only when a section has
settled, so the user reviews text that is already agreed in principle.

Each phase below ends with something the user can react to. Do not jump to the
PR list before the goal and the working rules hold.

## Checklist

```
- [ ] 1. Frame: goal, dogfood bar, what is pulled in, what is not
- [ ] 2. Context: one feature doc per idea or cluster; read the domain docs and the code it touches
- [ ] 3. Working rules: every spike-wide decision written as a rule
- [ ] 4. Cut PRs: split rules below; IDs assigned; briefs identified
- [ ] 5. Sequence: slices with a Check each; dependency graph
- [ ] 6. Write the map from map-template.md
- [ ] 7. Review gate (below), then review-plan's map review
- [ ] 8. Wire: spike README, deployment-plan/README.md, design/README.md, ideas and dogfood sources
- [ ] 9. Report: the map, open product questions, which PR to plan first
```

## 1. Frame

Agree with the user, in a few sentences each:

- **Goal.** One sentence: what is true when the spike or slice is done.
- **Bar.** Numbered outcomes a person can check on a real project. These are the
  dogfood bar for a spike and the slice **Check** for a slice. Outcomes, not
  features: "José suggests Jose and the Person page still shows both spellings."
- **Pulled in.** Which ideas files, dogfood notes, and leftovers this covers.
- **Not this spike.** What someone will ask about, and where it lives instead.
- **Scale.** The sizes the spike's work must stay fast at: the largest real
  case behind it (60 household graphs on one census Source, 300 Citations on
  one page). Plans write their fan-out against it, and the performance lens
  rates at it. Spike 12 had none, and its writes reloaded every graph of a
  Source.

## 2. Context

The PR plans draw on this, so it carries the design thinking.

- One **feature doc** per idea or cluster, in the spike folder. When an idea
  comes from `docs/ideas/`, move the file into the spike folder (the ideas
  README rule) and rewrite it as the design: problem, shape, data model, what
  stays later. Leftovers go back to an idea file.
- Feature docs explain the **shape**. They do not hold PR order or checklists;
  that is the map.
- Read the domain models in `docs/*.md` the feature touches and the code it
  changes. A map built without reading the code cuts PRs along the wrong seams.
  Note the packages, views, and tables each feature lands in.
- A domain rule that will outlive the spike belongs in the domain doc, not the
  feature doc. Note it; the PR that ships it updates the domain doc.

## 3. Working rules

Working rules are the spike's **decisions**: product calls, architecture,
stack choices, what was refused. `plan-pr` treats them as binding.

- One bolded sentence, then the reasoning and the specifics: names of tables,
  types, keys, thresholds, examples.
- Name the PR a rule binds when it binds one.
- Record a refusal as a rule ("**No canvas cover.** S10-48 is descoped …") so
  it is not reopened.
- A rule that re-keys or splits a concept covers the concept's code names,
  its docs and skills, and its copy, not only the code. Spike 12 renamed
  `Effect` fields and left a skill and Promote's copy describing the old
  scope.
- Questions the user has not answered stay out of the rules. List them in the
  report. A PR that depends on one is `Scoped`, and `plan-pr` will ask it again.

## 4. Cut PRs

**One PR is one behavior a reviewer can see in the app.** It must also fit one
plan a smaller model can carry out (about 10 steps).

### Vertical slices

**Prefer vertical PRs.** Where a feature allows it, each PR carries every
layer its behavior needs (migration, core, FFI, Swift) and the smallest chrome
that lets a reviewer see it work, so the reviewer can open the app and check it
by hand. This is a preference, not a law: backend-only PRs are fine when they
are the natural shape of the work.

**Cut by feature, not by stack.** There is no rule that a PR holds only Go or
only Swift, and no PR is split along that line for its own sake. Each PR should
leave a small unit of value the user can test and use in the app. The bias is
strong but it is a bias: when a piece truly cannot be shown yet, it ships
without a view and says why.

The shape to avoid is a feature cut **horizontally**: several prep PRs that
build the engine, then one large brief and one large UI PR that shows
everything at once. The prep PRs land untested by eye, their mistakes show up
only in the last PR, and the last brief is too big to review well. By then the
user has to trace a mistake back through PRs that landed ten PRs ago (user,
2026-11-30).

- **Thin the feature, not the stack.** When a vertical PR is too big, split it
  into thinner features, each still end to end: read before edit, one field
  before the rest, one view before the second, the common case before the
  edge cases. Prefer that to an engine PR followed by a UI PR.
- **More briefs, smaller ones.** Vertical PRs mean more gated PRs, so more
  briefs. That is intended: a small brief is quick to draw and quick to
  review. The second brief on a view iterates on the first one's board.
- **The first chrome can be plain.** A slice's first PR may show its data in
  a plain list, a row, or an inspector field, and a later PR refines it with
  its own brief. Plain is still briefed when it changes how a view looks.
- **Backend-only PRs are normal for some work.** Refactors ("Make the change
  easy first" below), performance fixes, bug fixes, and engine work no view
  can show yet often have nothing new to see. That is fine. Their Check says
  what the reviewer runs or what stays the same. The thing to watch for is a
  run of them building toward one feature that nobody can see until the end;
  when a feature's engine work can ride with a first view, let it.

Split rules:

- **Combine** two notes only when they edit the same part of one view or the
  same comparer. Otherwise one note, one PR.
- **Make the change easy first.** When the code a feature lands in needs
  reshaping (a registry that should exist, logic in the wrong layer, a copy
  about to become a third), cut a preparatory refactor PR ahead of the feature.
  It is reviewed and landed on its own, and the feature PR stays simple.
- **Engine rides with its first view, where it can.** A feature's schema,
  core or FFI change usually lands in the same PR as the first chrome that
  uses it, gated by that PR's brief, rather than ahead of it to wait for the
  UI. When the pair is too big for one plan, prefer thinning the feature
  (above) to splitting by layer.
- **One brief, one PR.** A PR that adds, changes or removes chrome waits on
  its own brief; a removal changes how the page looks and is gated too. Only a
  PR whose views look the same before and after is not gated. A brief gates
  exactly one PR: two PRs that change the same view get two briefs, the later
  one written just before its PR. Note the brief IDs (`S#-D#`), one per gated
  PR; they are written later, just before the PR.
- **Split** a PR that changes more than one view plus its engine path, or
  needs two migrations. Split it into thinner vertical PRs, each with its own
  view change and brief, not into layers.
- **Seeded vocabulary, migrations, and FFI** each have their own skill; a PR
  that needs several is a sign it is two PRs.
- **No client-side copy of an engine rule.** A PR whose user action needs
  more than one write, a refusal, or a rule the other layer owns carries the
  owning layer's change in the same PR (or in an earlier PR that is itself
  visible). It does not do the work in Swift because the PR was scoped to one
  layer. S12-13 saved an Artifact card's links as several transactions with a
  Swift copy of an engine rule.
- **Another open spike.** A PR that changes code a PR in another open spike's
  map also changes names it in **Depends on**, in both maps.
- **Mark the quick ones.** A PR that passes the fit list in [`quick-pr`](../quick-pr/SKILL.md#fits-a-quick-pr)
  (one behavior, a minimal change one look in the app confirms, no schema,
  FFI, new package or chrome) gets `quick-pr` in its **Plan** column and a `Q` on its ID
  (`S17-01Q`, IDs below). It skips `plan-pr` and
  `ship-pr`; its scope entry is still written, and states the wrong result and
  where it comes from. Do not merge a quick fix into a planned PR to save a
  row: it then pays for a plan it did not need.
- **Size a quick candidate from the code, not the scope line.** The fit list
  has two kinds of line. The scope lines (no migration, FFI, new package or
  registry, chrome, or open product call) show in the scope sentence; they are
  hard gates at map time. The size lines (a minimal change, two or three tests
  prove it, one look confirms it, it reuses existing code) need the code: open
  the function behind the wrong result and write the row's **Changes** line
  (§6) from what would be edited. Callers that are only read, and their tests,
  are Context, not Changes. A scope sentence with two clauses is not two
  behaviors when a researcher sees one result. Spike 18 mapped S18-12, S18-17
  and S18-19 as planned; each turned out quick when `plan-pr` opened the code.
  S18-12's Context listed five files, but only three changed.
- **When only size is in doubt, mark it quick.** A row that passes every scope
  line, where the doubt is only whether the change is small, gets the `Q`.
  `quick-pr` checks the fit again before any code and escalates cheaply,
  keeping its failing test, while a row wrongly planned pays for a `plan-pr`
  session before §2 turns it back. A doubt about a scope line (a column, an FFI
  field, a view that may look different, a product call) still means a
  planned row.
- **Descoping is a decision.** Keep the ID, mark it `Descoped (date)`, and say
  where the idea went.

IDs:

- PRs are `S{N}-NN`, numbered in the order they were cut, never reused. Gaps are
  fine. A later PR does not renumber earlier ones.
- A quick PR (`quick-pr` in its **Plan** column) adds `Q`: `S17-01Q`. The `Q`
  is a mark on the same number sequence, not a second one: `S17-01` and
  `S17-01Q` are never both used. It tells the reader at a glance that the PR has
  no plan and ships through `quick-pr`. When a quick PR escalates to `plan-pr`,
  drop the `Q` (`S17-01Q` becomes `S17-01`) everywhere the map names it; when
  `plan-pr` turns a planned row quick, add one.
- Briefs are `S{N}-D{n}`, the same way.
- `S{N}-99` is spike close (ship-log follow-ups triaged, `archive-docs`). It runs no bar pass: each PR's manual check made its slice's Check true ([`plan-pr`](../plan-pr/SKILL.md)), so a merged PR is checked (user, 2026-11-30).

## 5. Sequence

- **Slices** group PRs a reviewer checks together. Each slice has a **Check**:
  what you can see in the app when its last PR lands. Each PR inside it also
  leaves something to see (its own Check), so the slice Check is the sum of
  steps already checked, not the first moment anything is visible. Order
  slices so review stays one stream; say which PRs can run in parallel.
- **Dependencies** are real ones: code that must exist, or a board that must be
  agreed. Draw the graph in a `text` block. Ordering by preference is not a
  dependency.

## 6. Write the map

Path: `docs/deployment-plan/spike-N/deployment-plan.md`. A slice added to the
open spike edits that file. Copy [`map-template.md`](map-template.md) for a new
spike.

- The **PR map** table is the single place for per-PR status. Do not repeat
  status in prose; the Status section says only whether the spike is open and
  points at the table.
- The **Plan** column is `—` until `plan-pr` writes the plan.
- Each **scope entry** is short: Ships, Not this PR, Check, Context. For a
  feature PR the Check is what a reviewer does and sees in the app; for a
  backend-only PR it is what they run or what stays the same. It is the
  input to `plan-pr`, not the plan. Enough that a later session knows what the
  PR is for and which rules and doc sections to read. Two to six lines.
- A fix-shaped row, one with a wrong result to put right, adds **Changes**:
  the functions or component it edits, read from the code, and the test that
  proves it ("`identity.Load`, `writeJSONFile`; a corrupt-file test"). It is
  the size the quick call (§4) was made on. **Context** stays the files and
  docs to read.
- Link, do not restate. A scope entry points at a working rule or a feature doc
  section instead of copying it.

## 7. Review gate

```
- [ ] Every bar outcome is made true by at least one PR, and every PR serves a bar outcome
- [ ] Every PR has a one-line scope, a Check, Depends on, and a brief or "—"
- [ ] Every PR that adds chrome names a brief for each view it touches
- [ ] Feature work is cut vertically where it can be: no run of prep PRs ending in one large brief and UI PR that shows the whole feature at once
- [ ] PRs are cut by feature, not by stack: no Go-only run followed by a Swift-only run for the same feature; each PR that can leave something to test in the app does
- [ ] No PR fails the split rules; the largest PR could be planned in about 10 steps
- [ ] Every Not-this-PR line and every refused idea has a home
- [ ] Working rules hold every decision a scope entry relies on; no open question is written as a rule
- [ ] Dependency graph and slice order agree
- [ ] Every pulled-in dogfood note or idea is in "Where the notes went"
- [ ] The map has a **Scale** line, and each scope entry that adds a write or a list says its fan-out at that scale
- [ ] Each PR that renames, re-keys or retires a pattern names the docs and skills it updates
- [ ] No PR leaves a multi-write action or a rule the other layer owns in the client
- [ ] Every PR that passes the quick-pr fit list says `quick-pr` in its Plan column and has a `Q` ID (`S#-NNQ`), and no `quick-pr` row fails it
- [ ] Every fix-shaped row has a **Changes** line read from the code, and every fix-shaped row left planned names the fit line it fails, or the scope line in doubt
```

Then run the **map review** in [`review-plan`](../review-plan/SKILL.md): a
fresh maintainability reviewer looks for preparatory refactors the map is
missing, two PRs building parallel mechanisms, a registry that is due, and a
pattern change with no skill update. Answer each finding in
`deployment-plan.review.md`. A preparatory PR it proposes is the user's call.

## 8. Wire

- Spike `README.md`: status, documents table, not this spike (template in the map template).
- [`docs/deployment-plan/README.md`](../../../docs/deployment-plan/README.md) **Current** points at the open spike.
- `design/README.md` **Scheduled** lists each brief ID, view, and the PR it gates.
- Remove pulled-in notes from `docs/dogfood/ux/`; move pulled-in ideas and update [`docs/ideas/README.md`](../../../docs/ideas/README.md).

## 9. Report

Tell the user: the map path; the PRs by slice; the working rules you wrote that
they did not state themselves; open product questions; which PRs are marked
`quick-pr` (they can ship at once, with no plan); and which PR is ready
to plan first with `plan-pr` (its dependencies are met and its brief, if any, is
the next one to draw).

## Re-plan

The map changes as PRs land. When the user brings news (a PR landed, a board
moved the design, an idea was dropped):

- Update the row's status and the affected scope entries and working rules.
- A row that changed weight (`plan-pr` turned it quick, or `quick-pr`
  escalated it) gets one line in its scope entry: `Re-sized quick (date):` or
  `Re-sized planned (date):`, and what the map missed (callers counted as
  changes, a column it did not see). §4 is tuned from these lines.
- Plans already written for affected PRs (`prs/`) get status `Blocked — re-plan`
  and are refreshed with `plan-pr`.
- Keep the IDs. Record a descope with its date and its home.
