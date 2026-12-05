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

The page editor shipped in S17-14: `canonicalentities.SetLabel`, the `SetResearchLabel` RPC and the dialog opened from the Conclusion page header. Promote's mint passes the label and the field shipped in S17-15. What is still missing:

- The bridge mint in `core/database/identityclaims/bridgefile.go` passes no label to `CreateInput.Label`; bridges are not rows, so it stays label-less.

A handle with no recorded name is titled by its ref.

## Shape

1. **Edit the label on every Conclusion page.** There is one audited update in `canonicalentities` and one FFI handler, the same for every kind. The page header has an editable label. The graph cache and the search index already read the column, so the write's effects must reach both ([`catalog-caches.md`](../../catalog-caches.md)). Because the shared page shell holds the editor, the Person, Event, Place and Organization pages all get it.
2. **Prompt for a label on the Promote page.** When a row would leave its handle with no name and no label, the row shows an inline field: "This place has no toponym. Add a working label?" The field starts empty, and an empty field promotes as today. The label rides in the Promote batch and is written with **Done**, in the same revision as the Identity Claims. Cancel or a stale-catalog refusal writes no label.

## One rule, not one per kind

The prompt's condition is "this handle has neither its kind's title Property nor a research label". It is not a check for `name` on persons and `toponym` on places: the engine's kind registry names each kind's title Property (S17-16), and the engine flags each Promote row whose handle has neither (S17-15), so a new kind gets the prompt without a new branch. For a person, place or organization this is the same as "titled by its ref". An Event's title Property is `event_name`: a title composed from its type, people or place does not hide the prompt (user, 2026-12-05). The copy names the missing thing per kind ("no name", "no toponym", "no organization name"), so each kind's title Property needs a label to show.

## Decided

1. **Merge chooses the label.** When handle merge is built, it has a control for which label survives (user, 2026-11-28).
2. **Subject labels stay separate,** as above (user, 2026-11-28).
3. **No dismiss.** The Promote prompt stays on the row; an empty field declines it (user, 2026-11-28).
4. **Every kind.** One write and one editor serve all kinds (user, 2026-12-01).

## Event titles: the label before the generated title

Pulled in from `docs/ideas/event-title-label-priority.md` (user, 2026-12-03; decided 2026-12-04). Built in S17-19 (#1153).

**The problem.** Every kind's title is name, else label, else ref (`core/conclusiontitle.Choose`). Events are the odd one out. Their naming matrix (`core/eventtitle.Choose`) counts its generated titles as "name", so it tries the label fifth:

1. recorded name (`event_name`): "The Great Fire of 1849"
2. one subject: "Birth of James Smith"
3. two subjects: "Marriage of James Smith and Mary Jones"
4. three or more subjects: "Census of James Smith et al."
5. label
6. type at place: "Baptism at St Mary's"
7. type: "Unspecified baptism"
8. ref

So a research label titles an Event only when it has no recorded name and no subjects. A researcher who labels an Event on its page (S17-14) expects to see the label.

**Two labels, two inputs.** Both callers of `eventtitle.Choose` fill the one `Parts.Label` today, with different data:

- `conclusionsummaries/events.go` (`eventTitle`) passes the research label, `canonical_entities.label`.
- `grapheventtitles` passes the Evidence graph card's label, `subjects.label`.

These are separate pieces of data ([above](#the-problem): the card label never reaches the Conclusion layer). They become separate inputs to the one rule, and each layer passes only its own:

- **Conclusion side** (the Event page, the Events list, Promote's rows, search, delete impact, anything reading the Event summary): recorded name, **research label**, generated title (subjects, then type at place, then type), ref. A card label is never read. This is the shared name-label-ref rule, with the generated title as a fallback between label and ref.
- **Evidence graph:** unchanged. Recorded name, subjects, **card label**, type at place, type, ref. A research label is never read.

One function serves every surface; it works the same wherever it is called because each caller fills only the input that belongs to its layer.

**What stays.**

- The research label is drawn in italic, as on other kinds (`Rule.TitleSource()` maps the label rule to `SourceLabel`).
- **No subtitle.** The Event page does not show the generated title under a label title.
- **No search change.** `searchindex/handles.go` adds the label as a secondary line when it is not the title; the generated title is not indexed as a secondary line.
- **List order.** The Events list sorts by date, then ref (`eventKeyOf`), not by title, so it does not move.
- **Promote** titles an Event as the Conclusion side does, through the Event summary (`EventTitleDisplay`). Its label prompt reads the title Property, not the generated title (S17-15, user 2026-12-05): an Event with no `event_name` and no research label gets the prompt even when its type, people or place compose a title.

## For the design briefs

The page has to make clear that the title is the researcher's label, not a name a record gave. Italic already does this on lists. The briefs ask the designer how the page header, the editor and the Promote prompt show it. Copy goes through [`add-localized-string`](../../../.agents/skills/add-localized-string/SKILL.md).
