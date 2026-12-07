# Spike 17 — Organizations and households

**Done** (closed 2026-12-06). Organizations became a fourth Conclusion kind, households first: a researcher records memberships, an organization's events reach a member's Timeline, and households have their own block on the Person page. Every Conclusion handle can carry a research label. The household line ("Also in this household") was dropped. Live models: [`conclusion-layer-data-model.md`](../../../conclusion-layer-data-model.md) §9 and §6, [`seeded-vocabulary.md`](../../../seeded-vocabulary.md), [`matching-model.md`](../../../matching-model.md), [`macos-client-patterns.md`](../../../macos-client-patterns.md), [`promote-graph-alignment.md`](../../../promote-graph-alignment.md), the kit's [`README.md`](../../../../macos/App/DesignSystem/README.md), [`add-seeded-vocabulary`](../../../../.agents/skills/add-seeded-vocabulary/SKILL.md), [`add-searchable-kind`](../../../../.agents/skills/add-searchable-kind/SKILL.md), [`macos-client.mdc`](../../../../.cursor/rules/macos-client.mdc).

## Decisions

- **Kinds are data.** The engine has one declared kind list (`vocabkey.PrimaryKinds`); each layer that varies by kind reads one table keyed by kind, held to the list by a guard test. No layer switches on person, event and place.
- **Swift draws kinds from descriptors.** One descriptor per primary kind and per bridge kind carries its copy and wiring. A kind's colors are a `PVKindColorSet` keyed by type key; the engine sends no color, and an unknown type key draws neutral, never person.
- **The engine owns the title rule.** A handle is titled by its kind's title Property, else its research label, else its ref; each summary sends its title source, and Swift draws it.
- **Four kind colors are one set,** distinct in light and dark and under three color-vision deficiencies. The values are checked once when chosen; no test keeps them.
- **A bridge borrows its ends' colors.** Its card is neutral, and each spoke takes the ink of the card it leaves.
- **Organizations are a fourth kind,** with no structure yet; the model is `conclusion-layer-data-model.md` §9. The membership window is derived on read and the same for every type; type exceptions are registry entries, and no view checks a type.
- **A research label is one audited write for every kind,** edited from the Conclusion page header and offered at Promote on a row with neither its kind's title Property nor a label. The app says "research label".
- **A research label and a card label are separate inputs.** The Conclusion side titles an Event by recorded name, research label, generated title, then ref; the Evidence graph's order is unchanged.
- **Search ranks without word rarity;** BM25 is gone, and the order is `rankKey`'s (`add-searchable-kind`).
- **Seed changes reach new catalogs only,** each with a one-off script for the dogfood project. The `census` event type left the seed; `occupation` steers a job to a membership in the employer.

## Refused

A "passes to members" flag on event types. Census household roles. The household line: a household row listing the other members whose windows overlap (dropped by the user, 2026-12-07).

## Leftovers

| Item | Home |
| --- | --- |
| Search and delete impact titling an Event outside the rule | [`event-titles-review.md`](../../../ideas/event-titles-review.md) "Two builders" |
| A review of the whole event title rule | Already in [`event-titles-review.md`](../../../ideas/event-titles-review.md) |
| Organization structure, members on the Organization page, institutions, household entry shortcuts, entering Reconciliation Claims, life bounds, `place_type` and `address` | Already in [`organizations-later.md`](../../../ideas/organizations-later.md) |
| A long title cut off in a card footer | Already in [`evidence-entry-on-cards.md`](../../../ideas/evidence-entry-on-cards.md) |
| Timing tests that fail on one noisy sample | Already in [`performance-tests.md`](../../../ideas/performance-tests.md) |
| Dropped by the user: a 5,000-member organization over its Promote budget, ten times the map's Scale (2026-12-03); an alternate-name match line in search, searchable place types (2026-12-04) | Dropped (user, dates given) |
| Dropped: the failed-fields notice, moot once colors left the wire; composer-namespaced strings the graph reads; `BridgeKindDescriptor` naming the composer's `Piece`; a `TestCraftedLifeOwners` timeout under parallel load; code, comment and test nits | Not worth a PR; no behavior change (2026-12-07) |
