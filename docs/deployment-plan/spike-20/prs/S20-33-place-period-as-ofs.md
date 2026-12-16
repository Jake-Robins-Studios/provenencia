# S20-33 — A Place's period reads its as-ofs

**Status:** Blocked — on board S20-D6
**Spike / slice:** Spike 20 · Batch 13 — A Place known to exist at a date
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** [S20-D6](../design/S20-D6-place-period-as-ofs.md), board not yet agreed
**Board:** not yet agreed; the brief's **Board** line will name it, and § 6 macOS will describe its frames in words
**Depends on:** S20-D6
**Blocks:** —
**Branch:** `s20-33-place-period-as-ofs`
**Version bump:** minor — a new seeded binding and new wire fields on a Place summary ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-seeded-vocabulary`](../../../../.agents/skills/add-seeded-vocabulary/SKILL.md), [`add-date-value`](../../../../.agents/skills/add-date-value/SKILL.md), [`add-match-rule`](../../../../.agents/skills/add-match-rule/SKILL.md), [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md), [`add-ui-component`](../../../../.agents/skills/add-ui-component/SKILL.md), [`add-localized-string`](../../../../.agents/skills/add-localized-string/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md)
**Rules that bind:** `.cursor/rules/go-tests.mdc`, `.cursor/rules/seeded-vocabulary.mdc`, `.cursor/rules/date-values.mdc`, `.cursor/rules/match-rules.mdc`, `.cursor/rules/ffi-handlers.mdc`, `.cursor/rules/macos-client.mdc`, `.cursor/rules/macos-l10n.mdc`, `.cursor/rules/design-system-layers.mdc`, `.cursor/rules/swift-tests.mdc`, `.cursor/rules/versioning.mdc`
**Context:** working rules (Batch 13) in [`../deployment-plan.md`](../deployment-plan.md#batch-13--a-place-known-to-exist-at-a-date); the map's [S20-33 scope entry](../deployment-plan.md#s20-33--a-places-period-reads-its-as-ofs); the dating rule in [`structured-date-model.md`](../../../structured-date-model.md) (the paragraphs on an event's dating); "Periods live on Places" in [`conclusion-reconciliation.md`](../../../conclusion-reconciliation.md); [`seeded-vocabulary.md`](../../../seeded-vocabulary.md) §3.3; bar 25
**Planned:** 2026-12-16 against `main` @ `5f5e797`
**Review:** — (not reviewed yet)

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

A researcher can record that a Place existed on a day: a gazetteer lists the village in 1850, so the Place records **As of** 1850. Today a Place has only a start and an end, so a village first seen in a gazetteer has no period at all, or a start date that is really only the first record of it. After this PR a Place's period is read by the rule that dates an Event: an as-of bounds a side no start or end closes, and a start or end it falls outside gives way to it. The period that decides a chain at a date reads the as-ofs, so a person born there in 1855 shows the chain that held in 1855 even when the Place's recorded start is 1860. The Place page's Period row and its related places' lines show the dating as the Event page's Date row does.

**Why now.** Batch 13 (pulled from the ideas folder's event as-of follow-ups, 2026-12-16).

**What stays.** A Place with a start and an end reads, chains and folds as today. Promote compares Places as today: nothing compares two Places' periods. The Places list shows no period.

## 2. User stories

**US-1.** As a researcher, when a record shows a Place existed on a day, I record it as As of on the Place and the Place page's Period row says so, so that a place I know only from a gazetteer has a period.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | A Place with only as-of 1850 | Period row lead "as of 1850"; listed line "as of 1850" |
| AC-1.2 | Start 1860, as-ofs 1850 and 1871 | Lead "as of 1850–1871"; lines "from 1860", "as of 1850", "as of 1871" |
| AC-1.3 | Start 1801, as-of 1871 | Lead "from 1801, as of 1871"; lines "from 1801", "as of 1871" |
| AC-1.4 | Start 1834 and end 1867, no as-of | Lead "1834–1867" |
| AC-1.5 | Start 1834 only | The start field's own row relabeled "Period", its value "from 1834" |
| AC-1.6 | No start, end or as-of | Lead empty; "No period recorded" |
| AC-1.7 | A Place with as-of 1850 | Its sheet holds the as-of records beside any start and end records |
| AC-1.8 | A new catalog | `place` binds `as_of` (date, multiple, locked), after `end_date`; the As of Property's description names a place |

**US-2.** As a researcher, when a Place's start is later than a record that shows it existed, chains at a date follow the record, so that a person born there before the recorded start shows where the Place belonged then.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | Lilienthal: start 1860, as-of 1850; an undated part-of link to Kingdom of Hanover (1814–1866) | Chain of Lilienthal at 1855: Kingdom of Hanover |
| AC-2.2 | The same Lilienthal without its as-of | Chain at 1855: none (as today) |
| AC-2.3 | A birth in 1855 located at Lilienthal (start 1860, as-of 1850) | The event's place reads "Lilienthal, Kingdom of Hanover" |
| AC-2.4 | A Place with end 1900 and as-of 1950 | Its own chain is read at today (the end gave way); with end 1900 alone, at 1900 (as today) |
| AC-2.5 | A phrase-only start and an end of 1900, no as-of | Period open before, closed at 31 Dec 1900 (as today) |

**US-3.** As a researcher, on a Place page each related place's line reads its date the way the Event page does.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-3.1 | A predecessor with only as-of 1820 | Its line reads "as of 1820" |
| AC-3.2 | A part-of link dated 1791–1841 | Its line reads "1791–1841" |
| AC-3.3 | A part-of link dated from 1867 | Its line reads "from 1867" |
| AC-3.4 | An undated part-of link; the part is as-of 1850 only, the whole 1814–1866 | Its line reads "1814–1866" (closed sides of each period overlap) |

**US-4.** As a contributor, the Properties that date a record are declared once per kind, and every reader of a dating reads that declaration.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-4.1 | `vocabkey.Dating` for `event`, `organization_membership`, `place` | Event and membership: date, start_date, end_date, as_of; place: no occurrence, start_date, end_date, as_of |
| AC-4.2 | Any kind in the dating table | The seed binds each of its keys to that kind |
| AC-4.3 | Two Places compared in Promote | Scores as before: no Place entry in `subject.Periods` |

## 3. Scope

| In | Covered by |
| --- | --- |
| The dating table in `vocabkey`; the match registry's Event period, the summaries, the graph's event titles and the person detail readers read it | STEP-1, AC-4.1, AC-4.3 |
| `place as_of` in the seed; the As of description; the guard test over the dating table | STEP-2, AC-1.8, AC-4.2 |
| A Place's dating, period window, chain date and membership ends read through the dating rule | STEP-3, AC-2.1 to AC-2.5, AC-3.4 |
| The Place summary's dating and its Properties; a related place's dating | STEP-3, STEP-4, AC-1.x, AC-3.x |
| The wire carries both (`EventDating`, `EventDatingProperty`) | STEP-4 |
| The Period row reads the dating as the Event Date row does (PP-1 to PP-4, PP-6) | STEP-5, STEP-6, AC-1.1 to AC-1.7 |
| A related place's line reads its dating (PP-5, PP-6) | STEP-6, AC-3.1 to AC-3.3 |
| PP-W1: the page at Wide as today | STEP-6, manual check |
| The one-off dogfood script | STEP-7 |
| Docs and version | STEP-8 |

| Out | Home |
| --- | --- |
| Hiding the as-of on instantaneous event types | not planned (Batch 13's last rule: descoped) |
| Promote comparing two Places by period | not planned (the map's S20-33 entry) |
| A period column on the Places list | not planned (the list shows no period) |
| Renaming `EventDating` / `CatalogEventDating` to a kind-neutral name | not planned: the names are wire and test names on every Event reader; the comments say what they cover |
| A dating for Organizations | not planned; a row in the dating table when it is |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Dating keys | `core/subjectcompare/subjectcompare.go` `Rules.EventPeriod` | Display readers take the four keys from the match registry; a Place has no entry and gets none (TestRegistry's "period lead … has no Weights entry" forbids one) |
| | `core/matchregistry/subject.go` `defaultSubject` `Periods` | Event entry spells the keys as literals |
| | `core/database/conclusionsummaries/compose.go` `eventLead, eventPeriod`, `datingPropertiesByKind`, `eventDating`, `HandleDating` | Event-only; `HandleDating` reads a membership by the Event's keys |
| | `core/database/grapheventtitles/grapheventtitles.go` `eventLead, eventPeriod` | Same borrow; its only `matchregistry` use |
| | `core/database/persondetail/{members,affiliations,timeline}.go` | Call `HandleDating(c, n)` for memberships and events |
| Seed | `core/database/subjectvocab/registry.go` `seedProperties` (`as_of`), `seedBindings` (place) | `as_of`'s description names only an event; `place` binds toponym 0, start 1, end 2, picture 3 |
| Place shell | `compose.go` `placeShell` | Reads start and end into `PlaceSummary.StartDate/EndDate`; no as-of |
| Period | `core/database/conclusionsummaries/placechains.go` `periodWindow(start, end)`, `linkMembership`, `chainQueryDate`, `membershipDates`, `AttachPlaceRelationships`; `placeentries.go` `fillPlaceEntries` | Read the two fields, so an as-of could never open a side |
| Summary types | `core/database/conclusionsummaries/places.go` `PlaceSummary`, `PlaceRelationship` | Two date fields each |
| Wire | `api/proto/engine.proto` `PlaceSummary` 3, 4; `PlaceRelationship` 4, 5; `api/ffi/handlers/conclusion_summaries.go` `placeSummaryProto`, `placeRelationshipProto` | Two dates |
| Swift model | `macos/App/Platform/GenealogyStore.swift` `CatalogPlaceSummary`, `CatalogPlaceRelationship`; `GoStore.swift` `mapPlaceSummary`, `mapPlaceRelationship` | `startDate`, `endDate` |
| Period row | `macos/App/Features/Conclusions/PlaceDetailContent.swift` `periodRow` | `.spanning` over start and end fields with `PlacePeriodDisplay` |
| Related line | `PlaceRelationshipRow.swift` `spanText`, `PlacePeriodDisplay` | Editor date form with `lifeSpan`'s spaced dash |
| Event Date row | `EventDetailContent.swift` `dateRow`, `lines` | The behavior PP-1 to PP-4 ask for, private to the Event page |
| Tests | `core/database/conclusionsummaries/dating_test.go` `TestMembershipBindsTheEventPeriodKeys`; `placechains_internal_test.go` `TestPeriodWindowAndLinkMembership`, `TestMembershipDatesByDay*`; `placechains_test.go` `TestPlaceSummaryParentsAndPeriod`, `TestAttachPlaceRelationships*`; `api/ffi/handlers/conclusion_summaries_test.go` (place dates); `macos/ProvenenciaTests/PlaceDetailTests.swift`, `EventDetailTests.swift` | Read the two-field shape |

**Precedent.** `vocabkey.kindFacts` / `TitleProperty`: a per-kind fact table in the key leaf that display, search and graph titles read; copy its shape for the dating table. S17's membership as-of (the `organization_membership as_of` binding and `TestMembershipBindsTheEventPeriodKeys`): copy the binding row and generalize the test. The Event Date row (`EventDetailContent.dateRow`, S16-42/S16-44): move it, do not rewrite it.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | Which Properties date a kind is one table in `vocabkey` (Codebase fit). Every dating reader reads it; the match registry's Event period is built from its Event row; `EventPeriod()` stays for matching's own readers (`evidencelayer`, `promotealign`) (user, 2026-12-16) | Dating is vocabulary, not matching; one row per kind | A Place entry in `subject.Periods` that matching skips — an exception in the registry's invariant and knob rows that tune nothing |
| D-2 | A Place's dating is `valuecompare.DatingOf(nil, start, end, asOfs)` over kept values, every kept as-of read once (no cap) | Batch 13 rule; as an Event's display dating | — |
| D-3 | `periodWindow(d Dating)`: each side is its date's `DateWindow` bound when the dating closes it and the date reads, else open. A link's own span is `periodWindow(DatingOf(nil, linkStart, linkEnd, nil))` | One window rule; keeps today's result for a phrase-only side | `DatingWindow`: a side with no place borrows the other's, which would close a phrase-only start (AC-2.5) |
| D-4 | `chainQueryDate` and `membershipDates` read the dating's closed ends (`periodEnds`, Codebase fit) | An end an as-of outlives is no end | — |
| D-5 | A related place carries a dating: succession, the other place's; part of and contains, `DatingOf(nil, start, end, nil)` of the membership dates | One display path for every line (Batch 13 rule) | Keeping two dates on the relationship |
| D-6 | `HandleDating(c, n, kind)` takes the kind whose table row it reads; callers pass `vocabkey.Event` or `vocabkey.BridgeOrganizationMembership` | No reader assumes a membership's keys are an Event's | Reading the kind off the node: a vocab lookup for a fact every caller already knows |
| D-7 | `DatingProperties` per kind come from the table: for a kind with no occurrence key, the `DatingOccurrence` list is absent and `DatingNone` lists start, end, as-of | The Period row names no `date` | A Place `date` key |
| D-8 | The wire reuses `EventDating` and `EventDatingProperty`; `PlaceSummary` fields 3–4 and `PlaceRelationship` 4–5 are reserved | Batch 13 rule; same release ships both sides | Parallel Place messages |
| D-9 | The Event Date row's builder moves to a shared row constructor; the Event and Place pages call it | PP-1 to PP-4 are the Event row's rules | A Place copy of `dateRow` |
| D-10 | `as_of` binds to `place` at sort 3, `place_picture` moves to 4, as the Event's `as_of` sits after `end_date` | Event precedent | Appending after the picture |
| D-11 | `as_of`'s description: "A day a record shows the event or membership under way, or the place in existence, from a record made then (an obituary's \"of Town Y\", a directory's year). Not when it began, ended or happened. More than one is allowed." (user, 2026-12-16) | The Property is shared | — |
| D-12 | The dogfood script is a Go program under `/bin/` (gitignored), not committed: it runs `subjectvocab.Install` in one `writes.RunChanges` on the given project, lists the changes, and stops without writing on any change outside D-10 and D-11 unless `-force` | Standing seed rule; `add-seeded-vocabulary` "Install semantics (pinned)" | A migration |

**Rules this plan bends.** Batch 13's first working rule says the period's source is "one entry in `matchregistry`'s `Periods`". D-1 replaces it: the user chose the dating table on 2026-12-16; the map's rule and scope entry are reworded in this planning commit.

## 6. Design

### Codebase fit

Searched: `EventPeriod`, `Dating`, `periodWindow`, `DatingWindow`, `membershipWindow`, `TitleProperty`, `kindFacts`, `dateRow`, `PlacePeriodDisplay`, `DateRowDisplay`.

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `vocabkey.DatingKeys` *(new)* `{Occurrence, Start, End, Samples PropertyKey}` | type | `subjectcompare.Period` | `Period` is matching's (it carries `MaxSamples`); this is the vocabulary it is built from |
| `vocabkey.Dating(kind SubjectType) (DatingKeys, bool)`, `vocabkey.DatingKinds() []SubjectType` *(new)* over an unexported table | func | `vocabkey.TitleProperty` over `kindFacts` | Same shape, a different fact; kinds include a bridge |
| `conclusionsummaries.datingOf(n, v, keys DatingKeys) (Dating, error)` *(new)* | func | `eventDating` | Generalizes it; `eventDating` goes |
| `periodWindow(d valuecompare.Dating) valuecompare.Window` | func (new signature) | `DatingWindow`, `persondetail.membershipWindow` | D-3; the latter reads at about-units and fills open sides from a life |
| `periodEnds(d valuecompare.Dating) (start, end *datevalue.Value)` *(new)* | func | `placedSides` | `placedSides` borrows across sides for order; this returns only closed sides |
| `PlaceSummary.Dating`, `PlaceSummary.DatingProperties`, `PlaceRelationship.Dating` *(new fields)* | field | `EventSummary.Dating`, `DatingProperties` | Same types |
| `datingProperties(kind vocabkey.SubjectType, d valuecompare.DatingKind)` | func (new signature) | `datingProperties(d)` | Per kind (D-7) |
| `PlaceSummary.dating = 17`, `dating_properties = 18`; `PlaceRelationship.dating = 6` *(new)* | proto field | `EventSummary.dating`, `dating_properties` | Same messages (D-8) |
| `CatalogPlaceSummary.dating`, `.datingProperties`; `CatalogPlaceRelationship.dating` *(new)* | Swift field | `CatalogEventSummary` | Same types |
| `ReconciledValueRowModel.dating(id:label:emptyText:dating:properties:fields:locale:)` *(new)* | Swift static | `EventDetailContent.dateRow` | Moved there (D-9) |
| `TestDatingKindsBindTheirKeys` *(new)* | test | `TestMembershipBindsTheEventPeriodKeys` | Replaces it over every kind |

**Builds on.** `vocabkey`'s per-kind fact tables; `valuecompare.DatingOf`; the Event Date row and `DateRowDisplay.line(dating:)`; `subjectvocab.Install`'s upsert of bindings and descriptions.

**Deletes.** `PlaceSummary.StartDate/EndDate`; `PlaceRelationship.StartDate/EndDate`; proto `PlaceSummary.start_date/end_date` and `PlaceRelationship.start_date/end_date` (reserved); `CatalogPlaceSummary.startDate/endDate`, `CatalogPlaceRelationship.startDate/endDate`; `PlacePeriodDisplay`; `EventDetailContent.lines` (moved); `eventLead`, `eventPeriod` and `eventDating` in `conclusionsummaries`; `eventLead`, `eventPeriod` and the `matchregistry` import in `grapheventtitles`; the literal keys in `matchregistry`'s Event period; `TestMembershipBindsTheEventPeriodKeys`.

**Next adds.** A kind that gains a dating (an Organization's existence) is one table row, a seed binding and, where its page shows it, the shared row constructor.

### Reach

| New path or state | Destination | Checked: resets on the new id · handles a missing referent · shows the state |
| --- | --- | --- |
| A Place with as-ofs | `placeShell`, `fillPlaceEntries`, `chainQueryDate`, `AttachPlaceRelationships` | A Place not found keeps `Always()` (`periodOf`); a dating with no placed side gives an open window |
| A Place with an as-of dating on the Place page | `ReconciledValueRowModel.dating` | The Event row's as-of path; a field with no records is skipped as on the Event page |
| An undated Place (no start, end, as-of) | `periodWindow`, Period row | `Always()`; "No period recorded" (AC-1.6) |

### Scale

At the map's Scale (16,000 persons): each Place's kept as-ofs are read once per Place compose, in `placeShell`, which `composePlaces` and `fillPlaceEntries` already call; no new node is read and no read is repeated. `DatingOf` is linear in the as-ofs. The place entries' inputs stay the place's node (`placeInputs`), so an as-of edit drops exactly what a start edit drops today. No cache key, list or loop count changes.

### Edges

- **Assumptions.** `linkMembership` assumes a period window whose open side is `nil`; `periodWindow(d)` keeps that (T-3). `chainQueryDate` assumes an end it reads is the period's last day; `periodEnds` returns no end the dating leaves open (T-4).
- **Neighbors.** Start and end with no as-of: window, chain date and membership ends as today (T-3 keeps today's cases). An as-of inside a start–end span: the span stands (T-3). One as-of with a later start: low side opens (T-3, T-5). An end with a later as-of: high side opens (T-3, T-4).
- **Removed inputs.** An as-of outvoted or deleted is not kept and not read; the dating falls back to start and end (T-5, the same Place without its as-of).
- **Real data.** The dating table has three rows; T-2 runs the guard over each against the shipped seed.
- **Untrusted size.** A crafted Place may record any number of as-ofs: each is read once, as an Event's are; the dating is linear in them and nothing else multiplies (no per-link or per-chain read of them; the window is computed once per entry).

### Schema

None — no catalog change; the binding is seed (D-10, D-12).

### Go core

| Package | Change |
| --- | --- |
| `core/vocabkey` | `DatingKeys`, `Dating`, `DatingKinds` *(new)*: Event and `BridgeOrganizationMembership` `{date, start_date, end_date, as_of}`; Place `{"", start_date, end_date, as_of}` |
| `core/matchregistry` | `defaultSubject` builds the Event `Periods` entry from `vocabkey.Dating(vocabkey.Event)` (lead = `Occurrence`); `MaxSamples` and its comment stay |
| `core/database/subjectvocab` | `as_of` description (D-11); `{place, as_of, 3, Locked}`; `place_picture` → 4 |
| `core/database/conclusionsummaries` | `datingOf`; `HandleDating(c, n, kind)`; per-kind `datingProperties`; `placeShell` sets `Dating` and `DatingProperties`; `periodWindow(d)`, `periodEnds(d)`; `fillPlaceEntries`, `linkMembership`, `chainQueryDate`, `membershipDates`, `AttachPlaceRelationships` read them (D-3 to D-5) |
| `core/database/grapheventtitles` | Reads `vocabkey.Dating(vocabkey.Event)` |
| `core/database/persondetail` | Pass the kind to `HandleDating` (D-6) |

```go
// vocabkey
type DatingKeys struct{ Occurrence, Start, End, Samples PropertyKey }
func Dating(kind SubjectType) (DatingKeys, bool)
func DatingKinds() []SubjectType // sorted

// conclusionsummaries
func HandleDating(c *database.Catalog, n *graphcache.Node, kind vocabkey.SubjectType) (valuecompare.Dating, error)
```

### FFI

`api/proto/engine.proto`:

```proto
message PlaceRelationship {
  reserved 4, 5; reserved "start_date", "end_date";
  EventDating dating = 6; // membership span, or the other place's period
}
message PlaceSummary {
  reserved 3, 4; reserved "start_date", "end_date";
  EventDating dating = 17;
  repeated EventDatingProperty dating_properties = 18;
}
```

`EventDating`'s and `EventDatingProperty`'s comments say they date an event, a membership or a place. Handler: `placeSummaryProto` and `placeRelationshipProto` call `eventDatingProto` and `eventDatingPropertiesProto`. Regenerate with `./scripts/generate-proto.sh`.

### macOS

Board: S20-D6, not yet agreed. When it is, this section gains a sentence per frame.

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Period row (PP-1 to PP-4, PP-6) | `ReconciledValueRowModel.dating` | `macos/App/Features/Conclusions/ReconciledValueRowModel.swift` | `PlaceDetailContent.periodRow` calls it with id `period`, `L10n.Conclusions.placePeriod`, `emptyPlacePeriod`, the summary's dating and properties, the detail's fields |
| Event Date row | `ReconciledValueRowModel.dating` | same | `EventDetailContent.dateRow` calls it with id `date`; behavior unchanged |
| Related line (PP-5, PP-6) | `PlaceRelationshipRow` | `PlaceRelationshipRow.swift` | `spanText` = `DateRowDisplay.line(dating: relationship.dating)` |
| Model | `CatalogPlaceSummary`, `CatalogPlaceRelationship` | `GenealogyStore.swift`; mapped in `GoStore.swift` by `mapEventDating`, `mapEventDatingProperty` | `FakeStore` builds no Place dates: nothing to change |

States: empty is the row's empty sentence; no loading or error state changes. Accessibility: the row's label as the Event Date row's; the related row's label already joins its line.

### Strings

No new key. Comments updated (`add-localized-string`, L10n and `Localizable.xcstrings` together): `dates.row.asOf`, `dates.row.asOfRange`, `dates.row.fromAsOf`, `dates.row.asOfUntil`, `dates.row.span` name a Place beside an Event and a membership; `conclusions.life.span` drops "a Place's period and its related places' periods".

## 7. Steps

**STEP-1 — Declare the dating table and read it**
Files: `core/vocabkey/vocabkey.go`, `vocabkey_test.go`; `core/matchregistry/subject.go`; `core/database/conclusionsummaries/compose.go`, `dating_test.go`; `core/database/grapheventtitles/grapheventtitles.go`; `core/database/persondetail/members.go`, `affiliations.go`, `timeline.go`. Skill: `add-match-rule`, `add-date-value`.
Do: D-1, D-6, D-7 with the Event and membership rows; `TestDatingKindsBindTheirKeys` replaces the membership test. The Place row joins the table in STEP-2, with its binding.
Check: `scripts/test.sh go ./core/vocabkey ./core/matchregistry ./core/database/conclusionsummaries ./core/database/grapheventtitles ./core/database/persondetail` passes with no other test edited.

**STEP-2 — Bind As of to Place**
Files: `core/database/subjectvocab/registry.go` and its tests; `docs/seeded-vocabulary.md` §3.3. Skill: `add-seeded-vocabulary`.
Do: D-10, D-11; the Place row in the dating table.
Check: `scripts/test.sh go ./core/database/subjectvocab ./core/database/conclusionsummaries` passes (T-1, T-2).

**STEP-3 — Date a Place by the dating rule**
Files: `core/database/conclusionsummaries/places.go`, `compose.go`, `placechains.go`, `placeentries.go` and their tests.
Do: D-2 to D-5, D-7 for Places.
Check: `scripts/test.sh go ./core/database/conclusionsummaries ./core/database/persondetail` passes (T-3 to T-8).

**STEP-4 — Send the dating**
Files: `api/proto/engine.proto`, generated code, `api/ffi/handlers/conclusion_summaries.go`, `conclusion_summaries_test.go`. Skill: `add-ffi-handler`.
Do: D-8; `./scripts/generate-proto.sh`.
Check: `scripts/test.sh go ./api/...` passes (T-9).

**STEP-5 — Carry it in the client**
Files: `macos/App/Platform/GenealogyStore.swift`, `GoStore.swift`; every test that builds a Place summary or relationship with dates.
Do: the model rows in § 6 macOS.
Check: the app builds; `scripts/test.sh swift -only-testing:ProvenenciaTests/PlaceDetailTests` compiles (the period assertions are STEP-6's).

**STEP-6 — The Period row and the related lines**
Files: `ReconciledValueRowModel.swift`, `EventDetailContent.swift`, `PlaceDetailContent.swift`, `PlaceRelationshipRow.swift`, `L10n.swift`, `Localizable.xcstrings`; `PlaceDetailTests.swift`. Skills: `add-ui-component`, `add-localized-string`, `add-swift-test`.
Do: D-9; the macOS and Strings rows; delete `PlacePeriodDisplay`; the board's frames (PP-1 to PP-6, PP-W1).
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/PlaceDetailTests -only-testing:ProvenenciaTests/EventDetailTests -only-testing:ProvenenciaTests/DateRowDisplayTests` passes (T-10 to T-13).

**STEP-7 — The dogfood script**
Files: `bin/s20-33-place-as-of/main.go` *(new, uncommitted: `/bin/` is gitignored)*.
Do: D-12. Expected changes: an update of the `as_of` property's description; a create of the `place`–`as_of` binding at 3; an update of the `place`–`place_picture` binding's `sort_order` 3 → 4. Run it on a catalog made before STEP-2 (a test catalog from `main`), then twice more: the second run lists none.
Check: output of the three runs in the PR body; the script's source in the PR body under "Dogfood script".

**STEP-8 — Docs and version**
Files: `docs/structured-date-model.md` (the dating paragraphs: a Place is dated by the rule, with no occurrence; the keys come from `vocabkey`'s dating table, not the "event period registry"; a Place page's Period row reads as the Date row); `docs/conclusion-reconciliation.md` ("Periods live on Places": a period's as-ofs, and that chains read the dating); `.agents/skills/add-date-value/SKILL.md` (the dating's keys: `vocabkey.Dating`, not `Rules.EventPeriod`); `VERSION`, `core/version.go`, `MARKETING_VERSION` (0.87.0); `completed.md`, `deployment-plan.md` (map row), this plan (status, Landed note), the brief to `docs/deployment-plan/spike-20/design/archive/` *(new)* and `design/README.md`.
Do: per the Definition of done.
Check: `scripts/lint.sh` prints `lint: PASS`.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/database/subjectvocab/subjectvocab_test.go` `TestPlaceBindsAsOf` *(new)*; `TestInstallMatchesRegistry` stays green | New catalog → `place` binds `as_of` locked at 3, `place_picture` at 4; `as_of`'s description is D-11's | AC-1.8 |
| T-2 | Go | `conclusionsummaries/dating_test.go` `TestDatingKindsBindTheirKeys` *(new)* | Each of `vocabkey.DatingKinds()` → the seed binds every non-empty key of its row | AC-4.2 |
| T-3 | Go | `placechains_internal_test.go` `TestPeriodWindowAndLinkMembership` (rewritten on `periodWindow(d)`) | Today's cases unchanged; as-of 1850 only → open both; start 1860 + as-of 1850 → low open; start 1801 + as-of 1871 → low 1801, high open; as-of 1850 + end 1901 → low open, high 1901; end 1900 + as-of 1950 → high open; phrase start + end 1900 → low open, high 31 Dec 1900 | AC-2.5, D-3 |
| T-4 | Go | `placechains_internal_test.go` `TestChainQueryDateReadsTheDating` *(new)* | end 1900 → 1900; end 1900 + as-of 1950 → today | AC-2.4 |
| T-5 | Go | `placechains_test.go` `TestAsOfOpensAPlacesPeriod` *(new)* | Lilienthal start 1860 + as-of 1850, undated part of Hanover 1814–1866 → `ParentsAtDate(1855)` = [Kingdom of Hanover]; without the as-of → [] | AC-2.1, AC-2.2 |
| T-6 | Go | `placechains_test.go` `TestAsOfPlaceFoldsAnEventAtItsDate` *(new)*, after `TestBirthLocationsFoldWhenPartOf` | Birth 1855 at T-5's Lilienthal → the event's place chain is Lilienthal, Kingdom of Hanover | AC-2.3 |
| T-7 | Go | `placechains_test.go` `TestPlaceSummaryParentsAndPeriod` (extended) | Start 1834 → `Dating` span low 1834, `DatingProperties` [start, end]; Lilienthal → as-of dating low 1850 high 1871 open both, properties [start, as_of, end]; undated → [start, end, as_of] | AC-1.1, AC-1.2, D-7 |
| T-8 | Go | `placechains_test.go` `TestAttachPlaceRelationships` (extended) and `placechains_internal_test.go` `TestMembershipDatesByDay*` (on `periodEnds`) | Predecessor as-of 1820 only → its `Dating` as-of low 1820; part-of link 1791–1841 → span; undated link, part as-of 1850, whole 1814–1866 → span 1814–1866 | AC-3.1, AC-3.2, AC-3.4 |
| T-9 | Go | `api/ffi/handlers/conclusion_summaries_test.go` (the place-row case) | A Place summary's `dating` and `dating_properties` on the wire; a relationship's `dating` | D-8 |
| T-10 | Swift | `PlaceDetailTests` `periodRowReadsAnAsOfDating` *(new)* | AC-1.1, AC-1.2, AC-1.3 data → the leads and listed lines in § 2 | AC-1.1 to AC-1.3 |
| T-11 | Swift | `PlaceDetailTests` `periodAndRelationshipsFillFromTheSummary` (rewritten), `periodAndRelationshipsAreStatedEmpty` (kept) | Span "1834–1867"; start only → the field's row "from 1834"; related lines "1791–1841", "from 1867"; empty as today | AC-1.4 to AC-1.6, AC-3.2, AC-3.3 |
| T-12 | Swift | `PlaceDetailTests` `aRelatedPlaceReadsItsAsOf` *(new)* | Predecessor as-of 1820 → line "as of 1820"; spoken label ends ", as of 1820" | AC-3.1, PP-6 |
| T-13 | Swift | `PlaceDetailTests` `periodSheetHoldsTheAsOfRecords` *(new)* | Start and as-of fields with records → the row's provenance records include both | AC-1.7 |

| T-14 | Go | `core/vocabkey/vocabkey_test.go` `TestDating` *(new)* | `event`, `organization_membership` → date, start_date, end_date, as_of; `place` → no occurrence, start_date, end_date, as_of; `person` → false | AC-4.1 |

AC-4.3 holds by STEP-1's check: `matchregistry` and `subjectcompare` tests pass unchanged. Must stay green: everything `scripts/gate.sh` runs; most at risk: `conclusionsummaries`, `persondetail`, `EventDetailTests`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (perf.sh runs `go-perf` and `swift-perf` by what the branch changes (`scripts/perf.sh --help`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left (`PlacePeriodDisplay`, `EventPeriod` as a dating source, `event period registry`, `periodWindow(start`); `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together): 0.87.0
- [ ] The dogfood script's source and its three runs' output are in the PR body; the script is not committed
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to spike-20/design/archive/ and spike-20/design/README.md updated
- [ ] Domain docs updated: structured-date-model.md, conclusion-reconciliation.md, seeded-vocabulary.md §3.3; add-date-value skill
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

Run the dogfood script on a copy of a project made before this PR, then open it.

1. (AC-1.1, AC-1.7) On an Evidence graph, record on a Place "Lilienthal" an As of of 1850 from a gazetteer; promote it. The Place page's Period row reads "as of 1850", with the line "as of 1850"; its sheet shows the gazetteer's record.
2. (AC-1.2) Record a Start date of 1860 and an As of of 1871 from other Sources. The row reads "as of 1850–1871" with lines "from 1860", "as of 1850", "as of 1871".
3. (AC-2.1, AC-2.3) Link Lilienthal part of "Kingdom of Hanover" (start 1814, end 1866) and record a birth in 1855 at Lilienthal. The birth's place reads "Lilienthal, Kingdom of Hanover"; remove the as-ofs and it reads "Lilienthal".
4. (AC-1.4, AC-1.5, AC-3.2, AC-3.3) A Place with a start and an end reads "1834–1867"; with a start only, "from 1834"; its related places read "1791–1841" and "from 1867".
5. (AC-3.1) A predecessor with only an As of of 1820 reads "as of 1820" in Succession.
6. (PP-W1) At a pane of 1600pt and wider, the page is arranged as before. Each view matches the board's frames at Regular and Wide.
7. (AC-1.8) The Properties page shows As of on Place, locked, after End date, with the reworded description.
8. VoiceOver on the Period row and a related row reads the lead, the lines and the date line.

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| Moving the Event Date row changes the Event page | `EventDetailTests` pass unchanged (STEP-6 check) |
| A Place with a phrase-only side changes its chain | D-3 and T-3's phrase case |
| The display cache serves a Place's old period | Place entries and displays drop on their node key, which an as-of edit changes (§ 6 Scale) |

**Stop and report if:**

- `placeShell`, `periodWindow`, `chainQueryDate` or `membershipDates` no longer matches § 4.
- T-3's cases from today fail with D-3's window: the new rule changes a Place with no as-of.
- A `matchregistry` or `subjectcompare` test needs editing in STEP-1 beyond the Event entry's construction (AC-4.3).
- `subjectvocab.Install` over an existing catalog lists a change outside STEP-7's three.
- The board's frames and § 2.1 of the brief disagree on a lead or line.

## 12. Open questions

None.

## 13. PR

**Title:** S20-33 — A Place's period reads its as-ofs
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; the dogfood script and its runs; `Plan: docs/deployment-plan/spike-20/prs/S20-33-place-period-as-ofs.md`.
