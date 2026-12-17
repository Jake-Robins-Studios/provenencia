# Retirement and career events

**Status:** idea only, not on the roadmap. Raised by the user on 2026-12-17: there is no idiomatic way to record that a person retired from their career. The model already has the parts (memberships in an employer, researcher-added event types), but no seeded term, no written convention for picking between the two, and nothing tying them together. Pull it into an even spike when a dogfood record needs it.

## What exists today

- **A career is memberships.** `occupation` is the trade as a record's column gives it. *"A job held for a span is a membership in the employer, not an occupation"* ([`seeded-vocabulary.md`](../seeded-vocabulary.md) §3.2). An `organization_membership` joins the person to the employer, with a `membership_role` and `start_date` / `end_date` / `as_of`. A change of role is a new membership ([`conclusion-layer-data-model.md`](../conclusion-layer-data-model.md) §9.1). The membership's dating bounds which of the employer's events reach the person's Timeline (§9.2).
- **An event type a researcher adds.** The seeded `event_type` terms (§3.4) are birth, death, marriage, engagement, baptism, burial, funeral, residence, migration and travel. Rarer kinds are `origin=user` terms, with no product catch-all "other". A researcher can add "Retirement" today, put a `date` on the event, link the person through a participation with role `subject`, and link the employer through an `organization_participation`.
- **"Retired" in an occupation column** ("retired farmer" on a census) is recorded text of `occupation`. Nothing reads it as a status.

## Missing pieces

1. **No seeded `retirement` term.** Every catalog that needs it adds its own `origin=user` term, so two catalogs can't share a key, and no app behavior can key on it. GEDCOM has an individual retirement event (`RETI`). §3.4 leaves "exact GEDCOM alignment and additional vital/event kinds" as TBD.
2. **No written convention.** Nothing says when a retirement is a membership's `end_date`, when it's an event, and when it's both. The working answer (from the 2026-12-17 discussion):
   - The membership's `end_date` is when the job ended. Use it when you know the span.
   - A retirement event is for a record that reports the retirement itself: a newspaper notice, a pension record, a presentation at a retirement dinner. The employer takes part through `organization_participation`.
   - Both can be on the graph at once.

   This belongs in §3.4, or in the conclusion layer doc's §9 beside the household conventions.
3. **The event and the membership aren't linked.** A retirement event's date doesn't bound or suggest the membership's `end_date`, and nothing shows them as one story on the Timeline. It's open whether anything should: §9.2 derives the window when the page is read and never stores it as if a record said it. One option: show the event's date as a suggestion when a researcher concludes the membership's end, with the event pinned as exhibit (see "Concluded values" in [`organizations-later.md`](organizations-later.md)).
4. **No way to say how a membership ended.** Retired, resigned, dismissed, discharged (a regiment), died in service. Two options:
   - a term Property on `organization_membership` (an `end_reason` or similar), seeded with a few keys;
   - an event of that kind for each way of ending, as in item 2.

   The first is cheap but holds only one value; the second carries its own date, place and source.
5. **"Retired" as a status isn't read.** "Retired farmer" and "farmer" are different strings to `occupation`. Whether matching or the Person page should treat "retired" as a qualifier of the occupation, and not part of it, is open. This touches the matching layers ([`matching-model.md`](../matching-model.md)) and is probably the last of these to do.

## Related event kinds

The same gap holds for other GEDCOM individual events that §3.4 doesn't seed: graduation (`GRAD`), naturalization (`NATU`), ordination (`ORDN`), probate and will (`PROB`, `WILL`), and emigration and immigration (`EMIG` / `IMMI`, against the seeded `migration`). Graduation and ordination have the same two shapes as retirement: a membership's end or start (a school, a church) and an event. If retirement is seeded, decide these at the same time so §3.4 grows by one rule, not one term at a time. Census stays out: a census is a household's `residence` event (§9.3).

## When this is pulled in

A seeded term or Property goes through [`add-seeded-vocabulary`](../../.agents/skills/add-seeded-vocabulary/SKILL.md). It reaches new catalogs only, through create-time Install, and the PR ships a one-off script that updates the dogfood project.
