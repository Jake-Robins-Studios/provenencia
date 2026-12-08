# Search index follow-ups

**Status:** idea only — not roadmapped. Split out of the retired `structural-debt.md` on 2026-11-17 (checked against the code that day). No user-visible change unless a section says so; pull one in when a feature next changes that code. The omnibar's search index ([`add-searchable-kind`](../../.agents/skills/add-searchable-kind/SKILL.md)).

## Search kinds should own their columns

Search kinds should own their locations: `KindSpec` carries its location builder, and `Reproject` and `RebuildAll` read a projector table, with a completeness test. The column half landed in S20-22: each `MatchField` names the `searchindex.Column` it reads. Touch it with the next searchable kind ([`add-searchable-kind`](../../.agents/skills/add-searchable-kind/SKILL.md)). (A-31, S12-36)

## A kind word should read no text

Since S20-22, ranking reads each field's stored key, but a kind word (`person`, `people`, `event`, `place`, `organization`, `org`) must match where a word starts, and the stored keys drop word boundaries. So when a stored key holds a kind key anywhere (`org` in "George" or "organ", `place` in "birthplace"), `keyedField.holds` splits that candidate's texts and spans the field's full text. A query like `org smith` still does that for every candidate whose notes hold such a word. S20-22 halved the cost (the base folded every field first) but did not bound it, and it is not measured at the map's Scale (3,000 Sources with 10,000-character notes). Fix: store word starts beside the keys in `field_keys`, or a key that keeps word boundaries for the kind check. That is a `ProjectionVersion` bump, no migration. Measure `BenchmarkSearchCommonWordInNotes/3000` with a kind word added to the query, before and after. (PRF-1, S20-22)
