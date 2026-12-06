# S17-12 — Organization events on the Timeline

**Status:** Landed in [#1176](https://github.com/Jake-Robins-Studios/provenencia/pull/1176) (2026-12-06)
**Spike / slice:** Spike 17 · Slice 5 — Organizations on the Person page
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S17-D7](../design/archive/S17-D7-timeline-via-organization.md), board agreed 2026-12-06
**Board:** the Person board [N9V52ewQjxeNvh3Az3YkXQ](https://claude.ai/artifact/N9V52ewQjxeNvh3Az3YkXQ), file `Person Detail - Timeline`, frames `tv-1a`, `tv-1b`, `tv-2`, `tv-3` (link states), agreed 2026-12-06; the implementer runs locally and opens it (user, 2026-12-06)
**Depends on:** S17-11 (landed [#1167](https://github.com/Jake-Robins-Studios/provenencia/pull/1167)), S17-D7 (board agreed 2026-12-06)
**Blocks:** S17-13
**Branch:** `s17-12-organization-events-on-the-timeline`
**Version bump:** minor — new researcher-facing rows on the Timeline and an additive proto field ([`docs/versioning.md`](../../../versioning.md)); `main` is 0.73.0 at planning; STEP-9 bumps it to 0.74.0
**Skills to load:** [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md), [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md), [`add-workspace-location`](../../../../.agents/skills/add-workspace-location/SKILL.md) (Back to the via link)
**Rules that bind:** `.cursor/rules/go-tests.mdc`
**Context:** [organizations.md § The membership window](../organizations.md#the-membership-window); working rules "An organization's event reaches a member's Timeline through the membership window" (binds this PR), "Every organization obeys the simple rule; households are a registry exception" (no type is named), "Organization is a fourth primary kind, and kinds are data"; [`structured-date-model.md`](../../../structured-date-model.md) on dating
**Planned:** 2026-12-06 against `main` @ `fab6a61`
**Review:** [`S17-12-organization-events-on-the-timeline.review.md`](S17-12-organization-events-on-the-timeline.review.md) — Fits / Ready after round-2 fixes; 2 rounds

### Implementer — read this first

1. **This file is the whole task.** Read it top to bottom before you change code. Then read every file under **Current state** and load every skill under **Skills to load**.
2. **Check the base.** Compare `main` with the **Planned** commit. If a file under **Current state** has changed so a row is no longer true, stop and report which rows.
3. **Decisions are made.** Do not reopen a **Decision** or a **Scope** line, and do not swap in a design you like better. If one cannot work, stop: say which ID it is, what you found (path, line, output), and what you would need. Do not improvise around it.
4. **Do only In.** Out stays out, even when it is one line away. Do not refactor, rename, or tidy code the plan does not name.
5. **Work the Steps in order.** Run each step's check before you start the next. A failing check is fixed in that step.
6. **Hit a Stop condition → stop.** Report it. Do not work around it.
7. **Done is the Definition of done.** Report each box with its evidence: the command and its result, the test name, or the manual check you ran.
8. **Docs-only lines in the DoD are part of the PR.** Do not skip them.

---

## Landed

- AC-3.2 was reworded (user, 2026-12-06): at 300 events `in.Nodes` loads 600 ids in two `sqlbatch.Size` (500) batches, 28 loads against 34 for one event, so the count is equal within the same number of batches. T-5 compares 1 vs 100 events (one batch) and 300 vs 400 events (two batches).
- `main` was 0.73.1 at implementation, not 0.73.0; the bump is to 0.74.0 as planned.
- The whole `persondetail` package, `TestTimelineBudgets` included, ran in 49.7 s in the gate on an idle Mac; an earlier 190 s fixture time was measured beside a second `go test`.
- T-10 is a subtest of `TestListPersonEvents`.
- User round 6: the "own row wins" rule (D-7) is replaced by the combined row (user, 2026-12-06): an own event an organization's membership window reaches keeps the person's roles and also carries `Via` and the members.
- The "via" spoken tail sits where the role tail goes, before age (AC-2.2).
- T-2's "person's summary absent from the read" has no test of its own: a person always has a summary row. `TestMembershipWindow` covers the zero summary ("undated, no life", "start before, no birth"). T-6 measured cold 14.3 ms, warm 1.35 ms.
- User round 1 (brief S17-D12, archived): U-1 a closed bar's tether leaves its top (`Mark.pointY`; `openEndPointInset` names the 8pt). U-2 the static Newsreader 500 italic is bundled; `font.italic()` resolves to it with no `italic:` parameter on `PVFont.display`. U-3 a via row lists the organization's other members whose membership window overlaps the event, with the membership role, after the direct participants (`orgMembers`, `hops.MembersOfOrganization`). U-4 the brief and its review log are archived.
- User round 4: an event an organization takes part in titles "of <organization>" (`eventtitle` `RuleOrganization`, `RuleOrganizationCouple`, `RuleOrganizations`, after the subject persons; `Parts.Organizations`; wire rules 9 – 11 and `EventTitle.organizations`; the existing `ofOne`, `couple` and `etAl` templates), and an organization's or a place's part of a title is its kept name, else its research label (card label on the graph). The graph reads organizations from a new `EvidenceGraph.EventOrganizations`; the summary from `EventSummary.Organizations`. `FirstPlaceName` (no other reader) became the unexported `firstPlaceTitle`.

## 1. Objective

A researcher who records a household's residence, a regiment's battles or a congregation's events once, on the organization, sees each on the Timeline of every member who belonged at the time. The Person Timeline gains rows for events the person's organizations took part in, filtered by the membership window, each marked "via" the organization with a link to its page. Bar outcome 5.

**Why now.** It is bar outcome 5, and S17-13's household line reuses this PR's window function.

**What stays.** The Timeline's row anatomy, order rules, lifeline, markers and folds. A person with no membership, or whose organizations have no events, sees the Timeline as today. One RPC, one query key.

## 2. User stories

**US-1.** As a researcher, when a person belonged to an organization, I see the organization's events from their membership window on their Timeline, so that I read their life with its households and service.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | Mary, born 1905, is a `member` of household H `as_of` 1911. H takes part in residences R1901 (`as_of` 1901) and R1911 (`as_of` 1911) | Mary's Timeline has R1911, via H; no R1901 |
| AC-1.2 | John, born 1895, died 1970, is a member of the Air Force with no dates. The Air Force takes part in WWI (1914–1918), WWII (1939–1945) and E1990 (1990) | WWI and WWII via the Air Force; no E1990 |
| AC-1.3 | The same membership with `start_date` 1917, `end_date` 1919 | WWI only |
| AC-1.4 | Mary is a subject of R1911 herself and H takes part in it | One R1911 row: her roles kept, `Via` = [H], and H's other members after the direct participants (D-7) |
| AC-1.5 | H and church C both take part in R1911; Mary is a member of both, H first in Affiliations order | One R1911 row, via H then C |
| AC-1.6 | H takes part in an undated event U | U in the undated group, via H |
| AC-1.7 | Mary has two memberships in H, one `as_of` 1911 (passes) and one with `end_date` 1900 | R1911 once, via H once |
| AC-1.8 | A via row | No role badges; its title opens the Event page; its people's cards show as on any row; the age flag reads her age |

**US-2.** As a researcher, I open the organization from the via link and come back where I was.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Activate "via the Smith household" on R1911 | The Organization page opens; Back returns the keyboard to that link |
| AC-2.2 | VoiceOver on the R1911 row | Reads the row as today with "via the Smith household" where a direct row reads "as Subject"; the link reads "Open the Smith household" |

**US-3.** As a researcher, a heavy organization does not slow the page.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | A person with 20 memberships, one organization holding 300 events | The Timeline read stays within the detail read's budgets (`budgetDetailCold`, `budgetDetailWarm`) |
| AC-3.2 | Any number of organization events within the same number of `sqlbatch.Size` (500-id) batches (user, 2026-12-06) | The read issues the same number of graph queries; the count never grows per event |

## 3. Scope

| In | Covered by |
| --- | --- |
| `hops.EventsOfOrganization` | STEP-1 |
| The window function, `DatingWindow`, `canonicalLinks` | STEP-1 |
| Timeline rows via memberships, an own row combined with its via (D-7), `Via` on the row | STEP-4, AC-1.1–1.8 |
| Budget and query-count tests | STEP-5, AC-3.1, AC-3.2 |
| `PersonEvent.via` on the wire | STEP-6 |
| The via link on the row (TV-1 – TV-6, TV-W1), Back to it | STEP-7, STEP-8, AC-2.1, AC-2.2 |
| Version and docs | STEP-9 |

| Out | Home |
| --- | --- |
| The type registry and the Households block | S17-21; the household line, `MembersOfOrganization` | S17-13 |
| Life bounds beyond the window (capping a person's own events) | [`docs/ideas/organizations-later.md`](../../../ideas/organizations-later.md#life-bounds-beyond-the-membership-window) (heading "Life bounds beyond the membership window") |
| A filter that hides via rows; a quieter via row style | not planned (user, 2026-12-06) |
| Via marks on the Event page, Organization page or Events list | not planned |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Timeline read | `core/database/persondetail/timeline.go` `PersonEvents` | Follows `hops.EventsOfParticipant` only; reads the person's summary with the participants (`PersonsByIDs(c, append(people, entityID))`), after the events |
| Row | `persondetail.PersonEvent` | No field for an organization |
| Membership walk | `core/database/persondetail/affiliations.go` `Affiliations` | The one walk of memberships, in date order, with each `Dating`; records person, links, associations, organizations |
| Hops | `core/hops/hops.go` | `OrganizationsOfMember` only; no organization → event hop |
| Dating | `core/valuecompare/dating.go` `DatingOf`, `Dating` | As-of datings set `OpenLow`/`OpenHigh`; an occurrence has `High` nil and both sides closed |
| Windows | `core/valuecompare/datewindow.go` `Window`, `Overlaps`, `DateEnds`, `EndsWindow` | Used as is |
| Event days | `core/database/conclusionsummaries/order.go` `EventSpanAndAge` (`placeDating`, `EndsWindow`) | The Timeline's `Days` per row; only reachable from a composed `EventSummary` |
| Handle dating | `conclusionsummaries.HandleDating` | Reads a node's dating without composing a summary |
| Life dates | `PersonSummary.Birth.Date`, `.Death.Date` | `lifeDating`'s pick (date, else start; never as-of) |
| Order | `core/database/persondetail/lifeline.go` `lifeline.timeline` | Takes rows in date order; rows with no roles rank -1 everywhere: unaffected |
| Handler | `api/ffi/handlers/person_detail.go` `personEventProto` | Maps roles, participants, span, age |
| Proto | `api/proto/engine.proto` `PersonEvent` (fields 1–3, 5, 6) | No via |
| Swift model | `macos/App/Platform/GenealogyStore.swift` `CatalogPersonEvent`; `GoStore.listPersonEvents` | No via |
| Swift content | `macos/App/Features/Conclusions/PersonTimelineContent.swift` `Row`, `row(…)`, `anchorStop`, `isShown`, `row(holdingCard:)` | Stops: the title and participant cards |
| Swift row | `PersonTimelineSection.swift` `PersonTimelineEventRow` | Role `PVBadge`s before `EventSecondaryLine` |
| Test fixture | `core/database/graphcache/graphcachetest/graphcachetest.go` `Canon.Membership`, `Canon.Location` | No organization participation helper |
| Tests | `core/database/persondetail/timeline_test.go` `TestPersonEvents`, `TestPersonEventsQueryCount`, `TestPersonEventsRecordsInputs`; `affiliations_test.go`; `api/ffi/handlers/person_detail_test.go` `TestListPersonEvents`; `macos/ProvenenciaTests/PersonTimelineContentTests.swift` | Green |

**Precedent.** S17-11 ([#1167](https://github.com/Jake-Robins-Studios/provenencia/pull/1167)): the hop, the walk, the wire summary and `PersonAffiliationRowModel`'s title and location (`OrganizationsList.titleSource`, `OrganizationsList.location`). The via link copies `PersonSourcesSection`'s `PVInkLink` with an "Open %@" spoken label. Participant cards are the precedent for a stop inside a row (`ConclusionSectionAnchor(part: .timeline, id:, row:)`).

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `PersonEvents` gets memberships from `Affiliations`, not a second walk | Working rule: one walk; it already carries each `Dating` and the organization summary the link draws | A second `OrganizationsOfMember` follow — two walks drift |
| D-2 | `membershipWindow(d, me)` (Codebase fit) is `DatingWindow(d, units)` (D-4), then a side where `d` is open (`OpenLow`, `OpenHigh`) or the window has no bound takes the person's life: low from `DatingWindow` of the birth date (`me.Birth.Date` as an occurrence), high from that of the death date; with neither it stays open. It calls no `DateEnds` | [organizations.md § The membership window](../organizations.md#the-membership-window): as-of sides are open, so "as of 1911" reaches from birth to death; one way from a dating to days | Reading ends with `DateEnds` in `persondetail` — a second dating-to-days rule |
| D-3 | An event passes when `DatingWindow` of its dating is not ok (undated), or it overlaps any window of the person's memberships in that organization | Working rule | — |
| D-4 | The window test reads each date at its widest: `DatingWindow(d, matchregistry.Default().Value.Dates.AboutUnits)`, passed by `membershipWindow` and `orgEvents`, so an ABT date widens by one unit each side. The drawn span and `Days` read it with 0 units, as written | Working rule "read at its widest"; leans toward showing an event; an event the Timeline calls undated is never tested | Dates as written — bends the working rule |
| D-5 | Candidates are filtered on their nodes (`HandleDating` → `DatingWindow`) before `EventsByIDs`; only passing events are composed | At 300 events, composing every candidate costs place votes for rows that never show | Compose all, filter after |
| D-6 | The person's summary is read before the events (`PersonsByIDs(c, [][]byte{entityID})`), and the participants' read no longer appends `entityID`; `NewSummaries` gets both | The window needs birth and death before the filter (D-5) | Reading life dates through a second path |
| D-7 | *Replaced in user round 6 (user, 2026-12-06):* an event the person reaches directly and through an organization is one row: their roles, plus `Via` and the members when the membership window reaches it | Working rule | — |
| D-8 | `Via` lists every organization whose window passes, in `Affiliations` order, each once (user, 2026-12-06) | Says where each came from | First only |
| D-9 | Organization participation association and event must both be canonical, through `canonicalLinks` (Codebase fit), which `Affiliations` moves onto | A provisional end turning canonical reaches the read through recorded inputs; one canonical-pair walk for S17-11, this PR and S17-13 | A second inline copy of `Affiliations`' walk |
| D-10 | The via link is one `PVInkLink(ink: .secondary, focus: PVFieldFocus(focused, equals: link.id))` per organization, a Timeline stop with id `PersonTimelineContent.viaID(eventId:organizationId:)` and anchor `row` = the event id; it opens `OrganizationsList.location` (user, 2026-12-06). The links stack, one per line, under the date and place line (S17-D7 TV-1) | Same shape as participant cards; `PVInkLink` fills its line's width, so it cannot share the date line's `HStack` | A Badge; a new control; links inside the date line |
| D-11 | A via row draws exactly like any row, lifeline dot included (user, 2026-12-06) | S17-D7 TV-4 | A quieter row style |
| D-12 | No organization type is named in Go or Swift | Working rule "Every organization obeys the simple rule" | — |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `hops.EventsOfOrganization` *(new)* = `MustHop(vocabkey.BridgeOrganizationParticipation, "organization", "event", nil)` | var | `hops.OrganizationsOfMember` | Declared beside it |
| `persondetail.membershipWindow(d valuecompare.Dating, me conclusionsummaries.PersonSummary) valuecompare.Window` *(new)*, in `core/database/persondetail/window.go` *(new)*; exported to tests as `MembershipWindow` in `export_test.go` | func | `valuecompare.Window.Intersect` | Composes `DatingWindow`; the open-side rule is persondetail's (working rule "One owner"). Taking the summary keeps every caller on `lifeDating`'s pick. S17-13 calls it |
| `conclusionsummaries.DatingWindow(d valuecompare.Dating, aboutUnits int) (valuecompare.Window, bool)` *(new)* in `order.go`, and `placedSides(d valuecompare.Dating) (low, high placedDate, ok bool)` *(new, unexported)* in `compose.go` | func | `placeDating` (`compose.go`), `EventSpanAndAge`'s `Days` | `placedSides` is `placeDating`'s side picks and borrow rule (`datePlace`, so `DateKeyOf`'s refusals hold); `placeDating` calls it. `DatingWindow` takes the placed sides and reads Low's first and High's last end with `AboutEnds(date, aboutUnits)`, then `EndsWindow`; ok is false when `placedSides` is. `EventSpanAndAge` sets `Days` from `DatingWindow(h.Dating, 0)`: one dating-to-days rule |
| `canonicalLinks(in *graphcache.PageInputs, from []byte, hop hops.Hop, assocType, neighborType []byte) ([]graphcache.Link, error)` *(new, unexported)* in `core/database/persondetail/window.go` *(new)* | func | the inline walk in `Affiliations` (`affiliations.go`) | `Follow`, one `in.Nodes` over associations and neighbors, keep links whose both ends are canonical of the types. `Affiliations` moves onto it, unchanged in behavior; S17-13 calls it with `MembersOfOrganization` |
| `PersonEvent.Via [][]byte` *(new)* | field | `PersonEvent.Participants[].ID` | Ids, as the row's other references; the organization rows `Affiliations` returned go into `NewSummaries`, and the handler resolves them with `conclusionsummaries.RowOf[conclusionsummaries.OrganizationSummary]`, a missing one an error as for events and people |
| `orgEvents` *(new, unexported)* in `timeline.go` | func | the own-events block of `PersonEvents` | Keeps `PersonEvents` readable: returns candidate event id → passing organization indexes |
| `Canon.OrganizationParticipation(org, event []byte) []byte` *(new)* | test helper | `Canon.Location` | One-liner over `Link`, as `Location` is |
| `PersonEvent.via = 7` *(new)*, `repeated OrganizationSummary` | proto | `Affiliation.organization` | Same message |
| `CatalogPersonEvent.via: [CatalogOrganizationSummary] = []` *(new)* | Swift field | `CatalogAffiliation.organization` | — |
| `PersonTimelineContent.ViaLink` *(new)* `{ id, title: PVTitleSource, location, spokenLabel }`; `Row.via: [ViaLink]` | Swift type | `PersonCardLink` on `Row.participants` | A card's content is a person card; a via link is a title |
| `PersonTimelineContent.viaID(eventId:organizationId:)` *(new)* = `"via.\(eventId).\(organizationId)"` | func | `participantLinkID` | Distinct prefix so ids never collide with cards |
| `PersonTimelineVia` *(new, private view)* in `PersonTimelineSection.swift` | view | `PersonSourcesSection`'s ink link | Private to the row, one caller |
| L10n keys (§ Strings) | keys | `conclusions.timeline.asRole`, `conclusions.sources.openSource` | New phrases |

**Builds on.** `Affiliations` (S17-11), `HandleDating`, `valuecompare.Window`, the participant-card stop pattern, `OrganizationsList.titleSource` / `.location` / `.mark`.
**Deletes.** None — nothing becomes dead.
**Next adds.** S17-13 calls `membershipWindow` for each co-member and adds `MembersOfOrganization` beside `EventsOfOrganization`.

### Reach

| New path or state | Destination | Checked |
| --- | --- | --- |
| Via link → Organization page, Back | `OrganizationsList.location`; `PersonTimelineContent.anchorStop` | `anchorStop` returns the via id when the row is drawn and holds it, else the dated or undated Show more; a gone organization returns nil (T-9) |
| A row with no roles | `PersonTimelineContent.row`, `lifeline.order` | Empty roles: no badges, spoken label has no role tail (T-8); `lifeline.rank` is -1 (existing) |
| A via row as the only Timeline row | `isEmpty`, markers | Not empty; markers placed by the existing rules (T-2 case "only via") |

### Scale

At the map's Scale (20 memberships, one organization with 300 events): `Affiliations` loads the organizations; per distinct organization (≤ 20), one in-memory `Follow` and one `in.Nodes` over its associations and events (`canonicalLinks`): the number of loads grows with organizations and with `sqlbatch.Size` (500-id) batches, never per event; `HandleDating` + `DatingWindow` per candidate (≤ 300 + 19 × a few) against ≤ 20 windows: at most 20 × 300 overlap tests. Only passing events go to `EventsByIDs`. No write; no cache entry; invalidation through recorded inputs. T-6 measures it.

### Edges

- **Assumptions.** `lifeline.order` wants date order: candidates join `events` before the one `EventsByIDs`, which returns list order as today. `dropUnreadEvents` handles via rows (no `Participants` change). `recorded()` only finds subject-role birth/death events, never a via row (T-2).
- **Neighbors.** Window low exactly on the event's last day passes; one day before fails (T-1). An ABT 1904 residence for a child born 1905 passes (widened to 1903–1905, D-4) and is drawn at 1904, before the birth marker (T-2). As-of membership with birth unknown: low side open (T-1). Occurrence membership (`date` 1917): window is 1917 only (T-1). Membership with `start_date` only and death 1970: [1917, 1970] (T-1).
- **Removed inputs.** The person's own summary not read (a node dropped mid-read): no life dates, so open sides stay open; the next read is right (T-2). A provisional or merged organization: no affiliation, no via rows (T-2). A provisional participation association or event: no row (T-2). Contradictory life dates (death before an as-of's birth-closed low): the window is empty, `Overlaps` false, only undated rows pass (T-1, T-2). The person's own participation added later: the row turns own (T-2 via inputs).
- **Real data.** None — no table or seed drives the rule.
- **Untrusted size.** Memberships per person, organizations' events: bounded by the catalog; the work is linear in memberships × candidates (Scale). No new cap.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/hops` | `EventsOfOrganization` *(new)*, documented as "from = organization, to = event (organization participation)" |
| `core/database/conclusionsummaries` | `placedSides` *(new)*, `DatingWindow` *(new)*; `placeDating` and `EventSpanAndAge` read them |
| `core/database/persondetail` | `window.go` *(new)*: `membershipWindow`, `canonicalLinks`; `Affiliations` uses `canonicalLinks`. `timeline.go`: `PersonEvent.Via`; `PersonEvents` order: person node check → person summary (D-6) → own event links → `Affiliations` → `orgEvents` (D-5, D-7, D-9) → one `in.Nodes`/`EventsByIDs` over own + passing ids → participants → `NewSummaries(personRows + me, eventRows)` → span/age → set `Via` on via rows from `orgEvents` → `lifeline.timeline`. Doc comment gains the via rule and what it records |

`orgEvents(c, in, affiliations, own map[string]bool, me PersonSummary, participationType, eventType)` sketch: for each distinct organization in `Affiliations` order, its windows (`membershipWindow`); `canonicalLinks(in, org, hops.EventsOfOrganization, participationType, eventType)` (D-9); per link, `HandleDating(c, node)`, `DatingWindow`; record the organization index when undated or any window overlaps. A `HandleDating` error is returned. Returns passing event ids in first-seen order (an event in `own` passes but is left out of the ids, D-7) and, per id, organization indexes in Affiliations order, deduplicated.

### FFI

`api/proto/engine.proto`: `PersonEvent` gains `repeated OrganizationSummary via = 7; // the person's organizations this row was reached through, in Affiliations order; empty on the person's own row`. Handler `personEventProto` resolves each id with `RowOf[conclusionsummaries.OrganizationSummary]` (missing → error, as for events) and maps it with `organizationSummaryProto`. Regenerate with `./scripts/generate-proto.sh`. No new method.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Via link | `PVInkLink(ink: .secondary)` | `PersonTimelineVia` *(new, private)* in `PersonTimelineSection.swift` | Label: `PVMark(OrganizationsList.mark, size: 12, decorative: true)` (a template image: it takes the link's ink, as the board draws it), `Text(L10n.Conclusions.timelineVia)`, `PVTitleText(title, style: .rowLink)`; `focus: PVFieldFocus(focused, equals: link.id)`; `.accessibilityLabel(L10n.Conclusions.timelineOpenOrganization(title.spokenText))`; identifier `"\(root).via.\(link.id)"` |
| Row | `PersonTimelineEventRow` | `PersonTimelineSection.swift` | The date line's `HStack` is unchanged. Under it, a `VStack(alignment: .leading, spacing: 4)` of `PersonTimelineVia`, one per link, only when `row.via` is non-empty |
| Content | `PersonTimelineContent.row` | `PersonTimelineContent.swift` | Builds `via` from `event.via` (mapped in `GoStore.listPersonEvents` with `GoStore.mapOrganizationSummary`): title `OrganizationsList.titleSource`, location `OrganizationsList.location`; spoken label appends `L10n.Conclusions.timelineViaSpoken(joined titles)` where the role tail goes |
| Back | `anchorStop`, `isShown`, `row(holdingCard:)` | same | Treat via ids as cards are treated: drawn when their row is; a via link is never folded |

States: no via → today's row. Several via links: one line each. Accessibility: TV-6. Wide: unchanged (TV-W1).

### Strings

L10n keys *(new)*, under `L10n.Conclusions`:
- `timelineVia` = "via" — `conclusions.timeline.via`, the word before the organization's title on a Timeline row.
- `timelineViaSpoken(_ titles: String)` = "via %@" — `conclusions.timeline.viaSpoken`.
- `timelineOpenOrganization(_ title: String)` = "Open %@" — `conclusions.timeline.openOrganization`.

## 7. Steps

**STEP-1 — Hop, `DatingWindow`, window, canonical walk**
Files: `core/hops/hops.go`, `core/database/conclusionsummaries/order.go`, `core/database/persondetail/window.go` *(new)*, `persondetail/export_test.go`, `persondetail/window_test.go` *(new)*, `conclusionsummaries/dating_test.go`.
Do: `placedSides`, `DatingWindow`, D-2, D-4, `canonicalLinks`; move `placeDating`, `EventSpanAndAge` and `Affiliations` onto them.
Check: `CGO_ENABLED=1 go test -tags fts5 ./core/hops/... ./core/database/conclusionsummaries/... ./core/database/persondetail/...` passes with T-1, T-7 and every `TestAffiliations*` unchanged; `rg -n 'Canonical\(membershipType\)' core/database/persondetail/affiliations.go` finds nothing.

**STEP-2 — Fixture helper**
Files: `graphcachetest.go`. Do: `Canon.OrganizationParticipation`. Check: builds.

**STEP-3 — Read the person first**
Files: `core/database/persondetail/timeline.go`.
Do: D-6 alone, no organization code.
Check: every existing `TestPersonEvents*` passes unchanged, `TestPersonEventsQueryCount` included.

**STEP-4 — Timeline rows via memberships**
Files: `core/database/persondetail/timeline.go`, `core/database/persondetail/timeline_test.go`.
Do: § Go core; D-1, D-3, D-5, D-7 – D-9. Test helpers on `kinWorld` *(new, test-only)*: `org(name string) []byte` (as `affWorld.org`), `memberOf(person, org []byte, dates map[string]datevalue.Value) []byte` (`Canon.Membership` with role `member`, then `Canon.Date` per key: `vocabkey.PropertyDate`, `PropertyStartDate`, `PropertyEndDate`, `PropertyAsOf`), `orgEvent(org []byte, name string, typ vocabkey.EventType, dates map[string]datevalue.Value) []byte` (`w.event` plus `Canon.OrganizationParticipation`).
Check: T-2, T-3, T-4 and every existing `TestPersonEvents*` pass.

**STEP-5 — Scale**
Files: `core/database/persondetail/timeline_budget_test.go` *(new)*, `core/database/persondetail/timeline_test.go` (`TestPersonEventsQueryCount`).
Do: T-5, T-6.
Check: both pass; record the measured cold and warm times in the PR body.

**STEP-6 — Wire**
Files: `api/proto/engine.proto`, the generated `api/proto/engine/` Go package and `macos/App/Platform/Generated/engine.pb.swift`, `api/ffi/handlers/person_detail.go`, `person_detail_test.go`. Skill: `add-ffi-handler`.
Check: `./scripts/generate-proto.sh`; T-10 passes.

**STEP-7 — Swift model and content**
Files: `GenealogyStore.swift`, `GoStore.swift` (`listPersonEvents`), `PersonTimelineContent.swift`, `L10n.swift`, `Localizable.xcstrings`, `PersonTimelineContentTests.swift`. Skills: `add-localized-string`, `add-swift-test`.
Check: T-8, T-9 pass.

**STEP-8 — The via link**
Files: `PersonTimelineSection.swift`, `PersonTimelinePreviewData.swift` (one via row, one two-organization row, one undated via row). Skills: `add-ui-component`, `add-workspace-location`.
Check: the preview matches frames `tv-1a`, `tv-2`, `tv-3`; `xcodebuild test` passes.

**STEP-9 — Version and docs**
Files: `VERSION`, `core/version.go`, every `MARKETING_VERSION` line in `macos/Provenencia.xcodeproj/project.pbxproj` (0.73.0 → 0.74.0), then the docs below.
Files: `completed.md`, `deployment-plan.md` (map row), this plan (status, Landed), `design/S17-D7-…` → `design/archive/`, `design/README.md`.
Check: `python3 scripts/check-plan-docs.py` on the touched docs.

Commits: one per behavior; subjects are full imperative sentences ending in a period.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/database/persondetail/window_test.go` `TestMembershipWindow` *(new)*, table | as-of 1911, birth 1905 → [1905-01-01, open); + death 1970 → [1905-01-01, 1970-12-31]; undated, birth 1895, death 1970 → [1895-01-01, 1970-12-31]; undated, no life → `Always()`; `date` 1917 → [1917-01-01, 1917-12-31]; start 1917, end 1919 → 1917–1919; start 1917, death 1970 → [1917-01-01, 1970-12-31]; birth BEF 1900 → low open; `start_date` BEF 1900, no birth → low open; `end_date` 1919 alone, birth 1895 → [1895-01-01, 1919-12-31]; undated, birth nil, death 1970 → (open, 1970-12-31]; as-of 1911, birth 1915, death 1909 → `Overlaps` false with 1912; each checked with `Window.Overlaps` against a day inside and the day just outside | D-2, AC-1.1–1.3 |
| T-2 | Go | `core/database/persondetail/timeline_test.go` `TestPersonEventsViaOrganization` *(new)*, table | each Given of AC-1.1 – AC-1.7 → its Then; ABT 1904 household residence, Mary born 1905 → shown; Mary's summary absent from the read → windows with open sides, no error; order: Mary's own events 1910 and 1930 with a via event 1905 and one 1920 → 1905, 1910, 1920, 1930; provisional organization → no via rows; provisional participation association → no row; merged organization → none; via row only → events non-empty, no markers placed on it | AC-1.1, AC-1.2, AC-1.3, AC-1.4, AC-1.5, AC-1.6, AC-1.7, D-7, D-8, D-9 |
| T-3 | Go | `TestPersonEventsViaOrganization` "row anatomy" | Mary's Timeline (born 1905, member of H as of 1911); R1911 via H with Anne as subject → `Roles` empty, Anne in `Participants`, `Age` 6, `Span` set | AC-1.8 |
| T-4 | Go | `TestPersonEventsRecordsInputs` (extend) | handles hold H, its participation associations and R1901 (filtered out) as well as R1911 | D-9 |
| T-5 | Go | `TestPersonEventsQueryCount` (extend) "organization events" | person 1895–1970, one undated membership; organization with 1 event (1900) vs 100 events, and 300 vs 400 events (one a year from 1800; both two batches) → equal query counts within each pair | AC-3.2 |
| T-6 | Go | `core/database/persondetail/timeline_budget_test.go` `TestTimelineBudgets` *(new)*, built with `kinWorld` and STEP-4's helpers inside `Canon.Bulk` | budgets `budgetDetailCold` / `budgetDetailWarm` from `detail_budget_test.go`; person 1895–1970, 20 undated memberships: one organization with 300 events (one a year from 1800, 76 pass), 19 with 15 events each (1880–1894, none pass) → 76 via rows; within both (`catalogsessiontest.Cold`, `databasetest.Warm`, `WithinBudget`) | AC-3.1 |
| T-7 | Go | `core/database/conclusionsummaries/dating_test.go` `TestDatingWindow` *(new)*, table | none → not ok; occurrence 1917 → [1917-01-01, 1917-12-31]; ABT 1904 → [1903-01-01, 1905-12-31]; span 1917–1919; as-of 1901 alone → 1901; start BEF 1900 alone → low open; Low unplaceable, High 1919 → 1919 both sides; a year outside `datevalue.YearInWindow` → not ok; ABT month and ABT day widen by one unit; for each case, 0 units equals the window built from `valuecompare.DateEnds` and `EndsWindow` alone | D-3, D-4 |
| T-8 | Swift | `PersonTimelineContentTests` `viaRowHasLinksAndNoRoles` *(new)* | event with `via` [H "the Smith household" (label), C] → `row.roles` empty, two `ViaLink`s in order, titles italic/plain, spoken label ends "via the Smith household, St Mary's Church" | AC-1.5, AC-1.8, AC-2.2 |
| T-9 | Swift | `PersonTimelineContentTests` `anchorStopReturnsViaLink` *(new)* | anchor `.timeline`, id = viaID, row = event → via id; event in hidden dated fold → `more.dated`; organization gone from row → nil | AC-2.1 |
| T-10 | Go | `api/ffi/handlers/person_detail_test.go` `TestListPersonEvents` (extend) | a via row's `via[0].names` = ["Smith"]; an own row no organization reached has `via` empty | AC-1.4, D-8 |

Must stay green: everything `scripts/check-pr.sh` runs. Most likely to break: `TestPersonEvents`, `TestPersonEventsLifeline`, `PersonTimelineContentTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/check-pr.sh prints check-pr: PASS (gofmt, go vet, go test, Xcode tests with no Swift warning, catalog and plan-doc checks)
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (check-pr runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together) — or none
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to design/archive/ and design/README.md updated (if gated)
- [ ] Domain doc updated if a rule in docs/*.md changed: none — the PR follows organizations.md § The membership window as written
- [ ] PR description: what shipped, AC evidence, deviations, manual check, T-6's measured times
```

## 10. Manual check

On the dogfood project (or a scratch catalog):

1. A 1901 and a 1911 census graph: household "Smith" with a residence event each (organization participation), the 1905 child a member as of 1911. Promote both. Open the child: the 1911 residence shows "via Smith", the 1901 does not.
2. John, born 1895, died 1970, member of "Royal Air Force" (no dates); the Air Force takes part in WWI, WWII and a 1990 event. John's Timeline shows WWI and WWII via Royal Air Force; no 1990.
3. Make the child a subject of the 1911 residence: one row, her role badge, no via.
4. Activate "via Smith": the Organization page opens; Back puts the keyboard on the link. Check Regular and Wide against `tv-1a`, `tv-1b`.
5. VoiceOver on the via row reads "…, via Smith".

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| Reading the person's summary first changes the query count | T-5 and `TestPersonEventsQueryCount` AC-2.2 |
| The window reads the doc differently from the board's examples | T-1 encodes the doc's three examples |

**Stop and report if:**

- `Affiliations` no longer returns each membership's `Dating` and organization summary.
- `EventsByIDs` no longer composes rows in the Events list's order, so candidates cannot join the one read.
- T-6 exceeds its budget after D-5's filter.
- `TestPersonEventsQueryCount` AC-2.2 fails because the person's summary read moved (D-6).
- The agreed board draws the via link other than as `PVInkLink`, or adds a row style (D-10, D-11).

## 12. Open questions

None.

## 13. PR

**Title:** S17-12 — Organization events on the Timeline
**Body:** objective in one sentence; what shipped against US-1 – US-3; AC evidence; T-6's measured times; deviations; manual check; `Plan: docs/deployment-plan/spike-17/prs/S17-12-organization-events-on-the-timeline.md`.
