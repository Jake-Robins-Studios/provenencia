# Retirement and career events

**Status:** idea only, not on the roadmap. Raised by the user on 2026-12-17: there is no idiomatic way to record that a person retired. Decided the same day: retirement is a **seeded event type**, a life event of its own, and not the `end_date` of the last job. Pull it into an even spike as a small batch.

## Retirement is an event, not the end of a job (decided, 2026-12-17)

Retirement is a decision a person makes: they end their working life, end one job and don't start another. That is a fact about the person, not about an employer, so it can't be read off a membership:

- **The last membership's `end_date`** says when one job ended. It doesn't say whether the person moved on, was laid off, or stopped working, and someone who held several jobs has no single "last" one to read it from.
- **A `retirement` event** says the person stopped working. It has its own date, place and sources (a newspaper notice, a pension record, a retirement dinner), and it shows on the Timeline under its own name: "Retirement of John Smith" by the existing title rule ([`seeded-vocabulary.md`](../seeded-vocabulary.md) §3.4).

Both can be on the graph at once. When the person retired from a particular employer, the employer can take part in the event through `organization_participation`, and the membership keeps its own `end_date`. Neither one implies the other, and nothing infers one from the other.

GEDCOM's individual retirement event (`RETI`) is the same idea, and retirement is common in records from the twentieth century on, so it earns a product term rather than a per-catalog `origin=user` one.

## What exists today

- **A career is memberships.** `occupation` is the trade as a record's column gives it. *"A job held for a span is a membership in the employer, not an occupation"* (§3.2). An `organization_membership` joins the person to the employer, with a `membership_role` and `start_date` / `end_date` / `as_of` ([`conclusion-layer-data-model.md`](../conclusion-layer-data-model.md) §9.1). The membership's dating bounds which of the employer's events reach the person's Timeline (§9.2).
- **Event types.** The seeded `event_type` terms are birth, death, marriage, engagement, baptism, burial, funeral, residence, migration and travel (`core/database/subjectvocab/registry.go`, mirrored in `SeededEventTypeTerm` in `macos/App/Platform/ConclusionVocabulary.swift` and labelled in `L10n.swift`). A researcher can add "Retirement" today only as an `origin=user` term, so catalogs don't share a key and no app behavior can key on it.
- **"Retired" in an occupation column** ("retired farmer" on a census) is recorded text of `occupation`. Nothing reads it as a status.

## The change

1. **Seed `retirement`** as an `event_type` term, label "Retirement", beside the others in `subjectvocab/registry.go`. Add it to `SeededEventTypeTerm` and the `L10n` term labels, and to the §3.4 list.
2. **Write the convention** in §3.4, in the words of the section above: a retirement is an event with the person in the `subject` role; the employer takes part when the record names one; a membership's `end_date` is separate and is not the retirement.
3. **Seeded for new catalogs only.** Through create-time Install ([`add-seeded-vocabulary`](../../.agents/skills/add-seeded-vocabulary/SKILL.md)); the PR ships a one-off script that adds the term to the dogfood project.

A catalog that already has an `origin=user` "Retirement" term keeps it beside the product term. Folding one into the other is not part of this change. If the dogfood project has one, the script decides with the user whether to re-point its events.

## Open questions

- **A suggestion for the membership's end.** When a researcher concludes a membership's `end_date` and the person has a retirement event with that employer taking part, the event's date could be offered as a suggestion, pinned as exhibit (see "Concluded values" in [`organizations-later.md`](organizations-later.md)). It's never filled in automatically.
- **How a membership ended.** Resigned, dismissed, discharged (a regiment), died in service. This is about the membership, not the person, and is separate from retirement. A term Property on `organization_membership` (an `end_reason` or similar) is the cheap option.
- **"Retired" as a status.** "Retired farmer" and "farmer" are different strings to `occupation`. Whether matching or the Person page should read "retired" as a qualifier, or offer to create a retirement event from it, is open. This touches the matching layers ([`matching-model.md`](../matching-model.md)) and is the last of these to do.

## Later candidates

Other GEDCOM individual events that §3.4 doesn't seed: graduation (`GRAD`), naturalization (`NATU`), ordination (`ORDN`), probate and will (`PROB`, `WILL`), and emigration and immigration (`EMIG` / `IMMI`, against the seeded `migration`). Each can be weighed the same way: is it a fact about the person, common in records, and something the app should key on? They are not part of the retirement change. Census stays out: a census is a household's `residence` event (§9.3).
