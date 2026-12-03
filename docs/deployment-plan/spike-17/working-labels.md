# Working labels on Conclusion handles

**Status:** design for Spike 17. PR order is in the [map](deployment-plan.md). This was `docs/ideas/handle-labels.md` (2026-11-28). The user widened it on 2026-12-01: every kind gets the label, not only Persons and Places. Households need it most, since a household is rarely named in a record.

## The problem

Some Persons, Places and households have no recorded name. The researcher still needs to call them something, to find them again and to recognise them on a list: "Mother of James", "the Smith homestead", "the Smith household". That name isn't evidence, so it can't be a Property value. A value is an Observation, and an Observation needs a Citation; a made-up name stored that way would look like a record said it.

## What exists

The slot exists already: **`canonical_entities.label`** on a Conclusion handle, "an optional researcher working identifier" that "is not a genealogical name and must not substitute for NameValue Observations" ([`conclusion-layer-data-model.md`](../../conclusion-layer-data-model.md) §6). It is already read:

- **Titles.** Every kind's title is its recorded name, else the label in italic, else the ref (`PVTitleSource`). The engine chooses the source in `core/conclusiontitle` (each summary row's `TitleSource()`, sent as `title_source`; list order and search read it too); `ConclusionSummaryDisplay` in `macos/App/Platform/` draws it, and `PersonTitleDisplay`, `PlaceTitleDisplay` and `EventTitleDisplay` format each kind's name. The Organization title added in Spike 17 follows the same rule.
- **Sort.** A nameless Person sorts by it (`personSortKey`).
- **Search.** The omnibar indexes it (`core/database/searchindex/handles.go`).

**Not the Source-graph subject's label.** `subjects.label` is a handle for a card on one Evidence graph. It never reaches the Conclusion layer, and nothing here connects the two (user, 2026-11-28).

## What's missing

The page editor shipped in S17-14: `canonicalentities.SetLabel`, the `SetResearchLabel` RPC and the dialog opened from the Conclusion page header. Promote's prompt is S17-15. What is still missing:

- Both mint sites pass no label to `CreateInput.Label` (`core/database/promote/promote.go`, `core/database/identityclaims/bridgefile.go`).
- Promote has no field that sets one.

A handle with no recorded name is titled by its ref.

## Shape

1. **Edit the label on every Conclusion page.** There is one audited update in `canonicalentities` and one FFI handler, the same for every kind. The page header has an editable label. The graph cache and the search index already read the column, so the write's effects must reach both ([`catalog-caches.md`](../../catalog-caches.md)). Because the shared page shell holds the editor, the Person, Event, Place and Organization pages all get it.
2. **Prompt for a label on the Promote page.** When a row would leave its handle titled by its ref, the row shows an inline field: "This place has no toponym. Add a working label?" The field starts empty, and an empty field promotes as today. The label rides in the Promote batch and is written with **Done**, in the same revision as the Identity Claims. Cancel or a stale-catalog refusal writes no label.

## One rule, not one per kind

The prompt's condition is "this handle's title would fall back to its ref", which is the title rule itself: name, else label, else ref. It is not a check for `name` on persons and `toponym` on places. The engine owns that rule (S17-16): its kind registry names each kind's title Property, and it flags a Promote row titled by its ref (S17-15), so a new kind gets the prompt without a new branch. The copy names the missing thing per kind ("no name", "no toponym", "no organization name"), so each kind's title Property needs a label to show.

## Decided

1. **Merge chooses the label.** When handle merge is built, it has a control for which label survives (user, 2026-11-28).
2. **Subject labels stay separate,** as above (user, 2026-11-28).
3. **No dismiss.** The Promote prompt stays on the row; an empty field declines it (user, 2026-11-28).
4. **Every kind.** One write and one editor serve all kinds (user, 2026-12-01).

## For the design briefs

The page has to make clear that the title is the researcher's label, not a name a record gave. Italic already does this on lists. The briefs ask the designer how the page header, the editor and the Promote prompt show it. Copy goes through [`add-localized-string`](../../../.agents/skills/add-localized-string/SKILL.md).
