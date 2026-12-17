# S20-33 — A Place's period reads its as-ofs

**Status:** Landed in #1312 (2026-12-17)
**Spike / slice:** Spike 20 · Batch 13 — A Place known to exist at a date
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S20-D6](../design/archive/S20-D6-place-period-as-ofs.md), board agreed 2026-12-16
**Board:** agreed 2026-12-16. The Places Detail board, https://claude.ai/artifact/WTfDyrGRH2PEtXyhY2KJtt (only the user can open it), file "Place Detail", section 5 "S20-D6 · Place page — Period row and related places’ dates, with as-ofs", frames `pp-1a` (Lilienthal, Regular), `pp-1b` (Lilienthal, Wide) and `pp-2` (the Period row alone, five variants). § 6 macOS describes each frame in words
**Depends on:** S20-D6
**Blocks:** —
**Branch:** `s20-33-place-period-as-ofs`
**Version bump:** minor — a new seeded binding, new wire fields on a Place summary and renamed wire messages ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-seeded-vocabulary`](../../../../.agents/skills/add-seeded-vocabulary/SKILL.md), [`add-date-value`](../../../../.agents/skills/add-date-value/SKILL.md), [`add-match-rule`](../../../../.agents/skills/add-match-rule/SKILL.md), [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md), [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`, `.cursor/rules/seeded-vocabulary.mdc`, `.cursor/rules/date-values.mdc`, `.cursor/rules/match-rules.mdc`, `.cursor/rules/ffi-handlers.mdc`, `.cursor/rules/macos-client.mdc`, `.cursor/rules/macos-l10n.mdc`, `.cursor/rules/design-system-layers.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/versioning.mdc`
**Context:** working rules (Batch 13) in [`../deployment-plan.md`](../deployment-plan.md#batch-13--a-place-known-to-exist-at-a-date); the map's [S20-33 scope entry](../deployment-plan.md#s20-33--a-places-period-reads-its-as-ofs); the dating rule in [`structured-date-model.md`](../../../structured-date-model.md); "Periods live on Places" in [`conclusion-reconciliation.md`](../../../conclusion-reconciliation.md); [`seeded-vocabulary.md`](../../../seeded-vocabulary.md) §3.3; bar 25
**Planned:** 2026-12-16 against `main` @ `5f5e797`
**Landed:** 2026-12-17. Differs from the plan: a Place's Period row draws and speaks its lead above its listed lines (`Shown.leadAboveList`, set by `PlaceDetailContent.periodRow` only; round 1 F-1); `vocabkey.MustDatingKeysOf` and `DatingKeys.All` are added (F-4); the version bump is 0.93.1 to 0.94.0 (`main` was at 0.93.1, not 0.86.x); AC-1.1's lone as-of takes the shared Date row's as-of path, so its one listed line is the as-of itself in place of the lead (D-9, `EventDetailTests` unchanged); `PlaceRelationshipDisplay` holds the related line and its spoken label so T-12 can test them off the main actor. The dogfood script's two runs listed exactly STEP-7's five changes, then none.
**Review:** [`S20-33-place-period-as-ofs.review.md`](S20-33-place-period-as-ofs.review.md) — round 1: Fits with changes / Not ready; round 2: Fits with changes; every finding answered, no blocker open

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

## 1. Objective

A researcher can record that a Place existed on a day: a gazetteer lists the village in 1850, so the Place records **As of** 1850. Today a Place has only a start and an end. After this PR its period is read by the rule that dates an Event: an as-of bounds a side no start or end closes, and a start or end it falls outside gives way to it. Chains at a date read that period: a birth there in 1855 shows the 1855 chain though the start is 1860. The Place page's Period row and its related places' lines show the dating as the Event page's Date row does.

**Why now.** Batch 13 (pulled from the ideas folder's event as-of follow-ups, 2026-12-16).

**What stays.** A Place with a readable start and end reads, chains and folds as today. Promote compares Places as today. The Places list shows no period. Every Event and membership dating reads as today, except a membership with an unreadable side (US-5).

## 2. User stories

**US-1.** As a researcher, when a record shows a Place existed on a day, I record it as As of on the Place and the Place page's Period row says so.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | A Place with only as-of 1850 | The as-of field's own row relabeled "Period", its value "as of 1850", no listed lines (as AC-1.6) |
| AC-1.2 | Start 1860, as-ofs 1850 and 1871 | Lead "as of 1850–1871"; lines "from 1860", "as of 1850", "as of 1871" |
| AC-1.3 | Start 1801, as-of 1871 | Lead "from 1801, as of 1871"; lines "from 1801", "as of 1871" |
| AC-1.4 | As-of 1850, end 1901 | Lead "as of 1850, until 1901"; lines "as of 1850", "until 1901" |
| AC-1.5 | Start 1834, end 1867, no as-of | Lead "1834–1867" |
| AC-1.6 | Start 1834 only | The start field's own row relabeled "Period", its value "from 1834" |
| AC-1.7 | No start, end or as-of | No lead; "No period recorded" |
| AC-1.8 | A Place with as-of 1850 | Its sheet holds the as-of records beside any start and end records |
| AC-1.9 | A new catalog | `place` binds `as_of` (locked) after `end_date`; the As of, Start date and End date descriptions are D-11's |

**US-2.** As a researcher, when a Place's start is later than a record that shows it existed, chains at a date follow the record.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Lilienthal: start 1860, as-of 1850; undated part-of link to Kingdom of Hanover (1814–1866) | Chain at 1855: Kingdom of Hanover |
| AC-2.2 | The same Lilienthal without its as-of | Chain at 1855: none (as today) |
| AC-2.3 | A birth in 1855 located at AC-2.1's Lilienthal | The event's place reads "Lilienthal, Kingdom of Hanover" |
| AC-2.4 | A Place with end 1900 and as-of 1950 | Its own chain is read at today; with end 1900 alone, at 1900 (as today) |
| AC-2.5 | A phrase-only start and an end of 1900 | Period open before, closed at 31 Dec 1900 (as today) |

**US-3.** As a researcher, each related place's line on a Place page reads its date the way the Event page does.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | A predecessor with only as-of 1820 | "as of 1820" |
| AC-3.2 | A part-of link dated 1791–1841 | "1791–1841" |
| AC-3.3 | A part-of link dated from 1867 | "from 1867" |
| AC-3.4 | Undated part-of link; part as-of 1850 only, whole 1814–1866 | "1814–1866" |

**US-4.** As a contributor, the Properties that date a kind are declared once, and every dating reader, the wire and Swift name a dating without "Event".

| AC | Given / when | Then |
| --- | --- | --- |
| AC-4.1 | `vocabkey.DatingKeysOf` for `event`, `organization_membership`, `place`, `place_relationship` | Event and membership: date, start_date, end_date, as_of; place: start_date, end_date, as_of; place_relationship: start_date, end_date |
| AC-4.2 | Any kind in the table | The seed binds each of its keys to that kind |
| AC-4.3 | Two Places compared in Promote | Scores as before |
| AC-4.4 | The renamed-names `rg` in §10 check 9 | No hit; the core tests `TestEventDating*` that test Event datings keep their names |

**US-5.** As a researcher, a membership with a start that is only words ("in the spring") and an end of 1870 counts from the person's birth to 1870, not only during 1870 (user, 2026-12-16).

| AC | Given / when | Then |
| --- | --- | --- |
| AC-5.1 | Person born 1840; membership start "in the spring", end 1870 | Membership window: birth 1840 to 31 Dec 1870 (today: 1870 only) |
| AC-5.2 | Membership with a readable start and end | Window as today |

## 3. Scope

| In | Covered by |
| --- | --- |
| Rename the dating messages, enums and Swift types | STEP-1, AC-4.4 |
| The dating keys table and its readers | STEP-2, AC-4.1, AC-4.3 |
| `place as_of`; three descriptions; the guard test | STEP-3, AC-1.9, AC-4.2 |
| One period window for a Place, a place link and a membership | STEP-4, AC-2.5, AC-5.x |
| A Place's dating, chains, membership ends, related datings, the wire | STEP-5, AC-2.x, AC-3.4 |
| The Period row and related lines (PP-1 to PP-6, PP-W1) | STEP-6, AC-1.1 to AC-1.8, AC-3.1 to AC-3.3 |
| The dogfood script | STEP-7 |
| Docs and version | STEP-8 |

| Out | Home |
| --- | --- |
| Hiding the as-of on instantaneous event types | not planned (Batch 13's last rule) |
| Promote comparing two Places by period | not planned (the map's S20-33 entry) |
| A period column on the Places list | not planned |
| A dating for Organizations or an `organization_relationship` bridge | [`ideas/organizations-later.md`](../../../ideas/organizations-later.md); each is one table row when it comes |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Dating keys | `core/subjectcompare/subjectcompare.go` `Rules.EventPeriod` and its comment | Display readers take the keys from the match registry; a Place has none |
| | `core/matchregistry/subject.go` `defaultSubject` `Periods` | Event entry spells the keys |
| | `core/database/conclusionsummaries/compose.go` `eventLead, eventPeriod`, `datingPropertiesByKind`, `datingProperties`, `eventDating`, `HandleDating`, `lifeDate`, `assocDatesOf` | Event-only, or literal `start_date`/`end_date` for a place link |
| | `core/database/grapheventtitles/grapheventtitles.go` `eventLead, eventPeriod` | Its only `matchregistry` use |
| | `core/database/persondetail/{members,affiliations,timeline}.go` | `HandleDating(c, n)` for memberships and events |
| Windows | `core/database/conclusionsummaries/order.go` `DatingWindow`; `persondetail/window.go` `membershipWindow` | A side with no place borrows the other's, so a membership with a phrase start covers only its end's year |
| Seed | `core/database/subjectvocab/registry.go` `seedProperties`, `seedBindings` | Descriptions name only an event; `place` binds toponym 0, start 1, end 2, picture 3 |
| Place | `compose.go` `placeShell`; `core/database/conclusionsummaries/placechains.go` `placeLink`, `periodWindow(start, end)`, `linkMembership`, `chainQueryDate`, `membershipDates`, `AttachPlaceRelationships`; `placeentries.go` `fillPlaceEntries`, `orientPlaceLink` | Two date fields on the Place and the link; no as-of |
| Types | `core/database/conclusionsummaries/places.go` `PlaceSummary`, `PlaceRelationship` | `StartDate`, `EndDate` |
| Wire | `api/proto/engine.proto` `EventDating`, `EventDatingKind`, `EventDatingRole`, `EventDatingProperty`; `PlaceSummary` 3–4; `PlaceRelationship` 4–5; `api/ffi/handlers/conclusion_summaries.go` `eventDatingProto`, `eventDatingPropertiesProto`, `eventDatingRoles`, `placeSummaryProto`, `placeRelationshipProto` | Event-named; Place carries two dates |
| Swift | `macos/App/Platform/GenealogyStore.swift` `CatalogEventDating`, `CatalogEventDatingProperty`, `CatalogPlaceSummary`, `CatalogPlaceRelationship`; `GoStore.swift` `mapEventDating`, `mapEventDatingProperty`, `mapPlaceSummary`, `mapPlaceRelationship`; `DateRowDisplay.swift` `period(start:end:joined:)` | Event-named; Place two dates |
| Rows | `macos/App/Features/Conclusions/EventDetailContent.swift` `dateRow`, `lines`; `PlaceDetailContent.swift` `periodRow`; `PlaceRelationshipRow.swift` `spanText`, `PlacePeriodDisplay` | The Date row's behavior is private to the Event page |
| Tests | `conclusionsummaries/dating_test.go` `TestMembershipBindsTheEventPeriodKeys`, `TestDatingWindow`; `placechains_internal_test.go` `TestPeriodWindowAndLinkMembership`, `TestMembershipDatesByDay`, `TestMembershipDatesByDayBranches`; `placechains_test.go` `TestPlaceSummaryParentsAndPeriod`, `TestAttachPlaceRelationships`; `core/database/persondetail/window_test.go` `TestMembershipWindow`; `api/ffi/handlers/conclusion_summaries_test.go`; `macos/ProvenenciaTests/PlaceDetailTests.swift`, `EventDetailTests.swift`, `DateRowDisplayTests.swift` | Two-field shape, Event names |

**Precedent.** `vocabkey.kindFacts` / `TitleProperty` with `core/database/subjectvocab/vocabkey_test.go` `TestTitlePropertiesAreBound`: copy both for the table and its guard. The membership's `as_of` binding (S17): copy the row. `EventDetailContent.dateRow` (S16-42/S16-44): move it, do not rewrite it.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | One table in `vocabkey` says which Properties date a kind (rows in AC-4.1). Every dating reader reads it; `matchregistry` builds its Event period from the Event row (`AsOf` → `Samples`); `EventPeriod()` stays for matching's readers only (user, 2026-12-16) | Dating is vocabulary | A Place entry in `subject.Periods` matching skips |
| D-2 | The wire and Swift dating types drop "Event": `Dating`, `DatingKind` (`DATING_KIND_*`), `DatingRole` (`DATING_ROLE_*`), `DatingProperty`; `CatalogDating`, `CatalogDatingProperty`; handler and mapper functions follow. Field and enum numbers stay (user, 2026-12-16) | One name across Go, wire and Swift | Keeping Event names |
| D-3 | A kind's dating is `DatingOf` over its row's keys, every kept as-of read once; a key the row leaves empty is not read | Batch 13 rule; as an Event's display dating | — |
| D-4 | One period window, `conclusionsummaries.PeriodWindow(d, aboutUnits)`, in `order.go` beside `DatingWindow`: an open side is open; a closed side is its date's `AboutEnds` bound when it places, else open; an occurrence's high is its low. A Place and a place link read it at 0; `membershipWindow` reads it at the about-units in place of `DatingWindow` and its open-side step (user, 2026-12-16) | One owner of "a closed side reads its date"; `DatingWindow` keeps the borrow for order and the Timeline | Borrowing for periods (a phrase start would close at the end's year) |
| D-5 | `PeriodEnds(d)` gives a dating's closed sides (`Low` unless `OpenLow`, `High` unless `OpenHigh`, phrase-only included); `chainQueryDate` and `membershipDates` read it | An end an as-of outlives is no end | — |
| D-6 | `placeLink` holds one `Dating` read through D-3's `place_relationship` row; a related place carries a `Dating`: succession, the other place's; part of and contains, `DatingOf(nil, start, end, nil)` of `membershipDates` | One read, one display path | Two dates on the link and relationship |
| D-7 | `HandleDating(c, n, kind string)` reads the kind's row; callers pass `vocabkey.Event` or `vocabkey.BridgeOrganizationMembership` | No membership borrows the Event's keys | Reading the kind off the node |
| D-8 | `datingPropertiesByKind` becomes a map per kind built once from the table: for a row with no occurrence, no `DatingOccurrence` list, and `DatingNone` lists start, end, as-of (no empty key) | The Period row names no `date` | — |
| D-9 | `EventDetailContent.dateRow`'s body and `lines` move to `ReconciledValueRowModel.dating`, `lines` private to it; the face is `.date`; both empty guards (no dating; nothing behind and no lead) stay; the Event and Place pages call it | PP-1 to PP-4 are the Event row's rules | A Place copy |
| D-10 | `as_of` binds to `place` at 3; `place_picture` moves to 4 | Event precedent | Appending |
| D-11 | Descriptions (user, 2026-12-16). As of: "A day a record shows the event or membership under way, or the place in existence, from a record made then (an obituary's \"of Town Y\", a directory's year). Not when it began, ended or happened. More than one is allowed." Start date: "When an event, membership or place began (a residence, a voyage, a town's founding). Leave empty for one-day events that only need Date." End date: "When an event, membership or place ended. Pair with Start date. A day it was last known under way or in existence is As of." | The Properties are shared | — |
| D-12 | The dogfood script is a Go `package main` under `/bin/` (gitignored, not committed): it opens the given project, runs `subjectvocab.Install` in one `writes.RunChanges` with `writes.Op{Action: subjectvocab.ActionInstall}`, prints each change as `table op key`, and rolls back without writing if any change is outside STEP-7's list, unless `-force` | Standing seed rule; `add-seeded-vocabulary` "Install semantics (pinned)" | A migration |
| D-13 | `DateRowDisplay.period` becomes private with the `rowSpan` join; `L10n.Conclusions.lifeSpan` keeps its Person callers | Its only varying caller goes | — |

**Rules this plan bends.** Batch 13's first working rule named "one entry in `matchregistry`'s `Periods`"; D-1 replaces it (user, 2026-12-16), reworded in the map in this planning commit.

## 6. Design

### Codebase fit

Searched: `EventPeriod`, `Dating`, `periodWindow`, `DatingWindow`, `membershipWindow`, `assocDatesOf`, `TitleProperty`, `kindFacts`, `dateRow`, `PlacePeriodDisplay`, `DateRowDisplay.period`.

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `vocabkey.DatingKeys` *(new)* `{Occurrence, Start, End, AsOf PropertyKey}`; `vocabkey.DatingKeysOf(kind string) (DatingKeys, bool)`, `vocabkey.DatingKinds() []string` *(new)* | type, func | `TitleProperty` over `kindFacts`; `subjectcompare.Period` | Same shape as `kindFacts` (string kinds: the table holds bridges); `Period` is matching's and carries `MaxSamples` |
| `conclusionsummaries.datingOf(n, v, keys) (valuecompare.Dating, error)` *(new)* | func | `eventDating`, `assocDatesOf` | Replaces both |
| `conclusionsummaries.PeriodWindow(d, aboutUnits)`, `PeriodEnds(d)` *(new)* in `order.go` | func | `DatingWindow`, `placedSides`, `periodWindow(start, end)`, `membershipWindow`'s open-side step | D-4, D-5; `periodWindow` and the step go |
| `PlaceSummary.Dating`, `.DatingProperties`; `PlaceRelationship.Dating`; `placeLink.dating` *(new fields)* | field | `EventSummary.Dating`, `.DatingProperties` | Same types |
| Proto `PlaceSummary.dating = 17`, `dating_properties = 18`; `PlaceRelationship.dating = 6` *(new)* | proto | `EventSummary.dating`, `dating_properties` | Same messages |
| `CatalogPlaceSummary.dating`, `.datingProperties`; `CatalogPlaceRelationship.dating` *(new)* | Swift field | `CatalogEventSummary` | Same types |
| `ReconciledValueRowModel.dating(id:label:emptyText:dating:properties:fields:locale:)` *(new)*, `dating: CatalogDating?` | Swift static | `EventDetailContent.dateRow` | Moved (D-9) |
| `core/database/subjectvocab/vocabkey_test.go` `TestDatingKeysAreBound` *(new)* | test | `TestTitlePropertiesAreBound` | Beside it; replaces `TestMembershipBindsTheEventPeriodKeys` |

**Builds on.** `vocabkey`'s per-kind fact tables; `valuecompare.DatingOf`; the Event Date row; `DateRowDisplay.line(dating:)`; `subjectvocab.Install`'s upsert.

**Deletes.** `PlaceSummary.StartDate/EndDate`, `PlaceRelationship.StartDate/EndDate`, `placeLink.start/end`, `assocDates`, `assocDatesOf`; proto `PlaceSummary` 3–4 and `PlaceRelationship` 4–5 (reserved); the `Event…` dating names (D-2); `CatalogPlaceSummary.startDate/endDate`, `CatalogPlaceRelationship.startDate/endDate`; `PlacePeriodDisplay`; `EventDetailContent.lines`; `periodWindow`; `eventLead`, `eventPeriod`, `eventDating` in `conclusionsummaries`; `eventLead`, `eventPeriod` and the `matchregistry` import in `grapheventtitles`; the literal keys in `matchregistry`'s Event period; `membershipWindow`'s `DatingWindow` call and open-side step; `TestMembershipBindsTheEventPeriodKeys`; `SeededPropertyKey.startDate` and `.endDate` (no Swift caller); `lifeSpan`'s `locale:` call site.

**Next adds.** An Organization period or an `organization_relationship` bridge is one table row, a seed binding, and the shared row where a page shows it.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| A Place with as-ofs | `placeShell`, `fillPlaceEntries`, `chainQueryDate`, `AttachPlaceRelationships` | A Place not found keeps `Always()` (`periodOf`); a dating with no placed side is open |
| A membership with an unreadable side | `membershipWindow` | The open side takes the life as an open side does today (AC-5.1) |
| An as-of dating on the Place page | `ReconciledValueRowModel.dating` | The Event row's as-of path; a field with no records is skipped |

### Scale

At the map's Scale (16,000 persons): a Place's kept as-ofs are read once per Place compose, in `placeShell`, which `composePlaces` and `fillPlaceEntries` already call; a link's dates once per `orientPlaceLink`, as today. No node is newly read; `DatingOf` is linear in the as-ofs. Place entries key on the place's node (`placeInputs`); no cache key changes.

### Edges

- **Assumptions.** `linkMembership` needs an open side as `nil`: `PeriodWindow` keeps it (T-3). `chainQueryDate` needs an end that is the period's last day: `PeriodEnds` returns no open end (T-4). `membershipWindow` fills only `nil` sides from the life: unchanged (T-15).
- **Neighbors.** Readable start and end, no as-of: window, chain date, membership ends as today (T-3, T-8 keep today's cases). An as-of inside a span: the span stands. A later start than the as-of: low side opens. A later as-of than the end: high side opens (T-3, T-4). A membership with a readable start and end: as today; a phrase side: open (T-15).
- **Removed inputs.** An outvoted or deleted as-of is not kept and not read; the dating falls back to start and end (T-5, without its as-of).
- **Real data.** The table has four rows; T-2 runs over each against the shipped seed.
- **Untrusted size.** A crafted Place may record any number of as-ofs: each is read once, as an Event's are; nothing multiplies them.

### Schema

None — the binding is seed (D-10, D-12).

### Go core

| Package | Change |
| --- | --- |
| `core/vocabkey` | `DatingKeys`, `DatingKeysOf`, `DatingKinds` (rows in AC-4.1) |
| `core/subjectcompare` | `EventPeriod`'s comment: matching's readers only |
| `core/matchregistry` | Event `Periods` entry built from `DatingKeysOf(vocabkey.Event)`; `MaxSamples` stays |
| `core/database/subjectvocab` | D-10, D-11 |
| `core/database/conclusionsummaries` | `datingOf`; `HandleDating(c, n, kind)`; per-kind `datingProperties(kind, d)`; `lifeDate` reads the Event row; `PeriodWindow`, `PeriodEnds`; `placeShell`, `orientPlaceLink`, `fillPlaceEntries`, `linkMembership`, `chainQueryDate`, `membershipDates`, `AttachPlaceRelationships` (D-3 to D-6, D-8); comments on `datingProperties` and `HandleDating` name the table |
| `core/database/grapheventtitles` | Reads `DatingKeysOf(vocabkey.Event)` |
| `core/database/persondetail` | Pass the kind to `HandleDating`; `membershipWindow` per D-4 |

```go
// vocabkey
type DatingKeys struct{ Occurrence, Start, End, AsOf PropertyKey }
func DatingKeysOf(kind string) (DatingKeys, bool)
func DatingKinds() []string // sorted

// conclusionsummaries
func HandleDating(c *database.Catalog, n *graphcache.Node, kind string) (valuecompare.Dating, error)
func PeriodWindow(d valuecompare.Dating, aboutUnits int) valuecompare.Window
func PeriodEnds(d valuecompare.Dating) (start, end *datevalue.Value)
```

### FFI

`api/proto/engine.proto`: D-2's renames (comments: a dating of an event, a membership or a place), then:

```proto
message PlaceRelationship {
  reserved 4, 5; reserved "start_date", "end_date";
  Dating dating = 6; // membership span, or the other place's period
}
message PlaceSummary {
  reserved 3, 4; reserved "start_date", "end_date";
  Dating dating = 17;
  repeated DatingProperty dating_properties = 18;
}
```

Handler: `placeSummaryProto` and `placeRelationshipProto` call `datingProto` and `datingPropertiesProto`. Regenerate with `./scripts/generate-proto.sh`.

### macOS

Board: S20-D6 (header **Board** line).
- `pp-1a` (Regular), `pp-1b` (Wide, nothing moves): Lilienthal's row as AC-1.2, its sheet's three records under one value; related lines "1814–1866", "from 1866", none for Trupe, "as of 1820".
- `pp-2`: the row alone for AC-1.5, AC-1.6, AC-1.1, AC-1.3 and AC-1.4, in that order.

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Period row (PP-1 to PP-4, PP-6) | `ReconciledValueRowModel.dating` | `macos/App/Features/Conclusions/ReconciledValueRowModel.swift` | `periodRow` passes id `period`, `placePeriod`, `emptyPlacePeriod`, `summary?.dating`, `summary?.datingProperties ?? []`, `detail.fields` |
| Event Date row | same | same | `dateRow` passes id `date`; behavior unchanged |
| Related line (PP-5, PP-6) | `PlaceRelationshipRow` | `PlaceRelationshipRow.swift` | `spanText` = `DateRowDisplay.line(dating: relationship.dating)` |
| Model | `CatalogPlaceSummary`, `CatalogPlaceRelationship` | `GenealogyStore.swift`, `GoStore.swift` (`mapDating`, `mapDatingProperty`) | `FakeStore` builds no Place dates |

States: empty is the row's empty sentence. Accessibility: as the Event Date row; a related row's label already joins its line.

### Strings

No new key. Comments updated with L10n and `Localizable.xcstrings` together: `dates.row.asOf`, `dates.row.asOfRange`, `dates.row.fromAsOf`, `dates.row.asOfUntil`, `dates.row.span` name a Place beside an Event and a membership; `conclusions.life.span` drops "a Place's period and its related places' periods".

## 7. Steps

Each step leaves `go build ./...` and the app building.

**STEP-1 — Name a dating without "Event"**
Files: `api/proto/engine.proto`, generated code, `api/ffi/handlers/*.go`, every Swift file `rg 'CatalogEventDating|EventDating'` lists under `macos/`. Skills: `add-ffi-handler`.
Do: D-2 only, no behavior change; rename the handler tests `TestEventDatingProto` → `TestDatingProto` and `TestEventDatingPropertiesProto` → `TestDatingPropertiesProto` (`api/ffi/handlers/conclusion_summaries_test.go`); `./scripts/generate-proto.sh`.
Check: `scripts/test.sh go ./api/...` and `scripts/test.sh swift` pass with only renamed names in their diffs; §10 check 9's `rg` has no hit.

**STEP-2 — Declare the dating keys and read them**
Files: `core/vocabkey/vocabkey.go`, `vocabkey_test.go`; `core/subjectcompare/subjectcompare.go` (comment); `core/matchregistry/subject.go`; `core/database/conclusionsummaries/compose.go`, `dating_test.go`; `core/database/grapheventtitles/grapheventtitles.go`; `core/database/persondetail/{members,affiliations,timeline}.go`; `core/database/subjectvocab/vocabkey_test.go`. Skills: `add-match-rule`, `add-date-value`.
Do: D-1, D-3, D-7, D-8 with the Event, membership and `place_relationship` rows; `lifeDate`; T-2 replaces the membership test.
Check: `scripts/test.sh go ./core/...` passes; the only test edits are `HandleDating`'s call sites, T-2 and T-14's three rows.

**STEP-3 — Bind As of to Place**
Files: `core/database/subjectvocab/registry.go`, `subjectvocab_test.go`, `vocabkey_test.go`; `core/vocabkey/vocabkey.go` (the Place row), `vocabkey_test.go`; `docs/seeded-vocabulary.md` §3.3. Skill: `add-seeded-vocabulary`.
Do: D-10, D-11; the Place row. §3.3's `as_of` line: "a day an event or membership was under way, or a place existed; cardinality `multiple`; locked on event, organization_membership and place; place binding new catalogs only (S20-33)"; the `start_date` and `end_date` lines name a membership and a place.
Check: `scripts/test.sh go ./core/vocabkey ./core/database/subjectvocab` passes (T-1, T-2, T-14).

**STEP-4 — One period window**
Files: `core/database/conclusionsummaries/order.go`, `dating_test.go`; `core/database/persondetail/window.go`, `window_test.go`.
Do: D-4, D-5 (`PeriodWindow`, `PeriodEnds`); `membershipWindow` reads `PeriodWindow`.
Check: `scripts/test.sh go ./core/database/conclusionsummaries ./core/database/persondetail` passes (T-15, T-16).

**STEP-5 — Date a Place and send it**
Files: `core/database/conclusionsummaries/places.go`, `compose.go`, `placechains.go`, `placeentries.go` and their tests; `api/proto/engine.proto`, generated code, `api/ffi/handlers/conclusion_summaries.go`, `conclusion_summaries_test.go`; `macos/App/Platform/GenealogyStore.swift`, `GoStore.swift`. Skill: `add-ffi-handler`.
Do: D-3, D-5, D-6, D-8 for Places; the FFI section; the Swift model gains `dating` and `datingProperties` beside `startDate`/`endDate`, and `GoStore` maps the new fields only.
Check: `scripts/test.sh go ./core/... ./api/...` passes (T-3 to T-9); the app builds.

**STEP-6 — The Period row and the related lines**
Files: `ReconciledValueRowModel.swift`, `EventDetailContent.swift`, `PlaceDetailContent.swift`, `PlaceRelationshipRow.swift`, `DateRowDisplay.swift`, `GenealogyStore.swift`, `L10n.swift`, `Localizable.xcstrings`; `PlaceDetailTests.swift`, `DateRowDisplayTests.swift`, and every test `rg 'startDate:|endDate:'` finds building a Place summary or relationship. Skills: `add-ui-component`, `add-localized-string`, `add-swift-test`.
Do: D-9, D-13; § 6 macOS and Strings; delete `PlacePeriodDisplay` and the Swift `startDate`/`endDate` on both Place types; delete the four `period` asserts in `DateRowDisplayTests.swift` (they repeat the `span` asserts above them); the board's frames.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/PlaceDetailTests -only-testing:ProvenenciaTests/EventDetailTests -only-testing:ProvenenciaTests/DateRowDisplayTests` passes (T-10 to T-13).

**STEP-7 — The dogfood script**
Files: `bin/s20-33-place-as-of/main.go` *(new, uncommitted)*.
Do: D-12. Expected changes: updates of the `as_of`, `start_date` and `end_date` property descriptions; a create of the `place`–`as_of` binding at 3; an update of `place`–`place_picture`'s `sort_order` 3 → 4. Make an old project with the app built from `5f5e797` (`git worktree add`), or by that tree's `onboarding` create path; run the script on a copy, then again (the second run lists none). The script must pass `go vet`, since `go test ./...` compiles it; delete it from the tree after its runs.
Check: the source and the two runs' output in the PR body.

**STEP-8 — Docs and version**
Files: `docs/structured-date-model.md` (a Place is dated by the rule with no occurrence; the keys are `vocabkey`'s dating table; a period window leaves an unreadable side open; the Period row reads as the Date row); `docs/conclusion-reconciliation.md` ("Periods live on Places": as-ofs, and chains read the dating); `.agents/skills/add-date-value/SKILL.md` (`vocabkey.DatingKeysOf`, not `Rules.EventPeriod`; `PeriodWindow` beside `DatingWindow`); `VERSION`, `core/version.go`, `MARKETING_VERSION` (0.87.0); `docs/deployment-plan/spike-20/completed.md`, the map row, this plan, the brief to `docs/deployment-plan/spike-20/design/archive/` *(new)*, `design/README.md`.
Do: per the Definition of done.
Check: `scripts/lint.sh` prints `lint: PASS`.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/database/subjectvocab/subjectvocab_test.go` `TestPlaceBindsAsOf` *(new)*; `TestInstallMatchesRegistry` stays green | New catalog → `place` binds `as_of` locked at 3, `place_picture` at 4; the three descriptions are D-11's | AC-1.9 |
| T-2 | Go | `core/database/subjectvocab/vocabkey_test.go` `TestDatingKeysAreBound` *(new)* | Each of `DatingKinds()` → `seedBindings` binds each non-empty key to it | AC-4.2 |
| T-3 | Go | `placechains_internal_test.go` `TestPeriodWindowAndLinkMembership` (on datings) | Today's cases unchanged; as-of 1850 only → open both; start 1860 + as-of 1850 → low open; start 1801 + as-of 1871 → low 1801, high open; as-of 1850 + end 1901 → high 1901; end 1900 + as-of 1950 → high open; phrase start + end 1900 → low open, high 31 Dec 1900 | AC-2.5, D-4 |
| T-4 | Go | `placechains_internal_test.go` `TestChainQueryDateReadsTheDating` *(new)* | end 1900 → 1900; end 1900 + as-of 1950 → today | AC-2.4 |
| T-5 | Go | `placechains_test.go` `TestAsOfOpensAPlacesPeriod` *(new)* | Lilienthal start 1860 + as-of 1850, undated part of Hanover 1814–1866 → `ParentsAtDate(1855)` = [Kingdom of Hanover]; without the as-of → [] | AC-2.1, AC-2.2 |
| T-6 | Go | `placechains_test.go` `TestAsOfPlaceFoldsAnEventAtItsDate` *(new)*, as `TestBirthLocationsFoldWhenPartOf` | Birth 1855 at T-5's Lilienthal → place chain Lilienthal, Kingdom of Hanover | AC-2.3 |
| T-7 | Go | `placechains_test.go` `TestPlaceSummaryParentsAndPeriod` (extended) | Start 1834 → span, properties [start, end]; Lilienthal with as-of 1871 too → as-of dating 1850–1871, [start, as_of, end]; undated → [start, end, as_of] | AC-1.1, AC-1.2, D-8 |
| T-8 | Go | `TestAttachPlaceRelationships` (extended); `TestMembershipDatesByDay`, `TestMembershipDatesByDayBranches` (inputs `DatingOf(nil, start, end, nil)`, cases kept) | Predecessor as-of 1820 → its dating as-of 1820; link 1791–1841 → span; undated link, part as-of 1850, whole 1814–1866 → span 1814–1866 | AC-3.1, AC-3.2, AC-3.4 |
| T-9 | Go | `api/ffi/handlers/conclusion_summaries_test.go` (place case) | A Place's `dating`, `dating_properties` and a relationship's `dating` on the wire | D-6 |
| T-10 | Swift | `PlaceDetailTests` `periodRowReadsAnAsOfDating` *(new)* | AC-1.1 to AC-1.4 data → their leads and lines | AC-1.1, AC-1.2, AC-1.3, AC-1.4 |
| T-11 | Swift | `PlaceDetailTests` `periodAndRelationshipsFillFromTheSummary` (rewritten), `periodAndRelationshipsAreStatedEmpty` (kept) | "1834–1867"; start only → field row "from 1834"; related "1791–1841", "from 1867"; empty as today | AC-1.5 to AC-1.7, AC-3.2, AC-3.3 |
| T-12 | Swift | `PlaceDetailTests` `aRelatedPlaceReadsItsAsOf` *(new)* | Predecessor as-of 1820 → "as of 1820"; spoken label ends ", as of 1820" | AC-3.1, PP-6 |
| T-13 | Swift | `PlaceDetailTests` `periodSheetHoldsTheAsOfRecords` *(new)* | Start and as-of fields with records → both in the row's provenance records | AC-1.8 |
| T-14 | Go | `core/vocabkey/vocabkey_test.go` `TestDatingKeysOf` *(new)* | AC-4.1's four rows; `person` → false | AC-4.1 |
| T-15 | Go | `core/database/persondetail/window_test.go` `TestMembershipWindow` (extended) | Born 1840, start "in the spring", end 1870 → 1 Jan 1840 … 31 Dec 1870; today's cases unchanged | AC-5.1, AC-5.2 |
| T-16 | Go | `conclusionsummaries/dating_test.go` `TestPeriodWindow` *(new)* | Occurrence 1850 at 0 → 1850; abt 1850 at 2 → 1848–1852; span with phrase high → high open; as-of open sides → open | D-4 |

AC-4.3 holds by STEP-2's check (`matchregistry` and `subjectcompare` tests unchanged). Must stay green: everything `scripts/gate.sh` runs; most at risk: `conclusionsummaries`, `persondetail`, `EventDetailTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (perf.sh runs `go-perf` and `swift-perf` by what the branch changes (`scripts/perf.sh --help`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left (`PlacePeriodDisplay`, `EventDating`, `CatalogEventDating`, `EventPeriod` as a dating source, `event period registry`, `periodWindow`), and Go comments under `core/` that name `EventPeriod` as a dating source; `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together): 0.87.0
- [ ] The dogfood script's source and its two runs' output are in the PR body; the script is not committed
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to spike-20/design/archive/ and spike-20/design/README.md updated
- [ ] Domain docs updated: structured-date-model.md, conclusion-reconciliation.md, seeded-vocabulary.md §3.3; add-date-value skill
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

Run the dogfood script on a copy of a project made before this PR, then open it.


1. (AC-1.1, AC-1.8) On an Evidence graph, record on a Place "Lilienthal" an As of of 1850 from a gazetteer; promote it. The Place page's Period row reads "as of 1850" with no lines under it; its sheet shows the gazetteer's record.
2. (AC-1.2) Record a Start date of 1860 and an As of of 1871 from other Sources. The row reads "as of 1850–1871" with lines "from 1860", "as of 1850", "as of 1871".
3. (AC-2.1, AC-2.3) Link Lilienthal part of "Kingdom of Hanover" (start 1814, end 1866) and record a birth in 1855 at Lilienthal. The birth's place reads "Lilienthal, Kingdom of Hanover"; remove the as-ofs and it reads "Lilienthal".
4. (AC-1.5, AC-1.6, AC-3.2, AC-3.3) A Place with a start and an end reads "1834–1867"; with a start only, "from 1834"; its related places read "1791–1841" and "from 1867".
5. (AC-3.1) A predecessor with only an As of of 1820 reads "as of 1820" in Succession.
6. (PP-W1) At a pane of 1600pt and wider, the page is arranged as before. Each view matches the board's frames at Regular and Wide.
7. (AC-1.9) The Properties page shows As of on Place, locked, after End date; As of, Start date and End date read D-11's descriptions.
8. (AC-5.1) A person born 1840 with a membership from "in the spring" until 1870 shows the organization's 1865 event on the Timeline, through the membership.
9. (AC-4.4) `rg '\bEventDating(Kind|Role|Property)?\b|EVENT_DATING_|CatalogEventDating|eventDating(Proto|PropertiesProto|Roles|Kinds)\b' api core macos/App macos/ProvenenciaTests -g '!*.pb.*'` prints nothing.
10. VoiceOver on the Period row and a related row reads the lead, the lines and the date line.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| Moving the Event Date row changes the Event page | `EventDetailTests` pass unchanged (STEP-6 check) |
| A Place with a phrase-only side changes its chain | D-4 and T-3's phrase case |
| The rename touches many files | STEP-1 alone, with no behavior change in its diff |
| The display cache serves a Place's old period | Place entries and displays drop on their node key, which an as-of edit changes (§ 6 Scale) |

**Stop and report if:**

- A § 4 row no longer matches `main`.
- T-3's or T-15's cases from today fail: the window changes a dating with no as-of and readable sides.
- A `matchregistry` or `subjectcompare` test needs editing in STEP-2 (AC-4.3).
- `subjectvocab.Install` over an existing catalog lists a change outside STEP-7's list.
- The board's frames and § 2.1 of the brief disagree on a lead or line.

## 12. Open questions

None.

## 13. PR

**Title:** S20-33 — A Place's period reads its as-ofs
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; the dogfood script and its runs; `Plan: docs/deployment-plan/spike-20/prs/S20-33-place-period-as-ofs.md`.
