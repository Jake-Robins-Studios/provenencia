# Spike 18 — Odds and ends

## Status

**Open.** Batches 1 to 11 are cut (2026-12-01) from the app-wide audit of the same day; no PR is planned yet. PR map: [`deployment-plan.md`](deployment-plan.md). Finished steps: [`completed.md`](completed.md).

The third odds-and-ends spike ([odd and even spikes](../README.md#odd-and-even-spikes)). Spikes 15 and 16 left a Source page with metadata at four levels, citation formats and moves, over caches updated exactly on commit. An audit of the whole app found the caches sound and the gaps elsewhere: unsaved work that a save, a quit or a navigation can drop, a Source page that reloads whole for a small save, a project that can fail to open with no way forward, stored originals another app can change, and skills that teach patterns the code has left behind. This spike fixes what the user kept from it.

## Documents

| Doc | Role |
| --- | --- |
| [**Deployment plan**](deployment-plan.md) | Goal, working rules, PR map, order |
| [**Unsaved work and inline edits**](unsaved-work.md) | Design for Batches 1 and 2: one list of unsaved work, one leave check, inline drafts, a page's own save patching the cache |
| [Map review](deployment-plan.review.md) | The map review's findings and answers; what is left for the user |
| [**App-wide audit**](app-audit.md) | The 2026-12-01 findings behind Batches 1 to 11, with evidence and failing tests; what was dropped |
| [**Completed**](completed.md) | Finished steps |
| [**Design briefs**](design/README.md) | Claude Design briefs, written just before the PR they gate |
| PR plans (`prs/`) | One per PR, written just before the PR |

## Not this spike

- **The Citation composer.** It is redesigned in a later spike; none of its audit findings are fixed here and none of its files change (user, 2026-12-01).
- **The metadata board's UI.** [`ideas/metadata-board-redesign.md`](../../ideas/metadata-board-redesign.md). Its Go engine is in scope (S18-37).
- **Audit items the user dropped.** Listed in [the audit](app-audit.md#dropped); not parked in idea files.
- **Large new features.** Those go to the next odd-numbered spike.
