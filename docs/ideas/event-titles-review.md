# Event titles review

**Status:** idea only, not on the roadmap. Raised by the user on 2026-12-06, during S17-12's manual check ([#1176](https://github.com/Jake-Robins-Studios/provenencia/pull/1176)): the event title rule has grown one case at a time, and its permutations are now hard to hold in mind. S17-12 added two more cases (below) to fix what the dogfood project showed; this review looks at the whole rule after it.

**Landed in part** (2026-12-07): Spike 20's [S20-14](../deployment-plan/spike-20/deployment-plan.md#s20-14--an-events-title-has-one-builder-and-one-count-rule) took the builder question at the end of [Questions for the review](#questions-for-the-review): one builder for the graph and the summary, one count rule for people and organizations, and one Go rendering of the text search matches. It landed with one change of words: an event's organizations read in name order (user, 2026-12-11). The other questions stay here.

## The rule as S17-12 leaves it

`core/eventtitle` `Choose`, first match wins:

| # | When | Title |
| --- | --- | --- |
| 1 | A recorded event name | "The Great Fire of 1849" |
| 2 | A research label on the event | *its label* (italic) |
| 3 – 5 | One, two, or three or more people in the **subject** role | "Residence of John Smith"; "… of A and B"; "… of A et al." |
| new | One, two, or more organizations taking part (S17-12, USR-4) | "Residence of Don and Patti Robins" |
| 6 | A card label (graph cards only) | *the card label* |
| 7 | A place with a kept name, else its research label (S17-12, USR-5) | "Residence at La Paz" |
| 8 | A type | "Unspecified residence" |
| 9 | Nothing | the ref |

An organization's or a place's part of the title is its kept name, else its research label (USR-5). Nested places fold to the most specific one first, so a home inside La Paz titles the event, not La Paz.

## Questions for the review

- **One rule or several.** Is the title on the Timeline the same as on the Event page, in search, in menus and on graph cards? The Timeline sits beside the person, so "Residence of Don and Patti Robins" or "Residence at Home of Don Robins and Patricia Chavez" repeats what the row already shows. A shorter Timeline title (the type, the place, or "Residence, La Paz") may read better there, while the Event page and search keep the full title that names the record on its own (user, 2026-12-06).
- **Wordy names.** Households and places are often named by researchers with long labels. How long can a title part be before it is cut, and where?
- **Roles.** Only the subject role counts. Should a head of household, a witness or an informant ever title an event when no subject is recorded?
- **People and organizations together.** S17-12 puts people before organizations. Is that right for every event type (a regiment's battle with one named soldier)?
- **Labels in a composed title.** A label alone is italic; a label inside "Residence of …" is plain. Should that part be italic?
- **Place depth.** A place with neither a name nor a label (a ref only) is skipped, and the title falls to "Unspecified". Should the title climb to a named place above it instead?
- **Participant order.** An event's organizations read in name order since S20-14 (user, 2026-12-11), so "A and B" reads the same on the card and the record whatever the refs are. People keep the layer's order: should they be ordered too?
- **Two readers outside the rule.** The builders are one since S20-14: the graph and the summary fill `eventtitle.Facts`, and `eventtitle.MatchText` is the one English rendering, for search. `core/database/searchindex/handles.go` still puts a ref-titled Event's full ref in the hit's title (through `eventtitle.MatchText`'s `default` branch), where every other kind leaves it empty for `DisplayTitle`. `core/database/deleteimpact/projectors.go` `projectCanonicalEntity` titles every handle by its research label, else its ref, so the location title of an unlabelled Event is its ref, not its generated title, and a named but unlabelled Person's is its ref too; Swift's delete-impact lines draw the summary instead (`PVDeleteImpact`). Can one template set serve all of them? (S17-19 review for the two readers.)

- **Event card dates by key across origins.** `grapheventtitles.fromStored` reads an Event card's dates (`date`, `start_date`, `end_date`, `as_of`) by Property key whatever the origin, so a researcher's own Property labelled "Date" dates a card. S20-37Q made the card's naming Properties count only with the `provenencia` origin (user, 2026-12-16, for titles only); whether the dates follow is open.

## Cases from the dogfood project

- `EVT-GPJGK`, a residence whose only participant is an organization (`ORG-VA9FH`, label "Don and Patti Robins", no name), at two places: La Paz (`PLC-77A38`, named) and a home inside it (`PLC-J6E0D`, label only). Before S17-12 it read "Unspecified residence".
