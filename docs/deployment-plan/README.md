# Deployment plan

Working notes for implementation milestones. These are stopping points, not a full product roadmap.

Authoritative domain and stack decisions remain in the sibling docs under [`docs/`](../). Unscheduled product ideas live in [`ideas/`](../ideas/) — a parking lot, not a spike queue. Fresh UX friction from dogfooding lives as one file under [`docs/dogfood/ux/`](../dogfood/ux/) until it is pulled into a spike or parked in ideas, and then it leaves that folder.

Closed spikes under [`archive/`](archive/) keep **themes and decisions**. PR order, checklists, Claude Design briefs, and PR plans are git history — not duplicated here.

## Odd and even spikes

From Spike 13, **odd-numbered spikes are large new features** and **even-numbered spikes are odds and ends**: small features, UX refinements and fixes. An odds-and-ends spike adds work in batches. Each batch is a slice in the spike's map with its own Check, bar outcomes and working rules (a rule names its batch), cut with [`plan-spike`](../../.agents/skills/plan-spike/SKILL.md) when it is pulled in. A one-off PR goes to the open even spike, as a new batch or into an open one. A small fix that passes the [`quick-pr`](../../.agents/skills/quick-pr/SKILL.md#fits-a-quick-pr) fit list needs no map row at all. Work that needs its own dogfood bar or several briefs waits for the next odd spike.

## How a spike is planned

Two levels of plan, plus briefs and a review for each. The map is cut once and kept current. The plans are written one at a time, just before each PR, because earlier PRs move the code under later ones.

| Level | Skill | Output |
| --- | --- | --- |
| Spike or slice | [`plan-spike`](../../.agents/skills/plan-spike/SKILL.md) | `deployment-plan.md`: goal, working rules, **PR map**, slices, a short scope entry per PR. Feature design docs beside it |
| One PR | [`plan-pr`](../../.agents/skills/plan-pr/SKILL.md) | `prs/S#-NN-<slug>.md`: the whole task for the implementing agent |
| One view's chrome | [`add-design-brief`](../../.agents/skills/add-design-brief/SKILL.md) | `design/S#-D#-<slug>.md`, pasted into Claude Design. Gates the PR plan |
| Build one PR | [`ship-pr`](../../.agents/skills/ship-pr/SKILL.md) | The orchestrator runs [`implement-pr`](../../.agents/skills/implement-pr/SKILL.md), `scripts/check-pr.sh`, and five [`review-pr`](../../.agents/skills/review-pr/SKILL.md) lenses for at most two rounds; `prs/S#-NN-<slug>.ship.md` on the PR branch. Needs a `Planned` plan |
| Ship one small fix | [`quick-pr`](../../.agents/skills/quick-pr/SKILL.md) | No plan: a failing test, the fix, `scripts/check-pr.sh`, and one fresh reviewer through the quick lens, one round. The PR body is the record. For a change that passes its [fit list](../../.agents/skills/quick-pr/SKILL.md#fits-a-quick-pr); `plan-pr` and `plan-spike` recommend it when one does |
| Any plan above | [`review-plan`](../../.agents/skills/review-plan/SKILL.md) | `<doc>.review.md` beside it: a maintainability review and a dry run by fresh agents, at most two rounds. `python3 scripts/check-plan-docs.py` first |

```text
docs/deployment-plan/spike-N/
  README.md             status, documents, not this spike
  deployment-plan.md    the PR map
  <feature>.md          one design doc per idea or cluster
  completed.md          one short paragraph per landed PR
  design/               briefs (archive/ once the board is agreed)
  prs/                  PR plans
  *.review.md           review-plan logs, beside the doc they review
  prs/*.ship.md         ship-pr logs, committed on the PR branch
```

**PR status** is the same word in the map's Status column and the plan's header:

| Status | Means |
| --- | --- |
| `Scoped` | In the map with a scope entry. No plan yet. A row whose **Plan** column says `quick-pr` needs none: it goes straight to [`quick-pr`](../../.agents/skills/quick-pr/SKILL.md), and its ID ends in `Q` (`S17-01Q`) |
| `Blocked — on …` | A dependency, a board, or a re-plan is outstanding |
| `Planned` | The plan passed the `plan-pr` gate and `review-plan`. An agent can implement it |
| `In progress` | `ship-pr` is running: a branch or draft PR is open |
| `Landed #N` | Merged. `completed.md` has the paragraph; the plan has a Landed note with any deviation |
| `Descoped (date)` | Not doing it. The map says where the idea went. The ID is not reused |

Spike 10 and earlier cut each PR as an In / Out / Testable table inside `deployment-plan.md`. A `plan-pr` plan for one of those PRs reads that table as its scope entry and adds `prs/` to that spike.

## Current

[Spike 19 — Evidence entry on the cards](spike-19/) is open: [PR map](spike-19/deployment-plan.md). Observations are typed on the Subject cards against a Citation picked in a floating control, the window and the graph work from the keyboard, and the composer becomes a Citation editor.

[Spike 18 — Odds and ends](spike-18/) is open: [PR map](spike-18/deployment-plan.md). Batches 1 to 11 take what the user kept from the 2026-12-01 [app-wide audit](spike-18/app-audit.md). A one-off PR goes to it as a new batch or into an open one; a small fix that passes the [`quick-pr`](../../.agents/skills/quick-pr/SKILL.md#fits-a-quick-pr) fit list needs no map row.

[Spike 20 — Odds and ends](spike-20/) is open: [PR map](spike-20/deployment-plan.md). Batches 1 to 7 take the 2026-12-07 [app-wide audit](spike-20/app-audit.md): every high and medium item but one, with the low items that overlap them.

Ideas: [`ideas/`](../ideas/). Claude Design briefs: [`add-design-brief`](../../.agents/skills/add-design-brief/SKILL.md).

## Completed

| Spike | What we decided |
| --- | --- |
| [Spike 17](archive/spike-17/) | Organizations are a fourth Conclusion kind: memberships, a membership window onto the Timeline, households in their own block. Kinds are data in Go and Swift; four colorblind-safe kind colors; research labels on every handle. |
| [Spike 15](archive/spike-15/) | Sources carry a date and metadata at four levels; citation formats are data on Source types, read nearest-first and seeded in the *Evidence Explained* style; unknown and supplied values; Artifacts move between Sources; provenance records load when the sheet opens. |
| [Spike 16](archive/spike-16/) | Odds and ends in batches: Person page audit fixes, caches updated exactly on commit, an event's As of date, one window, native lists, the Add and Copy Source sheets, a smaller date form. |
| [Spike 14](archive/spike-14/) | Odds and ends in batches: Event and Place pictures, effects on every write, a boolean value type. Summary rows record their inputs. |
| [Spike 13](archive/spike-13/) | The Person page is one sectioned Conclusion page: provenance sheet, family, timeline, gallery, sources. Identity Claims are membership only. A person's records connect by a computed count. |
| [Spike 12](archive/spike-12/) | A Source holds several isolated Evidence graphs; Copy Source for citable parts. Agreement and credibility stay per Source. |
| [Spike 11](archive/spike-11/) | Matching is six pure layers over one registry. Bands come from evidence; frequency weighting is gone. Kinship matches in any shape through implied links. |
| [Spike 10](archive/spike-10/) | Dogfood fixes. Names match across accents and abbreviations. A face on a photo is a depiction value. |
| [Spike 9](archive/spike-9/) | Canonical entities via Identity Claims. One auto-reconciler cache. Promote is one page. |
| [Spike 8](archive/spike-8/) | Pause-and-refine data entry. Citation is the document. Named delete via Impact. |
| [Spike 7](archive/spike-7/) | Citation → Observation pipeline. Composer is a **place** (Option B). Subject types stay seeded. |
| [Spike 6](archive/spike-6/) | Spatial Evidence graph is **Go**. Neutral `GraphCanvas`. Connect was provisional until Spike 7. |
| [Spike 5](archive/spike-5/) | Interpretation data up to a graph stub. **No Subject UI.** One Sources family. |
| [Spike 4](archive/spike-4/) | Session cache + place registry. Go read-model tiering descoped. |
| [Spike 3](archive/spike-3/) | Persisted Back/Forward + omnibar (FTS5). Contracts: [`navigation-history.md`](archive/spike-3/navigation-history.md), [`omnibar-search.md`](archive/spike-3/omnibar-search.md). |
| [Spike 2](archive/spike-2/) | Source catalog + workspace chrome. Audit on first mutation. Files list descoped. |
| [Spike 1](archive/spike-1.md) | Local `*.provenencia` + install identity. cgo-SQLite-in-dylib risk retired. |
