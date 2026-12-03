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

- **One place to change.** Move the `RuleLabel` case in `eventtitle.Choose` up to second, after `RuleRecordedName`. Every surface that titles an Event reads `Choose` through `CatalogEventTitle` and `EventTitleDisplay`, so they all change at once: the Events list, the Event page header, Promote, the provenance sheet, bridge edge summaries, the Person timeline and search. The Swift side has no order of its own to change.
- **Title source.** `Rule.TitleSource()` already maps `RuleLabel` to `SourceLabel`, so the label is still drawn in italic, as on other kinds.
- **Long-term shape (per the generic-infrastructure preference).** Not one moved `case`: put the rule in `conclusiontitle` as "name, else label, else the kind's generated fallback, else ref". The kind registry that already declares each kind's title Property (S17-16) could also declare an optional generated fallback. Events would declare the matrix. A later kind with a generated title (a household from its members, say) then slots in without a new branch. This is worth weighing against the one-line move when it is planned.
- **List order.** `conclusionsummaries/order.go` sorts by title source. Check that an Event titled by its label sorts with other label-titled rows, and that the Events list still sorts the way the user expects.
- **Search.** `searchindex/handles.go` (`matchText`, the `RuleLabel` case near line 414) adds the label as a secondary line when it is not the title. With the label as title, the generated title may be worth indexing as a secondary line instead, so "Birth of James Smith" still finds a labelled Event.
- **Tests.** `core/eventtitle/eventtitle_test.go` holds the matrix's order; `EventTitleDisplayTests`, `EventDetailTests` and the summaries tests will need updated expectations.

## Open questions

- **Evidence graph cards.** `grapheventtitles` also calls `eventtitle.Choose`, with the Source-graph **subject's** label (`subjects.label`), not the Conclusion label. Those labels are kept apart on purpose ([`working-labels.md`](../deployment-plan/spike-17/working-labels.md), decided 2026-11-28). Should a graph card also put its subject label before its subjects? If not, the graph path needs its own order, or `Choose` needs a parameter, and two orders is what the shared rule was meant to avoid.
- **Show the generated title too?** With the label as title, should the Event page header show the generated title as a subtitle ("Birth of James Smith"), so the researcher still sees who it is about?
- **Promote's label prompt (S17-15).** It shows when a handle would be titled by its ref. For Events with subjects that never happens, so the prompt is unchanged. Confirm that this is still right.
