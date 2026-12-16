# Graph cache follow-ups

**Status:** idea only — not roadmapped. Split out of the retired `structural-debt.md` on 2026-11-17 (checked against the code that day). No user-visible change unless a section says so; pull one in when a feature next changes that code. The engine's caches and the readers built on them ([`catalog-caches.md`](../catalog-caches.md)).

## The graph index's read-only rule misses progress

`evidencegraphs.GraphIndex`'s doc says a reader treats it and its graphs' `ArtifactIDs` as read-only, but `Progress` and `AllProgress` (`index.go`) hand out held `Progress` values whose `GraphID` slice the rule does not name. Extend the doc sentence to cover them, as `Graph`, `OfSource` and `All` rely on it.
