# Event titles: the research label before the generated title

**Status:** idea only — not roadmapped. Raised by the user on 2026-12-03.

## The problem

An Event with subjects never shows its research label. The naming matrix (`core/eventtitle.Choose`) tries its rules in this order:

1. recorded name (`event_name`): "The Great Fire of 1849"
2. one subject: "Birth of James Smith"
3. two subjects: "Marriage of James Smith and Mary Jones"
4. three or more subjects: "Census of James Smith et al."
5. **research label**
6. type at place: "Baptism at St Mary's"
7. type: "Unspecified baptism"
8. ref

So the label only titles an Event that has no recorded name and no subjects. Once the label editor shipped (S17-14), a researcher who gives an Event a label expects to see it. Today it only appears as a secondary line in search.

## What the user wants

1. Recorded name from the research (`event_name`)
2. Research label
3. The generated title (subjects, then type at place, then type)
4. Ref

Every other kind already does this: name, then label, then ref (`core/conclusiontitle.Choose`). Events are the odd one out because the matrix's generated titles count as "name". With this change, an Event follows the shared rule, and the generated title becomes a fallback that sits between the label and the ref.

## Shape

- **One shared rule.** Move the `RuleLabel` case in `eventtitle.Choose` up to second, after `RuleRecordedName`. Every surface that titles an Event reads `Choose`: the Conclusion side through `conclusionsummaries/events.go` (`eventTitle`) and the Evidence graph through `grapheventtitles`. The Swift side draws the plan through `EventTitleDisplay` and has no order of its own to change.
- **Title source.** `Rule.TitleSource()` already maps `RuleLabel` to `SourceLabel`, so the label is still drawn in italic, as on other kinds.
- **Long-term shape (per the generic-infrastructure preference).** Not one moved `case`: put the rule in `conclusiontitle` as "name, else label, else the kind's generated fallback, else ref". The kind registry that already declares each kind's title Property (S17-16) could also declare an optional generated fallback. Events would declare the matrix. A later kind with a generated title (a household from its members, say) then slots in without a new branch. This is worth weighing against the one-line move when it is planned.
- **List order.** `conclusionsummaries/order.go` sorts by title source. Check that an Event titled by its label sorts with other label-titled rows, and that the Events list still sorts the way the user expects.
- **Search.** `searchindex/handles.go` (`matchText`, the `RuleLabel` case near line 414) adds the label as a secondary line when it is not the title. No change: the generated title is not indexed as a secondary line (user, 2026-12-03).
- **Tests.** `core/eventtitle/eventtitle_test.go` holds the matrix's order; `EventTitleDisplayTests`, `EventDetailTests` and the summaries tests will need updated expectations.

## Decided

- **One rule for both layers** (user, 2026-12-03). The Evidence graph reads the same `eventtitle.Choose`. A research label belongs to a Conclusion handle, and the graph has no Conclusion handle, so on the graph the label step has nothing to read and is skipped: recorded name, generated title, ref.
- **Promote titles an Event the same way:** label first, the generated title second (user, 2026-12-03). Promote's anchor rows read the Event summary through `EventTitleDisplay`, so they follow the rule with no change of their own.
- **No subtitle.** The Event page does not show the generated title under a label title (user, 2026-12-03).
- **No search change** (user, 2026-12-03).

## Open questions

- **The graph card's own label.** `grapheventtitles` passes the Source-graph subject's label (`subjects.label`) as `Parts.Label` today. It is not a research label ([`working-labels.md`](../deployment-plan/spike-17/working-labels.md) keeps the two apart), but it fills the same slot. So once the rule moves the label up, an Event card with a card label would show that label before its subjects. To skip the step as decided, `grapheventtitles` stops passing it. Then a card with no recorded name and no subjects, titled today by its card label, falls to type at place, type or ref. Decide whether the card label should keep a place lower down the order or be dropped from card titles.
