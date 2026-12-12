# S20-14 — An event's title has one builder and one count rule

**Status:** Landed in #1272 (2026-12-11)
**Landed:** Base `a1597cb`. The version bump is 0.84.1 to 0.84.2 (`main` had moved from the plan's 0.82.4). Tests the Steps did not name: `TestOrganizationsReadInNameOrder` and `TestTitlesDoNotReadObservationOrder` in `grapheventtitles_test.go`, `TestEventTitleProtoCarriesSubjects` in `conclusion_summaries_test.go`, and `aSubjectWithNeitherNameNorTextIsUnnamed` in `EventTitleDisplayTests.swift`. Title order and the kept-names text rule live in `conclusiontitle` (`Key`, `TitleKey`, `SortByKey`, `SortByTitle`, `KeptNamesText`), and `Choose` sorts organizations with `conclusiontitle.SortByTitle`; `conclusionsummaries.ListKey` is an alias of `conclusiontitle.Key`, and `SortKey` holds its collator behind a mutex. Also `TestNegativeToponymWithLowestRefDoesNotTitle`. The graph keeps each dating slot as a `dateSlot` carrying its ref.
**Spike / slice:** Spike 20 · Slice 6 — Kinds are data
**Map row:** [`../deployment-plan.md`](../deployment-plan.md#pr-map)
**Brief:** — (no chrome change: every title reads the same words; only the rule's plumbing moves)
**Board:** —
**Depends on:** —
**Blocks:** —
**Branch:** `s20-14-event-title-one-builder`
**Version bump:** patch — a rework of shipped engine and wire code with one ordering fix, as S20-13 took ([`docs/versioning.md`](../../../versioning.md))
**Skills to load:** [`add-ffi-handler`](../../../../.agents/skills/add-ffi-handler/SKILL.md), [`add-swift-test`](../../../../.agents/skills/add-swift-test/SKILL.md), [`add-seeded-vocabulary`](../../../../.agents/skills/add-seeded-vocabulary/SKILL.md) ("Adding a primary kind" only)
**Rules that bind:** `.cursor/rules/go-tests.mdc`, `.cursor/rules/swift-tests.mdc`
**Context:** audit [M12 (c), L1, L14](../app-audit.md#m12--a-kind-is-still-a-hand-kept-entry-in-three-places); working rules "(Batch 6) An event's organizations read in name order", "(Batch 6) These PRs change how kinds are listed, not what the app does" and "(Batch 6) The event title rule's product questions stay in the review"; the map's [S20-14 scope entry](../deployment-plan.md#s20-14--an-events-title-has-one-builder-and-one-count-rule); [`docs/ideas/event-titles-review.md`](../../../ideas/event-titles-review.md); [`macos-client-patterns.md`](../../../macos-client-patterns.md) "Go returns structures; Swift makes text"
**Planned:** 2026-12-11 against `main` @ `2355d3f`
**Review:** [`S20-14-event-title-one-builder.review.md`](S20-14-event-title-one-builder.review.md) — Fits with changes / Ready with changes, 2 rounds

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

An Event's generated title ("Residence of Acme and Bolt") is chosen in `core/eventtitle`, but its parts are gathered twice, by the graph card and by the list summary, each with its own name-else-label rule, place pick, de-duplication and organization order. The count rule is written once for people and again for organizations in Go, the proto, the handler, search and Swift. This PR gives `eventtitle` the one builder (`Choose` takes the layer's facts and fills `Parts`) and one count rule (one, a couple, et al.) over one subjects list. An event's organizations read in name order everywhere (user, 2026-12-11). Search's English match text moves beside the rule, and the graph card stops reading a place's toponym, or any first Observation, through the slice's order.

**Why now.** Batch 6 of Spike 20 (audit M12 (c), L1, L14): the title rule is one of the three hand-kept kind lists left.

**What stays.** Every title reads the same words. The one visible change is the fix L1 asks for: two or more organizations in a title read in name order, the order the Organizations list uses, on the graph card, the list, the Event page, Promote and search. A card's graph ref (`COR-…`) and its record's ref (`ORG-…`) are unrelated, so no ref order could make the card and the record agree.

## 2. User stories

**US-1.** As a researcher, when an event has two organizations, I read them in the same order on its graph card, in the Events list, on its page and in search, so that the card and the record do not look like two events.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | A residence with organizations Bolt (graph ref `COR-0A1B2`, record ref `ORG-0B2C3`) and acme (`COR-7XY4Z`, `ORG-1C3D4`), Bolt's participation linked first | The card, the list row and the Event page all read "Residence of acme and Bolt": case and accents do not count, as in the Organizations list |
| AC-1.2 | The same event, searched for "Residence of acme and Bolt" | The event is a hit; its match text reads "Residence of acme and Bolt" |
| AC-1.4 | Two organizations both named "Smith household" | Ties break by the lower-cased ref; the title reads "Residence of Smith household and Smith household" on each surface |
| AC-1.3 | Every other event: one, two or three subject people; one organization, or several already in name order; a recorded name; a research or card label; type at place; type only; ref only | The title reads as before: "Birth of James Robins", "Marriage of James and Mary", "Residence of A et al.", "Residence of Acme", "Residence of Acme et al.", "The Great Fire", *the label*, "Fire at York", "Unspecified fire", the ref |

**US-2.** As a contributor, I find the event title rule once, with no list of participant kinds beside each count, so that a new participant kind is one list in the facts and one line in `Choose`'s pick, and nothing in the wire, search or Swift.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | `eventtitle.Rules()` | Eight rules: `recorded_name`, `label`, `one`, `couple`, `et_al`, `type_at_place`, `type`, `ref`; every one has a wire value |
| AC-2.2 | `rg "PropertyToponym\|PropertyOrganizationName\|case vocabkey\|firstToponyms" core/database/grapheventtitles/grapheventtitles.go` | No hit |
| AC-2.3 | A graph Place with a negative toponym "Yorke" (lower ref) and a positive toponym "York" | The Place is named (`NamedSubjects` true) and an event at it reads "Residence at York", as before |
| AC-2.4 | Organizations given as `ORG-A "Bolt"`, `ORG-B "Émile"`, `ORG-C "acme"`, `ORG-B "Émile"` | `Choose` lists the subjects acme, Bolt, Émile: name order, one per ref |
| AC-2.5 | A graph's Observations given to `FromVocabulary` in reverse order | The same titles, datings and `NamedSubjects`: nothing reads the slice's order |

## 3. Scope

| In | Covered by |
| --- | --- |
| `conclusiontitle.SortKey`, the one title collation, read by the list keys and by `Choose` | STEP-1, AC-1.4 |
| `eventtitle.Choose(Facts)` is the one builder: texts, organization name order, one per ref, first place, count rule | STEP-2, AC-1.1, AC-1.3, AC-2.4 |
| `eventtitle.MatchText`; `searchindex` calls it | STEP-2, STEP-6, AC-1.2 |
| `observations.RefBefore`, the one first-by-ref order, read by `FirstText` and by the graph's naming and dating reads | STEP-3, STEP-5, AC-2.3, AC-2.5 |
| The summary and the graph fill `Facts` and keep no title rule of their own | STEP-4, STEP-5, AC-2.2 |
| `ProjectionVersion` 19 | STEP-6, AC-1.2 |
| Proto, handler, and one wire-coverage guard for the package's six | STEP-7, AC-2.1 |
| Swift `CatalogEventTitle`, `GoStore.mapEventTitle`, `EventTitleDisplay` | STEP-8, AC-1.3 |
| `add-seeded-vocabulary`'s kind table, the idea file | STEP-9 |

| Out | Home |
| --- | --- |
| A shorter Timeline title, wordy names, roles, people with organizations, italic labels inside a title, place depth, the order of people | [`docs/ideas/event-titles-review.md`](../../../ideas/event-titles-review.md) |
| `searchindex`'s ref-titled Event putting its ref in the hit's title, and `deleteimpact` `projectCanonicalEntity` titling a handle by label else ref | [`docs/ideas/event-titles-review.md`](../../../ideas/event-titles-review.md) (the two readers) |
| Ordering people or places: both keep the layer's order (D-3) | [`docs/ideas/event-titles-review.md`](../../../ideas/event-titles-review.md) (participant order, place depth) |
| A `vocabkeytest` layer for event titles | not planned: the rule keeps no per-kind table (S20-17Q's scope entry) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Rule | `core/eventtitle/eventtitle.go` `Rule` consts, `Choose(Parts) Plan`, `Parts`, `Subject`, `trimmed` | Six count rules, three for people (`RuleSubject`, `RuleCouple`, `RuleSubjects`) and three for organizations (`RuleOrganization…`); callers pre-build each organization's text and the place |
| Summary builder | `core/database/conclusionsummaries/events.go` `eventTitle`, `firstPlaceTitle`, `titleText`, `EventOrganization.titleText` | Its own name-else-label rule and place pick; organizations in link order (association ref, then neighbor ref: `graphcache` `Follow`), so two organizations can read in another order than on the card (L1) |
| Summary compose | `core/database/conclusionsummaries/compose.go` (the `eventOrganizations` follow, about line 1015) | Fills `EventSummary.Organizations` in link order; the title is its only reader |
| Graph builder | `core/database/grapheventtitles/grapheventtitles.go` `assemble`, `titleText` | A second name-else-label rule; de-duplicates people (`seen`) and organizations (`listed`) by pair; sorts organizations and places by `ToRef` |
| Graph naming and dating reads | same file, `readNaming` (its `naming` struct has no ref), `firstToponyms`, `NamedSubjects` (`case vocabkey.Place`), the dates loop in `fromStored` | `first` and the lead, start and end date slots keep the first Observation in slice order, so they lean on `core/database/graphfill/load.go`'s `ORDER BY o.ref COLLATE NOCASE`; a toponym is collected apart and read with `observations.FirstText` (L14) |
| First-text rule | `core/database/observations/firsttext.go` `FirstText`, `FirstTextOf`, `refBefore` | The declared "lowest ref, without case, then with case" order, private to the file |
| Title order | `core/database/conclusionsummaries/order.go` `titleCollator`, `TitleListKey`, `SortByTitle` | The one title collation (root, case and accents ignored), private to `conclusionsummaries`, which `eventtitle` cannot import (it imports `eventtitle`) |
| Pure title rule | `core/conclusiontitle/conclusiontitle.go` (package comment: "Pure; it imports nothing") | — |
| Search | `core/database/searchindex/handles.go` `eventMatchTitle` | Spells each rule's English again, one branch per kind and count |
| Projection | `core/database/searchindex/searchindex.go` `ProjectionVersion = 18`; `core/search/search_test.go` (about line 1535) heals 17 and expects 18 | — |
| Wire | `api/proto/engine.proto` `EventTitleRule` (values 2–4 and 9–11), `EventTitleSubject`, `EventTitle` fields 7 (`subjects`) and 10 (`organizations`) | People and organizations travel in two lists with two rule sets |
| Handler | `api/ffi/handlers/event_titles.go` `eventTitleRules`, `eventTitleProto` | Eleven-entry map with no guard test |
| Wire guards | `event_titles_test.go` `TestTitleSourceWireCoversSources`; `conclusion_detail_test.go` `TestAffiliationBlocksCoverEveryBlock`; `provenance_records_test.go` `TestDerivedRowKindsCoverEveryLifeRow`; `person_detail_test.go` `TestKinshipPatternProto`, `TestRecordLinkStrengthProto` | Five copies of "every value has a wire value, not unspecified", two also checking none is shared |
| Swift | `macos/App/Platform/GenealogyStore.swift` `CatalogEventTitle`; `macos/App/Platform/GoStore.swift` `mapEventTitle`; `macos/App/Platform/EventTitleDisplay.swift` `titleSource(_ title:)`, `subjectName`, `organizationName`; `macos/App/Features/Conclusions/PersonTimelinePreviewData.swift` (about line 131) | Mirror the two lists and six rules |
| Tests | `core/eventtitle/eventtitle_test.go` `TestChoose`; `core/database/conclusionsummaries/eventtitles_test.go` `TestEventTitleOrganizationsAndLabels`, `walks_test.go` (lines 222–263), `conclusionsummaries_test.go` (about line 1957), `export_test.go` `FirstPlaceTitle`; `core/database/grapheventtitles/grapheventtitles_test.go` `TestForEvidenceGraph`, `TestOrganizationsAndLabelsInTitles`, `TestNamedSubjects`; `core/database/searchindex/searchindex_test.go` `TestEventMatchTitleCoupleUsesTypeWord`, `TestEventMatchTitleOrganizations`, the `Choose` call at about line 315, the `ProjectionVersion != 18` check; `api/ffi/handlers/conclusion_summaries_test.go` (lines 890–903); `macos/ProvenenciaTests/EventTitleDisplayTests.swift`; fixtures in `EvidenceGraphSnapshotTests.swift`, `PersonDetailTests.swift`, `EventDetailTests.swift` | Name the old rules and lists |

**Precedent.** S17-12 ([#1176](https://github.com/Jake-Robins-Studios/provenencia/pull/1176)) added the three organization rules through these same touchpoints; this PR walks the same list backwards. The projection bump copies S17-19's line 17 in the version comment.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `Choose(Facts) Plan` is the one builder: a layer reads its store into `Facts` and applies no title rule; `Plan.Label` and `OwnTitleSource` are unchanged | One place for every rule the layers repeat; callers already call `Choose` | A `Build` beside `Choose` — two functions for one step |
| D-2 | A `Named`'s text is its first non-blank name, trimmed, else `conclusiontitle.Label(Label)`. An organization or place with no text is dropped. A person is a subject whatever its text: its `Name`, or none ("unnamed person"); its `Names` and `Label` are never read | The rule both `titleText` copies apply; a person's card label never titled | — |
| D-3 | In each list `Choose` keeps the first entry per non-empty `Ref` (after D-2's drop); entries with an empty `Ref` are all kept. Organizations are then sorted by `conclusiontitle.SortKey` of their text, ties by lower-cased `Ref`. People and places keep the layer's order | Name order (user, 2026-12-11): the same on the card and the record, and the Organizations list's order | Ref order — a graph ref and a record ref are unrelated |
| D-11 | The collator and its key move from `core/database/conclusionsummaries/order.go` to `conclusiontitle.SortKey(title string) []byte`; `TitleListKey` reads it. `conclusiontitle`'s comment says it imports only `golang.org/x/text` | `SortByTitle` calls itself "the one owner of title order"; it must stay one with a second reader | A copy of the collator in `eventtitle` |
| D-4 | The count rule is `one`, `couple`, `et_al` over `Parts.Subjects`: the people when there is one, else the organizations. The subject carries its kind itself (a name value or a text); no kind field is added. `Subjects` keeps its name, widened to "the title's subjects" | People-before-organizations is today's rule; no template reads a kind; `Participants` already means any-role persons (`EventSummary.Participants`) | A `participant_kind` field — no reader |
| D-5 | Every first-pick in `grapheventtitles` (`readNaming`'s `first`, toponyms included, and the lead, start and end date slots) keeps the Observation lowest by `observations.RefBefore`, whatever the slice order; `naming` and each date slot carry the Observation's ref. A title Property is found by `vocabkey.TitleProperty(kind)`, the kind being the edge list's (`vocabkey.Organization`, `vocabkey.Place`, `vocabkey.Person`). `FirstText` orders by `RefBefore` too | One order rule, written once, read by every first picker (L14) | Keeping slice order — pickers that agree only through a SQL `ORDER BY` |
| D-6 | `MatchText(p Plan) string` returns the words `eventMatchTitle` returns today, branch for branch (a label "", the ref rule the ref); a subject reads its name's `Form` trimmed, else its text, else "unnamed person" | The map puts the one Go rendering in `eventtitle`, for search only; what a ref title reads is the idea file's | Leaving it in `searchindex` |
| D-7 | `ProjectionVersion` 19, line "19: an event's organizations in name order in its title (S20-14)" | AC-1.1 changes stored match text; `Open` heals only on a bump | — |
| D-8 | Proto: `EVENT_TITLE_RULE_SUBJECT` → `_ONE` (2), `_SUBJECTS` → `_ET_AL` (4), `_COUPLE` keeps 3; 9–11 and their names reserved. `EventTitleSubject` gains `string text = 2`; `EventTitle` field 10 and `"organizations"` reserved | Go and Swift land together (map); the numbers keep their meaning | Renumbering every value |
| D-9 | Swift reads a subject's name (natural style), else its text, else `L10n.EventTitle.unnamedPerson`; an index past the list reads `unnamedPerson` | Go lists an organization only with a text, so only a person reaches the fallback, as today | — |
| D-10 | `EventSummary.Organizations` keeps link order; its comment says the title orders them in `eventtitle` | The title is its only reader | Sorting in `compose.go` too — a second copy of D-3 |

**Rules this plan bends.** "(Batch 6) These PRs change how kinds are listed, not what the app does" and "(Batch 6) The event title rule's product questions stay in the review", which says S20-14 changes no title's words: D-3 reorders two or more organizations. The ref order the map named cannot make the card and the record agree; the user chose name order (2026-12-11), now the working rule "(Batch 6) An event's organizations read in name order", written into the map with this plan.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `eventtitle.Own` *(new)* | struct, embedded in `Facts` and `Parts` | the seven scalar fields of `Parts` | They move into it, with their comments, so a new scalar is added once |
| `eventtitle.Facts` *(new)* | type | `eventtitle.Parts` | `Parts` stays the plan's output, read by the handler and search |
| `eventtitle.Named` *(new)*, `Named.Text()` *(new)* | type | `grapheventtitles.titleText`, `conclusionsummaries.titleText` | Both go; one input type for people, organizations and places |
| `Subject.Text` *(new field)* | field | `eventtitle.Subject` | `Subject` is widened, not replaced |
| `RuleOne`, `RuleEtAl` *(new)*; `RuleCouple` kept | consts | the six count rules | They replace them |
| `conclusiontitle.SortKey` | func | `conclusionsummaries.titleCollator` | Moves (D-11) |
| `eventtitle.Rules()` *(new)* | func | `conclusiontitle.Sources()` | Same shape, for the wire guard |
| `eventtitle.MatchText` *(new)* | func | `searchindex.eventMatchTitle` | Moves |
| `observations.RefBefore` | func | `observations.refBefore` | Exported, so the graph's read shares it |
| `CatalogEventTitle.Subject` *(new)* | Swift struct | `subjects: [CatalogNameValue?]` | Holds a name or a text; replaces both lists |
| `assertWireCovers` *(new)*, in `api/ffi/handlers/wire_cover_test.go` *(new)* | Go test helper | the five guards' bodies | `assertWireCovers[K, W comparable](t *testing.T, values []K, wire func(K) W, unspecified W, distinct bool)`; all six guards call it, `distinct` true where the guard checks it today |

Sketch:

```go
type Own struct { // the event's own words, trimmed by Choose
	RecordedName, ResearchLabel, CardLabel, Ref string
	TypeKey, TypeOrigin, TypeLabel              string
}

type Named struct {
	Ref   string
	Name  *namevalue.Value // a person's name
	Names []string         // an organization's or place's names, in rank order
	Label string           // research label (summary) or card label (graph)
}

type Facts struct {
	Own
	People, Organizations, Places []Named
}

type Subject struct {
	Name *namevalue.Value // a person; nil for an organization or an unnamed person
	Text string           // an organization
}

type Parts struct {
	Own
	Subjects []Subject
	Place    string
}
```

Swift: `struct Subject: Sendable, Equatable { var name: CatalogNameValue? = nil; var text: String = "" }`; `var subjects: [Subject] = []`.

**Builds on.** `conclusiontitle.Label`, `Choose` and the title collation; `vocabkey.TitleProperty`; `observations`' first-text rule; S17-12's touchpoint list.
**Deletes.** `RuleSubject`, `RuleSubjects`, `RuleOrganization`, `RuleOrganizationCouple`, `RuleOrganizations`, `trimmed`, `Parts.Organizations`; in `conclusionsummaries`, `firstPlaceTitle`, `titleText`, `EventOrganization.titleText`, `FirstPlaceTitle` in `export_test.go`; `conclusionsummaries.titleCollator`; in `grapheventtitles`, `titleText`, `firstToponyms`, the toponym branch and `toponyms` return of `readNaming`, `seen`, `listed`, the organization sort in `assemble`, the `switch` in `NamedSubjects`; `searchindex.eventMatchTitle` and its two tests; the five guards' own loops; proto values 9–11 and field 10; Swift `.subject`, `.subjects`, `.organization`, `.organizationCouple`, `.organizations`, `organizations`, `subjectName`, `organizationName`.
**Next adds.** A new participant kind is one `Facts` list and one line in `Choose`'s pick. Ordering people (the idea file) is one line in `Choose`.

### Reach

None — no new path into existing code. Events with two or more organizations not in name order get the new order on every surface that draws a title, the card included.

### Scale

At the map's Scale (an organization with 300 events; 16,000 persons): `Choose` keys and sorts each event's organizations, a handful, once per compose; the graph's first-picks compare refs instead of keeping the first, one pass as today. No query is added. The projection bump re-indexes once on the next open, as each earlier bump did.

### Edges

- **Assumptions.** D-5 assumes a toponym Observation carries neither a name value nor a term, so `first`'s usability (a name, a non-blank label, or a term) picks what `FirstText`'s does; toponym is a text Property. D-3 assumes `Ref` is unique per entity on each layer. D-11 keeps the collator one shared value, read under the catalog session as `TitleListKey` reads it today. T-2 and T-6b hold these.
- **Neighbors.** One organization, or several already in name order: unchanged. Names equal but for case or accents: tie on the ref (AC-1.4). A person and an organization: the person titles (T-1). Two textless organizations and one named: `one` (T-1). A blank first name before a second: the second titles (T-3). The same organization twice, once with text: the first entry with text is kept (T-2).
- **Removed inputs.** None — a merged or removed organization is absent from the summary's follow as today.
- **Real data.** None — no table- or seed-driven rule.
- **Untrusted size.** None — the lists come from the catalog the app wrote, sorted per event.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/conclusiontitle` | `SortKey` per D-11 |
| `core/eventtitle` | The types in Codebase fit; `Choose(Facts) Plan` per D-1 to D-4; `Rules`, `MatchText`; the package comment names `Choose` as the one builder and `MatchText` as the one English rendering, for search only, and drops "It does not make text" |
| `core/database/observations` | `refBefore` → `RefBefore`, with a comment naming its readers; `FirstText`'s comment drops "as the Evidence graph loads them" |
| `core/database/conclusionsummaries` | `TitleListKey` reads `conclusiontitle.SortKey`; `eventTitle` maps `EventSummary` to `Facts`: people `Named{Ref: Entity.Ref, Name}`, organizations `Named{Ref, Names, Label: Entity.Label}`, places `Named{Ref, Names, Label}` in `h.Places` order |
| `core/database/grapheventtitles` | `assemble` maps each edge list to `Facts` with `Ref: e.ToRef`, `Names` of one entry (the first title text, read through `vocabkey.TitleProperty(kind)`) and `Label` the card label; places sorted by `ToRef` first, as today; D-5 |
| `core/database/searchindex` | The Event matcher calls `eventtitle.MatchText`; D-7 |

### FFI

`api/proto/engine.proto` per D-8; regenerate with `./scripts/generate-proto.sh`. `api/ffi/handlers/event_titles.go`: `eventTitleRules` maps the eight rules; `eventTitleProto` copies `Parts.Subjects` (name through `valuecodec.NameToProto`, text as is). No new method.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Title model | `CatalogEventTitle` | `GenealogyStore.swift` | Cases `.one`, `.couple`, `.etAl`; `subjects: [Subject]` |
| Wire map | `GoStore.mapEventTitle` | `GoStore.swift` | `.ref`, `.unspecified`, `.UNRECOGNIZED` → `.ref` as today |
| Display | `EventTitleDisplay` | `EventTitleDisplay.swift` | Three count arms on `L10n.EventTitle.ofOne`, `couple`, `etAl`; one `subjectName(_:at:orders:)` per D-9 |

States and accessibility: unchanged (the same strings).

### Strings

None — the same keys and words.

## 7. Steps

The Go packages build again at the end of STEP-7 and Swift at the end of STEP-8; until then each step checks only its named packages. Test literals wrap the event's own words in `Own: eventtitle.Own{…}`, since Go sets no promoted field in a composite literal; no helper is added for it.

**STEP-1 — One title collation**
Files: `core/conclusiontitle/conclusiontitle.go`, `conclusiontitle_test.go`, `core/database/conclusionsummaries/order.go`.
Do: D-11.
Check: `scripts/test.sh go ./core/conclusiontitle ./core/database/conclusionsummaries` passes (T-0); the list order tests are unchanged.

**STEP-2 — The rule**
Files: `core/eventtitle/eventtitle.go`, `eventtitle_test.go`.
Do: the types and functions in Codebase fit; D-1 to D-4, D-6.
Check: `scripts/test.sh go ./core/eventtitle` passes (T-1 to T-4).

**STEP-3 — One first-by-ref order**
Files: `core/database/observations/firsttext.go`, `firsttext_test.go`.
Do: export `RefBefore`; `FirstText` reads it.
Check: `scripts/test.sh go ./core/database/observations` passes (T-5).

**STEP-4 — The summary fills Facts**
Files: `core/database/conclusionsummaries/events.go`, `compose.go` (the `Organizations` comment), `export_test.go`, `eventtitles_test.go`, `walks_test.go`, `conclusionsummaries_test.go`.
Do: `eventTitle` builds `Facts`; delete the summary rows of **Deletes**; D-10. The `FirstPlaceTitle` subtest's cases move into T-3.
Check: `scripts/test.sh go ./core/database/conclusionsummaries` passes (T-6a).

**STEP-5 — The graph fills Facts**
Files: `core/database/grapheventtitles/grapheventtitles.go`, `grapheventtitles_test.go`.
Do: `assemble` builds `Facts`; D-5; delete the graph rows of **Deletes**.
Check: `scripts/test.sh go ./core/database/grapheventtitles` passes (T-6b); AC-2.2's `rg` finds nothing.

**STEP-6 — Search reads MatchText**
Files: `core/database/searchindex/handles.go`, `searchindex.go`, `searchindex_test.go`, `core/search/search_test.go`.
Do: the Event matcher calls `eventtitle.MatchText(e.Title)`; delete `eventMatchTitle` and its two tests; move the line-315 `Choose` call onto `Facts`; D-7. In `search_test.go` the healing test stores version 18 and expects 19.
Check: `scripts/test.sh go ./core/database/searchindex ./core/search` passes (T-7).

**STEP-7 — The wire**
Files: `api/proto/engine.proto`, `api/proto/engine/engine.pb.go`, `macos/App/Platform/Generated/engine.pb.swift`, `api/ffi/handlers/event_titles.go`, `event_titles_test.go`, `wire_cover_test.go` *(new)*, `conclusion_detail_test.go`, `provenance_records_test.go`, `person_detail_test.go`, `conclusion_summaries_test.go`. Skill: `add-ffi-handler`.
Do: D-8; `./scripts/generate-proto.sh`; the handler per **FFI**; `assertWireCovers` and the six guards on it, each keeping any other assertion it has.
Check: `go build ./...` succeeds; `scripts/test.sh go ./api/...` passes (T-8, T-9).

**STEP-8 — Swift and the version**
Files: `GenealogyStore.swift`, `GoStore.swift`, `EventTitleDisplay.swift`, `PersonTimelinePreviewData.swift`, `macos/ProvenenciaTests/EventTitleDisplayTests.swift`, the fixtures in `EvidenceGraphSnapshotTests.swift`, `PersonDetailTests.swift`, `EventDetailTests.swift`; `VERSION`, `core/version.go`, `MARKETING_VERSION`. Skill: `add-swift-test`.
Do: **macOS** and D-9; the patch bump (0.82.4 → 0.82.5 if `main` is still at 0.82.4, else the next patch).
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/EventTitleDisplayTests` passes (T-10); `rg "organizationCouple|organizationName" macos/App` finds nothing.

**STEP-9 — Docs**
Files: `.agents/skills/add-seeded-vocabulary/SKILL.md`, `docs/ideas/event-titles-review.md`, `docs/deployment-plan/spike-20/completed.md`, `docs/deployment-plan/spike-20/deployment-plan.md`, this plan.
Do: the "Adding a primary kind" table gets the row "Event titles (no layer) | `eventtitle.Facts`: a kind that takes part in events is one list there, picked in `Choose`; the count rule, the wire, search and Swift need nothing" (if S20-15Q landed an event-title row first, rewrite that row to this text). In the idea file: the "Two builders, and two readers outside the rule" bullet keeps only the two readers, names `eventtitle.MatchText` where it named `eventMatchTitle`, and says the builders are one since S20-14; the "Participant order" bullet says organizations read in name order since S20-14 (user, 2026-12-11) and asks only about people; the Status line's "Scheduled in part" sentence says it landed. Then the Definition of done.
Check: `scripts/lint.sh` prints `lint: PASS`.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits. Here: one commit for STEP-1 to STEP-8 ("Read an event's organizations in name order on its card and its page, from one title builder."), one for STEP-9.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-0 | Go | `core/conclusiontitle/conclusiontitle_test.go` `TestSortKey` *(new)* | `"acme"` before `"Bolt"`; `"Émile"` before `"Fox"`; `"Montréal"` equals `"montreal"` | D-11 |
| T-1 | Go | `core/eventtitle/eventtitle_test.go` `TestChoose` | Today's table on `Facts` (each `Named` with a `Ref`), with `RuleOne`/`RuleCouple`/`RuleEtAl` for people and organizations alike; plus: a person and an organization → `one`, the person; organizations `{no text}, {no text}, {"Acme"}` → `one`; a person with a `Label` and no name → `one`, unnamed | AC-1.3, D-2, D-4 |
| T-2 | Go | same file `TestChooseOrdersOrganizationsByName` *(new)* | AC-2.4's input → `acme, Bolt, Émile`, `et_al`; `ORG-B "Smith"`, `ORG-A "smith"` → `smith` (ORG-A) first; `ORG-A {no text}`, `ORG-A "Acme"` → `Acme`; people `PER-B`, `PER-A`, `PER-B` → `PER-B`'s then `PER-A`'s name, `couple` | AC-1.1, AC-1.4, AC-2.4, D-3 |
| T-3 | Go | same file `TestNamedText` *(new)* | names `[" ", "Acme"]`, label `"the firm"` → `Acme`; no names, label `" the firm "` → `the firm`; neither → dropped; places `{label "the home"}, {names ["Yorkville"]}` → `the home`; places `{}, {names ["Yorkville"]}` → `Yorkville` | D-2, D-3 |
| T-4 | Go | same file `TestMatchText` *(new)*, inputs through `Choose(Facts)` | `one` person, type label "Birth" → "Birth of James"; `couple` people, label "Marriage" → "Marriage of James and Mary"; label "Engagement" → "Engagement of James and Mary"; type key `fire`, no label → "Unspecified fire"; `couple` organizations → "Residence of Acme and Bolt"; `et_al` organizations → "Residence of Acme et al."; unnamed person → "Birth of unnamed person"; research label → ""; type at York, label "Fire" → "Fire at York"; no type, at York → "Event at York"; ref only → the ref | AC-1.2, AC-1.3, D-6 |
| T-5 | Go | `core/database/observations/firsttext_test.go` `TestRefBefore` *(new)* | `obs-a` vs `OBS-B` → true; `OBS-A` vs `obs-a` → true (case breaks the tie); equal → false | D-5 |
| T-6a | Go | `core/database/conclusionsummaries/eventtitles_test.go` `TestEventTitleOrganizationsAndLabels` | The couple subtest: Bolt linked before acme, `k.SetRef` gives Bolt the lower ref → `acme, Bolt`; the other subtests on the new rules | AC-1.1 |
| T-6b | Go | `core/database/grapheventtitles/grapheventtitles_test.go` `TestNamedSubjects`, `TestOrganizationsAndLabelsInTitles`, `TestForEvidenceGraph` | New rules and subjects; a card with Bolt and acme, Bolt's graph ref lower → `acme, Bolt`; `TestNamedSubjects` gains "a place whose toponym is cited negatively" → false and "a place with a negative toponym before a positive one" → true; an event at that place → place `York`; an event with two lead dates; a run of `FromVocabulary` with `eg.Observations` reversed → equal titles, datings and `NamedSubjects` | AC-1.1, AC-2.3, AC-2.5, D-5 |
| T-7 | Go | `searchindex_test.go` (the version check); `core/search/search_test.go` (the healing test) | `ProjectionVersion == 19`; a catalog stored at 18 heals to 19 | D-7 |
| T-8 | Go | `api/ffi/handlers/event_titles_test.go` `TestEventTitleRuleWireCoversRules` *(new)* and the five existing guards | All through `assertWireCovers`: every value has a wire value, not unspecified; none shared where `distinct` | AC-2.1 |
| T-9 | Go | `api/ffi/handlers/conclusion_summaries_test.go` (lines 890–903) | On `Facts`; plus an organization `couple` → `subjects[0].text == "Acme"`, no name; a person `one` → `subjects[0].name` set | D-8 |
| T-10 | Swift | `macos/ProvenenciaTests/EventTitleDisplayTests.swift` | The `title(...)` helper takes subjects; `.one`, `.couple`, `.etAl` with names and with texts read as today ("Residence of Acme and Bolt"); a subject with neither → "unnamed person" | AC-1.3, D-9 |

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: the list order tests (STEP-1), `walks_test.go`, the handler's summary tests, the Swift fixtures that build `CatalogEventTitle`, and `core/search`.

## 9. Definition of done

```
- [ ] Every AC in §2 is true: test name or manual check line for each
- [ ] Every T-# in §8 exists and passes
- [ ] scripts/lint.sh prints lint: PASS before the implementer reports; the orchestrator's gate.sh --no-perf run, beside review, prints gate: PASS (no perf) (gofmt, go vet, go test, go-verify, Xcode tests with no Swift warning, catalog and plan-doc checks); the orchestrator's one full run on the head merged with main prints gate: PASS (go-perf runs when the branch changes `api/`, `core/` (`core/version.go` aside), `go.mod`, `go.sum`, or the scripts the perf run goes through (`scripts/perf.sh`, `scripts/perf-report.py`, `scripts/test.sh`, `scripts/lib/checks.sh`))
- [ ] No Out line was implemented; no code outside §4 / §6 was refactored
- [ ] New user-facing copy is in L10n + Localizable.xcstrings; no stale strings left
- [ ] Sweep: each renamed or deleted name `rg`'d by its old, qualified name across `.agents/`, `.cursor/rules/`, `docs/*.md` and `L10n.swift` with no hit left; `scripts/check-guidance-names.py` passes (lint.sh runs it)
- [ ] Every row of **Rules this plan bends** has the user's answer, and its rule is updated
- [ ] UI matches the brief inventory; no new kit primitive unless the brief marks it New
- [ ] Version bump as the header says (VERSION, core/version.go, MARKETING_VERSION together) — or none
- [ ] This plan: Status → Landed in #N (date); a Landed note lists every difference from the plan
- [ ] deployment-plan.md: map row status; completed.md: one short paragraph of what shipped
- [ ] Brief moved to spike-N/design/archive/ and spike-N/design/README.md updated (if gated)
- [ ] Domain doc updated if a rule in docs/*.md changed: none changes; the idea file and add-seeded-vocabulary per STEP-9
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. Open the dogfood project. On `EVT-GPJGK`'s Evidence graph, the card promoted to it reads "Residence of Don and Patti Robins"; the Events list row and the Event page read the same.
2. On a graph, cite a residence with organizations Bolt and acme, link Bolt first, and promote all three. The card, the Events list row and the Event page read the two names in name order (AC-1.1). The omnibar finds the event by that title (AC-1.2).
3. Open a marriage of two people and a census household of three or more: the card and the list read "Marriage of A and B" and "… of A et al." as before.
4. Run AC-2.2's `rg` on the branch: no hit (AC-2.2).

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A Swift fixture or preview still builds the old lists | STEP-8's `rg` and the Xcode build in the gate |
| The projection bump collides with another PR's | Whichever lands second takes the next number, with its own comment line |

**Stop and report if:**

- `protoc` or its plugins, or Xcode, are missing where STEP-7 or STEP-8 runs: generated files are never edited by hand.
- A toponym Observation with a term or a name value exists in any fixture or seed (`rg -n toponym core --glob '*_test.go'` and `core/database/subjectvocab`), or a graph title test changes its place once D-5 is applied.
- `EventSummary.Organizations` has a reader other than `eventTitle` at the base.
- A Swift `switch` on `CatalogEventTitle.Rule` exists outside `GoStore.mapEventTitle` and `EventTitleDisplay`.
- Any title test outside T-6a's and T-6b's organization-order cases expects different words once STEP-1 to STEP-6 are done.
- A list order test changes once STEP-1 moves the collator.

## 12. Open questions

None.

## 13. PR

**Title:** S20-14 — An event's title has one builder and one count rule
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-20/prs/S20-14-event-title-one-builder.md`.
