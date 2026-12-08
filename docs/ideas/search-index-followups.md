# Search index follow-ups

**Status:** idea only — not roadmapped. Split out of the retired `structural-debt.md` on 2026-11-17 (checked against the code that day). No user-visible change unless a section says so; pull one in when a feature next changes that code. The omnibar's search index ([`add-searchable-kind`](../../.agents/skills/add-searchable-kind/SKILL.md)).

## Search kinds should own their columns

Search kinds should own their locations: `KindSpec` carries its location builder, and `Reproject` and `RebuildAll` read a projector table, with a completeness test. The column half landed in S20-22: each `MatchField` names the `searchindex.Column` it reads. Touch it with the next searchable kind ([`add-searchable-kind`](../../.agents/skills/add-searchable-kind/SKILL.md)). (A-31, S12-36)
