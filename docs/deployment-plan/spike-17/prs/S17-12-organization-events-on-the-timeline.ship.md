# Ship log — S17-12 Organization events on the Timeline

**Plan:** [`S17-12-organization-events-on-the-timeline.md`](S17-12-organization-events-on-the-timeline.md) · **Branch:** `s17-12-organization-events-on-the-timeline` · **PR:** #1176
**State:** ready

## Round 0 — implement
Head `3d0614594`. Implementer cut off during its own gate run (no PR, Step 8 docs commit not done, Swift never compiled); orchestrator stopped that run and gated the head itself. Report deviations:
1. T-5 compares 1 vs 100 events, not 1 vs 300: at 300 events `in.Nodes` loads 600 ids, two `sqlbatch.Size` (500) batches, 28 vs 34 loads. Loads grow per batch, not per event; the plan's AC-3.2 / Scale wording "equal at 300" cannot hold.
2. `main` is 0.73.1, not 0.73.0; bump still to 0.74.0.
3. `TestTimelineBudgets` fixture takes ~190 s to build; `persondetail` may near the 600 s package timeout.
4. T-10 is a new subtest of `TestListPersonEvents`.
5. The "via" spoken tail sits where the role tail goes, before age (AC-2.2).
T-2 (summary absent from the read) has no test. T-6 timings: cold 14.3 ms, warm 1.35 ms.

Orchestrator gate on `3d0614594`: PASS (go-test 331 s, go-verify 207 s, xcode-test 202 s). A second implementer finished round 0: T-2 has no test (only seam is `PersonsByIDs` returning no row for an existing person, which no catalog fixture reaches; zero-summary window covered by `TestMembershipWindow`), opened draft #1176, Step 8 docs commit `f8e88e79f`. The delta `3d0614594..f8e88e79f` is docs only; check-plan-docs passes on the plan. Head `f8e88e79f`, gate PASS.

## Round 1 — review
Reviewers: CON, MNT, UX, SEC+PRF (route-reviewers.py).

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-1 | CON | major | AC-3.2 reworded without the user; Scale (300 events) untested | Fix now → F-1; wording To user → answered | User, 2026-12-06: reword AC-3.2 to "equal within the same number of 500-id batches; never grows per event" and add a 300 vs 400 test |
| CON-2, UX-1 | CON, UX | minor | Back to a gone via link lands on the participants' "Show more" | Fix now → F-2 | verified: `anchorStop` falls through to `participantsMoreID` when the id is a via id not on the row; T-9 only covers `m2` (no hidden people) |
| UX-2 | UX | minor | Via link title cut to one line, no `.help` | Fix now → F-3 | verified: `PVTitleText(.rowLink)` defaults to `lineLimit 1`; Sources title passes `lineLimit: 2` and `.help` |
| CON-3 | CON | minor | T-7's 0-unit check compares `DatingWindow` with itself | Fix now → F-4 | verified: `order.go:113` sets `Days` from `DatingWindow(h.Dating, 0)` |
| MNT-1 | MNT | minor | Three in-row stop checks; `row(holdingCard:)` name now wrong | Fix now → F-5 | verified: the same `participants || via` clause in `anchorStop`, `isShown`, `row(holdingCard:)` |
| MNT-2 | MNT | minor | Fourth inline organization fixture | Fix now → F-6 (same-pass cleanup) | this PR adds two of the four `Text(…, "organization_name", …)` copies |
| MNT-3 | MNT | minor | `haveMe` and `me` from two reads | Fix now → F-7 | verified: `timeline.go` 71–80 and 171 |
| MNT outside → PRF | PRF | — | `persondetail` near the 600 s package timeout (190 s fixture) | Rejected | orchestrator gate on an idle Mac: `persondetail` 49.7 s (go-test.log); the 190 s was under a concurrent `go test` |
| SEC+PRF | — | — | No findings | — | — |

Nits (logged): `UX-3 · PersonTimelineContent.swift:431 · join several via titles with "and" (ListFormatter)` · `MNT-4 · timeline.go:163 · slices.Concat over the three-index append` · `MNT-5 · timeline.go:258-260 · comment why checking only the last org suffices` · `MNT-6 · compose.go:1239 · name DatingWindow in the comment` · `MNT-7 · order.go:110-113 · EventSpanAndAge places the dating twice`

### Fix plan 1

**F-1 — Prove AC-3.2 at Scale and reword it** (from CON-1)
Files: `core/database/persondetail/timeline_test.go`, the plan (AC-3.2, T-5, § Scale, Landed note).
Failing test first: in `TestPersonEventsQueryCount/organization events`, add `count(300)` vs `count(400)` and require them equal (both two `sqlbatch.Size` batches; 76 events pass in each).
Do: keep the 1 vs 100 check. Reword AC-3.2 (and T-5, the Scale line) to "the graph query count is equal for any number of organization events within the same number of `sqlbatch.Size` (500-id) batches; it never grows per event", noting "(user, 2026-12-06)". Replace the Landed note's "cannot hold" deviation with that answer.
Check: the test passes; scripts/check-pr.sh PASS.

**F-2 — Back to a gone via link has no stop** (from CON-2, UX-1)
Files: `macos/App/Features/Conclusions/PersonTimelineContent.swift`, `macos/ProvenenciaTests/PersonTimelineContentTests.swift`. Skill: `add-swift-test`.
Failing test first: `goneViaLinkHasNoStopOnARowWithHiddenPeople` (CON-2's test: `Data.largeEvent` at Regular, a via id for organization "gone" on row "big" → `nil`; today `"more.big"`).
Do: in `anchorStop`, return `nil` for a via id that is not on the row, before the participants fallback. Recognise a via id with a small static helper beside `viaID(eventId:organizationId:)`, so the `via.` prefix is written once.
Check: the test passes; T-9 still passes.

**F-3 — Via link title wraps and shows its full title on hover** (from UX-2)
Files: `macos/App/Features/Conclusions/PersonTimelineSection.swift` (`PersonTimelineVia`).
Do: as the Source title in `PersonSourcesSection.swift:392-396`: `PVTitleText(link.title, style: .rowLink, lineLimit: 2)` and `.help(link.title.text)` (use whatever plain-text accessor the Sources row uses).
Check: scripts/check-pr.sh PASS.

**F-4 — T-7 checks the 0-unit window against an independent value** (from CON-3)
Files: `core/database/conclusionsummaries/dating_test.go`.
Do: compare `DatingWindow(d, 0)` with `valuecompare.EndsWindow` built from `DateEnds(*Low)` first and `DateEnds(*High)` last, with the same open-side borrowing, over the table's cases plus ABT month and day dates. Drop the comparison against `EventSpanAndAge(...).Days`.
Check: `TestDatingWindow` passes.

**F-5 — One in-row stop check** (from MNT-1)
Files: `PersonTimelineContent.swift`, `PersonTimelineSection.swift:129`.
Do: add `Row.holdsStop(_ id: String) -> Bool` (participants or via) and use it in `anchorStop`, `isShown` and the renamed `row(holdingStop:)`; update its one caller. Do F-2 on top of it.
Check: Swift tests pass.

**F-6 — `Canon.Organization`** (from MNT-2; same-pass cleanup)
Files: `core/database/graphcache/graphcachetest/graphcachetest.go`, `core/database/persondetail/timeline_test.go` (`kinWorld.org`), `core/database/persondetail/affiliations_test.go` (`affWorld.org`), `api/ffi/handlers/person_detail_test.go:495-496`, `api/ffi/handlers/conclusion_detail_test.go:470`.
Do: add `Canon.Organization(name string) []byte` beside `Canon.Person`; move every site onto it.
Check: `rg -n '"organization_name"' --type go -g '*_test.go' core api` and `rg -n '"organization_name"' core/database/graphcache/graphcachetest` print only the helper's own line (plus any test that asserts on the key itself, not one that builds an organization); scripts/check-pr.sh PASS.

**F-7 — `haveMe` from the same read as `me`** (from MNT-3)
Files: `core/database/persondetail/timeline.go`.
Do: `haveMe := len(meRows) > 0` where `me` is set; drop the `summaries.Person(entityID)` lookup.
Check: the persondetail tests pass.

Calls made in review: F-3 takes the Sources title's two lines plus `.help` over unlimited wrapping.

## Round 1 — fix
Head `4421ddf64`. Gate PASS (orchestrator; Go results cached from the implementer's uncached run: go-test 306 s, go-verify 184 s). F-1 to F-7 done. F-1's 300 vs 400 test passed first time (proof of existing behavior); AC-3.2, T-5, Scale and the Landed note reworded (user, 2026-12-06). F-2's test was written after the change, not seen red; the trace was verified in triage. F-4 adds ABT month and day cases; a year outside the placeable range expects no 0-unit window. F-6 leaves only property lookups on `"organization_name"`.
Minors read by the orchestrator: CON-2/UX-1 Resolved (`isViaID` guard before the participants fallback), UX-2 Resolved (`lineLimit: 2`, `.help`), CON-3 Resolved (`writtenWindow` from `DateEnds`/`EndsWindow`), MNT-1 Resolved (`Row.holdsStop`, `row(holdingStop:)`), MNT-2 Resolved (`Canon.Organization`), MNT-3 Resolved.

## Round 2 — review
Reviewers: CON (CON-1 major). Scope `f8e88e79f...4421ddf64`.

CON-1 Resolved (verified by the reviewer, `TestPersonEventsQueryCount/organization` run: PASS). No new findings.

| ID | Lens | Severity | Title | Decision | Evidence / reason |
| --- | --- | --- | --- | --- | --- |
| CON-4 | CON | nit | Plan T-7 row still names `EventSpanAndAge(...).Days` | Fix now (stale text in a file this PR changes) | orchestrator, `8090cbc14` |
| CON-5 | CON | nit | Landed note keeps the rejected 190 s timing | Fix now (stale text) | orchestrator, `8090cbc14`: now 49.7 s package time |

## Result
Gate PASS at `4421ddf64` (`8090cbc14` changes plan text only; check-plan-docs PASS; `main` unmoved at `2823196b9`) · open: none · follow-ups: none · to user: CON-1 AC-3.2 wording (answered 2026-12-06)


## User round 1 — implementer + review
Batch: USR-1 – USR-3 (user, 2026-12-06). The user asked for a design brief first ([S17-D12](../design/archive/S17-D12-timeline-span-top-and-label-italic.md), board agreed 2026-12-06), then chose implementer + review.

| ID | Note | Decision |
| --- | --- | --- |
| USR-1 | A span event's row should sit at the top of its range, not lower down | Brief [S17-D12](../design/archive/S17-D12-timeline-span-top-and-label-italic.md) TS-1 – TS-3; board agreed 2026-12-06 |
| USR-2 | An event titled by its research label should be italic on the Timeline | S17-D12 TS-4: the display face (Newsreader) ships no italic, so the page header's label gains it too; board agreed 2026-12-06 |
| USR-3 | A via row should show the organization's other members at the time as people on the row, as a direct event shows its participants | S17-D12 TS-5; board agreed 2026-12-06 |

### Fix plan U1
Brief: [`S17-D12`](../design/archive/S17-D12-timeline-span-top-and-label-italic.md) is binding (TS-1 – TS-5, TS-W1; § 6 inventory; § 7 "For the builder"). Board: the Person board, file `Person Detail - Timeline`, frames `tv-1a`, `tv-2`, `tv-4`, `tv-5`. Load `add-swift-test`, `add-ui-component`.

**U-1 — A closed bar's tether at its top** (USR-1; TS-1 – TS-3)
Files: `macos/App/Features/Conclusions/PersonTimelineLifeline.swift` (`Mark.pointY`), `macos/ProvenenciaTests/PersonTimelineLifelineTests.swift`, `macos/ProvenenciaTests/PersonTimelinePlacementTests.swift`.
Failing test first: the closed-bar point check in `PersonTimelineLifelineTests` expects `from` (today the middle); a year-only bar's point is its `from`; a bar open at both ends stays at its middle; open start `to - inset`, open end `from + inset`.
Do: split `openStart == openEnd` into closed (`from`) and both-open (middle). Name the 8pt inset once (e.g. `openEndPointInset`); update `pointY`'s doc comment. Add the TS-3 test (two closed spans a year apart: the second row's top at or below the first's bottom, its anchor at the second bar's top). `PersonTimelinePlacementTests` read `pointY`; a failure there is a defect, not a value to update. The target check (`hit.contains(mark.pointY)`) must still pass.
Check: Swift tests pass.

**U-2 — Newsreader's italic** (USR-2; TS-4)
Files: `macos/App/Resources/Fonts/Newsreader-500-Italic.ttf` (new), `macos/App/DesignSystem/README.md` § Fonts, `macos/ProvenenciaTests/TextEmphasisRenderingTests.swift`.
Failing test first: the same string as `.label` and as `.name` draws differently at `.heading` and at `.display` (today identical); a `.name` with an emphasized run differs from the plain `.name` at `.heading`; `NSFontDescriptor` for family Newsreader, weight medium, italic trait resolves to the bundled italic face.
Do: fetch the static weight-500 italic from Google Fonts as README § Fonts says (not the variable font), named as the others are; correct the README's "regular only". Keep `PVTitleText` and `italicizingEmphasis` on `font.italic()`. Only if the tests stay red with the file registered: add `italic:` to `PVFont.display` / `nsDisplay`, and say so in the report.
Check: the tests pass.

**U-3 — A via row lists the organization's members** (USR-3; TS-5)
Files: `core/hops/hops.go` (`MembersOfOrganization = OrganizationsOfMember.Reverse()`), `core/database/persondetail/timeline.go` (`PersonEvents`, `orgEvents`), `core/database/persondetail/timeline_test.go`, `api/ffi/handlers/person_detail_test.go` if the wire changes (it should not: members are `EventParticipant`s with the membership role as their roles).
Failing test first: in `TestPersonEventsViaOrganization`, Mary (member as of 1911) sees the 1911 residence with John (Head) and Anne (Wife) as participants, each with the membership role; Mary is not among them; a member whose window misses the event is absent; a member who is also a direct participant appears once with their direct roles; a row via two organizations lists each member once; direct participants first, then members.
Do: for each organization on a via row, follow `MembersOfOrganization` once per organization (not per event), read the members' summaries in the existing `PersonsByIDs` load, compute each membership's window with `membershipWindow` (the one window function), and keep members whose window overlaps the event's days, as `orgEvents` tests the person. Use the membership's role term as the participant's roles (the role `Affiliations` reads). Keep canonical, person-typed members only, as participants are today.
Check: extend `TestPersonEventsQueryCount/organization events` with members (an organization with 1 vs 40 members: equal counts) so loads grow per organization and per `sqlbatch.Size` batch, never per event or member; `TestTimelineBudgets` still within budget; scripts/check-pr.sh PASS.

**U-4 — Docs**
Files: the plan's Landed note (one line per U-#), `docs/deployment-plan/spike-17/completed.md` if it lists S17-12's scope. Move the S17-D12 brief and its review log to `design/archive/` and its README row to Archived (as S17-D7's), with "Landed in S17-12 #1176".

### User round 1 — result
Head `82a63fa73`. Gate PASS (orchestrator; Go cached from the implementer's uncached run: go-test 313 s, go-verify 192 s). U-1 – U-4 done. U-1's tests were written after the change (not seen red). U-2: `aLabelInTheDisplayFaceDrawsItalic` passes without the font (tracking differs); the emphasized-run and descriptor tests failed without it. No `italic:` parameter was needed.

Review (quick lens):

| ID | Severity | Finding | Decision |
| --- | --- | --- | --- |
| QCK-1 | major | `addMember` scans the event's member list per member: O(members²) per event; the map's Scale (500 members × 300 events) is untested, the budget fixture's heavy organization has one member | To user (step 9): verified, `members.go` `addMember` linear scan inside the per-event member loop in `orgEvents` |
| QCK-2 | minor | Members' summaries read in a second `PersonsByIDs` (`orgMembers`) beside the existing load, against U-3's Do | To user (step 9): verified, `members.go:39` |

Nits (logged): `QCK-3 · timeline_test.go:416 · viaPeople's comment says "the one row"; eventsNamed has one caller`

## User round 2 — implementer + review
Batch: QCK-1, QCK-2, QCK-3 from user round 1's review. Path chosen by the user (2026-12-06): implementer + review.

### Fix plan U2

**V-1 — Members merge in linear time; Scale measured** (QCK-1)
Files: `core/database/persondetail/members.go` (`addMember`, `orgMembers`), `core/database/persondetail/timeline.go` (`orgEvents`), `core/database/persondetail/timeline_budget_test.go`.
Failing test first: add 500 members with no life dates (their windows reach every event) to the `heavy` organization in `TestTimelineBudgets`; keep its cold and warm budgets. Record the timings before and after the fix in the report.
Do: no per-member scan of an event's participants. Merge a person's memberships in one organization once, in `orgMembers` (one entry per person, roles collected, since a person's memberships in an organization do not depend on the event; an entry carries each membership's window so overlap is still tested per membership), and keep a per-event `map[string]int` from person id to position for the merge across organizations and with direct participants. Build the 500 members without one Canon transaction each if a batch helper exists or can be added beside `Canon.Organization` in `graphcachetest`; the fixture must not add minutes to the `persondetail` package (report its package time from the gate).
Check: `TestTimelineBudgets` within budget with the 500 members; `TestPersonEventsViaOrganization` and `TestPersonEventsQueryCount` pass.

**V-2 — One read of the members' summaries** (QCK-2)
Files: `members.go`, `timeline.go` (`PersonEvents`).
Do: the members' `PersonSummary` rows read in `orgMembers` reach `PersonEvents`, which does not read them again: either pass them out with the members and append them to the rows `NewSummaries` gets, or collect candidate members and filter after the single existing `PersonsByIDs`. Pick the one with fewer moving parts; say which in the report.
Check: `TestPersonEventsQueryCount/organization members` still equal at 1 vs 40 members, and its count does not rise.

**V-3 — Test comment** (QCK-3, nit)
Files: `timeline_test.go`. Fix `viaPeople`'s comment ("every row"), inline `eventsNamed` if it has one caller.

### User round 2 — result
Head `e75c7edd1`. Gate PASS (orchestrator; Go cached from the implementer's run). V-1 – V-3 done. V-1's 500-member fixture passed on the old code (not reproduced): warm 38.3 ms before the fix, 19.4 ms after (budget 50 ms); cold 61.3 → 42.5 ms. `persondetail` package 87.3 s in the implementer's gate (49.7 s before this round's fixture; inside the 600 s default). V-2 passes members' summaries out of `orgEvents`; the implementer flagged the ordering change below as a deviation.

Review (quick lens): QCK-1 Resolved, QCK-2 Resolved, QCK-3 Resolved.

| ID | Severity | Finding | Decision |
| --- | --- | --- | --- |
| QCK-4 | blocker | Same-role members on a via row now list in membership-link order, not Persons-list (name) order: `index` comes from `personRows` then `viaRows` appended | To user (step 9): verified by the reviewer's probe against base and head; the implementer's report names the same change |

## User round 3 — quick fix
Batch: QCK-4 (user, 2026-12-06). Path chosen by the user: quick fix.

| ID | Note | Decision |
| --- | --- | --- |
| QCK-4 | Members on a via row in filing order, not Persons-list order | Fixed in `1103bc8dc`: `conclusionsummaries.SortByPersonsList` (beside `personKeyer`) re-sorts the joined direct and member rows before they index participants. Test `TestPersonEventsViaOrganization/members of one role list in Persons-list order, not filing order` red on the old code, green after |

Gate PASS at `1103bc8dc`. (A first run failed go-vet: the new function first took the name of the test-only export `SortPersons`; renamed before the commit.)

## User round 4
Batch: USR-4, USR-5 (user, 2026-12-06). The user chose to fix both on this PR and to leave a review of the whole event title rule to [`docs/ideas/event-titles-review.md`](../../../ideas/event-titles-review.md), including a shorter Timeline title.

| ID | Note | Decision |
| --- | --- | --- |
| USR-4 | An event an organization takes part in reads "Residence at <place>"; it should be "Residence of <organization>" | To fix on this PR: organizations join the title rule after subject-role people |
| USR-5 | `EVT-GPJGK` reads "Unspecified residence": its surviving place (`PLC-J6E0D`) and its organization (`ORG-VA9FH`) have a research label and no name, and the title reads names only | To fix on this PR: an organization's or a place's part of a title is its kept name, else its research label (user, 2026-12-06: option A). A ref-only place is still skipped |

Path chosen by the user: implementer + review (2026-12-06). Calls made (listed in the idea file for the review): people before organizations; a label inside a composed title stays plain.

### Fix plan U4
Load `add-ffi-handler`, `add-localized-string`, `add-swift-test`.

**W-1 — Organizations in the title rule** (USR-4)
Files: `core/eventtitle/eventtitle.go`, its test; `api/proto/engine.proto` (`EventTitleRule`, `EventTitle`), regenerated Go and Swift (`scripts/generate-proto.sh`); `api/ffi/handlers/event_titles.go`; `macos/App/Platform/EventTitleDisplay.swift`, `GoStore.swift` mapping, `CatalogEventTitle`; `core/database/searchindex/handles.go` (its English per rule).
Failing test first: `eventtitle` table cases: one organization → `RuleOrganization`, two → `RuleOrganizationCouple`, three → `RuleOrganizations`; a subject person and an organization → `RuleSubject` (people first); an organization and a named place → the organization rule; a recorded name or research label still wins.
Do: `Parts.Organizations []string` (each organization's title text, in a stable order: the summary's participant link order; the graph's by organization ref). In `Choose`, after the subject rules and before the card label: one, two, more than two organizations, each rule its own `Rule` (`organization`, `organization_couple`, `organizations`), all `SourceName`. Proto: `EVENT_TITLE_RULE_ORGANIZATION = 9`, `_ORGANIZATION_COUPLE = 10`, `_ORGANIZATIONS = 11`, and `repeated string organizations = 10` on `EventTitle` (additive). Swift: the three rules fill the existing `ofOne`, `couple` and `etAl` templates with the organization strings (no new copy); `searchindex` spells them as it spells the subject rules.
Check: tests pass.

**W-2 — A label stands in for a name** (USR-5)
Files: `core/database/conclusionsummaries/events.go` (`eventTitle`, `FirstPlaceName`), `core/database/grapheventtitles/grapheventtitles.go` (`assemble`, the graph's place and organization parts), their tests.
Failing test first: summary: an event at one place with a research label and no name → `RuleTypeAtPlace` with the label; an event whose only participant is an organization with a label and no name → `RuleOrganization` with the label; a place with neither → skipped (`RuleType`). Graph: the same with a place card's and an organization card's card label (`subjects.label`) standing in for a missing toponym or `organization_name`. The dogfood case as a summary test: an organization (label only) taking part in a residence located at a labelled home inside a named town → "of" the organization.
Do: one helper per path that gives a place's or an organization's title text: its first kept name, else its research label (summary: `Entity.Label`; graph: the card label), else "". `FirstPlaceName` keeps its name-only meaning for its other readers if any (check `rg FirstPlaceName`); the title reads the new helper. The summary's organizations come from the event's organization participations (`hops.EventsOfOrganization` reversed, canonical organizations only, in link order) with their composed titles; read them with the event's other reads, not per event. The graph's from its organization participation edges (add an `EventOrganizations` beside `EvidenceGraph.EventPeople` if none exists, built where `EventPeople` is).
Check: tests pass; `TestPersonEventsQueryCount` and the Events list budget tests unchanged in count; scripts/check-pr.sh PASS.

**W-3 — Docs**
The plan's Landed note: one line for the round. If `docs/ideas/event-titles-review.md`'s rule table disagrees with what shipped (rule names, order), correct the table.

### User round 4 — result
Head `a51094804`. Gate PASS (orchestrator; Go cached from the implementer's uncached run, go-test 616 s for the step). W-1 – W-3 done; each failing test run red first. `FirstPlaceName` had no other reader and became `firstPlaceTitle`.

Review (quick lens; IDs prefixed R4 to keep them apart from earlier rounds):

| ID | Severity | Finding | Decision |
| --- | --- | --- | --- |
| R4-QCK-1 | minor | The summary's organizations are not filtered to canonical ones, against Fix plan U4's "canonical organizations only" | Plan line corrected, code stands: the summary keeps provisional participants on purpose (`TestEventParticipants` "a participant with no accepted member is listed") and subject people are not filtered either; the fix plan's wording was the orchestrator's, not a Decision |
| R4-QCK-2 | minor | The graph's labelled-vs-named place test asserts only "not empty"; no summary case for a labelled place before a named one | Quick fix (user round 5) |

Nits (logged): `R4-QCK-3 · compose.go:1058 · organization ids in personIDs; rename` · `R4-QCK-4 · eventtitle.go:127 · Choose doc line wording` · `R4-QCK-5 · grapheventtitles.go:2-5 · rewrap the package comment`

## User round 5 — quick fix
Batch: R4-QCK-2 and the R4 nits (user, 2026-12-06). Path chosen by the user: quick fix.

| ID | Note | Decision |
| --- | --- | --- |
| R4-QCK-2 | Pin which place titles an event at a labelled and a named place | Fixed in `5f3465c0b`: the graph test asserts the place the ref order gives; a summary case through `FirstPlaceTitle` (test export) shows a labelled place before a named one titles the event, and a name beats its own label. Test-only: no behavior to see red |
| R4-QCK-3 – 5 | Nits | Fixed in `79fba9aba`: `neighborIDs`, the `Choose` doc line, the package comment rewrapped |

Gate PASS at `79fba9aba` (uncached: go-test 348 s, go-verify 213 s).

## User round 6
Batch: USR-6 (user, 2026-12-06).

| ID | Note | Decision |
| --- | --- | --- |
| USR-6 | When the person took part in an event directly and one of their organizations took part in it too, the row hides the organization ("own row wins"). Common when one source records a household's residence and another records the person's own, promoted into one event | User, 2026-12-06: combine them. One row: the person's own role badges, the via link per organization, direct participants then the organization's members at the time (each person once, a direct participant keeps their direct role), spoken "…, as Subject, via the Smith household". The row shows whatever the window says; the window still picks which other members are listed. Reverses the plan's "own row wins"; composes pieces the S17-D7 and S17-D12 boards already draw, so no new brief |

Path chosen by the user: implementer + review (2026-12-06).

### Fix plan U6
Load `add-swift-test`, `add-localized-string`.

**X-1 — An own event an organization reaches carries the via mark and the members** (USR-6)
Files: `core/database/persondetail/timeline.go` (`orgEvents`, `PersonEvents`), `core/database/persondetail/timeline_test.go`; the FFI handler test only if the wire changes (it should not: `PersonEvent.via` and participants already exist).
Failing test first, in `TestPersonEventsViaOrganization`: Mary took part in R1911 directly as subject and is a member of H as of 1911, H took part in R1911 → one R1911 row with Mary's roles (`subject`), `Via` = [H], and H's other members after the direct participants, each person once (a member who is also a direct participant keeps the direct role). An own event whose organization's window does not reach it (Mary left H in 1920; R1930 own and H's) → her own row, no via, no members. An own event no organization took part in → unchanged. Replace the old "own row wins" assertions; do not keep both.
Do: `orgEvents` stops skipping own events. It tests them by the same window rule; an own event that passes gains the organizations in `via` and the members in `people`, but is not added to the returned event ids (it is already read). `PersonEvents` keeps the person's roles from the direct participation and merges members as it does for via rows (direct first, each person once). Update the `orgEvents` and `PersonEvent` doc comments ("own row wins" goes).
Check: `TestPersonEventsQueryCount` counts unchanged; `TestTimelineBudgets` within budget.

**X-2 — A row draws its role badges and its via links together** (USR-6)
Files: `macos/App/Features/Conclusions/PersonTimelineContent.swift`, `PersonTimelineSection.swift`, `macos/ProvenenciaTests/PersonTimelineContentTests.swift`, preview data.
Failing test first: a `CatalogPersonEvent` with roles and `via` builds a row with both `roles` and `via`, and its spoken label reads "…, as Subject, via the Smith household" (roles tail, then via tail, then age, as today's order puts each). Change `viaRowHasLinksAndNoRoles` to assert what the data sends, not that roles are absent.
Do: remove any rule that hides roles when `via` is non-empty (or via when roles are), in content and view. The date and place line keeps the role badges before the date as on any direct row; the via links stay on their own line under it (S17-D7 TV-1). Add a preview row with both.
Check: Swift tests pass.

**X-3 — Docs**
The plan's Landed note: the "own row wins" rule is replaced by the combined row (user, 2026-12-06), one line. `docs/deployment-plan/spike-17/organizations.md` § The membership window: if it states "own row wins", correct it.

### User round 6 — result
Implementer: X-1..X-3 done at `7bcea047e`. The Go failing test was red first. Swift needed no product change: no rule hid roles on a via row. The work is a test (`ownEventViaOrganizationKeepsRolesAndLinks`) and the preview row `m4`. Gate on `7bcea047e`: PASS (run by the orchestrator).

Quick-lens review: clean, one minor, one nit. Taken to the user.

| ID | Sev | Finding | Decision |
| --- | --- | --- | --- |
| R6-QCK-1 | minor | The plan's AC-1.4 Then, D-7 and the `orgEvents` sketch still state "own row wins"; the subtests named AC-1.4 assert the combined row | To user |

Nits: R6-QCK-2 · `timeline.go` `orgEvents` and `PersonEvents` doc comments have one over-long line each; rewrap.

## User round 7 — quick fix
Path chosen by the user: quick fix (2026-12-06), for R6-QCK-1 and R6-QCK-2.
- R6-QCK-1 → `9723d4e29`: the plan's AC-1.4 Then, the D-7 row (marked replaced), the scope line, the `orgEvents` sketch and T-10 now describe the combined row. The proto `via` comment no longer says "empty on the person's own row"; it is regenerated (comment-only diff).
- R6-QCK-2 → `21529b405`: rewrapped the `PersonEvents` and `orgEvents` doc comments.
Gate: PASS.

## Cost
Plan: 4,785 words (check-plan-docs info line).

| Round | Agent | Model | Tokens |
| --- | --- | --- | --- |
| 0 | implementer (cut off) | sonnet | 247k |
| 0 | implementer (finish) | sonnet | 92k |
| 1 | CON | opus | 116k |
| 1 | MNT | opus | 85k |
| 1 | UX | opus | 65k |
| 1 | SEC+PRF | opus | 71k |
| 1 | implementer (fix) | sonnet | 100k |
| 2 | CON | opus | 36k |
| U1 | S17-D12 review r1 MNT / EXE | opus / sonnet | 52k / 40k |
| U1 | S17-D12 review r2 MNT / EXE | opus / sonnet | 42k / 58k |
| U1 | implementer | sonnet | 152k |
| U1 | quick-lens reviewer | opus | 73k |
| U2 | implementer | sonnet | 92k |
| U2 | quick-lens reviewer | opus | 53k+ |
| U3 | orchestrator (quick fix) | — | — |
| U4 | implementer | sonnet | 169k |
| U4 | quick-lens reviewer | opus | — |
| U5 | orchestrator (quick fix) | — | — |
| U6 | implementer | sonnet | 107k |
| U6 | quick-lens reviewer | opus | 42k |
| U7 | orchestrator (quick fix) | — | — |
| | **Total** | | **1,762k** |
