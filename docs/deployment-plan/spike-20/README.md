# Spike 20 — Odds and ends

## Status

**Open.** Batches 1 to 7 are cut (2026-12-07) from the app-wide audit of the same day, with six items pulled in from the ideas folder that share a function with a PR here; no PR is planned yet. Batch 2 gained S20-24Q and S20-25 from `ideas/audit-row-maps.md` on 2026-12-10. Batch 9 (S20-26, S20-27) took `ideas/catalog-query-layer.md` on 2026-12-10. Batch 11 (S20-30) took `ideas/conclusion-list-name-badge.md` on 2026-12-11. Batch 12 (S20-31, S20-32) took `ideas/gallery-viewer-whole-image.md` on 2026-12-11. Batch 13 (S20-33) took the as-of on a Place from `ideas/event-as-of-followups.md` on 2026-12-16, descoped the file's other idea (hiding the as-of on instantaneous event types) and deleted the file. Batch 14 (S20-34Q) took the audit's L10 back from `ideas/file-quarantine.md` on 2026-12-16, marking every copy that leaves the store instead of recording a mark, and deleted the file. Batches 15 (S20-35), 16 (S20-36), 17 (S20-37Q) and 18 (S20-38Q) took the kinship, value-columns, first-toponym and two-term-bridge sections of `ideas/graph-cache-followups.md` on 2026-12-16, its `part_of` read section was descoped, and its read-only comment was fixed in place; the file is deleted. Batch 22 (S20-42, S20-43) took `ideas/history-menu-labels.md` on 2026-12-17, dropped its leaf-first and two-line directions, and deleted the file. Batch 24 (S20-45Q) took `ideas/retirement-and-career-events.md` on 2026-12-17 and deleted the file. PR map: [`deployment-plan.md`](deployment-plan.md). Finished steps: [`completed.md`](completed.md).

The fourth odds-and-ends spike ([odd and even spikes](../README.md#odd-and-even-spikes)). Spike 17 added organizations, memberships and working labels; Spike 18 fixed what its own audit found in unsaved work, the Source page cache and project open. An audit of the whole app after both found search failing on accented notes, web addresses stored in lower case, households joined in Promote on one shared person, PDF links opened unchecked, deletes that leave no record of the rows they remove, typed work lost on two vocabulary pages, and kinds still listed by hand in three places. This spike fixes every high and medium item the user kept.

## Documents

| Doc | Role |
| --- | --- |
| [**Deployment plan**](deployment-plan.md) | Goal, working rules, PR map, order |
| [Map review](deployment-plan.review.md) | The map review's findings and answers; what is left for the user |
| [**App-wide audit**](app-audit.md) | The 2026-12-07 findings behind Batches 1 to 7, with evidence and failing tests; what was parked and where |
| [**Completed**](completed.md) | Finished steps |
| [**Gallery viewer: the whole picture**](gallery-viewer-whole-image.md) | Design for Batch 12: the whole photo or PDF page with the likeness outlined |
| [**Design briefs**](design/README.md) | S20-D1 to S20-D9, written just before the PRs they gate |
| PR plans (`prs/`) | One per PR, written just before the PR |

## Not this spike

- **The metadata board's UI.** H4, the board discarding typed text, waits for its redesign: [`ideas/metadata-board-redesign.md`](../../ideas/metadata-board-redesign.md) (user, 2026-12-07).
- **A name alone auto-selecting an organization.** M1 is left as it is (user, 2026-12-07); the case and the changes weighed are in [`ideas/organizations-later.md`](../../ideas/organizations-later.md#a-name-alone-auto-selects-an-organization-audit-m1).
- **The Citation composer.** It is redesigned in a later spike (user, 2026-12-01), and no PR here changes it; Spike 19 reworks it; the citation preview waits in [`ideas/metadata-board-redesign.md`](../../ideas/metadata-board-redesign.md#a-citation-preview-beside-each-metadata-board).
- **The event title rule's wording.** S20-14 builds titles in one place and changes none; the questions about what a title should say are in [`ideas/event-titles-review.md`](../../ideas/event-titles-review.md).
- **Low audit items no PR here overlaps.** Each is parked in an idea file of its theme, listed in [the audit](app-audit.md#parked).
- **Large new features.** Those go to the next odd-numbered spike.
