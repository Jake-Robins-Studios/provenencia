# S20-14 — An event's title has one builder and one count rule

**Status:** Draft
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
**Context:** audit [M12 (c), L1, L14](../app-audit.md#m12--a-kind-is-still-a-hand-kept-entry-in-three-places); working rules "(Batch 6) These PRs change how kinds are listed, not what the app does" and "(Batch 6) The event title rule's product questions stay in the review"; the map's [S20-14 scope entry](../deployment-plan.md#s20-14--an-events-title-has-one-builder-and-one-count-rule); [`docs/ideas/event-titles-review.md`](../../../ideas/event-titles-review.md); [`macos-client-patterns.md`](../../../macos-client-patterns.md) "Go returns structures; Swift makes text"
**Planned:** 2026-12-11 against `main` @ `2355d3f`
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

An Event's generated title ("Residence of Acme and Bolt") is chosen in `core/eventtitle`, but its parts are gathered twice, by the graph card and by the list summary, each with its own name-else-label rule, its own place pick and its own organization order. The count rule is written once for people and again for organizations in Go, in the proto, in the handler, in search and in Swift. This PR gives `eventtitle` the one builder (`Choose` takes the layer's facts and fills `Parts`) and one count rule (one, a couple, et al.) over one participants list. Search's English match text moves beside the rule. The graph card stops reading a place's toponym through its own path.

**Why now.** Batch 6 of Spike 20 (audit M12 (c), L1, L14): a fourth kind cost forty hand edits; the title rule is one of the three hand-kept lists left.

**What stays.** Every title reads the same words on every surface. The one visible change is the fix L1 asks for: an event's organizations read in organization-ref order in the list, the Event page, Promote and search, as the graph card already reads them.

## 2. User stories

**US-1.** As a researcher, when an event has two organizations, I read them in the same order on its graph card, in the Events list, on its page and in search, so that the card and the record do not look like two events.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-1.1 | A residence with organizations Acme (ref `ORG-7XY4Z`) and Bolt (ref `ORG-0A1B2`), Acme's participation linked first | The card, the list row and the Event page all read "Residence of Bolt and Acme" |
| AC-1.2 | The same event, searched for "Residence of Bolt and Acme" | The event is a hit; its match text reads "Residence of Bolt and Acme" |
| AC-1.3 | Every other event: one, two or three subject people; one or three organizations; a recorded name; a research or card label; type at place; type only; ref only | The title reads as before: "Birth of James Robins", "Marriage of James and Mary", "Residence of A et al.", "Residence of Acme", "Residence of Acme et al.", "The Great Fire", *the label*, "Fire at York", "Unspecified fire", the ref |

**US-2.** As a contributor, I find the event title rule once, with no list of participant kinds beside each count, so that a new participant kind adds a field to the facts and nothing to the rule, the wire or Swift.

| AC | Given / when | Then |
| --- | --- | --- |
| AC-2.1 | `eventtitle.Rules()` | Eight rules: `recorded_name`, `label`, `one`, `couple`, `et_al`, `type_at_place`, `type`, `ref`; every one has a wire value |
| AC-2.2 | `rg "PropertyToponym\|PropertyOrganizationName\|vocabkey.Place" core/database/grapheventtitles/grapheventtitles.go` | No hit |
| AC-2.3 | A graph Place with a negative toponym "Yorke" (lower ref) and a positive toponym "York" | The Place is named (`NamedSubjects` true) and an event at it reads "Residence at York", as before |
| AC-2.4 | Organizations given as `ORG-B "Bolt"`, `ORG-A "Acme"`, `ORG-A "Acme"` | `Choose` lists the participants Acme, Bolt: ref order, one each |

## 3. Scope

| In | Covered by |
| --- | --- |
| `eventtitle.Choose` takes `Facts` and fills `Parts`: name-else-label text, organization order by ref, first place with a text (D-1, D-2, D-3) | STEP-1, AC-1.1, AC-2.4 |
| One count rule over one participants list: people when any, else organizations (D-4) | STEP-1, AC-1.3, AC-2.1 |
| `eventtitle.MatchText`, the one Go rendering of a plan's English words; `searchindex` calls it (D-6) | STEP-1, STEP-4, AC-1.2 |
| The summary and the graph fill `Facts` and keep no title rule of their own | STEP-2, STEP-3 |
| The graph reads a place's toponym through the first-Observation read every kind uses (D-5) | STEP-3, AC-2.2, AC-2.3 |
| `ProjectionVersion` 19 (D-7) | STEP-4, AC-1.2 |
| Proto `EventTitleRule` and `EventTitle` take the count rule and participants; the handler maps them, with a guard test (D-8) | STEP-5, AC-2.1 |
| Swift `CatalogEventTitle`, `GoStore.mapEventTitle` and `EventTitleDisplay` take the same shape (D-9) | STEP-6, AC-1.3 |
| `add-seeded-vocabulary`'s kind table, the idea file and the package comments say where the rule lives | STEP-7 |

| Out | Home |
| --- | --- |
| A shorter Timeline title, wordy names, roles, people with organizations, italic labels inside a title, place depth, participant order by name | [`docs/ideas/event-titles-review.md`](../../../ideas/event-titles-review.md) |
| `searchindex`'s ref-titled Event putting its ref in the hit's title, and `deleteimpact` `projectCanonicalEntity` titling a handle by label else ref | [`docs/ideas/event-titles-review.md`](../../../ideas/event-titles-review.md) (the two readers) |
| The order of places: the summary keeps its chain order, the graph its place-ref order (D-3) | not planned: the graph has no chain to fold |
| The order of subject people on either layer | [`docs/ideas/event-titles-review.md`](../../../ideas/event-titles-review.md) (participant order) |
| A `vocabkeytest` layer for event titles | not planned: the rule keeps no per-kind table (S20-17Q's scope entry) |

## 4. Current state

| Area | Where | Today |
| --- | --- | --- |
| Rule | `core/eventtitle/eventtitle.go` `Rule` consts, `Choose(Parts) Plan`, `Parts`, `Subject`, `trimmed` | Six count rules, three for people (`RuleSubject`, `RuleCouple`, `RuleSubjects`) and three for organizations (`RuleOrganization…`); callers pre-build each organization's text and the place |
| Summary builder | `core/database/conclusionsummaries/events.go` `eventTitle`, `firstPlaceTitle`, `titleText`, `EventOrganization.titleText` | Its own name-else-label rule and place pick; organizations in link order (association ref, then neighbor ref: `graphcache` `Follow`), so two organizations can read in the other order than on the card (L1) |
| Summary compose | `core/database/conclusionsummaries/compose.go` (the `eventOrganizations` follow, about line 1015) | Fills `EventSummary.Organizations` in link order; the title is its only reader |
| Graph builder | `core/database/grapheventtitles/grapheventtitles.go` `assemble`, `titleText` | A second name-else-label rule; sorts organizations by `ToRef` and drops repeats (`listed`); places sorted by `ToRef`, first with a text |
| Graph place special case | same file, `readNaming` (the `PropertyToponym` branch), `firstToponyms`, `NamedSubjects` (`case vocabkey.Place`) | A toponym is collected apart and read with `observations.FirstText`; every other title Property goes through `first` (L14) |
| Search | `core/database/searchindex/handles.go` `eventMatchTitle` | Spells each rule's English again, one branch per kind and count |
| Projection | `core/database/searchindex/searchindex.go` `ProjectionVersion = 18` | — |
| Wire | `api/proto/engine.proto` `EventTitleRule` (values 2–4 and 9–11), `EventTitleSubject`, `EventTitle` fields 7 (`subjects`) and 10 (`organizations`) | People and organizations travel in two lists with two rule sets |
| Handler | `api/ffi/handlers/event_titles.go` `eventTitleRules`, `eventTitleProto` | Eleven-entry map with no guard test; copies two lists |
| Swift model | `macos/App/Platform/GenealogyStore.swift` `CatalogEventTitle` (`Rule`, `subjects`, `organizations`); `macos/App/Platform/GoStore.swift` `mapEventTitle` | Mirrors the two lists and six rules |
| Swift display | `macos/App/Platform/EventTitleDisplay.swift` `titleSource(_ title:)`, `subjectName`, `organizationName` | Six count arms that fill three templates |
| Preview | `macos/App/Features/Conclusions/PersonTimelinePreviewData.swift` (about line 131) | Builds `subjects:` |
| Tests | `core/eventtitle/eventtitle_test.go` `TestChoose`; `core/database/conclusionsummaries/eventtitles_test.go` `TestEventTitleOrganizationsAndLabels`; `walks_test.go` (lines 222–263); `conclusionsummaries_test.go` (about line 1957); `export_test.go` `FirstPlaceTitle`; `core/database/grapheventtitles/grapheventtitles_test.go` `TestForEvidenceGraph`, `TestOrganizationsAndLabelsInTitles`, `TestNamedSubjects`; `core/database/searchindex/searchindex_test.go` `TestEventMatchTitleCoupleUsesTypeWord`, `TestEventMatchTitleOrganizations`, the `ProjectionVersion != 18` check; `api/ffi/handlers/conclusion_summaries_test.go` (lines 890–903); `api/ffi/handlers/event_titles_test.go` `TestTitleSourceWireCoversSources`; `macos/ProvenenciaTests/EventTitleDisplayTests.swift`; fixtures in `EvidenceGraphSnapshotTests.swift`, `PersonDetailTests.swift`, `EventDetailTests.swift` | Name the old rules and lists |

**Precedent.** S17-12 ([#1176](https://github.com/Jake-Robins-Studios/provenencia/pull/1176)) added the three organization rules through these same touchpoints (`eventtitle`, both builders, `searchindex`, proto, handler, `GoStore`, `EventTitleDisplay`); this PR walks the same list backwards. The wire guard copies `TestTitleSourceWireCoversSources` and `conclusiontitle.Sources()`. The projection bump copies S17-19's line 17 in the version comment.

## 5. Decisions

| ID | Decision | Why | Rejected |
| --- | --- | --- | --- |
| D-1 | `Choose(Facts) Plan` is the one builder: a layer reads its own store into `Facts` and applies no title rule; `Choose` trims, picks texts, orders, counts and picks the rule. The name `Choose` stays | One place for every rule the two layers repeat; the callers already call `Choose` | A separate `Build` beside `Choose` — two functions for one step |
| D-2 | A `Named`'s text is its first non-blank name, trimmed, else `conclusiontitle.Label(label)`, else none; a `Named` with no text is dropped | The rule both `titleText` copies apply today | — |
| D-3 | Organizations are ordered by `Ref` (byte order, as the card's `ToRef <` today), stable, one per non-empty `Ref`. Places are taken in the order the layer gives; the first with a text titles | The map's "one declared order, the organization's ref"; the summary's place order folds a chain the graph does not have | Ordering places by ref too — changes the summary's nested-place pick (S17-12 USR-5) |
| D-4 | The count rule is `one`, `couple`, `et_al` over `Parts.Participants`: the subject people when there is one, else the organizations with a text. The participant's kind is carried by the participant itself (a name value or a text); no kind field is added | People-before-organizations is today's rule; no template reads a kind | A `participant_kind` field — no reader on either side |
| D-5 | `grapheventtitles` reads every title Property, a toponym included, through `first`, and finds a title Property with `vocabkey.TitleProperty(kind)`; `firstToponyms` and the Place arm of `NamedSubjects` go | Observations load in ref order (`core/database/graphfill/load.go` `ORDER BY o.ref COLLATE NOCASE`), so the first positive usable toponym is the one `FirstText` picks; L14 | Reading every text title Property through `FirstText` — the same result with a second collection map |
| D-6 | `eventtitle.MatchText(Plan) string` returns the English words search matches, the words `eventMatchTitle` returns today, branch for branch (a label returns "", the ref rule returns the ref) | "`core/eventtitle` owns the one Go rendering" (map); what a ref title should be is the idea file's | Leaving it in `searchindex` — the second spelling of the rule the audit names |
| D-7 | `ProjectionVersion` goes to 19, line "19: an event's organizations in organization-ref order in its title (S20-14)" | AC-1.1 changes stored match text; `Open` heals old indexes only on a bump | — |
| D-8 | Proto: `EVENT_TITLE_RULE_SUBJECT` → `EVENT_TITLE_RULE_ONE` (2), `_SUBJECTS` → `_ET_AL` (4), `_COUPLE` keeps 3; 9–11 and their names are reserved. `EventTitleSubject` → `EventTitleParticipant` with `string text = 2`; `EventTitle` field 7 becomes `participants`; 10 and `"organizations"` are reserved | Go and Swift land together (map); renaming keeps the numbers the values had | New numbers for every value — renumbers what still means the same |
| D-9 | Swift: `CatalogEventTitle.Rule` cases `.one`, `.couple`, `.etAl`; `participants: [CatalogEventTitle.Participant]` (`name: CatalogNameValue?`, `text: String`). A participant reads its name (natural style), else its text, else `L10n.EventTitle.unnamedPerson` | Mirrors the wire; Go lists an organization only with a text, so only a person reaches the fallback, as today | — |
| D-10 | `EventSummary.Organizations` keeps link order and its comment says the title orders them (`eventtitle`) | The title is its only reader; one order lives in `Choose` | Sorting in `compose.go` too — a second copy of D-3 |

**Rules this plan bends.** None.

## 6. Design

### Codebase fit

| New *(this PR adds)* | Kind | Closest existing | Why not reuse or extend it |
| --- | --- | --- | --- |
| `eventtitle.Facts` *(new)* | type | `eventtitle.Parts` | `Parts` stays the plan's output, read by the handler and search; `Facts` is what a layer read |
| `eventtitle.Named` *(new)* with `Text() string` | type | `grapheventtitles.titleText`, `conclusionsummaries.titleText` | Both go; this is their one copy |
| `eventtitle.Participant` | type | `eventtitle.Subject` | `Subject` renamed and gains `Text` |
| `RuleOne`, `RuleEtAl` *(new)*; `RuleCouple` kept | consts | the six count rules | They replace them |
| `eventtitle.Rules() []Rule` *(new)* | func | `conclusiontitle.Sources()` | Same shape, for the wire guard |
| `eventtitle.MatchText(Plan) string` *(new)* | func | `searchindex.eventMatchTitle` | Moves, body unchanged but for the participants |
| `EventTitleParticipant` | proto message | `EventTitleSubject` | Renamed, gains `text` |
| `CatalogEventTitle.Participant` *(new)* | Swift struct | `subjects: [CatalogNameValue?]` | Replaces both lists |
| `TestEventTitleRuleWireCoversRules` *(new)* | test | `TestTitleSourceWireCoversSources` | Copies it |

Sketch:

```go
type Named struct {
	Ref   string   // orders organizations
	Names []string // kept or recorded names, in rank order
	Label string   // research label (summary) or card label (graph)
}

type Participant struct {
	Name *namevalue.Value // a person's name; nil for an organization or an unnamed person
	Text string           // an organization's text
}

type Facts struct {
	RecordedName, ResearchLabel, CardLabel, Ref string
	TypeKey, TypeOrigin, TypeLabel              string
	People        []Participant // subject-role people, in the layer's order
	Organizations []Named       // any order
	Places        []Named       // in the layer's order
}

type Parts struct {
	RecordedName, ResearchLabel, CardLabel, Ref string
	TypeKey, TypeOrigin, TypeLabel              string
	Participants []Participant
	Place        string
}
```

**Builds on.** `conclusiontitle.Label` and `Choose`; `vocabkey.TitleProperty`; the map's working rule that a kind's facts stay on the existing entry; S17-12's touchpoint list.
**Deletes.** `RuleSubject`, `RuleSubjects`, `RuleOrganization`, `RuleOrganizationCouple`, `RuleOrganizations`; `eventtitle.Subject`, `trimmed`; `Parts.Subjects`, `Parts.Organizations`; `conclusionsummaries` `firstPlaceTitle`, `titleText`, `EventOrganization.titleText`, `FirstPlaceTitle` in `export_test.go`; `grapheventtitles` `titleText`, `firstToponyms`, the toponym branch of `readNaming` and its `toponyms` return, the `listed` map and the organization sort in `assemble`, the Place arm of `NamedSubjects`; `searchindex.eventMatchTitle` and its two tests; proto values 9–11 and field 10; Swift `.subject`, `.subjects`, `.organization`, `.organizationCouple`, `.organizations`, `subjects`, `organizations`, `subjectName`, `organizationName`. The `observations` import in `grapheventtitles` goes if nothing else uses it; `observations.FirstText` stays (`conclusiondetails` reads `FirstTextOf`).
**Next adds.** A new participant kind is one `Facts` field and one line in `Choose`'s pick; the rule, the wire, search and Swift take it unchanged. The idea file's "people and organizations together" question changes only that pick.

### Reach

None — no new path into existing code. The summary's organization order changes for events whose association-ref order differs from the organization-ref order; every surface that draws the summary's title gets it with no change of its own.

### Scale

At the map's Scale (an organization with 300 events; 16,000 persons): `Choose` sorts each event's organizations, a handful each, once per compose; no query or loop is added. The projection bump re-indexes every document once on the next open, as each earlier bump did.

### Edges

- **Assumptions.** D-5 assumes a toponym Observation carries no term, so `first`'s "usable" (a non-blank label, or a term) equals `FirstText`'s (a non-blank label); toponym is a text Property. It also assumes refs are unique, so no `COLLATE NOCASE` tie reorders two toponyms. T-6 holds both with a negative-then-positive pair. D-3 assumes `Ref` is unique per entity on each layer (a graph Subject ref, a handle ref); T-2 holds the one-per-ref drop.
- **Neighbors.** One organization: no order to change (AC-1.3). Two organizations whose link order already matches ref order: unchanged. A subject person and an organization: the person titles, the organization is not a participant (T-1). An organization with neither name nor label: dropped before counting, so two such and one named read `one` (T-1). An organization with a blank first name and a second name: the second titles (T-3).
- **Removed inputs.** None — no input is dropped that was kept; a merged or removed organization is absent from the summary's follow as today.
- **Real data.** None — no table- or seed-driven rule.
- **Untrusted size.** None — the lists come from the catalog the app wrote, and the sort is per event.

### Schema

None — no catalog change.

### Go core

| Package | Change |
| --- | --- |
| `core/eventtitle` | `Facts`, `Named`, `Participant`, `Rules`, `MatchText` *(new)*; `Choose(Facts) Plan`; the package comment names `Choose` as the one builder and `MatchText` as search's words |
| `core/database/conclusionsummaries` | `eventTitle` maps `EventSummary` to `Facts` (organizations as `Named{Ref: Entity.Ref, Names, Label: Entity.Label}`, places as `Named{Ref, Names, Label}` in `h.Places` order) |
| `core/database/grapheventtitles` | `assemble` maps edges to `Facts` (`Named{Ref: e.ToRef, Names: []string{first title text}, Label: card label}`; places still sorted by `ToRef` first); D-5 |
| `core/database/searchindex` | the Event matcher calls `eventtitle.MatchText`; D-7 |

### FFI

`api/proto/engine.proto` per D-8; regenerate with `./scripts/generate-proto.sh`. `api/ffi/handlers/event_titles.go`: `eventTitleRules` maps the eight rules; `eventTitleProto` copies `Parts.Participants` (name as `valuecodec.NameToProto`, text as is). No new method.

### macOS

| Building block | Component | Home | Notes |
| --- | --- | --- | --- |
| Title model | `CatalogEventTitle` | `macos/App/Platform/GenealogyStore.swift` | D-9 |
| Wire map | `GoStore.mapEventTitle` | `macos/App/Platform/GoStore.swift` | `.one`, `.couple`, `.etAl`; `.ref`, `.unspecified`, `.UNRECOGNIZED` → `.ref` as today |
| Display | `EventTitleDisplay` | `macos/App/Platform/EventTitleDisplay.swift` | Three count arms on `L10n.EventTitle.ofOne`, `couple`, `etAl`; one `participantName(_:at:orders:)` |

States: unchanged. Accessibility: unchanged (the same strings).

### Strings

None — the same keys and words (`eventTitle.ofOne`, `couple`, `etAl`, `unnamedPerson`).

## 7. Steps

The Go packages build again at the end of STEP-5 and Swift at the end of STEP-6; until then each step checks only its named package.

**STEP-1 — The rule**
Files: `core/eventtitle/eventtitle.go`, `core/eventtitle/eventtitle_test.go`.
Do: D-1 to D-4 and D-6: the types in Codebase fit; `Choose(Facts) Plan`; `Rules()`; `MatchText` (the body of `eventMatchTitle`, reading a participant as its name's `Form`, else its text, else "unnamed person"). Rewrite the package comment's two orders to name the one builder.
Check: `scripts/test.sh go ./core/eventtitle` passes (T-1 to T-4).

**STEP-2 — The summary fills Facts**
Files: `core/database/conclusionsummaries/events.go`, `compose.go` (the `EventSummary.Organizations` comment only), `export_test.go`, `eventtitles_test.go`, `walks_test.go`, `conclusionsummaries_test.go`.
Do: `eventTitle` builds `Facts`; delete the summary rows of **Deletes**; D-10. Move the `FirstPlaceTitle` subtest's cases into T-3.
Check: `scripts/test.sh go ./core/database/conclusionsummaries` passes (T-5).

**STEP-3 — The graph fills Facts and reads a toponym like any title**
Files: `core/database/grapheventtitles/grapheventtitles.go`, `grapheventtitles_test.go`.
Do: `assemble` builds `Facts`; D-5; delete the graph rows of **Deletes**.
Check: `scripts/test.sh go ./core/database/grapheventtitles` passes (T-6); AC-2.2's `rg` finds nothing.

**STEP-4 — Search reads MatchText**
Files: `core/database/searchindex/handles.go`, `searchindex.go`, `searchindex_test.go`.
Do: the Event matcher calls `eventtitle.MatchText(e.Title)`; delete `eventMatchTitle` and its two tests; D-7 and the test's expected version.
Check: `scripts/test.sh go ./core/database/searchindex ./core/search` passes (T-7).

**STEP-5 — The wire**
Files: `api/proto/engine.proto`, generated Go and Swift, `api/ffi/handlers/event_titles.go`, `event_titles_test.go`, `conclusion_summaries_test.go`. Skill: `add-ffi-handler`.
Do: D-8; `./scripts/generate-proto.sh`; the handler per **FFI**.
Check: `go build ./...` succeeds; `scripts/test.sh go ./api/...` passes (T-8, T-9).

**STEP-6 — Swift**
Files: `GenealogyStore.swift`, `GoStore.swift`, `EventTitleDisplay.swift`, `PersonTimelinePreviewData.swift`, `macos/ProvenenciaTests/EventTitleDisplayTests.swift`, and the fixtures in `EvidenceGraphSnapshotTests.swift`, `PersonDetailTests.swift`, `EventDetailTests.swift`. Skill: `add-swift-test`.
Do: D-9.
Check: `scripts/test.sh swift -only-testing:ProvenenciaTests/EventTitleDisplayTests` passes (T-10); `rg "organizationCouple|\.subjects\b" macos/App/Platform/EventTitleDisplay.swift macos/App/Platform/GoStore.swift` finds nothing.

**STEP-7 — Docs**
Files: `.agents/skills/add-seeded-vocabulary/SKILL.md` ("Adding a primary kind" table), `docs/ideas/event-titles-review.md`, `completed.md`, `deployment-plan.md` (map row), this plan.
Do: the kind table gets the row "Event titles (no layer) | `eventtitle.Facts`: a kind that takes part in events is one participants field, picked in `Choose`; the count rule, the wire, search and Swift need nothing". If S20-15Q landed an event-title row first, rewrite that row to this text. In the idea file, the "Two builders, and two readers outside the rule" bullet keeps only the two readers and says the builders are one since S20-14; the Status line's "Scheduled in part" sentence says it landed. Then the Definition of done.
Check: `scripts/lint.sh` prints `lint: PASS`.

Commits: one per behavior. The subject is one full imperative sentence that says what changed for the researcher, ending in a period, like the rest of `git log` ("Restore list scroll after the sort is applied."). No WIP commits. Here: one commit for STEP-1 to STEP-6 ("Read an event's organizations in one order on its card and its page, from one title builder."), one for STEP-7.

## 8. Tests

| ID | Layer | File · test | Case: input → expected | Covers |
| --- | --- | --- | --- | --- |
| T-1 | Go | `core/eventtitle/eventtitle_test.go` `TestChoose` | Today's table on `Facts`, with `RuleOne`/`RuleCouple`/`RuleEtAl` for people and organizations alike; plus: a person and an organization → `one`, participant the person; organizations `{no text}, {no text}, {"Acme"}` → `one` | AC-1.3, D-4 |
| T-2 | Go | same file `TestChooseOrdersOrganizationsByRef` *(new)* | `ORG-B "Bolt"`, `ORG-A "Acme"`, `ORG-A "Acme"` → participants texts `Acme, Bolt`, rule `couple` | AC-2.4, AC-1.1, D-3 |
| T-3 | Go | same file `TestNamedText` *(new)* | names `[" ", "Acme"]`, label `"the firm"` → `Acme`; no names, label `" the firm "` → `the firm`; neither → dropped; places `{label "the home"}, {names ["Yorkville"]}` → place `the home`; places `{}, {names ["Yorkville"]}` → `Yorkville` | D-2, D-3 |
| T-4 | Go | same file `TestMatchText` *(new)* | Every rule: `one` person → "Marriage of James"; `couple` people → "Marriage of James and Mary"; `et_al` organizations → "Residence of Acme et al."; unnamed person → "Birth of unnamed person"; label → ""; type at place → "Fire at York"; type → "Unspecified fire"; no type → "Event at York"; ref → the ref | AC-1.2, AC-1.3, D-6 |
| T-5 | Go | `core/database/conclusionsummaries/eventtitles_test.go` `TestEventTitleOrganizationsAndLabels` | The couple subtest: Acme linked before Bolt, `k.SetRef` gives Bolt the lower ref → participants `Bolt, Acme`; the other subtests on the new rules | AC-1.1 |
| T-6 | Go | `core/database/grapheventtitles/grapheventtitles_test.go` `TestOrganizationsAndLabelsInTitles`, `TestNamedSubjects`, `TestForEvidenceGraph` | New rules and participants; `TestNamedSubjects` gains "a place whose toponym is cited negatively" → false and "a place with a negative toponym before a positive one" → true; `TestOrganizationsAndLabelsInTitles` gains an event at that place → place `York` | AC-2.3, D-5 |
| T-7 | Go | `core/database/searchindex/searchindex_test.go` (the version check) | `ProjectionVersion == 19` | D-7 |
| T-8 | Go | `api/ffi/handlers/event_titles_test.go` `TestEventTitleRuleWireCoversRules` *(new)* | Every `eventtitle.Rules()` value has a wire value, not `UNSPECIFIED`, none shared | AC-2.1, D-8 |
| T-9 | Go | `api/ffi/handlers/conclusion_summaries_test.go` (lines 890–903) | On the new types; plus an organization `couple` → `participants[0].text == "Acme"`, no name; a person `one` → `participants[0].name` set | D-8 |
| T-10 | Swift | `macos/ProvenenciaTests/EventTitleDisplayTests.swift` | `title(...)` helper takes `participants`; `.one`, `.couple`, `.etAl` with names and with texts read as today ("Residence of Acme and Bolt"); a participant with neither → "unnamed person" | AC-1.3, D-9 |

Must stay green: everything `scripts/gate.sh` runs. Most likely to break: `walks_test.go` and the handler's summary tests (they name rules), the Swift fixtures that build `CatalogEventTitle`, and `core/search` (it reads the projection version).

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
- [ ] Domain doc updated if a rule in docs/*.md changed: none changes; the idea file and add-seeded-vocabulary per STEP-7
- [ ] PR description: what shipped, AC evidence, deviations, manual check
```

## 10. Manual check

1. Open the dogfood project. On `EVT-GPJGK`'s Evidence graph, the card promoted to it reads "Residence of Don and Patti Robins"; the Events list row and the Event page read the same.
2. On a graph, cite a residence with two organizations, link the one whose ref sorts later first, and promote all three. The card, the Events list row and the Event page read the two names in the same order, the lower ref first (AC-1.1). The omnibar finds the event by that title (AC-1.2).
3. Open a marriage of two people and a census household of three or more: the card and the list read "Marriage of A and B" and "… of A et al." as before.
4. Run AC-2.2's `rg` on the branch: no hit (AC-2.2).

## 11. Risks and stop conditions

| Risk | Mitigation |
| --- | --- |
| A Swift fixture or preview still builds the old lists | STEP-6's `rg` and the Xcode build in the gate |
| The projection bump collides with another PR's | Whichever lands second takes the next number, with its own comment line (S20-22's rebase rule) |

**Stop and report if:**

- A toponym Observation with a term exists in any fixture or seed, or a graph title test changes its place once D-5 is applied.
- `EventSummary.Organizations` has a reader other than `eventTitle` at the base.
- A Swift `switch` on `CatalogEventTitle.Rule` exists outside `GoStore.mapEventTitle` and `EventTitleDisplay`.
- Any title test outside T-5's couple subtest expects different words once STEP-1 to STEP-4 are done.
- `TestSwiftVocabularyMatchesGo` fails on the renamed proto values.

## 12. Open questions

None.

## 13. PR

**Title:** S20-14 — An event's title has one builder and one count rule
**Body:** objective in one sentence; what shipped against each US; AC evidence; deviations from the plan; manual check; `Plan: docs/deployment-plan/spike-20/prs/S20-14-event-title-one-builder.md`.
